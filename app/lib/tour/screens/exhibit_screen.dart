import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../../speech/listen_button.dart';

/// One exhibit (display case) and its description, with Listen
/// (`UC-TOUR-view-exhibit`, `UC-TTS-listen-to-content`). Placeholder: which
/// meteorites each case holds is not recorded yet (`OI-56`).
class ExhibitScreen extends StatelessWidget {
  const ExhibitScreen({super.key, required this.displayNumber});

  final int displayNumber;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = l10n.exhibitTitle(displayNumber);
    return PlaceholderPage(
      title: title,
      useCases: const [
        'UC-TOUR-view-exhibit',
        'UC-TTS-listen-to-content',
        'UC-TTS-control-playback',
      ],
      children: [
        // Reads the title until exhibits have descriptions.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ListenButton(text: title),
        ),
      ],
    );
  }
}
