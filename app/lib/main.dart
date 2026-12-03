import 'package:flutter/material.dart';

import 'app/app.dart';
import 'collection/meteorite_repository.dart';
import 'preferences/preferences.dart';
import 'speech/speech_service.dart';
import 'tour/gallery_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Preferences and speech are still fakes: swap each for its real
  // implementation as the use cases are built (shared_preferences,
  // flutter_tts). Content comes from the bundled JSON (KD-bundled-content).
  final preferences = Preferences(InMemoryPreferencesStore());
  await preferences.load();

  runApp(
    MonnigApp(
      preferences: preferences,
      speech: FakeSpeechService(),
      meteorites: BundledMeteoriteRepository(),
      gallery: BundledGalleryRepository(),
    ),
  );
}
