import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/not_indicated.dart';
import '../meteorite.dart';
import 'meteorite_detail_screen.dart';

/// One meteorite in a list, as the `DAT` design (docs/design/dat.md)
/// describes it: its name (or the missing-field text) and its first image
/// (or a placeholder), and selecting it opens the meteorite. It does not
/// show the Monnig #. The row is one button labeled with the name; the
/// picture adds no second label.
///
/// Created by the `TOUR` exhibit screen, which needed it first. The `DAT`
/// area owns it and may extend it.
class MeteoriteListItem extends StatelessWidget {
  const MeteoriteListItem({super.key, required this.meteorite});

  final Meteorite meteorite;

  @override
  Widget build(BuildContext context) {
    final image = meteorite.images.isEmpty ? null : meteorite.images.first;
    return ListTile(
      leading: ExcludeSemantics(
        child: SizedBox.square(
          dimension: 48,
          child: image == null
              ? const _Placeholder()
              : Image.asset(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _Placeholder(),
                ),
        ),
      ),
      title: Text(NotIndicated.text(context, meteorite.meteoriteName)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MeteoriteDetailScreen(meteorite: meteorite),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.image_not_supported_outlined,
        color: scheme.onSurfaceVariant,
        semanticLabel: AppLocalizations.of(context).noPhotoAvailable,
      ),
    );
  }
}
