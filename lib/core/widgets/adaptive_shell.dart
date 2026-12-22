import 'package:flutter/material.dart';

/// Breakpoint between the phone layout (bottom bar) and the desktop / web
/// layout (side rail + centred content column).
const double kWideLayout = 900;

/// Max width of readable content on large screens.
const double kContentMaxWidth = 1040;

typedef ShellDestination = (IconData icon, IconData selectedIcon, String label);

/// Tab shell that adapts to the screen: bottom navigation on phones, a side
/// navigation rail with a centred content column on tablets, desktops and
/// in the browser.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.index,
    required this.onSelect,
    required this.destinations,
    required this.body,
    this.floatingActionButton,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final List<ShellDestination> destinations;
  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < kWideLayout) {
      return Scaffold(
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelect,
          destinations: [
            for (final d in destinations) NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
          ],
        ),
      );
    }
    final theme = Theme.of(context);
    final extended = width >= 1200;
    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: Row(children: [
        NavigationRail(
          extended: extended,
          minExtendedWidth: 220,
          selectedIndex: index,
          onDestinationSelected: onSelect,
          labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
          backgroundColor: theme.colorScheme.surface,
          leading: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.home_rounded, color: theme.colorScheme.primary, size: 30),
              if (extended) ...[
                const SizedBox(width: 8),
                Text('HomeHub', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary)),
              ],
            ]),
          ),
          destinations: [
            for (final d in destinations)
              NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
          ],
        ),
        const VerticalDivider(width: 1),
        Expanded(child: ContentWidth(child: body)),
      ]),
    );
  }
}

/// Centres [child] in a readable column on wide screens; no-op on phones.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: kContentMaxWidth), child: child),
      );
}
