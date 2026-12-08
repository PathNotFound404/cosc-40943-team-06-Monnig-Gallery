import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/not_indicated.dart';
import '../meteorite.dart';
import 'meteorite_detail_screen.dart';

/// One meteorite in a list: its name (or "[NOT INDICATED]") and its first
/// image (or a placeholder). Selecting it opens View meteorite for that
/// meteorite (`UC-DAT-browse-database` steps 4, 7–8, 3c1, 4a). The Monnig #
/// is not shown.
///
/// Every list of meteorites in the app uses this row, so a meteorite looks
/// the same everywhere.
///
/// A [trailing] control, such as View favorites' remove star, replaces the
/// chevron and sits outside the row's semantics node, so it is a control of
/// its own with its own label (dat.md, View favorites).
class MeteoriteListItem extends StatelessWidget {
  const MeteoriteListItem({super.key, required this.meteorite, this.trailing});

  final Meteorite meteorite;

  /// A control at the end of the row, in place of the chevron.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = NotIndicated.format(meteorite.meteoriteName, l10n);
    void open() => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MeteoriteDetailScreen(meteorite: meteorite),
      ),
    );

    // One semantics node per row, labeled with the name; the thumbnail adds
    // nothing (USE-screen-reader, use case Accessibility note).
    final row = Semantics(
      container: true,
      button: true,
      label: name,
      onTap: open,
      excludeSemantics: true,
      child: ListTile(
        leading: MeteoriteThumbnail(
          imagePath: meteorite.images.isEmpty ? null : meteorite.images.first,
        ),
        // No maxLines and no ellipsis: the name wraps onto as many lines as
        // it needs at every text size (USE-text-scaling).
        title: Text(name),
        trailing: trailing == null ? const Icon(Icons.chevron_right) : null,
        onTap: open,
      ),
    );
    final control = trailing;
    if (control == null) return row;
    return Row(
      children: [
        Expanded(child: row),
        control,
        const SizedBox(width: 8),
      ],
    );
  }
}

/// A meteorite's first image, or the placeholder when it has none, is still
/// loading, or fails to load (4a).
class MeteoriteThumbnail extends StatelessWidget {
  const MeteoriteThumbnail({super.key, required this.imagePath});

  static const double size = 56;

  /// The asset path of the image, or null when the meteorite has none.
  final String? imagePath;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    if (path == null) return const MeteoritePlaceholderImage();
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        path,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
            frame == null && !wasSynchronouslyLoaded
            ? const MeteoritePlaceholderImage()
            : child,
        errorBuilder: (context, error, stackTrace) =>
            const MeteoritePlaceholderImage(),
      ),
    );
  }
}

/// The placeholder shown in place of a meteorite's image. Its colors come
/// from the theme (architecture §8.2.4).
class MeteoritePlaceholderImage extends StatelessWidget {
  const MeteoritePlaceholderImage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: MeteoriteThumbnail.size,
      height: MeteoriteThumbnail.size,
      color: colors.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: colors.onSurfaceVariant),
    );
  }
}
