import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../preferences/preferences.dart';
import 'interruption_listener.dart';
import 'playback_controls.dart';
import 'reading_session.dart';
import 'speech_service.dart';

/// The Listen control on meteorite and exhibit screens
/// (`UC-TTS-listen-to-content`). Once reading starts it becomes the playback
/// controls (`UC-TTS-control-playback`).
///
/// It owns this screen's [ReadingSession], so a reading on one screen never
/// shows on another. An [InterruptionListener] pauses it when the app is
/// interrupted (`UC-TTS-control-playback` *b). Reading stops when the screen is left
/// (`FR-TTS-stop-on-leave`): popped, covered by another screen, or hidden by
/// switching tab.
class ListenButton extends StatefulWidget {
  const ListenButton({super.key, required this.text});

  /// The description in the selected language, or null if it has no
  /// translation (2a).
  final String? text;

  @override
  State<ListenButton> createState() => _ListenButtonState();
}

class _ListenButtonState extends State<ListenButton>
    with AutomaticKeepAliveClientMixin {
  late final ReadingSession _session;
  late final InterruptionListener? _interruptions;

  /// Scrolling the button out of a lazy list is not leaving the screen, so
  /// the list must not dispose it and cut the reading off.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _session = ReadingSession(
      context.read<SpeechService>(),
      preferences: () => context.read<Preferences>().current,
    );
    final audio = context.read<AudioInterruptions?>();
    _interruptions = audio == null
        ? null
        : InterruptionListener(_session, audio);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A screen pushed over this one makes its route not current, and a tab
    // that is not showing is reported hidden. Neither disposes this widget.
    final onTop = ModalRoute.of(context)?.isCurrent ?? true;
    final showing = Visibility.of(context);
    if (!onTop || !showing) _session.stop();
  }

  @override
  void dispose() {
    _interruptions?.dispose();
    _session.stop();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        if (_session.playbackState != PlaybackState.idle) {
          return PlaybackControls(session: _session);
        }
        final message = switch (_session.failure) {
          ReadingFailure.notTranslated => l10n.listenNotTranslated,
          ReadingFailure.noVoice => l10n.listenNoVoice,
          ReadingFailure.engineError => l10n.listenCouldNotStart,
          null => null,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(message),
                ),
              ),
            FilledButton.icon(
              onPressed: () => _session.start(widget.text),
              icon: const Icon(Icons.volume_up),
              label: Text(l10n.listen),
            ),
          ],
        );
      },
    );
  }
}
