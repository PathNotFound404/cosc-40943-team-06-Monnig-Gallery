import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

const start = VisitorPreferences(setupSurveyCompleted: true);

class RecordingStore extends InMemoryPreferencesStore {
  RecordingStore([super.saved = start]);

  int writes = 0;
  bool failWrites = false;

  /// While set, a save does not finish until this completes.
  Completer<void>? hold;

  @override
  Future<void> save(VisitorPreferences preferences) async {
    if (failWrites) throw Exception('storage full');
    writes++;
    await hold?.future;
    await super.save(preferences);
  }
}

class App {
  App([VisitorPreferences saved = start]) : this.on(RecordingStore(saved));

  /// An app on [deviceStore].
  App.on(this.deviceStore, [FavoritesStore? favoritesStore])
    : favoritesStore = favoritesStore ?? InMemoryFavoritesStore();

  final PreferencesStore deviceStore;

  /// The device's favorites, kept apart from preferences (`OI-41`).
  final FavoritesStore favoritesStore;
  RecordingStore get store => deviceStore as RecordingStore;

  /// A new launch on the same device.
  App relaunch() => App.on(deviceStore, favoritesStore);

  late final preferences = Preferences(deviceStore);
  late final favorites = Favorites(favoritesStore);
  final speech = FakeSpeechService();

  Future<void> pump(WidgetTester tester) async {
    await preferences.load();
    await favorites.load();
    await tester.pumpWidget(
      MonnigApp(
        preferences: preferences,
        favorites: favorites,
        speech: speech,
        meteorites: FakeMeteoriteRepository(),
        gallery: FakeGalleryRepository(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Taps [text], scrolling to it first.
Future<void> tap(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Brightness brightnessAt(WidgetTester tester, Finder finder) =>
    Theme.of(tester.element(finder)).brightness;
