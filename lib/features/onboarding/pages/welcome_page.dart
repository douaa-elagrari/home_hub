import 'package:flutter/material.dart';

import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_shell.dart';

/// Entry page: a compact chooser on phones, a landing page on wide screens.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  static void hire(BuildContext context) => Navigator.pushNamed(context, AppRoutes.signIn, arguments: false);
  static void provide(BuildContext context) => Navigator.pushNamed(context, AppRoutes.signIn, arguments: true);

  @override
  Widget build(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= kWideLayout ? const _Landing() : const _PhoneWelcome();
}

class _PhoneWelcome extends StatelessWidget {
  const _PhoneWelcome();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Image.asset('assets/images/logo.png', height: 150),
                const SizedBox(height: 24),
                Text(context.tr('welcomeTitle'), textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary)),
                const SizedBox(height: 14),
                Text(context.tr('welcomeBody'), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.home_repair_service_outlined),
                    label: Text(context.tr('hireService')),
                    onPressed: () => WelcomePage.hire(context),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.engineering_outlined),
                    label: Text(context.tr('provideService')),
                    onPressed: () => WelcomePage.provide(context),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Website landing page.
class _Landing extends StatelessWidget {
  const _Landing();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const maxW = 1180.0;
    Widget section(Widget child, {EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 40)}) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxW),
            child: Padding(padding: padding, child: child),
          ),
        );

    final features = [
      (Icons.verified_user_outlined, 'onb1Title', 'onb1Body'),
      (Icons.chair_outlined, 'onb2Title', 'onb2Body'),
      (Icons.trending_up_rounded, 'onb3Title', 'onb3Body'),
    ];

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          // ------------------------------------------------ hero
          Container(
            decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
            child: Column(children: [
              section(
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: Row(children: [
                    const Icon(Icons.home_rounded, color: Colors.white, size: 30),
                    const SizedBox(width: 10),
                    const Text('HomeHub', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    TextButton(
                      onPressed: () => WelcomePage.provide(context),
                      style: TextButton.styleFrom(foregroundColor: Colors.white70),
                      child: Text(context.tr('provideService')),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => WelcomePage.hire(context),
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.navy),
                      child: Text(context.tr('signIn')),
                    ),
                  ]),
                ),
              ),
              section(
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 40, 0, 80),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Expanded(
                      flex: 6,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(context.tr('welcomeTitle'),
                            style: const TextStyle(color: Colors.white, fontSize: 52, height: 1.1, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 18),
                        Text(context.tr('welcomeBody'),
                            style: const TextStyle(color: Colors.white70, fontSize: 19, height: 1.5)),
                        const SizedBox(height: 36),
                        Wrap(spacing: 14, runSpacing: 14, children: [
                          FilledButton.icon(
                            onPressed: () => WelcomePage.hire(context),
                            icon: const Icon(Icons.home_repair_service_outlined),
                            label: Text(context.tr('hireService')),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => WelcomePage.provide(context),
                            icon: const Icon(Icons.engineering_outlined),
                            label: Text(context.tr('provideService')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
                            ),
                          ),
                        ]),
                      ]),
                    ),
                    const SizedBox(width: 48),
                    Expanded(
                      flex: 5,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: Image.asset('assets/images/villa1_1.png', fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
          // ------------------------------------------------ features
          section(
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final f in features)
                Expanded(
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(26),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                          child: Icon(f.$1, color: theme.colorScheme.primary),
                        ),
                        const SizedBox(height: 18),
                        Text(context.tr(f.$2), style: theme.textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(context.tr(f.$3), style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
                      ]),
                    ),
                  ),
                ),
            ]),
            padding: const EdgeInsets.fromLTRB(30, 56, 30, 40),
          ),
          section(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text('© ${DateTime.now().year} HomeHub', style: theme.textTheme.bodySmall),
            ),
          ),
        ]),
      ),
    );
  }
}
