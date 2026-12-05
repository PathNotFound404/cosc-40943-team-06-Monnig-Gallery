import 'package:flutter/foundation.dart';

/// Gallery content in more than one language, keyed by language code
/// (`en`, `es`). A plain text in the content files counts as English.
/// Blank text counts as missing. Parsing never throws (§8.2.5).
@immutable
class LocalizedText {
  const LocalizedText([this.texts = const {}]);

  /// English only.
  LocalizedText.english(String text) : texts = {'en': text};

  final Map<String, String> texts;

  static const englishCode = 'en';

  factory LocalizedText.fromJson(Object? json) {
    if (json is String) {
      final s = json.trim();
      return s.isEmpty ? const LocalizedText() : LocalizedText({'en': s});
    }
    if (json is Map) {
      return LocalizedText({
        for (final e in json.entries)
          if (e.value is String && (e.value as String).trim().isNotEmpty)
            e.key.toString(): (e.value as String).trim(),
      });
    }
    return const LocalizedText();
  }

  bool get isEmpty => texts.isEmpty;

  /// The text in [languageCode], else the English text, else null. Chosen
  /// when a screen is drawn, so a language change shows at once
  /// (`FR-PREF-apply-everywhere`).
  PickedText? pick(String languageCode) {
    final own = texts[languageCode];
    if (own != null) return PickedText(own, isFallback: false);
    final english = texts[englishCode];
    if (english != null) {
      return PickedText(english, isFallback: languageCode != englishCode);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is LocalizedText && mapEquals(other.texts, texts);

  @override
  int get hashCode => Object.hashAllUnordered(
    texts.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

/// A text chosen for the selected language. [isFallback] is true when it is
/// the English text shown in place of a missing translation.
@immutable
class PickedText {
  const PickedText(this.text, {required this.isFallback});

  final String text;
  final bool isFallback;
}
