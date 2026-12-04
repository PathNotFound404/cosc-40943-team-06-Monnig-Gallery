import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preferences.dart';

/// The Preferences Store on the device (`DI-preferences-on-device`). All
/// preferences are one record, so a save writes all of them or none.
class SharedPreferencesStore implements PreferencesStore {
  SharedPreferencesStore([SharedPreferencesAsync? storage])
    : _storage = storage ?? SharedPreferencesAsync();

  static const key = 'visitorPreferences';

  final SharedPreferencesAsync _storage;

  /// Never throws. A missing or unreadable record, or survey-complete flag,
  /// gives the defaults. A single bad field takes its own default.
  @override
  Future<VisitorPreferences> load() async {
    const defaults = VisitorPreferences();
    try {
      final text = await _storage.getString(key);
      if (text == null) return defaults;
      final record = jsonDecode(text);
      if (record is! Map || record['setupSurveyCompleted'] is! bool) {
        return defaults;
      }
      final speed = record['voiceSpeed'];
      final captions = record['captionsOn'];
      return VisitorPreferences(
        language: _byName(
          AppLanguage.values,
          record['language'],
          defaults.language,
        ),
        textSize: _byName(
          TextSize.values,
          record['textSize'],
          defaults.textSize,
        ),
        colorMode: _byName(
          ColorMode.values,
          record['colorMode'],
          defaults.colorMode,
        ),
        voiceSpeed: speed is num && voiceSpeeds.contains(speed)
            ? speed.toDouble()
            : defaults.voiceSpeed,
        captionsOn: captions is bool ? captions : defaults.captionsOn,
        setupSurveyCompleted: record['setupSurveyCompleted'] as bool,
      );
    } catch (error) {
      debugPrint('SharedPreferencesStore: cannot read preferences: $error');
      return defaults;
    }
  }

  /// Throws if the write fails.
  @override
  Future<void> save(VisitorPreferences preferences) => _storage.setString(
    key,
    jsonEncode({
      'language': preferences.language.name,
      'textSize': preferences.textSize.name,
      'colorMode': preferences.colorMode.name,
      'voiceSpeed': preferences.voiceSpeed,
      'captionsOn': preferences.captionsOn,
      'setupSurveyCompleted': preferences.setupSurveyCompleted,
    }),
  );

  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.where((v) => v.name == name).firstOrNull ?? fallback;
}
