import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// The shared missing-field formatter (`FR-DATA-missing-field`, architecture
/// §8.2.1): a missing or blank value is shown as "[NOT INDICATED]" in the
/// selected language.
abstract final class NotIndicated {
  static String format(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) return l10n.notIndicated;
    return value;
  }

  /// [format], with the strings looked up from [context].
  static String text(BuildContext context, String? value) =>
      format(value, AppLocalizations.of(context));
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
