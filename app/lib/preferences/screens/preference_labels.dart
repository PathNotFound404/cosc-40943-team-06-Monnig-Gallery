import '../../l10n/app_localizations.dart';
import '../preferences.dart';

/// Localized labels for preference values, shared by Settings and the
/// setup survey so both always say the same thing.
extension PreferenceLabels on AppLocalizations {
  String languageName(AppLanguage language) => switch (language) {
    AppLanguage.english => languageEnglish,
    AppLanguage.spanish => languageSpanish,
  };

  String textSizeName(TextSize size) => switch (size) {
    TextSize.small => textSizeSmall,
    TextSize.medium => textSizeMedium,
    TextSize.large => textSizeLarge,
    TextSize.extraLarge => textSizeExtraLarge,
  };

  String colorModeName(ColorMode mode) => switch (mode) {
    ColorMode.light => colorModeLight,
    ColorMode.dark => colorModeDark,
  };
}
