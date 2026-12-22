import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_user.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/sync/sync_engine.dart';

enum SessionStatus { unknown, signedOut, signedIn }

class SessionState extends Equatable {
  const SessionState._(this.status, this.user);
  const SessionState.unknown() : this._(SessionStatus.unknown, null);
  const SessionState.signedOut() : this._(SessionStatus.signedOut, null);
  const SessionState.signedIn(AppUser user) : this._(SessionStatus.signedIn, user);

  final SessionStatus status;
  final AppUser? user;

  @override
  List<Object?> get props => [status, user?.id, user?.updatedAt, user?.authUid];
}

/// App-wide authenticated user. Every feature reads the acting user from
/// here (never from a widget parameter) when it calls a repository.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this._auth, this._profiles, this._sync) : super(const SessionState.unknown()) {
    _sub = _profiles.changes.listen((_) => refresh());
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final SyncEngine _sync;
  late final StreamSubscription<void> _sub;

  AppUser? get user => state.user;

  Future<void> restore() async {
    final user = await _auth.restoreSession();
    if (user == null) {
      emit(const SessionState.signedOut());
    } else {
      emit(SessionState.signedIn(user));
      _sync.start();
    }
  }

  void signedIn(AppUser user) {
    emit(SessionState.signedIn(user));
    _sync.start();
  }

  Future<void> refresh() async {
    final current = state.user;
    if (current == null) return;
    final fresh = await _profiles.byId(current.id);
    if (fresh == null) {
      await signOut();
    } else {
      emit(SessionState.signedIn(fresh));
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    emit(const SessionState.signedOut());
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
