import 'entity.dart';

/// Documentation shared by a professional (catalogue, plans, certificates)
/// stored as an external https link (Google Drive, Dropbox ...).
class DocumentItem extends Entity {
  const DocumentItem({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.link,
    this.description = '',
    this.image,
  });

  @override
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String link;
  final String? image;

  factory DocumentItem.fromMap(Map<String, Object?> m) => DocumentItem(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        title: str(m['title']),
        description: str(m['description']),
        link: str(m['link']),
        image: strOrNull(m['image']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'title': title,
        'description': description,
        'link': link,
        'image': image,
      };
}
