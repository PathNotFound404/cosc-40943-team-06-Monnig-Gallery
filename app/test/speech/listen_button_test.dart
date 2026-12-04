import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/speech/listen_button.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:provider/provider.dart';

Future<Preferences> _preferences(
  AppLanguage language, {
  double speed = 1,
}) async {
  final preferences = Preferences(
    InMemoryPreferencesStore(
      VisitorPreferences(
        language: language,
        voiceSpeed: speed,
        setupSurveyCompleted: true,
      ),
    ),
  );
  await preferences.load();
  return preferences;
}

/// Just the buttons, in the given language.
Future<void> _pumpButtons(
  WidgetTester tester,
  FakeSpeechService speech, {
  List<String?> texts = const ['One.\n\nTwo.'],
  AppLanguage language = AppLanguage.english,
  double speed = 1,
  double textScale = 1,
}) async {
  final preferences = await _preferences(language, speed: speed);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        Provider<SpeechService>.value(value: speech),
      ],
      child: MaterialApp(
        locale: Locale(language.code),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(
            children: [
              for (final (i, text) in texts.indexed)
                ListenButton(key: ValueKey(i), text: text),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The whole app, on the Toluca detail screen, which has a description.
Future<void> _pumpToluca(WidgetTester tester, FakeSpeechService speech) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MonnigApp(
      preferences: await _preferences(AppLanguage.english),
      speech: speech,
      meteorites: FakeMeteoriteRepository(),
      gallery: FakeGalleryRepository(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Database'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Toluca'));
  await tester.pumpAndSettle();
}

Future<void> _listen(WidgetTester tester) async {
  await tester.tap(find.text('Listen'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('main flow: reads every paragraph, shows controls, then Replay', (
    tester,
  ) async {
    final speech = FakeSpeechService()..holdOpen = true;
    await _pumpButtons(tester, speech, speed: 1.5);
    await _listen(tester);

    expect(speech.spoken.single.text, 'One.');
    expect(speech.spoken.single.speed, 1.5);
    expect(find.text('Listen'), findsNothing);
    expect(find.text('Reading aloud…'), findsOneWidget);

    speech.complete();
    await tester.pumpAndSettle();
    expect(speech.spoken.last.text, 'Two.');

    speech.complete();
    await tester.pumpAndSettle();
    expect(find.text('Replay'), findsOneWidget);
    expect(find.text('Listen'), findsNothing);
    expect(find.text('Reading aloud…'), findsNothing);

    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    expect(speech.spoken.last.text, 'One.');
  });

  testWidgets('2a: no translation: a message in Spanish, Listen stays', (
    tester,
  ) async {
    final speech = FakeSpeechService();
    await _pumpButtons(
      tester,
      speech,
      texts: [null],
      language: AppLanguage.spanish,
    );
    await tester.tap(find.text('Escuchar'));
    await tester.pumpAndSettle();

    expect(speech.spoken, isEmpty);
    expect(
      find.textContaining('no está disponible en el idioma'),
      findsOneWidget,
    );
    expect(find.text('Escuchar'), findsOneWidget);
  });

  testWidgets(
    '3a (play-in-language): engine error: "could not start", retry works',
    (tester) async {
      final speech = FakeSpeechService()
        ..voiceResults.add(const VoiceEngineError());
      await _pumpButtons(tester, speech);
      await _listen(tester);

      expect(speech.spoken, isEmpty);
      expect(find.text('Reading could not start.'), findsOneWidget);

      await _listen(tester);
      expect(find.text('Reading could not start.'), findsNothing);
      expect(speech.spoken, isNotEmpty);
    },
  );

  testWidgets('4a: no voice: a message, nothing spoken, Listen stays', (
    tester,
  ) async {
    final speech = FakeSpeechService()..voiceResults.add(const NoVoice());
    await _pumpButtons(tester, speech);
    await _listen(tester);

    expect(speech.spoken, isEmpty);
    expect(
      find.text('A voice for this language is not available on this device.'),
      findsOneWidget,
    );
    expect(find.text('Listen'), findsOneWidget);
    expect(speech.chooseVoiceCalls, ['en']);
  });

  testWidgets(
    'play-in-language main: asks for and reads with the selected language voice',
    (tester) async {
      const voice = Voice(name: 'mx', locale: 'es-MX');
      final speech = FakeSpeechService()
        ..voiceResults.add(const ChosenVoice(voice));
      await _pumpButtons(
        tester,
        speech,
        texts: ['Uno.'],
        language: AppLanguage.spanish,
      );
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();

      expect(speech.chooseVoiceCalls, ['es']);
      expect(speech.spoken.single.text, 'Uno.');
      expect(speech.spoken.single.voice, voice);
    },
  );

  testWidgets(
    '4a (play-in-language): the message is in Spanish and retry asks again',
    (tester) async {
      final speech = FakeSpeechService()
        ..voiceResults.addAll([const NoVoice(), const NoVoice()]);
      await _pumpButtons(tester, speech, language: AppLanguage.spanish);

      for (var attempt = 1; attempt <= 2; attempt++) {
        await tester.tap(find.text('Escuchar'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'No hay una voz disponible para este idioma en este dispositivo.',
          ),
          findsOneWidget,
        );
        expect(speech.chooseVoiceCalls, List.filled(attempt, 'es'));
        expect(speech.spoken, isEmpty);
      }
    },
  );

  testWidgets(
    '*a (play-in-language): after a language change, the next reading chooses '
    'a voice for the new language',
    (tester) async {
      final speech = FakeSpeechService()..holdOpen = true;
      await _pumpButtons(tester, speech);
      await _listen(tester);
      final context = tester.element(find.byType(ListenButton));
      final preferences = context.read<Preferences>();

      // Another screen covers this one, as Settings does, and changes the
      // language there.
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      expect(speech.stopCount, greaterThan(0));
      await preferences.update(
        preferences.current.copyWith(language: AppLanguage.spanish),
      );
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      expect(speech.spoken.length, 1, reason: 'reading is not restarted');
      await _listen(tester);
      expect(speech.chooseVoiceCalls, ['en', 'es']);
      expect(speech.spoken.last.voice.languageCode, 'es');
    },
  );

  testWidgets('5a: engine fails to start: message, no controls, Listen again', (
    tester,
  ) async {
    final speech = FakeSpeechService()
      ..speakResults.add(SpeechResult.engineError);
    await _pumpButtons(tester, speech);
    await _listen(tester);

    expect(find.text('Reading could not start.'), findsOneWidget);
    expect(find.text('Replay'), findsNothing);
    expect(find.text('Reading aloud…'), findsNothing);

    await _listen(tester);
    expect(speech.chooseVoiceCalls.length, 2);
    expect(find.text('Replay'), findsOneWidget);
  });

  testWidgets(
    '5a (play-in-language): a vanished voice: "could not start", retry at 2',
    (tester) async {
      final speech = FakeSpeechService()
        ..speakResults.add(SpeechResult.noVoice);
      await _pumpButtons(tester, speech);
      await _listen(tester);

      expect(find.text('Reading could not start.'), findsOneWidget);
      expect(find.textContaining('voice for this language'), findsNothing);
      expect(find.text('Replay'), findsNothing);

      await _listen(tester);
      expect(speech.chooseVoiceCalls, ['en', 'en']);
      expect(find.text('Reading could not start.'), findsNothing);
    },
  );

  testWidgets('*d: Listen has a semantics label in both languages', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final (language, label) in [
      (AppLanguage.english, 'Listen'),
      (AppLanguage.spanish, 'Escuchar'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _pumpButtons(tester, FakeSpeechService(), language: language);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    handle.dispose();
  });

  testWidgets('one reader: reading on one control leaves the other alone', (
    tester,
  ) async {
    final speech = FakeSpeechService()..holdOpen = true;
    await _pumpButtons(tester, speech, texts: ['A.', 'B.']);
    await tester.tap(find.text('Listen').first);
    await tester.pumpAndSettle();

    expect(find.text('Reading aloud…'), findsOneWidget);
    expect(find.text('Listen'), findsOneWidget);
  });

  testWidgets('scrolling the button far off screen does not stop reading', (
    tester,
  ) async {
    final speech = FakeSpeechService()..holdOpen = true;
    await _pumpButtons(tester, speech, texts: List.filled(40, 'Text.'));
    await tester.tap(find.text('Listen').first);
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(speech.stopCount, 0);

    await tester.drag(find.byType(ListView), const Offset(0, 1500));
    await tester.pumpAndSettle();
    expect(find.text('Reading aloud…'), findsOneWidget);
  });

  testWidgets('messages and controls do not overflow at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final language in AppLanguage.values) {
      final speech = FakeSpeechService()..voiceResults.add(const NoVoice());
      await tester.pumpWidget(const SizedBox());
      await _pumpButtons(tester, speech, language: language, textScale: 3);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  group('*a: leaving the screen stops reading; returning shows Listen', () {
    late FakeSpeechService speech;

    Future<void> startReading(WidgetTester tester) async {
      speech = FakeSpeechService()..holdOpen = true;
      await _pumpToluca(tester, speech);
      await _listen(tester);
      expect(find.text('Reading aloud…'), findsOneWidget);
      speech.stopCount = 0;
    }

    Future<void> expectFreshAfterReturn(WidgetTester tester) async {
      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('Reading aloud…'), findsNothing);
      speech.spoken.clear();
      await _listen(tester);
      expect(speech.spoken.single.text, startsWith('The Toluca meteorite'));
    }

    testWidgets('Back', (tester) async {
      await startReading(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(speech.stopCount, greaterThan(0));

      await tester.tap(find.text('Toluca'));
      await tester.pumpAndSettle();
      await expectFreshAfterReturn(tester);
    });

    testWidgets('another screen pushed over it', (tester) async {
      await startReading(tester);
      await tester.tap(find.text('Similar Meteorites'));
      await tester.pumpAndSettle();
      expect(speech.stopCount, greaterThan(0));

      await tester.pageBack();
      await tester.pumpAndSettle();
      await expectFreshAfterReturn(tester);
    });

    testWidgets('switching to the Settings tab', (tester) async {
      await startReading(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(speech.stopCount, greaterThan(0));

      await tester.tap(find.text('Database'));
      await tester.pumpAndSettle();
      await expectFreshAfterReturn(tester);
    });

    testWidgets('after reading finished, the controls are gone on return', (
      tester,
    ) async {
      await startReading(tester);
      speech.complete();
      await tester.pumpAndSettle();
      expect(find.text('Replay'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Database'));
      await tester.pumpAndSettle();
      await expectFreshAfterReturn(tester);
    });
  });
}
