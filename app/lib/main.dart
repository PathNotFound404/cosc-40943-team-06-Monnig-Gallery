import 'package:flutter/material.dart';

import 'app/app.dart';
import 'collection/meteorite_repository.dart';
import 'preferences/preferences.dart';
import 'preferences/shared_preferences_store.dart';
import 'speech/speech_service.dart';
import 'tour/gallery_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Speech is still a fake: swap it for flutter_tts when its use case is
  // built. Content comes from the bundled JSON (KD-bundled-content).
  final preferences = Preferences(SharedPreferencesStore());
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
