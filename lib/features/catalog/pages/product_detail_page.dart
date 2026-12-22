import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/state/data_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../auth/session_x.dart';
import '../../orders/pages/order_form_page.dart';
import '../widgets/favorite_button.dart';
import 'provider_detail_page.dart';

class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage({super.key, required this.productId});
  final String productId;

  Future<(Product, AppUser?)> _load() async {
    final p = await sl<ProductRepository>().byId(productId);
    if (p == null) throw Exception('not found');
    return (p, await sl<ProfileRepository>().byId(p.ownerId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DataCubit<(Product, AppUser?)>(_load, refreshOn: [sl<ProductRepository>().changes]),
      child: Scaffold(
        appBar: AppBar(actions: [FavoriteButton(type: FavoriteType.product, id: productId)]),
        body: DataView<(Product, AppUser?)>(builder: (context, data) {
          final (p, seller) = data;
          final theme = Theme.of(context);
          final isMine = p.ownerId == context.me.id;
          return FormBody(
            maxWidth: 640,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AspectRatio(aspectRatio: 1.3, child: AppImage(p.image, radius: 20, fit: BoxFit.contain)),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: Text(p.name, style: theme.textTheme.headlineSmall)),
                StatusChip(label: p.inStock ? 'inStock' : 'outOfStock', color: p.inStock ? AppColors.success : AppColors.danger),
              ]),
              const SizedBox(height: 4),
              Text(p.category, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 10),
              Text(Formatters.price(p.price), style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.accent)),
              const SizedBox(height: 14),
              Text(p.description, style: theme.textTheme.bodyLarge),
              if (seller != null) ...[
                const SizedBox(height: 18),
                Card(
                  child: ListTile(
                    leading: AppAvatar(image: seller.avatar, name: seller.displayName),
                    title: Text(seller.displayName),
                    subtitle: Text(context.tr('soldBy')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(ProviderDetailPage(providerId: seller.id)),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              if (!isMine)
                PrimaryButton(
                  label: p.inStock ? 'buyNow' : 'outOfStock',
                  icon: Icons.shopping_cart_checkout,
                  onPressed: !p.inStock
                      ? null
                      : () => context.push(OrderFormPage(
                            providerId: p.ownerId,
                            kind: OrderKind.product,
                            itemId: p.id,
                            itemTitle: p.name,
                            unitPrice: p.price,
                            maxQuantity: p.stock,
                          )),
                ),
            ]),
          );
        }),
      ),
    );
  }
}
