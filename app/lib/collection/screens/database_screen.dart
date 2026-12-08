import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/placeholder_page.dart';
import '../meteorite.dart';
import '../meteorite_filters.dart';
import '../meteorite_repository.dart';
import '../meteorite_search.dart';
import 'favorites_screen.dart';
import 'filter_panel.dart';
import 'meteorite_list_item.dart';
import 'meteorite_search_field.dart';

/// The Meteorite Database screen, the Database tab's first screen
/// (`UC-DAT-browse-database`, `UC-DAT-search-database`,
/// `UC-DAT-filter-database`, `UC-DAT-view-on-display-items`).
///
/// One scroll view: a header that scrolls with the list (the search box, the
/// On Display switch, which turns the applied "On display only" filter on
/// and off, and the Favorites tile, *a),
/// then exactly one of four states: loading, load failed (3a), no meteorites
/// (3b), or the list, whose rows are built only as they scroll into view
/// (steps 5–6). The search text and the applied filters are one query. While
/// either is set, the four states are the query's: loading, failed (search
/// 5a, filter 6a), no matches (search 5b, filter 6b), or a count line and
/// the matches. The screen stays mounted while the visitor opens a meteorite or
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

  /// The applied filters, the query's other half (`UC-DAT-filter-database`).
  MeteoriteFilters _filters = MeteoriteFilters.none;

  /// Search text or filters: the list is narrowed and shows a count.
  bool get _narrowed => _searching || !_filters.isEmpty;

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

  /// The filter panel returned [filters] (filter step 5), or the visitor
  /// cleared them (filter 6b2). Filters equal to the applied ones change
  /// nothing, so the list keeps its place.
  void _applyFilters(MeteoriteFilters filters) {
    if (filters == _filters) return;
    _filters = filters;
    setState(_runQuery);
  }

  /// On Display step 2 and 1a: the tile turns "On display only" on or off,
  /// keeping the search text last applied and the other filters, and runs
  /// the query as Apply does.
  void _toggleOnDisplay(bool on) {
    _filters = _filters.copyWith(onDisplayOnly: on);
    setState(() => _runQuery(fromOnDisplay: true));
  }

  /// Step 1: the panel opens with the applied filters. Null (4a) changes
  /// nothing. It may open while a query loads; applying starts a newer one,
  /// and the sequence number drops the older result.
  Future<void> _openFilters() async {
    final result = await FilterPanel.show(context, _filters);
    if (!mounted || result == null) return;
    _applyFilters(result);
  }

  /// Shows the loading state, gets every meteorite from the Content
  /// Repository (cached after the first load), and narrows it by the applied
  /// filters, then by the search text. With neither, it is the unnarrowed
  /// list, with no count (search 3b1, 3c1; filter 4b1). A new result set
  /// starts at the top.
  ///
  /// A query [fromOnDisplay] is announced once, the tile's state and then
  /// its result, so the two cannot cut each other off (dat.md, on display).
  void _runQuery({bool fromOnDisplay = false}) {
    final id = ++_queryId;
    final text = _appliedText;
    final filters = _filters;
    final searching = _searching;
    final narrowed = _narrowed;
    _state = _LoadState.loading;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<MeteoriteRepository>().getAll().then(
      (meteorites) {
        if (!mounted || id != _queryId) return;
        // Filters first, then search, so search's order wins when there is
        // text (filter step 7; dat.md, Key decisions).
        final filtered = filters.apply(meteorites);
        final results = MeteoriteSearch.apply(filtered, text) ?? filtered;
        setState(() {
          _meteorites = results;
          _state = _LoadState.loaded;
        });
        final l10n = AppLocalizations.of(context);
        _announceResult(
          filters,
          fromOnDisplay,
          !narrowed
              ? null
              : results.isNotEmpty
              ? l10n.meteoritesFound(results.length)
              : filters.isEmpty
              ? l10n.noSearchMatches
              : l10n.noFilterMatches,
        );
      },
      // The repository's ContentLoadException (browse 3a, search 5a,
      // filter 6a). Its message is never shown (architecture §8.2.1).
      onError: (Object _) {
        if (!mounted || id != _queryId) return;
        setState(() => _state = _LoadState.failed);
        final l10n = AppLocalizations.of(context);
        _announceResult(
          filters,
          fromOnDisplay,
          !narrowed
              ? null
              : searching
              ? l10n.searchFailed
              : l10n.meteoritesLoadFailed,
        );
      },
    );
  }

  /// Announces a query's [result], if any. After the On Display tile, the
  /// tile's new state comes first, in the app's language, even with no
  /// result to say (the unfiltered list).
  void _announceResult(
    MeteoriteFilters filters,
    bool fromOnDisplay,
    String? result,
  ) {
    if (!fromOnDisplay) {
      if (result != null) _announce(result);
      return;
    }
    final l10n = AppLocalizations.of(context);
    final state = filters.onDisplayOnly ? l10n.onDisplayOn : l10n.onDisplayOff;
    _announce(result == null ? state : '$state $result');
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

  /// Browse 3a2, search 5a2 and filter 6a2: Try again runs the query again
  /// for the text in the box and the applied filters, which were kept.
  void _retry() {
    _appliedText = _searchText.text;
    _appliedFold = MeteoriteSearch.fold(_appliedText);
    setState(_runQuery);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.databaseTitle),
        actions: [
          // In the app bar, so it is always visible, in every state (browse
          // *a, filter 6a2). The badge counts the active filters (POST-1).
          IconButton(
            tooltip: l10n.filterButtonLabel(_filters.activeCount),
            icon: ExcludeSemantics(
              child: Badge.count(
                count: _filters.activeCount,
                isLabelVisible: _filters.activeCount > 0,
                child: const Icon(Icons.filter_list),
              ),
            ),
            onPressed: _openFilters,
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
          // A switch, so "on" is a shape and its semantics are toggled. Its
          // value is the applied filter, so the tile, the panel's switch and
          // the badge always agree (on display POST-1, 5b1).
          SwitchListTile(
            secondary: const Icon(Icons.visibility_outlined),
            title: Text(l10n.onDisplayTitle),
            value: _filters.onDisplayOnly,
            onChanged: _toggleOnDisplay,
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
      case _LoadState.loaded when _meteorites.isEmpty && !_filters.isEmpty:
        // Filter 6b1 and search 5b1 with filters: the filters' message, with
        // a control that clears them and keeps the search text (6b2).
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(l10n.noFilterMatches, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _applyFilters(MeteoriteFilters.none),
                  child: Text(l10n.clearFilters),
                ),
              ],
            ),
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
        if (!_narrowed) return list;
        // Search step 6 and filter step 7: how many were found, then the
        // matches.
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
