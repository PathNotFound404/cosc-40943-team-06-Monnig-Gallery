// UC-DAT-save-favorite: the Favorites state, against the in-memory store
// (dat.md, Tests: *a list unreadable, *a two quick taps).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/favorites.dart';

/// A store that counts saves and can hold one open until released.
class _HeldStore extends InMemoryFavoritesStore {
  _HeldStore([super.saved]);

  int saves = 0;
  Completer<void>? hold;

  @override
  Future<void> save(List<String> monnigNumbers) async {
    saves++;
    await hold?.future;
    await super.save(monnigNumbers);
  }
}

/// A store whose reads can be held open until released.
class _HeldReadStore extends InMemoryFavoritesStore {
  _HeldReadStore([super.saved]);

  int saves = 0;
  Completer<void>? holdRead;

  @override
  Future<List<String>> load() async {
    await holdRead?.future;
    return super.load();
  }

  @override
  Future<void> save(List<String> monnigNumbers) async {
    saves++;
    await super.save(monnigNumbers);
  }
}

Future<Favorites> _launch(FavoritesStore store) async {
  final favorites = Favorites(store);
  await favorites.load();
  return favorites;
}

void main() {
  test('step 3 and 2a1: a toggle saves first, then adds or removes, '
      'keeping the others in order', () async {
    final store = _HeldStore(['M1.1', 'M2.1']);
    final favorites = await _launch(store);
    var changes = 0;
    favorites.addListener(() => changes++);

    expect(await favorites.toggle('M3.1'), FavoriteToggle.added);
    expect(store.saved, ['M1.1', 'M2.1', 'M3.1']);
    expect(favorites.contains('M3.1'), isTrue);

    expect(await favorites.toggle('M1.1'), FavoriteToggle.removed);
    expect(store.saved, ['M2.1', 'M3.1']);
    expect(favorites.contains('M1.1'), isFalse);

    // Saved again after removal: it goes to the end.
    expect(await favorites.toggle('M1.1'), FavoriteToggle.added);
    expect(store.saved, ['M2.1', 'M3.1', 'M1.1']);
    expect(changes, 3);
  });

  test('*a: a failed save changes nothing and notifies no one', () async {
    final store = InMemoryFavoritesStore(['M1.1']);
    final favorites = await _launch(store);
    var changes = 0;
    favorites.addListener(() => changes++);
    store.failSaves = true;

    expect(await favorites.toggle('M2.1'), FavoriteToggle.failed);
    expect(await favorites.toggle('M1.1'), FavoriteToggle.failed);

    expect(store.saved, ['M1.1']);
    expect(favorites.contains('M1.1'), isTrue);
    expect(favorites.contains('M2.1'), isFalse);
    expect(changes, 0);
  });

  test('removing the last favorite saves an empty list', () async {
    final store = InMemoryFavoritesStore(['M1.1']);
    final favorites = await _launch(store);

    expect(await favorites.toggle('M1.1'), FavoriteToggle.removed);
    expect(store.saved, isEmpty);
  });

  group('*a, the list is unreadable at launch', () {
    late _HeldStore store;
    late Favorites favorites;

    setUp(() async {
      store = _HeldStore(['M1.1', 'M2.1'])..failReads = true;
      favorites = await _launch(store);
    });

    test('nothing is a favorite', () {
      expect(favorites.contains('M1.1'), isFalse);
    });

    test('a toggle whose second read also fails returns failed and never '
        'saves', () async {
      expect(await favorites.toggle('M3.1'), FavoriteToggle.failed);
      expect(store.saves, 0);
      expect(store.saved, ['M1.1', 'M2.1']);
    });

    test('a second read that lacks the number adds it, keeping the earlier '
        'favorites', () async {
      store.failReads = false;
      expect(await favorites.toggle('M3.1'), FavoriteToggle.added);
      expect(store.saved, ['M1.1', 'M2.1', 'M3.1']);
      expect(favorites.contains('M1.1'), isTrue);
    });

    test('a second read that holds the number returns added, saves nothing '
        'and never removes it', () async {
      store.failReads = false;
      expect(await favorites.toggle('M1.1'), FavoriteToggle.added);
      expect(store.saves, 0);
      expect(store.saved, ['M1.1', 'M2.1']);
      expect(favorites.contains('M1.1'), isTrue);
    });

    test('a second read that succeeds before a failed save returns failed, '
        'and the set holds the read list', () async {
      store
        ..failReads = false
        ..failSaves = true;
      var changes = 0;
      favorites.addListener(() => changes++);

      expect(await favorites.toggle('M3.1'), FavoriteToggle.failed);
      expect(favorites.contains('M1.1'), isTrue);
      expect(favorites.contains('M2.1'), isTrue);
      expect(favorites.contains('M3.1'), isFalse);
      expect(changes, 1);

      // The list is readable now: the next toggle is an ordinary one.
      store.failSaves = false;
      expect(await favorites.toggle('M1.1'), FavoriteToggle.removed);
    });
  });

  test('*a, two quick taps: a toggle while another is saving is ignored, '
      'for any meteorite', () async {
    final store = _HeldStore()..hold = Completer<void>();
    final favorites = await _launch(store);
    var changes = 0;
    favorites.addListener(() => changes++);

    final first = favorites.toggle('M1.1');
    expect(await favorites.toggle('M1.1'), FavoriteToggle.ignored);
    expect(await favorites.toggle('M2.1'), FavoriteToggle.ignored);
    store.hold!.complete();

    expect(await first, FavoriteToggle.added);
    expect(store.saves, 1);
    expect(changes, 1);
    expect(store.saved, ['M1.1']);
  });

  group('UC-DAT-view-favorites: load and toggle together', () {
    test('isEmpty and isUnreadable follow each load', () async {
      final store = InMemoryFavoritesStore(['M1.1']);
      final favorites = await _launch(store);
      expect(favorites.isEmpty, isFalse);
      expect(favorites.isUnreadable, isFalse);

      store.failReads = true;
      await favorites.load();
      expect(favorites.isEmpty, isTrue);
      expect(favorites.isUnreadable, isTrue);

      store
        ..failReads = false
        ..saved = [];
      await favorites.load();
      expect(favorites.isEmpty, isTrue);
      expect(favorites.isUnreadable, isFalse);

      store.saved = ['M2.1'];
      await favorites.load();
      expect(favorites.isEmpty, isFalse);
      expect(favorites.contains('M2.1'), isTrue);
    });

    test('a load while a toggle is saving reads nothing and keeps the '
        "toggle's result", () async {
      final store = _HeldStore(['M1.1']);
      final favorites = await _launch(store);
      store.hold = Completer<void>();
      final toggle = favorites.toggle('M2.1');
      store.saved = ['M9.1']; // What a stray read would find.
      await favorites.load();
      store.hold!.complete();
      expect(await toggle, FavoriteToggle.added);
      expect(favorites.contains('M2.1'), isTrue);
      expect(favorites.contains('M9.1'), isFalse);
    });

    test(
      'a toggle while a load is reading is ignored and saves nothing',
      () async {
        final store = _HeldReadStore(['M1.1']);
        final favorites = await _launch(store);
        store.holdRead = Completer<void>();
        final load = favorites.load();
        expect(await favorites.toggle('M2.1'), FavoriteToggle.ignored);
        store.holdRead!.complete();
        await load;
        expect(store.saves, 0);
        expect(favorites.contains('M2.1'), isFalse);
      },
    );
  });
}
