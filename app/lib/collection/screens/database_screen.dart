import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/placeholder_page.dart';
import '../../shared/screen_title.dart';
import '../meteorite.dart';
import '../meteorite_repository.dart';
import 'favorites_screen.dart';
import 'filter_screen.dart';
import 'meteorite_list_item.dart';
import 'on_display_screen.dart';

/// The Meteorite Database screen, the Database tab's first screen
/// (`UC-DAT-browse-database`).
///
/// One scroll view: a header that scrolls with the list (the search box and
/// the On Display and Favorites tiles, hand-offs to their own use cases, *a),
/// then exactly one of four states: loading, load failed (3a), no meteorites
/// (3b), or the list, whose rows are built only as they scroll into view
/// (steps 5–6). The screen stays mounted while the visitor opens a meteorite
/// or switches tabs, so the list keeps its place without loading again
/// (8a, *b).
class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

enum _LoadState { loading, failed, loaded }

class _DatabaseScreenState extends State<DatabaseScreen> {
  // Load state lives here: only this widget uses it (KD-state-provider).
  _LoadState _state = _LoadState.loading;
  List<Meteorite> _meteorites = const [];

  /// Only the latest load may change the screen.
  int _loadId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Step 2: show the loading state and ask the Content Repository for every
  /// meteorite, already sorted (step 3).
  void _load() {
    final id = ++_loadId;
    _state = _LoadState.loading;
    context.read<MeteoriteRepository>().getAll().then(
      (meteorites) {
        if (!mounted || id != _loadId) return;
        setState(() {
          _meteorites = meteorites;
          _state = _LoadState.loaded;
        });
      },
      // The repository's ContentLoadException (3a). Its message is never
      // shown (architecture §8.2.1).
      onError: (Object _) {
        if (!mounted || id != _loadId) return;
        setState(() => _state = _LoadState.failed);
      },
    );
  }

  /// 3a2: Try again rejoins at step 2.
  void _retry() => setState(_load);

  void _push(WidgetBuilder builder) =>
      Navigator.of(context).push(MaterialPageRoute(builder: builder));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          // In the app bar, so it is always visible (*a, filter hand-off).
          IconButton(
            tooltip: l10n.filter,
            icon: const Icon(Icons.filter_list),
            onPressed: () => _push((_) => const FilterScreen()),
          ),
        ],
      ),
      body: CustomScrollView(
        key: const PageStorageKey('database-list'),
        slivers: [
          // Its own sliver, above the header: the title scrolls with the
          // page and wraps at every text size.
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(child: ScreenTitle(l10n.databaseTitle)),
          ),
          SliverToBoxAdapter(child: _header(l10n)),
          _body(l10n),
        ],
      ),
    );
  }

  /// Shown in every state, so *a is always reachable.
  Widget _header(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // UC-DAT-search-database makes this box search
          // (MeteoriteSearchField in docs/design/dat.md).
          TextField(
            decoration: InputDecoration(
              labelText: l10n.searchHint,
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
            ),
            autocorrect: false,
            enableSuggestions: false,
          ),
          const SizedBox(height: 8),
          NavTile(
            icon: Icons.visibility_outlined,
            title: l10n.onDisplayTitle,
            builder: (_) => const OnDisplayScreen(),
          ),
          NavTile(
            icon: Icons.star_outline,
            title: l10n.favoritesTitle,
            builder: (_) => const FavoritesScreen(),
          ),
          const Divider(),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l10n) {
    switch (_state) {
      case _LoadState.loading:
        return const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        );
      case _LoadState.failed:
        // 3a1: the rest of the app stays usable; only this tab shows it.
        return SliverToBoxAdapter(
          child: ContentErrorView(
            message: l10n.meteoritesLoadFailed,
            onRetry: _retry,
          ),
        );
      case _LoadState.loaded when _meteorites.isEmpty:
        // 3b1: a message, never an empty list.
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.noMeteorites, textAlign: TextAlign.center),
          ),
        );
      case _LoadState.loaded:
        // Steps 4–6 and 6b: rows are built lazily and the list ends after
        // the last meteorite.
        return SliverList.builder(
          itemCount: _meteorites.length,
          itemBuilder: (context, index) =>
              MeteoriteListItem(meteorite: _meteorites[index]),
        );
    }
  }
}
