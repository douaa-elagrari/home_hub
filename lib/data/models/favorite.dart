import 'entity.dart';

enum FavoriteType { provider, product }

class Favorite extends Entity {
  const Favorite({
    required this.id,
    required this.ownerId,
    required this.itemType,
    required this.itemId,
  });

  @override
  final String id;
  final String ownerId;
  final FavoriteType itemType;
  final String itemId;

  factory Favorite.fromMap(Map<String, Object?> m) => Favorite(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        itemType: FavoriteType.values.firstWhere(
          (t) => t.name == m['item_type'],
          orElse: () => FavoriteType.provider,
        ),
        itemId: str(m['item_id']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'item_type': itemType.name,
        'item_id': itemId,
      };
}
