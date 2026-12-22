import '../../core/errors/app_exception.dart';
import '../../core/utils/ids.dart';
import '../local/app_database.dart';
import '../models/models.dart';

class ReviewRepository {
  ReviewRepository(this._db);

  final AppDatabase _db;
  Stream<void> get changes => _db.changes.where((t) => t == 'reviews');

  Future<List<Review>> forProvider(String providerId) async {
    final rows = await _db.db.rawQuery('''
      SELECT r.*, COALESCE(NULLIF(p.full_name, ''), p.username, '') AS reviewer_name
      FROM reviews r LEFT JOIN profiles p ON p.id = r.owner_id
      WHERE r.provider_id = ? AND r.deleted = 0
      ORDER BY r.updated_at DESC''', [providerId]);
    return rows.map(Review.fromMap).toList();
  }

  Future<RatingSummary> summary(String providerId) async {
    final r = await _db.db.rawQuery(
        'SELECT AVG(rating) AS a, COUNT(*) AS c FROM reviews WHERE provider_id = ? AND deleted = 0', [providerId]);
    final c = (r.first['c'] as num?)?.toInt() ?? 0;
    return c == 0 ? RatingSummary.empty : RatingSummary((r.first['a'] as num).toDouble(), c);
  }

  Future<Map<String, RatingSummary>> summaries() async {
    final rows = await _db.db.rawQuery(
        'SELECT provider_id, AVG(rating) AS a, COUNT(*) AS c FROM reviews WHERE deleted = 0 GROUP BY provider_id');
    return {
      for (final r in rows)
        r['provider_id'] as String: RatingSummary((r['a'] as num).toDouble(), (r['c'] as num).toInt()),
    };
  }

  /// One review per (user, provider): writing again updates it.
  Future<void> upsert({required String actorId, required String providerId, required double rating, required String comment}) async {
    if (actorId == providerId) throw const ValidationException('errorSelfReview');
    if (rating < 1 || rating > 5) throw const ValidationException('errorRating');
    final provider = await _db.byId('profiles', providerId);
    if (provider == null || !UserRole.parse(provider['role']).isPro) throw const PermissionDeniedException();
    final existing = await _db.db.query('reviews',
        columns: ['id'], where: 'owner_id = ? AND provider_id = ?', whereArgs: [actorId, providerId], limit: 1);
    if (existing.isEmpty) {
      await _db.insertEntity('reviews', {
        'id': newId(),
        'owner_id': actorId,
        'provider_id': providerId,
        'rating': rating,
        'comment': comment,
      });
    } else {
      await _db.db.update('reviews',
          {'rating': rating, 'comment': comment, 'deleted': 0, 'updated_at': nowIso(), 'dirty': 1},
          where: 'id = ? AND owner_id = ?', whereArgs: [existing.first['id'], actorId]);
      _db.notify('reviews');
      _db.onLocalWrite?.call();
    }
  }

  Future<void> delete(String reviewId, {required String actorId}) async {
    final n = await _db.softDelete('reviews', reviewId, actorId: actorId);
    if (n == 0) throw const PermissionDeniedException();
  }
}
