import 'entity.dart';

/// A service offered by a professional (freelancer or company).
class ServiceItem extends Entity {
  const ServiceItem({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description = '',
    this.category = '',
    this.price = 0,
    this.createdAt = '',
  });

  @override
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String category;
  final double price;
  final String createdAt;

  factory ServiceItem.fromMap(Map<String, Object?> m) => ServiceItem(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        title: str(m['title']),
        description: str(m['description']),
        category: str(m['category']),
        price: toDouble(m['price']),
        createdAt: str(m['created_at']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'title': title,
        'description': description,
        'category': category,
        'price': price,
      };
}
