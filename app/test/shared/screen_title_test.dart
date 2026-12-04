// Screen titles wrap at the top of the page instead of being cut off with
// "…" in the app bar, at the largest text size and in Spanish.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/shared/placeholder_page.dart';
import 'package:monnig_gallery/shared/screen_title.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

import '../support/collection_harness.dart';

/// [title] is in the page, not the app bar, shown whole on more than one
/// line, and heard as a heading that names the screen.
void _expectWrappedTitle(WidgetTester tester, String title) {
  final finder = find.text(title);
  expect(finder, findsOneWidget);
  expect(
    find.descendant(of: find.byType(AppBar), matching: finder),
    findsNothing,
  );
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  expect(paragraph.didExceedMaxLines, isFalse);
  final lineHeight = paragraph.getFullHeightForCaret(
    const TextPosition(offset: 0),
  );
  expect(paragraph.size.height, greaterThan(lineHeight * 1.5));
  expect(
    tester.getSemantics(finder),
    matchesSemantics(label: title, isHeader: true, namesRoute: true),
  );
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('a placeholder screen shows its title wrapped in the page', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final semantics = tester.ensureSemantics();
    const title = 'Un título de pantalla bastante largo para una sola línea';
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(TextSize.extraLarge.scale)),
          child: child!,
        ),
        home: const PlaceholderPage(title: title, useCases: ['UC-X']),
      ),
    );

    _expectWrappedTitle(tester, title);
    semantics.dispose();
  });

  testWidgets('the Database screen shows its title wrapped in the page, '
      'with Filter still in the app bar', (tester) async {
    usePhoneScreen(tester);
    final semantics = tester.ensureSemantics();
    await pumpApp(
      tester,
      ControllableMeteoriteRepository(syntheticMeteorites(3)),
      language: AppLanguage.spanish,
      textSize: TextSize.extraLarge,
    );
    await selectTab(tester, 'Base de datos');
    await tester.pumpAndSettle();

    _expectWrappedTitle(tester, 'Base de datos de meteoritos');
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.filter_list),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('the survey shows each step title wrapped in the page', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final semantics = tester.ensureSemantics();
    final preferences = Preferences(
      InMemoryPreferencesStore(const VisitorPreferences()),
    );
    await preferences.load();
    await tester.pumpWidget(
      MonnigApp(
        preferences: preferences,
        speech: FakeSpeechService(),
        meteorites: FakeMeteoriteRepository(),
        gallery: FakeGalleryRepository(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ScreenTitle), findsOneWidget);

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muy grande'));
    await tester.pumpAndSettle();

    _expectWrappedTitle(tester, 'Elige cómo se ve la aplicación');
    semantics.dispose();
  });
}
