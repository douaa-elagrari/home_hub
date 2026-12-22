import 'entity.dart';

/// A rating left by a user (owner) on a professional (provider).
class Review extends Entity {
  const Review({
    required this.id,
    required this.ownerId,
    required this.providerId,
    required this.rating,
    this.comment = '',
    this.reviewerName = '',
    this.createdAt = '',
  });

  @override
  final String id;
  final String ownerId;
  final String providerId;
  final double rating;
  final String comment;
  final String reviewerName; // joined from profiles, not stored
  final String createdAt;

  factory Review.fromMap(Map<String, Object?> m) => Review(
        id: str(m['id']),
        ownerId: str(m['owner_id']),
        providerId: str(m['provider_id']),
        rating: toDouble(m['rating']),
        comment: str(m['comment']),
        reviewerName: str(m['reviewer_name']),
        createdAt: str(m['created_at']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'provider_id': providerId,
        'rating': rating,
        'comment': comment,
      };
}

class RatingSummary {
  const RatingSummary(this.average, this.count);
  final double average;
  final int count;
  static const empty = RatingSummary(0, 0);
}
