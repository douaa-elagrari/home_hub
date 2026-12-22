import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../catalog/widgets/catalog_cards.dart';
import '../../explore/cubit/explore_cubit.dart';
import '../widgets/home_header.dart';
import '../widgets/shell_scope.dart';

class HomeData {
  const HomeData(this.offers, this.pros, this.agencies, this.products, this.ratings);
  final List<Offer> offers;
  final List<AppUser> pros;
  final List<AppUser> agencies;
  final List<Product> products;
  final Map<String, RatingSummary> ratings;
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static Future<HomeData> _load() async {
    final ratings = await sl<ReviewRepository>().summaries();
    final pros = await sl<ProfileRepository>().professionals(role: UserRole.freelancer);
    pros.sort((a, b) => (ratings[b.id]?.average ?? 0).compareTo(ratings[a.id]?.average ?? 0));
    return HomeData(
      await sl<OfferRepository>().active(),
      pros.take(4).toList(),
      await sl<ProfileRepository>().professionals(role: UserRole.company, limit: 4),
      await sl<ProductRepository>().list(limit: 6),
      ratings,
    );
  }

  void _openExplore(BuildContext context, ExploreCategory c, [String q = '']) {
    context.read<ExploreCubit>().search(q, category: c);
    ShellScope.of(context)?.goToTab(1);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DataCubit<HomeData>(_load, refreshOn: [
        sl<OfferRepository>().changes,
        sl<ProfileRepository>().changes,
        sl<ProductRepository>().changes,
        sl<ReviewRepository>().changes,
      ]),
      child: Builder(builder: (context) {
        return RefreshIndicator(
          onRefresh: () => context.read<DataCubit<HomeData>>().load(silent: true),
          child: ListView(padding: EdgeInsets.zero, children: [
            HomeHeader(onSearch: (_) => _openExplore(context, ExploreCategory.professionals)),
            DataView<HomeData>(builder: (context, d) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _CategoryRow(onTap: (c) => _openExplore(context, c)),
                  const SizedBox(height: 12),
                  const _FeaturedBanner(),
                  if (d.offers.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const SectionHeader(title: 'todayOffers'),
                    SizedBox(
                      height: 160,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: d.offers.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => OfferCard(offer: d.offers[i]),
                      ),
                    ),
                  ],
                  SectionHeader(title: 'topProfessionals', action: 'seeAll', onAction: () => _openExplore(context, ExploreCategory.professionals)),
                  if (d.pros.isEmpty) const EmptyView(message: 'noResults'),
                  for (final p in d.pros)
                    Padding(padding: const EdgeInsets.only(bottom: 10), child: ProviderCard(user: p, rating: d.ratings[p.id] ?? RatingSummary.empty)),
                  if (d.products.isNotEmpty) ...[
                    SectionHeader(title: 'popularProducts', action: 'seeAll', onAction: () => _openExplore(context, ExploreCategory.products)),
                    SizedBox(
                      height: 250,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: d.products.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => SizedBox(width: 180, child: ProductCard(product: d.products[i])),
                      ),
                    ),
                  ],
                  if (d.agencies.isNotEmpty) ...[
                    SectionHeader(title: 'agencies', action: 'seeAll', onAction: () => _openExplore(context, ExploreCategory.agencies)),
                    for (final a in d.agencies)
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: ProviderCard(user: a, rating: d.ratings[a.id] ?? RatingSummary.empty)),
                  ],
                ]),
              );
            }),
          ]),
        );
      }),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.onTap});
  final ValueChanged<ExploreCategory> onTap;

  @override
  Widget build(BuildContext context) {
    final items = [
      (ExploreCategory.professionals, Icons.engineering_outlined, 'cat_professionals'),
      (ExploreCategory.agencies, Icons.apartment_outlined, 'cat_agencies'),
      (ExploreCategory.products, Icons.chair_outlined, 'cat_products'),
    ];
    final scheme = Theme.of(context).colorScheme;
    return Row(children: [
      for (final it in items)
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onTap(it.$1),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(children: [
                CircleAvatar(radius: 26, backgroundColor: scheme.primary.withValues(alpha: 0.1), child: Icon(it.$2, color: scheme.primary)),
                const SizedBox(height: 6),
                Text(context.tr(it.$3), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class _FeaturedBanner extends StatelessWidget {
  const _FeaturedBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: AppColors.primaryGradient),
      clipBehavior: Clip.antiAlias,
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(context.tr('featuredTitle'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(context.tr('featuredBody'), style: const TextStyle(color: Colors.white70), maxLines: 3, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
        const AppImage('assets/images/design_house.png', width: 120, height: 150),
      ]),
    );
  }
}
