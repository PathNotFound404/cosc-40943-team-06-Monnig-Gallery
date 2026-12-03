import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/theme.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:provider/provider.dart';

/// "Largest text" in docs/design/tour.md: the largest size the app offers
/// (Extra large, 1.5) on a device text scale of 2.0.
const largestTextScale = 1.5 * 2.0;

/// A 360-wide phone, the width the design's numbers are checked at.
Future<void> usePhone(
  WidgetTester tester, {
  Size size = const Size(360, 800),
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
}

/// [home] inside the app's providers, theme and localizations, without the
/// tab bar, so a single screen can be tested.
Widget tourApp(
  Widget home, {
  GalleryRepository? gallery,
  MeteoriteRepository? meteorites,
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1,
}) {
  return MultiProvider(
    providers: [
      Provider<GalleryRepository>.value(
        value: gallery ?? FakeGalleryRepository(),
      ),
      Provider<MeteoriteRepository>.value(
        value: meteorites ?? FakeMeteoriteRepository(),
      ),
      ChangeNotifierProvider<SpeechService>(create: (_) => FakeSpeechService()),
      // Loaded in the screen's language, as the app's own Preferences are.
      ChangeNotifierProvider<Preferences>(
        lazy: false,
        create: (_) => Preferences(
          InMemoryPreferencesStore(
            VisitorPreferences(
              language: locale.languageCode == 'es'
                  ? AppLanguage.spanish
                  : AppLanguage.english,
            ),
          ),
        )..load(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// Meteorites that count lookups and can be made to fail, then recover.
class CountingMeteorites with ListMeteoriteQueries {
  CountingMeteorites([List<Meteorite>? meteorites])
    : _meteorites = meteorites ?? sampleMeteorites;

  final List<Meteorite> _meteorites;
  ContentLoadException? error;
  int calls = 0;

  @override
  Future<List<Meteorite>> records() async {
    calls++;
    if (error != null) throw error!;
    return _meteorites;
  }
}
