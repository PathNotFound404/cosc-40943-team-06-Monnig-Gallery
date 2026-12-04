import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/speech/voice_chooser.dart';

void main() {
  const chooser = VoiceChooser();

  // UC-TTS-play-in-selected-language 4b
  group('4b: which voice wins', () {
    test('prefers the preferred locale, else the first one returned', () {
      const first = Voice(name: 'gb', locale: 'en-GB');
      const us = Voice(name: 'us', locale: 'en-US');
      expect(chooser.choose([first, us], 'en'), us);
      expect(
        chooser.choose([first, const Voice(name: 'au', locale: 'en-AU')], 'en'),
        first,
      );
    });

    test('the best quality wins, but not over the preferred locale', () {
      const plain = Voice(name: 'a', locale: 'en-US');
      const better = Voice(name: 'b', locale: 'en-US', quality: 1);
      const british = Voice(name: 'c', locale: 'en-GB', quality: 2);
      expect(chooser.choose([plain, british, better], 'en'), better);
    });

    test('accepts an underscore locale', () {
      const us = Voice(name: 'us', locale: 'es_US');
      expect(
        chooser.choose([const Voice(name: 'mx', locale: 'es_MX'), us], 'es'),
        us,
      );
    });

    test('never chooses a voice of another language', () {
      const spanish = Voice(name: 'es', locale: 'es-ES');
      expect(chooser.choose([spanish], 'en'), isNull);
    });

    test('never chooses a voice not installed or needing the network', () {
      const notInstalled = Voice(name: 'a', locale: 'en-US', installed: false);
      const network = Voice(name: 'b', locale: 'en-US', needsNetwork: true);
      const ok = Voice(
        name: 'c',
        locale: 'en-GB',
        installed: true,
        needsNetwork: false,
      );
      expect(chooser.choose([notInstalled, network], 'en'), isNull);
      expect(chooser.choose([notInstalled, network, ok], 'en'), ok);
    });

    test('an empty list gives no voice', () {
      expect(chooser.choose(const [], 'es'), isNull);
    });
  });

  // 4c
  test('4c: a lone regional variant is chosen for Spanish', () {
    const spain = Voice(name: 'es', locale: 'es-ES');
    expect(chooser.choose([spain], 'es'), spain);
  });
}
