import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/speech/listen_button.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:monnig_gallery/tour/screens/exhibit_screen.dart';
import 'package:monnig_gallery/tour/screens/section_screen.dart';
import 'package:provider/provider.dart';

import '../support/collection_harness.dart';
import 'tour_harness.dart';

const _room = Room(
  id: 'room-1',
  name: LocalizedText({'en': 'Room 1'}),
  order: 1,
);

const _display = Display(
  number: 6,
  description: LocalizedText({
    'en': 'Stones from space.',
    'es': 'Piedras del espacio.',
  }),
  meteorites: [DisplayedMeteorite(name: 'On loan from a museum')],
);

const _section = Section(id: 'stones', name: 'Stones', displays: [_display]);

/// Toluca and Sikhote-Alin are placed in Stones, display 6, by their
/// records. "In storage" is placed there too but is not on display.
const _placed = [
  Meteorite(
    monnigNumber: 'M8',
    meteoriteName: 'Toluca',
    onDisplay: true,
    section: 'stones',
    displayNumber: 6,
  ),
  Meteorite(
    monnigNumber: 'M2',
    meteoriteName: 'In storage',
    section: 'stones',
    displayNumber: 6,
  ),
  Meteorite(
    monnigNumber: 'M350',
    meteoriteName: 'Sikhote-Alin',
    onDisplay: true,
    section: 'stones',
    displayNumber: 6,
  ),
];

Widget _exhibit(
  Display display, {
  MeteoriteRepository? meteorites,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) => tourApp(
  ExhibitScreen(room: _room, section: _section, display: display),
  meteorites: meteorites ?? FakeMeteoriteRepository(_placed),
  locale: locale,
  textScale: textScale,
);

FakeSpeechService _speech(WidgetTester tester) => Provider.of<SpeechService>(
  tester.element(find.byType(ExhibitScreen)),
  listen: false,
) as FakeSpeechService;

void main() {
  testWidgets('main: name, room, section, description, meteorites in order '
      'with pictures; a meteorite opens with the returned record', (
    tester,
  ) async {
    await tester.pumpWidget(_exhibit(_display));
    await tester.pumpAndSettle();
    for (final text in [
      'Display 6',
      'Room 1',
      'Stones',
      'Stones from space.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final rows = [
      find.text('Sikhote-Alin'),
      find.text('Toluca'),
      find.text('On loan from a museum'),
    ];
    final tops = rows.map((f) => tester.getTopLeft(f).dy).toList();
    expect(tops, orderedEquals([...tops]..sort()));
    expect(
      find.bySemanticsLabel('No photo available'),
      findsNothing,
      reason: 'the picture adds no second label to the row',
    );

    await tester.tap(find.text('Sikhote-Alin'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<MeteoriteDetailScreen>(find.byType(MeteoriteDetailScreen))
          .meteorite
          .monnigNumber,
      'M350',
    );
  });

  testWidgets('2a: a failing load shows the message and try again; a retry '
      'that works shows the details; a late result is dropped', (tester) async {
    final meteorites = CountingMeteorites(_placed)
      ..error = const ContentLoadException('broken');
    await tester.pumpWidget(_exhibit(_display, meteorites: meteorites));
    await tester.pumpAndSettle();
    expect(find.text('This exhibit could not be loaded.'), findsOneWidget);
    expect(find.text('Display 6'), findsOneWidget);
    expect(find.text('broken'), findsNothing);

    meteorites.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Toluca'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('2a: an unexpected error also shows the message and try again, '
      'not an endless spinner', (tester) async {
    await tester.pumpWidget(
      _exhibit(_display, meteorites: _UnexpectedErrorMeteorites()),
    );
    await tester.pumpAndSettle();
    expect(find.text('This exhibit could not be loaded.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  group('3a', () {
    testWidgets('no description, or a blank one: missing-field text, no '
        'Listen', (tester) async {
      await tester.pumpWidget(
        _exhibit(
          Display(
            number: 13,
            description: LocalizedText.fromJson({'en': '  '}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('[NOT INDICATED]'), findsOneWidget);
      expect(find.byType(ListenButton), findsNothing);
    });

    testWidgets('English only, in Spanish: the text and the marker, no '
        'Listen', (tester) async {
      await tester.pumpWidget(
        _exhibit(
          const Display(
            number: 13,
            description: LocalizedText({'en': 'Impacts.'}),
          ),
          locale: const Locale('es'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Impacts.'), findsOneWidget);
      expect(find.text('Sin traducir'), findsOneWidget);
      expect(find.byType(ListenButton), findsNothing);
    });
  });

  testWidgets('4a: with no meteorites, the description and Listen, no '
      'heading, and no lookup', (tester) async {
    final meteorites = CountingMeteorites(_placed);
    await tester.pumpWidget(
      _exhibit(
        const Display(
          name: 'Theater area',
          description: LocalizedText({'en': 'Films about meteorites.'}),
        ),
        meteorites: meteorites,
      ),
    );
    expect(find.text('Films about meteorites.'), findsOneWidget);
    expect(find.byType(ListenButton), findsOneWidget);
    expect(find.text('Meteorites'), findsNothing);
    expect(meteorites.calls, 0);
  });

  testWidgets('4b: one not in the database is shown and opens nothing', (
    tester,
  ) async {
    await tester.pumpWidget(_exhibit(_display));
    await tester.pumpAndSettle();
    await tester.tap(find.text('On loan from a museum'));
    await tester.pumpAndSettle();
    expect(find.byType(MeteoriteDetailScreen), findsNothing);
  });

  testWidgets('4c: one that is not on display is not shown; none left '
      'looks like 4a', (tester) async {
    await tester.pumpWidget(_exhibit(_display));
    await tester.pumpAndSettle();
    expect(find.text('In storage'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _exhibit(
        const Display(number: 6),
        meteorites: FakeMeteoriteRepository(const [
          Meteorite(
            monnigNumber: 'M2',
            meteoriteName: 'In storage',
            section: 'stones',
            displayNumber: 6,
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Meteorites'), findsNothing);
  });

  testWidgets('5a: Listen reads exactly the description, in the selected '
      'language', (tester) async {
    await tester.pumpWidget(_exhibit(_display, locale: const Locale('es')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escuchar'));
    await tester.pumpAndSettle();
    final speech = _speech(tester);
    expect(speech.spoken.map((p) => p.text), ['Piedras del espacio.']);
    expect(speech.chooseVoiceCalls, ['es']);
  });

  testWidgets('5a, leaving: Back stops reading', (tester) async {
    await tester.pumpWidget(
      tourApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ExhibitScreen(
                  room: _room,
                  section: _section,
                  display: _display,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final speech = _speech(tester)..holdOpen = true;
    await tester.tap(find.text('Listen'));
    await tester.pumpAndSettle();
    expect(speech.spoken, isNotEmpty);
    final stopsBefore = speech.stopCount;
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(speech.stopCount, greaterThan(stopsBefore));
  });

  testWidgets('5a, leaving: opening a meteorite stops reading', (tester) async {
    await tester.pumpWidget(_exhibit(_display));
    await tester.pumpAndSettle();
    final speech = _speech(tester)..holdOpen = true;
    await tester.tap(find.text('Listen'));
    await tester.pumpAndSettle();
    expect(speech.spoken, isNotEmpty);
    final stopsBefore = speech.stopCount;
    await tester.tap(find.text('Toluca'));
    await tester.pumpAndSettle();
    expect(find.byType(MeteoriteDetailScreen), findsOneWidget);
    expect(speech.stopCount, greaterThan(stopsBefore));
  });

  testWidgets('5a, leaving: a tab switch stops reading', (tester) async {
    await pumpApp(
      tester,
      FakeMeteoriteRepository(_placed),
      gallery: FakeGalleryRepository(
        rooms: [
          Room(id: 'room-1', name: _room.name, order: 1, sections: [_section]),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(ListTile, 'Room 1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(ListTile, 'Room 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display 6'));
    await tester.pumpAndSettle();
    final speech = _speech(tester)..holdOpen = true;
    await tester.tap(find.text('Listen'));
    await tester.pumpAndSettle();
    expect(speech.spoken, isNotEmpty);
    final stopsBefore = speech.stopCount;
    await selectTab(tester, 'Settings');
    await tester.pumpAndSettle();
    expect(speech.stopCount, greaterThan(stopsBefore));
  });

  testWidgets('6a, *a: Back from a meteorite keeps the place without a '
      'reload; Back from the exhibit returns to the section', (tester) async {
    await usePhone(tester, size: const Size(360, 520));
    final meteorites = CountingMeteorites(_placed);
    await tester.pumpWidget(
      tourApp(
        const SectionScreen(room: _room, section: _section),
        meteorites: meteorites,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display 6'));
    await tester.pumpAndSettle();
    final calls = meteorites.calls;

    final list = find.descendant(
      of: find.byType(ExhibitScreen),
      matching: find.byType(Scrollable),
    );
    await tester.drag(list, const Offset(0, -80));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(list).position.pixels;

    await tester.tap(find.text('Toluca'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(list).position.pixels, offset);
    // The meteorite view reads its own record; the exhibit did not reload.
    expect(meteorites.calls, calls + 1);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SectionScreen), findsOneWidget);
    expect(find.byType(ExhibitScreen), findsNothing);
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets('Text size, screen reader ($locale)', (tester) async {
      await usePhone(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _exhibit(
          const Display(
            name: 'The Very Long Named Display Case Of The Whole Gallery',
            description: LocalizedText({
              'en': 'A long description, word for word, from the wall text.',
              'es': 'Una descripción larga, palabra por palabra.',
            }),
            // Sikhote-Alin is placed here by its record (`_placed`).
            number: 6,
          ),
          locale: locale,
          textScale: largestTextScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Sikhote-Alin'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Sikhote-Alin'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Sikhote-Alin')),
        containsSemantics(
          label: 'Sikhote-Alin',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  }
}

/// Meteorites whose load fails with something other than a
/// ContentLoadException, like a repository that does not wrap its errors.
class _UnexpectedErrorMeteorites with ListMeteoriteQueries {
  @override
  Future<List<Meteorite>> records() async => throw StateError('bug');
}
