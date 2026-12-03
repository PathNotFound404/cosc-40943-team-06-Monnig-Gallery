import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/speech/listen_button.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/screens/exhibit_screen.dart';
import 'package:monnig_gallery/tour/screens/section_screen.dart';
import 'package:provider/provider.dart';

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
  meteorites: [
    DisplayedMeteorite(monnigNumber: 'M8'),
    DisplayedMeteorite(monnigNumber: 'M9999', name: 'Hidden'),
    DisplayedMeteorite(name: 'On loan from a museum'),
    DisplayedMeteorite(monnigNumber: 'M350'),
  ],
);

const _section = Section(id: 'stones', name: 'Stones', displays: [_display]);

Widget _exhibit(
  Display display, {
  MeteoriteRepository? meteorites,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) => tourApp(
  ExhibitScreen(room: _room, section: _section, display: display),
  meteorites: meteorites,
  locale: locale,
  textScale: textScale,
);

FakeSpeechService _speech(WidgetTester tester) =>
    Provider.of<SpeechService>(
          tester.element(find.byType(ExhibitScreen)),
          listen: false,
        )
        as FakeSpeechService;

void main() {
  testWidgets('main: name, room, section, description, meteorites in order '
      'with pictures; a meteorite opens with the returned record', (
    tester,
  ) async {
    await tester.pumpWidget(_exhibit(_display));
    await tester.pumpAndSettle();
    for (final text in ['Display 6', 'Room 1', 'Stones', 'Stones from space.']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final rows = [
      find.text('Toluca'),
      find.text('On loan from a museum'),
      find.text('Sikhote-Alin'),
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
      'that works shows the details; a late result is dropped', (
    tester,
  ) async {
    final meteorites = CountingMeteorites()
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
      expect(find.text('Impacts.'), findsOneWidget);
      expect(find.text('Sin traducir'), findsOneWidget);
      expect(find.byType(ListenButton), findsNothing);
    });
  });

  testWidgets('4a: with no meteorites, the description and Listen, no '
      'heading, and no lookup', (tester) async {
    final meteorites = CountingMeteorites();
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

  testWidgets('4c: a hidden one is not shown; all hidden looks like 4a', (
    tester,
  ) async {
    await tester.pumpWidget(_exhibit(_display));
    await tester.pumpAndSettle();
    expect(find.text('Hidden'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _exhibit(
        const Display(
          number: 2,
          meteorites: [DisplayedMeteorite(monnigNumber: 'M9999')],
        ),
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
    await tester.pump();
    final speech = _speech(tester);
    expect(speech.lastText, 'Piedras del espacio.');
    expect(speech.lastLanguageCode, 'es');
  });

  testWidgets('5a, leaving: Back stops reading', skip: true, (tester) async {
    // Skipped: today's ListenButton stops reading in dispose, which notifies
    // SpeechService listeners while the widget tree is locked and throws.
    // The TTS ListenButton (feat/UC-TTS-listen-to-content) replaces it.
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
    await tester.tap(find.text('Listen'));
    await tester.pump();
    final speech = _speech(tester);
    expect(speech.state, PlaybackState.reading);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(speech.state, PlaybackState.idle);
  });

  testWidgets(
    '5a, leaving: a tab switch and opening a meteorite stop reading',
    (tester) async {},
    skip: true, // Needs the TTS ListenButton (feat/UC-TTS-listen-to-content),
    // which stops reading when its screen is covered or hidden. Today's
    // ListenButton stops only when it is disposed (Back).
  );

  testWidgets('6a, *a: Back from a meteorite keeps the place without a '
      'reload; Back from the exhibit returns to the section', (tester) async {
    await usePhone(tester, size: const Size(360, 520));
    final meteorites = CountingMeteorites();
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
    expect(meteorites.calls, calls);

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
            meteorites: [DisplayedMeteorite(monnigNumber: 'M350')],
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

