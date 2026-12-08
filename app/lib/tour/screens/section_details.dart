import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../gallery.dart';
import 'exhibit_screen.dart';

/// A section's content (`UC-TOUR-browse-gallery-section` step 4): its name,
/// room, description, and displays. The meteorites in a display are listed
/// only on the exhibit screen, so nothing here is looked up: the section
/// arrives with the map. The section screen and the self-guided tour both
/// show it. It does not scroll itself: the screen that holds it owns one
/// scroll view.
class SectionDetails extends StatelessWidget {
  const SectionDetails({super.key, required this.room, required this.section});

  final Room room;
  final Section section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            NotIndicated.text(context, section.name),
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          localizedName(context, room.name),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        LocalizedDescription(section.description),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(l10n.displaysLabel, style: theme.textTheme.titleMedium),
        ),
        if (section.displays.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              l10n.sectionNoDisplays,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        for (final display in section.displays)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.inventory_2_outlined),
            title: Text(ExhibitScreen.titleOf(context, display)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExhibitScreen(
                  room: room,
                  section: section,
                  display: display,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
