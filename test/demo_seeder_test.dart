import 'package:flutter_test/flutter_test.dart';
import 'package:homehub/data/local/app_database.dart';
import 'package:homehub/data/local/demo_seeder.dart';
import 'package:homehub/data/models/models.dart';
import 'package:homehub/data/repositories/catalog_repositories.dart';
import 'package:homehub/data/repositories/notification_repository.dart';
import 'package:homehub/data/repositories/order_repository.dart';

void main() {
  test('purge removes the demo catalogue and anything aimed at it, keeps real data', () async {
    final db = await AppDatabase.open(inMemory: true);
    final seeder = DemoSeeder(db);
    await seeder.seedIfEmpty();
    expect((await db.db.query('profiles')).length, greaterThan(1));

    await db.insertEntity('profiles', {'id': 'me', 'owner_id': 'me', 'role': 'freelancer', 'username': 'me', 'email': 'me@t.dz'});
    final mine = await ServiceRepository(db).create({'title': 'Mine', 'price': 10.0}, actorId: 'me');
    final demoService = (await db.db.query('services', where: 'owner_id = ?', whereArgs: [DemoSeeder.baitnaId])).first;
    await OrderRepository(db, NotificationRepository(db)).place(
      Order(id: '', ownerId: 'me', providerId: DemoSeeder.baitnaId, kind: OrderKind.service, itemId: demoService['id'] as String, itemTitle: ''),
      actorId: 'me',
    );

    await seeder.purge();
    expect((await db.db.query('profiles')).map((r) => r['id']), ['me']);
    expect((await db.db.query('services')).map((r) => r['id']), [mine]);
    expect(await db.db.query('orders'), isEmpty);
    expect(await db.db.query('notifications'), isEmpty);
    expect(await db.db.query('reviews'), isEmpty);
    expect(await db.db.query('credentials'), isEmpty);
    await db.close();
  });
}
