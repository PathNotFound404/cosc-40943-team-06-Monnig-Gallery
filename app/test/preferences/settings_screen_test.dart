import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

import 'settings_harness.dart';

void main() {
  late App app;
  setUp(() => app = App());

  Future<void> openSettings(WidgetTester tester) async {
    await app.pump(tester);
    await tap(tester, 'Settings');
  }

  testWidgets('main: the preview changes Settings only; Save writes once and '
      'applies everywhere', (tester) async {
    await openSettings(tester);
    await tap(tester, 'Dark');

    expect(brightnessAt(tester, find.text('Save')), Brightness.dark);
    expect(brightnessAt(tester, find.byType(NavigationBar)), Brightness.light);
    expect(app.store.writes, 0);

    await tap(tester, 'Save');

    expect(find.text('Settings Applied'), findsOneWidget);
    expect(app.store.writes, 1);
    expect(brightnessAt(tester, find.byType(NavigationBar)), Brightness.dark);
    final reloaded = Preferences(app.store);
    await reloaded.load();
    expect(reloaded.current, start.copyWith(colorMode: ColorMode.dark));
  });

  bool saveEnabled(WidgetTester tester) => tester
      .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
      .enabled;

  testWidgets('3a, 6a: with no changes Save is disabled, writes nothing, and '
      'says nothing', (tester) async {
    await openSettings(tester);
    expect(saveEnabled(tester), isFalse);

    await tap(tester, 'Light');
    expect(saveEnabled(tester), isFalse);
    await tap(tester, 'Save');

    expect(app.store.writes, 0);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('6a: Save is enabled by a change and disabled again when the '
      'change is undone or saved', (tester) async {
    await openSettings(tester);
    await tap(tester, 'Dark');
    expect(saveEnabled(tester), isTrue);

    await tap(tester, 'Light');
    expect(saveEnabled(tester), isFalse);

    await tap(tester, 'Dark');
    await tap(tester, 'Save');
    expect(saveEnabled(tester), isFalse);
  });

  testWidgets('3b: Spanish previews in Settings only, and Save applies it', (
    tester,
  ) async {
    await openSettings(tester);
    await tap(tester, 'English');
    await tap(tester, 'Español');

    expect(find.text('Idioma'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);

    await tap(tester, 'Guardar');

    expect(find.text('Mapa'), findsWidgets);
    expect(find.text('Ajustes aplicados'), findsOneWidget);
  });

  testWidgets('3c, 3d: the mocks and placeholders change nothing', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.ensureVisible(find.byType(Slider));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Voice speed: 1.5x'), findsOneWidget);
    await tap(tester, 'Captions');
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    await tap(tester, 'Save');
    for (final name in ['Retake setup survey', 'Reset preferences']) {
      await tap(tester, name);
    }

    expect(find.byType(Dialog), findsNothing);
    expect(app.preferences.current, start);
    expect(app.store.writes, 0);
  });

  testWidgets('7a: a failed save applies the values and reports it', (
    tester,
  ) async {
    await openSettings(tester);
    app.store.failWrites = true;
    await tap(tester, 'Dark');
    await tap(tester, 'Save');

    expect(app.preferences.current.colorMode, ColorMode.dark);
    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(find.text('Settings Applied'), findsNothing);
    expect(await app.store.load(), start);

    await tap(tester, 'Map');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('USE-screen-reader and UI-language-picker: labels carry the '
      'value; flags are not read', (tester) async {
    final semantics = tester.ensureSemantics();
    await openSettings(tester);

    expect(find.bySemanticsLabel('Language, English'), findsOneWidget);
    expect(find.bySemanticsLabel('Text size, Medium'), findsOneWidget);
    expect(find.bySemanticsLabel('Color mode, Light'), findsOneWidget);
    await tap(tester, 'English');
    expect(find.text('🇺🇸'), findsWidgets);
    expect(find.text('🇲🇽'), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('🇺🇸|🇲🇽')), findsNothing);
    semantics.dispose();
  });

  for (final language in AppLanguage.values) {
    for (final size in TextSize.values) {
      testWidgets(
        'USE-text-scaling: no overflow, ${language.name}, ${size.name}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(360, 740);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await app.preferences.load();
          await openSettings(tester);
          await app.preferences.update(
            start.copyWith(language: language, textSize: size),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);

          // The open menu must fit too.
          final menu = find.byType(DropdownButton<TextSize>);
          await tester.ensureVisible(menu);
          await tester.pumpAndSettle();
          await tester.tap(menu);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
