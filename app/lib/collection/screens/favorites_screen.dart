import 'dart:ui' show FlutterView;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/not_indicated.dart';
import '../favorites.dart';
import '../meteorite.dart';
import '../meteorite_repository.dart';
import 'meteorite_list_item.dart';

/// View favorites (`UC-DAT-view-favorites`): the meteorites the visitor
/// saved on this device, in the database list's order (step 4).
///
/// It keeps no list of its own. It narrows the cached collection to the
/// numbers [Favorites] holds, in `build`, so a favorite saved or removed
/// anywhere changes the list at once (dat.md, View favorites). Below the app
/// bar is exactly one of five states: unreadable (2b), no favorites (2a),
/// loading, load failed (3a), or the list.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

enum _LoadState { loading, failed, loaded }

class _FavoritesScreenState extends State<FavoritesScreen> {
  // Only this widget uses the loaded collection (KD-state-provider).
  _LoadState _state = _LoadState.loading;
  List<Meteorite> _all = const [];

  /// A Try again is running, so another does nothing.
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    // Loaded whatever the favorites, so it is ready if one is saved
    // elsewhere while this screen is open. The repository caches it.
    _load();
  }

  Future<void> _load() async {
    try {
      final all = await context.read<MeteoriteRepository>().getAll();
      if (!mounted) return;
      setState(() {
        _all = all;
        _state = _LoadState.loaded;
      });
    } catch (_) {
      // The repository's ContentLoadException (3a). Its message is never
      // shown (architecture §8.2.1).
      if (!mounted) return;
      setState(() => _state = _LoadState.failed);
    }
  }

  /// 3a2: reads the collection again. A failure again is announced, since
  /// nothing on screen would change.
  Future<void> _retryContent() async {
    if (_retrying) return;
    _retrying = true;
    final message = AppLocalizations.of(context).favoritesLoadFailed;
    setState(() => _state = _LoadState.loading);
    await _load();
    _retrying = false;
    if (mounted && _state == _LoadState.failed) _announce(message);
  }

  /// 2b2: reads the device's favorites again.
  Future<void> _retryFavorites() async {
    if (_retrying) return;
    _retrying = true;
    final favorites = context.read<Favorites>();
    final message = AppLocalizations.of(context).favoritesUnreadable;
    await favorites.load();
    _retrying = false;
    if (mounted && favorites.isUnreadable) _announce(message);
  }

  void _announce(String message) {
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  /// 5a: removes [monnigNumber] and offers Undo, or says it could not be
  /// removed (5a4). Everything is taken before the save, because a
  /// successful removal takes the row, and its star, away.
  Future<void> _remove(String monnigNumber) async {
    final favorites = context.read<Favorites>();
    final messenger = ScaffoldMessenger.of(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    final l10n = AppLocalizations.of(context);
    // With a screen reader on, Undo stays until dismissed; otherwise the
    // snack bar closes itself (dat.md, how long the snack bar stays).
    final keepOpen = MediaQuery.accessibleNavigationOf(context);

    switch (await favorites.toggle(monnigNumber)) {
      case FavoriteToggle.removed:
        // 5a2. The snack bar is a live region, so it is the spoken message.
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.favoriteRemoved),
            persist: keepOpen,
            showCloseIcon: keepOpen,
            action: SnackBarAction(
              label: l10n.undo,
              onPressed: () => _undo(
                favorites,
                monnigNumber,
                messenger,
                view,
                direction,
                l10n,
              ),
            ),
          ),
        );
      case FavoriteToggle.failed:
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.favoriteRemoveFailed)),
        );
      case FavoriteToggle.added || FavoriteToggle.ignored:
        // Every listed row is a favorite, so this cannot add; ignored: a
        // save is already running.
        break;
    }
  }

  /// 5a3. Works even after the visitor has left this screen. Never removes:
  /// a number saved again meanwhile is left as it is.
  static Future<void> _undo(
    Favorites favorites,
    String monnigNumber,
    ScaffoldMessengerState messenger,
    FlutterView view,
    TextDirection direction,
    AppLocalizations l10n,
  ) async {
    if (favorites.contains(monnigNumber)) return;
    switch (await favorites.toggle(monnigNumber)) {
      case FavoriteToggle.added:
        SemanticsService.sendAnnouncement(view, l10n.favoriteSaved, direction);
      case FavoriteToggle.failed:
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.favoriteSaveFailed)),
        );
      case FavoriteToggle.removed || FavoriteToggle.ignored:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites = context.watch<Favorites>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.favoritesTitle)),
      body: _body(l10n, favorites),
    );
  }

  Widget _body(AppLocalizations l10n, Favorites favorites) {
    // 2b, before 2a: an unreadable list is also empty.
    if (favorites.isUnreadable) {
      return SingleChildScrollView(
        child: ContentErrorView(
          message: l10n.favoritesUnreadable,
          onRetry: _retryFavorites,
        ),
      );
    }
    if (favorites.isEmpty) return _noFavorites(l10n);
    switch (_state) {
      case _LoadState.loading:
        return const ContentLoadingView();
      case _LoadState.failed:
        return SingleChildScrollView(
          child: ContentErrorView(
            message: l10n.favoritesLoadFailed,
            onRetry: _retryContent,
          ),
        );
      case _LoadState.loaded:
        // Step 3 and 3b: a saved number with no record is left out, and
        // stays saved.
        final saved = [
          for (final m in _all)
            if (favorites.contains(m.monnigNumber)) m,
        ];
        if (saved.isEmpty) return _noFavorites(l10n);
        return ListView.builder(
          key: const PageStorageKey('favorites-list'),
          itemCount: saved.length,
          itemBuilder: (context, index) {
            final meteorite = saved[index];
            final name = NotIndicated.format(meteorite.meteoriteName, l10n);
            return MeteoriteListItem(
              key: ValueKey(meteorite.monnigNumber),
              meteorite: meteorite,
              // 5a: no tooltip and no color of its own; the label names
              // the row.
              trailing: IconButton(
                icon: Icon(
                  Icons.star,
                  semanticLabel: l10n.favoriteRemoveNamed(name),
                ),
                onPressed: () => _remove(meteorite.monnigNumber),
              ),
            );
          },
        );
    }
  }

  /// 2a1, and 3b when every saved number was left out.
  Widget _noFavorites(AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.favoritesEmpty, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(l10n.favoritesEmptyHowTo, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
