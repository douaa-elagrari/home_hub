import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';

/// Shared layout of every authentication screen.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.subtitle, required this.child, this.icon = Icons.home_rounded});

  final String title;
  final String subtitle;
  final Widget child;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      body: Stack(children: [
        Container(
          height: 290,
          decoration: BoxDecoration(
            gradient: dark ? AppColors.darkGradient : AppColors.primaryGradient,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
          ),
        ),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                child: Column(children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Navigator.canPop(context)
                        ? IconButton(
                            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                            tooltip: context.tr('back'),
                            onPressed: () => Navigator.maybePop(context),
                          )
                        : const SizedBox(height: 48),
                  ),
                  Icon(icon, color: Colors.white, size: 48),
                  const SizedBox(height: 10),
                  Text(context.tr(title), textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(context.tr(subtitle), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.4 : 0.08), blurRadius: 30, offset: const Offset(0, 10))],
                    ),
                    child: child,
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class AuthBanner extends StatelessWidget {
  const AuthBanner({super.key, required this.text, this.color = AppColors.danger, this.icon = Icons.error_outline});
  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ]),
      );
}
