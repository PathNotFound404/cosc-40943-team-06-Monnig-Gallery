// UC-DAT-view-favorites: the Favorites screen, the main flow and every
// extension that can be tested here (dat.md, Tests). Offline is manual.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/screens/favorite_star.dart';
import 'package:monnig_gallery/collection/screens/favorites_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:provider/provider.dart';

import '../support/collection_harness.dart';

const _abee = Meteorite(monnigNumber: 'M1.1', meteoriteName: 'Abee');
const _beaver = Meteorite(monnigNumber: 'M2.1', meteoriteName: 'Beaver');
const _canyon = Meteorite(monnigNumber: 'M3.1', meteoriteName: 'Canyon');
const _gibeon = Meteorite(monnigNumber: 'M4.1', meteoriteName: 'Gibeon');
const _toluca = Meteorite(monnigNumber: 'M8.1', meteoriteName: 'Toluca');
const _all = [_toluca, _gibeon, _canyon, _beaver, _abee];

/// A store whose saves can be held open until the test releases them.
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

/// What the screen reader was asked to announce.
List<String> _announcements(WidgetTester tester) {
  final log = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      final m = message as Map;
      if (m['type'] == 'announce') log.add((m['data'] as Map)['message']);
      return null;
    },
  );
  addTearDown(
    () => messenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      null,
    ),
  );
  return log;
}

/// Launches the app with [store] and opens Favorites from the Database tab
/// (Trigger, step 1).
Future<void> _openFavorites(
  WidgetTester tester,
  FavoritesStore store, {
  ControllableMeteoriteRepository? repository,
  AppLanguage language = AppLanguage.english,
  TextSize textSize = TextSize.medium,
  bool settle = true,
  void Function()? beforeOpening,
}) async {
  await pumpApp(
    tester,
    repository ?? ControllableMeteoriteRepository(_all),
    favorites: store,
    language: language,
    textSize: textSize,
  );
  final spanish = language == AppLanguage.spanish;
  await selectTab(tester, spanish ? 'Base de datos' : 'Database');
  await tester.pumpAndSettle();
  beforeOpening?.call();
  await tester.tap(find.text(spanish ? 'Favoritos' : 'Favorites'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Favorites _favorites(WidgetTester tester) => Provider.of<Favorites>(
  tester.element(find.byType(FavoritesScreen)),
  listen: false,
);

/// The names of the listed rows, top to bottom.
List<String> _rowNames(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(
    find.descendant(
      of: find.byType(FavoritesScreen),
      matching: find.byType(ListTile),
    ),
  ))
    ((tile.title! as Text).data!),
];

Finder _star(String name) =>
    find.bySemanticsLabel('Remove $name from favorites');

void main() {
  testWidgets('main (steps 1–5), POST-1: the saved meteorites, A to Z, each '
      'opens its view, and Back keeps the place', (tester) async {
    final repository = ControllableMeteoriteRepository(_all);
    await _openFavorites(
      tester,
      InMemoryFavoritesStore(['M8.1', 'M1.1', 'M3.1']),
      repository: repository,
    );

    expect(_rowNames(tester), ['Abee', 'Canyon', 'Toluca']);
    expect(find.text('M1.1'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(FavoritesScreen),
        matching: find.byIcon(Icons.star),
      ),
      findsNWidgets(3),
    );
    final calls = repository.getAllCalls;

    await tester.tap(find.text('Canyon'));
    await tester.pumpAndSettle();
    final view = tester.widget<MeteoriteDetailScreen>(
      find.byType(MeteoriteDetailScreen),
    );
    expect(view.meteorite.monnigNumber, 'M3.1');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['Abee', 'Canyon', 'Toluca']);
    expect(repository.getAllCalls, calls);
  });

  testWidgets('2a: no favorites says so and how to save one, without '
      'waiting for the content', (tester) async {
    final repository = ControllableMeteoriteRepository(_all);
    await _openFavorites(
      tester,
      InMemoryFavoritesStore(),
      repository: repository,
      settle: false,
      beforeOpening: () => repository.hold = true,
    );
    expect(repository.heldLoads, greaterThan(0));
    expect(find.text('You have no favorites yet.'), findsOneWidget);
    expect(
      find.text('Open a meteorite and select the star to save it.'),
      findsOneWidget,
    );
    repository.release();
  });

  testWidgets('2a in Spanish', (tester) async {
    await _openFavorites(
      tester,
      InMemoryFavoritesStore(),
      language: AppLanguage.spanish,
    );
    expect(find.text('Todavía no tienes favoritos.'), findsOneWidget);
    expect(
      find.text('Abre un meteorito y selecciona la estrella para guardarlo.'),
      findsOneWidget,
    );
  });

  testWidgets('2b: an unreadable list is an error with Try again, never '
      '"no favorites"', (tester) async {
    final announced = _announcements(tester);
    final store = InMemoryFavoritesStore(['M1.1'])..failReads = true;
    await _openFavorites(tester, store);

    expect(find.text('Your favorites could not be read.'), findsOneWidget);
    expect(find.text('You have no favorites yet.'), findsNothing);
    expect(find.textContaining('cannot read'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Your favorites could not be read.'), findsOneWidget);
    expect(announced, ['Your favorites could not be read.']);

    store.failReads = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['Abee']);
  });

  testWidgets('3a: content that fails to load is an error with Try again; '
      'one retry at a time; a failed retry is announced', (tester) async {
    final announced = _announcements(tester);
    final repository = ControllableMeteoriteRepository(_all)..fail = true;
    await _openFavorites(
      tester,
      InMemoryFavoritesStore(['M1.1']),
      repository: repository,
    );
    expect(find.text('Your favorites could not be loaded.'), findsOneWidget);
    expect(find.textContaining('test'), findsNothing);

    // Two taps while the first retry is held make one call.
    repository.hold = true;
    final before = repository.getAllCalls;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('Try again'), findsNothing); // Loading.
    repository.release();
    await tester.pumpAndSettle();
    expect(repository.getAllCalls, before + 1);
    expect(find.text('Your favorites could not be loaded.'), findsOneWidget);
    expect(announced, ['Your favorites could not be loaded.']);

    repository
      ..hold = false
      ..fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['Abee']);
  });

  testWidgets('3b: a saved number with no record is left out and kept; if '
      'none has a record, 2a shows', (tester) async {
    final store = InMemoryFavoritesStore(['M1.1', 'M99.1']);
    await _openFavorites(tester, store);
    expect(_rowNames(tester), ['Abee']);
    expect(store.saved, contains('M99.1'));

    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    expect(find.text('You have no favorites yet.'), findsOneWidget);
    expect(store.saved, ['M99.1']);
  });

  testWidgets('5a1, 5a2: the star removes the row and offers Undo, with no '
      'separate announcement', (tester) async {
    final announced = _announcements(tester);
    final store = InMemoryFavoritesStore(['M1.1', 'M2.1', 'M3.1']);
    await _openFavorites(tester, store);

    await tester.tap(_star('Beaver'));
    await tester.pump();
    expect(_rowNames(tester), ['Abee', 'Canyon']);
    expect(store.saved, ['M1.1', 'M3.1']);
    expect(find.text('Removed from favorites'), findsOneWidget);
    expect(find.widgetWithText(SnackBarAction, 'Undo'), findsOneWidget);
    expect(announced, isEmpty);

    // Above the tab bar.
    expect(
      tester.getBottomLeft(find.byType(SnackBar)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );

    // A second removal replaces the first snack bar.
    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.tap(_star('Canyon'));
    await tester.pumpAndSettle();
    expect(find.text('You have no favorites yet.'), findsOneWidget);
    expect(store.saved, isEmpty);
  });

  testWidgets('5a3: Undo puts the favorite back in its place and says so', (
    tester,
  ) async {
    final announced = _announcements(tester);
    final store = InMemoryFavoritesStore(['M1.1', 'M2.1', 'M3.1']);
    await _openFavorites(tester, store);

    await tester.tap(_star('Beaver'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['Abee', 'Beaver', 'Canyon']);
    expect(store.saved, containsAll(['M1.1', 'M2.1', 'M3.1']));
    expect(announced, ['Saved to favorites']);
  });

  testWidgets('5a3: Undo never removes a favorite saved again meanwhile', (
    tester,
  ) async {
    final store = _HeldStore(['M1.1']);
    await _openFavorites(tester, store);

    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    await _favorites(tester).toggle('M1.1'); // Saved again elsewhere.
    final saves = store.saves;
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.saved, ['M1.1']);
    expect(store.saves, saves);
  });

  testWidgets('5a3: an Undo that cannot be saved says so', (tester) async {
    final store = InMemoryFavoritesStore(['M1.1', 'M2.1']);
    await _openFavorites(tester, store);

    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    store.failSaves = true;
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('The favorite could not be saved.'), findsOneWidget);
    expect(_rowNames(tester), ['Beaver']);
  });

  testWidgets('5a3: Undo after leaving the screen still restores it', (
    tester,
  ) async {
    final store = InMemoryFavoritesStore(['M1.1', 'M2.1']);
    await _openFavorites(tester, store);

    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.saved, containsAll(['M1.1', 'M2.1']));
  });

  testWidgets('5a2: without a screen reader the Undo snack bar closes '
      'itself', (tester) async {
    await _openFavorites(tester, InMemoryFavoritesStore(['M1.1', 'M2.1']));
    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('5a2: with a screen reader on, the Undo snack bar stays, with '
      'a close control', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = InMemoryFavoritesStore(['M1.1', 'M2.1']);
    await _openFavorites(tester, store);

    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    expect(store.saved, ['M2.1']);
  });

  for (final (language, message) in [
    (AppLanguage.english, 'The favorite could not be removed.'),
    (AppLanguage.spanish, 'No se pudo quitar el favorito.'),
  ]) {
    testWidgets('5a4 (${language.name}): a remove that cannot be saved keeps '
        'the row and says so, with no Undo', (tester) async {
      final store = InMemoryFavoritesStore(['M1.1'])..failSaves = true;
      await _openFavorites(tester, store, language: language);

      final label = language == AppLanguage.english
          ? 'Remove Abee from favorites'
          : 'Quitar Abee de favoritos';
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pumpAndSettle();
      expect(_rowNames(tester), ['Abee']);
      expect(store.saved, ['M1.1']);
      expect(find.text(message), findsOneWidget);
      expect(find.byType(SnackBarAction), findsNothing);
      expect(find.textContaining('storage full'), findsNothing);
    });
  }

  testWidgets('5a, two quick taps: a second star tap during a save does '
      'nothing', (tester) async {
    final store = _HeldStore(['M1.1', 'M2.1']);
    await _openFavorites(tester, store);

    store.hold = Completer<void>();
    await tester.tap(_star('Abee'));
    await tester.pump();
    await tester.tap(_star('Beaver'));
    await tester.pump();
    store.hold!.complete();
    await tester.pumpAndSettle();
    expect(store.saves, 1);
    expect(store.saved, ['M2.1']);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('kept current: removing in the view, and saving elsewhere, '
      'change the list', (tester) async {
    await _openFavorites(tester, InMemoryFavoritesStore(['M1.1', 'M2.1']));

    await tester.tap(find.text('Abee'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FavoriteStar));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['Beaver']);

    // A favorite saved elsewhere (another tab's view) appears at once.
    await _favorites(tester).toggle('M8.1');
    await tester.pumpAndSettle();
    expect(_rowNames(tester), ['Beaver', 'Toluca']);
  });

  testWidgets('accessibility: each row is its name, and its star is its own '
      'labeled control with no tooltip', (tester) async {
    final handle = tester.ensureSemantics();
    await _openFavorites(
      tester,
      InMemoryFavoritesStore(['M1.1', 'M77.1']),
      repository: ControllableMeteoriteRepository([
        ..._all,
        const Meteorite(monnigNumber: 'M77.1', meteoriteName: ''),
      ]),
    );
    expect(find.bySemanticsLabel('Abee'), findsOneWidget);
    expect(_star('Abee'), findsOneWidget);
    expect(_star('[NOT INDICATED]'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Tooltip),
      ),
      findsNothing,
    );
    handle.dispose();
  });

  testWidgets('accessibility: the star is labeled in Spanish', (tester) async {
    final handle = tester.ensureSemantics();
    await _openFavorites(
      tester,
      InMemoryFavoritesStore(['M1.1']),
      language: AppLanguage.spanish,
    );
    expect(find.bySemanticsLabel('Quitar Abee de favoritos'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('accessibility: at the largest text size with a device scale '
      'of 2.0, nothing overflows', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final longName = '${List.filled(60, 'Wide').join(' ')}A';
    await _openFavorites(
      tester,
      InMemoryFavoritesStore(['M1.1', 'M9.1']),
      textSize: TextSize.values.last,
      repository: ControllableMeteoriteRepository([
        _abee,
        Meteorite(monnigNumber: 'M9.1', meteoriteName: longName),
      ]),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(_star('Abee'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await _favorites(tester).toggle('M9.1');
    await tester.pumpAndSettle();
    expect(find.text('You have no favorites yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
