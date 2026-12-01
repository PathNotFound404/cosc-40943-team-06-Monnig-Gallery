import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../meteorite.dart';

/// Meteorites similar to [meteorite] (`UC-DAT-view-similar-meteorites`).
class SimilarMeteoritesScreen extends StatelessWidget {
  const SimilarMeteoritesScreen({super.key, required this.meteorite});

  final Meteorite meteorite;

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: AppLocalizations.of(context).similarTitle,
      useCases: const ['UC-DAT-view-similar-meteorites'],
    );
  }
}
