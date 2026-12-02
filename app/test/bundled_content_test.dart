import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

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

    test('a missing or broken file gives an empty collection', () async {
      expect(await repo('not json').getAll(), isEmpty);
      expect(await repo('{"not": "a list"}').getAll(), isEmpty);
      final missing = BundledMeteoriteRepository(bundle: _MemoryBundle({}));
      expect(await missing.getAll(), isEmpty);
    });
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
            'displayNumbers': [6, 7],
          },
          {'id': 'impacts', 'roomId': 'room-2', 'name': 'Impacts', 'order': 1},
          {'id': 'orphan', 'roomId': 'room-9', 'name': 'Orphan', 'order': 1},
        ]),
      );

      final rooms = await r.getRooms();
      expect(rooms.map((x) => x.id), ['room-1', 'room-2']);
      expect(rooms.first.sections.map((s) => s.id), ['stones', 'irons']);
      expect((await r.getSection('stones'))!.displayNumbers, [6, 7]);
      expect(await r.getSection('orphan'), isNull);
    });

    test('a broken file gives no rooms', () async {
      expect(await repo('oops', '[]').getRooms(), isEmpty);
    });
  });

  // The files tool/build_content.dart generated, as the app bundles them.
  group('generated content', () {
    test('meteorites.json holds the catalog with its descriptions', () async {
      final r = BundledMeteoriteRepository();
      final all = await r.getAll();
      expect(all.length, greaterThan(2000));

      final toluca = (await r.getByMonnigNumber('M8'))!;
      expect(toluca.meteoriteName, 'Toluca');
      expect(toluca.descriptionFor('en'), startsWith('The Toluca meteorite'));

      // Filed under M12031 in the descriptions file; corrected by the script.
      final benguerir = (await r.getByMonnigNumber('M1203'))!;
      expect(benguerir.descriptionFor('en'), isNotNull);

      expect(await r.getOnDisplay(), isNotEmpty);
    });

    test('rooms.json and sections.json hold the gallery layout', () async {
      final rooms = await BundledGalleryRepository().getRooms();
      expect(rooms.map((r) => r.id), ['room-1', 'room-2', 'room-3']);
      expect(rooms.first.sections.first.id, 'asteroids');
      expect(rooms.expand((r) => r.sections), hasLength(8));
    });
  });
}
