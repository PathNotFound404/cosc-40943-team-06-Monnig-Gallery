import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/preferences/shared_preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_harness.dart';

/// Device storage holding one record, which may be unreadable.
// ignore: must_be_immutable
class _Storage extends Fake implements SharedPreferencesAsync {
  _Storage(this.record);

  String? record;
  int writes = 0;

  @override
  Future<String?> getString(String key) async => record;

  @override
  Future<void> setString(String key, String value) async {
    writes++;
    record = value;
  }
}

const _done = VisitorPreferences(setupSurveyCompleted: true);

const _spanishLargeDark = VisitorPreferences(
  language: AppLanguage.spanish,
  textSize: TextSize.large,
  colorMode: ColorMode.dark,
  setupSurveyCompleted: true,
);

const _failedMessage =
    'No se pudieron guardar tus preferencias. Es posible que se te '
    'pregunten de nuevo la próxima vez.';

void main() {
  late App app;
  setUp(() => app = App(const VisitorPreferences()));

  final tabs = find.byType(NavigationBar);
  final languageTitle = find.text('Choose your language');

  bool selected<T>(WidgetTester tester, T value) =>
      tester.widget<RadioGroup<T>>(find.byType(RadioGroup<T>)).groupValue ==
      value;

  double scaleAt(WidgetTester tester, String text) =>
      MediaQuery.textScalerOf(tester.element(find.text(text).first)).scale(1);

  /// Chooses Spanish, Large and Dark, stopping before Finish.
  Future<void> choose(WidgetTester tester) async {
    await tap(tester, 'Español');
    await tap(tester, 'Siguiente');
    await tap(tester, 'Grande');
    await tap(tester, 'Oscuro');
  }

  /// A new launch of the app on the same device.
  Future<void> relaunch(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await app.relaunch().pump(tester);
  }

  testWidgets('main: both screens preview in place; Finish writes once; the '
      'tabs open on Map; a reload skips the survey', (tester) async {
    await app.pump(tester);
    expect(languageTitle, findsOneWidget);
    expect(selected(tester, AppLanguage.english), isTrue);
    expect(tabs, findsNothing);

    await tap(tester, 'Español');
    expect(find.text('Elige tu idioma'), findsOneWidget);
    await tap(tester, 'Siguiente');
    expect(selected(tester, TextSize.medium), isTrue);
    expect(selected(tester, ColorMode.light), isTrue);
    await tap(tester, 'Grande');
    await tap(tester, 'Oscuro');

    const title = 'Elige cómo se ve la aplicación';
    expect(brightnessAt(tester, find.text(title)), Brightness.dark);
    expect(scaleAt(tester, title), TextSize.large.scale);
    // Only the survey has changed so far.
    expect(app.preferences.current, const VisitorPreferences());
    expect(app.store.writes, 0);

    await tap(tester, 'Terminar');

    expect(app.store.writes, 1);
    expect(app.preferences.current, _spanishLargeDark);
    expect(tester.widget<NavigationBar>(tabs).selectedIndex, 0);
    expect(find.text('Mapa'), findsWidgets);
    expect(brightnessAt(tester, tabs), Brightness.dark);
    expect(find.byType(SnackBar), findsNothing);

    await relaunch(tester);
    expect(tabs, findsOneWidget);
  });

  testWidgets('2a: a completed record opens the tabs with the saved values', (
    tester,
  ) async {
    app = App(_spanishLargeDark);
    await app.pump(tester);

    expect(find.text('Elige tu idioma'), findsNothing);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(brightnessAt(tester, tabs), Brightness.dark);
    expect(scaleAt(tester, 'Mapa'), TextSize.large.scale);
    expect(app.store.writes, 0);
  });

  for (final (name, record, survey) in [
    ('no record', null, true),
    ('a corrupt record', 'not json', true),
    ('a bad flag', '{"setupSurveyCompleted":1}', true),
    (
      'one bad preference field alone',
      '{"textSize":"huge","setupSurveyCompleted":true}',
      false,
    ),
  ]) {
    testWidgets('2b: $name ${survey ? 'shows' : 'does not show'} the survey '
        'and writes nothing', (tester) async {
      final storage = _Storage(record);
      app = App.on(SharedPreferencesStore(storage));
      await app.pump(tester);

      expect(languageTitle, survey ? findsOneWidget : findsNothing);
      expect(tabs, survey ? findsNothing : findsOneWidget);
      if (survey) expect(selected(tester, AppLanguage.english), isTrue);
      expect(storage.writes, 0);
    });
  }

  testWidgets('3a, 5a: continuing and finishing without choosing keeps '
      'English, Medium and Light', (tester) async {
    await app.pump(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Finish');

    expect(app.preferences.current, _done);
    expect(tabs, findsOneWidget);
  });

  for (final device in [false, true]) {
    testWidgets('5b: ${device ? 'device' : 'on-screen'} Back returns to the '
        'language screen and keeps every choice', (tester) async {
      await app.pump(tester);
      await choose(tester);

      if (device) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      } else {
        await tap(tester, 'Atrás');
      }

      expect(find.text('Elige tu idioma'), findsOneWidget);
      expect(selected(tester, AppLanguage.spanish), isTrue);
      await tap(tester, 'Siguiente');
      expect(selected(tester, TextSize.large), isTrue);
      expect(selected(tester, ColorMode.dark), isTrue);
      expect(app.store.writes, 0);
    });
  }

  testWidgets('*a: Skip on the language screen keeps the selected language', (
    tester,
  ) async {
    await app.pump(tester);
    await tap(tester, 'Español');
    await tap(tester, 'Omitir');

    expect(
      app.preferences.current,
      _done.copyWith(language: AppLanguage.spanish),
    );
    expect(app.store.writes, 1);
    expect(tabs, findsOneWidget);
  });

  testWidgets('*a: Skip on the preferences screen keeps the answers given', (
    tester,
  ) async {
    await app.pump(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Dark');
    await tap(tester, 'Skip');

    expect(app.preferences.current, _done.copyWith(colorMode: ColorMode.dark));
    expect(app.store.writes, 1);
    expect(tabs, findsOneWidget);
  });

  testWidgets('*b: closing before Finish writes nothing, and the next launch '
      'starts at the language screen', (tester) async {
    await app.pump(tester);
    await choose(tester);

    await relaunch(tester);

    expect(app.store.writes, 0);
    expect(languageTitle, findsOneWidget);
    expect(selected(tester, AppLanguage.english), isTrue);
  });

  testWidgets('*b: pause and resume keeps the screen and selections', (
    tester,
  ) async {
    await app.pump(tester);
    await choose(tester);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(selected(tester, TextSize.large), isTrue);
    expect(selected(tester, ColorMode.dark), isTrue);
    expect(app.store.writes, 0);
  });

  testWidgets('6a: a failed save applies the choices, opens the tabs and says '
      'so in the chosen language', (tester) async {
    app.store.failWrites = true;
    await app.pump(tester);
    await choose(tester);
    await tap(tester, 'Terminar');

    expect(tabs, findsOneWidget);
    expect(app.preferences.current, _spanishLargeDark);
    expect(find.text(_failedMessage), findsOneWidget);

    await relaunch(tester);
    expect(languageTitle, findsOneWidget);
  });

  const sizeNames = {
    AppLanguage.english: ['Small', 'Medium', 'Large', 'Extra large'],
    AppLanguage.spanish: ['Pequeño', 'Mediano', 'Grande', 'Muy grande'],
  };

  for (final size in TextSize.values) {
    for (final language in AppLanguage.values) {
      testWidgets('USE-text-scaling: no overflow at ${size.name} in '
          '${language.name} with a large device text scale', (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final spanish = language == AppLanguage.spanish;
        app.store.failWrites = true;
        await app.pump(tester);

        // An overflow fails the test by itself.
        void expectWholeText() {
          for (final element in find.byType(RichText).evaluate()) {
            final paragraph = element.renderObject! as RenderParagraph;
            final text = paragraph.text.toPlainText();
            expect(paragraph.didExceedMaxLines, isFalse, reason: text);
            final box = paragraph.localToGlobal(Offset.zero) & paragraph.size;
            expect(box.left, greaterThanOrEqualTo(0), reason: text);
            expect(box.right, lessThanOrEqualTo(360), reason: text);
          }
        }

        if (spanish) await tap(tester, 'Español');
        expectWholeText();
        await tap(tester, spanish ? 'Siguiente' : 'Next');
        await tap(tester, sizeNames[language]![size.index]);
        expectWholeText();
        await tap(tester, spanish ? 'Terminar' : 'Finish');
        expect(find.byType(SnackBar), findsOneWidget);
      });
    }
  }

  testWidgets(
    'USE-screen-reader, UI-language-picker: every control is '
    'labelled and says whether it is selected; flags are shown but not read',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await app.pump(tester);

      void expectChoice(String label, {required bool checked}) {
        final data = tester.getSemantics(find.text(label)).getSemanticsData();
        expect(data.label, label);
        expect(
          data.flagsCollection.isChecked,
          checked ? CheckedState.isTrue : CheckedState.isFalse,
          reason: label,
        );
      }

      expect(find.text('🇺🇸'), findsOneWidget);
      expect(find.text('🇲🇽'), findsOneWidget);
      expectChoice('English', checked: true);
      expectChoice('Español', checked: false);
      expect(find.bySemanticsLabel(RegExp('🇺🇸|🇲🇽')), findsNothing);
      expect(find.bySemanticsLabel('Skip'), findsOneWidget);
      expect(find.bySemanticsLabel('Next'), findsOneWidget);

      await tap(tester, 'Next');
      expectChoice('Medium', checked: true);
      expectChoice('Large', checked: false);
      expectChoice('Light', checked: true);
      expectChoice('Dark', checked: false);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
      expect(find.bySemanticsLabel('Finish'), findsOneWidget);
      semantics.dispose();
    },
  );
}
