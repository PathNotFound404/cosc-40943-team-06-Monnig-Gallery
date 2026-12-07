import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'photo_gallery.dart';

/// One photo fitted to the screen, with Close and no zoom or pan
/// (`UC-DAT-view-meteorite` 5b).
class FullScreenPhotoPage extends StatelessWidget {
  const FullScreenPhotoPage({
    super.key,
    required this.imagePath,
    required this.label,
  });

  final String imagePath;

  /// The photo's screen-reader label, as in the gallery.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: AppLocalizations.of(context).close,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SizedBox.expand(
          child: Image.asset(
            imagePath,
            fit: BoxFit.contain,
            semanticLabel: label,
            errorBuilder: (context, error, stackTrace) =>
                const PhotoPlaceholder(),
          ),
        ),
      ),
    );
  }
}
