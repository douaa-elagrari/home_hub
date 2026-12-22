import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

void showSnack(BuildContext context, String key, {bool error = false, Map<String, Object?> args = const {}}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(context.tr(key, args)),
      backgroundColor: error ? AppColors.danger : AppColors.success,
    ));
}

Future<bool> confirmDialog(BuildContext context, {required String title, String? message, String confirm = 'confirm', bool danger = false}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.tr(title)),
      content: message == null ? null : Text(ctx.tr(message)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.danger) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ctx.tr(confirm)),
        ),
      ],
    ),
  );
  return res ?? false;
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.message, this.icon = Icons.inbox_outlined, this.action});

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: theme.colorScheme.primary.withValues(alpha: 0.35)),
          const SizedBox(height: 12),
          Text(context.tr(message), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyView(
        message: message,
        icon: Icons.error_outline,
        action: onRetry == null ? null : OutlinedButton(onPressed: onRetry, child: Text(context.tr('retry'))),
      );
}
