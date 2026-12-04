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
  /// preferred locale wins, else any locale (so a lone regional variant such
  /// as `es-ES` is accepted). Among those, the best quality wins, and of equal
  /// ones the first the engine returned.
  Voice? choose(List<Voice> voices, String language) {
    final usable = voices.where(
      (v) =>
          v.languageCode == language.toLowerCase() &&
          v.installed != false &&
          v.needsNetwork != true,
    );
    final preferred = preferredLocales[language.toLowerCase()];
    final local = usable.where((v) => _normalize(v.locale) == preferred);
    return _best(local.isNotEmpty ? local : usable);
  }

  Voice? _best(Iterable<Voice> voices) {
    Voice? best;
    for (final v in voices) {
      if (best == null || v.quality > best.quality) best = v;
    }
    return best;
  }

  String _normalize(String locale) => locale.replaceAll('_', '-');
}
