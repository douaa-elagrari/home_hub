import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/navigation.dart';
import '../../../core/widgets/adaptive_shell.dart';
import '../../auth/cubit/session_cubit.dart';
import '../../settings/cubit/settings_cubit.dart';

/// Restores the session and decides where to go.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final session = context.read<SessionCubit>();
    final onboardingDone = context.read<SettingsCubit>().state.onboardingDone;
    await Future.wait([session.restore(), Future<void>.delayed(const Duration(milliseconds: 1200))]);
    if (!mounted) return;
    final user = session.user;
    if (user != null) {
      context.goTo(AppRoutes.homeFor(user));
    } else {
      // Phone-style slides are skipped on wide screens: the welcome page is
      // a full landing page there.
      final wide = MediaQuery.sizeOf(context).width >= kWideLayout;
      context.goTo(onboardingDone || wide ? AppRoutes.welcome : AppRoutes.onboarding);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Opacity(opacity: v.clamp(0, 1), child: Transform.scale(scale: v, child: child)),
          child: Image.asset('assets/images/logo.png', width: 260),
        ),
      ),
    );
  }
}
