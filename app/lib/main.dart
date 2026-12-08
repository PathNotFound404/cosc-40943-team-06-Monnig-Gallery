import 'package:flutter/material.dart';

import 'app/app.dart';
import 'collection/favorites.dart';
import 'collection/meteorite_repository.dart';
import 'collection/shared_preferences_favorites_store.dart';
import 'preferences/preferences.dart';
import 'preferences/shared_preferences_store.dart';
import 'speech/flutter_tts_speech_service.dart';
import 'speech/interruption_listener.dart';
import 'tour/gallery_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Speech uses the device engine (KD-flutter-tts) and content comes from the
  // bundled JSON (KD-bundled-content).
  final preferences = Preferences(SharedPreferencesStore());
  await preferences.load();
  // Favorites have their own store, apart from preferences (OI-41).
  final favorites = Favorites(SharedPreferencesFavoritesStore());
  await favorites.load();

  runApp(
    MonnigApp(
      preferences: preferences,
      favorites: favorites,
      speech: FlutterTtsSpeechService(),
      interruptions: DeviceAudioInterruptions(),
      meteorites: BundledMeteoriteRepository(),
      gallery: BundledGalleryRepository(),
    ),
  );
}
