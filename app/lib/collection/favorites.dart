import 'dart:collection';

import 'package:flutter/foundation.dart';

/// What [Favorites.toggle] did (`UC-DAT-save-favorite`).
enum FavoriteToggle {
  /// The meteorite is now a favorite (step 3).
  added,

  /// The meteorite is no longer a favorite (2a1).
  removed,

  /// Nothing changed: the list could not be read or saved (*a).
  failed,

  /// Another toggle was still saving, so this one did nothing.
  ignored,
}

/// Where favorites are saved (architecture §5.1, Favorites Store).
abstract class FavoritesStore {
  /// The saved `monnigNumber`s, in the order saved. Throws only if the
  /// device's storage itself cannot be read; bad content is cleaned.
  Future<List<String>> load();

  /// Replaces the saved list with [monnigNumbers]. Throws if the write fails.
  Future<void> save(List<String> monnigNumbers);
}

/// Keeps favorites in memory only, for tests (architecture §8.2.10).
/// [failReads] and [failSaves] make the next reads or saves throw (*a).
class InMemoryFavoritesStore implements FavoritesStore {
  InMemoryFavoritesStore([List<String> saved = const []])
    : saved = List.of(saved);

  /// The list as it is "on the device".
  List<String> saved;
  bool failReads = false;
  bool failSaves = false;

  @override
  Future<List<String>> load() async {
    if (failReads) throw Exception('cannot read');
    return List.of(saved);
  }

  @override
  Future<void> save(List<String> monnigNumbers) async {
    if (failSaves) throw Exception('storage full');
    saved = List.of(monnigNumbers);
  }
}

/// The visitor's favorite meteorites, by `monnigNumber`
/// (`UC-DAT-save-favorite`, `KD-state-provider`). The list is held in memory,
/// so checking a meteorite never reads the device (step 2). Every change is
/// saved first, and only then made (dat.md, Key decisions).
class Favorites extends ChangeNotifier {
  Favorites(this._store);

  final FavoritesStore _store;

  /// Insertion-ordered, so the saved list keeps the order of saving.
  LinkedHashSet<String> _numbers = LinkedHashSet<String>();

  /// The read at launch failed, so the stored list must not be overwritten
  /// until it has been read (dat.md, Key decisions).
  bool _unreadable = false;

  /// A load or a toggle is reading or writing the store. Only one runs at a
  /// time, so neither can overwrite the other's list (dat.md, View
  /// favorites).
  bool _busy = false;

  /// Whether [monnigNumber] is a favorite.
  bool contains(String monnigNumber) => _numbers.contains(monnigNumber);

  /// Whether there are no favorites in memory (`UC-DAT-view-favorites` 2a).
  /// Also true while [isUnreadable], so check that first.
  bool get isEmpty => _numbers.isEmpty;

  /// Whether the last read of the device failed (`UC-DAT-view-favorites` 2b).
  bool get isUnreadable => _unreadable;

  /// Loads the saved favorites: once at startup, and again when the visitor
  /// tries again (`UC-DAT-view-favorites` 2b2). Never throws: if the device
  /// cannot be read, the list is empty and marked unreadable. While a toggle
  /// is saving it does nothing, because that toggle reads the list itself.
  Future<void> load() async {
    if (_busy) return;
    _busy = true;
    try {
      _numbers = LinkedHashSet.of(await _store.load());
      _unreadable = false;
    } catch (error) {
      debugPrint('Favorites: cannot read favorites: $error');
      _numbers = LinkedHashSet<String>();
      _unreadable = true;
    } finally {
      _busy = false;
    }
    notifyListeners();
  }

  /// Saves [monnigNumber] if it is not a favorite, and removes it if it is
  /// (step 2, 2a). While another toggle is saving, or a load is reading,
  /// returns [FavoriteToggle.ignored] and does nothing.
  Future<FavoriteToggle> toggle(String monnigNumber) async {
    if (_busy) return FavoriteToggle.ignored;
    _busy = true;
    try {
      if (_unreadable) {
        // Every star showed "Save favorite", so the visitor asked to save:
        // a re-read list that already holds it is never changed.
        try {
          _numbers = LinkedHashSet.of(await _store.load());
        } catch (error) {
          debugPrint('Favorites: cannot read favorites: $error');
          return FavoriteToggle.failed;
        }
        _unreadable = false;
        notifyListeners();
        if (_numbers.contains(monnigNumber)) return FavoriteToggle.added;
      }

      final wasFavorite = _numbers.contains(monnigNumber);
      final next = LinkedHashSet.of(_numbers);
      if (wasFavorite) {
        next.remove(monnigNumber);
      } else {
        next.add(monnigNumber);
      }
      try {
        await _store.save(next.toList());
      } catch (error) {
        debugPrint('Favorites: cannot save favorites: $error');
        return FavoriteToggle.failed;
      }
      _numbers = next;
      notifyListeners();
      return wasFavorite ? FavoriteToggle.removed : FavoriteToggle.added;
    } finally {
      _busy = false;
    }
  }
}
