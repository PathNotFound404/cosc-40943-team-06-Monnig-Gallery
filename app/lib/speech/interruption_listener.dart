import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/widgets.dart';

import 'reading_session.dart';

/// What the device says about other audio (`UC-TTS-control-playback` *b).
abstract class AudioInterruptions {
  /// An event each time a call or another app's audio starts, or the audio
  /// output is disconnected.
  Stream<void> get events;

  /// Claims the device's audio while reading, and gives it up afterwards.
  /// Android reports interruptions only to an app that holds it. False if the
  /// device refused, as it does during a call.
  Future<bool> setActive(bool active);
}

/// The device's audio session through the `audio_session` plugin. It never
/// reads or changes the volume (*c).
class DeviceAudioInterruptions implements AudioInterruptions {
  final _events = StreamController<void>.broadcast();
  Future<AudioSession>? _session;
  Future<bool> _queue = Future.value(true);

  @override
  Stream<void> get events => _events.stream;

  /// Calls are made one at a time, so a quick Pause and Resume cannot end
  /// with the audio released. A plugin failure is logged and reading goes on.
  @override
  Future<bool> setActive(bool active) => _queue = _queue.then((_) async {
    try {
      final session = await (_session ??= _open());
      return await session.setActive(active);
    } catch (e) {
      _session = null;
      debugPrint('Audio session failed: $e');
      return true;
    }
  });

  Future<AudioSession> _open() async {
    final session = await AudioSession.instance;
    // Speech asks to be paused, not ducked, when another app makes a sound.
    await session.configure(const AudioSessionConfiguration.speech());
    // The end of an interruption is ignored: reading never resumes by itself
    // (*b2).
    session.interruptionEventStream
        .where((event) => event.begin)
        .listen((_) => _events.add(null));
    session.becomingNoisyEventStream.listen(_events.add);
    return session;
  }
}

/// Stands in for the device in tests.
class FakeAudioInterruptions implements AudioInterruptions {
  final _events = StreamController<void>.broadcast(sync: true);

  /// Set to make the device refuse its audio, as during a call.
  bool refuse = false;

  /// Every [setActive] call, in order.
  final List<bool> activeCalls = [];

  @override
  Stream<void> get events => _events.stream;

  /// Reports an interruption, as the device would.
  void interrupt() => _events.add(null);

  @override
  Future<bool> setActive(bool active) async {
    activeCalls.add(active);
    return !(active && refuse);
  }
}

/// Pauses one screen's [ReadingSession] when something interrupts it: the app
/// goes to the background or the screen locks, or [AudioInterruptions] reports
/// a call, other audio or a disconnected output (*b1).
class InterruptionListener with WidgetsBindingObserver {
  InterruptionListener(this._session, this._audio) {
    WidgetsBinding.instance.addObserver(this);
    _subscription = _audio.events.listen((_) => _session.interrupt());
    _session.addListener(_followSession);
  }

  final ReadingSession _session;
  final AudioInterruptions _audio;
  late final StreamSubscription<void> _subscription;
  bool _active = false;

  /// `inactive` (Control Center, the notification shade) is not an
  /// interruption.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _session.interrupt();
    }
  }

  /// Holds the device's audio only while this session is reading.
  void _followSession() =>
      _setActive(_session.playbackState == PlaybackState.reading);

  void _setActive(bool active) {
    if (active == _active) return;
    _active = active;
    unawaited(
      _audio.setActive(active).then((granted) {
        // Refused audio: other audio has the device (*b).
        if (active && !granted && _active) _session.interrupt();
      }),
    );
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription.cancel();
    _session.removeListener(_followSession);
    _setActive(false);
  }
}
