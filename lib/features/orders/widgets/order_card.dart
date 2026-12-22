import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/order.dart';

Color orderStatusColor(OrderStatus s) => switch (s) {
      OrderStatus.pending => AppColors.warning,
      OrderStatus.accepted => AppColors.primaryLight,
      OrderStatus.completed => AppColors.success,
      OrderStatus.declined || OrderStatus.cancelled => AppColors.danger,
    };

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.asProvider, required this.onStatus});
  final Order order;
  final bool asProvider;
  final void Function(OrderStatus) onStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final o = order;
    final actions = <Widget>[
      if (asProvider && o.status == OrderStatus.pending) ...[
        TextButton(onPressed: () => onStatus(OrderStatus.declined), child: Text(context.tr('decline'))),
        FilledButton(onPressed: () => onStatus(OrderStatus.accepted), child: Text(context.tr('accept'))),
      ],
      if (asProvider && o.status == OrderStatus.accepted)
        FilledButton(onPressed: () => onStatus(OrderStatus.completed), child: Text(context.tr('markCompleted'))),
      if (!asProvider && o.status.isOpen)
        TextButton(onPressed: () => onStatus(OrderStatus.cancelled), child: Text(context.tr('cancelOrder'))),
    ];
    final color = orderStatusColor(o.status);
    final date = o.scheduledFor != null
        ? Formatters.date(o.scheduledFor, locale: context.langCode)
        : Formatters.dateTime(o.createdAt, locale: context.langCode);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                    child: Icon(o.kind == OrderKind.product ? Icons.shopping_bag_outlined : Icons.home_repair_service_outlined, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(o.itemTitle, style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Row(children: [
                        Icon(asProvider ? Icons.person_outline : Icons.storefront_outlined, size: 14, color: theme.colorScheme.primary),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(o.counterpartName, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                      ]),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(label: 'status_${o.status.name}', color: color),
                ]),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(children: [
                    InfoRow(icon: Icons.event_outlined, text: date),
                    InfoRow(icon: Icons.location_on_outlined, text: o.address),
                    if (asProvider) InfoRow(icon: Icons.phone_outlined, text: o.phone),
                    if (o.note.isNotEmpty) InfoRow(icon: Icons.notes, text: o.note),
                  ]),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      o.kind == OrderKind.product ? '${context.tr('total')} · x${o.quantity}' : context.tr('total'),
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(Formatters.price(o.total), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, fontSize: 17)),
                  ]),
                  const Spacer(),
                  ...actions.expand((w) => [const SizedBox(width: 6), w]),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
