import 'package:flutter_test/flutter_test.dart';
import 'package:homehub/core/errors/app_exception.dart';
import 'package:homehub/data/local/app_database.dart';
import 'package:homehub/data/models/models.dart';
import 'package:homehub/data/repositories/catalog_repositories.dart';
import 'package:homehub/data/repositories/notification_repository.dart';
import 'package:homehub/data/repositories/order_repository.dart';
import 'package:homehub/data/repositories/review_repository.dart';

void main() {
  late AppDatabase db;

  Future<void> profile(String id, String role) => db.insertEntity('profiles', {
        'id': id, 'owner_id': id, 'role': role, 'username': id, 'email': '$id@test.dz'});

  setUp(() async {
    db = await AppDatabase.open(inMemory: true);
    for (final id in ['alice', 'mallory', 'a', 'p1', 'pro']) {
      await profile(id, 'freelancer');
    }
    await profile('u1', 'client');
    await profile('client', 'client');
  });
  tearDown(() => db.close());

  test('rows are created dirty and only the owner can modify them', () async {
    final repo = ServiceRepository(db);
    final id = await repo.create({'title': 'Plumbing', 'price': 10.0}, actorId: 'alice');

    final row = (await db.db.query('services')).single;
    expect(row['dirty'], 1);
    expect(row['owner_id'], 'alice');

    expect(() => repo.update(id, {'title': 'hacked'}, actorId: 'mallory'), throwsA(isA<PermissionDeniedException>()));
    expect(() => repo.delete(id, actorId: 'mallory'), throwsA(isA<PermissionDeniedException>()));

    await repo.delete(id, actorId: 'alice');
    expect(await repo.byOwner('alice'), isEmpty); // soft-deleted (tombstone kept for sync)
    expect((await db.db.query('services')).single['deleted'], 1);
  });

  test('search is parameterised (no SQL injection)', () async {
    final repo = ServiceRepository(db);
    await repo.create({'title': 'Electric'}, actorId: 'a');
    expect(await repo.find("' OR 1=1 --"), isEmpty);
    expect((await repo.find('elec')).single.title, 'Electric');
  });

  test('one review per user and provider; no self review', () async {
    final repo = ReviewRepository(db);
    await repo.upsert(actorId: 'u1', providerId: 'p1', rating: 4, comment: 'Good job');
    await repo.upsert(actorId: 'u1', providerId: 'p1', rating: 2, comment: 'Changed mind');
    final list = await repo.forProvider('p1');
    expect(list, hasLength(1));
    expect(list.single.rating, 2);
    expect(() => repo.upsert(actorId: 'p1', providerId: 'p1', rating: 5, comment: 'me me'), throwsA(isA<ValidationException>()));
  });

  test('order state machine enforces who can do what', () async {
    final orders = OrderRepository(db, NotificationRepository(db));
    final s1 = await ServiceRepository(db).create({'title': 'Fix', 'price': 10.0}, actorId: 'pro');
    await orders.place(
      Order(id: '', ownerId: 'client', providerId: 'pro', kind: OrderKind.service, itemId: s1, itemTitle: 'Fix'),
      actorId: 'client',
    );
    var o = (await orders.placedBy('client')).single;
    expect(o.status, OrderStatus.pending);

    // The client cannot accept their own order.
    expect(() => orders.changeStatus(o, OrderStatus.accepted, actorId: 'client'), throwsA(isA<PermissionDeniedException>()));

    await orders.changeStatus(o, OrderStatus.accepted, actorId: 'pro');
    o = (await orders.receivedBy('pro')).single;
    expect(o.status, OrderStatus.accepted);

    // The provider was notified of the new order, the client of the acceptance.
    expect(await NotificationRepository(db).unreadCount('pro'), 1);
    expect(await NotificationRepository(db).unreadCount('client'), 1);
  });
}
