import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/speech/flutter_tts_speech_service.dart';
import 'package:monnig_gallery/speech/speech_service.dart';

/// Stands in for the native plugin, so no real engine is called
/// (architecture §8.2.10).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late Object? voices;
  late int setVoiceAnswer;
  late int speakAnswer;
  late FlutterTtsSpeechService service;

  const voice = Voice(name: 'us', locale: 'en-US');

  setUp(() {
    calls = [];
    voices = [
      {
        'name': 'us',
        'locale': 'en-US',
        'network_required': '0',
        'features': '',
      },
    ];
    setVoiceAnswer = 1;
    speakAnswer = 1;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'getVoices' => voices,
        'setVoice' => setVoiceAnswer,
        'speak' => speakAnswer,
        'getSpeechRateValidRange' => {
          'min': '0',
          'normal': '0.5',
          'max': '1.5',
          'platform': 'android',
        },
        _ => 1,
      };
    });
    service = FlutterTtsSpeechService();
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  /// Fires a callback as the native side would.
  Future<void> engineSays(String method, [Object? arguments]) =>
      messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, arguments)),
        (_) {},
      );

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('speed conversion', () {
    test('1.0 is the normal rate; 0.5 and 2.0 are half and double', () {
      expect(engineRate(1, min: 0, max: 1), 0.5);
      expect(engineRate(0.5, min: 0, max: 1), 0.25);
      expect(engineRate(2, min: 0, max: 1), 1);
    });

    test('a rate outside the engine range is clamped to it', () {
      expect(engineRate(2, min: 0.4, max: 0.6), 0.6);
      expect(engineRate(0.5, min: 0.4, max: 0.6), 0.4);
    });
  });

  group('chooseVoice', () {
    test('chooses from the engine voice list', () async {
      final result = await service.chooseVoice('en');
      expect((result as ChosenVoice).voice.name, 'us');
    });

    test('4a: skips voices not installed or needing the network', () async {
      voices = [
        {'name': 'a', 'locale': 'en-US', 'features': 'x\tnotInstalled'},
        {'name': 'b', 'locale': 'en-US', 'network_required': '1'},
      ];
      expect(await service.chooseVoice('en'), isA<NoVoice>());
    });

    test('an iOS entry with neither flag is usable', () {
      final parsed = voiceFromEngine({'name': 'Samantha', 'locale': 'en-US'})!;
      expect(parsed.installed, isNull);
      expect(parsed.needsNetwork, isNull);
    });

    test('skips iOS novelty voices and reads the quality', () async {
      voices = [
        {
          'name': 'Albert',
          'locale': 'en-US',
          'identifier': 'com.apple.speech.synthesis.voice.Albert',
        },
        {'name': 'Samantha', 'locale': 'en-US', 'quality': 'default'},
        {'name': 'Ava', 'locale': 'en-US', 'quality': 'premium'},
      ];
      final result = await service.chooseVoice('en');
      expect((result as ChosenVoice).voice.name, 'Ava');
      expect(result.voice.quality, 2);
    });

    test('3a: no list, or a failing engine, is an engine error', () async {
      voices = null;
      expect(await service.chooseVoice('en'), isA<VoiceEngineError>());
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'unreachable'),
      );
      expect(await service.chooseVoice('en'), isA<VoiceEngineError>());
    });
  });

  group('speakParagraph', () {
    test(
      'sets the voice and rate, speaks, and completes with the engine',
      () async {
        final done = service.speakParagraph('Hello.', voice: voice, speed: 1.5);
        await settle();
        expect(calls.map((c) => c.method), [
          'setVoice',
          'getSpeechRateValidRange',
          'setSpeechRate',
          'speak',
        ]);
        expect(calls[2].arguments, 0.75);

        await engineSays('speak.onStart');
        await engineSays('speak.onComplete');
        expect(await done, SpeechResult.completed);
      },
    );

    // The plugin only sends the audio category from a real iOS host, so a test
    // sees just the activation. The category itself needs a device run.
    test('on iOS, sets up the audio session before speaking', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final done = service.speakParagraph('A.', voice: voice, speed: 1);
      await settle();
      expect(calls.first.method, 'setSharedInstance');
      expect(calls.map((c) => c.method), contains('speak'));
      await service.stop();
      await done;
    });

    test('reports word progress', () async {
      final offsets = <int>[];
      final done = service.speakParagraph(
        'Hello there.',
        voice: voice,
        speed: 1,
        onProgress: offsets.add,
      );
      await settle();
      // Left over from an earlier paragraph: this one has not started.
      await engineSays('speak.onProgress', {
        'text': 'Earlier.',
        'start': '3',
        'end': '8',
        'word': 'lier',
      });
      await engineSays('speak.onStart', true);
      await engineSays('speak.onProgress', {
        'text': 'Hello there.',
        'start': '6',
        'end': '11',
        'word': 'there',
      });
      expect(offsets, [6]);
      await service.stop();
      await done;
    });

    test('5a: a refused start or an engine error is engineError', () async {
      speakAnswer = 0;
      expect(
        await service.speakParagraph('A.', voice: voice, speed: 1),
        SpeechResult.engineError,
      );

      speakAnswer = 1;
      final done = service.speakParagraph('B.', voice: voice, speed: 1);
      await settle();
      await engineSays('speak.onError', 'boom');
      expect(await done, SpeechResult.engineError);
    });

    test(
      'a voice the engine no longer has is noVoice, and nothing is spoken',
      () async {
        setVoiceAnswer = 0;
        expect(
          await service.speakParagraph('A.', voice: voice, speed: 1),
          SpeechResult.noVoice,
        );
        expect(calls.map((c) => c.method), isNot(contains('speak')));
      },
    );

    test(
      'stop cancels, and a late callback does not end the next paragraph',
      () async {
        final first = service.speakParagraph('One.', voice: voice, speed: 1);
        await settle();
        await service.stop();
        expect(await first, SpeechResult.cancelled);

        SpeechResult? second;
        unawaitedResult(
          service.speakParagraph('Two.', voice: voice, speed: 1),
          (r) => second = r,
        );
        await settle();
        await engineSays('speak.onCancel');
        await engineSays('speak.onComplete');
        await settle();
        expect(second, isNull);

        await engineSays('speak.onStart');
        await engineSays('speak.onComplete');
        await settle();
        expect(second, SpeechResult.completed);
      },
    );

    // UC-TTS-listen-to-content *c and UC-TTS-control-playback *c: Pause is
    // stop and Resume is speak, so these cover the controls too.
    test('*c: never reads or changes the volume', () async {
      await service.chooseVoice('en');
      final done = service.speakParagraph('A.', voice: voice, speed: 1);
      await settle();
      await service.stop();
      await done;
      expect(
        calls.where((c) => c.method.toLowerCase().contains('volume')),
        isEmpty,
      );
    });
  });
}

void unawaitedResult(
  Future<SpeechResult> future,
  void Function(SpeechResult) onResult,
) {
  future.then(onResult);
}
