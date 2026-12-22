import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/security/sanitizer.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/review_repository.dart';

enum ExploreCategory { professionals, agencies, products }

class ExploreState extends Equatable {
  const ExploreState({
    this.category = ExploreCategory.professionals,
    this.query = '',
    this.people = const [],
    this.products = const [],
    this.ratings = const {},
    this.loading = true,
  });

  final ExploreCategory category;
  final String query;
  final List<AppUser> people;
  final List<Product> products;
  final Map<String, RatingSummary> ratings;
  final bool loading;

  ExploreState copyWith({ExploreCategory? category, String? query, List<AppUser>? people, List<Product>? products, Map<String, RatingSummary>? ratings, bool? loading}) =>
      ExploreState(
        category: category ?? this.category,
        query: query ?? this.query,
        people: people ?? this.people,
        products: products ?? this.products,
        ratings: ratings ?? this.ratings,
        loading: loading ?? this.loading,
      );

  @override
  List<Object?> get props => [category, query, people, products, ratings, loading];
}

/// Search across professionals, agencies and products (debounced).
class ExploreCubit extends Cubit<ExploreState> {
  ExploreCubit(this._profiles, this._products, this._reviews) : super(const ExploreState()) {
    _subs.addAll([
      _profiles.changes.listen((_) => _run()),
      _products.changes.listen((_) => _run()),
      _reviews.changes.listen((_) => _run()),
    ]);
    _run();
  }

  final ProfileRepository _profiles;
  final ProductRepository _products;
  final ReviewRepository _reviews;
  final _subs = <StreamSubscription<void>>[];
  Timer? _debounce;

  void setCategory(ExploreCategory c) {
    emit(state.copyWith(category: c, loading: true));
    _run();
  }

  void search(String q, {ExploreCategory? category}) {
    emit(state.copyWith(query: Sanitizer.singleLine(q, maxLength: 80), category: category));
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _run);
  }

  Future<void> _run() async {
    final q = state.query;
    final ratings = await _reviews.summaries();
    switch (state.category) {
      case ExploreCategory.professionals:
      case ExploreCategory.agencies:
        final role = state.category == ExploreCategory.agencies ? UserRole.company : UserRole.freelancer;
        final people = await _profiles.professionals(role: role, query: q);
        people.sort((a, b) => (ratings[b.id]?.average ?? 0).compareTo(ratings[a.id]?.average ?? 0));
        if (!isClosed) emit(state.copyWith(people: people, ratings: ratings, loading: false));
      case ExploreCategory.products:
        final products = await _products.find(q);
        if (!isClosed) emit(state.copyWith(products: products, ratings: ratings, loading: false));
    }
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
