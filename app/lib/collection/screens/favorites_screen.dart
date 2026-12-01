import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';

/// The visitor's saved favorite meteorites (`UC-DAT-view-favorites`).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: AppLocalizations.of(context).favoritesTitle,
      useCases: const ['UC-DAT-view-favorites'],
    );
  }
}
