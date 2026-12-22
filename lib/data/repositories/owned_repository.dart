import '../../core/errors/app_exception.dart';
import '../../core/utils/ids.dart';
import '../local/app_database.dart';
import '../models/app_user.dart';
import '../models/entity.dart';

/// Generic CRUD for tables whose rows belong to one user (`owner_id`).
///
/// Every mutation requires the acting user's id and is rejected when that
/// user does not own the row, so authorisation does not rely on the UI.
class OwnedRepository<T extends Entity> {
  OwnedRepository(this.db, this.table, this.fromMap, {this.defaultOrder = 'created_at DESC', this.writers});

  final AppDatabase db;
  final String table;
  final T Function(Map<String, Object?>) fromMap;
  final String defaultOrder;

  /// Roles allowed to create rows in this table (null = any signed-in user).
  /// Checked against the stored profile, never against UI state.
  final Set<UserRole>? writers;

  Future<void> _checkRole(String actorId) async {
    final allowed = writers;
    if (allowed == null) return;
    final row = await db.byId('profiles', actorId);
    if (row == null || !allowed.contains(UserRole.parse(row['role']))) {
      throw const PermissionDeniedException('errorRoleNotAllowed');
    }
  }

  /// Emits whenever this table changes (local write or sync pull).
  Stream<void> get changes => db.changes.where((t) => t == table);

  Future<List<T>> list({String? where, List<Object?> args = const [], String? orderBy, int? limit}) async {
    final rows = await db.rows(table, where: where, args: args, orderBy: orderBy ?? defaultOrder, limit: limit);
    return rows.map(fromMap).toList();
  }

  Future<List<T>> byOwner(String ownerId) => list(where: 'owner_id = ?', args: [ownerId]);

  Future<T?> byId(String id) async {
    final r = await db.byId(table, id);
    return r == null ? null : fromMap(r);
  }

  /// Inserts [values] owned by [actorId]. Returns the new id.
  Future<String> create(Map<String, Object?> values, {required String actorId}) async {
    await _checkRole(actorId);
    final id = (values['id'] as String?) ?? newId();
    await db.insertEntity(table, {...values, 'id': id, 'owner_id': actorId});
    return id;
  }

  Future<void> update(String id, Map<String, Object?> values, {required String actorId}) async {
    final clean = Map<String, Object?>.from(values)
      ..remove('id')
      ..remove('owner_id');
    final n = await db.updateEntity(table, id, clean, actorId: actorId);
    if (n == 0) throw const PermissionDeniedException();
  }

  Future<void> delete(String id, {required String actorId}) async {
    final n = await db.softDelete(table, id, actorId: actorId);
    if (n == 0) throw const PermissionDeniedException();
  }

  /// Simple case-insensitive search across [columns].
  Future<List<T>> search(String query, List<String> columns, {String? where, List<Object?> args = const [], int? limit}) {
    final q = query.trim();
    if (q.isEmpty) return list(where: where, args: args, limit: limit);
    final like = '%${q.replaceAll('%', r'\%').replaceAll('_', r'\_')}%';
    final searchClause = columns.map((c) => "$c LIKE ? ESCAPE '\\'").join(' OR ');
    final full = where == null ? searchClause : '($where) AND ($searchClause)';
    return list(where: full, args: [...args, ...List.filled(columns.length, like)], limit: limit);
  }
}
