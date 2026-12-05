// UC-DAT-search-database on the Meteorite Database screen (dat.md, Tests):
// the main flow, 6b, 3a, 3b, 3c, typing before the load, 3d, 5a, 5b, 6a,
// 8a, *a and accessibility. Each test runs the real app with a fake
// repository (§8.2.10) and drives the search pause with tester.pump(Duration).
// MeteoriteSearch alone (what matches, sort order, 5c) is in
// meteorite_search_test.dart; the box alone in meteorite_search_field_test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/screens/database_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_list_item.dart';
import 'package:monnig_gallery/collection/screens/meteorite_search_field.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

import '../support/collection_harness.dart';

const _sample = [
  Meteorite(monnigNumber: 'M8.29', meteoriteName: 'Toluca'),
  Meteorite(monnigNumber: 'M398.1', meteoriteName: 'Abbott'),
  Meteorite(monnigNumber: 'M350.1', meteoriteName: 'Sikhote-Alin'),
  Meteorite(monnigNumber: 'M77.1', meteoriteName: ''),
];

/// The search box, found even while its tab is hidden.
Finder _searchBox() => find.descendant(
  of: find.byType(DatabaseScreen, skipOffstage: false),
  matching: find.byType(TextField, skipOffstage: false),
  skipOffstage: false,
);

String _boxText(WidgetTester tester) =>
    tester.widget<TextField>(_searchBox()).controller!.text;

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
  AppLanguage language = AppLanguage.english,
  TextSize textSize = TextSize.medium,
}) async {
  final repo = ControllableMeteoriteRepository(meteorites);
  await pumpApp(tester, repo, language: language, textSize: textSize);
  await selectTab(
    tester,
    language == AppLanguage.spanish ? 'Base de datos' : 'Database',
  );
  await tester.pumpAndSettle();
  return repo;
}

/// The count line sits above the rows, so it is checked back at the top.
Future<void> _expectSameResultsAtTop(WidgetTester tester) async {
  await _scrollTo(tester, 0);
  expect(find.text('1000 meteorites found'), findsOneWidget);
  expect(_shownNumbers(tester).first, 'M1000.1');
}

/// Types [text] and waits out the pause.
Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(_searchBox(), text);
  await tester.pump(MeteoriteSearchField.pause);
  await tester.pump();
}

void main() {
  testWidgets(
    'main flow (steps 1–8), 6b: results after the pause, with the count; a '
    'result with no image shows the placeholder; selecting one opens View '
    'meteorite; the search key does not wait for the pause',
    (tester) async {
      await _open(tester, _sample);
      expect(_shownNumbers(tester), hasLength(4));

      // Steps 1–3: the list stays on screen while typing.
      await tester.enterText(_searchBox(), 'sik');
      await tester.pump(const Duration(milliseconds: 299));
      expect(_shownNumbers(tester), hasLength(4));
      expect(find.text('1 meteorite found'), findsNothing);

      // Steps 4–6.
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(_shownNumbers(tester), ['M350.1']);
      expect(find.text('1 meteorite found'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MeteoriteListItem),
          matching: find.byType(MeteoritePlaceholderImage),
        ),
        findsOneWidget,
      );

      // Steps 7–8.
      await tester.tap(find.text('Sikhote-Alin'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MeteoriteDetailScreen>(find.byType(MeteoriteDetailScreen))
            .meteorite
            .monnigNumber,
        'M350.1',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      // The keyboard's search key searches at once.
      await tester.enterText(_searchBox(), 'tol');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(_shownNumbers(tester), ['M8.29']);
    },
  );

  group('3a: the visitor keeps typing', () {
    testWidgets('an older search that completes after a newer one is dropped', (
      tester,
    ) async {
      final repo = await _open(tester, _sample);
      repo.hold = true;

      await _search(tester, 'toluca');
      await _search(tester, 'abbott');
      expect(repo.heldLoads, 2);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repo.releaseLatest();
      await tester.pump();
      expect(_shownNumbers(tester), ['M398.1']);

      repo.releaseOldest();
      await tester.pump();
      expect(_shownNumbers(tester), ['M398.1']);
      expect(find.text('Toluca'), findsNothing);
    });

    testWidgets('several characters within 300 ms start one search', (
      tester,
    ) async {
      final repo = await _open(tester, _sample);
      final before = repo.getAllCalls;

      for (final text in ['s', 'si', 'sik', 'sikh']) {
        await tester.enterText(_searchBox(), text);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(MeteoriteSearchField.pause);
      await tester.pump();

      expect(repo.getAllCalls - before, 1);
      expect(_shownNumbers(tester), ['M350.1']);
    });
  });

  group('3b, 3c: no search text shows the unsearched list, with no count, '
      'at the top', () {
    /// Scrolled down, but by less than the box's height when the clear
    /// control must stay on screen to be selected.
    Future<ControllableMeteoriteRepository> searchedAndScrolled(
      WidgetTester tester, {
      double offset = 3000,
    }) async {
      final repo = await _open(tester, syntheticMeteorites(3000));
      await _search(tester, 'meteorite');
      expect(find.text('3000 meteorites found'), findsOneWidget);
      await _scrollTo(tester, offset);
      return repo;
    }

    void expectUnsearchedAtTop(WidgetTester tester) {
      expect(find.textContaining('found'), findsNothing);
      expect(_shownNumbers(tester).first, 'M0.1');
      expect(_position(tester).pixels, 0);
    }

    testWidgets('the clear control', (tester) async {
      await searchedAndScrolled(tester, offset: 20);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump();
      expect(_boxText(tester), isEmpty);
      expectUnsearchedAtTop(tester);
    });

    testWidgets('deleting every character', (tester) async {
      await searchedAndScrolled(tester);
      await _search(tester, '');
      expectUnsearchedAtTop(tester);
    });

    testWidgets('text of only spaces', (tester) async {
      await searchedAndScrolled(tester);
      await _search(tester, '   ');
      expectUnsearchedAtTop(tester);
    });

    testWidgets('the clear control within 300 ms of typing: the pending '
        'pause searches for nothing', (tester) async {
      // At the top: the box scrolls into view when typing starts, and the
      // other 3b tests show that ending a search returns to the top.
      final repo = await searchedAndScrolled(tester, offset: 0);
      await tester.enterText(_searchBox(), 'meteorite 29');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump();
      final calls = repo.getAllCalls;

      await tester.pump(MeteoriteSearchField.pause);
      await tester.pump();
      expectUnsearchedAtTop(tester);
      expect(repo.getAllCalls, calls);
    });
  });

  testWidgets(
    'typing before the load: only the matches show, never the full list',
    (tester) async {
      final repo = ControllableMeteoriteRepository(_sample)..hold = true;
      await pumpApp(tester, repo);
      await selectTab(tester, 'Database');
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await _search(tester, 'sik');
      expect(_shownNumbers(tester), isEmpty);

      // The browse load completes first, then the search's own.
      repo.releaseOldest();
      await tester.pump();
      expect(_shownNumbers(tester), isEmpty);
      repo.release();
      await tester.pump();
      expect(_shownNumbers(tester), ['M350.1']);
      expect(find.text('1 meteorite found'), findsOneWidget);
    },
  );

  testWidgets('3d: 150 characters leave 100 in the box, no counter, and the '
      'search runs on those 100', (tester) async {
    await _open(tester, [
      Meteorite(monnigNumber: 'M1.1', meteoriteName: 'a' * 120),
      ..._sample,
    ]);
    await _search(tester, 'a' * 150);
    expect(_boxText(tester), 'a' * 100);
    expect(find.textContaining('/100'), findsNothing);
    expect(_shownNumbers(tester), ['M1.1']);
  });

  testWidgets(
    '5a: a failed search shows its message and Try again, no exception '
    'text, the text kept; Try again after recovery shows the results',
    (tester) async {
      final repo = await _open(tester, _sample);
      repo.fail = true;
      await _search(tester, 'sik');

      expect(find.text('The search could not be completed.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.textContaining('test'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);
      expect(_boxText(tester), 'sik');

      repo.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(_shownNumbers(tester), ['M350.1']);
      expect(_boxText(tester), 'sik');
    },
  );

  group('5b: text that matches nothing shows the no-matches message', () {
    testWidgets('in English', (tester) async {
      await _open(tester, _sample);
      await _search(tester, 'zzz');
      expect(find.text('No meteorites match your search.'), findsOneWidget);
      expect(find.byType(MeteoriteListItem), findsNothing);
    });

    testWidgets('in Spanish', (tester) async {
      await _open(tester, _sample, language: AppLanguage.spanish);
      await _search(tester, 'zzz');
      expect(
        find.text('Ningún meteorito coincide con la búsqueda.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('6a: with 3,000 matches only rows near the screen are built, '
      'and scrolling to the end shows the last match', (tester) async {
    await _open(tester, syntheticMeteorites(3000));
    await _search(tester, 'meteorite');
    expect(find.text('3000 meteorites found'), findsOneWidget);
    expect(
      tester.widgetList(find.byType(MeteoriteListItem)).length,
      lessThan(60),
    );

    await _scrollToEnd(tester);
    expect(_shownNumbers(tester).last, 'M2999.1');
    expect(
      tester.widgetList(find.byType(MeteoriteListItem)).length,
      lessThan(60),
    );
  });

  group('8a, *a: the text, results and place are kept, with no new load', () {
    testWidgets('back from View meteorite', (tester) async {
      final repo = await _open(tester, syntheticMeteorites(3000));
      await _search(tester, 'meteorite 1');
      await _scrollTo(tester, 2000);
      final calls = repo.getAllCalls;

      await tester.tap(find.byType(MeteoriteListItem).hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.byType(MeteoriteDetailScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();
      expect(_boxText(tester), 'meteorite 1');
      expect(_position(tester).pixels, 2000);
      expect(repo.getAllCalls, calls);
      await _expectSameResultsAtTop(tester);
    });

    testWidgets('selecting a meteorite within 300 ms of the last keystroke', (
      tester,
    ) async {
      final repo = await _open(tester, syntheticMeteorites(3000));
      await _search(tester, 'meteorite 1');
      final calls = repo.getAllCalls;

      // A trailing space folds to the same search. Typing brings the box on
      // screen, so the visitor scrolls a little before selecting.
      await tester.enterText(_searchBox(), 'meteorite 1 ');
      await tester.pump(const Duration(milliseconds: 50));
      await _scrollTo(tester, 150);
      await tester.tap(find.byType(MeteoriteListItem).hitTestable().first);
      await tester.pump(MeteoriteSearchField.pause);
      await tester.pumpAndSettle();
      expect(find.byType(MeteoriteDetailScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, 150);
      expect(repo.getAllCalls, calls);
      await _expectSameResultsAtTop(tester);
    });

    testWidgets('switching to another tab and back', (tester) async {
      final repo = await _open(tester, syntheticMeteorites(3000));
      await _search(tester, 'meteorite 1');
      await _scrollTo(tester, 2000);
      final calls = repo.getAllCalls;

      await selectTab(tester, 'Map');
      await tester.pumpAndSettle();
      await selectTab(tester, 'Database');
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();

      expect(_boxText(tester), 'meteorite 1');
      expect(_position(tester).pixels, 2000);
      expect(repo.getAllCalls, calls);
      await _expectSameResultsAtTop(tester);
    });

    testWidgets('a tab switch removes keyboard focus from the search box', (
      tester,
    ) async {
      await _open(tester, _sample);
      await tester.tap(_searchBox());
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);

      await selectTab(tester, 'Settings');
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      final field = tester.widget<EditableText>(
        find.descendant(
          of: _searchBox(),
          matching: find.byType(EditableText, skipOffstage: false),
          skipOffstage: false,
        ),
      );
      expect(field.focusNode.hasFocus, isFalse);
    });
  });

  group('accessibility', () {
    testWidgets('the search box has a label', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _sample);
      expect(find.bySemanticsLabel('Search meteorites'), findsOneWidget);
      handle.dispose();
      // The clear control's label: meteorite_search_field_test.dart.
    });

    testWidgets('each new result set announces its count, even an unchanged '
        'one, and no-matches and search-failed are announced', (tester) async {
      final repo = await _open(tester, _sample);
      tester.takeAnnouncements();

      await _search(tester, 'toluca');
      await _search(tester, 'abbott');
      await _search(tester, 'zzz');
      repo.fail = true;
      await _search(tester, 'sik');

      expect(tester.takeAnnouncements().map((a) => a.message), [
        '1 meteorite found',
        '1 meteorite found',
        'No meteorites match your search.',
        'The search could not be completed.',
      ]);
    });

    testWidgets('ending a search announces nothing', (tester) async {
      await _open(tester, _sample);
      await _search(tester, 'toluca');
      tester.takeAnnouncements();
      await _search(tester, '');
      expect(tester.takeAnnouncements(), isEmpty);
    });

    for (final language in AppLanguage.values) {
      testWidgets(
        'at the largest preference size with a device scale of 2.0, the box, '
        'the count and the messages do not overflow (${language.name})',
        (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2.0;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final repo = await _open(
            tester,
            _sample,
            language: language,
            textSize: TextSize.values.last,
          );

          await _search(tester, 'sikhote alin sikhote alin sikhote alin');
          expect(tester.takeException(), isNull);
          await _search(tester, 'sik');
          expect(tester.takeException(), isNull);
          repo.fail = true;
          await _search(tester, 'abb');
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
