import 'entity.dart';

enum OrderStatus {
  pending,
  accepted,
  declined,
  completed,
  cancelled;

  static OrderStatus parse(Object? v) => OrderStatus.values
      .firstWhere((s) => s.name == v, orElse: () => OrderStatus.pending);

  bool get isOpen => this == pending || this == accepted;
}

enum OrderKind { service, product }

/// A service booking or product purchase request from a client
/// (owner) to a professional (provider).
class Order extends Entity {
  const Order({
    required this.id,
    required this.ownerId,
    required this.providerId,
    required this.kind,
    required this.itemId,
    required this.itemTitle,
    this.quantity = 1,
    this.total = 0,
    this.note = '',
    this.address = '',
    this.phone = '',
    this.scheduledFor,
    this.status = OrderStatus.pending,
    this.createdAt = '',
    this.updatedAt = '',
    this.counterpartName = '',
  });

  @override
  final String id;
  final String ownerId;
  final String providerId;
  final OrderKind kind;
  final String itemId;
  final String itemTitle;
  final int quantity;
  final double total;
  final String note;
  final String address;
  final String phone;
  final String? scheduledFor;
  final OrderStatus status;
  final String createdAt;
  final String updatedAt;
  final String counterpartName; // joined, not stored

  factory Order.fromMap(Map<String, Object?> m) => Order(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        providerId: str(m['provider_id']),
        kind: m['kind'] == 'product' ? OrderKind.product : OrderKind.service,
        itemId: str(m['item_id']),
        itemTitle: str(m['item_title']),
        quantity: toInt(m['quantity']),
        total: toDouble(m['total']),
        note: str(m['note']),
        address: str(m['address']),
        phone: str(m['phone']),
        scheduledFor: strOrNull(m['scheduled_for']),
        status: OrderStatus.parse(m['status']),
        createdAt: str(m['created_at']),
        updatedAt: str(m['updated_at']),
        counterpartName: str(m['counterpart_name']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'provider_id': providerId,
        'kind': kind.name,
        'item_id': itemId,
        'item_title': itemTitle,
        'quantity': quantity,
        'total': total,
        'note': note,
        'address': address,
        'phone': phone,
        'scheduled_for': scheduledFor,
        'status': status.name,
      };
}
