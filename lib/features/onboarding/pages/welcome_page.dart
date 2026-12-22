import 'package:flutter/material.dart';

import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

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
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.signIn, arguments: false),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.engineering_outlined),
                    label: Text(context.tr('provideService')),
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.signIn, arguments: true),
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
