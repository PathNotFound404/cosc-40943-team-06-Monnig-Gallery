import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../collection/screens/database_screen.dart';
import '../l10n/app_localizations.dart';
import '../preferences/screens/settings_screen.dart';
import '../preferences/settings_draft.dart';
import '../speech/speech_service.dart';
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
  final _navigatorKeys = List.generate(3, (_) => GlobalKey<NavigatorState>());

  static const _tabRoots = <Widget>[
    GalleryMapScreen(),
    DatabaseScreen(),
    SettingsScreen(),
  ];

  static const _settings = 2;

  /// Whether the visitor may leave Settings: yes if nothing is unsaved,
  /// otherwise only if they agree to discard it.
  Future<bool> _mayLeaveSettings() async {
    final draft = context.read<SettingsDraft>();
    if (draft.isDirty) {
      final l10n = AppLocalizations.of(context);
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.discardTitle),
          content: Text(l10n.discardMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.keepEditing),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.discard),
            ),
          ],
        ),
      );
      if (discard != true) return false;
    }
    draft.discard();
    return true;
  }

  Future<void> _select(int index) async {
    if (index == _index) {
      // Tapping the current tab again returns to its first screen.
      _navigatorKeys[index].currentState?.popUntil((r) => r.isFirst);
    } else {
      if (_index == _settings && !await _mayLeaveSettings()) return;
      if (!mounted) return;
      // An open dropdown menu does not survive leaving its tab. The filter
      // panel's sheet does, with its unapplied changes
      // (UC-DAT-filter-database *a).
      _navigatorKeys[_index].currentState?.popUntil(
        (r) => r is! PopupRoute || r is ModalBottomSheetRoute,
      );
      // Reading stops with the screen it was on (`FR-TTS-stop-on-leave`).
      context.read<SpeechService>().stop();
      // The tabs stay mounted, so a focused text box (the Database screen's
      // search box) would keep the keyboard typing into a hidden tab
      // (UC-DAT-search-database *a).
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => _index = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: _index != _settings,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _index != _settings) return;
        // With a menu open, Back only closes it (the handler below does).
        if (_navigatorKeys[_settings].currentState?.canPop() ?? false) return;
        _select(0);
      },
      child: NavigatorPopHandler(
        // Android back pops inside the current tab first.
        onPopWithResult: (_) => _navigatorKeys[_index].currentState?.maybePop(),
        child: Scaffold(
          body: IndexedStack(
            index: _index,
            children: [
              for (var i = 0; i < _tabRoots.length; i++)
                Navigator(
                  key: _navigatorKeys[i],
                  onGenerateRoute: (_) =>
                      MaterialPageRoute(builder: (_) => _tabRoots[i]),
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
      ),
    );
  }
}
