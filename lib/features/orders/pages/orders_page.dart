import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/order.dart';
import '../../../data/repositories/order_repository.dart';
import '../../auth/session_x.dart';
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
          appBar: AppBar(
            title: Text(context.tr(asProvider ? 'requests' : 'myOrders')),
            bottom: TabBar(tabs: [Tab(text: context.tr('active')), Tab(text: context.tr('history'))]),
          ),
          body: DataView<List<Order>>(builder: (context, orders) {
            final open = orders.where((o) => o.status.isOpen).toList();
            final done = orders.where((o) => !o.status.isOpen).toList();
            return TabBarView(children: [_list(context, open), _list(context, done)]);
          }),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Order> orders) {
    if (orders.isEmpty) return EmptyView(message: asProvider ? 'noRequests' : 'noOrders', icon: Icons.receipt_long_outlined);
    return ListView.separated(
      padding: const EdgeInsets.all(16),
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
