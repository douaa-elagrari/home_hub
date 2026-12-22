import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/security/sanitizer.dart';
import '../../../data/models/review.dart';
import '../../../data/repositories/review_repository.dart';

class ReviewsState extends Equatable {
  const ReviewsState({this.reviews = const [], this.summary = RatingSummary.empty, this.loading = true, this.submitting = false, this.message, this.isError = false});

  final List<Review> reviews;
  final RatingSummary summary;
  final bool loading;
  final bool submitting;
  final String? message;
  final bool isError;

  Review? mine(String userId) {
    for (final r in reviews) {
      if (r.ownerId == userId) return r;
    }
    return null;
  }

  ReviewsState copyWith({List<Review>? reviews, RatingSummary? summary, bool? loading, bool? submitting, String? message, bool isError = false}) =>
      ReviewsState(
        reviews: reviews ?? this.reviews,
        summary: summary ?? this.summary,
        loading: loading ?? this.loading,
        submitting: submitting ?? this.submitting,
        message: message,
        isError: isError,
      );

  @override
  List<Object?> get props => [reviews, summary.average, summary.count, loading, submitting, message, isError];
}

class ReviewsCubit extends Cubit<ReviewsState> {
  ReviewsCubit(this._repo, {required this.providerId, required this.userId}) : super(const ReviewsState()) {
    _sub = _repo.changes.listen((_) => load());
    load();
  }

  final ReviewRepository _repo;
  final String providerId;
  final String userId;
  late final StreamSubscription<void> _sub;

  Future<void> load() async {
    final list = await _repo.forProvider(providerId);
    final sum = await _repo.summary(providerId);
    if (!isClosed) emit(state.copyWith(reviews: list, summary: sum, loading: false));
  }

  Future<bool> submit(double rating, String comment) async {
    final text = Sanitizer.text(comment, maxLength: 500);
    if (rating < 1) {
      emit(state.copyWith(message: 'errorRating', isError: true));
      return false;
    }
    if (text.length < 5) {
      emit(state.copyWith(message: 'errorCommentShort', isError: true));
      return false;
    }
    emit(state.copyWith(submitting: true));
    try {
      await _repo.upsert(actorId: userId, providerId: providerId, rating: rating, comment: text);
      emit(state.copyWith(submitting: false, message: 'reviewSaved'));
      return true;
    } on AppException catch (e) {
      emit(state.copyWith(submitting: false, message: e.message, isError: true));
      return false;
    }
  }

  Future<void> delete(String id) async {
    try {
      await _repo.delete(id, actorId: userId);
      emit(state.copyWith(message: 'reviewDeleted'));
    } on AppException catch (e) {
      emit(state.copyWith(message: e.message, isError: true));
    }
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
