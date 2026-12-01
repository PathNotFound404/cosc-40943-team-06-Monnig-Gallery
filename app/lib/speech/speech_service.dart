import 'package:flutter/foundation.dart';

/// Where reading aloud is (`UC-TTS-control-playback`, `playbackState`).
/// [idle] means nothing has been read on this screen yet.
enum PlaybackState { idle, reading, paused, finished }

/// The only component that talks to the device speech engine
/// (architecture §5.2, Speech). Screens use it through [ListenButton].
///
/// The real implementation will wrap `flutter_tts` (`KD-flutter-tts`).
abstract class SpeechService extends ChangeNotifier {
  PlaybackState get state;

  /// Starts reading [text] aloud in [languageCode] at [speed]
  /// (one of `voiceSpeeds`).
  Future<void> speak(
    String text, {
    required String languageCode,
    required double speed,
  });

  Future<void> pause();
  Future<void> resume();

  /// Stops reading and returns to [PlaybackState.idle]. Called when the
  /// visitor leaves the screen (`FR-TTS-stop-on-leave`).
  Future<void> stop();
}

/// Pretends to read aloud: it records what it was asked to say and moves
/// between states, but makes no sound. Used until `flutter_tts` is wired in,
/// and in tests so they never call the real engine (architecture §8.2.10).
class FakeSpeechService extends SpeechService {
  PlaybackState _state = PlaybackState.idle;

  /// The last text passed to [speak], for tests and debugging.
  String? lastText;
  String? lastLanguageCode;
  double? lastSpeed;

  @override
  PlaybackState get state => _state;

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    required double speed,
  }) async {
    lastText = text;
    lastLanguageCode = languageCode;
    lastSpeed = speed;
    debugPrint('FakeSpeechService: [$languageCode @ ${speed}x] $text');
    _setState(PlaybackState.reading);
  }

  @override
  Future<void> pause() async {
    if (_state == PlaybackState.reading) _setState(PlaybackState.paused);
  }

  @override
  Future<void> resume() async {
    if (_state == PlaybackState.paused) _setState(PlaybackState.reading);
  }

  @override
  Future<void> stop() async => _setState(PlaybackState.idle);

  /// Simulates the engine reaching the end of the text.
  void finish() => _setState(PlaybackState.finished);

  void _setState(PlaybackState next) {
    if (next == _state) return;
    _state = next;
    notifyListeners();
  }
}
