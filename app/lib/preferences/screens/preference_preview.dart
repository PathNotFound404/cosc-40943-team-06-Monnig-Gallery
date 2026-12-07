import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../preferences.dart';

/// Shows its subtree in the language, color mode and text size of
/// [preferences], leaving the rest of the app unchanged. The setup survey and
/// Settings use it to preview choices before they are saved.
class PreferencePreview extends StatelessWidget {
  const PreferencePreview({
    super.key,
    required this.preferences,
    required this.builder,
  });

  final VisitorPreferences preferences;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      locale: Locale(preferences.language.code),
      child: Theme(
        data: preferences.colorMode == ColorMode.dark
            ? AppTheme.dark
            : AppTheme.light,
        child: Builder(
          builder: (context) => applyTextSize(
            context,
            preferences.textSize,
            Builder(builder: builder),
          ),
        ),
      ),
    );
  }
}
