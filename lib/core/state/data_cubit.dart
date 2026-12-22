import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../errors/app_exception.dart';
import '../utils/logger.dart';

enum DataStatus { loading, ready, failure }

class DataState<T> extends Equatable {
  const DataState._(this.status, this.data, this.error);
  const DataState.loading([T? previous]) : this._(DataStatus.loading, previous, null);
  const DataState.ready(T data) : this._(DataStatus.ready, data, null);
  const DataState.failure(String error, [T? previous]) : this._(DataStatus.failure, previous, error);

  final DataStatus status;
  final T? data;
  final String? error;

  bool get isLoading => status == DataStatus.loading;

  @override
  List<Object?> get props => [status, data, error];
}

/// Generic "load something and keep it fresh" cubit.
///
/// It reloads automatically whenever one of [refreshOn] emits (local write
/// or sync pull), which keeps every screen consistent with the database.
class DataCubit<T> extends Cubit<DataState<T>> {
  DataCubit(this._loader, {List<Stream<void>> refreshOn = const []}) : super(DataState<T>.loading()) {
    for (final s in refreshOn) {
      _subs.add(s.listen((_) => load(silent: true)));
    }
    load();
  }

  final Future<T> Function() _loader;
  final _subs = <StreamSubscription<void>>[];

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(DataState<T>.loading(state.data));
    try {
      final data = await _loader();
      if (!isClosed) emit(DataState<T>.ready(data));
    } catch (e, s) {
      Log.e('DataCubit<$T> load failed', error: e, stack: s);
      if (!isClosed) emit(DataState<T>.failure(e is AppException ? e.message : 'errorGeneric', state.data));
    }
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
