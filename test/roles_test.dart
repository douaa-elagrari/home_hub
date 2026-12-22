import 'package:flutter_test/flutter_test.dart';
import 'package:homehub/core/errors/app_exception.dart';
import 'package:homehub/data/local/app_database.dart';
import 'package:homehub/data/models/models.dart';
import 'package:homehub/data/repositories/catalog_repositories.dart';
import 'package:homehub/data/repositories/favorite_repository.dart';
import 'package:homehub/data/repositories/notification_repository.dart';
import 'package:homehub/data/repositories/order_repository.dart';
import 'package:homehub/data/repositories/review_repository.dart';

/// Walks every user type through the features it should (and should not)
/// be able to use. Rules are enforced in the data layer, not only in the UI.
void main() {
  late AppDatabase db;
  late ServiceRepository services;
  late ProductRepository products;
  late ProjectRepository projects;
  late OfferRepository offers;
  late DocumentRepository documents;
  late ReviewRepository reviews;
  late FavoriteRepository favorites;
  late NotificationRepository notifications;
  late OrderRepository orders;

  Future<void> profile(String id, String role) => db.insertEntity('profiles', {
        'id': id,
        'owner_id': id,
        'role': role,
        'username': id,
        'email': '$id@test.dz',
      });

  setUp(() async {
    db = await AppDatabase.open(inMemory: true);
    services = ServiceRepository(db);
    products = ProductRepository(db);
    projects = ProjectRepository(db);
    offers = OfferRepository(db);
    documents = DocumentRepository(db);
    reviews = ReviewRepository(db);
    favorites = FavoriteRepository(db);
    notifications = NotificationRepository(db);
    orders = OrderRepository(db, notifications);
    await profile('client', 'client');
    await profile('free', 'freelancer');
    await profile('corp', 'company');
  });
  tearDown(() => db.close());

  Matcher denied() => throwsA(isA<PermissionDeniedException>());

  test('client: cannot publish any listing', () async {
    expect(() => services.create({'title': 'x'}, actorId: 'client'), denied());
    expect(() => products.create({'name': 'x'}, actorId: 'client'), denied());
    expect(() => projects.create({'title': 'x'}, actorId: 'client'), denied());
    expect(() => offers.create({'title': 'x'}, actorId: 'client'), denied());
    expect(() => documents.create({'title': 'x'}, actorId: 'client'), denied());
  });

  test('freelancer: services, projects, offers, documents but no products', () async {
    await services.create({'title': 'Wiring', 'price': 100.0}, actorId: 'free');
    await projects.create({'title': 'Villa'}, actorId: 'free');
    await offers.create({'title': '-20%', 'discount': 20, 'expires_at': '2999-01-01T00:00:00Z'}, actorId: 'free');
    await documents.create({'title': 'Certificate', 'link': 'https://example.com/c.pdf'}, actorId: 'free');
    expect(await services.byOwner('free'), hasLength(1));
    expect(await offers.active(ownerId: 'free'), hasLength(1));
    expect(() => products.create({'name': 'Tiles'}, actorId: 'free'), denied());
  });

  test('company: can sell products and publish services', () async {
    await products.create({'name': 'Tiles', 'price': 50.0, 'stock': 10}, actorId: 'corp');
    await services.create({'title': 'Renovation', 'price': 900.0}, actorId: 'corp');
    expect(await products.byOwner('corp'), hasLength(1));
    expect(await services.byOwner('corp'), hasLength(1));
  });

  test('client books a freelancer service: full lifecycle with trusted price', () async {
    final sid = await services.create({'title': 'Wiring', 'price': 100.0}, actorId: 'free');
    // The UI sends a forged title, total and provider: all are ignored.
    await orders.place(
      Order(id: '', ownerId: 'client', providerId: 'corp', kind: OrderKind.service, itemId: sid,
          itemTitle: 'FREE STUFF', quantity: 2, total: 0.01),
      actorId: 'client',
    );
    var o = (await orders.placedBy('client')).single;
    expect(o.providerId, 'free');
    expect(o.itemTitle, 'Wiring');
    expect(o.total, 200.0);
    expect(await orders.receivedBy('corp'), isEmpty);
    expect(await notifications.unreadCount('free'), 1);

    // Only the provider moves it forward; the client may only cancel.
    expect(() => orders.changeStatus(o, OrderStatus.completed, actorId: 'free'), denied());
    await orders.changeStatus(o, OrderStatus.accepted, actorId: 'free');
    o = (await orders.placedBy('client')).single;
    expect(() => orders.changeStatus(o, OrderStatus.completed, actorId: 'client'), denied());
    await orders.changeStatus(o, OrderStatus.completed, actorId: 'free');
    o = (await orders.placedBy('client')).single;
    expect(o.status, OrderStatus.completed);
    expect(() => orders.changeStatus(o, OrderStatus.cancelled, actorId: 'client'), denied());
    expect(await notifications.unreadCount('client'), 2);
  });

  test('client buys company product: stock and quantity are checked', () async {
    final pid = await products.create({'name': 'Tiles', 'price': 50.0, 'stock': 3}, actorId: 'corp');
    final order = Order(id: '', ownerId: 'client', providerId: 'corp', kind: OrderKind.product, itemId: pid, itemTitle: '');
    expect(() => orders.place(order.copyWithQuantity(5), actorId: 'client'), throwsA(isA<ValidationException>()));
    expect(() => orders.place(order.copyWithQuantity(0), actorId: 'client'), throwsA(isA<ValidationException>()));
    await orders.place(order.copyWithQuantity(3), actorId: 'client');
    expect((await orders.placedBy('client')).single.total, 150.0);
    // A client cancels a pending order.
    await orders.changeStatus((await orders.placedBy('client')).single, OrderStatus.cancelled, actorId: 'client');
    expect((await orders.placedBy('client')).single.status, OrderStatus.cancelled);
  });

  test('professionals can also hire other professionals but never themselves', () async {
    final sid = await services.create({'title': 'Wiring', 'price': 100.0}, actorId: 'free');
    final self = Order(id: '', ownerId: 'free', providerId: 'free', kind: OrderKind.service, itemId: sid, itemTitle: '');
    expect(() => orders.place(self, actorId: 'free'), throwsA(isA<ValidationException>()));
    await orders.place(self, actorId: 'corp');
    expect(await orders.receivedBy('free'), hasLength(1));
  });

  test('orders for unknown listings are rejected', () async {
    const o = Order(id: '', ownerId: 'client', providerId: 'free', kind: OrderKind.service, itemId: 'nope', itemTitle: 'x');
    expect(() => orders.place(o, actorId: 'client'), throwsA(isA<ValidationException>()));
  });

  test('reviews target professionals only; favorites are per user', () async {
    await reviews.upsert(actorId: 'client', providerId: 'free', rating: 5, comment: 'Great');
    await reviews.upsert(actorId: 'corp', providerId: 'free', rating: 4, comment: 'Good');
    expect((await reviews.summary('free')).count, 2);
    expect(() => reviews.upsert(actorId: 'free', providerId: 'client', rating: 1, comment: 'x'), denied());

    await favorites.toggle('client', FavoriteType.provider, 'free');
    expect(await favorites.ids('client', FavoriteType.provider), {'free'});
    expect(await favorites.ids('corp', FavoriteType.provider), isEmpty);
  });
}

extension on Order {
  Order copyWithQuantity(int q) =>
      Order(id: id, ownerId: ownerId, providerId: providerId, kind: kind, itemId: itemId, itemTitle: itemTitle, quantity: q);
}
