import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart' show Sqflite;
import 'package:homehub/data/local/app_database.dart';
import 'package:homehub/data/remote/remote_backend.dart';
import 'package:homehub/data/repositories/catalog_repositories.dart';
import 'package:homehub/data/sync/sync_engine.dart';
import 'package:homehub/data/sync/sync_status.dart';

/// In-memory stand-in for Supabase: a map per table plus a server clock.
class FakeBackend extends OfflineBackend {
  final tables = <String, Map<String, Map<String, Object?>>>{};
  int _clock = 0;

  @override
  bool get isConfigured => true;
  @override
  bool get hasSession => true;

  String? uid;
  @override
  String? get authUid => uid;

  String _tick() => '2030-01-01T00:00:${(_clock++).toString().padLeft(2, '0')}Z';

  @override
  Future<void> upsert(String table, List<Map<String, Object?>> rows) async {
    final t = tables.putIfAbsent(table, () => {});
    for (final r in rows) {
      final old = t[r['id']];
      if (old != null && (r['updated_at'] as String).compareTo(old['updated_at'] as String) < 0) continue; // server LWW
      t[r['id'] as String] = {...r, 'synced_at': _tick()};
    }
  }

  @override
  Future<List<Map<String, Object?>>> pullSince(String table, String? since, {int pageSize = 500}) async {
    final rows = (tables[table]?.values ?? const <Map<String, Object?>>[])
        .where((r) => since == null || (r['synced_at'] as String).compareTo(since) > 0)
        .toList()
      ..sort((a, b) => (a['synced_at'] as String).compareTo(b['synced_at'] as String));
    return rows;
  }
}

void main() {
  test('two devices converge through the backend', () async {
    final server = FakeBackend();
    final a = await AppDatabase.open(inMemory: true);
    final b = await AppDatabase.open(inMemory: true);
    final syncA = SyncEngine(a, server);
    final syncB = SyncEngine(b, server);

    // Device A creates a service offline, then syncs.
    await a.insertEntity('profiles', {'id': 'pro', 'owner_id': 'pro', 'role': 'freelancer', 'username': 'pro', 'email': 'pro@test.dz'});
    final id = await ServiceRepository(a).create({'title': 'Tiling', 'price': 100.0}, actorId: 'pro');
    await syncA.syncNow();
    expect(syncA.status.value.phase, SyncPhase.idle);
    expect(syncA.status.value.pending, 0);
    expect(server.tables['services']![id]!['title'], 'Tiling');

    // Device B pulls it.
    await syncB.syncNow();
    expect((await ServiceRepository(b).byId(id))!.title, 'Tiling');

    // B edits, A deletes later -> the later write (delete) wins everywhere.
    await ServiceRepository(b).update(id, {'title': 'Tiling & grout'}, actorId: 'pro');
    await syncB.syncNow();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await ServiceRepository(a).delete(id, actorId: 'pro');
    await syncA.syncNow();
    await syncB.syncNow();

    expect(await ServiceRepository(a).byId(id), isNull);
    expect(await ServiceRepository(b).byId(id), isNull);
    expect(server.tables['services']![id]!['deleted'], 1);

    syncA.stop();
    syncB.stop();
    await a.close();
    await b.close();
  });

  test('without a backend the engine reports local-only mode', () async {
    final db = await AppDatabase.open(inMemory: true);
    final engine = SyncEngine(db, OfflineBackend());
    await db.insertEntity('profiles', {'id': 'p', 'owner_id': 'p', 'role': 'company', 'username': 'p', 'email': 'p@test.dz'});
    await ServiceRepository(db).create({'title': 'X'}, actorId: 'p');
    await engine.syncNow();
    expect(engine.status.value.phase, SyncPhase.localOnly);
    expect(engine.status.value.pending, 2); // the profile and the service;
    engine.stop();
    await db.close();
  });

  test('only the signed-in account pushes its rows on a shared device', () async {
    final db = await AppDatabase.open(inMemory: true);
    final server = FakeBackend()..uid = 'auth-a';
    final engine = SyncEngine(db, server);
    await db.insertEntity('profiles', {'id': 'a', 'owner_id': 'a', 'auth_uid': 'auth-a', 'role': 'freelancer', 'username': 'a', 'email': 'a@t.dz'});
    await db.insertEntity('profiles', {'id': 'b', 'owner_id': 'b', 'role': 'freelancer', 'username': 'b', 'email': 'b@t.dz'});
    await ServiceRepository(db).create({'title': 'A'}, actorId: 'a');
    await ServiceRepository(db).create({'title': 'B'}, actorId: 'b');

    await engine.syncNow();
    expect(server.tables['services']!.values.map((r) => r['title']), ['A']);
    expect(server.tables['profiles']!.keys, ['a']);
    expect(engine.status.value.phase, SyncPhase.idle);
    expect(engine.status.value.pending, 0); // b's rows wait for b's session
    expect(Sqflite.firstIntValue(await db.db.rawQuery('SELECT COUNT(*) FROM services WHERE dirty = 1')), 1);
    engine.stop();
    await db.close();
  });
}
