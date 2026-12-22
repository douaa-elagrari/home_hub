import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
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
          body: Column(children: [
            GradientHeader(
              title: 'explore',
              subtitle: context.tr('exploreSubtitle'),
              bottom: HeaderSearchField(
                controller: _search,
                onChanged: cubit.search,
                onClear: state.query.isEmpty
                    ? null
                    : () {
                        _search.clear();
                        cubit.search('');
                      },
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final c in ExploreCategory.values)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: _CategoryPill(
                        label: context.tr('cat_${c.name}'),
                        icon: _icons[c]!,
                        selected: state.category == c,
                        onTap: () => cubit.setCategory(c),
                      ),
                    ),
                ],
              ),
            ),
            if (!state.loading)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    context.tr('resultsCount', {'n': state.category == ExploreCategory.products ? state.products.length : state.people.length}),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            Expanded(child: _results(context, state)),
          ]),
        );
      },
    );
  }

  static const _icons = {
    ExploreCategory.professionals: Icons.engineering_outlined,
    ExploreCategory.agencies: Icons.apartment_outlined,
    ExploreCategory.products: Icons.chair_outlined,
  };

  Widget _results(BuildContext context, ExploreState s) {
    if (s.loading) return const LoadingView();
    if (s.category == ExploreCategory.products) {
      if (s.products.isEmpty) return const EmptyState(title: 'noResults', message: 'noResultsHint', icon: Icons.search_off_rounded);
      return GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: s.products.length,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisExtent: 250, crossAxisSpacing: 12, mainAxisSpacing: 12),
        itemBuilder: (_, i) => ProductCard(product: s.products[i]),
      );
    }
    if (s.people.isEmpty) return const EmptyState(title: 'noResults', message: 'noResultsHint', icon: Icons.search_off_rounded);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      itemCount: s.people.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => ProviderCard(user: s.people[i], rating: s.ratings[s.people[i].id] ?? RatingSummary.empty),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = selected ? Colors.white : theme.colorScheme.onSurface;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.primaryGradient : null,
            color: selected ? null : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? Colors.transparent : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.18)),
            boxShadow: selected ? [BoxShadow(color: AppColors.indigo.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))] : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: selected ? Colors.white : theme.colorScheme.primary),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
