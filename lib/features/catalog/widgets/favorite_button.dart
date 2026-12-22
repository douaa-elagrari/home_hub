import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/favorite.dart';
import '../cubit/favorites_cubit.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.type, required this.id, this.filled = false});
  final FavoriteType type;
  final String id;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final liked = context.select<FavoritesCubit, bool>((c) => c.state.contains(type, id));
    final btn = IconButton(
      tooltip: context.tr(liked ? 'removeFavorite' : 'addFavorite'),
      icon: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: AppColors.accent),
      onPressed: () => context.read<FavoritesCubit>().toggle(type, id),
    );
    return filled ? CircleAvatar(backgroundColor: Colors.white.withValues(alpha: 0.9), child: btn) : btn;
  }
}
