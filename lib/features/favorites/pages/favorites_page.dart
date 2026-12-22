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

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('favorites')),
          bottom: TabBar(tabs: [Tab(text: context.tr('cat_professionals')), Tab(text: context.tr('cat_products'))]),
        ),
        body: BlocBuilder<FavoritesCubit, FavoritesState>(
          builder: (context, fav) => TabBarView(children: [
            _ProvidersTab(ids: fav.providers),
            _ProductsTab(ids: fav.products),
          ]),
        ),
      ),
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
    if (ids.isEmpty) return const EmptyView(message: 'noFavorites', icon: Icons.favorite_border);
    return FutureBuilder(
      future: _load(),
      builder: (context, snap) {
        if (!snap.hasData) return const LoadingView();
        final (users, ratings) = snap.data!;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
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
    if (ids.isEmpty) return const EmptyView(message: 'noFavorites', icon: Icons.favorite_border);
    return FutureBuilder(
      future: _load(),
      builder: (context, snap) {
        if (!snap.hasData) return const LoadingView();
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snap.data!.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisExtent: 250, crossAxisSpacing: 12, mainAxisSpacing: 12),
          itemBuilder: (_, i) => ProductCard(product: snap.data![i]),
        );
      },
    );
  }
}
