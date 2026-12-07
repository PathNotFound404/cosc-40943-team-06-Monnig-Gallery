// UC-DAT-browse-database on the Meteorite Database screen (dat.md, Tests):
// the main flow, 3a, 3b, steps 5–6 / 6b, 8a, *a, *b and the header in every
// state. Each test runs the real app with a fake repository (§8.2.10).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/screens/database_screen.dart';
import 'package:monnig_gallery/collection/screens/filter_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_list_item.dart';
import 'package:monnig_gallery/preferences/screens/settings_screen.dart';
import 'package:monnig_gallery/tour/screens/gallery_map_screen.dart';

import '../support/collection_harness.dart';

const _sample = [
  Meteorite(monnigNumber: 'M8.29', meteoriteName: 'Toluca'),
  Meteorite(monnigNumber: 'M398.1', meteoriteName: 'abbott'),
  Meteorite(monnigNumber: 'M8.3', meteoriteName: 'toluca'),
  Meteorite(monnigNumber: 'M77.1', meteoriteName: ''),
  Meteorite(monnigNumber: 'M350.1', meteoriteName: 'Sikhote-Alin'),
];

/// The Database screen's own scroll view (not the search box's).
Finder _list() => find
    .descendant(
      of: find.byType(DatabaseScreen),
      matching: find.byType(Scrollable),
    )
    .first;

ScrollPosition _position(WidgetTester tester) =>
    tester.state<ScrollableState>(_list()).position;

Future<void> _scrollTo(WidgetTester tester, double offset) async {
  _position(tester).jumpTo(offset);
  await tester.pump();
}

Future<void> _scrollToEnd(WidgetTester tester) async {
  // The lazy list estimates its length, so jump until nothing is left.
  for (var i = 0; i < 100 && _position(tester).extentAfter > 0; i++) {
    _position(tester).jumpTo(_position(tester).maxScrollExtent);
    await tester.pump();
  }
}

List<String> _shownNumbers(WidgetTester tester) => tester
    .widgetList<MeteoriteListItem>(find.byType(MeteoriteListItem))
    .map((row) => row.meteorite.monnigNumber)
    .toList();

Future<ControllableMeteoriteRepository> _open(
  WidgetTester tester,
  List<Meteorite> meteorites, {
  bool fail = false,
}) async {
  final repo = ControllableMeteoriteRepository(meteorites)..fail = fail;
  await pumpApp(tester, repo);
  await selectTab(tester, 'Database');
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets(
    'main flow (steps 1–4, 7–8): loading, then every meteorite by name in '
    'sort order, and selecting one opens View meteorite',
    (tester) async {
      final repo = ControllableMeteoriteRepository(_sample)..hold = true;
      await pumpApp(tester, repo);
      await selectTab(tester, 'Database');

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(MeteoriteListItem), findsNothing);

      repo.hold = false; // View meteorite reads the record again below.
      repo.release();
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      // A to Z ignoring case, ties by Monnig #, no name last.
      expect(_shownNumbers(tester), [
        'M398.1',
        'M350.1',
        'M8.29',
        'M8.3',
        'M77.1',
      ]);
      // Names only: no Monnig # anywhere on the list.
      expect(find.textContaining('M398'), findsNothing);
      expect(find.text('abbott'), findsOneWidget);

      await tester.tap(find.text('Sikhote-Alin'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MeteoriteDetailScreen>(find.byType(MeteoriteDetailScreen))
            .meteorite
            .monnigNumber,
        'M350.1',
      );
    },
  );

  group('3a: the meteorites cannot be loaded', () {
    testWidgets(
      'shows the message and Try again, no exception text, and Try again '
      'after the fake recovers shows the list',
      (tester) async {
        final repo = await _open(tester, _sample, fail: true);

        expect(
          find.text('The meteorites could not be loaded.'),
          findsOneWidget,
        );
        expect(find.text('Try again'), findsOneWidget);
        expect(find.textContaining('Exception'), findsNothing);
        expect(find.byType(MeteoriteListItem), findsNothing);

        repo.fail = false;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(find.text('The meteorites could not be loaded.'), findsNothing);
        expect(find.byType(MeteoriteListItem), findsNWidgets(_sample.length));
      },
    );

    testWidgets('the Map and Settings tabs still open', (tester) async {
      await _open(tester, _sample, fail: true);

      await selectTab(tester, 'Map');
      await tester.pumpAndSettle();
      expect(find.byType(GalleryMapScreen), findsOneWidget);

      await selectTab(tester, 'Settings');
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();
      expect(find.text('The meteorites could not be loaded.'), findsOneWidget);
    });
  });

  testWidgets('3b: an empty collection shows the no-meteorites message', (
    tester,
  ) async {
    await _open(tester, const []);
    expect(find.text('No meteorites to show.'), findsOneWidget);
    expect(find.byType(MeteoriteListItem), findsNothing);
  });

  testWidgets(
    'steps 5–6 / 6b: with 3,000 records only rows near the screen are '
    'built, and the list ends after the last one',
    (tester) async {
      await _open(tester, syntheticMeteorites(3000));

      expect(find.byType(MeteoriteListItem), findsWidgets);
      expect(
        tester.widgetList(find.byType(MeteoriteListItem)).length,
        lessThan(60),
      );

      await _scrollToEnd(tester);
      expect(_position(tester).extentAfter, 0);
      expect(find.text('Meteorite 2999'), findsOneWidget);
      expect(_shownNumbers(tester).last, 'M2999.1');
      expect(
        tester.widgetList(find.byType(MeteoriteListItem)).length,
        lessThan(60),
      );
    },
  );

  testWidgets(
    '8a: back from View meteorite returns to the same place, and the list '
    'was loaded once',
    (tester) async {
      final repo = await _open(tester, syntheticMeteorites(3000));
      await _scrollTo(tester, 4000);

      await tester.tap(find.byType(MeteoriteListItem).hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.byType(MeteoriteDetailScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, 4000);
      expect(repo.getAllCalls, 1);
    },
  );

  testWidgets('*b: switching to another tab and back keeps the same place', (
    tester,
  ) async {
    final repo = await _open(tester, syntheticMeteorites(3000));
    await _scrollTo(tester, 2500);

    await selectTab(tester, 'Map');
    await tester.pumpAndSettle();
    await selectTab(tester, 'Database');
    await tester.pumpAndSettle();

    expect(_position(tester).pixels, 2500);
    expect(repo.getAllCalls, 1);
  });

  testWidgets(
    '*a: the search box and Filter are on the list screen, and Filter '
    'opens Filter (hand-off only)',
    (tester) async {
      await _open(tester, _sample);
      expect(
        find.descendant(
          of: find.byType(DatabaseScreen),
          matching: find.byType(TextField),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      expect(find.byType(FilterScreen), findsOneWidget);
    },
  );

  group('the header is shown in every state (*a)', () {
    void expectHeader() {
      final screen = find.byType(DatabaseScreen);
      expect(
        find.descendant(of: screen, matching: find.byType(TextField)),
        findsOneWidget,
      );
      expect(find.byTooltip('Filter'), findsOneWidget);
      expect(
        find.descendant(of: screen, matching: find.text('On Display')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: screen, matching: find.text('Favorites')),
        findsOneWidget,
      );
    }

    testWidgets('while loading', (tester) async {
      final repo = ControllableMeteoriteRepository(_sample)..hold = true;
      await pumpApp(tester, repo);
      await selectTab(tester, 'Database');
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expectHeader();
      repo.release();
      await tester.pumpAndSettle();
    });

    testWidgets('after a load failure', (tester) async {
      await _open(tester, _sample, fail: true);
      expect(find.text('Try again'), findsOneWidget);
      expectHeader();
    });

    testWidgets('with no meteorites', (tester) async {
      await _open(tester, const []);
      expect(find.text('No meteorites to show.'), findsOneWidget);
      expectHeader();
    });

    testWidgets('with the list', (tester) async {
      await _open(tester, _sample);
      expect(find.byType(MeteoriteListItem), findsWidgets);
      expectHeader();
    });
  });
}
