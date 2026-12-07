import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/placeholder_page.dart';
import '../meteorite.dart';
import '../meteorite_repository.dart';
import '../meteorite_search.dart';
import 'favorites_screen.dart';
import 'filter_screen.dart';
import 'meteorite_list_item.dart';
import 'meteorite_search_field.dart';
import 'on_display_screen.dart';

/// The Meteorite Database screen, the Database tab's first screen
/// (`UC-DAT-browse-database`, `UC-DAT-search-database`).
///
/// One scroll view: a header that scrolls with the list (the search box and
/// the On Display and Favorites tiles, hand-offs to their own use cases, *a),
/// then exactly one of four states: loading, load failed (3a), no meteorites
/// (3b), or the list, whose rows are built only as they scroll into view
/// (steps 5–6). While a search is active the four states are search's:
/// loading, search failed (5a), no matches (5b), or a count line and the
/// matches. The screen stays mounted while the visitor opens a meteorite or
/// switches tabs, so the list, the search text and the place in the list are
/// kept without loading again (browse 8a, *b; search 8a, *a).
class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

enum _LoadState { loading, failed, loaded }

class _DatabaseScreenState extends State<DatabaseScreen> {
  // The query and its state live here: only this widget uses them
  // (KD-state-provider).
  _LoadState _state = _LoadState.loading;
  List<Meteorite> _meteorites = const [];

  /// Owned here, not by the search box, so the text outlives the box.
  final _searchText = TextEditingController();
  final _scroll = ScrollController();

  /// The search text the shown (or loading) result is for, and its folded
  /// form. An empty folded text means no search.
  String _appliedText = '';
  String _appliedFold = '';

  bool get _searching => _appliedFold.isNotEmpty;

  /// Only the latest query may change the screen (search 3a1).
  int _queryId = 0;

  @override
  void initState() {
    super.initState();
    _runQuery();
  }

  @override
  void dispose() {
    _searchText.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The search box paused, or the visitor pressed the search key or the
  /// clear control (search step 4).
  void _onSearch(String text) {
    final fold = MeteoriteSearch.fold(text);
    // The same search as on screen, or text that differs only by spaces or
    // punctuation: nothing happens, and the list keeps its place (8a1).
    if (fold == _appliedFold) return;
    _appliedText = text;
    _appliedFold = fold;
    setState(_runQuery);
  }

  /// Shows the loading state, gets every meteorite from the Content
  /// Repository (cached after the first load), and narrows it by the search
  /// text. Text that folds to empty is no search: the unsearched list, with
  /// no count (search 3b1, 3c1). A new result set starts at the top.
  void _runQuery() {
    final id = ++_queryId;
    final text = _appliedText;
    final searching = _searching;
    _state = _LoadState.loading;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<MeteoriteRepository>().getAll().then(
      (meteorites) {
        if (!mounted || id != _queryId) return;
        final results = MeteoriteSearch.apply(meteorites, text) ?? meteorites;
        setState(() {
          _meteorites = results;
          _state = _LoadState.loaded;
        });
        if (searching) {
          final l10n = AppLocalizations.of(context);
          _announce(
            results.isEmpty
                ? l10n.noSearchMatches
                : l10n.meteoritesFound(results.length),
          );
        }
      },
      // The repository's ContentLoadException (browse 3a, search 5a). Its
      // message is never shown (architecture §8.2.1).
      onError: (Object _) {
        if (!mounted || id != _queryId) return;
        setState(() => _state = _LoadState.failed);
        if (searching) _announce(AppLocalizations.of(context).searchFailed);
      },
    );
  }

  /// Every new result set is announced, even with an unchanged count
  /// (search Accessibility note, USE-screen-reader).
  void _announce(String message) {
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  /// Browse 3a2 and search 5a2: Try again runs the query again for the text
  /// in the box, which was kept.
  void _retry() {
    _appliedText = _searchText.text;
    _appliedFold = MeteoriteSearch.fold(_appliedText);
    setState(_runQuery);
  }

  void _push(WidgetBuilder builder) =>
      Navigator.of(context).push(MaterialPageRoute(builder: builder));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.databaseTitle),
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
        controller: _scroll,
        slivers: [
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
          MeteoriteSearchField(controller: _searchText, onSearch: _onSearch),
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
            message: _searching ? l10n.searchFailed : l10n.meteoritesLoadFailed,
            onRetry: _retry,
          ),
        );
      case _LoadState.loaded when _meteorites.isEmpty:
        // Browse 3b1 and search 5b1: a message, never an empty list.
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _searching ? l10n.noSearchMatches : l10n.noMeteorites,
              textAlign: TextAlign.center,
            ),
          ),
        );
      case _LoadState.loaded:
        // Steps 4–6 and 6b: rows are built lazily and the list ends after
        // the last meteorite.
        final list = SliverList.builder(
          itemCount: _meteorites.length,
          itemBuilder: (context, index) =>
              MeteoriteListItem(meteorite: _meteorites[index]),
        );
        if (!_searching) return list;
        // Search step 6: how many were found, then the matches.
        return SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(l10n.meteoritesFound(_meteorites.length)),
              ),
            ),
            list,
          ],
        );
    }
  }
}
