import 'package:flutter/material.dart';

import '../../../core/widgets/adaptive_shell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/repositories/catalog_repositories.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../explore/cubit/explore_cubit.dart';
import '../../explore/pages/explore_page.dart';
import '../../home/widgets/shell_scope.dart';
import '../../orders/pages/orders_page.dart';
import '../../profile/pages/profile_page.dart';
import 'dashboard_page.dart';
import 'listings_page.dart';

/// Bottom-navigation shell for professionals (freelancers & companies).
class ProShell extends StatefulWidget {
  const ProShell({super.key});

  @override
  State<ProShell> createState() => _ProShellState();
}

class _ProShellState extends State<ProShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (Icons.dashboard_outlined, Icons.dashboard, 'dashboard'),
      (Icons.inventory_2_outlined, Icons.inventory_2, 'listings'),
      (Icons.assignment_outlined, Icons.assignment, 'requests'),
      (Icons.search, Icons.search, 'explore'),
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
              DashboardPage(),
              ListingsPage(),
              OrdersPage(asProvider: true),
              ExplorePage(),
              ProfilePage(),
            ],
          ),
        ),
      ),
    );
  }
}
