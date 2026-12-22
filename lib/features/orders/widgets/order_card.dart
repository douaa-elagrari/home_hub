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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(o.kind == OrderKind.product ? Icons.shopping_bag_outlined : Icons.home_repair_service_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(o.itemTitle, style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
            StatusChip(label: 'status_${o.status.name}', color: orderStatusColor(o.status)),
          ]),
          const SizedBox(height: 8),
          InfoRow(icon: asProvider ? Icons.person_outline : Icons.storefront_outlined, text: o.counterpartName),
          InfoRow(icon: Icons.event_outlined,
              text: o.scheduledFor != null ? Formatters.date(o.scheduledFor, locale: context.langCode) : Formatters.dateTime(o.createdAt, locale: context.langCode)),
          InfoRow(icon: Icons.location_on_outlined, text: o.address),
          if (asProvider) InfoRow(icon: Icons.phone_outlined, text: o.phone),
          if (o.note.isNotEmpty) InfoRow(icon: Icons.notes, text: o.note),
          const SizedBox(height: 8),
          Row(children: [
            if (o.kind == OrderKind.product) Text('x${o.quantity}  ', style: theme.textTheme.bodyMedium),
            Text(Formatters.price(o.total), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800)),
            const Spacer(),
            ...actions.expand((w) => [w, const SizedBox(width: 6)]),
          ]),
        ]),
      ),
    );
  }
}
