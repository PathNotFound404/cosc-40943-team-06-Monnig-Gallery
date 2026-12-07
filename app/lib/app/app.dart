import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../collection/favorites.dart';
import '../collection/meteorite_repository.dart';
import '../l10n/app_localizations.dart';
import '../preferences/preferences.dart';
import '../preferences/screens/setup_survey_screen.dart';
import '../preferences/settings_draft.dart';
import '../speech/interruption_listener.dart';
import '../speech/speech_service.dart';
import '../tour/gallery_repository.dart';
import 'home_shell.dart';
import 'theme.dart';

/// The root widget. Every shared service is passed in, so tests can hand it
/// fakes (architecture §8.2.10), and provided to the whole app
/// (`KD-state-provider`).
class MonnigApp extends StatelessWidget {
  const MonnigApp({
    super.key,
    required this.preferences,
    required this.favorites,
    required this.speech,
    this.interruptions,
    required this.meteorites,
    required this.gallery,
  });

  final Preferences preferences;

  /// The visitor's favorite meteorites (`UC-DAT-save-favorite`), already
  /// loaded.
  final Favorites favorites;
  final SpeechService speech;

  /// The device's audio interruptions. Tests may leave it out: Listen then
  /// just reads, with no interruption handling. `main.dart` always passes it.
  final AudioInterruptions? interruptions;
  final MeteoriteRepository meteorites;
  final GalleryRepository gallery;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: favorites),
        Provider<SpeechService>.value(value: speech),
        if (interruptions case final audio?)
          Provider<AudioInterruptions>.value(value: audio),
        Provider<MeteoriteRepository>.value(value: meteorites),
        Provider<GalleryRepository>.value(value: gallery),
      ],
      child: const _PreferencesApp(),
    );
  }
}

/// Applies the visitor's preferences to every screen
/// (`FR-PREF-apply-everywhere`): language, color mode and text size.
class _PreferencesApp extends StatelessWidget {
  const _PreferencesApp();

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>().current;
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: prefs.colorMode == ColorMode.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      locale: Locale(prefs.language.code),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) =>
          applyTextSize(context, prefs.textSize, child!),
      home: prefs.setupSurveyCompleted
          ? ChangeNotifierProvider(
              create: (context) => SettingsDraft(context.read<Preferences>()),
              child: const HomeShell(),
            )
          : const SetupSurveyScreen(mode: SurveyMode.firstLaunch),
    );
  }
}

/// Scales all text by the visitor's text size, on top of the device setting.
/// The device scale is read from the view, so nesting never scales twice.
Widget applyTextSize(BuildContext context, TextSize size, Widget child) {
  final media = MediaQuery.of(context);
  final deviceScale = MediaQueryData.fromView(View.of(context)).textScaler
      .scale(1);
  return MediaQuery(
    data: media.copyWith(
      textScaler: TextScaler.linear(deviceScale * size.scale),
    ),
    child: child,
  );
}
