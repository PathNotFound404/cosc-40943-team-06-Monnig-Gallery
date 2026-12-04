import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:monnig_gallery/tour/screens/exhibit_screen.dart';
import 'package:monnig_gallery/tour/screens/gallery_map_screen.dart';
import 'package:monnig_gallery/tour/screens/self_guided_tour_screen.dart';

import 'tour_harness.dart';

/// What the screen reader was asked to announce.
List<String> recordAnnouncements(WidgetTester tester) {
  final log = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      final m = message as Map;
      if (m['type'] == 'announce') log.add((m['data'] as Map)['message']);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return log;
}

/// The tour on its own, remembering what it reports, as the Map tab does.
class _Session {
  String? last;

  Widget tour({
    GalleryRepository? gallery,
    MeteoriteRepository? meteorites,
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => tourApp(
    SelfGuidedTourScreen(
      lastSectionId: last,
      onSectionViewed: (id) => last = id,
    ),
    gallery: gallery,
    meteorites: meteorites,
    locale: locale,
    textScale: textScale,
  );
}

Future<void> _tapControl(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _pumpWholeApp(WidgetTester tester) async {
  // A phone, so the Database list's rows fit under its title.
  await usePhone(tester);
  final preferences = Preferences(
    InMemoryPreferencesStore(
      const VisitorPreferences(setupSurveyCompleted: true),
    ),
  );
  await preferences.load();
  await tester.pumpWidget(
    MonnigApp(
      preferences: preferences,
      speech: FakeSpeechService(),
      meteorites: FakeMeteoriteRepository(),
      gallery: FakeGalleryRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

const _sections = [
  'Asteroids',
  'History',
  'Stones',
  'Irons',
  'Stony Irons',
  'Impacts',
  'Collisions',
  'Texas Meteorites',
];

void main() {
  testWidgets('main: the first section with its place; Next visits all '
      'eight; Finish, the end, and Return Home', (tester) async {
    await usePhone(tester);
    await tester.pumpWidget(
      tourApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SelfGuidedTourScreen()),
            ),
            child: const Text('Home'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Room 1, section 1 of 5'), findsOneWidget);

    final seen = <String>[];
    for (var i = 0; i < _sections.length; i++) {
      seen.add(_sections.firstWhere((s) => find.text(s).evaluate().isNotEmpty));
      await _tapControl(tester, i == _sections.length - 1 ? 'Finish' : 'Next');
    }
    expect(seen, _sections);
    expect(find.text('You have reached the end of the tour.'), findsOneWidget);

    await _tapControl(tester, 'Return Home');
    expect(find.byType(SelfGuidedTourScreen), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Step 6: "You are entering" only after Next into a new room', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(_Session().tour());
    await tester.pumpAndSettle();
    expect(find.textContaining('You are entering'), findsNothing);
    for (var i = 0; i < 5; i++) {
      await _tapControl(tester, 'Next');
    }
    expect(find.text('Impacts'), findsOneWidget);
    expect(find.text('You are entering Room 2'), findsOneWidget);
    expect(find.text('Room 2, section 1 of 2'), findsOneWidget);

    await _tapControl(tester, 'Next');
    expect(find.textContaining('You are entering'), findsNothing);
    await _tapControl(tester, 'Previous');
    await _tapControl(tester, 'Previous');
    expect(find.text('Stony Irons'), findsOneWidget);
    expect(find.textContaining('You are entering'), findsNothing);
  });

  testWidgets('2a: message and try again; a retry that works starts the tour', (
    tester,
  ) async {
    final gallery = FakeGalleryRepository(
      error: const ContentLoadException('broken'),
    );
    await tester.pumpWidget(_Session().tour(gallery: gallery));
    await tester.pumpAndSettle();
    expect(find.text('The tour could not be loaded.'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    gallery.error = null;
    await _tapControl(tester, 'Try again');
    expect(find.text('Asteroids'), findsOneWidget);
  });

  testWidgets('2a: the other tabs still open', (tester) async {
    await _pumpWholeApp(tester);
    await tester.tap(find.text('Start self-guided tour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Database'));
    await tester.pumpAndSettle();
    expect(find.text('Toluca'), findsOneWidget);
  });

  for (final rooms in [
    const <Room>[],
    const [Room(id: 'r', name: LocalizedText({'en': 'Room 1'}))],
  ]) {
    testWidgets('2b: no sections at all (${rooms.length} rooms)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _Session().tour(gallery: FakeGalleryRepository(rooms: rooms)),
      );
      await tester.pumpAndSettle();
      expect(find.text('The tour is not available.'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
      expect(find.text('Previous'), findsNothing);
    });
  }

  testWidgets('4a: a display and a meteorite open; Back finds the same '
      'section', (tester) async {
    await usePhone(tester);
    final gallery = FakeGalleryRepository(
      rooms: const [
        Room(
          id: 'room-1',
          name: LocalizedText({'en': 'Room 1'}),
          order: 1,
          sections: [
            Section(id: 'a', name: 'Asteroids', order: 1),
            Section(
              id: 'b',
              name: 'History',
              order: 2,
              displays: [
                // Toluca is placed here by its record (below).
                Display(number: 4),
              ],
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      _Session().tour(
        gallery: gallery,
        meteorites: FakeMeteoriteRepository(const [
          Meteorite(
            monnigNumber: 'M8',
            meteoriteName: 'Toluca',
            onDisplay: true,
            section: 'b',
            displayNumber: 4,
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    await _tapControl(tester, 'Next');
    await _tapControl(tester, 'Display 4');
    expect(find.byType(ExhibitScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tapControl(tester, 'Toluca');
    expect(find.byType(MeteoriteDetailScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Room 1, section 2 of 2'), findsOneWidget);
  });

  testWidgets('5a: Previous goes back, across rooms; disabled at the first', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(_Session().tour());
    await tester.pumpAndSettle();
    final previous = find.widgetWithText(OutlinedButton, 'Previous');
    expect(tester.widget<OutlinedButton>(previous).onPressed, isNull);
    for (var i = 0; i < 5; i++) {
      await _tapControl(tester, 'Next');
    }
    await _tapControl(tester, 'Previous');
    expect(find.text('Stony Irons'), findsOneWidget);
  });

  testWidgets('5b: the list shows rooms with sections in order, marks the '
      'current one, and a choice shows it', (tester) async {
    await usePhone(tester);
    await tester.pumpWidget(_Session().tour());
    await tester.pumpAndSettle();
    await _tapControl(tester, 'Next');
    await tester.tap(find.byTooltip('Choose a section'));
    await tester.pumpAndSettle();
    expect(find.text('Rooms and sections'), findsOneWidget);
    for (final name in ['Room 1', 'Room 2', 'Room 3', ..._sections]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'History'),
        matching: find.text('Current section'),
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Collisions'), 100);
    await _tapControl(tester, 'Collisions');
    expect(find.text('Room 2, section 2 of 2'), findsOneWidget);
    expect(find.textContaining('You are entering'), findsNothing);
  });

  group('*a', () {
    testWidgets('leaving by Back and starting again offers to resume; '
        'resume and start over both work', (tester) async {
      await usePhone(tester);
      final session = _Session();
      await tester.pumpWidget(session.tour());
      await tester.pumpAndSettle();
      await _tapControl(tester, 'Next');
      await _tapControl(tester, 'Next');
      expect(session.last, 'stones');

      // Leave, then start again.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(session.tour());
      await tester.pumpAndSettle();
      expect(find.text('You were last at Stones.'), findsOneWidget);
      await _tapControl(tester, 'Resume the tour');
      expect(find.text('Room 1, section 3 of 5'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(session.tour());
      await tester.pumpAndSettle();
      await _tapControl(tester, 'Start from the beginning');
      expect(find.text('Room 1, section 1 of 5'), findsOneWidget);
    });

    testWidgets('no offer after a finished tour, or when the last section '
        'was the first; leaving at the offer keeps it', (tester) async {
      await usePhone(tester);
      final session = _Session()..last = 'asteroids';
      await tester.pumpWidget(session.tour());
      await tester.pumpAndSettle();
      expect(find.textContaining('You were last at'), findsNothing);

      session.last = 'irons';
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(session.tour());
      await tester.pumpAndSettle();
      expect(find.text('You were last at Irons.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox()); // leaves at the offer
      expect(session.last, 'irons');

      session.last = 'collisions';
      await tester.pumpWidget(session.tour());
      await tester.pumpAndSettle();
      await _tapControl(tester, 'Resume the tour');
      await _tapControl(tester, 'Next');
      await _tapControl(tester, 'Finish');
      expect(session.last, isNull, reason: 'finishing forgets');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(session.tour());
      await tester.pumpAndSettle();
      expect(find.textContaining('You were last at'), findsNothing);
      expect(find.text('Room 1, section 1 of 5'), findsOneWidget);
    });

    testWidgets('in the app: a new session makes no offer; switching tabs '
        'keeps the tour; selecting the Map tab leaves it', (tester) async {
      await usePhone(tester);
      await _pumpWholeApp(tester);
      await tester.tap(find.text('Start self-guided tour'));
      await tester.pumpAndSettle();
      expect(find.textContaining('You were last at'), findsNothing);
      await _tapControl(tester, 'Next');
      await _tapControl(tester, 'Next');

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      expect(find.text('Room 1, section 3 of 5'), findsOneWidget);

      await tester.tap(find.text('Map')); // the Map tab again: leaves
      await tester.pumpAndSettle();
      expect(find.byType(SelfGuidedTourScreen), findsNothing);
      expect(find.byType(GalleryMapScreen), findsOneWidget);
      await tester.tap(find.text('Start self-guided tour'));
      await tester.pumpAndSettle();
      expect(find.text('You were last at Stones.'), findsOneWidget);
    });
  });

  testWidgets('A section that fails to load shows its error inside the '
      'tour, and Next still works', (tester) async {
    await usePhone(tester);
    final meteorites = CountingMeteorites()
      ..error = const ContentLoadException('broken');
    final gallery = FakeGalleryRepository(
      rooms: const [
        Room(
          id: 'room-1',
          name: LocalizedText({'en': 'Room 1'}),
          order: 1,
          sections: [
            Section(
              id: 'a',
              name: 'Asteroids',
              order: 1,
              displays: [
                // A numbered display looks its meteorites up.
                Display(number: 2),
              ],
            ),
            Section(id: 'b', name: 'History', order: 2),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      _Session().tour(gallery: gallery, meteorites: meteorites),
    );
    await tester.pumpAndSettle();
    expect(find.text('This section could not be loaded.'), findsOneWidget);
    await _tapControl(tester, 'Next');
    expect(find.text('History'), findsOneWidget);
  });

  testWidgets('Language: controls, place line and messages in Spanish', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(_Session().tour(locale: const Locale('es')));
    await tester.pumpAndSettle();
    expect(find.text('Room 1, sección 1 de 5'), findsOneWidget);
    expect(find.text('Siguiente'), findsOneWidget);
    expect(find.text('Anterior'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await _tapControl(tester, 'Siguiente');
    }
    expect(find.text('Está entrando en Room 2'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets('Text size, screen reader ($locale): no overflow; one label '
        'each; each section, the offer and the end are announced', (
      tester,
    ) async {
      await usePhone(tester, size: const Size(360, 640));
      final announced = recordAnnouncements(tester);
      final semantics = tester.ensureSemantics();
      final session = _Session()..last = 'texas-meteorites';
      await tester.pumpWidget(
        session.tour(locale: locale, textScale: largestTextScale),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(announced, hasLength(1), reason: 'the resume offer');

      final resume = locale.languageCode == 'es'
          ? 'Continuar el recorrido'
          : 'Resume the tour';
      await tester.scrollUntilVisible(
        find.text(resume),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(resume));
      await tester.pumpAndSettle();
      await tester.tap(find.text(resume));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(announced.last, contains('Texas Meteorites'));

      final finish = locale.languageCode == 'es' ? 'Terminar' : 'Finish';
      final button = find.text(finish);
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.bySemanticsLabel(finish), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(announced, hasLength(3), reason: 'offer, section, end');
      semantics.dispose();
    });
  }

  testWidgets('Each section shown is announced, the first one included', (
    tester,
  ) async {
    final announced = recordAnnouncements(tester);
    await tester.pumpWidget(_Session().tour());
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await _tapControl(tester, 'Next');
    }
    expect(announced.first, 'Room 1, section 1 of 5. Asteroids');
    expect(
      announced.last,
      'You are entering Room 2. Room 2, section 1 of 2. Impacts',
    );
    expect(announced, hasLength(6));
  });
}

