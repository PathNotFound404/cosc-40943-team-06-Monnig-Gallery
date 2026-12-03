import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/collection/screens/meteorite_detail_screen.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/speech/listen_button.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:monnig_gallery/tour/screens/exhibit_screen.dart';
import 'package:monnig_gallery/tour/screens/gallery_map_screen.dart';
import 'package:monnig_gallery/tour/screens/room_screen.dart';
import 'package:monnig_gallery/tour/screens/section_screen.dart';

import 'tour_harness.dart';

const _room = Room(
  id: 'room-1',
  name: LocalizedText({'en': 'Room 1'}),
  order: 1,
);

/// Stones, with three displays: two meteorites in the database, one hidden
/// one, one that is not in the database, and an empty named display.
const _stones = Section(
  id: 'stones',
  name: 'Stones',
  order: 1,
  description: LocalizedText({'en': 'Stony meteorites.'}),
  displays: [
    Display(
      number: 6,
      meteorites: [
        DisplayedMeteorite(monnigNumber: 'M398'),
        DisplayedMeteorite(monnigNumber: 'M9999', name: 'Hidden'),
        DisplayedMeteorite(name: 'On loan from a museum'),
      ],
    ),
    Display(
      number: 7,
      meteorites: [DisplayedMeteorite(monnigNumber: 'M1431')],
    ),
    Display(name: 'Theater area'),
  ],
);

Widget _screen(Section section, {MeteoriteRepository? meteorites, Locale? locale, double textScale = 1}) =>
    tourApp(
      SectionScreen(room: _room, section: section),
      meteorites: meteorites,
      locale: locale ?? const Locale('en'),
      textScale: textScale,
    );

List<String?> _texts(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(of: find.byType(SectionScreen), matching: find.byType(Text)),
    )
    .map((t) => t.data)
    .toList();

void main() {
  testWidgets('main: name, room, description and displays in order, each '
      'with its meteorites; a display opens', (tester) async {
    await tester.pumpWidget(_screen(_stones));
    await tester.pumpAndSettle();
    expect(_texts(tester), [
      'Stones',
      'Room 1',
      'Stony meteorites.',
      'Display cases',
      'Display 6',
      'Abbott',
      'On loan from a museum',
      'Display 7',
      'NWA 5000',
      'Theater area',
    ]);

    await tester.tap(find.text('Display 7'));
    await tester.pumpAndSettle();
    final exhibit = tester.widget<ExhibitScreen>(find.byType(ExhibitScreen));
    expect(exhibit.display.number, 7);
    expect(exhibit.section.id, 'stones');
    expect(exhibit.room.id, 'room-1');
  });

  testWidgets('3a: a failing load shows the names, the message and try '
      'again; a retry that works shows the details', (tester) async {
    final meteorites = CountingMeteorites()
      ..error = const ContentLoadException('broken');
    await tester.pumpWidget(_screen(_stones, meteorites: meteorites));
    await tester.pumpAndSettle();
    expect(find.text('Stones'), findsOneWidget);
    expect(find.text('Room 1'), findsOneWidget);
    expect(find.text('This section could not be loaded.'), findsOneWidget);
    expect(find.text('Display 6'), findsNothing);
    expect(find.text('broken'), findsNothing);

    meteorites.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Abbott'), findsOneWidget);
  });

  testWidgets('3a: the other tabs still open', (tester) async {
    final meteorites = CountingMeteorites()
      ..error = const ContentLoadException('broken');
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
        meteorites: meteorites,
        gallery: FakeGalleryRepository(
          rooms: [
            Room(id: 'room-1', name: _room.name, order: 1, sections: [_stones]),
          ],
        ),
      ),
    );
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.widgetWithText(ListTile, 'Room 1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(ListTile, 'Room 1'));
    await _settle(tester);
    await tester.tap(find.text('Stones'));
    await _settle(tester);
    expect(find.text('This section could not be loaded.'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await _settle(tester);
    expect(find.text('Language'), findsWidgets);
  });

  testWidgets('3a: a result that arrives after the screen closes throws '
      'nothing', (tester) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      _screen(_stones, meteorites: _SlowMeteorites(gate.future)),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // The visitor leaves while the meteorites are still loading.
    await tester.pumpWidget(const SizedBox());
    gate.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('No listed numbers: the repository is never called, and the '
      'section shows even if a call would fail', (tester) async {
    final meteorites = CountingMeteorites()
      ..error = const ContentLoadException('broken');
    const plain = Section(
      id: 'impacts',
      name: 'Impacts',
      displays: [
        Display(number: 13),
        Display(
          number: 14,
          meteorites: [DisplayedMeteorite(name: 'A cast')],
        ),
      ],
    );
    await tester.pumpWidget(_screen(plain, meteorites: meteorites));
    expect(find.text('Display 13'), findsOneWidget, reason: 'no loading flash');
    expect(find.text('A cast'), findsOneWidget);
    expect(meteorites.calls, 0);
  });

  group('4a, language', () {
    for (final description in const [
      LocalizedText(),
      LocalizedText({'en': '   '}),
    ]) {
      testWidgets('no description shows the missing-field text', (
        tester,
      ) async {
        await tester.pumpWidget(
          _screen(
            Section(
              id: 's',
              name: 'Stones',
              description: LocalizedText.fromJson(description.texts),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('[NOT INDICATED]'), findsOneWidget);
        expect(find.byType(ListenButton), findsNothing);
      });
    }

    testWidgets('English only, in Spanish, is shown and marked', (
      tester,
    ) async {
      await tester.pumpWidget(_screen(_stones, locale: const Locale('es')));
      await tester.pumpAndSettle();
      expect(find.text('Stony meteorites.'), findsOneWidget);
      expect(find.text('Sin traducir'), findsOneWidget);
      expect(find.text('Stones'), findsOneWidget, reason: 'name unmarked');
      expect(find.byType(ListenButton), findsNothing);
    });
  });

  testWidgets('4b: no displays shows the name, room, description and the '
      'message', (tester) async {
    await tester.pumpWidget(
      _screen(
        const Section(
          id: 'new',
          name: 'New Acquisitions',
          description: LocalizedText({'en': 'Coming soon.'}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('New Acquisitions'), findsOneWidget);
    expect(find.text('Room 1'), findsOneWidget);
    expect(find.text('Coming soon.'), findsOneWidget);
    expect(find.text('No displays are listed for this section.'), findsOneWidget);
  });

  testWidgets('4c: a display with no meteorites is listed and opens', (
    tester,
  ) async {
    await tester.pumpWidget(_screen(_stones));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theater area'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ExhibitScreen>(find.byType(ExhibitScreen)).display.name,
      'Theater area',
    );
  });

  testWidgets('4d: a hidden one is not shown; one not in the database is '
      'shown and opens nothing', (tester) async {
    await tester.pumpWidget(_screen(_stones));
    await tester.pumpAndSettle();
    expect(find.text('Hidden'), findsNothing);
    expect(find.text('On loan from a museum'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('On loan from a museum'),
        matching: find.byType(ListTile),
      ),
      findsNothing,
      reason: 'plain text, not a button',
    );
    await tester.tap(find.text('On loan from a museum'));
    await tester.pumpAndSettle();
    expect(find.byType(MeteoriteDetailScreen), findsNothing);
  });

  testWidgets('5a, 6a: a meteorite opens with the returned record; Back '
      'keeps the place and nothing loads again', (tester) async {
    await usePhone(tester, size: const Size(360, 480));
    final meteorites = CountingMeteorites();
    await tester.pumpWidget(_screen(_stones, meteorites: meteorites));
    await tester.pumpAndSettle();
    final calls = meteorites.calls;

    final list = find.byType(Scrollable).first;
    await tester.drag(list, const Offset(0, -100));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(list).position.pixels;

    await tester.tap(find.text('NWA 5000'));
    await tester.pumpAndSettle();
    final detail = tester.widget<MeteoriteDetailScreen>(
      find.byType(MeteoriteDetailScreen),
    );
    expect(detail.meteorite.monnigNumber, 'M1431');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display 7'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels,
      offset,
    );
    // The only new lookup is the exhibit's own (it looks its one meteorite
    // up again, by design); the section did not reload.
    expect(meteorites.calls, calls + 1);
  });

  testWidgets('*a: Back goes to the room screen, or to the map', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(tourApp(const GalleryMapScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Room 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Impacts'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(RoomScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // A section tapped on the map: Back returns to the map, not a room.
    final mapView = tester.getRect(find.text('Collisions'));
    await tester.tapAt(mapView.center);
    await tester.pumpAndSettle();
    expect(find.byType(SectionScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(RoomScreen), findsNothing);
    expect(find.byType(SectionScreen), findsNothing);
  });

  testWidgets('*b: switching tabs and back keeps the section screen', (
    tester,
  ) async {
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
    await tester.scrollUntilVisible(
      find.widgetWithText(ListTile, 'Room 1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(ListTile, 'Room 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Irons'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Database'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(find.byType(SectionScreen), findsOneWidget);
    expect(find.text('Irons'), findsOneWidget);
  });

  testWidgets('Display names: "Display" and its number in both languages; '
      'a name is shown as it is', (tester) async {
    await tester.pumpWidget(_screen(_stones, locale: const Locale('es')));
    await tester.pumpAndSettle();
    expect(find.text('Vitrina 6'), findsOneWidget);
    expect(find.text('Theater area'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets('Text size, screen reader ($locale): no overflow with long '
        'names; each row that can be selected has one label', (tester) async {
      await usePhone(tester);
      final semantics = tester.ensureSemantics();
      const long = Section(
        id: 'long',
        name: 'Meteorites That Fell In Texas During The Twentieth Century',
        description: LocalizedText({
          'en': 'A long description of the section, word for word.',
        }),
        displays: [
          Display(name: 'The Very Long Named Display Case Of The Gallery'),
          Display(
            number: 7,
            meteorites: [DisplayedMeteorite(monnigNumber: 'M350')],
          ),
        ],
      );
      await tester.pumpWidget(
        _screen(long, locale: locale, textScale: largestTextScale),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Sikhote-Alin'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Sikhote-Alin')),
        containsSemantics(label: 'Sikhote-Alin', isButton: true, hasTapAction: true),
      );
      expect(find.bySemanticsLabel('Sikhote-Alin'), findsOneWidget);
      semantics.dispose();
    });
  }
}

/// Pumps long enough for page transitions, without waiting for a spinner to
/// stop.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Meteorites that answer only once [gate] completes.
class _SlowMeteorites with ListMeteoriteQueries {
  _SlowMeteorites(this.gate);

  final Future<void> gate;

  @override
  Future<List<Meteorite>> records() async {
    await gate;
    return sampleMeteorites;
  }
}
