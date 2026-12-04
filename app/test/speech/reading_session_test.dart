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

  test('one reader: stopping a session that is not reading leaves the engine alone', () async {
    await session.stop();
    await session.start('One.');
    await session.stop(); // finished, so nothing is playing
    expect(speech.stopCount, 0);
  });
}
