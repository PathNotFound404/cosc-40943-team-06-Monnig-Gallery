import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/l10n/app_localizations.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/speech/listen_button.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/screens/exhibit_screen.dart';

void main() {
  // UC-TTS-listen-to-content PRE-2
  testWidgets('PRE-2: an exhibit with no description offers no Listen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExhibitScreen(
          room: Room(id: 'room', name: LocalizedText({'en': 'Room'})),
          section: Section(id: 'section', name: 'Section'),
          display: Display(number: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ListenButton), findsNothing);
  });
}
