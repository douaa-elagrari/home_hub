import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../settings/cubit/settings_cubit.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  static const _slides = [
    ('onb1Title', 'onb1Body', 'assets/images/page1.png'),
    ('onb2Title', 'onb2Body', 'assets/images/page2.png'),
    ('onb3Title', 'onb3Body', 'assets/images/house_plan.png'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<SettingsCubit>().completeOnboarding();
    if (mounted) context.goTo(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _index == _slides.length - 1;
    return Scaffold(
      body: Column(children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final s = _slides[i];
              return Column(children: [
                Expanded(
                  flex: 6,
                  child: ClipPath(
                    clipper: _CurveClipper(),
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
                      padding: const EdgeInsets.fromLTRB(40, 70, 40, 60),
                      child: Image.asset(s.$3, fit: BoxFit.contain),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(children: [
                      Text(context.tr(s.$1), textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 12),
                      Text(context.tr(s.$2), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ]),
                  ),
                ),
              ]);
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Row(children: [
              TextButton(onPressed: _finish, child: Text(context.tr('skip'))),
              const Spacer(),
              for (var i = 0; i < _slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _index ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _index ? theme.colorScheme.primary : Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: last ? _finish : () => _controller.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut),
                child: Text(context.tr(last ? 'getStarted' : 'next')),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..lineTo(0, size.height - 50)
    ..quadraticBezierTo(size.width / 2, size.height + 10, size.width, size.height - 50)
    ..lineTo(size.width, 0)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
