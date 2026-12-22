import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../catalog/cubit/favorites_cubit.dart';
import '../../catalog/widgets/catalog_cards.dart';
import '../../home/widgets/shell_scope.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavoritesCubit, FavoritesState>(
      builder: (context, fav) {
        final total = fav.providers.length + fav.products.length;
        return DefaultTabController(
          length: 2,
          child: Scaffold(
            body: Column(children: [
              GradientHeader(
                title: 'favorites',
                subtitle: context.tr('savedCount', {'n': total}),
                bottom: HeaderTabBar(tabs: [
                  '${context.tr('cat_professionals')} · ${fav.providers.length}',
                  '${context.tr('cat_products')} · ${fav.products.length}',
                ]),
              ),
              Expanded(
                child: TabBarView(children: [
                  _ProvidersTab(ids: fav.providers),
                  _ProductsTab(ids: fav.products),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// Empty favourites: invites the user to the Explore tab.
class _NoFavorites extends StatelessWidget {
  const _NoFavorites();

  @override
  Widget build(BuildContext context) {
    final shell = ShellScope.of(context);
    return EmptyState(
      title: 'noFavoritesTitle',
      message: 'noFavorites',
      icon: Icons.favorite_border_rounded,
      actionLabel: 'explore',
      onAction: shell == null ? null : () => shell.goToTab(1),
    );
  }
}

class _ProvidersTab extends StatelessWidget {
  const _ProvidersTab({required this.ids});
  final Set<String> ids;

  Future<(List<AppUser>, Map<String, RatingSummary>)> _load() async {
    final users = <AppUser>[];
    for (final id in ids) {
      final u = await sl<ProfileRepository>().byId(id);
      if (u != null) users.add(u);
    }
    return (users, await sl<ReviewRepository>().summaries());
  }

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) return const _NoFavorites();
    return FutureBuilder(
      future: _load(),
      builder: (context, snap) {
        if (!snap.hasData) return const LoadingView();
        final (users, ratings) = snap.data!;
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => ProviderCard(user: users[i], rating: ratings[users[i].id] ?? RatingSummary.empty),
        );
      },
    );
  }
}

class _ProductsTab extends StatelessWidget {
  const _ProductsTab({required this.ids});
  final Set<String> ids;

  Future<List<Product>> _load() async {
    final out = <Product>[];
    for (final id in ids) {
      final p = await sl<ProductRepository>().byId(id);
      if (p != null) out.add(p);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) return const _NoFavorites();
    return FutureBuilder(
      future: _load(),
      builder: (context, snap) {
        if (!snap.hasData) return const LoadingView();
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: snap.data!.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisExtent: 250, crossAxisSpacing: 12, mainAxisSpacing: 12),
          itemBuilder: (_, i) => ProductCard(product: snap.data![i]),
        );
      },
    );
  }
}
