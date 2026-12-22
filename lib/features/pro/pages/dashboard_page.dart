import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../auth/session_x.dart';
import '../../catalog/pages/provider_detail_page.dart';
import '../../chatbot/pages/chat_page.dart';
import '../../home/widgets/home_header.dart';
import '../../home/widgets/shell_scope.dart';
import '../forms/document_form_page.dart';
import '../forms/offer_form_page.dart';
import '../forms/product_form_page.dart';
import '../forms/project_form_page.dart';
import '../forms/service_form_page.dart';

class DashboardData {
  const DashboardData(this.orders, this.rating, this.services, this.projects, this.offers);
  final Map<OrderStatus, int> orders;
  final RatingSummary rating;
  final int services;
  final int projects;
  final int offers;
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    Future<DashboardData> load() async => DashboardData(
          await sl<OrderRepository>().statsFor(me.id),
          await sl<ReviewRepository>().summary(me.id),
          (await sl<ServiceRepository>().byOwner(me.id)).length,
          (await sl<ProjectRepository>().byOwner(me.id)).length,
          (await sl<OfferRepository>().active(ownerId: me.id)).length,
        );

    return BlocProvider(
      create: (_) => DataCubit<DashboardData>(load, refreshOn: [
        sl<OrderRepository>().changes,
        sl<ReviewRepository>().changes,
        sl<ServiceRepository>().changes,
        sl<ProjectRepository>().changes,
        sl<OfferRepository>().changes,
      ]),
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          tooltip: context.tr('assistant'),
          onPressed: () => context.push(const ChatPage()),
          child: const Icon(Icons.chat_bubble_outline),
        ),
        body: ListView(padding: EdgeInsets.zero, children: [
          const HomeHeader(),
          DataView<DashboardData>(builder: (context, d) {
            final stats = [
              ('pendingRequests', '${d.orders[OrderStatus.pending] ?? 0}', Icons.hourglass_top, AppColors.warning, () => ShellScope.of(context)?.goToTab(2)),
              ('activeJobs', '${d.orders[OrderStatus.accepted] ?? 0}', Icons.work_outline, AppColors.primaryLight, () => ShellScope.of(context)?.goToTab(2)),
              ('completedJobs', '${d.orders[OrderStatus.completed] ?? 0}', Icons.verified_outlined, AppColors.success, () => ShellScope.of(context)?.goToTab(2)),
              ('rating', d.rating.count == 0 ? '–' : d.rating.average.toStringAsFixed(1), Icons.star_outline, AppColors.accent,
                  () => context.push(ProviderDetailPage(providerId: me.id))),
              ('services', '${d.services}', Icons.home_repair_service_outlined, AppColors.primary, () => ShellScope.of(context)?.goToTab(1)),
              ('activeOffers', '${d.offers}', Icons.local_offer_outlined, AppColors.danger, () => ShellScope.of(context)?.goToTab(1)),
            ];
            final actions = [
              ('addService', Icons.home_repair_service_outlined, () => const ServiceFormPage()),
              ('addProject', Icons.photo_library_outlined, () => const ProjectFormPage()),
              ('addOffer', Icons.local_offer_outlined, () => const OfferFormPage()),
              ('addDocument', Icons.description_outlined, () => const DocumentFormPage()),
              if (me.role == UserRole.company) ('addProduct', Icons.chair_outlined, () => const ProductFormPage()),
            ];
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionHeader(title: 'overview'),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: stats.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 100, crossAxisSpacing: 12, mainAxisSpacing: 12),
                  itemBuilder: (_, i) {
                    final s = stats[i];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: s.$5,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Icon(s.$3, color: s.$4, size: 20),
                              const Spacer(),
                              Text(s.$2, style: Theme.of(context).textTheme.headlineSmall),
                            ]),
                            const Spacer(),
                            Text(context.tr(s.$1), style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                const SectionHeader(title: 'quickActions'),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final a in actions) ActionChip(avatar: Icon(a.$2, size: 18), label: Text(context.tr(a.$1)), onPressed: () => context.push(a.$3())),
                ]),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.visibility_outlined),
                    title: Text(context.tr('viewPublicProfile')),
                    subtitle: Text(context.tr('viewPublicProfileHint')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(ProviderDetailPage(providerId: me.id)),
                  ),
                ),
              ]),
            );
          }),
        ]),
      ),
    );
  }
}
