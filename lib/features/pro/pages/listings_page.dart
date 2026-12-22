import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/owned_repository.dart';
import '../../auth/session_x.dart';
import '../../catalog/pages/project_detail_page.dart';
import '../forms/document_form_page.dart';
import '../forms/offer_form_page.dart';
import '../forms/product_form_page.dart';
import '../forms/project_form_page.dart';
import '../forms/service_form_page.dart';

/// Professional's own catalogue: services, portfolio, offers, documents and
/// (companies only) products. Every row can be edited or deleted.
class ListingsPage extends StatelessWidget {
  const ListingsPage({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final isCompany = context.me.role == UserRole.company;
    final tabs = <(String, Widget, Widget Function())>[
      ('services', _OwnList<ServiceItem>(repo: sl<ServiceRepository>(), tile: _serviceTile, editor: (i) => ServiceFormPage(item: i)), () => const ServiceFormPage()),
      ('portfolio', _OwnList<Project>(repo: sl<ProjectRepository>(), tile: _projectTile, editor: (i) => ProjectFormPage(item: i)), () => const ProjectFormPage()),
      ('offers', _OwnList<Offer>(repo: sl<OfferRepository>(), tile: _offerTile, editor: (i) => OfferFormPage(item: i)), () => const OfferFormPage()),
      ('documentation', _OwnList<DocumentItem>(repo: sl<DocumentRepository>(), tile: _docTile, editor: (i) => DocumentFormPage(item: i)), () => const DocumentFormPage()),
      if (isCompany)
        ('products', _OwnList<Product>(repo: sl<ProductRepository>(), tile: _productTile, editor: (i) => ProductFormPage(item: i)), () => const ProductFormPage()),
    ];
    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialTab.clamp(0, tabs.length - 1),
      child: Builder(builder: (context) {
        return Scaffold(
          appBar: AppBar(
            title: Text(context.tr('myListings')),
            bottom: TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [for (final t in tabs) Tab(text: context.tr(t.$1))]),
          ),
          body: TabBarView(children: [for (final t in tabs) t.$2]),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(context.tr('add')),
            onPressed: () => context.push(tabs[DefaultTabController.of(context).index].$3()),
          ),
        );
      }),
    );
  }

  static Widget _serviceTile(BuildContext c, ServiceItem s) => ListTile(
        title: Text(s.title),
        subtitle: Text(s.category),
        trailing: Text(Formatters.price(s.price), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
      );

  static Widget _projectTile(BuildContext c, Project p) => ListTile(
        leading: AppImage(p.cover, width: 56, height: 56, radius: 10),
        title: Text(p.title),
        subtitle: Text([p.location, c.tr('photosCount', {'n': p.images.length})].where((x) => x.isNotEmpty).join(' • ')),
        onTap: () => c.push(ProjectDetailPage(project: p)),
      );

  static Widget _offerTile(BuildContext c, Offer o) => ListTile(
        leading: AppImage(o.image, width: 56, height: 56, radius: 10),
        title: Text(o.title),
        subtitle: Text(c.tr('validUntil', {'d': Formatters.date(o.expiresAt, locale: c.langCode)})),
        trailing: o.isExpired
            ? const StatusChip(label: 'expired', color: AppColors.danger)
            : Text('-${o.discount.toStringAsFixed(0)}%', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800)),
      );

  static Widget _docTile(BuildContext c, DocumentItem d) => ListTile(
        leading: const Icon(Icons.description_outlined),
        title: Text(d.title),
        subtitle: Text(d.link, maxLines: 1, overflow: TextOverflow.ellipsis),
      );

  static Widget _productTile(BuildContext c, Product p) => ListTile(
        leading: AppImage(p.image, width: 56, height: 56, radius: 10),
        title: Text(p.name),
        subtitle: Text('${Formatters.price(p.price)} • ${c.tr('stockN', {'n': p.stock})}'),
      );
}

class _OwnList<T extends Entity> extends StatelessWidget {
  const _OwnList({required this.repo, required this.tile, required this.editor});
  final OwnedRepository<T> repo;
  final Widget Function(BuildContext, T) tile;
  final Widget Function(T) editor;

  @override
  Widget build(BuildContext context) {
    final me = context.me.id;
    return BlocProvider(
      create: (_) => DataCubit<List<T>>(() => repo.byOwner(me), refreshOn: [repo.changes]),
      child: DataView<List<T>>(builder: (context, items) {
        if (items.isEmpty) return const EmptyView(message: 'nothingYet', icon: Icons.inventory_2_outlined);
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final item = items[i];
            return Card(
              child: Row(children: [
                Expanded(child: tile(context, item)),
                PopupMenuButton<String>(
                  tooltip: context.tr('more'),
                  onSelected: (v) async {
                    if (v == 'edit') {
                      context.push(editor(item));
                    } else if (await confirmDialog(context, title: 'deleteItemQ', danger: true, confirm: 'delete')) {
                      try {
                        await repo.delete(item.id, actorId: me);
                        if (context.mounted) showSnack(context, 'deleted');
                      } on AppException catch (e) {
                        if (context.mounted) showSnack(context, e.message, error: true);
                      }
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(value: 'edit', child: Text(ctx.tr('edit'))),
                    PopupMenuItem(value: 'delete', child: Text(ctx.tr('delete'))),
                  ],
                ),
              ]),
            );
          },
        );
      }),
    );
  }
}

