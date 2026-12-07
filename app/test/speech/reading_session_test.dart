import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/speech/reading_session.dart';
import 'package:monnig_gallery/speech/speech_service.dart';

void main() {
  late FakeSpeechService speech;
  late VisitorPreferences prefs;
  late ReadingSession session;

  setUp(() {
    speech = FakeSpeechService();
    prefs = const VisitorPreferences();
    session = ReadingSession(speech, preferences: () => prefs);
  });

  // UC-TTS-listen-to-content 3a
  group('splitParagraphs (3a)', () {
    test('text with no blank line is one paragraph', () {
      expect(splitParagraphs('One line.\nStill the same paragraph.'), [
        'One line.\nStill the same paragraph.',
      ]);
    });

    test('blank lines split and empty paragraphs are dropped', () {
      expect(splitParagraphs('A.\n\nB.\n  \n\n\nC.\n\n'), ['A.', 'B.', 'C.']);
      expect(splitParagraphs('A.\r\n\r\nB.'), ['A.', 'B.']);
      expect(splitParagraphs('  \n\n '), isEmpty);
    });
  });

  group('main flow', () {
    test(
      'reads each paragraph in order, with the chosen voice and speed',
      () async {
        prefs = const VisitorPreferences(voiceSpeed: 1.25);
        await session.start('One.\n\nTwo.\n\nThree.');

        expect(speech.chooseVoiceCalls, ['en']);
        expect(speech.spoken.map((s) => s.text), ['One.', 'Two.', 'Three.']);
        expect(speech.spoken.every((s) => s.speed == 1.25), isTrue);
        expect(
          speech.spoken.every((s) => s.voice.languageCode == 'en'),
          isTrue,
        );
        expect(session.playbackState, PlaybackState.finished);
        expect(session.failure, isNull);
      },
    );

    test(
      'is reading, at paragraph 0, while the first paragraph is spoken',
      () async {
        speech.holdOpen = true;
        final done = session.start('One.\n\nTwo.');
        await Future<void>.delayed(Duration.zero);

        expect(session.playbackState, PlaybackState.reading);
        expect(session.currentParagraph, 0);
        expect(session.paragraphs, ['One.', 'Two.']);

        speech.complete();
        await Future<void>.delayed(Duration.zero);
        expect(session.currentParagraph, 1);

        speech.complete();
        await done;
        expect(session.playbackState, PlaybackState.finished);
      },
    );

    test('Replay (7a) reads again from paragraph 0', () async {
      await session.start('One.\n\nTwo.');
      speech.spoken.clear();
      await session.replay();

      expect(speech.spoken.map((s) => s.text), ['One.', 'Two.']);
      expect(session.playbackState, PlaybackState.finished);
    });

    test('uses the selected language (Spanish)', () async {
      prefs = const VisitorPreferences(language: AppLanguage.spanish);
      await session.start('Hola.');
      expect(speech.chooseVoiceCalls, ['es']);
      expect(speech.spoken.single.voice.languageCode, 'es');
    });
  });

  group('extensions', () {
    test('2a: no translation speaks nothing, asks for no voice', () async {
      await session.start(null);
      expect(session.failure, ReadingFailure.notTranslated);
      expect(session.playbackState, PlaybackState.idle);
      expect(speech.spoken, isEmpty);
      expect(speech.chooseVoiceCalls, isEmpty);
    });

    test('3a (play-in-language): engine error choosing a voice', () async {
      speech.voiceResults.add(const VoiceEngineError());
      await session.start('Text.');
      expect(session.failure, ReadingFailure.engineError);
      expect(session.playbackState, PlaybackState.idle);
      expect(speech.spoken, isEmpty);
    });

    test('4a: no voice speaks nothing, never in another language', () async {
      speech.voiceResults.add(const NoVoice());
      await session.start('Text.');
      expect(session.failure, ReadingFailure.noVoice);
      expect(session.playbackState, PlaybackState.idle);
      expect(speech.spoken, isEmpty);
      expect(speech.chooseVoiceCalls, ['en']);
    });

    test(
      '5a: failing to start leaves Listen, and starting again restarts at 2',
      () async {
        speech.speakResults.add(SpeechResult.engineError);
        await session.start('One.\n\nTwo.');
        expect(session.failure, ReadingFailure.engineError);
        expect(session.playbackState, PlaybackState.idle);

        await session.start('One.\n\nTwo.');
        expect(session.failure, isNull);
        expect(session.playbackState, PlaybackState.finished);
        expect(speech.chooseVoiceCalls, ['en', 'en']);
      },
    );

    test('5a: a voice that fails to start is also "could not start"', () async {
      speech.speakResults.add(SpeechResult.noVoice);
      await session.start('One.');
      expect(session.playbackState, PlaybackState.idle);
      expect(session.failure, ReadingFailure.engineError);
    });

    test('*a: stop silences the engine and forgets the reading', () async {
      speech.holdOpen = true;
      final done = session.start('One.\n\nTwo.');
      await Future<void>.delayed(Duration.zero);
      await session.stop();
      await done;

      expect(speech.stopCount, 1);
      expect(session.playbackState, PlaybackState.idle);
      expect(session.paragraphs, isEmpty);
      expect(session.currentParagraph, 0);
      expect(
        speech.spoken.length,
        1,
        reason: 'the cancelled paragraph must not advance',
      );
    });

    test('*a: after stopping, starting begins at paragraph 0 and chooses the voice again', () async {
      await session.start('One.\n\nTwo.');
      await session.stop();
      speech.spoken.clear();
      await session.start('One.\n\nTwo.');
      expect(speech.spoken.first.text, 'One.');
      expect(speech.chooseVoiceCalls.length, 2);
    });

    test(
      '*d: a failure after reading began finishes with the failure and Replay',
      () async {
        speech.speakResults.addAll([
          SpeechResult.completed,
          SpeechResult.engineError,
        ]);
        await session.start('One.\n\nTwo.\n\nThree.');
        expect(session.playbackState, PlaybackState.finished);
        expect(session.failure, ReadingFailure.engineError);
        expect(speech.spoken.length, 2);

        await session.replay();
        expect(session.failure, isNull);
        expect(speech.spoken.map((s) => s.text).skip(2), [
          'One.',
          'Two.',
          'Three.',
        ]);
      },
    );
  });

  // UC-TTS-listen-to-content *d
  test('*d: Replay chooses the voice again after a failure', () async {
    speech.speakResults.addAll([SpeechResult.completed, SpeechResult.noVoice]);
    await session.start('One.\n\nTwo.');
    expect(session.failure, ReadingFailure.noVoice);

    await session.replay();
    expect(speech.chooseVoiceCalls, ['en', 'en']);
    expect(session.failure, isNull);
  });

  test('*d: a cancel the session did not ask for ends with Replay', () async {
    speech.holdOpen = true;
    final done = session.start('One.\n\nTwo.');
    await Future<void>.delayed(Duration.zero);

    speech.complete(SpeechResult.cancelled);
    await done;

    expect(session.playbackState, PlaybackState.finished);
    expect(session.failure, ReadingFailure.engineError);
    expect(speech.spoken.length, 1);
  });

  // UC-TTS-play-in-selected-language POST-2
  test('a voice for another language is never spoken with: the session re-chooses first', () async {
    speech.holdOpen = true;
    final done = session.start('One.\n\nTwo.');
    await Future<void>.delayed(Duration.zero);
    expect(speech.spoken.single.voice.languageCode, 'en');

    prefs = const VisitorPreferences(language: AppLanguage.spanish);
    speech.complete();
    await Future<void>.delayed(Duration.zero);
    speech.complete();
    await done;

    expect(speech.chooseVoiceCalls, ['en', 'es']);
    expect(speech.spoken.last.voice.languageCode, 'es');
  });

  group('UC-TTS-control-playback', () {
    const text = 'First paragraph.\n\nSecond paragraph.\n\nThird.';

    Future<void> settle() => Future<void>.delayed(Duration.zero);

    /// Starts reading [text] and leaves paragraph 0 being read.
    Future<void> startReading() async {
      speech.holdOpen = true;
      unawaited(session.start(text));
      await settle();
    }

    test('1 to 4: Pause silences the engine, Resume reads the rest', () async {
      await startReading();
      speech.progress(6);
      await session.pause();

      expect(session.playbackState, PlaybackState.paused);
      expect(session.pausedAt, 6);
      expect(speech.stopCount, 1);
      expect(speech.spoken.length, 1);

      unawaited(session.resume());
      await settle();
      expect(session.playbackState, PlaybackState.reading);
      expect(session.pausedAt, isNull);
      expect(speech.spoken.last.text, 'paragraph.');
    });

    test('pause position: offsets add up over a second pause', () async {
      await startReading();
      speech.progress(6);
      await session.pause();
      unawaited(session.resume());
      await settle();
      speech.progress(4);
      await session.pause();

      expect(session.pausedAt, 10);
      unawaited(session.resume());
      await settle();
      expect(speech.spoken.last.text, 'graph.');

      // The next paragraph is read whole.
      speech.complete();
      await settle();
      expect(speech.spoken.last.text, 'Second paragraph.');
    });

    test('pause position: with no progress, Resume restarts (OI-22)', () async {
      await startReading();
      await session.pause();
      expect(session.pausedAt, 0);

      unawaited(session.resume());
      await settle();
      expect(speech.spoken.last.text, 'First paragraph.');
    });

    test('pause position: a skip or Replay clears pausedAt', () async {
      await startReading();
      speech.progress(6);
      await session.pause();
      await session.skipForward();
      expect(session.pausedAt, isNull);

      unawaited(session.resume());
      await settle();
      speech.progress(7);
      await session.pause();
      unawaited(session.replay());
      await settle();
      expect(session.pausedAt, isNull);
      expect(speech.spoken.last.text, 'First paragraph.');
    });

    test('5 to 8: Skip forward and back start a paragraph', () async {
      await startReading();
      unawaited(session.skipForward());
      await settle();
      expect(session.currentParagraph, 1);
      expect(speech.spoken.last.text, 'Second paragraph.');

      speech.progress(7);
      unawaited(session.skipBack());
      await settle();
      expect(session.currentParagraph, 0);
      expect(speech.spoken.last.text, 'First paragraph.');
      expect(session.playbackState, PlaybackState.reading);
    });

    test('stale result: Skip forward advances exactly once', () async {
      await startReading();
      unawaited(session.skipForward()); // cancels paragraph 0
      await settle();

      expect(session.currentParagraph, 1);
      expect(speech.spoken.length, 2);
      expect(session.playbackState, PlaybackState.reading);
      expect(session.failure, isNull);
    });

    test('two quick skips move two paragraphs and speak once more', () async {
      await startReading();
      unawaited(session.skipForward());
      unawaited(session.skipForward());
      await settle();

      expect(session.currentParagraph, 2);
      expect(speech.spoken.map((s) => s.text), ['First paragraph.', 'Third.']);
    });

    test('5a: a skip while paused speaks nothing and stays paused', () async {
      await startReading();
      await session.pause();
      await session.skipForward();

      expect(session.playbackState, PlaybackState.paused);
      expect(session.currentParagraph, 1);
      expect(speech.spoken.length, 1);

      unawaited(session.resume());
      await settle();
      expect(speech.spoken.last.text, 'Second paragraph.');
    });

    test('5b: Skip forward while paused on the last paragraph', () async {
      await startReading();
      await session.pause();
      await session.skipForward();
      await session.skipForward();
      await session.skipForward();

      expect(session.playbackState, PlaybackState.finished);
      expect(speech.spoken.length, 1);
      unawaited(session.replay());
      await settle();
      expect(speech.spoken.last.text, 'First paragraph.');
    });

    test('6a: Skip forward on the last paragraph while reading', () async {
      await startReading();
      unawaited(session.skipForward());
      unawaited(session.skipForward());
      await settle();
      final stops = speech.stopCount;
      await session.skipForward();
      await settle();

      expect(session.playbackState, PlaybackState.finished);
      expect(session.failure, isNull);
      expect(speech.stopCount, stops + 1);
    });

    test('8a: Skip back on the first paragraph restarts it', () async {
      await startReading();
      unawaited(session.skipBack());
      await settle();
      expect(session.currentParagraph, 0);
      expect(speech.spoken.map((s) => s.text), [
        'First paragraph.',
        'First paragraph.',
      ]);

      speech.progress(6);
      await session.pause();
      await session.skipBack();
      expect(session.playbackState, PlaybackState.paused);
      expect(session.pausedAt, isNull);
    });

    test('9 to 11, 11a: Replay, read to the end, no more skips', () async {
      await session.start(text);
      expect(session.playbackState, PlaybackState.finished);
      speech.spoken.clear();

      await session.pause();
      await session.resume();
      await session.skipForward();
      await session.skipBack();
      expect(session.playbackState, PlaybackState.finished);
      expect(speech.spoken, isEmpty);

      await session.replay(); // 9a, from finished
      expect(speech.spoken.length, 3);
      expect(session.playbackState, PlaybackState.finished);
    });

    test('controls do nothing before reading starts', () async {
      await session.pause();
      await session.resume();
      await session.skipForward();
      await session.skipBack();
      await session.replay();
      expect(session.playbackState, PlaybackState.idle);
      expect(speech.spoken, isEmpty);
      expect(speech.stopCount, 0);
    });

    test('*a: leaving while paused forgets the position', () async {
      await startReading();
      speech.progress(6);
      await session.pause();
      await session.stop();

      expect(session.playbackState, PlaybackState.idle);
      expect(session.pausedAt, isNull);
      expect(session.paragraphs, isEmpty);
    });

    test('*b: an interrupt while starting leaves reading paused', () async {
      final starting = session.start('One.\n\nTwo.');
      await session.interrupt(); // the voice is still being chosen
      await starting;

      expect(session.playbackState, PlaybackState.paused);
      expect(speech.spoken, isEmpty);

      await session.resume();
      expect(speech.spoken.map((s) => s.text), ['One.', 'Two.']);
    });

    test('*d: a failure part way through the first paragraph keeps '
        'Replay', () async {
      speech.holdOpen = true;
      final done = session.start('One two three.');
      await Future<void>.delayed(Duration.zero);
      speech.progress(4);
      speech.complete(SpeechResult.engineError);
      await done;

      expect(session.playbackState, PlaybackState.finished);
      expect(session.failure, ReadingFailure.engineError);
      expect(session.paragraphs, ['One two three.']);
    });

    test('*b: interrupt pauses while reading, and only then', () async {
      await session.interrupt();
      expect(session.playbackState, PlaybackState.idle);

      await startReading();
      speech.progress(6);
      await session.interrupt();
      expect(session.playbackState, PlaybackState.paused);
      expect(session.pausedAt, 6);

      await session.interrupt(); // again while paused: no change
      await settle();
      expect(session.playbackState, PlaybackState.paused);
      expect(session.pausedAt, 6);
      expect(speech.spoken.length, 1, reason: 'never resumes by itself');

      await session.skipForward();
      await session.skipForward();
      await session.skipForward();
      await session.interrupt();
      expect(session.playbackState, PlaybackState.finished);
    });

    for (final (name, control) in <(String, Future<void> Function())>[
      ('Resume', () => session.resume()),
      ('Skip forward', () => session.skipForward()),
      ('Skip back', () => session.skipBack()),
      ('Replay', () => session.replay()),
    ]) {
      test('*d: an engine error on $name finishes with the failure', () async {
        await startReading();
        // A paused skip speaks nothing, so only Resume and Replay start
        // from paused.
        if (name == 'Resume') await session.pause();
        speech.speakResults.add(SpeechResult.engineError);
        await control();

        expect(session.playbackState, PlaybackState.finished);
        expect(session.failure, ReadingFailure.engineError);

        // *d3: Replay with a working engine reads from paragraph 0.
        speech.holdOpen = false;
        speech.spoken.clear();
        await session.replay();
        expect(session.failure, isNull);
        expect(speech.spoken.first.text, 'First paragraph.');
      });
    }

    test('*d: the voice being gone on a skip reads nothing else', () async {
      await startReading();
      prefs = const VisitorPreferences(language: AppLanguage.spanish);
      speech.voiceResults.add(const NoVoice());
      await session.skipForward();

      expect(session.playbackState, PlaybackState.finished);
      expect(session.failure, ReadingFailure.noVoice);
      expect(speech.spoken.length, 1);
    });

    test('other settings: a new speed and language apply on a skip', () async {
      await startReading();
      prefs = const VisitorPreferences(
        language: AppLanguage.spanish,
        voiceSpeed: 1.5,
      );
      unawaited(session.skipForward());
      await settle();
      expect(speech.spoken.last.speed, 1.5);
      expect(speech.spoken.last.voice.languageCode, 'es');

      prefs = const VisitorPreferences(voiceSpeed: 0.75);
      unawaited(session.replay());
      await settle();
      expect(speech.spoken.last.speed, 0.75);
      expect(speech.spoken.last.voice.languageCode, 'en');
    });
  });

  test('one reader: stopping a session that is not reading leaves the engine alone', () async {
    await session.stop();
    await session.start('One.');
    await session.stop(); // finished, so nothing is playing
    expect(speech.stopCount, 0);
  });
}
