import 'entity.dart';

/// A product sold by a company (materials, furniture, tools ...).
class Product extends Entity {
  const Product({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description = '',
    this.category = '',
    this.price = 0,
    this.image,
    this.stock = 0,
  });

  @override
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String category;
  final double price;
  final String? image;
  final int stock;

  bool get inStock => stock > 0;

  factory Product.fromMap(Map<String, Object?> m) => Product(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        name: str(m['name']),
        description: str(m['description']),
        category: str(m['category']),
        price: toDouble(m['price']),
        image: strOrNull(m['image']),
        stock: toInt(m['stock']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'name': name,
        'description': description,
        'category': category,
        'price': price,
        'image': image,
        'stock': stock,
      };
}
