import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/placeholder_page.dart';
import '../gallery.dart';
import 'section_screen.dart';

/// What is in one room: its sections, in walking order. Reached by tapping a
/// room on the gallery map (`UC-TOUR-view-gallery-map`).
class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key, required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderPage(
      title: localizedName(context, room.name),
      useCases: const ['UC-TOUR-view-gallery-map'],
      children: [
        Text(
          l10n.sectionsLabel,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final section in room.sections)
          NavTile(
            title: section.name,
            builder: (_) => SectionScreen(section: section),
          ),
      ],
    );
  }
}
