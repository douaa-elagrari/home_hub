import '../../core/errors/app_exception.dart';
import '../../core/utils/ids.dart';
import '../local/app_database.dart';
import '../models/models.dart';
import 'notification_repository.dart';

class OrderRepository {
  OrderRepository(this._db, this._notifications);

  final AppDatabase _db;
  final NotificationRepository _notifications;
  Stream<void> get changes => _db.changes.where((t) => t == 'orders');

  static const _select = '''
    SELECT o.*, COALESCE(NULLIF(p.company_name, ''), NULLIF(p.full_name, ''), p.username, '') AS counterpart_name
    FROM orders o LEFT JOIN profiles p ON p.id = %s
    WHERE o.deleted = 0 AND %s
    ORDER BY o.created_at DESC''';

  /// Orders placed by a client.
  Future<List<Order>> placedBy(String clientId) async {
    final rows = await _db.db.rawQuery(
        _select.replaceFirst('%s', 'o.provider_id').replaceFirst('%s', 'o.owner_id = ?'), [clientId]);
    return rows.map(Order.fromMap).toList();
  }

  /// Requests received by a professional.
  Future<List<Order>> receivedBy(String providerId) async {
    final rows = await _db.db.rawQuery(
        _select.replaceFirst('%s', 'o.owner_id').replaceFirst('%s', 'o.provider_id = ?'), [providerId]);
    return rows.map(Order.fromMap).toList();
  }

  /// Places an order. Provider, title and price are read from the stored
  /// listing: values coming from the UI are never trusted for these.
  Future<void> place(Order order, {required String actorId}) async {
    if (order.quantity < 1 || order.quantity > 999) throw const ValidationException('errorQuantity');
    final isProduct = order.kind == OrderKind.product;
    final item = await _db.byId(isProduct ? 'products' : 'services', order.itemId);
    if (item == null) throw const ValidationException('errorItemUnavailable');
    final providerId = item['owner_id'] as String;
    if (providerId == actorId) throw const ValidationException('errorOwnItem');
    final provider = await _db.byId('profiles', providerId);
    if (provider == null || !UserRole.parse(provider['role']).isPro) {
      throw const ValidationException('errorItemUnavailable');
    }
    if (isProduct && ((item['stock'] as num?) ?? 0) < order.quantity) {
      throw const ValidationException('outOfStock');
    }
    final title = (item[isProduct ? 'name' : 'title'] as String?) ?? '';
    final price = ((item['price'] as num?) ?? 0).toDouble();

    final id = newId();
    await _db.insertEntity('orders', {
      ...order.toMap(),
      'id': id,
      'owner_id': actorId,
      'provider_id': providerId,
      'item_title': title,
      'total': price * order.quantity,
      'status': OrderStatus.pending.name,
    });
    await _notifications.send(
      fromId: actorId,
      toId: providerId,
      title: 'notifNewOrder',
      body: title,
    );
  }

  /// State machine: provider accepts/declines/completes; client cancels.
  Future<void> changeStatus(Order stale, OrderStatus next, {required String actorId}) async {
    // Always decide on the stored row, never on data coming from the UI.
    final row = await _db.byId('orders', stale.id);
    if (row == null) throw const PermissionDeniedException();
    final order = Order.fromMap(row);
    final isProvider = actorId == order.providerId;
    final isClient = actorId == order.ownerId;
    final allowed = switch (next) {
      OrderStatus.accepted || OrderStatus.declined => isProvider && order.status == OrderStatus.pending,
      OrderStatus.completed => isProvider && order.status == OrderStatus.accepted,
      OrderStatus.cancelled => isClient && order.status.isOpen,
      OrderStatus.pending => false,
    };
    if (!allowed) throw const PermissionDeniedException();

    final n = await _db.db.update('orders', {'status': next.name, 'updated_at': nowIso(), 'dirty': 1},
        where: 'id = ? AND deleted = 0', whereArgs: [order.id]);
    if (n == 0) throw const PermissionDeniedException();
    _db.notify('orders');
    _db.onLocalWrite?.call();

    await _notifications.send(
      fromId: actorId,
      toId: isProvider ? order.ownerId : order.providerId,
      title: 'notifOrder_${next.name}',
      body: order.itemTitle,
    );
  }

  Future<Map<OrderStatus, int>> statsFor(String providerId) async {
    final rows = await _db.db.rawQuery(
        'SELECT status, COUNT(*) AS c FROM orders WHERE provider_id = ? AND deleted = 0 GROUP BY status', [providerId]);
    return {for (final r in rows) OrderStatus.parse(r['status']): (r['c'] as num).toInt()};
  }
}
