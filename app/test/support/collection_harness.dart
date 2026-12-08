// Shared setup for the Collection widget tests (architecture §8.2.10): the
// real app with fakes, and a meteorite repository the test can control.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/favorites.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/speech/interruption_listener.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

/// A meteorite repository whose answers the test controls.
///
/// - [fail]: the next loads throw [ContentLoadException] (3a).
/// - [hold]: each next load waits until it is released: [release] lets
///   every held load answer, oldest first; [releaseLatest] and
///   [releaseOldest] let one answer, so a test can finish loads out of order.
/// - [getAllCalls]: how many times a screen asked for the list.
class ControllableMeteoriteRepository with ListMeteoriteQueries {
  ControllableMeteoriteRepository(List<Meteorite> meteorites)
    : _meteorites = List<Meteorite>.unmodifiable(
        <Meteorite>[...meteorites]..sort(Meteorite.compareForList),
      );

  final List<Meteorite> _meteorites;
  bool fail = false;
  bool hold = false;
  int getAllCalls = 0;
  final List<Completer<void>> _gates = [];

  /// How many loads are waiting to be released.
  int get heldLoads => _gates.length;

  /// Lets every held load answer, oldest first.
  void release() {
    while (_gates.isNotEmpty) {
      releaseOldest();
    }
  }

  /// Lets the oldest held load answer.
  void releaseOldest() => _gates.removeAt(0).complete();

  /// Lets the newest held load answer.
  void releaseLatest() => _gates.removeLast().complete();

  @override
  Future<List<Meteorite>> getAll() {
    getAllCalls++;
    return records();
  }

  @override
  Future<List<Meteorite>> records() async {
    if (hold) {
      final gate = Completer<void>();
      _gates.add(gate);
      await gate.future;
    }
    if (fail) throw const ContentLoadException('test');
    return _meteorites;
  }
}

/// [count] meteorites named "Meteorite 0000" to "Meteorite 2999", so their
/// sort order is their number order.
List<Meteorite> syntheticMeteorites(int count) => [
  for (var i = 0; i < count; i++)
    Meteorite(
      monnigNumber: 'M$i.1',
      meteoriteName: 'Meteorite ${i.toString().padLeft(4, '0')}',
    ),
];

/// Pumps the whole app, past the survey, with [meteorites] as the content
/// and [gallery] (by default the fake gallery) as the tour.
///
/// [favorites] is the device's favorites store; by default an empty one. A
/// test that pumps again with the same store sees a new launch (POST-3).
///
/// Every test that needs the whole app builds it here, so a change to
/// [MonnigApp]'s arguments is made once.
Future<void> pumpApp(
  WidgetTester tester,
  MeteoriteRepository meteorites, {
  AppLanguage language = AppLanguage.english,
  TextSize textSize = TextSize.medium,
  GalleryRepository? gallery,
  FavoritesStore? favorites,
}) async {
  final preferences = Preferences(
    InMemoryPreferencesStore(
      VisitorPreferences(
        language: language,
        textSize: textSize,
        setupSurveyCompleted: true,
      ),
    ),
  );
  await preferences.load();
  final saved = Favorites(favorites ?? InMemoryFavoritesStore());
  await saved.load();
  await tester.pumpWidget(
    MonnigApp(
      preferences: preferences,
      favorites: saved,
      speech: FakeSpeechService(),
      interruptions: FakeAudioInterruptions(),
      meteorites: meteorites,
      gallery: gallery ?? FakeGalleryRepository(),
    ),
  );
  await tester.pump();
}

/// Selects a tab of the Home screen by its label.
Future<void> selectTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pump();
}
