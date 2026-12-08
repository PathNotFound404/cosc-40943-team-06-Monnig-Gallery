import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/speech/interruption_listener.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

void main() {
  testWidgets(
    'a visitor who finished the survey in Spanish sees the Spanish tabs '
    'and can browse the fake collection',
    (tester) async {
      final preferences = Preferences(
        InMemoryPreferencesStore(
          const VisitorPreferences(
            language: AppLanguage.spanish,
            setupSurveyCompleted: true,
          ),
        ),
      );
      await preferences.load();

      await tester.pumpWidget(
        MonnigApp(
          preferences: preferences,
          favorites: Favorites(InMemoryFavoritesStore()),
          speech: FakeSpeechService(),
          interruptions: FakeAudioInterruptions(),
          meteorites: FakeMeteoriteRepository(),
          gallery: FakeGalleryRepository(),
        ),
      );
      await tester.pumpAndSettle();

      // Bottom navigation, in Spanish.
      expect(find.text('Mapa'), findsWidgets);
      expect(find.text('Base de datos'), findsOneWidget);
      expect(find.text('Ajustes'), findsOneWidget);

      // The Database tab lists meteorites from the fake repository.
      await tester.tap(find.text('Base de datos'));
      await tester.pumpAndSettle();
      expect(find.text('Toluca'), findsOneWidget);
    },
  );
}
