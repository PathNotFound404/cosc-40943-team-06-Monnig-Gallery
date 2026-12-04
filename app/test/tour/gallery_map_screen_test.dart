import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/speech/speech_service.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:monnig_gallery/tour/screens/gallery_map_screen.dart';
import 'package:monnig_gallery/tour/screens/gallery_map_view.dart';
import 'package:monnig_gallery/tour/screens/room_screen.dart';
import 'package:monnig_gallery/tour/screens/section_screen.dart';

import 'tour_harness.dart';

const _notShown =
    'The map could not be shown. Choose a room from the list below.';

/// A gallery whose map is not read until [release] is called.
class _HeldMap extends FakeGalleryRepository {
  final _gate = Completer<void>();

  void release() => _gate.complete();

  @override
  Future<GalleryMap> getMap() async {
    await _gate.future;
    return super.getMap();
  }
}

/// Taps the map at [point], in map units.
Future<void> tapMap(WidgetTester tester, Offset point) async {
  final rect = tester.getRect(find.byType(GalleryMapView));
  await tester.tapAt(rect.topLeft + point * (rect.width / 1470));
  await tester.pumpAndSettle();
}

/// The whole app, with its tab bar, on [gallery].
Future<void> pumpWholeApp(
  WidgetTester tester,
  GalleryRepository gallery,
) async {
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
      gallery: gallery,
    ),
  );
  await tester.pumpAndSettle();
}

Room _room(
  String id,
  LocalizedText name, {
  LocalizedText description = const LocalizedText(),
  List<Section>? sections,
}) => Room(
  id: id,
  name: name,
  order: 1,
  description: description,
  sections: sections ?? const [Section(id: 'stones', name: 'Stones')],
);

void main() {
  testWidgets('main: a room button opens its room, then a section', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(tourApp(const GalleryMapScreen()));
    await tester.pumpAndSettle();

    await tapMap(tester, sampleRooms.first.buttonArea!.bounds.center);
    expect(find.byType(RoomScreen), findsOneWidget);
    final names = tester
        .widgetList<ListTile>(
          find.descendant(
            of: find.byType(RoomScreen),
            matching: find.byType(ListTile),
          ),
        )
        .map((t) => (t.title! as Text).data)
        .toList();
    expect(names, ['Asteroids', 'History', 'Stones', 'Irons', 'Stony Irons']);

    await tester.tap(find.text('Irons'));
    await tester.pumpAndSettle();
    final section = tester.widget<SectionScreen>(find.byType(SectionScreen));
    expect(section.section.id, 'irons');
    expect(section.room.id, 'room-1');
  });

  testWidgets('main, 4a1: a row of the list under the map opens its room', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(tourApp(const GalleryMapScreen()));
    await tester.pumpAndSettle();
    final row = find.widgetWithText(ListTile, 'Room 3');
    await tester.scrollUntilVisible(row, 200);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Texas Meteorites'), findsOneWidget);
  });

  testWidgets('3a: message and try again; a retry that works shows the map; '
      'the other tabs still open', (tester) async {
    final gallery = FakeGalleryRepository(
      error: const ContentLoadException('broken'),
    );
    await pumpWholeApp(tester, gallery);
    expect(find.text('The gallery map could not be loaded.'), findsOneWidget);
    expect(find.byType(GalleryMapView), findsNothing);
    expect(find.text('broken'), findsNothing, reason: 'no exception text');

    await tester.tap(find.text('Database'));
    await tester.pumpAndSettle();
    expect(find.text('Toluca'), findsOneWidget);
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();

    gallery.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryMapView), findsOneWidget);
    expect(find.text('Asteroids'), findsOneWidget);
  });

  testWidgets('3b: with no picture, the message and the list; a row opens', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(
      tourApp(
        const GalleryMapScreen(),
        gallery: FakeGalleryRepository(map: GalleryMap.none),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(_notShown), findsOneWidget);
    expect(find.text('Asteroids'), findsNothing, reason: 'no map label');
    expect(find.widgetWithText(ListTile, 'Room 1'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Room 2'));
    await tester.pumpAndSettle();
    expect(find.text('Collisions'), findsOneWidget);
  });

  testWidgets('step 2: the map and the rooms are read at once', (tester) async {
    await usePhone(tester);
    final gallery = _HeldMap();
    await tester.pumpWidget(
      tourApp(const GalleryMapScreen(), gallery: gallery),
    );
    await tester.pump();
    expect(gallery.roomLoads, 1, reason: 'not waiting for the map');
    expect(find.byType(GalleryMapView), findsNothing);

    gallery.release();
    await tester.pumpAndSettle();
    expect(find.byType(GalleryMapView), findsOneWidget);
    expect(gallery.roomLoads, 1);
  });

  testWidgets('3c: with no rooms, "not available" and no map', (tester) async {
    await tester.pumpWidget(
      tourApp(
        const GalleryMapScreen(),
        gallery: FakeGalleryRepository(rooms: const []),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('The gallery map is not available.'), findsOneWidget);
    expect(find.byType(GalleryMapView), findsNothing);
    expect(find.text(_notShown), findsNothing);
  });

  group('room screen', () {
    testWidgets('6a: no description shows the missing-field text', (
      tester,
    ) async {
      await tester.pumpWidget(
        tourApp(RoomScreen(room: _room('r', const LocalizedText({'en': 'Room 1'})))),
      );
      expect(find.text('[NOT INDICATED]'), findsOneWidget);
    });

    testWidgets('6a: English only, in Spanish, is marked not translated', (
      tester,
    ) async {
      await tester.pumpWidget(
        tourApp(
          RoomScreen(
            room: _room(
              'r',
              const LocalizedText({'en': 'Room 1'}),
              description: const LocalizedText({'en': 'Meteorites from space.'}),
            ),
          ),
          locale: const Locale('es'),
        ),
      );
      expect(find.text('Meteorites from space.'), findsOneWidget);
      expect(find.text('Sin traducir'), findsOneWidget);
      expect(find.text('Room 1'), findsOneWidget);
      expect(
        find.text('Sin traducir'),
        findsOneWidget,
        reason: 'the name is never marked',
      );
    });

    testWidgets('6b: a room with no sections says so', (tester) async {
      await tester.pumpWidget(
        tourApp(
          RoomScreen(
            room: _room(
              'r',
              const LocalizedText({'en': 'Room 4'}),
              description: const LocalizedText({'en': 'Empty for now.'}),
              sections: const [],
            ),
          ),
        ),
      );
      expect(find.text('Room 4'), findsOneWidget);
      expect(find.text('Empty for now.'), findsOneWidget);
      expect(find.text('No sections are listed for this room.'), findsOneWidget);
    });
  });

  testWidgets('6d, 8a: Back keeps each screen\'s place, and nothing reloads', (
    tester,
  ) async {
    await usePhone(tester, size: const Size(360, 500));
    final gallery = FakeGalleryRepository();
    await tester.pumpWidget(
      tourApp(const GalleryMapScreen(), gallery: gallery),
    );
    await tester.pumpAndSettle();

    final list = find.byType(Scrollable).first;
    await tester.drag(list, const Offset(0, -150));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(list).position.pixels;
    expect(offset, greaterThan(0));

    await tester.tap(find.widgetWithText(ListTile, 'Room 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stones'));
    await tester.pumpAndSettle();
    expect(find.byType(SectionScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(RoomScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels,
      offset,
    );
    expect(gallery.roomLoads, 1);
  });

  testWidgets('5b: Back from a section opened on the map returns to the map', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(tourApp(const GalleryMapScreen()));
    await tester.pumpAndSettle();
    await tapMap(tester, const Offset(900, 650)); // Collisions
    expect(
      tester.widget<SectionScreen>(find.byType(SectionScreen)).section.id,
      'collisions',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(GalleryMapView), findsOneWidget);
    expect(find.byType(RoomScreen), findsNothing);
  });

  testWidgets('*a: switching tabs and back keeps the Map tab\'s place', (
    tester,
  ) async {
    await usePhone(tester, size: const Size(360, 500));
    final gallery = FakeGalleryRepository();
    await pumpWholeApp(tester, gallery);
    final list = find.byType(Scrollable).first;
    await tester.drag(list, const Offset(0, -150));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(list).position.pixels;

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels,
      offset,
    );
    expect(gallery.roomLoads, 1);
  });

  testWidgets('Language: Spanish messages, landmarks and names; a language '
      'change with the map loaded changes them', (tester) async {
    await usePhone(tester);
    final gallery = FakeGalleryRepository(
      rooms: [
        Room(
          id: 'room-1',
          name: const LocalizedText({'en': 'Room 1', 'es': 'Sala 1'}),
          order: 1,
          buttonArea: sampleRooms[0].buttonArea,
          sections: sampleRooms[0].sections,
        ),
        sampleRooms[1],
      ],
    );
    Widget app(Locale locale) =>
        tourApp(const GalleryMapScreen(), gallery: gallery, locale: locale);

    await tester.pumpWidget(app(const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Room 1'), findsWidgets);
    expect(find.text('Entry'), findsOneWidget);

    await tester.pumpWidget(app(const Locale('es')));
    await tester.pumpAndSettle();
    expect(find.text('Sala 1'), findsWidgets);
    expect(find.text('Room 1'), findsNothing);
    expect(find.text('Room 2'), findsWidgets, reason: 'English name kept');
    expect(find.text('Sin traducir'), findsNothing, reason: 'names unmarked');
    expect(find.text('Entrada'), findsOneWidget);
    expect(find.text('Salida'), findsOneWidget);
    expect(find.text('Teatro'), findsOneWidget);
    expect(find.text('Asteroids'), findsOneWidget, reason: 'stored English');
    expect(find.text('Salas'), findsOneWidget);
    expect(gallery.roomLoads, 1, reason: 'no reload for a language change');

    await tester.pumpWidget(
      tourApp(
        const GalleryMapScreen(),
        gallery: FakeGalleryRepository(rooms: const []),
        locale: const Locale('es'),
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('Language: the 3a and 3c messages in Spanish', (tester) async {
    await tester.pumpWidget(
      tourApp(
        const GalleryMapScreen(),
        gallery: FakeGalleryRepository(error: const ContentLoadException(1)),
        locale: const Locale('es'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo cargar el mapa de la galería.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    testWidgets('4a, text size: no overflow at the largest text ($locale)', (
      tester,
    ) async {
      await usePhone(tester);
      const longName = LocalizedText({
        'en': 'The Oscar E. Monnig Room of Extraordinary Meteorites',
        'es': 'La Sala Oscar E. Monnig de Meteoritos Extraordinarios',
      });
      final gallery = FakeGalleryRepository(
        rooms: [
          Room(
            id: 'room-1',
            name: longName,
            order: 1,
            description: const LocalizedText({'en': 'A description.'}),
            buttonArea: sampleRooms[0].buttonArea,
            sections: sampleRooms[0].sections,
          ),
          ...sampleRooms.skip(1),
        ],
      );
      await tester.pumpWidget(
        tourApp(
          const GalleryMapScreen(),
          gallery: gallery,
          locale: locale,
          textScale: largestTextScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final name = longName.pick(locale.languageCode)!.text;
      final row = find.widgetWithText(ListTile, name);
      await tester.scrollUntilVisible(row, 300);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final heading = find.descendant(
        of: find.byType(RoomScreen),
        matching: find.text(name),
      );
      expect(tester.getSize(heading).height, greaterThan(60), reason: 'wraps');
      expect(tester.widget<Text>(heading).maxLines, isNull);
    });
  }
}
