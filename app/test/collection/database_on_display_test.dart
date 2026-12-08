// UC-DAT-view-on-display-items on the Meteorite Database screen (dat.md,
// Tests): the main flow, 1a, step 2 with search and other filters (5a), 5b,
// 3a, 3b, step 5, 7a and *a, 7b, opening while loading, and accessibility.
// On Display is the "On display only" filter's shortcut, so each test runs
// the real app with a fake repository (§8.2.10), as the filter tests do.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/collection/screens/database_screen.dart';
import 'package:monnig_gallery/collection/screens/filter_panel.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_list_item.dart';
import 'package:monnig_gallery/collection/screens/meteorite_search_field.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

import '../support/collection_harness.dart';

/// Some on display and some not, across two classes. "tol" matches
/// Toluca and Altoluca (on display, Iron), Tolstoy (Iron, not on display)
/// and Bristol (on display, Stone).
const _sample = [
  Meteorite(
    monnigNumber: 'M8.1',
    meteoriteName: 'Toluca',
    meteoriteClass: 'Iron',
    onDisplay: true,
  ),
  Meteorite(
    monnigNumber: 'M40.1',
    meteoriteName: 'Altoluca',
    meteoriteClass: 'Iron',
    onDisplay: true,
  ),
  Meteorite(
    monnigNumber: 'M41.1',
    meteoriteName: 'Tolstoy',
    meteoriteClass: 'Iron',
  ),
  Meteorite(
    monnigNumber: 'M398.1',
    meteoriteName: 'Bristol',
    meteoriteClass: 'Stone',
    onDisplay: true,
  ),
  Meteorite(
    monnigNumber: 'M20.1',
    meteoriteName: 'Pasamonte',
    meteoriteClass: 'Stone',
  ),
];

const _allNames = ['Altoluca', 'Bristol', 'Pasamonte', 'Tolstoy', 'Toluca'];
const _onDisplayNames = ['Altoluca', 'Bristol', 'Toluca'];

/// 3,000 on display and one not.
List<Meteorite> _manyOnDisplay() => [
  for (final m in syntheticMeteorites(3000))
    Meteorite(
      monnigNumber: m.monnigNumber,
      meteoriteName: m.meteoriteName,
      onDisplay: true,
    ),
  const Meteorite(monnigNumber: 'M9999.1', meteoriteName: 'Zz not shown'),
];

Future<ControllableMeteoriteRepository> _open(
  WidgetTester tester,
  List<Meteorite> meteorites, {
  AppLanguage language = AppLanguage.english,
  TextSize textSize = TextSize.medium,
  bool fail = false,
}) async {
  final repo = ControllableMeteoriteRepository(meteorites)..fail = fail;
  await pumpApp(tester, repo, language: language, textSize: textSize);
  await selectTab(
    tester,
    language == AppLanguage.spanish ? 'Base de datos' : 'Database',
  );
  await tester.pumpAndSettle();
  return repo;
}

/// The On Display tile in the Database screen's header.
Finder _tile() => find.descendant(
  of: find.byType(DatabaseScreen),
  matching: find.byType(SwitchListTile),
);

bool _tileOn(WidgetTester tester) =>
    tester.widget<SwitchListTile>(_tile()).value;

Future<void> _tapTile(WidgetTester tester, {bool settle = true}) async {
  await tester.tap(_tile());
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Finder _panel() => find.byType(FilterPanel);

Finder _inPanel(Finder finder) =>
    find.descendant(of: _panel(), matching: finder);

Future<void> _openPanel(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.filter_list));
  await tester.pumpAndSettle();
}

Future<void> _apply(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
  await tester.pumpAndSettle();
}

/// Applies the class [label] from a closed panel.
Future<void> _applyClass(WidgetTester tester, String label) async {
  await _openPanel(tester);
  await tester.tap(_inPanel(find.text('Class')));
  await tester.pumpAndSettle();
  await tester.tap(_inPanel(find.widgetWithText(FilterChip, label)));
  await tester.pumpAndSettle();
  await _apply(tester);
}

/// The panel's On display only switch.
Finder _panelSwitch() => _inPanel(find.byType(SwitchListTile));

String _filterLabel(WidgetTester tester) => tester
    .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.filter_list))
    .tooltip!;

Badge _badge(WidgetTester tester) => tester.widget<Badge>(find.byType(Badge));

List<String> _shownNames(WidgetTester tester) => tester
    .widgetList<MeteoriteListItem>(find.byType(MeteoriteListItem))
    .map((row) => row.meteorite.meteoriteName)
    .toList();

List<String> _shownNumbers(WidgetTester tester) => tester
    .widgetList<MeteoriteListItem>(find.byType(MeteoriteListItem))
    .map((row) => row.meteorite.monnigNumber)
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

void main() {
  testWidgets('main flow (steps 1–4, 6–7): the tile shows only the meteorites '
      'on display, A to Z, with the count, a badge of 1 and the switch on; '
      'selecting one opens View meteorite', (tester) async {
    await _open(tester, _sample);
    expect(_tileOn(tester), isFalse);
    expect(_shownNames(tester), _allNames);

    await _tapTile(tester);
    expect(_tileOn(tester), isTrue);
    expect(_shownNames(tester), _onDisplayNames);
    expect(find.text('3 meteorites found'), findsOneWidget);
    expect(_filterLabel(tester), 'Filter, 1 active');
    expect(_badge(tester).isLabelVisible, isTrue);
    expect((_badge(tester).label as Text).data, '1');

    await tester.tap(find.text('Bristol'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<MeteoriteDetailScreen>(find.byType(MeteoriteDetailScreen))
          .meteorite
          .monnigNumber,
      'M398.1',
    );
  });

  group('1a: selecting the tile again turns it off', () {
    testWidgets('with nothing else applied: the full list, no count, no '
        'badge, the switch off', (tester) async {
      await _open(tester, _sample);
      await _tapTile(tester);
      await _tapTile(tester);
      expect(_tileOn(tester), isFalse);
      expect(_shownNames(tester), _allNames);
      expect(find.textContaining('found'), findsNothing);
      expect(_badge(tester).isLabelVisible, isFalse);
      expect(_filterLabel(tester), 'Filter');
    });

    testWidgets('with another filter applied: that filter\'s matches and a '
        'badge of 1', (tester) async {
      await _open(tester, _sample);
      await _applyClass(tester, 'Iron');
      await _tapTile(tester);
      expect(_shownNames(tester), ['Altoluca', 'Toluca']);
      expect(_filterLabel(tester), 'Filter, 2 active');

      await _tapTile(tester);
      expect(_tileOn(tester), isFalse);
      expect(_shownNames(tester), ['Altoluca', 'Tolstoy', 'Toluca']);
      expect(find.text('3 meteorites found'), findsOneWidget);
      expect(_filterLabel(tester), 'Filter, 1 active');
    });

    testWidgets('after a failed first load, the tile turned on and a retry '
        'that succeeded, turning it off shows the full list, not the load '
        'failure', (tester) async {
      final repo = await _open(tester, _sample, fail: true);
      expect(find.text('The meteorites could not be loaded.'), findsOneWidget);
      await _tapTile(tester);
      expect(find.text('The meteorites could not be loaded.'), findsOneWidget);

      repo.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(_shownNames(tester), _onDisplayNames);

      await _tapTile(tester);
      expect(find.text('The meteorites could not be loaded.'), findsNothing);
      expect(_shownNames(tester), _allNames);
    });
  });

  testWidgets('step 2, 5a: with search text and Class = Iron applied, the '
      'tile keeps both and shows only on-display Iron matches, in search '
      'order, with a badge of 2; changing the text keeps the tile on', (
    tester,
  ) async {
    await _open(tester, _sample);
    await _search(tester, 'tol');
    await _applyClass(tester, 'Iron');
    expect(_shownNames(tester), ['Tolstoy', 'Toluca', 'Altoluca']);

    await _tapTile(tester);
    // Search order: names that start with the text first, not A to Z.
    expect(_shownNames(tester), ['Toluca', 'Altoluca']);
    expect(tester.widget<TextField>(_searchBox()).controller!.text, 'tol');
    expect(_filterLabel(tester), 'Filter, 2 active');
    expect((_badge(tester).label as Text).data, '2');

    await _search(tester, 'alto');
    expect(_shownNames(tester), ['Altoluca']);
    expect(_tileOn(tester), isTrue);
    expect(_filterLabel(tester), 'Filter, 2 active');
  });

  testWidgets('5b: the panel\'s switch shows the tile\'s state, and applying '
      'it off or on turns the tile off or on', (tester) async {
    await _open(tester, _sample);
    await _tapTile(tester);
    await _openPanel(tester);
    expect(tester.widget<SwitchListTile>(_panelSwitch()).value, isTrue);

    await tester.tap(_panelSwitch());
    await tester.pumpAndSettle();
    // Not applied yet: the tile still shows the applied filter.
    expect(_tileOn(tester), isTrue);
    await _apply(tester);
    expect(_tileOn(tester), isFalse);
    expect(_filterLabel(tester), 'Filter');
    expect(_shownNames(tester), _allNames);

    await _openPanel(tester);
    await tester.tap(_panelSwitch());
    await tester.pumpAndSettle();
    await _apply(tester);
    expect(_tileOn(tester), isTrue);
    expect(_shownNames(tester), _onDisplayNames);
  });

  testWidgets('3a: a load that fails after the tile is selected shows the '
      'load failure with try again and no exception text, the switch still '
      'on; try again after recovery shows the on-display list', (tester) async {
    final repo = await _open(tester, _sample);
    repo.fail = true;
    await _tapTile(tester);

    expect(find.text('The meteorites could not be loaded.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('ContentLoadException'), findsNothing);
    expect(find.textContaining('test'), findsNothing);
    expect(_tileOn(tester), isTrue);
    expect(_filterLabel(tester), 'Filter, 1 active');

    repo.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(_shownNames(tester), _onDisplayNames);
    expect(_tileOn(tester), isTrue);
  });

  group('3b: nothing on display', () {
    const notOnDisplay = [
      Meteorite(monnigNumber: 'M1.1', meteoriteName: 'Abbott'),
      Meteorite(monnigNumber: 'M2.1', meteoriteName: 'Pasamonte'),
    ];
    for (final language in AppLanguage.values) {
      final spanish = language == AppLanguage.spanish;
      testWidgets('shows the filters\' message with Clear filters, which '
          'shows the full list and turns the tile off (${language.name})', (
        tester,
      ) async {
        await _open(tester, notOnDisplay, language: language);
        await _tapTile(tester);

        expect(
          find.text(
            spanish
                ? 'Ningún meteorito coincide con los filtros actuales.'
                : 'No meteorites match current filters.',
          ),
          findsOneWidget,
        );
        expect(find.byType(MeteoriteListItem), findsNothing);
        final clear = find.widgetWithText(
          TextButton,
          spanish ? 'Quitar filtros' : 'Clear filters',
        );
        expect(clear, findsOneWidget);

        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(_shownNames(tester), ['Abbott', 'Pasamonte']);
        expect(_tileOn(tester), isFalse);
      });
    }
  });

  testWidgets('step 5: with 3,000 on display, only rows near the screen are '
      'built, and scrolling to the end shows the last one', (tester) async {
    await _open(tester, _manyOnDisplay());
    await _tapTile(tester);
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

  group('7a, *a: the tile, badge, list and place are kept, with no reload', () {
    testWidgets('back from View meteorite', (tester) async {
      final repo = await _open(tester, _manyOnDisplay());
      await _tapTile(tester);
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
      expect(_tileOn(tester), isTrue);
      expect(find.text('3000 meteorites found'), findsOneWidget);
    });

    testWidgets('switching to another tab and back', (tester) async {
      final repo = await _open(tester, _manyOnDisplay());
      await _tapTile(tester);
      await _scrollTo(tester, 2000);
      final calls = repo.getAllCalls;

      await selectTab(tester, 'Map');
      await tester.pumpAndSettle();
      await selectTab(tester, 'Database');
      await tester.pumpAndSettle();

      expect(_position(tester).pixels, 2000);
      expect(repo.getAllCalls, calls);
      expect(_filterLabel(tester), 'Filter, 1 active');
      await _scrollTo(tester, 0);
      expect(_tileOn(tester), isTrue);
    });
  });

  test(
    '7b: getByMonnigNumber returns a record that is not on display',
    () async {
      final found = await FakeMeteoriteRepository(_sample)
          .getByMonnigNumber('M41.1');
      expect(found, isNotNull);
      expect(found!.onDisplay, isFalse);
      expect(found.meteoriteName, 'Tolstoy');
    },
  );

  testWidgets('selecting the tile twice while loading shows only the newer '
      'query\'s result: the full list, with the switch off', (tester) async {
    final repo = await _open(tester, _sample);
    repo.hold = true;
    await _tapTile(tester, settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await _tapTile(tester, settle: false);
    expect(repo.heldLoads, 2);
    expect(_tileOn(tester), isFalse);

    repo.releaseLatest();
    await tester.pump();
    expect(_shownNames(tester), _allNames);
    repo.releaseOldest();
    await tester.pump();
    expect(_shownNames(tester), _allNames);
    expect(find.textContaining('found'), findsNothing);
    expect(_tileOn(tester), isFalse);
  });

  group('accessibility', () {
    for (final language in AppLanguage.values) {
      final spanish = language == AppLanguage.spanish;
      testWidgets('the tile is a toggle labeled with its name, and each tap '
          'sends one announcement, its state then its result '
          '(${language.name})', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, _sample, language: language);
        final label = spanish ? 'En exhibición' : 'On Display';
        expect(
          tester.getSemantics(_tile()),
          matchesSemantics(
            label: label,
            hasToggledState: true,
            isToggled: false,
            // ListTile adds a selected state, but it is never selected, so
            // the screen reader never says "selected" (dat.md, as built).
            hasSelectedState: true,
            isSelected: false,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        tester.takeAnnouncements();

        await _tapTile(tester);
        expect(
          tester.getSemantics(_tile()),
          matchesSemantics(
            label: label,
            hasToggledState: true,
            isToggled: true,
            // ListTile adds a selected state, but it is never selected, so
            // the screen reader never says "selected" (dat.md, as built).
            hasSelectedState: true,
            isSelected: false,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        expect(tester.takeAnnouncements().map((a) => a.message), [
          spanish
              ? 'En exhibición activado. 3 meteoritos encontrados'
              : 'On Display on. 3 meteorites found',
        ]);

        await _tapTile(tester);
        // The unfiltered list has no result to say.
        expect(tester.takeAnnouncements().map((a) => a.message), [
          spanish ? 'En exhibición desactivado.' : 'On Display off.',
        ]);
        handle.dispose();
      });
    }

    testWidgets('turning the tile off with a filter still applied says the '
        'state and the count; with no match, the filters\' message', (
      tester,
    ) async {
      await _open(tester, _sample);
      await _applyClass(tester, 'Iron');
      await _tapTile(tester);
      tester.takeAnnouncements();
      await _tapTile(tester);
      expect(tester.takeAnnouncements().map((a) => a.message), [
        'On Display off. 3 meteorites found',
      ]);

      await _search(tester, 'pasamonte');
      tester.takeAnnouncements();
      await _tapTile(tester);
      expect(tester.takeAnnouncements().map((a) => a.message), [
        'On Display on. No meteorites match current filters.',
      ]);
    });

    for (final language in AppLanguage.values) {
      testWidgets('at the largest preference size with a device scale of '
          '2.0, the tile does not overflow (${language.name})', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _open(
          tester,
          _sample,
          language: language,
          textSize: TextSize.values.last,
        );
        expect(tester.takeException(), isNull);
        await _tapTile(tester);
        expect(tester.takeException(), isNull);
        expect(_tileOn(tester), isTrue);
      });
    }
  });
}
