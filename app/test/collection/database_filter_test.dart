// UC-DAT-filter-database on the Meteorite Database screen (dat.md, Tests):
// the main flow and 7a, the choices, 2a, the year lists, 3b, 3c and 4b, 4a,
// 6a, 6b (and search 5b with filters), filter with search (search 6c), the
// year range at full extent, 9a and *a, opening while loading, an empty
// catalog, and accessibility. Each test runs the real app with a fake
// repository (§8.2.10). MeteoriteFilters and FilterOptions alone (combine,
// 6c, choices) are in meteorite_filters_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/screens/database_screen.dart';
import 'package:monnig_gallery/collection/screens/filter_panel.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_list_item.dart';
import 'package:monnig_gallery/collection/screens/meteorite_search_field.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

import '../support/collection_harness.dart';

/// Covers every filter: two classes and one stored in lower case, translated
/// and untranslated groups, a record with no country and no year, a written
/// date, and four different years. No record has a composition.
const _sample = [
  Meteorite(
    monnigNumber: 'M8.1',
    meteoriteName: 'Toluca',
    meteoriteClass: 'Iron',
    group: 'IAB',
    country: 'Mexico',
    dateFound: '1776',
    onDisplay: true,
  ),
  Meteorite(
    monnigNumber: 'M350.1',
    meteoriteName: 'Sikhote-Alin',
    meteoriteClass: 'Iron',
    group: 'IIAB',
    country: 'Russia',
    dateFound: '0105hrs, Feb. 12, 1947',
  ),
  Meteorite(
    monnigNumber: 'M398.1',
    meteoriteName: 'Abbott',
    meteoriteClass: 'Ordinary Chondrite',
    group: 'H',
    country: 'USA',
    dateFound: '1951',
    onDisplay: true,
  ),
  Meteorite(
    monnigNumber: 'M20.1',
    meteoriteName: 'Pasamonte',
    meteoriteClass: 'Achondrite',
    group: 'Eucrite',
    country: 'USA',
    dateFound: '1933',
  ),
  Meteorite(
    monnigNumber: 'M40.1',
    meteoriteName: 'Altoluca',
    meteoriteClass: 'Iron',
    group: 'IAB',
    country: 'Chile',
    dateFound: '1969',
  ),
  Meteorite(
    monnigNumber: 'M1.1',
    meteoriteName: 'Nowhere',
    meteoriteClass: 'Iron',
    group: 'IAB',
    dateFound: 'Unknown',
  ),
  Meteorite(
    monnigNumber: 'M50.1',
    meteoriteName: 'Lowercase',
    meteoriteClass: 'anomalous',
    country: 'Chile',
    dateFound: '1951',
  ),
];

/// 3,000 Iron records and one Stone, so a filter can match many.
List<Meteorite> _manyIrons() => [
  for (final m in syntheticMeteorites(3000))
    Meteorite(
      monnigNumber: m.monnigNumber,
      meteoriteName: m.meteoriteName,
      meteoriteClass: 'Iron',
    ),
  const Meteorite(
    monnigNumber: 'M9999.1',
    meteoriteName: 'Stone one',
    meteoriteClass: 'Stone',
  ),
];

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

Finder _panel() => find.byType(FilterPanel);

Finder _inPanel(Finder finder) =>
    find.descendant(of: _panel(), matching: finder);

Future<void> _openPanel(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.filter_list));
  await tester.pumpAndSettle();
}

Future<void> _tapInPanel(
  WidgetTester tester,
  Finder finder, {
  bool settle = true,
}) async {
  Future<void> wait() =>
      settle ? tester.pumpAndSettle() : tester.pump(const Duration(seconds: 1));
  // The panel's list builds lazily: scroll down until the target exists.
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      100,
      scrollable: find
          .descendant(
            of: _inPanel(find.byType(ListView)),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  final target = finder.first;
  await tester.ensureVisible(target);
  await wait();
  await tester.tap(target);
  await wait();
}

/// Expands a section by its name.
Future<void> _expand(WidgetTester tester, String name, {bool settle = true}) =>
    _tapInPanel(tester, _inPanel(find.text(name)), settle: settle);

Future<void> _chip(WidgetTester tester, String label, {bool settle = true}) =>
    _tapInPanel(
      tester,
      _inPanel(find.widgetWithText(FilterChip, label)),
      settle: settle,
    );

Future<void> _check(WidgetTester tester, String label) =>
    _tapInPanel(tester, _inPanel(find.widgetWithText(CheckboxListTile, label)));

Future<void> _apply(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
  await tester.pumpAndSettle();
}

Future<void> _clearAll(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(OutlinedButton, 'Clear all'));
  await tester.pumpAndSettle();
}

/// Applies the class [label] from a closed panel.
Future<void> _applyClass(WidgetTester tester, String label) async {
  await _openPanel(tester);
  await _expand(tester, 'Class');
  await _chip(tester, label);
  await _apply(tester);
}

/// The Filter button's label (its tooltip), which says the active count.
String _filterLabel(WidgetTester tester) => tester
    .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.filter_list))
    .tooltip!;

List<String> _shownNumbers(WidgetTester tester) => tester
    .widgetList<MeteoriteListItem>(find.byType(MeteoriteListItem))
    .map((row) => row.meteorite.monnigNumber)
    .toList();

List<String> _shownNames(WidgetTester tester) => tester
    .widgetList<MeteoriteListItem>(find.byType(MeteoriteListItem))
    .map((row) => row.meteorite.meteoriteName)
    .toList();

Finder _searchBox() => find.descendant(
  of: find.byType(MeteoriteSearchField),
  matching: find.byType(TextField),
);

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(_searchBox(), text);
  await tester.pump(MeteoriteSearchField.pause);
  await tester.pumpAndSettle();
}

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

/// The From or To list.
Finder _yearList(String label) =>
    _inPanel(find.widgetWithText(DropdownButtonFormField<int>, label));

List<int> _yearChoices(WidgetTester tester, String label) => tester
    .widget<DropdownButton<int>>(
      find.descendant(
        of: _yearList(label),
        matching: find.byType(DropdownButton<int>),
      ),
    )
    .items!
    .map((item) => item.value!)
    .toList();

Future<void> _chooseYear(WidgetTester tester, String label, int year) async {
  await _tapInPanel(tester, _yearList(label));
  await tester.tap(find.text('$year').last);
  await tester.pumpAndSettle();
}

/// The chips' labels, in the order shown.
List<String> _chipLabels(WidgetTester tester) => [
  for (final chip in tester.widgetList<FilterChip>(
    _inPanel(find.byType(FilterChip)),
  ))
    (chip.label as Text).data!,
];

/// A view tall enough that every row of [_sample] is built.
void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('main flow (steps 1–10): the sheet opens at "All"; applying '
      'Iron shows only Iron records A to Z, with the count and a badge of 1; '
      'selecting one opens View meteorite', (tester) async {
    await _open(tester, _sample);
    expect(_filterLabel(tester), 'Filter');

    await _openPanel(tester);
    expect(_panel(), findsOneWidget);
    // Class, Group, Country found and Year found, each at "All".
    expect(_inPanel(find.text('All')), findsNWidgets(4));

    await _expand(tester, 'Class');
    await _chip(tester, 'Iron');
    await _apply(tester);

    expect(_panel(), findsNothing);
    expect(_shownNames(tester), [
      'Altoluca',
      'Nowhere',
      'Sikhote-Alin',
      'Toluca',
    ]);
    expect(find.text('4 meteorites found'), findsOneWidget);
    expect(_filterLabel(tester), 'Filter, 1 active');
    final badge = tester.widget<Badge>(find.byType(Badge));
    expect(badge.isLabelVisible, isTrue);
    expect((badge.label as Text).data, '1');

    await tester.tap(find.text('Sikhote-Alin'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<MeteoriteDetailScreen>(find.byType(MeteoriteDetailScreen))
          .meteorite
          .monnigNumber,
      'M350.1',
    );
  });

  testWidgets('7a: with 3,000 matches only rows near the screen are built, '
      'and scrolling to the end shows the last match', (tester) async {
    await _open(tester, _manyIrons());
    await _applyClass(tester, 'Iron');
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

  group('choices (step 2)', () {
    testWidgets('with no record holding a composition, there is no '
        'Composition filter; sections are collapsed at first', (tester) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      expect(_inPanel(find.text('Composition')), findsNothing);
      expect(_inPanel(find.byType(FilterChip)), findsNothing);
      expect(_inPanel(find.byType(CheckboxListTile)), findsNothing);
      expect(_inPanel(find.byType(SwitchListTile)), findsOneWidget);
    });

    testWidgets('each section header shows its current value', (tester) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Country found');
      await _check(tester, 'Mexico');
      await _check(tester, 'Chile');
      expect(_inPanel(find.text('Chile, Mexico')), findsOneWidget);
      await _expand(tester, 'Year found');
      await _chooseYear(tester, 'To', 1951);
      expect(_inPanel(find.text('1776 to 1951')), findsOneWidget);
    });

    testWidgets('class labels are sorted case-insensitively by the label '
        'shown, in English', (tester) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Class');
      expect(_chipLabels(tester), [
        'Achondrite',
        'anomalous',
        'Iron',
        'Ordinary Chondrite',
      ]);
    });

    testWidgets('class and group labels are translated where CatalogTerms '
        'knows them, and sorted by the Spanish label', (tester) async {
      await _open(tester, _sample, language: AppLanguage.spanish);
      await _openPanel(tester);
      await _expand(tester, 'Clase');
      expect(_chipLabels(tester), [
        'Acondrita',
        'anomalous',
        'Condrita ordinaria',
        'Hierro',
      ]);
      await _expand(tester, 'Grupo');
      final groups = [
        for (final tile in tester.widgetList<CheckboxListTile>(
          _inPanel(find.byType(CheckboxListTile)),
        ))
          (tile.title! as Text).data!,
      ];
      expect(groups, ['Eucrita', 'H', 'IAB', 'IIAB']);
    });
  });

  testWidgets('2a: with Mexico applied and choices that fail to load, the '
      'sheet shows only On display only, Clear all and Apply, and keeps '
      'Mexico; reopening after recovery shows the choices', (tester) async {
    final repo = await _open(tester, _sample);
    await _openPanel(tester);
    await _expand(tester, 'Country found');
    await _check(tester, 'Mexico');
    await _apply(tester);
    expect(_shownNames(tester), ['Toluca']);

    repo.fail = true;
    await _openPanel(tester);
    expect(_inPanel(find.byType(ExpansionTile)), findsNothing);
    expect(
      _inPanel(find.text('The meteorites could not be loaded.')),
      findsNothing,
    );
    expect(_inPanel(find.byType(SwitchListTile)), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Clear all'), findsOneWidget);
    await tester.tap(_inPanel(find.byType(SwitchListTile)));
    await tester.pumpAndSettle();
    await _apply(tester);
    expect(_filterLabel(tester), 'Filter, 2 active');

    await _openPanel(tester);
    await _clearAll(tester);
    await _apply(tester);
    expect(_filterLabel(tester), 'Filter');

    repo.fail = false;
    await _openPanel(tester);
    expect(_inPanel(find.byType(ExpansionTile)), findsNWidgets(4));
  });

  testWidgets('year lists: From and To list only the catalog\'s years, each '
      'limited by the other; Apply is always enabled', (tester) async {
    await _open(tester, _sample);
    await _openPanel(tester);
    await _expand(tester, 'Year found');
    // "Unknown" adds no year, and "0105hrs, ..." is 1947.
    const all = [1776, 1933, 1947, 1951, 1969];
    expect(_yearChoices(tester, 'From'), all);
    expect(_yearChoices(tester, 'To'), all);

    await _chooseYear(tester, 'To', 1947);
    expect(_yearChoices(tester, 'From'), [1776, 1933, 1947]);
    await _chooseYear(tester, 'From', 1933);
    expect(_yearChoices(tester, 'To'), [1933, 1947, 1951, 1969]);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Apply'))
          .onPressed,
      isNotNull,
    );

    await _apply(tester);
    expect(_shownNames(tester), ['Pasamonte', 'Sikhote-Alin']);
  });

  group('3b: narrowing a list', () {
    Finder countryBox() =>
        _inPanel(find.widgetWithText(TextField, 'Country found'));

    List<String> listed(WidgetTester tester) => [
      for (final tile in tester.widgetList<CheckboxListTile>(
        _inPanel(find.byType(CheckboxListTile)),
      ))
        (tile.title! as Text).data!,
    ];

    testWidgets('"zzz" shows "No value matches" and selects nothing', (
      tester,
    ) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Country found');
      await tester.enterText(countryBox(), 'zzz');
      await tester.pumpAndSettle();
      expect(_inPanel(find.text('No value matches')), findsOneWidget);
      expect(listed(tester), isEmpty);
      expect(_inPanel(find.text('All')), findsWidgets);
    });

    testWidgets('a selected country stays listed above the message, and '
        'while the box narrows to others', (tester) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Country found');
      await _check(tester, 'Mexico');

      await tester.enterText(countryBox(), 'zzz');
      await tester.pumpAndSettle();
      expect(listed(tester), ['Mexico']);
      expect(
        tester
            .getTopLeft(
              _inPanel(find.widgetWithText(CheckboxListTile, 'Mexico')),
            )
            .dy,
        lessThan(tester.getTopLeft(_inPanel(find.text('No value matches'))).dy),
      );

      await tester.enterText(countryBox(), 'rus');
      await tester.pumpAndSettle();
      expect(listed(tester), ['Mexico', 'Russia']);
      expect(_inPanel(find.text('No value matches')), findsNothing);
    });

    testWidgets('"mex" narrows the list to Mexico', (tester) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Country found');
      expect(listed(tester), ['Chile', 'Mexico', 'Russia', 'USA']);
      await tester.enterText(countryBox(), 'mex');
      await tester.pumpAndSettle();
      expect(listed(tester), ['Mexico']);
    });

    testWidgets('with Spanish selected, typing a Spanish group term finds '
        'that group', (tester) async {
      await _open(tester, _sample, language: AppLanguage.spanish);
      await _openPanel(tester);
      await _expand(tester, 'Grupo');
      await tester.enterText(
        _inPanel(find.widgetWithText(TextField, 'Grupo')),
        'eucrita',
      );
      await tester.pumpAndSettle();
      expect(listed(tester), ['Eucrita']);
    });

    testWidgets('Clear all leaves the narrowing text in the box', (
      tester,
    ) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Country found');
      await tester.enterText(countryBox(), 'mex');
      await tester.pumpAndSettle();
      await _check(tester, 'Mexico');
      await _clearAll(tester);
      expect(tester.widget<TextField>(countryBox()).controller!.text, 'mex');
      expect(listed(tester), ['Mexico']);
      expect(
        tester
            .widget<CheckboxListTile>(_inPanel(find.byType(CheckboxListTile)))
            .value,
        isFalse,
      );
    });
  });

  testWidgets('3c, 4b: Clear all sets the sheet to "All" without changing the '
      'list behind; applying shows the full list, or the search text\'s '
      'matches, with no badge', (tester) async {
    _tallView(tester);
    await _open(tester, _sample);
    await _applyClass(tester, 'Iron');

    await _openPanel(tester);
    await _clearAll(tester);
    expect(_inPanel(find.text('All')), findsNWidgets(4));
    // Behind the sheet, still the Iron list.
    expect(find.text('4 meteorites found'), findsOneWidget);
    await _apply(tester);
    expect(_shownNumbers(tester), hasLength(_sample.length));
    expect(find.textContaining('found'), findsNothing);
    expect(_filterLabel(tester), 'Filter');
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

    await _search(tester, 'tol');
    await _applyClass(tester, 'Iron');
    await _openPanel(tester);
    await _clearAll(tester);
    await _apply(tester);
    expect(_shownNames(tester), ['Toluca', 'Altoluca']);
    expect(find.text('2 meteorites found'), findsOneWidget);
    expect(_filterLabel(tester), 'Filter');
  });

  group('4a: closing without applying keeps the applied filters, the badge, '
      'the list and its offset, with no new load', () {
    Future<(ControllableMeteoriteRepository, int)> setUp(
      WidgetTester tester,
    ) async {
      final repo = await _open(tester, _manyIrons());
      await _applyClass(tester, 'Iron');
      await _scrollTo(tester, 2000);
      await _openPanel(tester);
      await _expand(tester, 'Class');
      await _chip(tester, 'Stone');
      return (repo, repo.getAllCalls);
    }

    Future<void> expectKept(
      WidgetTester tester,
      ControllableMeteoriteRepository repo,
      int calls,
    ) async {
      expect(_panel(), findsNothing);
      expect(_filterLabel(tester), 'Filter, 1 active');
      expect(_position(tester).pixels, 2000);
      expect(repo.getAllCalls, calls);
      expect(_shownNames(tester), isNot(contains('Stone one')));

      // Reopening shows the applied filters, not the discarded change.
      await _openPanel(tester);
      await _expand(tester, 'Class');
      expect(
        tester
            .widget<FilterChip>(
              _inPanel(find.widgetWithText(FilterChip, 'Iron')),
            )
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<FilterChip>(
              _inPanel(find.widgetWithText(FilterChip, 'Stone')),
            )
            .selected,
        isFalse,
      );
    }

    testWidgets('Close', (tester) async {
      final (repo, calls) = await setUp(tester);
      await tester.tap(_inPanel(find.byTooltip('Close')));
      await tester.pumpAndSettle();
      await expectKept(tester, repo, calls);
    });

    testWidgets('a tap outside the sheet', (tester) async {
      final (repo, calls) = await setUp(tester);
      await tester.tapAt(const Offset(400, 20));
      await tester.pumpAndSettle();
      await expectKept(tester, repo, calls);
    });

    testWidgets('system back', (tester) async {
      final (repo, calls) = await setUp(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await expectKept(tester, repo, calls);
    });

    testWidgets('dragging does not close it', (tester) async {
      await setUp(tester);
      await tester.drag(
        _inPanel(find.text('Filter Meteorites')),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      expect(_panel(), findsOneWidget);
    });
  });

  testWidgets('6a: a load that fails on Apply shows the load-failure message '
      'with try again, and the badge; try again after recovery shows the '
      'matches', (tester) async {
    final repo = await _open(tester, _sample);
    await _openPanel(tester);
    await _expand(tester, 'Class');
    await _chip(tester, 'Iron');
    repo.fail = true;
    await _apply(tester);

    expect(find.text('The meteorites could not be loaded.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('ContentLoadException'), findsNothing);
    expect(find.textContaining('test'), findsNothing);
    expect(_filterLabel(tester), 'Filter, 1 active');

    repo.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(_shownNames(tester), [
      'Altoluca',
      'Nowhere',
      'Sikhote-Alin',
      'Toluca',
    ]);
  });

  group('6b, search 5b with filters', () {
    for (final language in AppLanguage.values) {
      final spanish = language == AppLanguage.spanish;
      testWidgets('filters that match nothing show the filters\' message with '
          'Clear filters (${language.name})', (tester) async {
        await _open(tester, _sample, language: language);
        await _openPanel(tester);
        await _expand(tester, spanish ? 'Clase' : 'Class');
        await _chip(tester, spanish ? 'Hierro' : 'Iron');
        await _expand(tester, spanish ? 'País del hallazgo' : 'Country found');
        await _check(tester, 'USA');
        await tester.tap(
          find.widgetWithText(FilledButton, spanish ? 'Aplicar' : 'Apply'),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            spanish
                ? 'Ningún meteorito coincide con los filtros actuales.'
                : 'No meteorites match current filters.',
          ),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(
            TextButton,
            spanish ? 'Quitar filtros' : 'Clear filters',
          ),
          findsOneWidget,
        );
        expect(find.byType(MeteoriteListItem), findsNothing);
      });
    }

    testWidgets('search text and filters that together match nothing show the '
        'filters\' message; Clear filters keeps the text and shows its '
        'matches', (tester) async {
      await _open(tester, _sample);
      await _search(tester, 'abbott');
      await _applyClass(tester, 'Iron');
      expect(find.text('No meteorites match current filters.'), findsOneWidget);
      expect(find.text('No meteorites match your search.'), findsNothing);

      await tester.tap(find.widgetWithText(TextButton, 'Clear filters'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(_searchBox()).controller!.text, 'abbott');
      expect(_shownNames(tester), ['Abbott']);
      expect(_filterLabel(tester), 'Filter');
    });
  });

  group('with search, search 6c', () {
    testWidgets('applying filters keeps the text and shows only records that '
        'match both, in search order; changing the text keeps the filters', (
      tester,
    ) async {
      await _open(tester, _sample);
      await _search(tester, 'tol');
      expect(_shownNames(tester), ['Toluca', 'Altoluca']);

      await _openPanel(tester);
      await _expand(tester, 'Country found');
      await _check(tester, 'Chile');
      await _check(tester, 'Mexico');
      await _apply(tester);
      // Search order: names that start with the text first, not A to Z.
      expect(_shownNames(tester), ['Toluca', 'Altoluca']);
      expect(tester.widget<TextField>(_searchBox()).controller!.text, 'tol');

      await _search(tester, 'lowercase');
      expect(_shownNames(tester), ['Lowercase']);
      expect(_filterLabel(tester), 'Filter, 1 active');
    });

    testWidgets('an older query that completes after a newer one is dropped', (
      tester,
    ) async {
      final repo = await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Class');
      await _chip(tester, 'Iron');
      repo.hold = true;
      await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(_searchBox(), 'tol');
      await tester.pump(MeteoriteSearchField.pause);
      await tester.pump();
      expect(repo.heldLoads, 2);

      repo.releaseLatest();
      await tester.pump();
      expect(_shownNames(tester), ['Toluca', 'Altoluca']);
      repo.releaseOldest();
      await tester.pump();
      expect(_shownNames(tester), ['Toluca', 'Altoluca']);
    });
  });

  testWidgets('year range at full extent: narrowing hides records with no '
      'year; choosing both ends again shows them, with no year filter in the '
      'badge', (tester) async {
    _tallView(tester);
    await _open(tester, _sample);
    await _openPanel(tester);
    await _expand(tester, 'Year found');
    await _chooseYear(tester, 'To', 1951);
    await _apply(tester);
    expect(_shownNames(tester), isNot(contains('Nowhere')));
    expect(_filterLabel(tester), 'Filter, 1 active');

    await _openPanel(tester);
    await _expand(tester, 'Year found');
    await _chooseYear(tester, 'To', 1969);
    await _apply(tester);
    expect(_shownNames(tester), contains('Nowhere'));
    expect(_shownNumbers(tester), hasLength(_sample.length));
    expect(_filterLabel(tester), 'Filter');
  });

  group('9a, *a: the filters, badge, list and place are kept', () {
    testWidgets('back from View meteorite', (tester) async {
      final repo = await _open(tester, _manyIrons());
      await _applyClass(tester, 'Iron');
      await _scrollTo(tester, 2000);
      final calls = repo.getAllCalls;

      await tester.tap(find.byType(MeteoriteListItem).hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.byType(MeteoriteDetailScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, 2000);
      expect(repo.getAllCalls, calls);
      expect(_filterLabel(tester), 'Filter, 1 active');
      await _scrollTo(tester, 0);
      expect(find.text('3000 meteorites found'), findsOneWidget);
    });

    testWidgets('switching to another tab and back', (tester) async {
      final repo = await _open(tester, _manyIrons());
      await _applyClass(tester, 'Iron');
      await _scrollTo(tester, 2000);
      final calls = repo.getAllCalls;

      await selectTab(tester, 'Map');
      await tester.pumpAndSettle();
      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, 2000);
      expect(repo.getAllCalls, calls);
      expect(_filterLabel(tester), 'Filter, 1 active');
    });

    testWidgets('a sheet left open across a tab switch is still open with its '
        'unapplied changes', (tester) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Class');
      await _chip(tester, 'Iron');

      await selectTab(tester, 'Map');
      await tester.pumpAndSettle();
      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();

      expect(_panel(), findsOneWidget);
      expect(
        tester
            .widget<FilterChip>(
              _inPanel(find.widgetWithText(FilterChip, 'Iron')),
            )
            .selected,
        isTrue,
      );
      expect(_filterLabel(tester), 'Filter');
    });

    testWidgets('an open year list closes on a tab switch, and the sheet '
        'stays', (tester) async {
      await _open(tester, _sample);
      await _openPanel(tester);
      await _expand(tester, 'Year found');
      await _tapInPanel(tester, _yearList('From'));
      // The field's own value, and the menu's item.
      expect(find.text('1776'), findsNWidgets(2));

      await selectTab(tester, 'Map');
      await tester.pumpAndSettle();
      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();
      expect(_panel(), findsOneWidget);
      expect(find.text('1776'), findsOneWidget);
    });
  });

  testWidgets('opening while a query loads: applying shows only the newer '
      'query\'s result', (tester) async {
    final repo = await _open(tester, _sample);
    repo.hold = true;
    await tester.enterText(_searchBox(), 'a');
    await tester.pump(MeteoriteSearchField.pause);
    await tester.pump();
    expect(repo.heldLoads, 1);

    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pump(const Duration(seconds: 1));
    // The panel's own load of the choices.
    repo.releaseLatest();
    await tester.pump(const Duration(seconds: 1));
    await _expand(tester, 'Class', settle: false);
    await _chip(tester, 'Iron', settle: false);
    await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
    await tester.pump(const Duration(seconds: 1));
    expect(repo.heldLoads, 2);

    repo.releaseLatest();
    await tester.pump();
    final newer = _shownNames(tester);
    expect(newer, ['Altoluca', 'Sikhote-Alin', 'Toluca']);
    repo.releaseOldest();
    await tester.pump();
    expect(_shownNames(tester), newer);
  });

  testWidgets('an empty catalog with On display only applied shows the '
      'filters\' message', (tester) async {
    await _open(tester, const []);
    await _openPanel(tester);
    expect(_inPanel(find.byType(ExpansionTile)), findsNothing);
    await tester.tap(_inPanel(find.byType(SwitchListTile)));
    await tester.pumpAndSettle();
    await _apply(tester);
    expect(find.text('No meteorites match current filters.'), findsOneWidget);
  });

  group('accessibility', () {
    testWidgets('each filter\'s label is its name and current value, and the '
        'Filter button says how many are active', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _sample);
      await _openPanel(tester);
      expect(find.bySemanticsLabel('Class, All'), findsOneWidget);
      expect(find.bySemanticsLabel('Year found, All'), findsOneWidget);

      await _expand(tester, 'Country found');
      await _check(tester, 'Mexico');
      await _check(tester, 'Chile');
      expect(
        find.bySemanticsLabel('Country found, Chile, Mexico'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('On display only'), findsOneWidget);
      await tester.tap(_inPanel(find.byType(SwitchListTile)));
      await tester.pumpAndSettle();
      await _apply(tester);

      expect(find.byTooltip('Filter, 2 active'), findsOneWidget);
      expect(
        tester.getSemantics(find.widgetWithIcon(IconButton, Icons.filter_list)),
        matchesSemantics(
          tooltip: 'Filter, 2 active',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('applying announces the count, or the filters\' message', (
      tester,
    ) async {
      await _open(tester, _sample);
      tester.takeAnnouncements();
      await _applyClass(tester, 'Iron');
      await _openPanel(tester);
      await _expand(tester, 'Country found');
      await _check(tester, 'USA');
      await _apply(tester);
      expect(tester.takeAnnouncements().map((a) => a.message), [
        '4 meteorites found',
        'No meteorites match current filters.',
      ]);
    });

    for (final language in AppLanguage.values) {
      testWidgets('at the largest preference size with a device scale of 2.0, '
          'the title, Close, Clear all and Apply stay visible and nothing '
          'overflows (${language.name})', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final spanish = language == AppLanguage.spanish;
        await _open(
          tester,
          _sample,
          language: language,
          textSize: TextSize.values.last,
        );
        await _openPanel(tester);
        await _expand(tester, spanish ? 'País del hallazgo' : 'Country found');
        await _expand(tester, spanish ? 'Año del hallazgo' : 'Year found');
        expect(tester.takeException(), isNull);

        // Scroll the sections to the end; the pinned bars stay.
        await tester.drag(
          _inPanel(find.byType(ListView)),
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final finder in [
          find.text(spanish ? 'Filtrar meteoritos' : 'Filter Meteorites'),
          _inPanel(find.byTooltip(spanish ? 'Cerrar' : 'Close')),
          find.widgetWithText(
            OutlinedButton,
            spanish ? 'Borrar todo' : 'Clear all',
          ),
          find.widgetWithText(FilledButton, spanish ? 'Aplicar' : 'Apply'),
        ]) {
          expect(finder.hitTestable(), findsOneWidget);
        }
      });
    }
  });
}
