import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../gallery.dart';

/// One exhibit (display case) (`UC-TOUR-view-exhibit`). Placeholder: which
/// meteorites each case holds is not recorded yet (`OI-56`). Exhibits have no
/// description yet, so there is no Listen (`UC-TTS-listen-to-content` PRE-2).
class ExhibitScreen extends StatelessWidget {
  const ExhibitScreen({
    super.key,
    required this.room,
    required this.section,
    required this.display,
  });

  final Room room;
  final Section section;
  final Display display;

  /// The display's name, or "Display" and its case number.
  static String titleOf(BuildContext context, Display display) =>
      display.name.isNotEmpty || display.number == null
      ? display.name
      : AppLocalizations.of(context).exhibitTitle(display.number!);

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: titleOf(context, display),
      useCases: const [
        'UC-TOUR-view-exhibit',
        'UC-TTS-listen-to-content',
        'UC-TTS-control-playback',
      ],
    );
  }
}
