import '../../core/errors/app_exception.dart';
import '../../core/utils/ids.dart';
import '../local/app_database.dart';
import '../models/models.dart';

class NotificationRepository {
  NotificationRepository(this._db);

  final AppDatabase _db;
  Stream<void> get changes => _db.changes.where((t) => t == 'notifications');

  Future<List<AppNotification>> forRecipient(String userId) async {
    final rows = await _db.rows('notifications',
        where: 'recipient_id = ?', args: [userId], orderBy: 'created_at DESC', limit: 200);
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<int> unreadCount(String userId) async {
    final r = await _db.db.rawQuery(
        'SELECT COUNT(*) AS c FROM notifications WHERE recipient_id = ? AND is_read = 0 AND deleted = 0', [userId]);
    return (r.first['c'] as num).toInt();
  }

  Future<void> send({required String fromId, required String toId, required String title, String body = ''}) =>
      _db.insertEntity('notifications', {
        'id': newId(),
        'owner_id': fromId,
        'recipient_id': toId,
        'title': title,
        'body': body,
        'is_read': 0,
      });

  Future<void> markRead(String id, {required String actorId}) async {
    final n = await _db.updateEntity('notifications', id, {'is_read': 1}, actorId: actorId, ownerColumn: 'recipient_id');
    if (n == 0) throw const PermissionDeniedException();
  }

  Future<void> markAllRead(String userId) async {
    await _db.db.update('notifications', {'is_read': 1, 'updated_at': nowIso(), 'dirty': 1},
        where: 'recipient_id = ? AND is_read = 0', whereArgs: [userId]);
    _db.notify('notifications');
    _db.onLocalWrite?.call();
  }
}
