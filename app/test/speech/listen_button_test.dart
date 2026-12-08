import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/speech/interruption_listener.dart';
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
  AudioInterruptions? interruptions,
}) async {
  final preferences = await _preferences(language, speed: speed);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        Provider<SpeechService>.value(value: speech),
        Provider<AudioInterruptions>.value(
          value: interruptions ?? FakeAudioInterruptions(),
        ),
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
      favorites: Favorites(InMemoryFavoritesStore()),
      speech: speech,
      interruptions: FakeAudioInterruptions(),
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

  group('UC-TTS-control-playback', () {
    const three = 'First paragraph.\n\nSecond paragraph.\n\nThird.';

    Future<FakeSpeechService> startReading(
      WidgetTester tester, {
      AppLanguage language = AppLanguage.english,
      double speed = 1,
    }) async {
      final speech = FakeSpeechService()..holdOpen = true;
      await _pumpButtons(
        tester,
        speech,
        texts: [three],
        language: language,
        speed: speed,
      );
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      return speech;
    }

    Future<void> select(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    void expectOnlyReplay() {
      expect(find.text('Replay'), findsOneWidget);
      for (final label in ['Pause', 'Resume', 'Skip back', 'Skip forward']) {
        expect(find.text(label), findsNothing);
      }
    }

    testWidgets('1 to 4: Pause shows Resume, Resume reads the rest', (
      tester,
    ) async {
      final speech = await startReading(tester);
      expect(find.text('Resume'), findsNothing);
      speech.progress(6);

      await select(tester, 'Pause');
      expect(speech.stopCount, 1);
      expect(find.text('Resume'), findsOneWidget);
      expect(find.text('Pause'), findsNothing);
      expect(find.text('Reading aloud…'), findsNothing);

      await select(tester, 'Resume');
      expect(speech.spoken.last.text, 'paragraph.');
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Resume'), findsNothing);
    });

    testWidgets('5 to 8: the skips read a paragraph from its beginning', (
      tester,
    ) async {
      final speech = await startReading(tester, speed: 1.25);

      await select(tester, 'Skip forward');
      expect(speech.spoken.last.text, 'Second paragraph.');
      expect(speech.spoken.last.speed, 1.25);
      expect(speech.spoken.last.voice.languageCode, 'en');

      speech.progress(7);
      await select(tester, 'Skip back');
      expect(speech.spoken.last.text, 'First paragraph.');
      expect(find.text('Pause'), findsOneWidget);
    });

    testWidgets('9 to 11, 11a: Replay, read to the end, only Replay', (
      tester,
    ) async {
      final speech = await startReading(tester);
      await select(tester, 'Skip forward');
      await select(tester, 'Replay');
      expect(speech.spoken.last.text, 'First paragraph.');

      for (var i = 0; i < 3; i++) {
        speech.complete();
        await tester.pumpAndSettle();
      }
      expect(speech.spoken.last.text, 'Third.');
      expectOnlyReplay();
    });

    testWidgets('5a: a skip while paused speaks nothing, Resume stays', (
      tester,
    ) async {
      final speech = await startReading(tester);
      await select(tester, 'Pause');
      await select(tester, 'Skip forward');

      expect(speech.spoken.length, 1);
      expect(find.text('Resume'), findsOneWidget);
      await select(tester, 'Resume');
      expect(speech.spoken.last.text, 'Second paragraph.');
    });

    testWidgets('5b: Skip forward on the last paragraph while paused', (
      tester,
    ) async {
      final speech = await startReading(tester);
      await select(tester, 'Pause');
      for (var i = 0; i < 3; i++) {
        await select(tester, 'Skip forward');
      }
      expectOnlyReplay();

      await select(tester, 'Replay');
      expect(speech.spoken.last.text, 'First paragraph.');
    });

    testWidgets('6a: Skip forward on the last paragraph while reading', (
      tester,
    ) async {
      final speech = await startReading(tester);
      for (var i = 0; i < 3; i++) {
        await select(tester, 'Skip forward');
      }
      expect(speech.spoken.length, 3);
      expectOnlyReplay();
      expect(find.text('Reading could not continue.'), findsNothing);
    });

    testWidgets('8a: Skip back on the first paragraph restarts it', (
      tester,
    ) async {
      final speech = await startReading(tester);
      speech.progress(6);
      await select(tester, 'Skip back');
      expect(speech.spoken.map((s) => s.text), [
        'First paragraph.',
        'First paragraph.',
      ]);
    });

    testWidgets('9a: Replay works from paused and from finished', (
      tester,
    ) async {
      final speech = await startReading(tester);
      await select(tester, 'Skip forward');
      await select(tester, 'Pause');
      await select(tester, 'Replay');
      expect(speech.spoken.last.text, 'First paragraph.');
      expect(find.text('Pause'), findsOneWidget);

      for (var i = 0; i < 3; i++) {
        speech.complete();
        await tester.pumpAndSettle();
      }
      await select(tester, 'Replay');
      expect(speech.spoken.last.text, 'First paragraph.');
      expect(find.text('Pause'), findsOneWidget);
    });

    for (final (name, arrange)
        in <(String, Future<void> Function(WidgetTester, FakeSpeechService))>[
          (
            'Resume',
            (tester, speech) async {
              await select(tester, 'Pause');
              speech.speakResults.add(SpeechResult.engineError);
              await select(tester, 'Resume');
            },
          ),
          (
            'a skip',
            (tester, speech) async {
              speech.speakResults.add(SpeechResult.noVoice);
              await select(tester, 'Skip forward');
            },
          ),
          (
            'Replay',
            (tester, speech) async {
              speech.speakResults.add(SpeechResult.engineError);
              await select(tester, 'Replay');
            },
          ),
          (
            'the automatic advance',
            (tester, speech) async {
              speech.speakResults.add(SpeechResult.engineError);
              speech.complete();
              await tester.pumpAndSettle();
            },
          ),
        ]) {
      testWidgets('*d: a failure on $name shows the message and Replay', (
        tester,
      ) async {
        final speech = await startReading(tester);
        await arrange(tester, speech);

        expect(find.text('Reading could not continue.'), findsOneWidget);
        expectOnlyReplay();
        expect(
          speech.spoken.every((s) => s.voice.languageCode == 'en'),
          isTrue,
        );

        await select(tester, 'Replay');
        expect(speech.spoken.last.text, 'First paragraph.');
        expect(find.text('Reading could not continue.'), findsNothing);
        expect(find.text('Pause'), findsOneWidget);
      });
    }

    testWidgets(
      'controls are labeled for the screen reader in both languages',
      (tester) async {
        final handle = tester.ensureSemantics();
        for (final (language, labels, resume) in [
          (
            AppLanguage.english,
            ['Pause', 'Skip back', 'Skip forward', 'Replay'],
            'Resume',
          ),
          (
            AppLanguage.spanish,
            ['Pausar', 'Retroceder', 'Avanzar', 'Repetir'],
            'Reanudar',
          ),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await startReading(tester, language: language);
          for (final label in labels) {
            expect(find.bySemanticsLabel(label), findsOneWidget);
          }
          await select(tester, labels.first);
          expect(find.bySemanticsLabel(resume), findsOneWidget);
        }
        handle.dispose();
      },
    );

    testWidgets('controls do not overflow at any text size', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // Each text size setting, and a large device text scale on top.
      final scales = [for (final size in TextSize.values) size.scale, 3.0];
      for (final language in AppLanguage.values) {
        for (final scale in scales) {
          final speech = FakeSpeechService()..holdOpen = true;
          await tester.pumpWidget(const SizedBox());
          await _pumpButtons(
            tester,
            speech,
            language: language,
            textScale: scale,
          );
          await tester.tap(find.byType(FilledButton));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.byType(FilledButton)); // Pause
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });
  });

  group('UC-TTS-control-playback *b: interruptions', () {
    late FakeSpeechService speech;
    late FakeAudioInterruptions audio;

    Future<void> startReading(WidgetTester tester) async {
      speech = FakeSpeechService()..holdOpen = true;
      audio = FakeAudioInterruptions();
      await _pumpButtons(tester, speech, interruptions: audio);
      await _listen(tester);
    }

    Future<void> lifecycle(
      WidgetTester tester,
      List<AppLifecycleState> states,
    ) async {
      for (final state in states) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
    }

    const toBackground = [AppLifecycleState.inactive, AppLifecycleState.hidden];
    const toForeground = [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ];

    void expectPaused() {
      expect(find.text('Resume'), findsOneWidget);
      expect(find.text('Pause'), findsNothing);
      expect(speech.stopCount, 1);
      expect(speech.spoken.length, 1, reason: 'never resumes by itself (*b2)');
    }

    testWidgets('backgrounding or screen lock pauses, and stays paused', (
      tester,
    ) async {
      await startReading(tester);
      await lifecycle(tester, [...toBackground, AppLifecycleState.paused]);
      await lifecycle(tester, [AppLifecycleState.hidden, ...toForeground]);
      expectPaused();

      await tester.tap(find.text('Resume')); // *b3
      await tester.pumpAndSettle();
      expect(speech.spoken.length, 2);
    });

    testWidgets('a call, other audio or unplugged headphones pause', (
      tester,
    ) async {
      await startReading(tester);
      audio.interrupt();
      await tester.pumpAndSettle();
      expectPaused();
    });

    testWidgets('refused audio, as during a call, leaves reading paused', (
      tester,
    ) async {
      speech = FakeSpeechService()..holdOpen = true;
      audio = FakeAudioInterruptions()..refuse = true;
      await _pumpButtons(tester, speech, interruptions: audio);
      await _listen(tester);
      expectPaused();

      await tester.tap(find.text('Resume')); // still on the call
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);

      audio.refuse = false;
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(find.text('Pause'), findsOneWidget);
    });

    testWidgets('inactive alone (notification shade) is not an interruption', (
      tester,
    ) async {
      await startReading(tester);
      await lifecycle(tester, [AppLifecycleState.inactive]);
      await lifecycle(tester, [AppLifecycleState.resumed]);
      expect(find.text('Pause'), findsOneWidget);
      expect(speech.stopCount, 0);
    });

    testWidgets('after reading finished, an interruption changes nothing', (
      tester,
    ) async {
      await startReading(tester);
      speech.complete();
      await tester.pumpAndSettle();
      speech.complete();
      await tester.pumpAndSettle();

      audio.interrupt();
      await tester.pumpAndSettle();
      expect(find.text('Replay'), findsOneWidget);
      expect(find.text('Resume'), findsNothing);
    });

    testWidgets('the device audio is held only while reading', (tester) async {
      await startReading(tester);
      expect(audio.activeCalls, [true]);
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(audio.activeCalls, [true, false, true]);

      // Leaving the screen gives it up.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(audio.activeCalls, [true, false, true, false]);
    });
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

    testWidgets('while paused, the controls are gone on return', (
      tester,
    ) async {
      await startReading(tester);
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Database'));
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsNothing);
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
