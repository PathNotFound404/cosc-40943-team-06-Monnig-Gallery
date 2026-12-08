import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'favorites.dart';

/// The Favorites Store on the device (architecture §5.1): one JSON array of
/// `monnigNumber` strings under its own key, apart from the preferences
/// record, so no preferences save or reset can touch it (`OI-41`).
class SharedPreferencesFavoritesStore implements FavoritesStore {
  SharedPreferencesFavoritesStore([SharedPreferencesAsync? storage])
    : _storage = storage ?? SharedPreferencesAsync();

  static const key = 'favorites';

  final SharedPreferencesAsync _storage;

  /// A failed read of the device is rethrown. Bad content never throws
  /// (§8.2.5): the non-blank strings are kept, each once, in order, and
  /// anything else gives an empty list.
  @override
  Future<List<String>> load() async {
    final text = await _storage.getString(key);
    if (text == null) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (error) {
      debugPrint('SharedPreferencesFavoritesStore: bad favorites: $error');
      return const [];
    }
    if (decoded is! List) {
      debugPrint('SharedPreferencesFavoritesStore: favorites is not a list');
      return const [];
    }
    return LinkedHashSet<String>.of(
      decoded.whereType<String>().where((n) => n.trim().isNotEmpty),
    ).toList();
  }

  /// Throws if the write fails (*a).
  @override
  Future<void> save(List<String> monnigNumbers) =>
      _storage.setString(key, jsonEncode(monnigNumbers));
}
