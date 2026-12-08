// `UC-PREF-reset-preferences`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/screens/favorite_star.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

import 'settings_harness.dart';

/// Every preference away from its default.
const changed = VisitorPreferences(
  language: AppLanguage.spanish,
  textSize: TextSize.large,
  colorMode: ColorMode.dark,
  voiceSpeed: 1.5,
  captionsOn: true,
  setupSurveyCompleted: true,
);

void main() {
  late App app;
  setUp(() => app = App(changed));

  Future<void> openSettings(WidgetTester tester) async {
    await app.pump(tester);
    await tap(tester, 'Ajustes');
  }

  Future<void> askToReset(WidgetTester tester) async {
    await openSettings(tester);
    await tap(tester, 'Restablecer preferencias');
  }

  test('5a: a failed save changes nothing and is reported', () async {
    final store = RecordingStore(changed)..failWrites = true;
    final preferences = Preferences(store);
    await preferences.load();
    var notified = 0;
    preferences.addListener(() => notified++);

    expect(await preferences.reset(), isFalse);

    expect(preferences.current, changed);
    expect(await store.load(), changed);
    expect(notified, 0);
  });

  testWidgets('main: confirm, stop speech, save the defaults once and apply '
      'them everywhere', (tester) async {
    await askToReset(tester);
    expect(
      find.textContaining('el tamaño del texto y el modo de color'),
      findsOneWidget,
    );
    final stops = app.speech.stopCount;

    await tap(tester, 'Restablecer');

    expect(app.speech.stopCount, stops + 1);
    expect(app.store.writes, 1);
    expect(app.preferences.current, start);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Map'), findsWidgets);
    expect(brightnessAt(tester, find.byType(NavigationBar)), Brightness.light);
    for (final tab in ['Map', 'Database']) {
      await tap(tester, tab);
      expect(find.text('Mapa'), findsNothing);
      expect(
        brightnessAt(tester, find.byType(NavigationBar)),
        Brightness.light,
      );
    }
    final reloaded = Preferences(app.store);
    await reloaded.load();
    expect(reloaded.current, start);
  });

  for (final (name, cancel) in <(String, Future<void> Function(WidgetTester))>[
    ('the cancel button', (tester) => tap(tester, 'Cancelar')),
    (
      'device Back',
      (tester) async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      },
    ),
  ]) {
    testWidgets('3a: $name changes nothing', (tester) async {
      await askToReset(tester);
      final stops = app.speech.stopCount;

      await cancel(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Guardar'), findsOneWidget);
      expect(app.preferences.current, changed);
      expect(app.store.writes, 0);
      expect(app.speech.stopCount, stops);
    });
  }

  testWidgets('5a: a failed reset keeps everything and says to try again', (
    tester,
  ) async {
    await askToReset(tester);
    app.store.failWrites = true;

    await tap(tester, 'Restablecer');

    expect(find.textContaining('Inténtalo de nuevo'), findsOneWidget);
    expect(app.preferences.current, changed);
    expect(await app.store.load(), changed);
    expect(brightnessAt(tester, find.text('Guardar')), Brightness.dark);
  });

  testWidgets('UC-PREF-customize-visual-preferences 3d: unsaved changes are '
      'kept, or discarded before the confirmation', (tester) async {
    await openSettings(tester);
    await tap(tester, 'Claro');
    await tap(tester, 'Restablecer preferencias');
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);

    await tap(tester, 'Seguir editando');
    expect(find.byType(AlertDialog), findsNothing);
    expect(brightnessAt(tester, find.text('Guardar')), Brightness.light);

    await tap(tester, 'Restablecer preferencias');
    await tap(tester, 'Descartar');
    expect(find.text('¿Restablecer las preferencias?'), findsOneWidget);

    // Cancelling now does not bring the discarded change back.
    await tap(tester, 'Cancelar');
    expect(brightnessAt(tester, find.text('Guardar')), Brightness.dark);
    expect(app.preferences.current, changed);
    expect(app.store.writes, 0);
  });

  testWidgets('a value changed and changed back does not hide the defaults', (
    tester,
  ) async {
    await openSettings(tester);
    await tap(tester, 'Claro');
    await tap(tester, 'Oscuro');
    await tap(tester, 'Restablecer preferencias');
    await tap(tester, 'Restablecer');

    expect(brightnessAt(tester, find.text('Save')), Brightness.light);
  });

  testWidgets('USE-screen-reader: the control and dialog buttons are '
      'labelled', (tester) async {
    final semantics = tester.ensureSemantics();
    await openSettings(tester);
    await tester.ensureVisible(find.text('Restablecer preferencias'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Restablecer preferencias'), findsOneWidget);

    await tap(tester, 'Restablecer preferencias');
    expect(find.bySemanticsLabel('Cancelar'), findsOneWidget);
    expect(find.bySemanticsLabel('Restablecer'), findsOneWidget);
    semantics.dispose();
  });

  for (final language in AppLanguage.values) {
    for (final size in TextSize.values) {
      testWidgets(
        'USE-text-scaling: the dialogs fit, ${language.name}, ${size.name}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(360, 740);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final spanish = language == AppLanguage.spanish;
          app = App(start.copyWith(language: language, textSize: size));
          await app.pump(tester);
          await tap(tester, spanish ? 'Ajustes' : 'Settings');
          // A change, so that the discard dialog comes first.
          await tap(tester, spanish ? 'Oscuro' : 'Dark');

          await tap(
            tester,
            spanish ? 'Restablecer preferencias' : 'Reset preferences',
          );
          expect(tester.takeException(), isNull);
          await tap(tester, spanish ? 'Descartar' : 'Discard');
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  group('POST-3: favorites are kept (OI-41)', () {
    testWidgets('the confirmation says so, in Spanish', (tester) async {
      await askToReset(tester);
      expect(
        find.textContaining('Tus favoritos se conservan.'),
        findsOneWidget,
      );
    });

    testWidgets('the confirmation says so, in English', (tester) async {
      app = App(changed.copyWith(language: AppLanguage.english));
      await app.pump(tester);
      await tap(tester, 'Settings');
      await tap(tester, 'Reset preferences');
      expect(find.textContaining('Your favorites are kept.'), findsOneWidget);
    });

    testWidgets('a reset leaves the favorites store unchanged and the star '
        'still filled', (tester) async {
      final favorites = InMemoryFavoritesStore(['M8', 'M350']);
      app = App.on(RecordingStore(changed), favorites);
      await askToReset(tester);
      await tap(tester, 'Restablecer');

      expect(favorites.saved, ['M8', 'M350']);
      await tap(tester, 'Database');
      await tap(tester, 'Toluca');
      expect(
        find.descendant(
          of: find.byType(FavoriteStar),
          matching: find.byIcon(Icons.star),
        ),
        findsOneWidget,
      );
    });
  });
}
