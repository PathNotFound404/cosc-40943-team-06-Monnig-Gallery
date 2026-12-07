import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../favorites.dart';

/// The Save favorite control (`UC-DAT-save-favorite`): a star, filled when
/// the meteorite is a favorite and outlined when not, with no text on screen
/// and no tooltip. Its screen-reader label is the action (the use case's
/// *Control* note), and each change is announced (step 4, 2a2).
class FavoriteStar extends StatelessWidget {
  const FavoriteStar({super.key, required this.monnigNumber});

  final String monnigNumber;

  Future<void> _toggle(BuildContext context, bool wasFavorite) async {
    // Taken before the save, so a failure still shows if the view closed
    // meanwhile (dat.md, Components).
    final messenger = ScaffoldMessenger.of(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    final l10n = AppLocalizations.of(context);

    final result = await context.read<Favorites>().toggle(monnigNumber);
    switch (result) {
      case FavoriteToggle.added || FavoriteToggle.removed:
        // The visitor has left the meteorite this is about: say nothing.
        if (!context.mounted) return;
        SemanticsService.sendAnnouncement(
          view,
          result == FavoriteToggle.added
              ? l10n.favoriteSaved
              : l10n.favoriteRemoved,
          direction,
        );
      case FavoriteToggle.failed:
        // *a1. The exception's text is never shown (§8.2.1).
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              wasFavorite ? l10n.favoriteRemoveFailed : l10n.favoriteSaveFailed,
            ),
          ),
        );
      case FavoriteToggle.ignored:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFavorite = context.watch<Favorites>().contains(monnigNumber);
    // Shape, not color, shows the state (USE-accessibility-standard). No
    // toggled flag: the label already says the state.
    return IconButton(
      icon: Icon(
        isFavorite ? Icons.star : Icons.star_outline,
        semanticLabel: isFavorite ? l10n.favoriteRemove : l10n.favoriteSave,
      ),
      onPressed: () => _toggle(context, isFavorite),
    );
  }
}
