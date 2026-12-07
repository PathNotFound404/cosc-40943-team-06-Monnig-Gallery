import 'package:flutter/foundation.dart';

import '../preferences/preferences.dart';
import 'speech_service.dart';

/// Where reading aloud is (`playbackState` in `UC-TTS-listen-to-content`).
/// [idle] means nothing is being read on this screen.
enum PlaybackState { idle, reading, paused, finished }

/// Why reading did not happen or did not finish. The screen shows a message
/// in the selected language for each (architecture §8.2.1).
enum ReadingFailure {
  /// 2a: no description in the selected language.
  notTranslated,

  /// 4a: the engine has no voice for the selected language.
  noVoice,

  /// 3a of play-in-language, 5a, `*d`: the engine failed.
  engineError,
}

/// Splits [text] into paragraphs at blank lines (step 3, `OI-21`). Text with
/// no blank line is one paragraph (3a); empty paragraphs are dropped.
List<String> splitParagraphs(String text) => text
    .split(RegExp(r'\r?\n[ \t]*\r?\n'))
    .map((p) => p.trim())
    .where((p) => p.isNotEmpty)
    .toList();

/// One reading, for one screen (`UC-TTS-listen-to-content`), and the controls
/// over it (`UC-TTS-control-playback`). Held in memory
/// only and dropped when the screen is left (POST-2). One shared
/// [SpeechService] serves every screen, so the reading state lives here.
class ReadingSession extends ChangeNotifier {
  /// [preferences] is read at the start of each paragraph, so the language
  /// and speed in effect then are the ones used.
  ReadingSession(this._speech, {required this._preferences});

  final SpeechService _speech;
  final VisitorPreferences Function() _preferences;

  List<String> _paragraphs = const [];
  Voice? _voice;
  int _currentParagraph = 0;

  /// The offset in the current paragraph of the last word the engine reached.
  int _position = 0;
  int? _pausedAt;
  PlaybackState _state = PlaybackState.idle;
  ReadingFailure? _failure;

  /// Tags each reading so a result from one the session has left is ignored.
  int _run = 0;

  /// True from the moment a reading starts until it ends, so that only a
  /// session that is using the shared engine ever silences it.
  bool _busy = false;
  bool _disposed = false;

  List<String> get paragraphs => _paragraphs;
  int get currentParagraph => _currentParagraph;

  /// While paused, the character offset in the current paragraph that Resume
  /// reads from. Null after a skip or Replay, which start at the beginning.
  int? get pausedAt => _pausedAt;
  PlaybackState get playbackState => _state;

  /// The reason reading did not start or did not finish, if any. Shown with
  /// Listen (reading never started) or with Replay (it stopped part way).
  ReadingFailure? get failure => _failure;

  /// Starts reading [text], the description in the selected language, or null
  /// if it has no translation (steps 2 to 6). Only called while idle (PRE-3).
  Future<void> start(String? text) async {
    final run = ++_run;
    _failure = null;
    _paragraphs = const [];
    _voice = null;
    _currentParagraph = 0;
    _position = 0;
    _pausedAt = null;

    final paragraphs = text == null ? const <String>[] : splitParagraphs(text);
    if (paragraphs.isEmpty) {
      _fail(ReadingFailure.notTranslated);
      return;
    }
    _paragraphs = paragraphs;
    _busy = true;

    final chosen = await _chooseVoice();
    if (run != _run) return;
    switch (chosen) {
      case ChosenVoice(:final voice):
        _voice = voice;
      case NoVoice():
        _fail(ReadingFailure.noVoice);
        return;
      case VoiceEngineError():
        _fail(ReadingFailure.engineError);
        return;
    }

    _state = PlaybackState.reading;
    _notify();
    await _readFrom(0, run, startingNow: true);
  }

  /// Silences reading where it is (`UC-TTS-control-playback` step 2). Only
  /// while reading. The engine is stopped, not paused: its own pause differs
  /// by platform and reports no position.
  Future<void> pause() async {
    if (_state != PlaybackState.reading) return;
    _run++;
    _pausedAt = _position;
    _busy = false;
    _state = PlaybackState.paused;
    _notify();
    await _speech.stop();
  }

  /// Something interrupted reading: the app was backgrounded, the screen
  /// locked, other audio started or the output was disconnected (`*b`).
  /// Reading pauses and is never resumed by the session itself (`*b2`).
  /// One that arrives while a new reading is still starting leaves it paused
  /// with nothing spoken.
  Future<void> interrupt() async {
    if (_state != PlaybackState.idle || !_busy) return pause();
    _run++;
    _busy = false;
    _state = PlaybackState.paused;
    _notify();
  }

  /// Reads on from where reading was paused (step 4), or from the start of
  /// the paragraph if the engine reported no progress (`OI-22`).
  Future<void> resume() async {
    if (_state != PlaybackState.paused) return;
    final run = ++_run;
    final from = _pausedAt ?? 0;
    _pausedAt = null;
    _busy = true;
    _state = PlaybackState.reading;
    _notify();
    await _readFrom(_currentParagraph, run, from: from);
  }

  /// Moves to the next paragraph (step 6), staying paused if paused (5a).
  /// From the last paragraph, reading is finished (5b, 6a).
  Future<void> skipForward() async {
    if (!_canSkip) return;
    if (_currentParagraph < _paragraphs.length - 1) {
      await _skipTo(_currentParagraph + 1);
      return;
    }
    _run++;
    final wasBusy = _busy;
    _busy = false;
    _position = 0;
    _pausedAt = null;
    _state = PlaybackState.finished;
    _notify();
    if (wasBusy) await _speech.stop();
  }

  /// Moves to the previous paragraph (step 8), or to the start of the first
  /// one when already on it (8a), staying paused if paused (5a).
  Future<void> skipBack() async {
    if (!_canSkip) return;
    await _skipTo(_currentParagraph > 0 ? _currentParagraph - 1 : 0);
  }

  /// Reads again from the first paragraph, from any state that shows controls
  /// (step 10, 9a, `UC-TTS-listen-to-content` 7a).
  Future<void> replay() async {
    if (_paragraphs.isEmpty) return;
    await _restartAt(0);
  }

  /// Skipping is not available before reading starts or after it finishes
  /// (11a).
  bool get _canSkip =>
      _state == PlaybackState.reading || _state == PlaybackState.paused;

  Future<void> _skipTo(int index) async {
    if (_state == PlaybackState.reading) {
      await _restartAt(index);
      return;
    }
    _currentParagraph = index;
    _position = 0;
    _pausedAt = null;
    _notify();
  }

  /// Leaves whatever is being read and reads from the start of paragraph
  /// [index]. The new position is set before waiting on the engine, so a
  /// control selected meanwhile acts on it.
  Future<void> _restartAt(int index) async {
    final run = ++_run;
    _currentParagraph = index;
    _position = 0;
    _pausedAt = null;
    _failure = null;
    _busy = true;
    _state = PlaybackState.reading;
    _notify();
    await _speech.stop();
    if (run != _run) return;
    await _readFrom(index, run);
  }

  /// Stops reading and forgets everything: the visitor left the screen
  /// (`FR-TTS-stop-on-leave`, `*a`).
  Future<void> stop() async {
    _run++;
    _paragraphs = const [];
    _voice = null;
    _currentParagraph = 0;
    _position = 0;
    _pausedAt = null;
    _failure = null;
    final wasIdle = _state == PlaybackState.idle;
    final wasBusy = _busy;
    _busy = false;
    _state = PlaybackState.idle;
    if (wasBusy) await _speech.stop();
    if (!wasIdle) _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _run++;
    super.dispose();
  }

  Future<VoiceResult> _chooseVoice() =>
      _speech.chooseVoice(_preferences().language.code);

  /// Reads paragraphs from [index] to the end, the first of them from the
  /// character offset [from]. [startingNow] is true for a new reading, where
  /// a failure before the engine reaches a word of the first paragraph means
  /// reading never started (5a) and no controls are shown.
  Future<void> _readFrom(
    int index,
    int run, {
    int from = 0,
    bool startingNow = false,
  }) async {
    for (var i = index; i < _paragraphs.length; i++) {
      final offset = i == index && from < _paragraphs[i].length ? from : 0;
      _currentParagraph = i;
      _position = offset;
      final prefs = _preferences();
      // POST-2: a voice for another language is never used; choose again.
      if (_voice == null || _voice!.languageCode != prefs.language.code) {
        final chosen = await _chooseVoice();
        if (run != _run) return;
        if (chosen is ChosenVoice) {
          _voice = chosen.voice;
        } else {
          _failReading(
            chosen is NoVoice
                ? ReadingFailure.noVoice
                : ReadingFailure.engineError,
            startingNow && i == 0,
          );
          return;
        }
      }

      _notify();
      var heard = false;
      final result = await _speech.speakParagraph(
        _paragraphs[i].substring(offset),
        voice: _voice!,
        speed: prefs.voiceSpeed,
        // The engine counts from the start of the text it was given.
        onProgress: (reached) {
          if (run == _run && i == _currentParagraph) {
            _position = offset + reached;
            heard = true;
          }
        },
      );
      if (run != _run) return;
      final neverStarted = startingNow && i == 0 && !heard;
      switch (result) {
        case SpeechResult.completed:
          continue;
        case SpeechResult.cancelled:
          // The session did not ask for this (the run still matches), so the
          // engine was stopped from outside: don't stay "reading" forever.
          _failReading(ReadingFailure.engineError, false);
          return;
        case SpeechResult.noVoice:
          // A chosen voice that cannot start is "could not start"
          // (`UC-TTS-play-in-selected-language` 5a1), not 4a's "no voice".
          _failReading(
            neverStarted ? ReadingFailure.engineError : ReadingFailure.noVoice,
            neverStarted,
          );
          return;
        case SpeechResult.engineError:
          _failReading(ReadingFailure.engineError, neverStarted);
          return;
      }
    }
    _busy = false;
    _state = PlaybackState.finished;
    _notify();
  }

  /// A failure before anything was read leaves Listen showing (5a); after
  /// reading began, reading finishes with the failure and Replay (`*d`).
  void _failReading(ReadingFailure failure, bool neverStarted) {
    _busy = false;
    // The voice may be what failed, so Replay chooses again.
    _voice = null;
    _failure = failure;
    _state = neverStarted ? PlaybackState.idle : PlaybackState.finished;
    if (neverStarted) _paragraphs = const [];
    _notify();
  }

  void _fail(ReadingFailure failure) {
    _busy = false;
    _failure = failure;
    _state = PlaybackState.idle;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }
}
