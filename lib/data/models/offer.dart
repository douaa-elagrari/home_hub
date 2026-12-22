import 'entity.dart';

/// A time-limited discount published by a professional.
class Offer extends Entity {
  const Offer({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.discount,
    required this.expiresAt,
    this.description = '',
    this.image,
  });

  @override
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final double discount;
  final String? image;
  final String expiresAt;

  bool get isExpired {
    final d = DateTime.tryParse(expiresAt);
    return d == null || d.isBefore(DateTime.now().toUtc());
  }

  factory Offer.fromMap(Map<String, Object?> m) => Offer(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        title: str(m['title']),
        description: str(m['description']),
        discount: toDouble(m['discount']),
        image: strOrNull(m['image']),
        expiresAt: str(m['expires_at']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'title': title,
        'description': description,
        'discount': discount,
        'image': image,
        'expires_at': expiresAt,
      };
}
