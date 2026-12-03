import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// The shared missing-field formatter (`FR-DATA-missing-field`, architecture
/// §8.2.1): a value, or "[NOT INDICATED]" in the selected language when the
/// value is missing or blank.
abstract final class NotIndicated {
  static String text(BuildContext context, String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty)
        ? AppLocalizations.of(context).notIndicated
        : value!;
  }
}

/// Marks text shown in English because it has no translation in the selected
/// language (`FR-LANG-content-fallback`). Words, never a color alone.
class NotTranslatedMarker extends StatelessWidget {
  const NotTranslatedMarker({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      AppLocalizations.of(context).notTranslated,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}
