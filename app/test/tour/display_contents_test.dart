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
    const display = Display(
      number: 6,
      meteorites: [
        DisplayedMeteorite(monnigNumber: 'M350', name: 'Old label'),
        DisplayedMeteorite(name: 'Gift from a visitor'),
        DisplayedMeteorite(monnigNumber: 'M9999', name: 'Hidden one'),
        DisplayedMeteorite(monnigNumber: 'M8'),
      ],
    );

    test(
      'order kept, hidden dropped, unnumbered kept, record name used',
      () async {
        final rows = await DisplayContents.resolve(
          display,
          FakeMeteoriteRepository(),
        );
        expect(rows.map((r) => r.name), [
          'Sikhote-Alin',
          'Gift from a visitor',
          'Toluca',
        ]);
        expect(rows[0].meteorite!.monnigNumber, 'M350');
        expect(rows[1].meteorite, isNull, reason: 'not in the database (4d)');
      },
    );

    test('a display that lists no numbers asks for nothing', () async {
      final meteorites = CountingMeteorites();
      const plain = Display(
        number: 13,
        meteorites: [DisplayedMeteorite(name: 'A cast')],
      );
      expect(plain.listsNumbers, isFalse);
      expect(DisplayContents.withoutLookup(plain).single.name, 'A cast');
      expect(meteorites.calls, 0);
    });

    test('every one hidden looks like no meteorites', () async {
      const allHidden = Display(
        number: 2,
        meteorites: [DisplayedMeteorite(monnigNumber: 'M1')],
      );
      expect(
        await DisplayContents.resolve(allHidden, FakeMeteoriteRepository()),
        isEmpty,
      );
    });

    test('a load failure is passed on as ContentLoadException', () async {
      final meteorites = CountingMeteorites()
        ..error = const ContentLoadException('broken');
      await expectLater(
        DisplayContents.resolve(display, meteorites),
        throwsA(isA<ContentLoadException>()),
      );
    });
  });

  group('ROB-no-crash-on-bad-data: displays and their meteorites', () {
    test('a monnigNumber given as a JSON number is read as text', () {
      expect(
        DisplayedMeteorite.fromJson({'monnigNumber': 398})!.monnigNumber,
        '398',
      );
    });

    test('an unreadable monnigNumber leaves the entry out', () {
      expect(
        DisplayedMeteorite.fromJson({
          'name': 'Would show a hidden meteorite',
          'monnigNumber': ['M1'],
        }),
        isNull,
      );
      expect(DisplayedMeteorite.fromJson({'name': ' '}), isNull);
      expect(DisplayedMeteorite.fromJson('M8'), isNull);
    });

    test('a display needs a number or a name', () {
      expect(Display.fromJson({'name': 'Theater area'})!.number, isNull);
      expect(Display.fromJson({'number': '13'}), isNull);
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
      expect(d.meteorites.map((m) => m.name), ['Kept', '']);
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
  test(
    'bundled content: every listed meteorite exists, numbers are unique',
    () async {
      final rooms = await BundledGalleryRepository().getRooms();
      final sections = rooms.expand((r) => r.sections).toList();
      final displays = sections.expand((s) => s.displays).toList();
      expect(displays, isNotEmpty);

      final numbers = displays.map((d) => d.number).nonNulls.toList();
      expect(numbers.toSet(), hasLength(numbers.length));
      expect(sections.map((s) => s.id).toSet(), hasLength(sections.length));

      final meteorites = BundledMeteoriteRepository();
      for (final m in displays.expand((d) => d.meteorites)) {
        final number = m.monnigNumber;
        if (number == null) continue;
        final Meteorite? found = await meteorites.getByMonnigNumber(number);
        expect(
          found,
          isNotNull,
          reason: '$number is listed but not in meteorites.json',
        );
      }
    },
  );
}
