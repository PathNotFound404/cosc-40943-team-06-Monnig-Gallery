import 'dart:async';

import 'package:flutter/foundation.dart';

/// A voice the device speech engine offers.
///
/// [installed] and [needsNetwork] are null when the engine does not say
/// (iOS reports neither); a null is treated as usable.
@immutable
class Voice {
  const Voice({
    required this.name,
    required this.locale,
    this.installed,
    this.needsNetwork,
    this.quality = 0,
  });

  final String name;

  /// A BCP 47 tag such as `en-US`; `en_US` is accepted too.
  final String locale;
  final bool? installed;
  final bool? needsNetwork;

  /// Higher sounds better. 0 is ordinary, or the engine does not say.
  final int quality;

  /// The language part of [locale], lower case (`en-US` gives `en`).
  String get languageCode => locale.split(RegExp('[-_]')).first.toLowerCase();

  @override
  bool operator ==(Object other) =>
      other is Voice &&
      other.name == name &&
      other.locale == locale &&
      other.installed == installed &&
      other.needsNetwork == needsNetwork &&
      other.quality == quality;

  @override
  int get hashCode =>
      Object.hash(name, locale, installed, needsNetwork, quality);

  @override
  String toString() => 'Voice($name, $locale)';
}

/// What [SpeechService.chooseVoice] found. Failures are typed results, never
/// exceptions (architecture §8.2.1).
sealed class VoiceResult {
  const VoiceResult();
}

/// A usable voice for the language (`UC-TTS-play-in-selected-language` step 5).
class ChosenVoice extends VoiceResult {
  const ChosenVoice(this.voice);
  final Voice voice;
}

/// The engine has no usable voice for the language (4a).
class NoVoice extends VoiceResult {
  const NoVoice();
}

/// The engine could not be reached or its voice list could not be read (3a).
class VoiceEngineError extends VoiceResult {
  const VoiceEngineError();
}

/// How one [SpeechService.speakParagraph] call ended.
enum SpeechResult { completed, cancelled, noVoice, engineError }

/// The only component that talks to the device speech engine
/// (architecture §5.2, Speech). Screens use it through a `ReadingSession`.
///
/// It is a thin engine wrapper and holds no reading state: one instance
/// serves every screen, so state lives in each screen's `ReadingSession`.
/// It never reads or changes the device volume (`UC-TTS-listen-to-content` *c).
abstract class SpeechService {
  /// Picks the voice to read [languageCode] with, from the engine's voice list.
  Future<VoiceResult> chooseVoice(String languageCode);

  /// Reads [text] with [voice] at [speed], a multiplier of normal speed
  /// (1.0 is normal, 2.0 twice as fast). Completes when the paragraph has
  /// been read, or when [stop] is called ([SpeechResult.cancelled]).
  /// [onProgress] receives the character offset of the word being read.
  Future<SpeechResult> speakParagraph(
    String text, {
    required Voice voice,
    required double speed,
    void Function(int offset)? onProgress,
  });

  /// Silences the engine. A pending [speakParagraph] completes with
  /// [SpeechResult.cancelled].
  Future<void> stop();
}

/// One [FakeSpeechService.speakParagraph] call, as a test sees it.
class SpokenParagraph {
  SpokenParagraph(this.text, this.voice, this.speed);
  final String text;
  final Voice voice;
  final double speed;
}

/// Pretends to be the engine: it makes no sound and records every call.
/// Used in tests so they never call the real engine (architecture §8.2.10).
///
/// A test scripts each answer: [voiceResults] for [chooseVoice] and
/// [speakResults] for [speakParagraph] (consumed in order; when empty the
/// default is a voice for the language and [SpeechResult.completed]). With
/// [holdOpen] a paragraph stays "being read" until the test calls [complete]
/// or the session calls [stop].
class FakeSpeechService implements SpeechService {
  final List<VoiceResult> voiceResults = [];
  final List<SpeechResult> speakResults = [];
  bool holdOpen = false;

  final List<String> chooseVoiceCalls = [];
  final List<SpokenParagraph> spoken = [];
  int stopCount = 0;

  Completer<SpeechResult>? _pending;
  void Function(int offset)? _onProgress;

  @override
  Future<VoiceResult> chooseVoice(String languageCode) async {
    chooseVoiceCalls.add(languageCode);
    if (voiceResults.isNotEmpty) return voiceResults.removeAt(0);
    return ChosenVoice(
      Voice(name: 'Fake $languageCode', locale: '$languageCode-US'),
    );
  }

  @override
  Future<SpeechResult> speakParagraph(
    String text, {
    required Voice voice,
    required double speed,
    void Function(int offset)? onProgress,
  }) {
    spoken.add(SpokenParagraph(text, voice, speed));
    _onProgress = onProgress;
    if (speakResults.isNotEmpty) {
      return Future.value(speakResults.removeAt(0));
    }
    if (!holdOpen) return Future.value(SpeechResult.completed);
    final pending = Completer<SpeechResult>();
    _pending = pending;
    return pending.future;
  }

  /// Ends the paragraph being held open, as the engine finishing it would.
  void complete([SpeechResult result = SpeechResult.completed]) {
    final pending = _pending;
    _pending = null;
    pending?.complete(result);
  }

  /// Reports that reading reached the word at [offset] of the last paragraph
  /// asked for, as the engine's progress events do.
  void progress(int offset) => _onProgress?.call(offset);

  @override
  Future<void> stop() async {
    stopCount++;
    complete(SpeechResult.cancelled);
  }
}
