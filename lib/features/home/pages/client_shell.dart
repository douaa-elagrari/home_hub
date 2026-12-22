import 'package:flutter/material.dart';

import '../../../core/widgets/adaptive_shell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/navigation.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../chatbot/pages/chat_page.dart';
import '../../explore/cubit/explore_cubit.dart';
import '../../explore/pages/explore_page.dart';
import '../../favorites/pages/favorites_page.dart';
import '../../orders/pages/orders_page.dart';
import '../../profile/pages/profile_page.dart';
import '../widgets/shell_scope.dart';
import 'home_page.dart';

/// Bottom-navigation shell for clients (people hiring / buying).
class ClientShell extends StatefulWidget {
  const ClientShell({super.key});

  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (Icons.home_outlined, Icons.home_rounded, 'home'),
      (Icons.search, Icons.search, 'explore'),
      (Icons.favorite_border, Icons.favorite, 'favorites'),
      (Icons.receipt_long_outlined, Icons.receipt_long, 'orders'),
      (Icons.person_outline, Icons.person, 'profile'),
    ];
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ExploreCubit(
            sl<ProfileRepository>(),
            sl<ProductRepository>(),
            sl<ReviewRepository>(),
          ),
        ),
      ],
      child: ShellScope(
        goToTab: (i) => setState(() => _index = i),
        child: AdaptiveShell(
          index: _index,
          onSelect: (i) => setState(() => _index = i),
          destinations: [for (final t in tabs) (t.$1, t.$2, context.tr(t.$3))],
          body: IndexedStack(
            index: _index,
            children: const [
              HomePage(),
              ExplorePage(),
              FavoritesPage(),
              OrdersPage(asProvider: false),
              ProfilePage(),
            ],
          ),
          floatingActionButton: _index == 0
              ? FloatingActionButton(
                  tooltip: context.tr('assistant'),
                  onPressed: () => context.push(const ChatPage()),
                  child: const Icon(Icons.chat_bubble_outline),
                )
              : null,
        ),
      ),
    );
  }
}
