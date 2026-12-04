import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'reading_session.dart';

/// What replaces Listen once reading starts (`UC-TTS-listen-to-content`
/// step 5). While reading it shows that reading is going on; when reading
/// has finished, or stopped on an engine failure, it shows Replay (step 7).
/// `UC-TTS-control-playback` adds Pause, Resume and Skip here.
class PlaybackControls extends StatelessWidget {
  const PlaybackControls({super.key, required this.session});

  final ReadingSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failure = session.failure;

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (session.playbackState == PlaybackState.reading)
          Semantics(liveRegion: true, child: Text(l10n.listenReading))
        else ...[
          if (failure != null)
            Semantics(liveRegion: true, child: Text(l10n.listenReadingFailed)),
          OutlinedButton.icon(
            onPressed: session.replay,
            icon: const Icon(Icons.replay),
            label: Text(l10n.replay),
          ),
        ],
      ],
    );
  }
}
