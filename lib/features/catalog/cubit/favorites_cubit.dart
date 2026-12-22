import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/favorite.dart';
import '../../../data/repositories/favorite_repository.dart';

class FavoritesState extends Equatable {
  const FavoritesState({this.providers = const {}, this.products = const {}});
  final Set<String> providers;
  final Set<String> products;

  bool contains(FavoriteType t, String id) => (t == FavoriteType.provider ? providers : products).contains(id);

  @override
  List<Object?> get props => [providers, products];
}

/// Favourite ids of the signed-in user, persisted and synced. Lives at app
/// level (above the navigator) so pushed detail pages can use it too; it
/// follows the session and clears itself on sign-out.
class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit(this._repo, Stream<String?> userIds, [String? initialUserId]) : super(const FavoritesState()) {
    _userId = initialUserId;
    _repoSub = _repo.changes.listen((_) => load());
    _userSub = userIds.distinct().listen((id) {
      _userId = id;
      load();
    });
    load();
  }

  final FavoriteRepository _repo;
  String? _userId;
  late final StreamSubscription<void> _repoSub;
  late final StreamSubscription<String?> _userSub;

  Future<void> load() async {
    final uid = _userId;
    if (uid == null) {
      if (!isClosed) emit(const FavoritesState());
      return;
    }
    final p = await _repo.ids(uid, FavoriteType.provider);
    final pr = await _repo.ids(uid, FavoriteType.product);
    if (!isClosed && uid == _userId) emit(FavoritesState(providers: p, products: pr));
  }

  Future<void> toggle(FavoriteType type, String id) async {
    final uid = _userId;
    if (uid == null) return;
    await _repo.toggle(uid, type, id);
  }

  @override
  Future<void> close() async {
    await _repoSub.cancel();
    await _userSub.cancel();
    return super.close();
  }
}
