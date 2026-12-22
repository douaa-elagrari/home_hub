import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/cubit/session_cubit.dart';
import '../features/auth/pages/forgot_password_page.dart';
import '../features/auth/pages/sign_in_page.dart';
import '../features/auth/pages/sign_up_page.dart';
import '../features/home/pages/client_shell.dart';
import '../features/onboarding/pages/onboarding_page.dart';
import '../features/onboarding/pages/splash_page.dart';
import '../features/onboarding/pages/welcome_page.dart';
import '../features/pro/pages/pro_shell.dart';
import 'navigation.dart';

class AppRouter {
  const AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      AppRoutes.splash => const SplashPage(),
      AppRoutes.onboarding => const OnboardingPage(),
      AppRoutes.welcome => const WelcomePage(),
      AppRoutes.signIn => SignInPage(proMode: settings.arguments == true),
      AppRoutes.signUp => SignUpPage(proMode: settings.arguments == true),
      AppRoutes.forgotPassword => const ForgotPasswordPage(),
      AppRoutes.client => const _Guard(pro: false, child: ClientShell()),
      AppRoutes.pro => const _Guard(pro: true, child: ProShell()),
      _ => const WelcomePage(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}

/// Route guard: protected shells are only reachable with a valid session
/// and the matching role; anything else is sent back to the welcome page.
class _Guard extends StatelessWidget {
  const _Guard({required this.pro, required this.child});
  final bool pro;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SessionCubit, SessionState>(
      listenWhen: (a, b) => b.status == SessionStatus.signedOut,
      listener: (context, _) => context.goTo(AppRoutes.welcome),
      builder: (context, state) {
        final user = state.user;
        if (user == null || user.role.isPro != pro) {
          // Sign-out is already handled by the listener; redirect only once.
          if (state.status == SessionStatus.signedOut) return const Scaffold(body: SizedBox.shrink());
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.goTo(user == null ? AppRoutes.welcome : AppRoutes.homeFor(user));
          });
          return const Scaffold(body: SizedBox.shrink());
        }
        return child;
      },
    );
  }
}
