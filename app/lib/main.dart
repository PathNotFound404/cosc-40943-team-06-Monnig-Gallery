import 'package:flutter/material.dart';

import 'app/app.dart';
import 'collection/meteorite_repository.dart';
import 'preferences/preferences.dart';
import 'speech/speech_service.dart';
import 'tour/gallery_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Everything is fake for now: swap each for its real implementation as the
  // use cases are built (shared_preferences, flutter_tts, bundled JSON).
  final preferences = Preferences(InMemoryPreferencesStore());
  await preferences.load();

  runApp(
    MonnigApp(
      preferences: preferences,
      speech: FakeSpeechService(),
      meteorites: FakeMeteoriteRepository(),
      gallery: FakeGalleryRepository(),
    ),
  );
}
