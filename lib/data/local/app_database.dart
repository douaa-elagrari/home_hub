import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/ids.dart';
import 'schema.dart';

/// Owns the SQLite connection and offers small, always-parameterised helpers
/// for the repositories. Emits the name of a table every time it changes so
/// the UI can refresh (including after a sync pull).
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;
  final _changes = StreamController<String>.broadcast();

  /// Called after each local write so the sync engine can push soon.
  void Function()? onLocalWrite;

  Stream<String> get changes => _changes.stream;

  /// Distinct from the files of the pre-2.0 app (app.db / homehub.db) whose
  /// incompatible schemas are left untouched.
  static const fileName = 'homehub_v2.db';

  static Future<AppDatabase> open({bool inMemory = false}) async {
    if (!kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final path = inMemory ? inMemoryDatabasePath : p.join(await getDatabasesPath(), fileName);
    final db = await openDatabase(
      path,
      version: Schema.version,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) => _create(db),
      onUpgrade: (db, from, to) => _migrate(db, from, to),
      // Self-healing: every statement is IF NOT EXISTS, so this guarantees
      // the schema even if the file was created by something else.
      onOpen: _create,
      singleInstance: !inMemory,
    );
    return AppDatabase._(db);
  }

  static Future<void> _create(Database db) async {
    final batch = db.batch();
    for (final t in Schema.synced) {
      batch.execute(t.createSql);
      for (final i in t.indexSql) {
        batch.execute(i);
      }
    }
    for (final sql in Schema.localOnly) {
      batch.execute(sql);
    }
    await batch.commit(noResult: true);
  }

  /// Future schema changes go here, one `case` per version.
  static Future<void> _migrate(Database db, int from, int to) async {
    for (var v = from + 1; v <= to; v++) {
      switch (v) {
        default:
          await _create(db); // idempotent (IF NOT EXISTS)
      }
    }
  }

  void notify(String table) {
    if (!_changes.isClosed) _changes.add(table);
  }

  // ---------------------------------------------------------------- helpers

  /// Inserts a new synced row, stamping timestamps and the dirty flag.
  Future<void> insertEntity(String table, Map<String, Object?> values) async {
    final now = nowIso();
    await db.insert(table, {
      ...values,
      'created_at': values['created_at'] ?? now,
      'updated_at': now,
      'deleted': 0,
      'dirty': 1,
    });
    _afterWrite(table);
  }

  /// Updates a row only if [ownerColumn] matches [actorId] (authorisation is
  /// enforced in the data layer, not only in the UI). Returns rows changed.
  Future<int> updateEntity(
    String table,
    String id,
    Map<String, Object?> values, {
    required String actorId,
    String ownerColumn = 'owner_id',
  }) async {
    final count = await db.update(
      table,
      {...values, 'updated_at': nowIso(), 'dirty': 1},
      where: 'id = ? AND $ownerColumn = ? AND deleted = 0',
      whereArgs: [id, actorId],
    );
    if (count > 0) _afterWrite(table);
    return count;
  }

  /// Soft delete (a tombstone is synced so other devices delete it too).
  Future<int> softDelete(String table, String id, {required String actorId}) =>
      updateEntity(table, id, {'deleted': 1}, actorId: actorId);

  Future<List<Map<String, Object?>>> rows(
    String table, {
    String? where,
    List<Object?> args = const [],
    String? orderBy,
    int? limit,
  }) {
    final clause = where == null ? 'deleted = 0' : 'deleted = 0 AND ($where)';
    return db.query(table, where: clause, whereArgs: args, orderBy: orderBy, limit: limit);
  }

  Future<Map<String, Object?>?> byId(String table, String id) async {
    final r = await rows(table, where: 'id = ?', args: [id], limit: 1);
    return r.isEmpty ? null : r.first;
  }

  void _afterWrite(String table) {
    notify(table);
    onLocalWrite?.call();
  }

  /// Wipes all user data (used by "delete account" / tests).
  Future<void> clearAll() async {
    final batch = db.batch();
    for (final t in Schema.synced) {
      batch.delete(t.name);
    }
    batch.delete('credentials');
    batch.delete('sync_meta');
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    await _changes.close();
    await db.close();
  }
}
