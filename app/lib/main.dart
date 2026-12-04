import 'package:flutter/material.dart';

import 'app/app.dart';
import 'collection/meteorite_repository.dart';
import 'preferences/preferences.dart';
import 'speech/flutter_tts_speech_service.dart';
import 'speech/interruption_listener.dart';
import 'tour/gallery_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Preferences are still a fake: swap in shared_preferences when its use
  // case is built. Speech uses the device engine (KD-flutter-tts) and content
  // comes from the bundled JSON (KD-bundled-content).
  final preferences = Preferences(InMemoryPreferencesStore());
  await preferences.load();

  runApp(
    MonnigApp(
      preferences: preferences,
      speech: FlutterTtsSpeechService(),
      interruptions: DeviceAudioInterruptions(),
      meteorites: BundledMeteoriteRepository(),
      gallery: BundledGalleryRepository(),
    ),
  );
}
