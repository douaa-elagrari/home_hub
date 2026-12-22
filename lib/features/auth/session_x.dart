import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_user.dart';
import 'cubit/session_cubit.dart';

extension SessionX on BuildContext {
  /// The signed-in user. Only call below the route guard.
  AppUser get me => read<SessionCubit>().user!;
  AppUser? get meOrNull => read<SessionCubit>().user;
}
