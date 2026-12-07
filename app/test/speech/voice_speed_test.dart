import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/speech/flutter_tts_speech_service.dart';
import 'package:monnig_gallery/speech/reading_session.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/speech/voice_speed_selector.dart';

import '../preferences/settings_harness.dart';

/// `UC-TTS-voice-speed`.
void main() {
  late App app;
  setUp(() => app = App());

  /// A tall screen, so Settings and the Toluca screen need no scrolling.
  Future<void> openApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await app.pump(tester);
  }

  Future<void> openSettings(WidgetTester tester) async {
    await openApp(tester);
    await tap(tester, 'Settings');
  }

  Future<void> openToluca(WidgetTester tester) async {
    await tap(tester, 'Database');
    await tap(tester, 'Toluca');
  }

  double? shown(WidgetTester tester) => tester
      .widget<RadioGroup<double>>(find.byType(RadioGroup<double>))
      .groupValue;

  /// Reads something new and returns the speed the engine was given.
  Future<double> nextReadingSpeed() async {
    app.speech.holdOpen = false;
    await ReadingSession(
      app.speech,
      preferences: () => app.preferences.current,
    ).start('One.');
    return app.speech.spoken.last.speed;
  }

  testWidgets('1, 2: the four speeds, with 1x selected on a new device', (
    tester,
  ) async {
    await openSettings(tester);

    expect(find.text('Voice speed'), findsOneWidget);
    for (final speed in ['0.75x', '1x', '1.25x', '1.5x']) {
      expect(find.text(speed), findsOneWidget);
    }
    expect(shown(tester), 1.0);
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('1, 2: the speed in effect is the one selected', (tester) async {
    await app.store.save(start.copyWith(voiceSpeed: 1.5));
    await openSettings(tester);

    expect(shown(tester), 1.5);
  });

  testWidgets('3, 4: a choice is shown selected and nothing is saved', (
    tester,
  ) async {
    await openSettings(tester);
    final writes = app.store.writes;
    await tap(tester, '1.25x');

    expect(shown(tester), 1.25);
    expect(app.preferences.current, start);
    expect(app.store.writes, writes);
  });

  testWidgets('5 to 8: Save writes once, a reload has the speed, and the '
      'next Listen uses it', (tester) async {
    await openSettings(tester);
    await tap(tester, '1.5x');
    await tap(tester, 'Save');

    expect(app.store.writes, 1);
    final reloaded = Preferences(app.store);
    await reloaded.load();
    expect(reloaded.current.voiceSpeed, 1.5);

    await openToluca(tester);
    await tap(tester, 'Listen');
    expect(app.speech.spoken.first.speed, 1.5);
  });

  test('8: Listen and a later Replay use the speed then in effect', () async {
    var preferences = const VisitorPreferences(voiceSpeed: 0.75);
    final speech = FakeSpeechService();
    final session = ReadingSession(speech, preferences: () => preferences);

    await session.start('One.');
    expect(speech.spoken.last.speed, 0.75);

    preferences = preferences.copyWith(voiceSpeed: 1.5);
    await session.replay();
    expect(speech.spoken.last.speed, 1.5);
  });

  for (final way in ['a tab switch', 'Back']) {
    testWidgets('5a: leaving by $way and discarding keeps the old speed', (
      tester,
    ) async {
      await openSettings(tester);
      await tap(tester, '1.5x');
      if (way == 'Back') {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      } else {
        await tap(tester, 'Database');
      }
      await tap(tester, 'Discard');

      expect(app.preferences.current.voiceSpeed, 1.0);
      expect(app.store.writes, 0);
      expect(await nextReadingSpeed(), 1.0);
      await tap(tester, 'Settings');
      expect(shown(tester), 1.0);
    });
  }

  testWidgets('6a: a failed save keeps the new speed for this session, says '
      'so, and leaves the stored record', (tester) async {
    await openSettings(tester);
    app.store.failWrites = true;
    await tap(tester, '1.25x');
    await tap(tester, 'Save');

    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(shown(tester), 1.25);
    expect(await app.store.load(), start);
    expect(await nextReadingSpeed(), 1.25);
  });

  test('6b: the engine gets the closest speed it supports, and the chosen '
      'speed is unchanged', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('flutter_tts');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final rates = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setSpeechRate') rates.add(call.arguments);
      return switch (call.method) {
        'getSpeechRateValidRange' => {
          'min': '0.4',
          'normal': '0.5',
          'max': '0.6',
          'platform': 'android',
        },
        // Refusing to speak ends the paragraph without engine callbacks.
        'speak' => 0,
        _ => 1,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final preferences = Preferences(InMemoryPreferencesStore());
    final service = FlutterTtsSpeechService();

    for (final speed in [1.5, 0.75]) {
      await preferences.update(VisitorPreferences(voiceSpeed: speed));
      await service.speakParagraph(
        'One.',
        voice: const Voice(name: 'us', locale: 'en-US'),
        speed: preferences.current.voiceSpeed,
      );
      expect(preferences.current.voiceSpeed, speed);
    }

    expect(rates, [0.6, 0.4]);
  });

  testWidgets('*a: opening Settings has stopped reading, and going back does '
      'not restart it', (tester) async {
    app.speech.holdOpen = true;
    await openApp(tester);
    await openToluca(tester);
    await tap(tester, 'Listen');
    final stops = app.speech.stopCount;

    await tap(tester, 'Settings');
    expect(app.speech.stopCount, greaterThan(stops));
    await tap(tester, 'Database');

    expect(find.text('Listen'), findsOneWidget);
    expect(app.speech.spoken, hasLength(1));
  });

  testWidgets('label: speeds use the number format of the language, as soon '
      'as it is previewed', (tester) async {
    await openSettings(tester);
    expect(find.text('1.25x'), findsOneWidget);

    await tap(tester, 'English');
    await tap(tester, 'Español');

    for (final speed in ['0,75x', '1x', '1,25x', '1,5x']) {
      expect(find.text(speed), findsOneWidget);
    }
    expect(find.text('1.25x'), findsNothing);
  });

  testWidgets('screen reader: each option says its speed and whether it is '
      'selected, and the group says the current speed', (tester) async {
    final semantics = tester.ensureSemantics();
    await openSettings(tester);
    await tap(tester, '1.25x');

    expect(find.bySemanticsLabel('Voice speed, 1.25x'), findsOneWidget);
    for (final speed in ['0.75x', '1x', '1.25x', '1.5x']) {
      expect(
        tester.getSemantics(find.widgetWithText(RadioListTile<double>, speed)),
        isSemantics(
          label: speed,
          hasCheckedState: true,
          isChecked: speed == '1.25x',
        ),
      );
    }
    semantics.dispose();
  });

  for (final language in AppLanguage.values) {
    for (final size in TextSize.values) {
      testWidgets('size: no overflow, ${language.name}, ${size.name}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await app.store.save(
          start.copyWith(language: language, textSize: size),
        );
        await app.pump(tester);
        await tap(
          tester,
          language == AppLanguage.english ? 'Settings' : 'Ajustes',
        );

        for (final speed in voiceSpeeds) {
          final option = find.byWidgetPredicate(
            (w) => w is RadioListTile<double> && w.value == speed,
          );
          await tester.ensureVisible(option);
          await tester.pumpAndSettle();
        }
        expect(find.byType(VoiceSpeedSelector), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('reset: the selector shows 1x', (tester) async {
    await app.store.save(start.copyWith(voiceSpeed: 1.5));
    await openSettings(tester);

    await app.preferences.reset();
    await tester.pumpAndSettle();

    expect(shown(tester), 1.0);
  });
}
