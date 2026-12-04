import '../l10n/app_localizations.dart';

/// The shared missing-field formatter (`FR-DATA-missing-field`, architecture
/// §8.2.1): a missing or blank value is shown as "[NOT INDICATED]" in the
/// selected language.
abstract final class NotIndicated {
  static String format(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) return l10n.notIndicated;
    return value;
  }
}
