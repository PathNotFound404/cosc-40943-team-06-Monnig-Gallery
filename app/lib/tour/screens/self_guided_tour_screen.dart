import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';

/// Walks the visitor through the gallery in order
/// (`UC-TOUR-take-self-guided-tour`).
class SelfGuidedTourScreen extends StatelessWidget {
  const SelfGuidedTourScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: AppLocalizations.of(context).selfGuidedTourTitle,
      useCases: const ['UC-TOUR-take-self-guided-tour'],
    );
  }
}
