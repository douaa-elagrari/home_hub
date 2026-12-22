import 'package:flutter/material.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../data/sync/sync_status.dart';

/// Shows local/remote synchronisation state with a "sync now" action.
class SyncTile extends StatelessWidget {
  const SyncTile({super.key});

  @override
  Widget build(BuildContext context) {
    final engine = sl<SyncEngine>();
    return ValueListenableBuilder<SyncStatus>(
      valueListenable: engine.status,
      builder: (context, s, _) {
        final (icon, color, label) = switch (s.phase) {
          SyncPhase.localOnly => (Icons.phone_android, AppColors.warning, 'syncLocalOnly'),
          SyncPhase.waitingForAccount => (Icons.cloud_queue, AppColors.warning, 'syncWaiting'),
          SyncPhase.syncing => (Icons.sync, AppColors.primaryLight, 'syncing'),
          SyncPhase.idle => (Icons.cloud_done_outlined, AppColors.success, 'syncUpToDate'),
          SyncPhase.error => (Icons.cloud_off_outlined, AppColors.danger, s.message ?? 'syncFailed'),
        };
        final details = [
          if (s.pending > 0) context.tr('pendingChanges', {'n': s.pending}),
          if (s.lastSyncedAt != null) context.tr('lastSync', {'t': Formatters.dateTime(s.lastSyncedAt!.toUtc().toIso8601String(), locale: context.langCode)}),
        ].join(' • ');
        return ListTile(
          leading: Icon(icon, color: color),
          title: Text(context.tr(label)),
          subtitle: details.isEmpty ? null : Text(details),
          trailing: s.phase == SyncPhase.syncing
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
              : IconButton(tooltip: context.tr('syncNow'), icon: const Icon(Icons.refresh), onPressed: engine.syncNow),
        );
      },
    );
  }
}
