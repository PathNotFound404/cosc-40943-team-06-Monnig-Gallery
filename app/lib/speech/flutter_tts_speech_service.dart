import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'speech_service.dart';
import 'voice_chooser.dart';

/// Converts a speed multiplier (1.0 is normal) to the plugin's speech rate,
/// where 0.5 is normal, clamped to the engine's valid range
/// (`UC-TTS-voice-speed` 6b, `OI-33`).
double engineRate(
  double multiplier, {
  required double min,
  required double max,
}) => (0.5 * multiplier).clamp(min, max).toDouble();

/// Reads one entry of the engine's voice list, or null if it has no name or
/// locale, or is one of iOS's novelty voices. Only Android says whether a voice
/// is installed or needs the network; only iOS identifies novelty voices and
/// names a quality as below (`OI-60`).
Voice? voiceFromEngine(Object? entry) {
  if (entry is! Map) return null;
  final name = entry['name'];
  final locale = entry['locale'];
  if (name is! String || locale is! String) return null;
  final identifier = entry['identifier'];
  if (identifier is String &&
      identifier.startsWith('com.apple.speech.synthesis.voice.')) {
    return null;
  }
  final features = entry['features'];
  final network = entry['network_required'];
  return Voice(
    name: name,
    locale: locale,
    installed: features is String
        ? !features.split('\t').contains('notInstalled')
        : null,
    needsNetwork: network == null ? null : network.toString() == '1',
    quality: switch (entry['quality']) {
      'premium' => 2,
      'enhanced' => 1,
      _ => 0,
    },
  );
}

/// The device's speech engine through `flutter_tts` (`KD-flutter-tts`,
/// `SI-device-speech`). The only file that imports the plugin. It never reads
/// or changes the device volume (`UC-TTS-listen-to-content` *c).
class FlutterTtsSpeechService implements SpeechService {
  FlutterTtsSpeechService({FlutterTts? tts}) : _tts = tts ?? FlutterTts() {
    _tts.setStartHandler(() => _current?.started = true);
    // A completion, cancel or progress event that arrives before the current
    // paragraph has started belongs to an earlier one, so it is ignored.
    _tts.setCompletionHandler(() => _endStarted(SpeechResult.completed));
    _tts.setCancelHandler(() => _endStarted(SpeechResult.cancelled));
    _tts.setErrorHandler((message) {
      debugPrint('Speech engine error: $message');
      final current = _current;
      if (current != null) _end(current, SpeechResult.engineError);
    });
    _tts.setProgressHandler((text, start, end, word) {
      final current = _current;
      if (current != null && current.started) current.onProgress?.call(start);
    });
  }

  final FlutterTts _tts;
  final VoiceChooser _chooser = const VoiceChooser();
  _Utterance? _current;

  @override
  Future<VoiceResult> chooseVoice(String languageCode) async {
    try {
      final listed = await _tts.getVoices;
      if (listed is! List) return const VoiceEngineError();
      final voice = _chooser.choose(
        listed.map(voiceFromEngine).nonNulls.toList(),
        languageCode,
      );
      return voice == null ? const NoVoice() : ChosenVoice(voice);
    } catch (e) {
      debugPrint('Speech engine voice list failed: $e');
      return const VoiceEngineError();
    }
  }

  @override
  Future<SpeechResult> speakParagraph(
    String text, {
    required Voice voice,
    required double speed,
    void Function(int offset)? onProgress,
  }) async {
    final previous = _current;
    if (previous != null) _end(previous, SpeechResult.cancelled);
    final utterance = _Utterance(onProgress);
    _current = utterance;
    // Each await is a chance for stop() to have ended this paragraph.
    bool left() => utterance.done.isCompleted;

    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // The playback category is heard with the silent switch on. It leaves
        // the volume alone.
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [],
          IosTextToSpeechAudioMode.spokenAudio,
        );
        await _tts.setSharedInstance(true);
        if (left()) return await utterance.done.future;
      }

      final selected = await _tts.setVoice({
        'name': voice.name,
        'locale': voice.locale,
      });
      if (!left() && selected != 1) _end(utterance, SpeechResult.noVoice);
      if (left()) return await utterance.done.future;

      final range = await _tts.getSpeechRateValidRange;
      if (left()) return await utterance.done.future;
      await _tts.setSpeechRate(
        engineRate(speed, min: range.min, max: range.max),
      );
      if (left()) return await utterance.done.future;

      final accepted = await _tts.speak(text);
      if (accepted != 1) _end(utterance, SpeechResult.engineError);
    } catch (e) {
      debugPrint('Speech engine failed: $e');
      _end(utterance, SpeechResult.engineError);
    }
    return await utterance.done.future;
  }

  @override
  Future<void> stop() async {
    final current = _current;
    if (current != null) _end(current, SpeechResult.cancelled);
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('Speech engine stop failed: $e');
    }
  }

  void _endStarted(SpeechResult result) {
    final current = _current;
    if (current != null && current.started) _end(current, result);
  }

  void _end(_Utterance utterance, SpeechResult result) {
    if (identical(_current, utterance)) _current = null;
    if (!utterance.done.isCompleted) utterance.done.complete(result);
  }
}

/// One paragraph the engine has been asked to read.
class _Utterance {
  _Utterance(this.onProgress);
  final void Function(int offset)? onProgress;
  final done = Completer<SpeechResult>();
  bool started = false;
}
