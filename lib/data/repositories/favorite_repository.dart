import '../../core/utils/ids.dart';
import '../local/app_database.dart';
import '../models/models.dart';

class FavoriteRepository {
  FavoriteRepository(this._db);

  final AppDatabase _db;
  Stream<void> get changes => _db.changes.where((t) => t == 'favorites');

  Future<Set<String>> ids(String ownerId, FavoriteType type) async {
    final rows = await _db.rows('favorites',
        where: 'owner_id = ? AND item_type = ?', args: [ownerId, type.name]);
    return rows.map((r) => r['item_id'] as String).toSet();
  }

  /// Adds or removes a favourite. Returns the new state.
  Future<bool> toggle(String ownerId, FavoriteType type, String itemId) async {
    final existing = await _db.db.query('favorites',
        where: 'owner_id = ? AND item_type = ? AND item_id = ?', whereArgs: [ownerId, type.name, itemId], limit: 1);
    if (existing.isEmpty) {
      await _db.insertEntity('favorites', {
        'id': newId(),
        'owner_id': ownerId,
        'item_type': type.name,
        'item_id': itemId,
      });
      return true;
    }
    final nowDeleted = existing.first['deleted'] == 1 ? 0 : 1;
    await _db.db.update('favorites', {'deleted': nowDeleted, 'updated_at': nowIso(), 'dirty': 1},
        where: 'id = ?', whereArgs: [existing.first['id']]);
    _db.notify('favorites');
    _db.onLocalWrite?.call();
    return nowDeleted == 0;
  }
}
