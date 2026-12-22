import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/launcher.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../auth/session_x.dart';
import '../../orders/pages/order_form_page.dart';
import '../../reviews/widgets/reviews_section.dart';
import '../widgets/catalog_cards.dart';
import '../widgets/favorite_button.dart';
import 'project_detail_page.dart';

class ProviderBundle {
  const ProviderBundle(this.user, this.services, this.projects, this.products, this.offers, this.documents);
  final AppUser user;
  final List<ServiceItem> services;
  final List<Project> projects;
  final List<Product> products;
  final List<Offer> offers;
  final List<DocumentItem> documents;
}

/// Public portfolio of a freelancer or an agency.
class ProviderDetailPage extends StatelessWidget {
  const ProviderDetailPage({super.key, required this.providerId});
  final String providerId;

  static Future<ProviderBundle> load(String id) async {
    final user = await sl<ProfileRepository>().byId(id);
    if (user == null) throw Exception('not found');
    final r = await Future.wait([
      sl<ServiceRepository>().byOwner(id),
      sl<ProjectRepository>().byOwner(id),
      sl<ProductRepository>().byOwner(id),
      sl<OfferRepository>().active(ownerId: id),
      sl<DocumentRepository>().byOwner(id),
    ]);
    return ProviderBundle(user, r[0] as List<ServiceItem>, r[1] as List<Project>, r[2] as List<Product>, r[3] as List<Offer>,
        r[4] as List<DocumentItem>);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DataCubit<ProviderBundle>(() => load(providerId), refreshOn: [
        sl<ProfileRepository>().changes,
        sl<ServiceRepository>().changes,
        sl<ProjectRepository>().changes,
        sl<ProductRepository>().changes,
        sl<OfferRepository>().changes,
        sl<DocumentRepository>().changes,
      ]),
      child: Scaffold(
        body: DataView<ProviderBundle>(builder: (context, b) => _Body(bundle: b)),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.bundle});
  final ProviderBundle bundle;

  void _book(BuildContext context, ServiceItem s) => context.push(OrderFormPage(
        providerId: bundle.user.id,
        kind: OrderKind.service,
        itemId: s.id,
        itemTitle: s.title,
        unitPrice: s.price,
      ));

  Future<void> _chooseService(BuildContext context) async {
    if (bundle.services.isEmpty) {
      showSnack(context, 'noServicesYet', error: true);
      return;
    }
    final s = await showModalBottomSheet<ServiceItem>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final s in bundle.services)
            ListTile(
              title: Text(s.title),
              subtitle: Text(s.category),
              trailing: Text(Formatters.price(s.price)),
              onTap: () => Navigator.pop(ctx, s),
            ),
        ]),
      ),
    );
    if (s != null && context.mounted) _book(context, s);
  }

  @override
  Widget build(BuildContext context) {
    final u = bundle.user;
    final theme = Theme.of(context);
    final isMe = context.me.id == u.id;

    return CustomScrollView(slivers: [
      SliverAppBar(
        pinned: true,
        expandedHeight: 260,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: AppColors.navy,
        actions: [if (!isMe) FavoriteButton(type: FavoriteType.provider, id: u.id)],
        flexibleSpace: FlexibleSpaceBar(
          background: Container(
            decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
            child: SafeArea(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const SizedBox(height: 30),
                Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                  child: AppAvatar(image: u.avatar, name: u.displayName, radius: 46),
                ),
                const SizedBox(height: 10),
                Text(u.displayName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                Text(u.role == UserRole.company ? context.tr('roleCompany') : u.profession, style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList.list(children: [
          Wrap(spacing: 16, runSpacing: 6, children: [
            if (u.city.isNotEmpty) _chip(context, Icons.location_on_outlined, u.city),
            if (u.hourlyRate > 0) _chip(context, Icons.payments_outlined, '${Formatters.price(u.hourlyRate)}${context.tr('perHour')}'),
            if (u.phone.isNotEmpty) _chip(context, Icons.phone_outlined, u.phone),
          ]),
          if (u.description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(u.description, style: theme.textTheme.bodyLarge),
          ],
          if (!isMe) ...[
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.call_outlined),
                  label: Text(context.tr('contact')),
                  onPressed: () => _contact(context, u),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(context.tr('bookService')),
                  onPressed: () => _chooseService(context),
                ),
              ),
            ]),
          ],
          if (bundle.offers.isNotEmpty) ...[
            const SizedBox(height: 12),
            const SectionHeader(title: 'currentOffers'),
            SizedBox(
              height: 160,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: bundle.offers.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => OfferCard(offer: bundle.offers[i], onTap: () {}),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const SectionHeader(title: 'services'),
          if (bundle.services.isEmpty)
            const EmptyView(message: 'noServicesYet', icon: Icons.home_repair_service_outlined)
          else
            ...bundle.services.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      title: Text(s.title, style: theme.textTheme.titleMedium),
                      subtitle: Text([s.category, s.description].where((x) => x.isNotEmpty).join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(Formatters.price(s.price), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
                        if (!isMe) Text(context.tr('book'), style: TextStyle(color: theme.colorScheme.primary, fontSize: 12)),
                      ]),
                      onTap: isMe ? null : () => _book(context, s),
                    ),
                  ),
                )),
          if (bundle.projects.isNotEmpty) ...[
            const SectionHeader(title: 'portfolio'),
            ...bundle.projects.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ProjectTile(project: p, onTap: () => context.push(ProjectDetailPage(project: p))),
                )),
          ],
          if (bundle.products.isNotEmpty) ...[
            const SectionHeader(title: 'products'),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: bundle.products.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisExtent: 250, crossAxisSpacing: 12, mainAxisSpacing: 12),
              itemBuilder: (_, i) => ProductCard(product: bundle.products[i]),
            ),
          ],
          if (bundle.documents.isNotEmpty) ...[
            const SectionHeader(title: 'documentation'),
            ...bundle.documents.map((d) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(d.title),
                    subtitle: d.description.isEmpty ? null : Text(d.description),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () async {
                      final ok = await Launcher.web(d.link);
                      if (!ok && context.mounted) showSnack(context, 'errorOpenLink', error: true);
                    },
                  ),
                )),
          ],
          const SizedBox(height: 12),
          ReviewsSection(providerId: u.id),
          const SizedBox(height: 40),
        ]),
      ),
    ]);
  }

  Widget _chip(BuildContext context, IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 4),
        Text(text),
      ]);

  void _contact(BuildContext context, AppUser u) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (u.phone.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.call_outlined),
              title: Text(u.phone),
              onTap: () async {
                Navigator.pop(ctx);
                if (!await Launcher.call(u.phone) && context.mounted) showSnack(context, 'errorOpenLink', error: true);
              },
            ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: Text(u.email),
            onTap: () async {
              Navigator.pop(ctx);
              if (!await Launcher.email(u.email, subject: 'HomeHub') && context.mounted) showSnack(context, 'errorOpenLink', error: true);
            },
          ),
        ]),
      ),
    );
  }
}
