import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../state/data_cubit.dart';
import 'feedback.dart';

/// Renders a [DataCubit] state: spinner, error with retry, or [builder].
class DataView<T> extends StatelessWidget {
  const DataView({super.key, required this.builder, this.cubit});

  final Widget Function(BuildContext context, T data) builder;
  final DataCubit<T>? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DataCubit<T>, DataState<T>>(
      bloc: cubit,
      builder: (context, state) {
        final data = state.data;
        if (data != null) return builder(context, data);
        if (state.status == DataStatus.failure) {
          return ErrorView(
            message: state.error ?? 'errorGeneric',
            onRetry: () => (cubit ?? context.read<DataCubit<T>>()).load(),
          );
        }
        return const LoadingView();
      },
    );
  }
}
