import 'entity.dart';

class AppNotification extends Entity {
  const AppNotification({
    required this.id,
    required this.ownerId,
    required this.recipientId,
    required this.title,
    this.body = '',
    this.isRead = false,
    this.createdAt = '',
  });

  @override
  final String id;
  final String ownerId; // sender
  final String recipientId;
  final String title;
  final String body;
  final bool isRead;
  final String createdAt;

  factory AppNotification.fromMap(Map<String, Object?> m) => AppNotification(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        recipientId: str(m['recipient_id']),
        title: str(m['title']),
        body: str(m['body']),
        isRead: intToBool(m['is_read']),
        createdAt: str(m['created_at']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'recipient_id': recipientId,
        'title': title,
        'body': body,
        'is_read': boolToInt(isRead),
      };
}
