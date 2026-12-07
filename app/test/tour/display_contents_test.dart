import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/tour/display_contents.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

import 'tour_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DisplayContents', () {
    const stones = Section(
      id: 'stones',
      name: 'Stones',
      displays: [
        Display(
          number: 6,
          meteorites: [DisplayedMeteorite(name: 'Gift from a visitor')],
        ),
        Display(number: 7),
        Display(name: 'Theater area'),
      ],
    );
    const records = [
      Meteorite(
        monnigNumber: 'M8',
        meteoriteName: 'Toluca',
        onDisplay: true,
        section: 'stones',
        displayNumber: 6,
      ),
      Meteorite(
        monnigNumber: 'M398',
        meteoriteName: 'Abbott',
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
        monnigNumber: 'M3',
        meteoriteName: 'Same number, other section',
        onDisplay: true,
        section: 'irons',
        displayNumber: 6,
      ),
      Meteorite(
        monnigNumber: 'M4',
        meteoriteName: 'On display, not placed',
        onDisplay: true,
      ),
      Meteorite(
        monnigNumber: 'M1431',
        meteoriteName: 'NWA 5000',
        onDisplay: true,
        section: 'stones',
        displayNumber: 7,
      ),
    ];

    test('records placed here, in list order, then the ones not in the '
        'database by name', () async {
      final rows = await DisplayContents.resolve(
        stones,
        stones.displays.first,
        FakeMeteoriteRepository(records),
      );
      expect(rows.map((r) => r.name), [
        'Abbott',
        'Toluca',
        'Gift from a visitor',
      ]);
      expect(rows[0].meteorite!.monnigNumber, 'M398');
      expect(rows[2].meteorite, isNull, reason: 'not in the database (4d)');
    });

    test('a whole section is resolved from one request', () async {
      final meteorites = CountingMeteorites(records);
      final rows = await DisplayContents.resolveSection(stones, meteorites);
      expect(rows.map((r) => r.map((row) => row.name).toList()), [
        ['Abbott', 'Toluca', 'Gift from a visitor'],
        ['NWA 5000'],
        <String>[],
      ]);
      expect(meteorites.calls, 1);
    });

    test('a display with no number asks for nothing', () async {
      final meteorites = CountingMeteorites(records);
      const cast = Display(
        name: 'Cast corner',
        meteorites: [DisplayedMeteorite(name: 'A cast')],
      );
      expect(DisplayContents.needsLookup(cast), isFalse);
      expect(DisplayContents.withoutLookup(cast).single.name, 'A cast');
      final rows = await DisplayContents.resolve(stones, cast, meteorites);
      expect(rows.single.name, 'A cast');
      expect(meteorites.calls, 0);
    });

    test('a display nothing is placed in looks like no meteorites', () async {
      const empty = Section(
        id: 'asteroids',
        name: 'Asteroids',
        displays: [Display(number: 2)],
      );
      expect(
        await DisplayContents.resolve(
          empty,
          empty.displays.single,
          FakeMeteoriteRepository(records),
        ),
        isEmpty,
      );
    });

    test('a load failure is passed on as ContentLoadException', () async {
      final meteorites = CountingMeteorites()
        ..error = const ContentLoadException('broken');
      await expectLater(
        DisplayContents.resolve(stones, stones.displays.first, meteorites),
        throwsA(isA<ContentLoadException>()),
      );
    });
  });

  group('ROB-no-crash-on-bad-data: displays and their meteorites', () {
    test('an entry with a monnigNumber, of any type, is left out: its own '
        'record places it', () {
      for (final number in const <Object>[
        'M8',
        398,
        ['M1'],
      ]) {
        expect(
          DisplayedMeteorite.fromJson({
            'name': 'Could show a hidden meteorite',
            'monnigNumber': number,
          }),
          isNull,
        );
      }
      expect(DisplayedMeteorite.fromJson({'name': ' '}), isNull);
      expect(DisplayedMeteorite.fromJson('M8'), isNull);
      expect(DisplayedMeteorite.fromJson({'name': ' A cast '})!.name, 'A cast');
    });

    test('section and displayNumber are read from a meteorite record', () {
      Meteorite read(Object? section, Object? number) => Meteorite.fromJson({
        'monnigNumber': 'M1',
        'section': section,
        'displayNumber': number,
      });
      expect(read('stones', 6).section, 'stones');
      expect(read('stones', 6).displayNumber, 6);
      expect(read(null, '7').displayNumber, 7);
      expect(read(null, 8.0).displayNumber, 8);
      expect(read(null, 8.5).displayNumber, isNull);
      expect(read(['x'], 'six').section, isNull);
      expect(read(['x'], 'six').displayNumber, isNull);
    });

    test('a display needs a number or a name', () {
      expect(Display.fromJson({'name': 'Theater area'})!.number, isNull);
      // A number written as text counts, as in the meteorite records.
      expect(Display.fromJson({'number': '13'})!.number, 13);
      expect(Display.fromJson({'number': 'thirteen'}), isNull);
      expect(Display.fromJson({'meteorites': []}), isNull);
      final d = Display.fromJson({
        'number': 13,
        'description': {'en': 'Impacts.'},
        'meteorites': [
          {'name': 'Kept'},
          7,
          {'monnigNumber': 'M8'},
        ],
      })!;
      expect(d.meteorites.map((m) => m.name), ['Kept']);
      expect(d.description.pick('en')!.text, 'Impacts.');
    });

    test('wrongly typed displays and descriptions never throw', () {
      final s = Section.fromJson({
        'id': 'x',
        'displays': [
          {'number': 1},
          'not a display',
          {'number': 2, 'meteorites': 'many'},
        ],
        'description': 42,
      });
      expect(s.displays.map((d) => d.number), [1, 2]);
      expect(s.displays.last.meteorites, isEmpty);
      expect(s.description.isEmpty, isTrue);
    });
  });

  // UC-TOUR-browse-gallery-section, "Bundled content" in docs/design/tour.md.
  test('bundled content: every meteorite on display is in a display the '
      'tour shows, and sections.json places no meteorite itself', () async {
    final rooms = await BundledGalleryRepository().getRooms();
    final sections = rooms.expand((r) => r.sections).toList();
    final displays = sections.expand((s) => s.displays).toList();
    expect(displays, isNotEmpty);

    final numbers = displays.map((d) => d.number).nonNulls.toList();
    expect(numbers.toSet(), hasLength(numbers.length));
    expect(sections.map((s) => s.id).toSet(), hasLength(sections.length));

    final shown = {
      for (final s in sections)
        for (final d in s.displays)
          if (d.number != null) '${s.id} ${d.number}',
    };
    final onDisplay = await BundledMeteoriteRepository().getOnDisplay();
    expect(onDisplay, isNotEmpty);
    for (final m in onDisplay) {
      expect(
        shown,
        contains('${m.section} ${m.displayNumber}'),
        reason:
            '${m.monnigNumber} is on display in section ${m.section}, '
            'display ${m.displayNumber}, which sections.json does not have',
      );
    }

    // Raw file, because the model leaves such entries out.
    final raw = await rootBundle.loadString(
      BundledGalleryRepository.sectionsPath,
    );
    expect(
      raw.contains('"monnigNumber"'),
      isFalse,
      reason:
          'a meteorite in the database is placed by its own record in '
          'meteorites.json (section, displayNumber), not in sections.json',
    );
  });
}
