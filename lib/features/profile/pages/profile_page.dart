import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/order.dart';
import '../../../data/models/review.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../auth/cubit/session_cubit.dart';
import '../../catalog/cubit/favorites_cubit.dart';
import '../../catalog/pages/provider_detail_page.dart';
import '../../notifications/pages/notifications_page.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../widgets/sync_tile.dart';
import 'change_password_page.dart';
import 'edit_profile_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<SessionCubit, AppUser?>((c) => c.state.user);
    if (user == null) return const SizedBox.shrink();
    final settings = context.watch<SettingsCubit>().state;
    final theme = Theme.of(context);

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, bottom: 8),
              child: Text(context.tr(title).toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) Divider(height: 1, indent: 66, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.12)),
                  children[i],
                ],
              ]),
            ),
          ]),
        );

    final darkOn = settings.themeMode == ThemeMode.dark || (settings.themeMode == ThemeMode.system && theme.brightness == Brightness.dark);

    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        _ProfileHeader(user: user),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                section('account', [
                  _Tile(icon: Icons.edit_outlined, color: AppColors.indigo, title: 'editProfile', onTap: () => context.push(const EditProfilePage())),
                  if (user.role.isPro)
                    _Tile(
                      icon: Icons.visibility_outlined,
                      color: const Color(0xFF0D9488),
                      title: 'viewPublicProfile',
                      subtitle: context.tr('viewPublicProfileHint'),
                      onTap: () => context.push(ProviderDetailPage(providerId: user.id)),
                    ),
                  _Tile(icon: Icons.notifications_outlined, color: AppColors.accent, title: 'notifications', onTap: () => context.push(const NotificationsPage())),
                  _Tile(icon: Icons.lock_outline, color: const Color(0xFF7C3AED), title: 'changePassword', onTap: () => context.push(const ChangePasswordPage())),
                ]),
                section('preferences', [
                  _Tile(
                    icon: Icons.dark_mode_outlined,
                    color: AppColors.navy,
                    title: 'darkMode',
                    trailing: Switch(value: darkOn, onChanged: (v) => context.read<SettingsCubit>().setTheme(v ? ThemeMode.dark : ThemeMode.light)),
                  ),
                  _Tile(
                    icon: Icons.language,
                    color: const Color(0xFF16A34A),
                    title: 'language',
                    subtitle: context.tr('lang_${settings.locale?.languageCode ?? 'system'}'),
                    onTap: () => _pickLanguage(context),
                  ),
                  _Tile(
                    icon: Icons.notifications_active_outlined,
                    color: AppColors.warning,
                    title: 'inAppNotifications',
                    trailing: Switch(value: settings.notificationsEnabled, onChanged: context.read<SettingsCubit>().setNotifications),
                  ),
                ]),
                section('dataSync', const [SyncTile()]),
                section('session', [
                  _Tile(
                    icon: Icons.logout,
                    color: theme.colorScheme.onSurfaceVariant,
                    title: 'logout',
                    onTap: () async {
                      if (await confirmDialog(context, title: 'logoutQ', confirm: 'logout')) {
                        if (context.mounted) await context.read<SessionCubit>().signOut();
                      }
                    },
                  ),
                  _Tile(
                    icon: Icons.delete_forever_outlined,
                    color: AppColors.danger,
                    title: 'deleteAccount',
                    danger: true,
                    onTap: () => _deleteAccount(context),
                  ),
                ]),
                Center(child: Text('HomeHub 2.0', style: theme.textTheme.bodySmall)),
                const SizedBox(height: 28),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  void _pickLanguage(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final code in [null, 'en', 'fr', 'ar'])
            ListTile(
              title: Text(ctx.tr('lang_${code ?? 'system'}')),
              trailing: cubit.state.locale?.languageCode == code ? const Icon(Icons.check) : null,
              onTap: () {
                cubit.setLanguage(code);
                Navigator.pop(ctx);
              },
            ),
        ]),
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final password = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('deleteAccount')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ctx.tr('deleteAccountWarning')),
          const SizedBox(height: 12),
          PasswordField(controller: password),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('delete')),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final session = context.read<SessionCubit>();
    try {
      await sl<AuthRepository>().deleteAccount(session.user!, password.text);
      await session.signOut();
    } on AppException catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    } finally {
      password.dispose();
    }
  }
}

/// Gradient header with avatar, name, role badge and a few figures.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});
  final AppUser user;

  Future<(int, int, RatingSummary)> _load() async {
    final repo = sl<OrderRepository>();
    final orders = user.role.isPro ? await repo.receivedBy(user.id) : await repo.placedBy(user.id);
    final rating = user.role.isPro ? (await sl<ReviewRepository>().summaries())[user.id] ?? RatingSummary.empty : RatingSummary.empty;
    return (orders.length, orders.where((o) => o.status == OrderStatus.completed).length, rating);
  }

  @override
  Widget build(BuildContext context) {
    final fav = context.watch<FavoritesCubit>().state;
    return GradientHeader(
      title: 'profile',
      trailing: IconButton(
        tooltip: context.tr('editProfile'),
        onPressed: () => context.push(const EditProfilePage()),
        style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.14)),
        icon: const Icon(Icons.edit_outlined, color: Colors.white),
      ),
      center: Row(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: AppAvatar(image: user.avatar, name: user.displayName, radius: 36),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('@${user.username}', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              _Badge(icon: user.role.isPro ? Icons.verified_outlined : Icons.person_outline, text: context.tr('role_${user.role.name}'), accent: true),
              if (user.city.isNotEmpty) _Badge(icon: Icons.location_on_outlined, text: user.city),
            ]),
          ]),
        ),
      ]),
      bottom: FutureBuilder(
        future: _load(),
        builder: (context, snap) {
          final d = snap.data;
          return Row(children: [
            Expanded(child: HeaderStat(value: d == null ? '–' : '${d.$1}', label: user.role.isPro ? 'requests' : 'orders', icon: Icons.receipt_long_outlined)),
            const SizedBox(width: 10),
            Expanded(
              child: user.role.isPro
                  ? HeaderStat(value: d == null || d.$3.count == 0 ? '–' : d.$3.average.toStringAsFixed(1), label: 'rating', icon: Icons.star_rounded)
                  : HeaderStat(value: '${fav.providers.length + fav.products.length}', label: 'favorites', icon: Icons.favorite_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(child: HeaderStat(value: d == null ? '–' : '${d.$2}', label: 'statDone', icon: Icons.check_circle_outline_rounded)),
          ]);
        },
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.text, this.accent = false});
  final IconData icon;
  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: accent ? AppColors.accent : Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Settings row with a coloured rounded-square icon.
class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.color, required this.title, this.subtitle, this.trailing, this.onTap, this.danger = false});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(context.tr(title),
          style: TextStyle(fontWeight: FontWeight.w600, color: danger ? AppColors.danger : theme.colorScheme.onSurface)),
      subtitle: subtitle == null ? null : Text(subtitle!, style: theme.textTheme.bodySmall),
      trailing: trailing ?? (onTap == null ? null : Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant)),
    );
  }
}
