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

  // Screenshots of the current app, shown inside a phone frame.
  static const _slides = [
    ('onb1Title', 'onb1Body', 'assets/images/onboarding_home.jpg'),
    ('onb2Title', 'onb2Body', 'assets/images/onboarding_products.jpg'),
    ('onb3Title', 'onb3Body', 'assets/images/onboarding_dashboard.jpg'),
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

  void _next() => _controller.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(builder: (context, box) {
        // Landscape phones, tablets and resized browser windows get a
        // side-by-side layout; portrait phones keep the curved header.
        final sideBySide = box.maxWidth >= 640 && box.maxWidth > box.maxHeight * 0.9;
        return sideBySide ? _wide(context, box) : _tall(context, box);
      }),
    );
  }

  Widget _tall(BuildContext context, BoxConstraints box) {
    final h = box.maxHeight;
    final compact = h < 640;
    return Column(children: [
      Expanded(
        child: PageView.builder(
          controller: _controller,
          itemCount: _slides.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) {
            final s = _slides[i];
            return Column(children: [
              Expanded(
                child: ClipPath(
                  clipper: _CurveClipper(),
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
                    padding: EdgeInsets.fromLTRB(24, (h * 0.04).clamp(12, 40), 24, compact ? 44 : 64),
                    child: SafeArea(
                      bottom: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 560),
                          child: _PhoneFrame(image: s.$3),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(28, compact ? 4 : 12, 28, compact ? 8 : 20),
                  child: _SlideText(title: s.$1, body: s.$2, compact: compact),
                ),
              ),
            ]);
          },
        ),
      ),
      _controls(context),
    ]);
  }

  Widget _wide(BuildContext context, BoxConstraints box) {
    final theme = Theme.of(context);
    return Row(children: [
      Expanded(
        child: Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
          padding: const EdgeInsets.all(24),
          child: SafeArea(
            right: false,
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 620),
                  child: _PhoneFrame(image: _slides[i].$3),
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: SafeArea(
          left: false,
          child: Column(children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: _SlideText(
                        key: ValueKey(_index),
                        title: _slides[_index].$1,
                        body: _slides[_index].$2,
                        compact: box.maxHeight < 500,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _controls(context),
          ]),
        ),
      ),
    ]);
  }

  Widget _controls(BuildContext context) {
    final theme = Theme.of(context);
    final last = _index == _slides.length - 1;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
            onPressed: last ? _finish : _next,
            child: Text(context.tr(last ? 'getStarted' : 'next')),
          ),
        ]),
      ),
    );
  }
}

class _SlideText extends StatelessWidget {
  const _SlideText({super.key, required this.title, required this.body, required this.compact, this.style});
  final String title;
  final String body;
  final bool compact;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(
        context.tr(title),
        textAlign: TextAlign.center,
        style: (style ?? (compact ? theme.textTheme.titleLarge : theme.textTheme.headlineSmall))?.copyWith(fontWeight: FontWeight.w800),
      ),
      SizedBox(height: compact ? 6 : 12),
      Text(
        context.tr(body),
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: (compact ? theme.textTheme.bodyMedium : theme.textTheme.bodyLarge)?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    ]);
  }
}

/// A phone mock-up around an app screenshot. The screenshots include a
/// status bar, so the camera pill sits in it and never hides app content.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.image});
  final String image;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 390 / 891,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          final bezel = (w * 0.025).clamp(4.0, 9.0);
          final radius = w * 0.13;
          return Container(
            padding: EdgeInsets.all(bezel),
            decoration: BoxDecoration(
              color: const Color(0xFF0B0F1E),
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 30, offset: const Offset(0, 14))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius - bezel),
              child: LayoutBuilder(builder: (context, inner) {
                final iw = inner.maxWidth;
                return Stack(fit: StackFit.expand, children: [
                  Image.asset(
                    image,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFF1F3FA)),
                  ),
                  Positioned(
                    top: iw * 0.028,
                    left: iw * 0.35,
                    right: iw * 0.35,
                    height: iw * 0.075,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(iw * 0.04)),
                    ),
                  ),
                ]);
              }),
            ),
          );
        }),
      );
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
