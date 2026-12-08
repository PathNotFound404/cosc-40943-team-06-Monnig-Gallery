// UC-DAT-browse-database: one row of the meteorite list (step 4, 3c1, 4a,
// Accessibility), through the real app with a fake repository.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/collection/screens/meteorite_list_item.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

import '../support/collection_harness.dart';

const _noName = Meteorite(monnigNumber: 'M77.1', meteoriteName: '');
const _noImages = Meteorite(monnigNumber: 'M1.1', meteoriteName: 'Abee');
const _badImage = Meteorite(
  monnigNumber: 'M2.1',
  meteoriteName: 'Beaver',
  images: ['assets/images/does-not-exist.png'],
);

Future<void> _openDatabase(
  WidgetTester tester,
  List<Meteorite> meteorites, {
  AppLanguage language = AppLanguage.english,
  TextSize textSize = TextSize.medium,
}) async {
  await pumpApp(
    tester,
    ControllableMeteoriteRepository(meteorites),
    language: language,
    textSize: textSize,
  );
  await selectTab(
    tester,
    language == AppLanguage.spanish ? 'Base de datos' : 'Database',
  );
  await tester.pumpAndSettle();
}

MeteoriteListItem _row(WidgetTester tester, String monnigNumber) => tester
    .widgetList<MeteoriteListItem>(find.byType(MeteoriteListItem))
    .firstWhere((r) => r.meteorite.monnigNumber == monnigNumber);

void main() {
  group('3c1: a record with no name', () {
    testWidgets('shows [NOT INDICATED] in English and opens View meteorite', (
      tester,
    ) async {
      await _openDatabase(tester, [_noName, _noImages]);
      expect(find.text('[NOT INDICATED]'), findsOneWidget);

      await tester.tap(find.text('[NOT INDICATED]'));
      await tester.pumpAndSettle();
      final view = tester.widget<MeteoriteDetailScreen>(
        find.byType(MeteoriteDetailScreen),
      );
      expect(view.meteorite.monnigNumber, 'M77.1');
    });

    testWidgets('shows [NO INDICADO] in Spanish', (tester) async {
      await _openDatabase(tester, [
        _noName,
        _noImages,
      ], language: AppLanguage.spanish);
      expect(find.text('[NO INDICADO]'), findsOneWidget);
    });
  });

  testWidgets('the Monnig # is not shown in the row', (tester) async {
    await _openDatabase(tester, [_noImages]);
    final row = find.byType(MeteoriteListItem);
    expect(
      find.descendant(of: row, matching: find.textContaining('M1.1')),
      findsNothing,
    );
  });

  testWidgets('step 4 / 4a: no images, or an image that cannot load, shows the '
      'placeholder, and both rows can be selected', (tester) async {
    await _openDatabase(tester, [_noImages, _badImage]);

    for (final number in ['M1.1', 'M2.1']) {
      final row = find.byWidget(_row(tester, number));
      expect(
        find.descendant(
          of: row,
          matching: find.byType(MeteoritePlaceholderImage),
        ),
        findsOneWidget,
        reason: number,
      );
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MeteoriteDetailScreen>(find.byType(MeteoriteDetailScreen))
            .meteorite
            .monnigNumber,
        number,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  group('Accessibility', () {
    testWidgets(
      "each row's label is its name, or the missing-field text, and the "
      'thumbnail adds no node',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _openDatabase(tester, [_noName, _noImages]);

        expect(find.bySemanticsLabel('Abee'), findsOneWidget);
        expect(find.bySemanticsLabel('[NOT INDICATED]'), findsOneWidget);
        final node = tester.getSemantics(find.byWidget(_row(tester, 'M1.1')));
        expect(node, containsSemantics(label: 'Abee', isButton: true));
        // excludeSemantics: the row is one node, so the thumbnail and the
        // chevron have none of their own.
        expect(node.childrenCount, 0);
        handle.dispose();
      },
    );

    testWidgets(
      'at the largest preference size with a device scale of 2.0, no row '
      'overflows and a 1,000-character name is not cut off',
      (tester) async {
        final longName = '${List.filled(200, 'Wide').join(' ')}A';
        expect(longName.length, 1000);
        // The row alone, at the text scale the app would apply: the largest
        // preference size times a device scale of 2.0 (applyTextSize).
        final scale = TextSize.values.last.scale * 2.0;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: Scaffold(
                  body: ListView(
                    children: [
                      MeteoriteListItem(
                        meteorite: Meteorite(
                          monnigNumber: 'M5.1',
                          meteoriteName: longName,
                        ),
                      ),
                      const MeteoriteListItem(meteorite: _noName),
                      const MeteoriteListItem(meteorite: _noImages),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // An overflow would have failed the test with a FlutterError.
        expect(tester.takeException(), isNull);
        final text = tester.widget<Text>(find.text(longName));
        expect(text.maxLines, isNull);
        expect(text.overflow, isNot(TextOverflow.ellipsis));
        // The row grew to hold every line rather than clipping the name.
        expect(
          tester.getSize(find.byType(MeteoriteListItem).first).height,
          greaterThan(tester.getSize(find.text(longName)).height - 1),
        );
      },
    );
  });

  group('UC-DAT-view-favorites: a trailing control', () {
    Future<void> pumpRow(WidgetTester tester, {Widget? trailing}) =>
        tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MeteoriteListItem(meteorite: _noImages, trailing: trailing),
            ),
          ),
        );

    testWidgets('without one, the row keeps its chevron and one node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpRow(tester);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      expect(find.bySemanticsLabel('Abee'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('with one, it replaces the chevron and is its own control', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var tapped = false;
      await pumpRow(
        tester,
        trailing: IconButton(
          icon: const Icon(Icons.star, semanticLabel: 'Remove Abee'),
          onPressed: () => tapped = true,
        ),
      );
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      expect(find.bySemanticsLabel('Abee'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove Abee'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.star));
      expect(tapped, isTrue);
      // The control is not part of the row's node.
      expect(tester.getSemantics(find.bySemanticsLabel('Abee')).label, 'Abee');
      handle.dispose();
    });
  });
}
