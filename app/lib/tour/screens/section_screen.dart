import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../gallery.dart';
import 'exhibit_screen.dart';

/// One gallery section and its display cases
/// (`UC-TOUR-browse-gallery-section`).
class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.room, required this.section});

  /// The room the section is in. `UC-TOUR-browse-gallery-section` shows it.
  final Room room;
  final Section section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderPage(
      title: section.name,
      useCases: const ['UC-TOUR-browse-gallery-section'],
      children: [
        Text(
          l10n.displaysLabel,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final display in section.displays)
          NavTile(
            title: ExhibitScreen.titleOf(context, display),
            builder: (_) =>
                ExhibitScreen(room: room, section: section, display: display),
          ),
      ],
    );
  }
}
