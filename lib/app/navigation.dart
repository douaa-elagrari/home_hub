import 'package:flutter/material.dart';

import '../data/models/app_user.dart';

/// Named routes for top-level destinations.
class AppRoutes {
  const AppRoutes._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const client = '/client';
  static const pro = '/pro';

  static String homeFor(AppUser user) => user.role.isPro ? pro : client;
}

extension NavigationX on BuildContext {
  Future<T?> push<T>(Widget page) => Navigator.of(this).push<T>(MaterialPageRoute(builder: (_) => page));

  /// Clears the stack (used after sign-in / sign-out).
  void goTo(String route, {Object? arguments}) =>
      Navigator.of(this).pushNamedAndRemoveUntil(route, (_) => false, arguments: arguments);
}
