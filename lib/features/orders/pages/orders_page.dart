import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/order.dart';
import '../../../data/repositories/order_repository.dart';
import '../../auth/session_x.dart';
import '../../home/widgets/shell_scope.dart';
import '../widgets/order_card.dart';

/// Client: "My orders". Professional: "Requests" received.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key, required this.asProvider});
  final bool asProvider;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final repo = sl<OrderRepository>();
    return BlocProvider(
      create: (_) => DataCubit<List<Order>>(
        () => asProvider ? repo.receivedBy(me.id) : repo.placedBy(me.id),
        refreshOn: [repo.changes],
      ),
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          body: Column(children: [
            BlocBuilder<DataCubit<List<Order>>, DataState<List<Order>>>(
              builder: (context, state) => _header(context, state.data),
            ),
            Expanded(
              child: DataView<List<Order>>(builder: (context, orders) {
                final open = orders.where((o) => o.status.isOpen).toList();
                final done = orders.where((o) => !o.status.isOpen).toList();
                return TabBarView(children: [_list(context, open), _list(context, done)]);
              }),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, List<Order>? orders) {
    final list = orders ?? const <Order>[];
    final open = list.where((o) => o.status.isOpen).length;
    final completed = list.where((o) => o.status == OrderStatus.completed).toList();
    final amount = completed.fold<double>(0, (sum, o) => sum + o.total);
    String v(Object x) => orders == null ? '–' : '$x';
    return GradientHeader(
      title: asProvider ? 'requests' : 'myOrders',
      subtitle: context.tr(asProvider ? 'requestsSubtitle' : 'ordersSubtitle'),
      bottom: Column(children: [
        Row(children: [
          Expanded(flex: 2, child: HeaderStat(value: v(open), label: 'active', icon: Icons.timelapse_rounded)),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: HeaderStat(value: v(completed.length), label: 'statDone', icon: Icons.check_circle_outline_rounded)),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: HeaderStat(
              value: orders == null ? '–' : Formatters.compactPrice(amount),
              label: asProvider ? 'totalEarned' : 'totalSpent',
              icon: Icons.payments_outlined,
            ),
          ),
        ]),
        const SizedBox(height: 14),
        HeaderTabBar(tabs: [context.tr('active'), context.tr('history')]),
      ]),
    );
  }

  Widget _list(BuildContext context, List<Order> orders) {
    if (orders.isEmpty) {
      final shell = asProvider ? null : ShellScope.of(context);
      return EmptyState(
        title: asProvider ? 'noRequests' : 'noOrders',
        message: asProvider ? 'noRequestsHint' : 'noOrdersHint',
        icon: Icons.receipt_long_outlined,
        actionLabel: 'explore',
        onAction: shell == null ? null : () => shell.goToTab(1),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => OrderCard(
        order: orders[i],
        asProvider: asProvider,
        onStatus: (s) async {
          final me = context.me.id;
          if (s == OrderStatus.cancelled || s == OrderStatus.declined) {
            if (!await confirmDialog(context, title: 'confirmStatusQ', danger: true)) return;
          }
          try {
            await sl<OrderRepository>().changeStatus(orders[i], s, actorId: me);
            if (context.mounted) showSnack(context, 'status_${s.name}');
          } on AppException catch (e) {
            if (context.mounted) showSnack(context, e.message, error: true);
          }
        },
      ),
    );
  }
}
