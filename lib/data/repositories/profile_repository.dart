import '../../core/errors/app_exception.dart';
import '../local/app_database.dart';
import '../local/schema.dart';
import '../models/models.dart';

/// Public profiles (clients, freelancers, companies).
class ProfileRepository {
  ProfileRepository(this._db);

  final AppDatabase _db;
  static final _table = Schema.profiles.name;

  Stream<void> get changes => _db.changes.where((t) => t == _table);

  Future<AppUser?> byId(String id) async {
    final r = await _db.byId(_table, id);
    return r == null ? null : AppUser.fromMap(r);
  }

  Future<AppUser?> byIdentifier(String identifier) async {
    final v = identifier.trim().toLowerCase();
    final r = await _db.rows(_table, where: 'LOWER(email) = ? OR LOWER(username) = ?', args: [v, v], limit: 1);
    return r.isEmpty ? null : AppUser.fromMap(r.first);
  }

  Future<bool> emailTaken(String email) async =>
      (await _db.db.query(_table, columns: ['id'], where: 'LOWER(email) = ?', whereArgs: [email.toLowerCase()])).isNotEmpty;

  Future<bool> usernameTaken(String username) async =>
      (await _db.db.query(_table, columns: ['id'], where: 'LOWER(username) = ?', whereArgs: [username.toLowerCase()])).isNotEmpty;

  /// Professionals, optionally filtered by [role] and a text [query].
  Future<List<AppUser>> professionals({UserRole? role, String query = '', int? limit}) async {
    final where = StringBuffer("role != 'client'");
    final args = <Object?>[];
    if (role != null) {
      where.write(' AND role = ?');
      args.add(role.name);
    }
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      where.write(' AND (LOWER(full_name) LIKE ? OR LOWER(company_name) LIKE ? OR LOWER(profession) LIKE ? OR LOWER(city) LIKE ? OR LOWER(username) LIKE ?)');
      args.addAll(List.filled(5, '%$q%'));
    }
    final rows = await _db.rows(_table, where: where.toString(), args: args, orderBy: 'updated_at DESC', limit: limit);
    return rows.map(AppUser.fromMap).toList();
  }

  Future<void> insertLocal(AppUser user, {bool dirty = true}) async {
    await _db.insertEntity(_table, user.toMap());
    if (!dirty) {
      await _db.db.update(_table, {'dirty': 0}, where: 'id = ?', whereArgs: [user.id]);
    }
  }

  /// Only the profile owner can update it.
  Future<AppUser> update(AppUser user, {required String actorId}) async {
    final values = user.toMap()
      ..remove('id')
      ..remove('owner_id')
      ..remove('role') // role changes are not allowed from the client
      ..remove('created_at')
      ..remove('updated_at');
    final n = await _db.updateEntity(_table, user.id, values, actorId: actorId, ownerColumn: 'id');
    if (n == 0) throw const PermissionDeniedException();
    return (await byId(user.id))!;
  }

  Future<void> setAuthUid(String userId, String authUid) =>
      _db.updateEntity(_table, userId, {'auth_uid': authUid}, actorId: userId, ownerColumn: 'id');
}
