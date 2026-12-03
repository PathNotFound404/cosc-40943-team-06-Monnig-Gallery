import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../../speech/listen_button.dart';
import '../gallery.dart';

/// One exhibit (display case) and its description, with Listen
/// (`UC-TOUR-view-exhibit`, `UC-TTS-listen-to-content`). Placeholder: which
/// meteorites each case holds is not recorded yet (`OI-56`).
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
    final title = titleOf(context, display);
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
