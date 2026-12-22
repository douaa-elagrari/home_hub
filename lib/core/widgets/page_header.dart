import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

/// Gradient page header shared by the main tabs (same style as the home
/// header): title, optional subtitle, trailing action and a bottom slot for
/// a search box, stats or tabs.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key, required this.title, this.subtitle, this.trailing, this.bottom, this.center});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? bottom;

  /// Replaces the title block (used by the profile header).
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: dark ? AppColors.darkGradient : AppColors.primaryGradient,
        borderRadius: const BorderRadiusDirectional.only(bottomStart: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 14, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (canPop)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: BackButton(color: Colors.white, onPressed: () => Navigator.of(context).maybePop()),
            ),
          Expanded(
            child: center ??
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr(title), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(subtitle!, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 14)),
                  ],
                ]),
          ),
          ?trailing,
        ]),
        if (bottom != null) ...[const SizedBox(height: 18), bottom!],
      ]),
    );
  }
}

/// White rounded search box for a [GradientHeader].
class HeaderSearchField extends StatelessWidget {
  const HeaderSearchField({super.key, required this.controller, required this.onChanged, this.onClear});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      maxLength: 80,
      decoration: InputDecoration(
        counterText: '',
        hintText: context.tr('searchHint'),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: onClear == null ? null : IconButton(icon: const Icon(Icons.close), onPressed: onClear),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: border,
        enabledBorder: border,
        focusedBorder: border,
      ),
    );
  }
}

/// Pill-shaped tab bar that sits on a gradient header.
class HeaderTabBar extends StatelessWidget {
  const HeaderTabBar({super.key, required this.tabs});
  final List<String> tabs;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).brightness == Brightness.dark ? AppColors.navyDeep : AppColors.primary;
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(16)),
      child: TabBar(
        tabs: [for (final t in tabs) Tab(text: t)],
        indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: primary,
        unselectedLabelColor: Colors.white,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, fontFamily: 'Inter'),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, fontFamily: 'Inter'),
        splashBorderRadius: BorderRadius.circular(12),
        overlayColor: WidgetStatePropertyAll(Colors.white.withValues(alpha: 0.08)),
      ),
    );
  }
}

/// Small translucent figure tile for a [GradientHeader] (e.g. "3 Active").
class HeaderStat extends StatelessWidget {
  const HeaderStat({super.key, required this.value, required this.label, this.icon});
  final String value;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) ...[Icon(icon, size: 15, color: AppColors.accent), const SizedBox(width: 5)],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(value, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
          const SizedBox(height: 2),
          Text(context.tr(label), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontWeight: FontWeight.w500)),
        ]),
      );
}

/// Friendly empty state with a soft circular icon and an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.message, required this.icon, this.actionLabel, this.onAction});
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.08), shape: BoxShape.circle),
            child: Icon(icon, size: 44, color: theme.colorScheme.primary.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 18),
          Text(context.tr(title), textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(context.tr(message), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.explore_outlined), label: Text(context.tr(actionLabel!))),
          ],
        ]),
      ),
    );
  }
}
