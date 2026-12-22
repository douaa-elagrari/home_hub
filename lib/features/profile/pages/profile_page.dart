import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../auth/cubit/session_cubit.dart';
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
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Text(context.tr(title).toUpperCase(), style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary, letterSpacing: 1)),
            ),
            Card(child: Column(children: children)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('profile'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Column(children: [
              AppAvatar(image: user.avatar, name: user.displayName, radius: 52),
              const SizedBox(height: 12),
              Text(user.displayName, style: theme.textTheme.headlineSmall),
              Text('@${user.username} • ${context.tr('role_${user.role.name}')}', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 20),
            ]),
            section('account', [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(context.tr('editProfile')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(const EditProfilePage()),
              ),
              if (user.role.isPro)
                ListTile(
                  leading: const Icon(Icons.visibility_outlined),
                  title: Text(context.tr('viewPublicProfile')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(ProviderDetailPage(providerId: user.id)),
                ),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: Text(context.tr('notifications')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(const NotificationsPage()),
              ),
              ListTile(
                leading: const Icon(Icons.password_outlined),
                title: Text(context.tr('changePassword')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(const ChangePasswordPage()),
              ),
            ]),
            section('preferences', [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(context.tr('darkMode')),
                value: settings.themeMode == ThemeMode.dark || (settings.themeMode == ThemeMode.system && theme.brightness == Brightness.dark),
                onChanged: (v) => context.read<SettingsCubit>().setTheme(v ? ThemeMode.dark : ThemeMode.light),
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(context.tr('language')),
                subtitle: Text(context.tr('lang_${settings.locale?.languageCode ?? 'system'}')),
                onTap: () => _pickLanguage(context),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(context.tr('inAppNotifications')),
                value: settings.notificationsEnabled,
                onChanged: context.read<SettingsCubit>().setNotifications,
              ),
            ]),
            section('dataSync', const [SyncTile()]),
            section('session', [
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text(context.tr('logout')),
                onTap: () async {
                  if (await confirmDialog(context, title: 'logoutQ', confirm: 'logout')) {
                    if (context.mounted) await context.read<SessionCubit>().signOut();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
                title: Text(context.tr('deleteAccount'), style: const TextStyle(color: AppColors.danger)),
                onTap: () => _deleteAccount(context),
              ),
            ]),
            Center(child: Text('HomeHub 2.0', style: theme.textTheme.bodySmall)),
            const SizedBox(height: 24),
          ]),
        ),
      ),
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
