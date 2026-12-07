import 'package:flutter/material.dart';

import 'localized_text.dart';
import 'not_indicated.dart';

/// The language the app is showing now. Read at build time, so content
/// follows a language change at once (`FR-PREF-apply-everywhere`).
String currentLanguageCode(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// A name in the selected language, else English, else "[NOT INDICATED]".
/// Names are never marked as not translated.
String localizedName(BuildContext context, LocalizedText name) =>
    NotIndicated.text(context, name.pick(currentLanguageCode(context))?.text);

/// A description in the selected language. English shown in place of a
/// missing translation is marked "Not translated", above the text; with no
/// text at all it shows "[NOT INDICATED]" (`FR-DATA-missing-field`,
/// `FR-LANG-content-fallback`).
class LocalizedDescription extends StatelessWidget {
  const LocalizedDescription(this.description, {super.key});

  final LocalizedText description;

  @override
  Widget build(BuildContext context) {
    final picked = description.pick(currentLanguageCode(context));
    final style = Theme.of(context).textTheme.bodyLarge;
    if (picked == null) {
      return Text(NotIndicated.text(context, null), style: style);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (picked.isFallback) const NotTranslatedMarker(),
        Text(picked.text, style: style),
      ],
    );
  }
}
