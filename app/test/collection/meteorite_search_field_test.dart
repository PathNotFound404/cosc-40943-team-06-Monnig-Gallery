// UC-DAT-search-database: the search box alone (dat.md, Components,
// MeteoriteSearchField): the pause (step 4, 3a), the search key, the clear
// control (3b), the length limit (3d) and its labels.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/screens/meteorite_search_field.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';

const _justUnder = Duration(milliseconds: 299);
const _rest = Duration(milliseconds: 1);

Future<List<String>> _pumpField(
  WidgetTester tester,
  TextEditingController controller,
) async {
  final searches = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MeteoriteSearchField(
          controller: controller,
          onSearch: searches.add,
        ),
      ),
    ),
  );
  return searches;
}

void main() {
  testWidgets('step 4: searches 300 ms after the last change, with the text '
      'in the box', (tester) async {
    final controller = TextEditingController();
    final searches = await _pumpField(tester, controller);

    await tester.enterText(find.byType(TextField), 'sik');
    await tester.pump(_justUnder);
    expect(searches, isEmpty);
    await tester.pump(_rest);
    expect(searches, ['sik']);
  });

  testWidgets('3a: several changes within the pause send one search', (
    tester,
  ) async {
    final controller = TextEditingController();
    final searches = await _pumpField(tester, controller);

    for (final text in ['s', 'si', 'sik', 'si']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump(MeteoriteSearchField.pause);
    expect(searches, ['si']);
  });

  testWidgets('the search key searches at once and cancels the pause', (
    tester,
  ) async {
    final controller = TextEditingController();
    final searches = await _pumpField(tester, controller);

    await tester.enterText(find.byType(TextField), 'tol');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(searches, ['tol']);
    await tester.pump(MeteoriteSearchField.pause);
    expect(searches, ['tol']);
  });

  testWidgets('3b: the clear control empties the box, searches for nothing '
      'at once, and cancels a pending pause', (tester) async {
    final controller = TextEditingController();
    final searches = await _pumpField(tester, controller);
    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.enterText(find.byType(TextField), 'sik');
    await tester.pump();
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(searches, ['']);
    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.pump(MeteoriteSearchField.pause);
    expect(searches, ['']);
  });

  testWidgets('3d: at most 100 characters, typed or pasted, and no counter', (
    tester,
  ) async {
    final controller = TextEditingController();
    final searches = await _pumpField(tester, controller);

    await tester.enterText(find.byType(TextField), 'a' * 150);
    await tester.pump(MeteoriteSearchField.pause);
    expect(controller.text, 'a' * 100);
    expect(searches, ['a' * 100]);
    expect(find.textContaining('/100'), findsNothing);
    expect(find.text('100'), findsNothing);
  });

  testWidgets('no autocorrect, no suggestions, nothing restored', (
    tester,
  ) async {
    await _pumpField(tester, TextEditingController());
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
    expect(field.restorationId, isNull);
  });

  testWidgets('accessibility: the box and the clear control have labels', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpField(tester, TextEditingController());
    expect(find.bySemanticsLabel('Search meteorites'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    // A screen reader speaks an icon button's tooltip as its name.
    expect(
      tester.getSemantics(find.byTooltip('Clear search')),
      isSemantics(tooltip: 'Clear search', isButton: true),
    );
    handle.dispose();
  });
}
