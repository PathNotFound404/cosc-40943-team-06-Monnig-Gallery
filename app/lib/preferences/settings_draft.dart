import 'package:flutter/foundation.dart';

import 'preferences.dart';

/// The Settings values not yet saved. Kept outside the screen so the app
/// shell can ask whether leaving would lose them.
class SettingsDraft extends ChangeNotifier {
  SettingsDraft(this._preferences);

  final Preferences _preferences;
  VisitorPreferences? _draft;

  /// What Settings shows: the draft, or else the values in effect.
  VisitorPreferences get values => _draft ?? _preferences.current;

  /// Whether the draft differs from the values in effect.
  bool get isDirty => values != _preferences.current;

  void change(VisitorPreferences preferences) {
    _draft = preferences;
    notifyListeners();
  }

  void discard() {
    _draft = null;
    notifyListeners();
  }
}
