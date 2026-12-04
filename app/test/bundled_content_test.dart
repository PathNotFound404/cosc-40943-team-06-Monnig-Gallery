import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/theme.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

import '../tool/build_dark_map.dart' as dark_map;

/// An asset bundle holding the given files as text; any other key is missing.
class _MemoryBundle extends CachingAssetBundle {
  _MemoryBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final text = files[key];
    if (text == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BundledMeteoriteRepository', () {
    BundledMeteoriteRepository repo(String json) => BundledMeteoriteRepository(
      bundle: _MemoryBundle({BundledMeteoriteRepository.assetPath: json}),
    );

    test('reads SRS §7.2 fields and sorts by name', () async {
      final r = repo(
        jsonEncode([
          {
            'monnigNumber': 'M8',
            'meteoriteName': 'Toluca',
            'class': 'Iron',
            'group': 'IAB',
            'fall': false,
            'onDisplay': true,
            'description': {'en': 'Found before 1776.'},
            'images': ['assets/images/M8.png'],
          },
          {'monnigNumber': 'M398', 'meteoriteName': 'abbott'},
          {'meteoriteName': 'No number, so dropped'},
        ]),
      );

      final all = await r.getAll();
      expect(all.map((m) => m.monnigNumber), ['M398', 'M8']);

      final toluca = (await r.getByMonnigNumber('M8'))!;
      expect(toluca.meteoriteClass, 'Iron');
      expect(toluca.fall, isFalse);
      expect(toluca.descriptionFor('en'), 'Found before 1776.');
      expect(toluca.images, ['assets/images/M8.png']);

      final abbott = (await r.getByMonnigNumber('M398'))!;
      expect(abbott.onDisplay, isFalse);
      expect(abbott.meteoriteClass, isNull);

      expect((await r.getOnDisplay()).map((m) => m.monnigNumber), ['M8']);
      expect((await r.search('tol')).single.monnigNumber, 'M8');
    });

    // A missing or broken file is UC-DAT-browse-database 3a: see
    // test/collection/bundled_meteorite_repository_test.dart.
  });

  group('BundledGalleryRepository', () {
    BundledGalleryRepository repo(String rooms, String sections) =>
        BundledGalleryRepository(
          bundle: _MemoryBundle({
            BundledGalleryRepository.roomsPath: rooms,
            BundledGalleryRepository.sectionsPath: sections,
          }),
        );

    test('puts each section in its room, both in walking order', () async {
      final r = repo(
        jsonEncode([
          {'id': 'room-2', 'name': 'Room 2', 'order': 2},
          {'id': 'room-1', 'name': 'Room 1', 'order': 1},
        ]),
        jsonEncode([
          {'id': 'irons', 'roomId': 'room-1', 'name': 'Irons', 'order': 2},
          {
            'id': 'stones',
            'roomId': 'room-1',
            'name': 'Stones',
            'order': 1,
            'displays': [
              {'number': 6},
              {'number': 7},
            ],
          },
          {'id': 'impacts', 'roomId': 'room-2', 'name': 'Impacts', 'order': 1},
          {'id': 'orphan', 'roomId': 'room-9', 'name': 'Orphan', 'order': 1},
        ]),
      );

      final rooms = await r.getRooms();
      expect(rooms.map((x) => x.id), ['room-1', 'room-2']);
      expect(rooms.first.sections.map((s) => s.id), ['stones', 'irons']);
      expect(
        (await r.getSection('stones'))!.displays.map((d) => d.number),
        [6, 7],
      );
      expect(await r.getSection('orphan'), isNull);
    });

    test('a broken file throws ContentLoadException (map 3a)', () async {
      await expectLater(
        repo('oops', '[]').getRooms(),
        throwsA(isA<ContentLoadException>()),
      );
    });
  });

  // The files tool/build_content.dart generated, as the app bundles them.
  group('generated content', () {
    // meteorites.json: the full-collection test is in
    // test/collection/bundled_meteorite_repository_test.dart. Descriptions
    // are tested with UC-DAT-view-meteorite (dat.md, Open questions).

    test('rooms.json and sections.json hold the gallery layout', () async {
      final rooms = await BundledGalleryRepository().getRooms();
      expect(rooms.map((r) => r.id), ['room-1', 'room-2', 'room-3']);
      expect(rooms.first.sections.first.id, 'asteroids');
      expect(rooms.expand((r) => r.sections), hasLength(8));
    });

    // UC-TOUR-view-gallery-map, "Bundled content" in docs/design/tour.md.
    test('the map has an area for every room and section', () async {
      final repo = BundledGalleryRepository();
      final rooms = await repo.getRooms();
      final map = await repo.getMap();
      expect(map.canShow, isTrue);
      expect(map.entry, isNotNull);
      expect(map.exit, isNotNull);
      expect(map.theater?.area, isNotNull);

      final sections = rooms.expand((r) => r.sections).toList();
      expect(rooms.map((r) => r.order).toSet(), hasLength(rooms.length));
      for (final room in rooms) {
        expect(room.buttonArea, isNotNull, reason: room.id);
        expect(
          room.sections.map((s) => s.order).toSet(),
          hasLength(room.sections.length),
          reason: 'orders unique in ${room.id}',
        );
      }
      expect(sections.map((s) => s.id).toSet(), hasLength(sections.length));
      for (final s in sections) {
        expect(s.region, isNotNull, reason: s.id);
        final box = s.labelBox!;
        for (final corner in [
          box.topLeft,
          box.topRight,
          box.bottomLeft,
          box.bottomRight,
        ]) {
          // Just inside each corner, so a shared edge does not count.
          final p = corner + (box.center - corner) / 1000;
          expect(s.region!.contains(p), isTrue, reason: '${s.id} label box');
        }
      }

      // No two section regions or room buttons share a point.
      final areas = {
        for (final s in sections) s.id: s.region!,
        for (final r in rooms) r.id: r.buttonArea!,
      };
      for (var x = 0.5; x < map.size!.width; x += 5) {
        for (var y = 0.5; y < map.size!.height; y += 5) {
          final hits = areas.entries
              .where((e) => e.value.contains(ui.Offset(x, y)))
              .map((e) => e.key)
              .toList();
          expect(hits.length, lessThanOrEqualTo(1), reason: '$x, $y: $hits');
        }
      }
    });

    testWidgets('the map picture exists and is opaque white at its corners', (
      tester,
    ) async {
      final map = await BundledGalleryRepository().getMap();
      final bytes = File(map.picture!).readAsBytesSync();
      final image = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(bytes);
        return (await codec.getNextFrame()).image;
      });
      expect(image!.width, 2 * map.size!.width);
      expect(image.height, 2 * map.size!.height);
      final pixels = (await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      for (final (x, y) in [
        (0, 0),
        (image.width - 1, 0),
        (0, image.height - 1),
        (image.width - 1, image.height - 1),
      ]) {
        final i = (y * image.width + x) * 4;
        expect(
          [for (var k = 0; k < 4; k++) pixels.getUint8(i + k)],
          [255, 255, 255, 255],
          reason: 'pixel $x, $y',
        );
      }
    });

    test('the dark map picture is the light one as tool/build_dark_map.dart '
        'turns it, on the dark theme background', () async {
      final map = await BundledGalleryRepository().getMap();
      final light = dark_map.decodePng(File(map.picture!).readAsBytesSync());
      final dark = dark_map.decodePng(File(map.darkPicture!).readAsBytesSync());
      expect(
        listEquals(dark.pixels, dark_map.darkenPicture(light).pixels),
        isTrue,
        reason: 'run `dart run tool/build_dark_map.dart` and commit the output',
      );
      // The dark theme and the tool still agree, so the picture shows no box
      // and the names match its walls.
      final surface = AppTheme.dark.colorScheme.surface.toARGB32();
      expect(dark.pixels.first, surface);
      expect(dark_map.darkMapBackground, surface);
      expect(GalleryMapColors.dark.buttonFill.toARGB32(), surface);
      expect(
        GalleryMapColors.dark.label.toARGB32(),
        dark_map.darkMapColor(GalleryMapColors.standard.label.toARGB32()),
      );
    });
  });
}
