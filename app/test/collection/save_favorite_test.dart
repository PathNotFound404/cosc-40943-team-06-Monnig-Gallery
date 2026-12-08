// UC-DAT-save-favorite: the star in the meteorite view, the main flow and
// every extension that can be tested here (dat.md, Tests). *b is manual.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/collection/screens/favorite_star.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';

import '../support/collection_harness.dart';
import '../tour/tour_harness.dart';

const _toluca = Meteorite(
  monnigNumber: 'M8.1',
  meteoriteName: 'Toluca',
  country: 'Mexico',
  descriptions: {'en': 'Found before 1776.'},
);

/// A store whose saves can be held open until the test releases them.
class _HeldStore extends InMemoryFavoritesStore {
  Completer<void>? hold;

  @override
  Future<void> save(List<String> monnigNumbers) async {
    final gate = hold;
    if (gate != null) await gate.future;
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

/// Opens the view of [meteorite] from a page with an Open button, so Back
/// can close it, with favorites loaded from [store].
Future<void> _open(
  WidgetTester tester,
  FavoritesStore store, {
  Meteorite meteorite = _toluca,
  MeteoriteRepository? repository,
  Locale locale = const Locale('en'),
  bool settle = true,
}) async {
  final favorites = Favorites(store);
  await favorites.load();
  await tester.pumpWidget(
    tourApp(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MeteoriteDetailScreen(meteorite: meteorite),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
      meteorites: repository ?? FakeMeteoriteRepository([meteorite]),
      locale: locale,
      favorites: favorites,
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
}

final _star = find.byType(FavoriteStar);
final _filled = find.descendant(of: _star, matching: find.byIcon(Icons.star));
final _outlined = find.descendant(
  of: _star,
  matching: find.byIcon(Icons.star_outline),
);

Future<void> _tapStar(WidgetTester tester) async {
  await tester.tap(_star);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('main (steps 1–5): an outlined star fills, the number is saved '
      'once, one announcement, and the view stays where it was', (
    tester,
  ) async {
    await usePhone(tester, size: const Size(360, 480));
    final store = InMemoryFavoritesStore(['M1.1']);
    final repository = CountingMeteorites([_toluca]);
    await _open(tester, store, repository: repository);
    final said = _announcements(tester);
    expect(_outlined, findsOneWidget);

    final page = find
        .descendant(
          of: find.byType(MeteoriteDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(page, const Offset(0, -150));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(page).position.pixels;
    expect(offset, greaterThan(0));
    final calls = repository.calls;

    await _tapStar(tester);

    expect(_filled, findsOneWidget);
    expect(store.saved, ['M1.1', 'M8.1']);
    expect(said, ['Saved to favorites']);
    expect(find.byType(MeteoriteDetailScreen), findsOneWidget);
    expect(tester.state<ScrollableState>(page).position.pixels, offset);
    expect(repository.calls, calls);
  });

  testWidgets('2a: a filled star empties, the number is removed, the others '
      'are kept, and one announcement', (tester) async {
    final store = InMemoryFavoritesStore(['M1.1', 'M8.1', 'M2.1']);
    await _open(tester, store);
    final said = _announcements(tester);
    expect(_filled, findsOneWidget);

    await _tapStar(tester);

    expect(_outlined, findsOneWidget);
    expect(store.saved, ['M1.1', 'M2.1']);
    expect(said, ['Removed from favorites']);
  });

  group('*a, the save fails', () {
    for (final (locale, saveFailed, removeFailed) in [
      (
        const Locale('en'),
        'The favorite could not be saved.',
        'The favorite could not be removed.',
      ),
      (
        const Locale('es'),
        'No se pudo guardar el favorito.',
        'No se pudo quitar el favorito.',
      ),
    ]) {
      testWidgets('an outlined star stays outlined, with the message '
          '(${locale.languageCode})', (tester) async {
        final store = InMemoryFavoritesStore(['M1.1'])..failSaves = true;
        await _open(tester, store, locale: locale);
        final said = _announcements(tester);

        await _tapStar(tester);

        expect(_outlined, findsOneWidget);
        expect(store.saved, ['M1.1']);
        expect(said, isEmpty);
        expect(find.text(saveFailed), findsOneWidget);
        expect(find.textContaining('storage full'), findsNothing);
        expect(find.textContaining('Exception'), findsNothing);
        expect(
          tester
              .widget<IconButton>(
                find.descendant(of: _star, matching: find.byType(IconButton)),
              )
              .onPressed,
          isNotNull,
        );
      });

      testWidgets('a filled star stays filled, with the message '
          '(${locale.languageCode})', (tester) async {
        final store = InMemoryFavoritesStore(['M8.1'])..failSaves = true;
        await _open(tester, store, locale: locale);
        final said = _announcements(tester);

        await _tapStar(tester);

        expect(_filled, findsOneWidget);
        expect(store.saved, ['M8.1']);
        expect(said, isEmpty);
        expect(find.text(removeFailed), findsOneWidget);
        expect(find.textContaining('storage full'), findsNothing);
      });
    }
  });

  testWidgets('*a, the list cannot be read: the message, and nothing is '
      'overwritten', (tester) async {
    final store = InMemoryFavoritesStore(['M1.1'])..failReads = true;
    await _open(tester, store);

    await _tapStar(tester);

    expect(_outlined, findsOneWidget);
    expect(store.saved, ['M1.1']);
    expect(find.text('The favorite could not be saved.'), findsOneWidget);
  });

  testWidgets('*a, two quick taps: a tap during a save sends no second '
      'announcement and no message', (tester) async {
    final store = _HeldStore()..hold = Completer<void>();
    await _open(tester, store);
    final said = _announcements(tester);

    await tester.tap(_star);
    await tester.pump();
    await tester.tap(_star);
    await tester.pump();
    store.hold!.complete();
    await tester.pumpAndSettle();

    expect(_filled, findsOneWidget);
    expect(store.saved, ['M8.1']);
    expect(said, ['Saved to favorites']);
    expect(find.byType(SnackBar), findsNothing);
  });

  group('*a, the view is closed during the save', () {
    testWidgets('a save that fails still shows its message', (tester) async {
      final store = _HeldStore()
        ..hold = Completer<void>()
        ..failSaves = true;
      await _open(tester, store);

      await tester.tap(_star);
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MeteoriteDetailScreen), findsNothing);
      store.hold!.complete();
      await tester.pumpAndSettle();

      expect(find.text('The favorite could not be saved.'), findsOneWidget);
    });

    testWidgets('a save that succeeds is not announced', (tester) async {
      final store = _HeldStore()..hold = Completer<void>();
      await _open(tester, store);
      final said = _announcements(tester);

      await tester.tap(_star);
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      store.hold!.complete();
      await tester.pumpAndSettle();

      expect(store.saved, ['M8.1']);
      expect(said, isEmpty);
    });
  });

  testWidgets('*a, where the message shows: above the tab bar, and the star '
      'is still visible and selectable', (tester) async {
    final store = InMemoryFavoritesStore()..failSaves = true;
    await pumpApp(tester, FakeMeteoriteRepository(), favorites: store);
    await tester.pumpAndSettle();
    await selectTab(tester, 'Database');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toluca'));
    await tester.pumpAndSettle();

    await tester.tap(_star);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));

    final message = find.text('The favorite could not be saved.');
    expect(message, findsOneWidget);
    expect(
      tester.getRect(find.byType(SnackBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(NavigationBar)).top),
    );
    final star = tester.getRect(_star);
    expect(star.overlaps(tester.getRect(find.byType(SnackBar))), isFalse);
    expect(
      find
          .descendant(of: _star, matching: find.byType(IconButton))
          .hitTestable(),
      findsOneWidget,
    );

    // Selectable while the message shows: the retry is a real save.
    store.failSaves = false;
    await tester.tap(_star);
    await tester.pumpAndSettle();
    expect(_filled, findsOneWidget);
    expect(store.saved, ['M8']);
  });

  testWidgets('POST-3: building the app again with the same store shows the '
      'star filled', (tester) async {
    final store = InMemoryFavoritesStore();
    Future<void> openToluca() async {
      await pumpApp(tester, FakeMeteoriteRepository(), favorites: store);
      await tester.pumpAndSettle();
      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toluca'));
      await tester.pumpAndSettle();
    }

    await openToluca();
    await _tapStar(tester);
    expect(store.saved, ['M8']);

    // A new launch on the same device.
    await tester.pumpWidget(const SizedBox());
    await openToluca();
    expect(_filled, findsOneWidget);
  });

  group('PRE-1: the star shows only with the details', () {
    testWidgets('not while loading, then once the details show', (
      tester,
    ) async {
      final repository = ControllableMeteoriteRepository([_toluca])
        ..hold = true;
      await _open(
        tester,
        InMemoryFavoritesStore(),
        repository: repository,
        settle: false,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_star, findsNothing);

      repository.release();
      await tester.pumpAndSettle();
      expect(find.text('Mexico'), findsOneWidget);
      expect(_star, findsOneWidget);
    });

    testWidgets('not after a load failure (view 3a)', (tester) async {
      final repository = ControllableMeteoriteRepository([_toluca])
        ..fail = true;
      await _open(tester, InMemoryFavoritesStore(), repository: repository);
      expect(find.text('Try again'), findsOneWidget);
      expect(_star, findsNothing);
    });

    testWidgets('not when the meteorite is no longer available (view 3b)', (
      tester,
    ) async {
      await _open(
        tester,
        InMemoryFavoritesStore(),
        repository: FakeMeteoriteRepository(const []),
      );
      expect(
        find.text('This meteorite is no longer available.'),
        findsOneWidget,
      );
      expect(_star, findsNothing);
    });
  });

  testWidgets('one state: favoriting on the Database tab fills the star of '
      'the same meteorite on the Map tab', (tester) async {
    await pumpApp(tester, FakeMeteoriteRepository(tourMeteorites));
    await tester.pumpAndSettle();

    // Map tab: Room 1, Irons, Toluca (display 8).
    await tester.scrollUntilVisible(
      find.widgetWithText(ListTile, 'Room 1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(ListTile, 'Room 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Irons'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Toluca'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Toluca'));
    await tester.pumpAndSettle();
    expect(_outlined, findsOneWidget);

    // Database tab: the same meteorite, favorited there.
    await selectTab(tester, 'Database');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toluca'));
    await tester.pumpAndSettle();
    await tester.tap(_star.hitTestable());
    await tester.pumpAndSettle();

    await selectTab(tester, 'Map');
    await tester.pumpAndSettle();
    expect(_filled.hitTestable(), findsOneWidget);
  });

  group('accessibility', () {
    for (final (locale, save, remove) in [
      (const Locale('en'), 'Save favorite', 'Remove favorite'),
      (const Locale('es'), 'Guardar favorito', 'Quitar favorito'),
    ]) {
      testWidgets('the label is the action, in semantics only '
          '(${locale.languageCode})', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, InMemoryFavoritesStore(), locale: locale);

        expect(find.bySemanticsLabel(save), findsOneWidget);
        expect(find.text(save), findsNothing);

        await _tapStar(tester);
        expect(find.bySemanticsLabel(remove), findsOneWidget);
        expect(find.text(remove), findsNothing);
        handle.dispose();
      });
    }

    testWidgets('no tooltip, and a long press shows no text', (tester) async {
      await _open(tester, InMemoryFavoritesStore());
      expect(
        find.descendant(of: _star, matching: find.byType(Tooltip)),
        findsNothing,
      );
      final textsBefore = find.byType(Text).evaluate().length;

      await tester.longPress(_star);
      await tester.pumpAndSettle();

      expect(find.byType(Text).evaluate().length, textsBefore);
    });

    testWidgets('the two states use different icons', (tester) async {
      await _open(tester, InMemoryFavoritesStore());
      expect(_outlined, findsOneWidget);
      expect(_filled, findsNothing);
      await _tapStar(tester);
      expect(_filled, findsOneWidget);
      expect(_outlined, findsNothing);
    });
  });

  group('the bulge', () {
    /// The star's size now, as a multiple of its own.
    double scaleOf(WidgetTester tester) => tester
        .widget<ScaleTransition>(
          find.descendant(of: _star, matching: find.byType(ScaleTransition)),
        )
        .scale
        .value;

    /// Taps the star and returns its largest size during the bulge.
    Future<double> peakAfterTap(WidgetTester tester) async {
      await tester.tap(_star);
      var peak = scaleOf(tester);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (scaleOf(tester) > peak) peak = scaleOf(tester);
      }
      return peak;
    }

    testWidgets('saving makes the star grow briefly, then return to its '
        'size', (tester) async {
      await _open(tester, InMemoryFavoritesStore());
      expect(scaleOf(tester), 1.0);

      final peak = await peakAfterTap(tester);
      await tester.pumpAndSettle();

      expect(peak, greaterThan(1.2));
      expect(peak, lessThanOrEqualTo(FavoriteStar.bulgeScale));
      expect(scaleOf(tester), 1.0);
      expect(_filled, findsOneWidget);
    });

    testWidgets('removing bulges too', (tester) async {
      await _open(tester, InMemoryFavoritesStore(['M8.1']));

      expect(await peakAfterTap(tester), greaterThan(1.2));
      await tester.pumpAndSettle();
      expect(_outlined, findsOneWidget);
    });

    testWidgets('*a: a failed save does not bulge', (tester) async {
      await _open(tester, InMemoryFavoritesStore()..failSaves = true);

      expect(await peakAfterTap(tester), 1.0);
      await tester.pumpAndSettle();
      expect(_outlined, findsOneWidget);
    });

    testWidgets('no bulge when the device asks for reduced motion', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _open(tester, InMemoryFavoritesStore());

      expect(await peakAfterTap(tester), 1.0);
      await tester.pumpAndSettle();
      expect(_filled, findsOneWidget);
    });
  });
}
