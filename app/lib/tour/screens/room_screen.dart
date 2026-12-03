import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../gallery.dart';
import 'section_screen.dart';

/// One room: its name, its description and its sections in walking order
/// (`UC-TOUR-view-gallery-map` step 6). It is given the room that arrived
/// with the map, so it loads nothing (6c cannot happen in release 1.0).
/// There is no Listen here (`UC-TTS-listen-to-content`).
class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key, required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      // The name is a heading in the body, not the app bar title, which
      // would cut a long name off at the largest text (USE-text-scaling).
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(
            header: true,
            child: Text(
              localizedName(context, room.name),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 12),
          LocalizedDescription(room.description),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(l10n.sectionsLabel, style: theme.textTheme.titleMedium),
          ),
          if (room.sections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(l10n.roomNoSections, style: theme.textTheme.bodyLarge),
            )
          else
            for (final section in room.sections)
              ListTile(
                title: Text(NotIndicated.text(context, section.name)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SectionScreen(room: room, section: section),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
