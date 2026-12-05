// UC-DAT-search-database on the Meteorite Database screen (dat.md, Tests).
// Each test runs the real app with a fake repository (§8.2.10) and drives
// the search pause with tester.pump(Duration).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/screens/database_screen.dart';

import '../support/collection_harness.dart';

const _sample = [
  Meteorite(monnigNumber: 'M8.29', meteoriteName: 'Toluca'),
  Meteorite(monnigNumber: 'M398.1', meteoriteName: 'Abbott'),
  Meteorite(monnigNumber: 'M350.1', meteoriteName: 'Sikhote-Alin'),
];

/// The search box, found even while its tab is hidden.
Finder _searchBox() => find.descendant(
  of: find.byType(DatabaseScreen, skipOffstage: false),
  matching: find.byType(TextField, skipOffstage: false),
  skipOffstage: false,
);

void main() {
  testWidgets('*a: a tab switch removes keyboard focus from the search box', (
    tester,
  ) async {
    await pumpApp(tester, ControllableMeteoriteRepository(_sample));
    await selectTab(tester, 'Database');
    await tester.pumpAndSettle();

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
}
