// UC-DAT-view-meteorite: the main flow and every extension that can happen in
// release 1.0 (2a and 2b are from the Spring), with a fake repository and a
// fake speech service.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/collection/screens/database_screen.dart';
import 'package:monnig_gallery/collection/screens/full_screen_photo_page.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_list_item.dart';
import 'package:monnig_gallery/collection/screens/model_3d_screen.dart';
import 'package:monnig_gallery/collection/screens/photo_gallery.dart';
import 'package:monnig_gallery/collection/screens/similar_meteorites_screen.dart';
import 'package:monnig_gallery/speech/listen_button.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:provider/provider.dart';

import '../support/collection_harness.dart';
import '../tour/tour_harness.dart';

const _photos = [
  'assets/images/Toluca.png',
  'assets/images/Brenham.png',
  'assets/images/Esquel.png',
];

const _loadFailed = "This meteorite's details could not be loaded.";
const _notAvailable = 'This meteorite is no longer available.';

Meteorite _full({List<String> images = const []}) => Meteorite(
  monnigNumber: 'M1203.1',
  meteoriteName: 'Benguerir',
  meteoriteClass: 'Ordinary Chondrite',
  group: 'LL',
  composition: 'Olivine',
  country: 'Morocco',
  locationFound: 'Near Benguerir',
  dateFound: '1145hrs, Nov. 22, 2004',
  fall: true,
  descriptions: const {'en': 'It fell near a town.'},
  images: images,
);

/// Opens the view from a page with an Open button, so it can be closed.
/// [photos] are loaded first, so the gallery shows them at once.
Future<void> _open(
  WidgetTester tester,
  Meteorite selected, {
  MeteoriteRepository? repository,
  Locale locale = const Locale('en'),
  double textScale = 1,
  List<String> photos = const [],
  bool settle = true,
}) async {
  await tester.pumpWidget(
    tourApp(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MeteoriteDetailScreen(meteorite: selected),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
      meteorites: repository ?? FakeMeteoriteRepository([selected]),
      locale: locale,
      textScale: textScale,
    ),
  );
  await tester.pumpAndSettle();
  final context = tester.element(find.text('Open'));
  await tester.runAsync(() async {
    for (final photo in photos) {
      await precacheImage(AssetImage(photo), context);
    }
  });
  await tester.tap(find.text('Open'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // A spinner never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
}

FakeSpeechService _speech(WidgetTester tester) =>
    tester.element(find.byType(MeteoriteDetailScreen)).read<SpeechService>()
        as FakeSpeechService;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

ScrollPosition _listPosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(DatabaseScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

void main() {
  group('main flow', () {
    testWidgets('steps 1–4: the name and a loading state, then the record that '
        'came back, with no Monnig #', (tester) async {
      final repo = ControllableMeteoriteRepository([_full()])..hold = true;
      // The list's copy has only a name, so every detail must come from the
      // repository.
      await _open(
        tester,
        const Meteorite(monnigNumber: 'M1203.1', meteoriteName: 'Benguerir'),
        repository: repo,
        settle: false,
      );
      expect(find.text('Benguerir'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Class'), findsNothing);

      repo.release();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      for (final text in [
        'Class',
        'Ordinary Chondrite',
        'Group',
        'LL',
        'Composition',
        'Olivine',
        'Country',
        'Morocco',
        'Location found',
        'Near Benguerir',
        'Date found',
        'Nov 22, 2004',
        'Observed fall',
        'Yes',
        'Description',
        'It fell near a town.',
        'Listen',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.textContaining('M1203'), findsNothing);
      expect(find.text('[NOT INDICATED]'), findsNothing);
    });

    testWidgets('a fall that was not observed says No', (tester) async {
      await _open(
        tester,
        const Meteorite(monnigNumber: 'M1', meteoriteName: 'A', fall: false),
      );
      expect(find.text('No'), findsOneWidget);
    });

    testWidgets('steps 7–8: Back returns to the same place in the list, '
        'without loading it again', (tester) async {
      final repo = ControllableMeteoriteRepository(syntheticMeteorites(300));
      await pumpApp(tester, repo);
      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();
      _listPosition(tester).jumpTo(2000);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(MeteoriteListItem).hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.text('Class'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(MeteoriteDetailScreen), findsNothing);
      expect(_listPosition(tester).pixels, 2000);
      expect(repo.getAllCalls, 1);
    });
  });

  testWidgets('3a: a failing load shows the message and Try again, which '
      'shows the details once the load works', (tester) async {
    final repo = ControllableMeteoriteRepository([_full()])..fail = true;
    await _open(tester, _full(), repository: repo);
    expect(find.text(_loadFailed), findsOneWidget);
    expect(find.text('Benguerir'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.text('Class'), findsNothing);

    repo.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text(_loadFailed), findsNothing);
    expect(find.text('Olivine'), findsOneWidget);
  });

  testWidgets('3b: no record for the number shows that it is no longer '
      'available, and no fields', (tester) async {
    await _open(
      tester,
      _full(),
      repository: FakeMeteoriteRepository(const []),
    );
    expect(find.text(_notAvailable), findsOneWidget);
    expect(find.text('Class'), findsNothing);
    expect(find.text('Try again'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('*a: closing while loading returns, and the late result is '
      'dropped', (tester) async {
    final repo = ControllableMeteoriteRepository([_full()])..hold = true;
    await _open(tester, _full(), repository: repo, settle: false);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);

    repo.release();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('3c: missing fields', () {
    for (final (locale, missing) in [
      (const Locale('en'), '[NOT INDICATED]'),
      (const Locale('es'), '[NO INDICADO]'),
    ]) {
      testWidgets('every empty field shows $missing, and there is no Listen', (
        tester,
      ) async {
        await _open(
          tester,
          const Meteorite(monnigNumber: 'M77.1', meteoriteName: ''),
          locale: locale,
        );
        // The app bar, the name, seven fields and the description.
        expect(find.text(missing), findsNWidgets(10));
        expect(find.byType(ListenButton), findsNothing);
      });
    }

    testWidgets('a blank description counts as missing', (tester) async {
      await _open(
        tester,
        const Meteorite(
          monnigNumber: 'M1',
          meteoriteName: 'A',
          descriptions: {'en': '  '},
        ),
      );
      // Seven fields and the description.
      expect(find.text('[NOT INDICATED]'), findsNWidgets(8));
      expect(find.byType(ListenButton), findsNothing);
    });
  });

  testWidgets('4d: in Spanish, an English-only description is marked as not '
      'translated, with no Listen; terms and dates are in Spanish', (
    tester,
  ) async {
    await _open(tester, _full(), locale: const Locale('es'));
    expect(find.text('Sin traducir'), findsOneWidget);
    expect(find.text('It fell near a town.'), findsOneWidget);
    expect(find.byType(ListenButton), findsNothing);
    expect(find.text('Condrita ordinaria'), findsOneWidget);
    expect(find.text('22 nov 2004'), findsOneWidget);
    expect(find.text('Sí'), findsOneWidget);
  });

  group('photos', () {
    Finder photo(int position, int count) =>
        find.bySemanticsLabel('Benguerir, photo $position of $count');

    testWidgets('4a: none shows one labeled placeholder that opens nothing, '
        'and no controls', (tester) async {
      await _open(tester, _full());
      expect(find.byType(PhotoPlaceholder), findsOneWidget);
      expect(find.bySemanticsLabel('No photo available'), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
      expect(find.byTooltip('Next'), findsNothing);
      await tester.tap(find.byType(PhotoPlaceholder));
      await tester.pumpAndSettle();
      expect(find.byType(FullScreenPhotoPage), findsNothing);
    });

    testWidgets('5a: one photo has no controls', (tester) async {
      final photos = _photos.sublist(0, 1);
      await _open(tester, _full(images: photos), photos: photos);
      expect(photo(1, 1), findsOneWidget);
      expect(find.text('Photo 1 of 1'), findsNothing);
      expect(find.byTooltip('Next'), findsNothing);
      expect(find.byTooltip('Previous'), findsNothing);
    });

    testWidgets('steps 5–6: swiping and Next and Previous move through exactly '
        'three photos', (tester) async {
      await _open(tester, _full(images: _photos), photos: _photos);
      bool enabled(String tooltip) =>
          tester
              .widget<IconButton>(
                find.ancestor(
                  of: find.byTooltip(tooltip),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed !=
          null;

      expect(find.text('Photo 1 of 3'), findsOneWidget);
      expect(photo(1, 3), findsOneWidget);
      expect(enabled('Previous'), isFalse);

      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Photo 2 of 3'), findsOneWidget);
      expect(photo(2, 3), findsOneWidget);

      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Photo 3 of 3'), findsOneWidget);
      expect(enabled('Next'), isFalse);

      await tester.tap(find.byTooltip('Previous'));
      await tester.pumpAndSettle();
      expect(find.text('Photo 2 of 3'), findsOneWidget);
    });

    testWidgets('4c: a photo that fails shows the placeholder, opens nothing, '
        'and the others can still be reached', (tester) async {
      final images = [_photos[0], 'assets/images/missing.png', _photos[2]];
      await _open(
        tester,
        _full(images: images),
        photos: [images[0], images[2]],
      );
      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Photo 2 of 3'), findsOneWidget);
      expect(find.byType(PhotoPlaceholder), findsOneWidget);
      await tester.tap(find.byType(PhotoPlaceholder));
      await tester.pumpAndSettle();
      expect(find.byType(FullScreenPhotoPage), findsNothing);

      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
      expect(photo(3, 3), findsOneWidget);
      expect(find.byType(PhotoPlaceholder), findsNothing);
    });

    testWidgets('5b: a photo opens full screen, and Close returns to the same '
        'photo', (tester) async {
      await _open(tester, _full(images: _photos), photos: _photos);
      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
      await tester.tap(photo(2, 3));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FullScreenPhotoPage>(find.byType(FullScreenPhotoPage))
            .imagePath,
        _photos[1],
      );

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(FullScreenPhotoPage), findsNothing);
      expect(find.text('Photo 2 of 3'), findsOneWidget);
    });
  });

  group('hand-offs and reading aloud', () {
    testWidgets('5d: Listen reads the description', (tester) async {
      await _open(tester, _full());
      final speech = _speech(tester)..holdOpen = true;
      await _tap(tester, find.text('Listen'));
      expect(speech.spoken.single.text, 'It fell near a town.');
    });

    testWidgets('5e: the favorite star is labeled and disabled', (
      tester,
    ) async {
      await _open(tester, _full());
      final star = find.ancestor(
        of: find.byTooltip('Favorites'),
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(star).onPressed, isNull);
    });

    testWidgets('5c, 5f: the 3D model and Similar open, and coming back loads '
        'nothing again', (tester) async {
      final repo = CountingMeteorites([_full()]);
      await _open(tester, _full(), repository: repo);
      expect(repo.calls, 1);
      for (final (title, screen) in [
        ('3D Model', Model3dScreen),
        ('Similar Meteorites', SimilarMeteoritesScreen),
      ]) {
        await _tap(tester, find.text(title));
        expect(find.byType(screen), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Olivine'), findsOneWidget);
      }
      expect(repo.calls, 1);
    });

    /// Starts reading, opens another screen with [leave], and comes back with
    /// [comeBack]: reading stopped, and Listen is offered with no error.
    Future<void> expectStops(
      WidgetTester tester, {
      required Future<void> Function() leave,
      required Future<void> Function() comeBack,
    }) async {
      final speech = _speech(tester)..holdOpen = true;
      await _tap(tester, find.text('Listen'));
      expect(speech.spoken, hasLength(1));
      final stops = speech.stopCount;
      await leave();
      expect(speech.stopCount, greaterThan(stops));
      await comeBack();
      await tester.pumpAndSettle();
      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('Reading could not continue.'), findsNothing);
    }

    for (final title in ['3D Model', 'Similar Meteorites']) {
      testWidgets('opening $title stops reading', (tester) async {
        await _open(tester, _full());
        await expectStops(
          tester,
          leave: () => _tap(tester, find.text(title)),
          comeBack: tester.pageBack,
        );
      });
    }

    testWidgets('opening a photo full screen stops reading', (tester) async {
      final photos = _photos.sublist(0, 1);
      await _open(tester, _full(images: photos), photos: photos);
      await expectStops(
        tester,
        leave: () => _tap(tester, find.byType(PageView)),
        comeBack: () => tester.tap(find.byTooltip('Close')),
      );
    });

    testWidgets('5d1: closing the view stops reading', (tester) async {
      await _open(tester, _full());
      final speech = _speech(tester)..holdOpen = true;
      await _tap(tester, find.text('Listen'));
      final stops = speech.stopCount;
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(speech.stopCount, greaterThan(stops));
    });

    testWidgets('*b: switching tabs stops reading', (tester) async {
      await pumpApp(tester, FakeMeteoriteRepository([_full()]));
      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Benguerir'));
      await tester.pumpAndSettle();
      final speech = _speech(tester)..holdOpen = true;
      await _tap(tester, find.text('Listen'));
      expect(speech.spoken, hasLength(1));
      final stops = speech.stopCount;
      await selectTab(tester, 'Settings');
      await tester.pumpAndSettle();
      expect(speech.stopCount, greaterThan(stops));
    });
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets('accessibility: nothing overflows at the largest text in '
        '${locale.languageCode}', (tester) async {
      await usePhone(tester);
      final long = List.filled(60, 'Wide').join(' ');
      final meteorite = Meteorite(
        monnigNumber: 'M5.1',
        meteoriteName: long,
        meteoriteClass: 'Carbonaceous Chondrite',
        group: long,
        composition: long,
        country: long,
        locationFound: long,
        dateFound: '1952-06-10',
        fall: true,
        descriptions: {'en': long, 'es': long},
        images: _photos,
      );
      await _open(
        tester,
        meteorite,
        locale: locale,
        textScale: largestTextScale,
        photos: _photos,
      );
      // An overflow would have failed the test with a FlutterError.
      expect(tester.takeException(), isNull);
      for (final text in tester.widgetList<Text>(find.text(long))) {
        expect(text.maxLines, isNull);
      }
    });
  }
}
