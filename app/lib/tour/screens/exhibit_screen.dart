import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';

/// One exhibit (display case) (`UC-TOUR-view-exhibit`). Placeholder: which
/// meteorites each case holds is not recorded yet (`OI-56`). Exhibits have no
/// description yet, so there is no Listen (`UC-TTS-listen-to-content` PRE-2).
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
    );
  }
}
