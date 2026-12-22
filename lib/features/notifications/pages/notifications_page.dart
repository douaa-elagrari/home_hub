import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../auth/session_x.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = sl<NotificationRepository>();
    final me = context.me;
    return BlocProvider(
      create: (_) => DataCubit<List<AppNotification>>(() => repo.forRecipient(me.id), refreshOn: [repo.changes]),
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('notifications')),
          actions: [
            IconButton(tooltip: context.tr('markAllRead'), icon: const Icon(Icons.done_all), onPressed: () => repo.markAllRead(me.id)),
          ],
        ),
        body: DataView<List<AppNotification>>(builder: (context, list) {
          if (list.isEmpty) return const EmptyView(message: 'noNotifications', icon: Icons.notifications_none);
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final n = list[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: n.isRead ? 0.05 : 0.15),
                  child: Icon(n.isRead ? Icons.notifications_none : Icons.notifications_active, color: Theme.of(context).colorScheme.primary),
                ),
                title: Text(context.tr(n.title), style: TextStyle(fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w700)),
                subtitle: Text('${n.body}\n${Formatters.dateTime(n.createdAt, locale: context.langCode)}'),
                isThreeLine: true,
                onTap: n.isRead ? null : () => repo.markRead(n.id, actorId: me.id),
              );
            },
          );
        }),
      ),
    );
  }
}
