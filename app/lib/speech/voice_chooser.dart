import 'speech_service.dart';

/// Picks the voice to read a language with (`UC-TTS-play-in-selected-language`
/// 4b, 4c). Pure Dart, so it is tested without an engine.
class VoiceChooser {
  const VoiceChooser();

  /// The locale preferred for each supported language (`OI-60`).
  static const preferredLocales = {'en': 'en-US', 'es': 'es-US'};

  /// Returns the voice to use for [language] (`en`, `es`), or null if there
  /// is none. Voices of another language, voices marked not installed and
  /// voices that need the network are never chosen. Of the rest, the
  /// preferred locale wins, else the first one the engine returned (so a lone
  /// regional variant such as `es-ES` is accepted).
  Voice? choose(List<Voice> voices, String language) {
    final usable = voices.where(
      (v) =>
          v.languageCode == language.toLowerCase() &&
          v.installed != false &&
          v.needsNetwork != true,
    );
    final preferred = preferredLocales[language.toLowerCase()];
    for (final v in usable) {
      if (_normalize(v.locale) == preferred) return v;
    }
    return usable.isEmpty ? null : usable.first;
  }

  String _normalize(String locale) => locale.replaceAll('_', '-');
}
