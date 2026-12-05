// The setup survey previews the chosen color mode on itself, headings
// included (`UC-PREF-first-launch-survey`, "Live preview").
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/theme.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/preferences/screens/setup_survey_screen.dart';
import 'package:provider/provider.dart';

/// The first-launch survey on its own, in the light app theme. It is not
/// built through MonnigApp, so a change to the app's arguments leaves this
/// test alone.
Future<void> pumpFirstLaunch(WidgetTester tester) async {
  final preferences = Preferences(
    InMemoryPreferencesStore(const VisitorPreferences()),
  );
  await preferences.load();
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: preferences,
      child: MaterialApp(
        theme: AppTheme.light,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const SetupSurveyScreen(mode: SurveyMode.firstLaunch),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The color a heading of the display step is drawn in.
Color? headingColor(WidgetTester tester, String heading) =>
    tester.widget<Text>(find.text(heading)).style?.color;

/// The heading color of the theme the survey is previewing.
Color? previewHeadingColor(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(RadioListTile<ColorMode>).first))
        .textTheme
        .titleMedium
        ?.color;

void main() {
  testWidgets('the display step headings follow the previewed color mode', (
    tester,
  ) async {
    await pumpFirstLaunch(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    for (final mode in ['Dark', 'Light']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();

      final expected = previewHeadingColor(tester);
      expect(headingColor(tester, 'Text size'), expected, reason: mode);
      expect(headingColor(tester, 'Color mode'), expected, reason: mode);
    }
  });
}
