import 'package:flutter/material.dart';

import '../core/widgets/adaptive_shell.dart';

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
  /// Pushes a detail page; on wide screens it is shown in a centred column.
  Future<T?> push<T>(Widget page) =>
      Navigator.of(this).push<T>(MaterialPageRoute(builder: (_) => _Readable(page)));

  /// Clears the stack (used after sign-in / sign-out).
  void goTo(String route, {Object? arguments}) =>
      Navigator.of(this).pushNamedAndRemoveUntil(route, (_) => false, arguments: arguments);
}

class _Readable extends StatelessWidget {
  const _Readable(this.page);
  final Widget page;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < kWideLayout) return page;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ContentWidth(child: page),
    );
  }
}
