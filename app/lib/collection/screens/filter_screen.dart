import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';

/// Filter the collection by type, location, date and on display
/// (`UC-DAT-filter-database`).
class FilterScreen extends StatelessWidget {
  const FilterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: AppLocalizations.of(context).filterTitle,
      useCases: const ['UC-DAT-filter-database'],
    );
  }
}
