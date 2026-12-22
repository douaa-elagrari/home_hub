import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite_common/sqflite.dart';
import 'package:sqflite_common/utils/utils.dart' show firstIntValue;

import '../../core/config/app_config.dart';
import '../../core/utils/logger.dart';
import '../local/app_database.dart';
import '../local/schema.dart';
import '../remote/remote_backend.dart';
import 'sync_status.dart';

/// Bidirectional SQLite <-> remote synchronisation.
///
/// **Offline first**: every write goes to SQLite and is flagged `dirty = 1`
/// (an implicit outbox). The engine then:
///
/// 1. **Push** – uploads local pictures to storage, upserts dirty rows, and
///    clears the flag only if the row was not edited again meanwhile.
/// 2. **Pull** – downloads rows changed on the server since the last pull
///    (server `synced_at` cursor, immune to device clock skew).
///
/// Conflicts are resolved **last-write-wins** on `updated_at`: an incoming
/// row never overwrites a newer local un-pushed edit. Deletions are synced
/// as tombstones (`deleted = 1`).
class SyncEngine {
  SyncEngine(this._db, this._remote) {
    _db.onLocalWrite = _schedulePush;
    // Another device or the website changed something: pull it promptly.
    _remote.remoteChanges.listen((_) {
      _live?.cancel();
      _live = Timer(const Duration(milliseconds: 800), () => syncNow());
    });
  }

  Timer? _live;

  final AppDatabase _db;
  final RemoteBackend _remote;

  final status = ValueNotifier<SyncStatus>(const SyncStatus(phase: SyncPhase.localOnly));

  Timer? _periodic;
  Timer? _debounce;
  bool _running = false;
  bool _again = false;

  /// Columns the non-owner party of a row may change.
  static const _counterpartColumns = {
    'orders': ['status', 'updated_at'],
    'notifications': ['is_read', 'updated_at'],
  };

  /// Columns that may contain a local file path to upload.
  static const _imageColumns = {
    'profiles': ['avatar'],
    'products': ['image'],
    'offers': ['image'],
    'documents': ['image'],
  };

  void start() {
    _periodic?.cancel();
    _periodic = Timer.periodic(AppConfig.syncInterval, (_) => syncNow());
    unawaited(syncNow());
  }

  void stop() {
    _periodic?.cancel();
    _debounce?.cancel();
  }

  void _schedulePush() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), () => syncNow());
    unawaited(_refreshPending());
  }

  /// Local profile id of the account holding the remote session, or null
  /// when unknown (then every dirty row is considered).
  Future<String?> _currentProfileId() async {
    final uid = _remote.authUid;
    if (uid == null) return null;
    final rows = await _db.db.query('profiles', columns: ['id'], where: 'auth_uid = ?', whereArgs: [uid], limit: 1);
    return rows.isEmpty ? null : rows.first['id'] as String;
  }

  /// Dirty rows this account may push. Several people can use one device:
  /// rows of other accounts wait for their own session instead of being
  /// rejected by the server forever. Orders and notifications can also be
  /// changed by the other party (status updates, read receipts).
  (String, List<Object?>) _dirtyFilter(String table, String? me) {
    if (me == null) return ('dirty = 1', const []);
    return switch (table) {
      'orders' => ('dirty = 1 AND (owner_id = ? OR provider_id = ?)', [me, me]),
      'notifications' => ('dirty = 1 AND (owner_id = ? OR recipient_id = ?)', [me, me]),
      _ => ('dirty = 1 AND owner_id = ?', [me]),
    };
  }

  Future<int> pendingCount() async {
    final me = await _currentProfileId();
    var total = 0;
    for (final t in Schema.synced) {
      final (where, args) = _dirtyFilter(t.name, me);
      total += firstIntValue(
              await _db.db.rawQuery('SELECT COUNT(*) FROM ${t.name} WHERE $where', args)) ??
          0;
    }
    return total;
  }

  Future<void> _refreshPending() async {
    final n = await pendingCount();
    status.value = status.value.copyWith(pending: n, message: status.value.message);
  }

  /// Runs a full push + pull cycle. Safe to call concurrently.
  Future<void> syncNow() async {
    if (!_remote.isConfigured) {
      status.value = SyncStatus(phase: SyncPhase.localOnly, pending: await pendingCount());
      return;
    }
    if (!_remote.hasSession) {
      status.value = SyncStatus(
        phase: SyncPhase.waitingForAccount,
        pending: await pendingCount(),
        lastSyncedAt: status.value.lastSyncedAt,
      );
      return;
    }
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    status.value = status.value.copyWith(phase: SyncPhase.syncing);
    try {
      final failures = await _push();
      await _pull();
      status.value = SyncStatus(
        phase: failures == 0 ? SyncPhase.idle : SyncPhase.error,
        pending: await pendingCount(),
        lastSyncedAt: DateTime.now(),
        message: failures == 0 ? null : 'syncPartial',
      );
    } on SocketException {
      status.value = status.value.copyWith(phase: SyncPhase.error, message: 'syncOffline');
    } catch (e, s) {
      Log.e('Sync failed', error: e, stack: s);
      status.value = status.value.copyWith(phase: SyncPhase.error, message: 'syncFailed');
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        unawaited(syncNow());
      }
    }
  }

  // ------------------------------------------------------------------ push

  Future<int> _push() async {
    var failures = 0;
    final me = await _currentProfileId();
    for (final spec in Schema.synced) {
      final (where, args) = _dirtyFilter(spec.name, me);
      final dirty = [...await _db.db.query(spec.name, where: where, whereArgs: args, limit: 500)];
      if (dirty.isEmpty) continue;

      // Rows owned by the other party (order status, read receipts) are
      // sent as plain updates: an upsert would be checked against the
      // INSERT policy, which only the creator passes.
      final counterpartColumns = _counterpartColumns[spec.name];
      if (me != null && counterpartColumns != null) {
        for (final row in dirty.where((r) => r['owner_id'] != me).toList()) {
          dirty.remove(row);
          try {
            await _remote.updateRow(spec.name, row['id'] as String, {for (final c in counterpartColumns) c: row[c]});
            await _markClean(spec.name, [row]);
          } catch (e) {
            failures++;
            Log.e('Update of ${row['id']} in ${spec.name} rejected', error: e);
          }
        }
        if (dirty.isEmpty) continue;
      }

      final payload = <Map<String, Object?>>[];
      for (final row in dirty) {
        final prepared = await _uploadImages(spec.name, Map<String, Object?>.from(row));
        payload.add({for (final c in spec.remoteColumns) c: prepared[c]});
      }

      try {
        await _remote.upsert(spec.name, payload);
        await _markClean(spec.name, dirty);
      } catch (e) {
        // Isolate the failing rows (e.g. rejected by RLS) and keep the rest.
        Log.e('Batch push failed for ${spec.name}, retrying row by row', error: e);
        for (var i = 0; i < payload.length; i++) {
          try {
            await _remote.upsert(spec.name, [payload[i]]);
            await _markClean(spec.name, [dirty[i]]);
          } catch (e) {
            failures++;
            Log.e('Row ${payload[i]['id']} of ${spec.name} rejected', error: e);
          }
        }
      }
    }
    return failures;
  }

  Future<void> _markClean(String table, List<Map<String, Object?>> rows) async {
    final batch = _db.db.batch();
    for (final r in rows) {
      batch.update(table, {'dirty': 0},
          where: 'id = ? AND updated_at = ?', whereArgs: [r['id'], r['updated_at']]);
    }
    await batch.commit(noResult: true);
  }

  bool _isLocalFile(Object? v) =>
      !kIsWeb &&
      v is String && v.isNotEmpty && !v.startsWith('http') && !v.startsWith('assets/') && File(v).existsSync();

  Future<Map<String, Object?>> _uploadImages(String table, Map<String, Object?> row) async {
    final owner = row['owner_id'] as String;
    final changes = <String, Object?>{};

    for (final col in _imageColumns[table] ?? const <String>[]) {
      if (_isLocalFile(row[col])) {
        changes[col] = await _remote.uploadFile(row[col] as String, owner);
      }
    }
    if (table == 'projects' && row['images'] is String) {
      final list = List<String>.from(jsonDecode(row['images'] as String) as List);
      var touched = false;
      for (var i = 0; i < list.length; i++) {
        if (_isLocalFile(list[i])) {
          list[i] = await _remote.uploadFile(list[i], owner);
          touched = true;
        }
      }
      if (touched) changes['images'] = jsonEncode(list);
    }

    if (changes.isNotEmpty) {
      // Persist URLs locally without bumping updated_at / dirty bookkeeping.
      await _db.db.update(table, changes, where: 'id = ?', whereArgs: [row['id']]);
      row.addAll(changes);
    }
    return row;
  }

  // ------------------------------------------------------------------ pull

  Future<void> _pull() async {
    for (final spec in Schema.synced) {
      final meta = await _db.db.query('sync_meta', where: 'table_name = ?', whereArgs: [spec.name]);
      final since = meta.isEmpty ? null : meta.first['last_pulled_at'] as String?;
      final remoteRows = await _remote.pullSince(spec.name, since);
      if (remoteRows.isEmpty) continue;

      String? cursor = since;
      await _db.db.transaction((txn) async {
        for (final r in remoteRows) {
          final syncedAt = r['synced_at']?.toString();
          if (syncedAt != null && (cursor == null || syncedAt.compareTo(cursor!) > 0)) cursor = syncedAt;

          final id = r['id'];
          final local = await txn.query(spec.name, columns: ['updated_at', 'dirty'], where: 'id = ?', whereArgs: [id]);
          if (local.isNotEmpty && local.first['dirty'] == 1) {
            final localTs = local.first['updated_at'] as String;
            if (localTs.compareTo(r['updated_at'].toString()) > 0) continue; // local newer
          }
          final values = <String, Object?>{
            for (final c in spec.remoteColumns) c: _normalise(r[c]),
            'dirty': 0,
          };
          // REPLACE also resolves unique-key conflicts (e.g. same review
          // written offline on two devices) in favour of the server row.
          await txn.insert(spec.name, values, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await txn.insert('sync_meta', {'table_name': spec.name, 'last_pulled_at': cursor},
            conflictAlgorithm: ConflictAlgorithm.replace);
      });
      _db.notify(spec.name);
    }
  }

  Object? _normalise(Object? v) => switch (v) {
        bool b => b ? 1 : 0,
        Map() || List() => jsonEncode(v),
        _ => v,
      };

  /// Forget pull cursors so the next sync downloads everything again.
  Future<void> resetCursors() => _db.db.delete('sync_meta');
}
