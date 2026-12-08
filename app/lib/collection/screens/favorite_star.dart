import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../favorites.dart';

/// The Save favorite control (`UC-DAT-save-favorite`): a star, filled when
/// the meteorite is a favorite and outlined when not, with no text on screen
/// and no tooltip. Its screen-reader label is the action (the use case's
/// *Control* note), and each change is announced (step 4, 2a2).
///
/// A change also makes the star bulge briefly, unless the device asks for
/// reduced motion. A failed or ignored tap does not: the star keeps its
/// state (*a2).
class FavoriteStar extends StatefulWidget {
  const FavoriteStar({super.key, required this.monnigNumber});

  final String monnigNumber;

  /// How long one bulge lasts.
  static const bulgeDuration = Duration(milliseconds: 300);

  /// How large the star grows at the bulge's peak.
  static const bulgeScale = 1.3;

  @override
  State<FavoriteStar> createState() => _FavoriteStarState();
}

class _FavoriteStarState extends State<FavoriteStar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bulge = AnimationController(
    vsync: this,
    duration: FavoriteStar.bulgeDuration,
  );

  /// Grows quickly, then settles back to its size.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: FavoriteStar.bulgeScale,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: FavoriteStar.bulgeScale,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 60,
    ),
  ]).animate(_bulge);

  @override
  void dispose() {
    _bulge.dispose();
    super.dispose();
  }

  Future<void> _toggle(BuildContext context, bool wasFavorite) async {
    // Taken before the save, so a failure still shows if the view closed
    // meanwhile (dat.md, Components).
    final messenger = ScaffoldMessenger.of(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    final l10n = AppLocalizations.of(context);

    final result = await context.read<Favorites>().toggle(widget.monnigNumber);
    switch (result) {
      case FavoriteToggle.added || FavoriteToggle.removed:
        // The visitor has left the meteorite this is about: say nothing.
        if (!context.mounted) return;
        if (!MediaQuery.disableAnimationsOf(context)) {
          _bulge.forward(from: 0);
        }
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
    final isFavorite = context.watch<Favorites>().contains(widget.monnigNumber);
    // Shape, not color, shows the state (USE-accessibility-standard). No
    // toggled flag: the label already says the state.
    return IconButton(
      icon: ScaleTransition(
        scale: _scale,
        child: Icon(
          isFavorite ? Icons.star : Icons.star_outline,
          semanticLabel: isFavorite ? l10n.favoriteRemove : l10n.favoriteSave,
        ),
      ),
      onPressed: () => _toggle(context, isFavorite),
    );
  }
}
