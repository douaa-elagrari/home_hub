import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/auth_repository.dart';

class AuthFormState extends Equatable {
  const AuthFormState({this.loading = false, this.error, this.user, this.lockSeconds = 0, this.info});

  final bool loading;
  final String? error; // localisation key
  final String? info;
  final AppUser? user; // set on success
  final int lockSeconds;

  @override
  List<Object?> get props => [loading, error, info, user?.id, lockSeconds];
}

/// Handles sign-in, sign-up and password-reset submissions.
class AuthFormCubit extends Cubit<AuthFormState> {
  AuthFormCubit(this._auth) : super(const AuthFormState());

  final AuthRepository _auth;
  Timer? _timer;

  Future<void> signIn(String identifier, String password) =>
      _run(() => _auth.signIn(identifier, password), lockFor: identifier);

  Future<void> signUp(SignUpData data) => _run(() => _auth.signUp(data));

  Future<void> resetPassword(String email) async {
    emit(const AuthFormState(loading: true));
    try {
      await _auth.requestPasswordReset(email);
      emit(const AuthFormState(info: 'resetSent'));
    } on AppException catch (e) {
      emit(AuthFormState(error: e.message));
    } catch (_) {
      emit(const AuthFormState(error: 'errorNetwork'));
    }
  }

  void clearError() {
    if (state.error != null && state.lockSeconds == 0) emit(const AuthFormState());
  }

  Future<void> _run(Future<AppUser> Function() action, {String? lockFor}) async {
    if (state.loading || state.lockSeconds > 0) return;
    emit(const AuthFormState(loading: true));
    try {
      final user = await action();
      emit(AuthFormState(user: user));
    } on AppException catch (e) {
      final lock = lockFor == null ? Duration.zero : _auth.lockRemaining(lockFor.toLowerCase());
      emit(AuthFormState(error: e.message, lockSeconds: lock.inSeconds));
      if (lock > Duration.zero) _countdown();
    } catch (e, s) {
      Log.e('Auth failed', error: e, stack: s);
      emit(const AuthFormState(error: 'errorGeneric'));
    }
  }

  void _countdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = state.lockSeconds - 1;
      if (left <= 0) {
        t.cancel();
        emit(const AuthFormState());
      } else {
        emit(AuthFormState(error: 'errorLocked', lockSeconds: left));
      }
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
