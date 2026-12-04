// Shared setup for the Collection widget tests (architecture §8.2.10): the
// real app with fakes, and a meteorite repository the test can control.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

/// A meteorite repository whose answers the test controls.
///
/// - [fail]: the next loads throw [ContentLoadException] (3a).
/// - [hold]: the next load waits until [release] is called.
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
  Completer<void>? _gate;

  /// Lets a held load answer.
  void release() => _gate?.complete();

  @override
  Future<List<Meteorite>> getAll() {
    getAllCalls++;
    return records();
  }

  @override
  Future<List<Meteorite>> records() async {
    if (hold) {
      _gate = Completer<void>();
      await _gate!.future;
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

/// A phone the size of the team's emulator (Pixel, 411 × 914) instead of the
/// test's 800 × 600, for tests that expect every row of a short list to be
/// built under the screen's title.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

/// Pumps the whole app, past the survey, with [meteorites] as the content.
Future<void> pumpApp(
  WidgetTester tester,
  MeteoriteRepository meteorites, {
  AppLanguage language = AppLanguage.english,
  TextSize textSize = TextSize.medium,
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
  await tester.pumpWidget(
    MonnigApp(
      preferences: preferences,
      speech: FakeSpeechService(),
      meteorites: meteorites,
      gallery: FakeGalleryRepository(),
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
