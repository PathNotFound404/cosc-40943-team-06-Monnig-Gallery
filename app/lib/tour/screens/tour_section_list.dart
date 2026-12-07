import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../walking_order.dart';

/// The tour's list of rooms and sections (`UC-TOUR-take-self-guided-tour`
/// 5b). It returns the index of the chosen place, or null if the visitor
/// goes back. The current section is marked in words, not by color alone.
class TourSectionList extends StatelessWidget {
  const TourSectionList({
    super.key,
    required this.places,
    required this.current,
  });

  final List<TourPlace> places;
  final int current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tourSectionListTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final (i, place) in places.indexed) ...[
            if (i == 0 || places[i - 1].room != place.room)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    localizedName(context, place.room.name),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
            ListTile(
              selected: i == current,
              title: Text(NotIndicated.text(context, place.section.name)),
              subtitle: i == current ? Text(l10n.currentSection) : null,
              onTap: () => Navigator.of(context).pop(i),
            ),
          ],
        ],
      ),
    );
  }
}
