import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';

/// Hours, location and the "Plan a visit" contact link
/// (`UC-TOUR-view-visitor-info`, `FR-PLAN-contact-link`).
class VisitorInfoScreen extends StatelessWidget {
  const VisitorInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: AppLocalizations.of(context).visitorInfoTitle,
      useCases: const ['UC-TOUR-view-visitor-info'],
    );
  }
}
