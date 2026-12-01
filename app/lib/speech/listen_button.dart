import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../preferences/preferences.dart';
import 'speech_service.dart';

/// The Listen control on meteorite and exhibit screens
/// (`UC-TTS-listen-to-content`). Once reading starts it becomes the playback
/// controls (`UC-TTS-control-playback`). Skip by paragraph is not built yet.
///
/// Reading stops when this button leaves the screen (`FR-TTS-stop-on-leave`).
class ListenButton extends StatefulWidget {
  const ListenButton({super.key, required this.text});

  /// The text to read, already in the selected language.
  final String text;

  @override
  State<ListenButton> createState() => _ListenButtonState();
}

class _ListenButtonState extends State<ListenButton> {
  late SpeechService _speech;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speech = context.read<SpeechService>();
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  void _start() {
    final prefs = context.read<Preferences>().current;
    _speech.speak(
      widget.text,
      languageCode: prefs.language.code,
      speed: prefs.voiceSpeed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<SpeechService>().state;

    return switch (state) {
      PlaybackState.idle => FilledButton.icon(
        onPressed: _start,
        icon: const Icon(Icons.volume_up),
        label: Text(l10n.listen),
      ),
      PlaybackState.reading => OutlinedButton.icon(
        onPressed: _speech.pause,
        icon: const Icon(Icons.pause),
        label: Text(l10n.pause),
      ),
      PlaybackState.paused => FilledButton.icon(
        onPressed: _speech.resume,
        icon: const Icon(Icons.play_arrow),
        label: Text(l10n.resume),
      ),
      PlaybackState.finished => OutlinedButton.icon(
        onPressed: _start,
        icon: const Icon(Icons.replay),
        label: Text(l10n.replay),
      ),
    };
  }
}
