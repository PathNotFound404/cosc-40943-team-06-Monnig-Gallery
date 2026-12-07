import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'reading_session.dart';

/// What replaces Listen once reading starts (`UC-TTS-listen-to-content`
/// step 5): the controls of `UC-TTS-control-playback`. While reading or
/// paused all of them show, with Pause and Resume sharing one place. Once
/// reading has finished, or stopped on an engine failure (`*d`), only Replay
/// shows (11a).
class PlaybackControls extends StatelessWidget {
  const PlaybackControls({super.key, required this.session});

  final ReadingSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = session.playbackState;
    final reading = state == PlaybackState.reading;
    final replay = OutlinedButton.icon(
      onPressed: session.replay,
      icon: const Icon(Icons.replay),
      label: Text(l10n.replay),
    );

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (state == PlaybackState.finished) ...[
          if (session.failure != null)
            Semantics(liveRegion: true, child: Text(l10n.listenReadingFailed)),
          replay,
        ] else ...[
          // Not announced: the app should not add a second voice when Pause
          // and Resume swap (`OI-20`).
          if (reading) Text(l10n.listenReading),
          FilledButton.icon(
            onPressed: reading ? session.pause : session.resume,
            icon: Icon(reading ? Icons.pause : Icons.play_arrow),
            label: Text(reading ? l10n.pause : l10n.resume),
          ),
          OutlinedButton.icon(
            onPressed: session.skipBack,
            icon: const Icon(Icons.skip_previous),
            label: Text(l10n.skipBack),
          ),
          OutlinedButton.icon(
            onPressed: session.skipForward,
            icon: const Icon(Icons.skip_next),
            label: Text(l10n.skipForward),
          ),
          replay,
        ],
      ],
    );
  }
}
