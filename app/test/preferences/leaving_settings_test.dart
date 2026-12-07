import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/speech/speech_service.dart';

import 'settings_harness.dart';

void main() {
  late App app;
  setUp(() => app = App());

  Future<void> openSettings(WidgetTester tester) async {
    await app.pump(tester);
    await tap(tester, 'Settings');
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  final leaving = <String, Future<void> Function(WidgetTester)>{
    'a tab switch': (tester) => tap(tester, 'Map'),
    'Back': back,
  };

  for (final MapEntry(key: way, value: leave) in leaving.entries) {
    testWidgets('8a: $way asks; keep stays, discard restores the old look', (
      tester,
    ) async {
      await openSettings(tester);
      await tap(tester, 'Dark');

      await leave(tester);
      await tap(tester, 'Keep editing');
      expect(find.text('Save'), findsOneWidget);
      expect(brightnessAt(tester, find.text('Save')), Brightness.dark);

      await leave(tester);
      await tap(tester, 'Discard');
      expect(find.text('Save'), findsNothing);
      expect(app.preferences.current, start);
      expect(app.store.writes, 0);

      await tap(tester, 'Settings');
      expect(brightnessAt(tester, find.text('Save')), Brightness.light);
    });

    testWidgets('8b: $way from a clean Settings does not ask', (tester) async {
      await openSettings(tester);
      await leave(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Save'), findsNothing);
    });
  }

  testWidgets('*b: switching tabs stops speech', (tester) async {
    await app.pump(tester);
    app.speech.holdOpen = true;
    SpeechResult? result;
    app.speech
        .speakParagraph(
          'Toluca',
          voice: const Voice(name: 'Fake', locale: 'en-US'),
          speed: 1,
        )
        .then((r) => result = r);

    await tap(tester, 'Settings');

    expect(result, SpeechResult.cancelled);
  });

  testWidgets('FR-PREF-settings-reachable: one tap from each tab', (
    tester,
  ) async {
    await app.pump(tester);
    for (final tab in ['Map', 'Database']) {
      await tap(tester, tab);
      await tap(tester, 'Settings');
      expect(find.text('Save'), findsOneWidget);
    }
  });

  testWidgets('*a: a new launch loads the saved values, not the draft', (
    tester,
  ) async {
    await openSettings(tester);
    await tap(tester, 'Dark');

    final relaunched = Preferences(app.store);
    await relaunched.load();

    expect(relaunched.current, start);
  });
}
