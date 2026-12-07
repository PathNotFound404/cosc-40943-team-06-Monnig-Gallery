import 'package:flutter/foundation.dart';

/// The languages release 1.0 supports (`FR-LANG-supported-languages`).
enum AppLanguage {
  english('en'),
  spanish('es');

  const AppLanguage(this.code);

  /// The language code used for the Flutter locale and the speech voice.
  final String code;
}

/// The four text sizes (`OI-8`). [scale] is applied to all text app-wide.
enum TextSize {
  small(0.85),
  medium(1.0),
  large(1.25),
  extraLarge(1.5);

  const TextSize(this.scale);
  final double scale;
}

enum ColorMode { light, dark }

/// The four voice speeds (`UC-TTS-voice-speed`, `OI-34`).
const List<double> voiceSpeeds = [0.75, 1.0, 1.25, 1.5];

/// The visitor's preferences, stored on the device only
/// (`DI-preferences-on-device`). Immutable: change it with [copyWith].
///
/// Defaults follow `UC-PREF-first-launch-survey` (English, Medium, Light)
/// until `OI-40` settles them.
@immutable
class VisitorPreferences {
  const VisitorPreferences({
    this.language = AppLanguage.english,
    this.textSize = TextSize.medium,
    this.colorMode = ColorMode.light,
    this.voiceSpeed = 1.0,
    this.captionsOn = false,
    this.setupSurveyCompleted = false,
  });

  final AppLanguage language;
  final TextSize textSize;
  final ColorMode colorMode;
  final double voiceSpeed;
  final bool captionsOn;

  /// Whether the first-launch survey has been finished or skipped.
  /// Reset keeps this value (`UC-PREF-reset-preferences`).
  final bool setupSurveyCompleted;

  VisitorPreferences copyWith({
    AppLanguage? language,
    TextSize? textSize,
    ColorMode? colorMode,
    double? voiceSpeed,
    bool? captionsOn,
    bool? setupSurveyCompleted,
  }) {
    return VisitorPreferences(
      language: language ?? this.language,
      textSize: textSize ?? this.textSize,
      colorMode: colorMode ?? this.colorMode,
      voiceSpeed: voiceSpeed ?? this.voiceSpeed,
      captionsOn: captionsOn ?? this.captionsOn,
      setupSurveyCompleted: setupSurveyCompleted ?? this.setupSurveyCompleted,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is VisitorPreferences &&
      other.language == language &&
      other.textSize == textSize &&
      other.colorMode == colorMode &&
      other.voiceSpeed == voiceSpeed &&
      other.captionsOn == captionsOn &&
      other.setupSurveyCompleted == setupSurveyCompleted;

  @override
  int get hashCode => Object.hash(
    language,
    textSize,
    colorMode,
    voiceSpeed,
    captionsOn,
    setupSurveyCompleted,
  );
}

/// Where preferences are saved (architecture §5.1, Preferences Store).
abstract class PreferencesStore {
  Future<VisitorPreferences> load();
  Future<void> save(VisitorPreferences preferences);
}

/// Keeps preferences in memory only, for tests. Everything is lost when the
/// app restarts.
class InMemoryPreferencesStore implements PreferencesStore {
  InMemoryPreferencesStore([this._saved = const VisitorPreferences()]);

  VisitorPreferences _saved;

  @override
  Future<VisitorPreferences> load() async => _saved;

  @override
  Future<void> save(VisitorPreferences preferences) async {
    _saved = preferences;
  }
}

/// Shared preferences state (`KD-state-provider`). Every screen watches this,
/// so a confirmed change reaches every screen at once
/// (`FR-PREF-apply-everywhere`).
class Preferences extends ChangeNotifier {
  Preferences(this._store);

  final PreferencesStore _store;
  VisitorPreferences _current = const VisitorPreferences();

  VisitorPreferences get current => _current;

  /// Loads saved preferences. Call once at startup.
  Future<void> load() async {
    _current = await _store.load();
    notifyListeners();
  }

  /// Applies [preferences] to the whole app and saves them. Returns false if
  /// the save failed; they then last only while the app stays open.
  Future<bool> update(VisitorPreferences preferences) async {
    _current = preferences;
    var saved = true;
    try {
      await _store.save(preferences);
    } catch (error) {
      debugPrint('Preferences: cannot save: $error');
      saved = false;
    }
    notifyListeners();
    return saved;
  }

  /// Marks the setup survey as done with the answers given
  /// (`UC-PREF-first-launch-survey` step 6).
  Future<bool> completeSetupSurvey(VisitorPreferences answers) =>
      update(answers.copyWith(setupSurveyCompleted: true));

  /// Returns every preference to its default but keeps the survey-complete
  /// record (`UC-PREF-reset-preferences`). Saves first: returns false if the
  /// save failed, and then nothing has changed (5a).
  Future<bool> reset() async {
    final defaults = VisitorPreferences(
      setupSurveyCompleted: _current.setupSurveyCompleted,
    );
    try {
      await _store.save(defaults);
    } catch (error) {
      debugPrint('Preferences: cannot reset: $error');
      return false;
    }
    _current = defaults;
    notifyListeners();
    return true;
  }
}
