import 'package:flutter/material.dart';

import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../pages/product_detail_page.dart';
import '../pages/provider_detail_page.dart';
import 'favorite_button.dart';

/// Card for a freelancer or a company.
class ProviderCard extends StatelessWidget {
  const ProviderCard({super.key, required this.user, this.rating = RatingSummary.empty});
  final AppUser user;
  final RatingSummary rating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(ProviderDetailPage(providerId: user.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppImage(user.avatar, width: 78, height: 78, radius: 14, icon: Icons.person),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.displayName, style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(user.role == UserRole.company ? context.tr('roleCompany') : user.profession,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
                InfoRow(icon: Icons.location_on_outlined, text: user.city),
                const SizedBox(height: 4),
                Row(children: [
                  RatingStars(rating: rating.average, size: 15),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(rating.count == 0 ? context.tr('noReviews') : '${rating.average.toStringAsFixed(1)} (${rating.count})',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                  ),
                ]),
                if (user.hourlyRate > 0) ...[
                  const SizedBox(height: 4),
                  Text('${Formatters.price(user.hourlyRate)}${context.tr('perHour')}',
                      style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 13)),
                ],
              ]),
            ),
            FavoriteButton(type: FavoriteType.provider, id: user.id),
          ]),
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(ProductDetailPage(productId: product.id)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(child: AppImage(product.image, fit: BoxFit.cover)),
              PositionedDirectional(top: 6, end: 6, child: FavoriteButton(type: FavoriteType.product, id: product.id, filled: true)),
              if (!product.inStock)
                PositionedDirectional(bottom: 6, start: 6, child: StatusChip(label: 'outOfStock', color: AppColors.danger)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
              Text(product.category, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(Formatters.price(product.price), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class OfferCard extends StatelessWidget {
  const OfferCard({super.key, required this.offer, this.onTap, this.width = 280});
  final Offer offer;
  final VoidCallback? onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap ?? () => context.push(ProviderDetailPage(providerId: offer.ownerId)),
          child: Stack(children: [
            Positioned.fill(child: AppImage(offer.image)),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withValues(alpha: 0.05), Colors.black.withValues(alpha: 0.75)],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(20)),
                child: Text('-${offer.discount.toStringAsFixed(0)}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ),
            PositionedDirectional(
              start: 12,
              end: 12,
              bottom: 12,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(offer.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                if (offer.description.isNotEmpty)
                  Text(offer.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 2),
                Text(context.tr('validUntil', {'d': Formatters.date(offer.expiresAt, locale: context.langCode)}),
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class ProjectTile extends StatelessWidget {
  const ProjectTile({super.key, required this.project, required this.onTap, this.trailing});
  final Project project;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(aspectRatio: 16 / 9, child: AppImage(project.cover)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(project.title, style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  InfoRow(icon: Icons.location_on_outlined, text: [project.location, project.surface].where((s) => s.isNotEmpty).join(' • ')),
                ]),
              ),
              ?trailing,
            ]),
          ),
        ]),
      ),
    );
  }
}
