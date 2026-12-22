import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/widgets.dart';
import '../../catalog/widgets/catalog_cards.dart';
import '../../../data/models/review.dart';
import '../cubit/explore_cubit.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  late final _search = TextEditingController(text: context.read<ExploreCubit>().state.query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ExploreCubit, ExploreState>(
      listenWhen: (a, b) => b.query != _search.text && a.query != b.query,
      listener: (_, s) => _search.text = s.query,
      builder: (context, state) {
        final cubit = context.read<ExploreCubit>();
        return Scaffold(
          appBar: AppBar(title: Text(context.tr('explore'))),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: cubit.search,
                textInputAction: TextInputAction.search,
                maxLength: 80,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: context.tr('searchHint'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: state.query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _search.clear();
                            cubit.search('');
                          },
                        ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                for (final c in ExploreCategory.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(context.tr('cat_${c.name}')),
                      selected: state.category == c,
                      onSelected: (_) => cubit.setCategory(c),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(child: _results(context, state)),
          ]),
        );
      },
    );
  }

  Widget _results(BuildContext context, ExploreState s) {
    if (s.loading) return const LoadingView();
    if (s.category == ExploreCategory.products) {
      if (s.products.isEmpty) return const EmptyView(message: 'noResults', icon: Icons.search_off);
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: s.products.length,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisExtent: 250, crossAxisSpacing: 12, mainAxisSpacing: 12),
        itemBuilder: (_, i) => ProductCard(product: s.products[i]),
      );
    }
    if (s.people.isEmpty) return const EmptyView(message: 'noResults', icon: Icons.search_off);
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: s.people.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => ProviderCard(user: s.people[i], rating: s.ratings[s.people[i].id] ?? RatingSummary.empty),
    );
  }
}
