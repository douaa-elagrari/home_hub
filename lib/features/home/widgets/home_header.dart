import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../auth/cubit/session_cubit.dart';
import '../../notifications/pages/notifications_page.dart';

/// Gradient header with greeting, notifications bell and search box.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, this.onSearch});
  final ValueChanged<String>? onSearch;

  @override
  Widget build(BuildContext context) {
    final user = context.select<SessionCubit, String>((c) => c.state.user?.displayName ?? '');
    final avatar = context.select<SessionCubit, String?>((c) => c.state.user?.avatar);
    final userId = context.read<SessionCubit>().state.user!.id;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: dark ? AppColors.darkGradient : AppColors.primaryGradient,
        borderRadius: const BorderRadiusDirectional.only(bottomStart: Radius.circular(40)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
            child: AppAvatar(image: avatar, name: user, radius: 22, background: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('welcomeBack'), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
              Text(user, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          BlocProvider(
            create: (_) => DataCubit<int>(() => sl<NotificationRepository>().unreadCount(userId),
                refreshOn: [sl<NotificationRepository>().changes]),
            child: BlocBuilder<DataCubit<int>, DataState<int>>(
              builder: (context, s) => IconButton(
                tooltip: context.tr('notifications'),
                onPressed: () => context.push(const NotificationsPage()),
                icon: Badge(
                  isLabelVisible: (s.data ?? 0) > 0,
                  label: Text('${s.data ?? 0}'),
                  backgroundColor: AppColors.accent,
                  child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
        ]),
        if (onSearch != null) ...[
          const SizedBox(height: 20),
          TextField(
            readOnly: true,
            onTap: () => onSearch!(''),
            decoration: InputDecoration(
              hintText: context.tr('searchHint'),
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
            ),
          ),
        ],
      ]),
    );
  }
}
