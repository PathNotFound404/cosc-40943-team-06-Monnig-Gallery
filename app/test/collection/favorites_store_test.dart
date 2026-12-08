// UC-DAT-save-favorite: the Favorites Store on the device (dat.md, Tests:
// POST-3, bad stored data).
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/shared_preferences_favorites_store.dart';
import 'package:monnig_gallery/preferences/shared_preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device storage held in memory, keyed like the real one.
// ignore: must_be_immutable
class _FakeStorage extends Fake implements SharedPreferencesAsync {
  final Map<String, String> values = {};
  bool failReads = false;

  @override
  Future<String?> getString(String key) async {
    if (failReads) throw Exception('cannot read');
    return values[key];
  }

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }
}

void main() {
  late _FakeStorage storage;
  setUp(() => storage = _FakeStorage());

  Future<List<String>> loadStored(String text) {
    storage.values[SharedPreferencesFavoritesStore.key] = text;
    return SharedPreferencesFavoritesStore(storage).load();
  }

  test('POST-3: a new store over the same storage loads the saved list in '
      'the same order', () async {
    await SharedPreferencesFavoritesStore(storage)
        .save(['M3.1', 'M1.1', 'M2.1']);

    expect(await SharedPreferencesFavoritesStore(storage).load(), [
      'M3.1',
      'M1.1',
      'M2.1',
    ]);
  });

  test('nothing stored is an empty list', () async {
    expect(await SharedPreferencesFavoritesStore(storage).load(), isEmpty);
  });

  test('favorites have their own key, apart from the preferences record '
      '(OI-41)', () async {
    await SharedPreferencesFavoritesStore(storage).save(['M1.1']);
    expect(storage.values.keys, ['favorites']);
    expect(
      SharedPreferencesFavoritesStore.key,
      isNot(SharedPreferencesStore.key),
    );
  });

  test('removing the last favorite saves []', () async {
    final favorites = Favorites(SharedPreferencesFavoritesStore(storage));
    await favorites.toggle('M1.1');
    await favorites.toggle('M1.1');
    expect(storage.values['favorites'], '[]');
  });

  group('bad stored data loads without throwing (§8.2.5)', () {
    test('invalid JSON', () async {
      expect(await loadStored('["M1.1",'), isEmpty);
    });

    test('a top level that is not an array', () async {
      expect(await loadStored('{"M1.1": true}'), isEmpty);
      expect(await loadStored('"M1.1"'), isEmpty);
    });

    test('non-strings and blank strings are left out', () async {
      expect(
        await loadStored('["M1.1", 7, null, "", "  ", {"a": 1}, "M2.1"]'),
        ['M1.1', 'M2.1'],
      );
    });

    test('duplicates are kept once, in order', () async {
      expect(await loadStored('["M2.1", "M1.1", "M2.1"]'), ['M2.1', 'M1.1']);
    });
  });

  test('an exception from getString itself is rethrown', () async {
    storage.failReads = true;
    expect(SharedPreferencesFavoritesStore(storage).load(), throwsException);
  });
}
