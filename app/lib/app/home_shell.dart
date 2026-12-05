import 'package:flutter/material.dart';

import '../collection/screens/database_screen.dart';
import '../l10n/app_localizations.dart';
import '../preferences/screens/settings_screen.dart';
import '../tour/screens/gallery_map_screen.dart';

/// The Home screen: bottom navigation between Map, Database and Settings.
///
/// Each tab has its own Navigator, so the bar stays visible on detail
/// screens and each tab remembers where the visitor was.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// Whether the tab on screen has a screen to go back from. Only that tab
  /// decides what Android Back does: a hidden tab's history never counts.
  bool _tabCanPop = false;

  final _navigatorKeys = List.generate(3, (_) => GlobalKey<NavigatorState>());

  static const _tabRoots = <Widget>[
    GalleryMapScreen(),
    DatabaseScreen(),
    SettingsScreen(),
  ];

  void _select(int index) {
    if (index == _index) {
      // Tapping the current tab again returns to its first screen.
      _navigatorKeys[index].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _index = index);
      // The tab now on screen decides what Back does.
      setState(
        () =>
            _tabCanPop = _navigatorKeys[index].currentState?.canPop() ?? false,
      );
    }
  }

  /// Follows a tab's history. Notices from hidden tabs stop here, so a
  /// screen closed on another tab cannot change what Back does on this one.
  bool _onTabNavigation(int tab, NavigationNotification notification) {
    if (tab != _index) return true;
    if (notification.canHandlePop != _tabCanPop) {
      setState(() => _tabCanPop = notification.canHandlePop);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope<Object?>(
      // Android Back pops inside the tab on screen first; on that tab's
      // first screen it leaves the app.
      canPop: !_tabCanPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _navigatorKeys[_index].currentState?.maybePop();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < _tabRoots.length; i++)
              NotificationListener<NavigationNotification>(
                onNotification: (n) => _onTabNavigation(i, n),
                child: Navigator(
                  key: _navigatorKeys[i],
                  onGenerateRoute: (_) =>
                      MaterialPageRoute(builder: (_) => _tabRoots[i]),
                ),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.map_outlined),
              selectedIcon: const Icon(Icons.map),
              label: l10n.navMap,
            ),
            NavigationDestination(
              icon: const Icon(Icons.storage_outlined),
              selectedIcon: const Icon(Icons.storage),
              label: l10n.navDatabase,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: l10n.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}
