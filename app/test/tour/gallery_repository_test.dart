import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';

/// An asset bundle holding the given files as text, counting reads. It is a
/// [CachingAssetBundle], like the app's own, so a test fails if the
/// repository lets Flutter's cache keep a failed load.
class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, String> files;
  final reads = <String, int>{};

  @override
  Future<ByteData> load(String key) async {
    reads[key] = (reads[key] ?? 0) + 1;
    final text = files[key];
    if (text == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }
}

const _roomsPath = BundledGalleryRepository.roomsPath;
const _sectionsPath = BundledGalleryRepository.sectionsPath;
const _mapPath = BundledGalleryRepository.mapPath;

final _rooms = jsonEncode([
  {'id': 'room-1', 'name': 'Room 1', 'order': 1},
]);
final _sections = jsonEncode([
  {'id': 'stones', 'roomId': 'room-1', 'name': 'Stones', 'order': 1},
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('3a: the rooms cannot be loaded', () {
    for (final path in [_roomsPath, _sectionsPath]) {
      for (final (label, text) in [
        ('missing', null),
        ('not valid JSON', '{oops'),
        ('not a list', '{"rooms": []}'),
      ]) {
        test('$path $label throws ContentLoadException', () async {
          final files = {_roomsPath: _rooms, _sectionsPath: _sections};
          if (text == null) {
            files.remove(path);
          } else {
            files[path] = text;
          }
          final repo = BundledGalleryRepository(bundle: _Bundle(files));
          await expectLater(
            repo.getRooms(),
            throwsA(isA<ContentLoadException>()),
          );
        });
      }
    }

    test('rooms that are all unreadable throw', () async {
      final repo = BundledGalleryRepository(
        bundle: _Bundle({
          _roomsPath: jsonEncode([
            {'name': 'No id'},
            7,
          ]),
          _sectionsPath: '[]',
        }),
      );
      await expectLater(repo.getRooms(), throwsA(isA<ContentLoadException>()));
    });

    test('an empty list is no rooms (3c), not a failure', () async {
      final repo = BundledGalleryRepository(
        bundle: _Bundle({_roomsPath: '[]', _sectionsPath: '[]'}),
      );
      expect(await repo.getRooms(), isEmpty);
    });

    test(
      'the next call reads again, and a success is read only once',
      () async {
        final bundle = _Bundle({_roomsPath: 'oops', _sectionsPath: _sections});
        final repo = BundledGalleryRepository(bundle: bundle);
        await expectLater(
          repo.getRooms(),
          throwsA(isA<ContentLoadException>()),
        );

        bundle.files[_roomsPath] = _rooms;
        expect((await repo.getRooms()).single.id, 'room-1');
        await repo.getRooms();
        await repo.getRoom('room-1');
        expect(bundle.reads[_roomsPath], 2);
      },
    );

    test('calls made during a load share it', () async {
      final bundle = _Bundle({_roomsPath: _rooms, _sectionsPath: _sections});
      final repo = BundledGalleryRepository(bundle: bundle);
      await Future.wait([repo.getRooms(), repo.getRooms(), repo.getRooms()]);
      expect(bundle.reads[_roomsPath], 1);
    });
  });

  group('3b: the map cannot be shown, but the rooms are returned', () {
    for (final (label, text) in [
      ('missing', null),
      ('damaged', 'oops'),
      ('without a picture', '{"width": 1470, "height": 830}'),
      ('without a size', '{"picture": "a.png"}'),
      ('with a wrongly typed size', '{"picture": "a.png", "width": "wide"}'),
    ]) {
      test('a map file $label', () async {
        final repo = BundledGalleryRepository(
          bundle: _Bundle({
            _roomsPath: _rooms,
            _sectionsPath: _sections,
            _mapPath: ?text,
          }),
        );
        final map = await repo.getMap();
        expect(map.canShow, isFalse);
        expect(await repo.getRooms(), hasLength(1));
      });
    }

    test('a good map file is read with its landmarks', () async {
      final repo = BundledGalleryRepository(
        bundle: _Bundle({
          _mapPath: jsonEncode({
            'picture': 'assets/content/gallery-map.png',
            'darkPicture': 'assets/content/gallery-map-dark.png',
            'width': 1470,
            'height': 830,
            'landmarks': {
              'entry': {
                'labelBox': [700, 760, 1020, 830],
              },
              'exit': {'labelBox': 'bad'},
              'theater': {
                'labelBox': [290, 240, 497, 330],
                'area': [
                  [262, 215],
                  [525, 215],
                  [525, 470],
                ],
              },
            },
          }),
        }),
      );
      final map = await repo.getMap();
      expect(map.canShow, isTrue);
      expect(map.size, const Size(1470, 830));
      expect(map.entry!.labelBox, const Rect.fromLTRB(700, 760, 1020, 830));
      expect(map.exit, isNull, reason: 'a malformed landmark is not drawn');
      expect(map.theater!.area!.contains(const Offset(400, 300)), isTrue);
      expect(
        map.pictureFor(Brightness.dark),
        'assets/content/gallery-map-dark.png',
      );
      expect(
        map.pictureFor(Brightness.light),
        'assets/content/gallery-map.png',
      );
    });

    test('with no dark picture, dark mode shows the light one', () {
      final map = GalleryMap.fromJson({
        'picture': 'assets/content/gallery-map.png',
        'darkPicture': '  ',
        'width': 1470,
        'height': 830,
      });
      expect(map.darkPicture, isNull);
      expect(map.pictureFor(Brightness.dark), 'assets/content/gallery-map.png');
    });
  });

  group('ROB-no-crash-on-bad-data', () {
    test('rooms and sections in walking order, joined by roomId', () async {
      final repo = BundledGalleryRepository(
        bundle: _Bundle({
          _roomsPath: jsonEncode([
            {'id': 'room-2', 'name': 'Room 2', 'order': 2},
            {
              'id': 'room-1',
              'name': {'en': 'Room 1', 'es': 'Sala 1'},
              'order': 1,
            },
            {'id': 'room-x', 'name': 'No order'},
          ]),
          _sectionsPath: jsonEncode([
            {'id': 'irons', 'roomId': 'room-1', 'name': 'Irons', 'order': 2},
            {'id': 'stones', 'roomId': 'room-1', 'name': 'Stones', 'order': 1},
            {'id': 'orphan', 'roomId': 'room-9', 'name': 'Orphan'},
            {'roomId': 'room-1', 'name': 'No id'},
          ]),
        }),
      );
      final rooms = await repo.getRooms();
      expect(rooms.map((r) => r.id), ['room-1', 'room-2', 'room-x']);
      expect(rooms.first.sections.map((s) => s.id), ['stones', 'irons']);
      expect(rooms.first.name.pick('es')!.text, 'Sala 1');
      expect(await repo.getSection('orphan'), isNull);
    });

    test('wrongly typed fields never throw', () {
      final room = Room.fromJson({
        'id': 12,
        'name': ['not', 'text'],
        'order': 'first',
        'description': 5,
        'buttonArea': [
          [1, 2],
          [3, 'x'],
          [4, 5],
        ],
      });
      expect(room.id, '12');
      expect(room.name.isEmpty, isTrue);
      expect(room.order, isNull);
      expect(room.description.isEmpty, isTrue);
      expect(room.buttonArea, isNull);

      final section = Section.fromJson({
        'id': null,
        'name': 3,
        'region': [
          [0, 0],
          [1, 1],
        ],
        'labelBox': [10, 10, 5, 20],
        'displays': 'many',
      });
      expect(section.id, isEmpty);
      expect(section.name, isEmpty);
      expect(section.region, isNull, reason: 'fewer than three corners');
      expect(section.labelBox, isNull, reason: 'left is right of right');
      expect(section.displays, isEmpty);
      expect(Room.idOf({'id': 12}), room.id, reason: 'the same id rule');

      expect(GalleryMap.fromJson('nope').canShow, isFalse);
    });

    test('display numbers written as numbers or text are read alike', () {
      final section = Section.fromJson({
        'id': 'stones',
        'displays': [
          {'number': 6},
          {'number': 7.0},
          {'number': '9'},
          {'number': 10.5},
          {'number': 'x', 'name': 'Theater area'},
        ],
      });
      // 10.5 is no number, and with no name that display is left out.
      expect([for (final d in section.displays) d.number], [6, 7, 9, null]);
    });

    test('an item with a bad area stays in its list', () async {
      final repo = BundledGalleryRepository(
        bundle: _Bundle({
          _roomsPath: jsonEncode([
            {'id': 'room-1', 'name': 'Room 1', 'order': 1, 'buttonArea': 'x'},
          ]),
          _sectionsPath: jsonEncode([
            {
              'id': 'stones',
              'roomId': 'room-1',
              'name': 'Stones',
              'region': 'x',
            },
          ]),
        }),
      );
      final room = (await repo.getRooms()).single;
      expect(room.buttonArea, isNull);
      expect(room.sections.single.region, isNull);
    });

    test('a missing order goes last and ties keep the file order', () {
      final sorted = sortByOrder([
        'c',
        'a',
        'none',
        'b',
        'tie',
      ], (s) => const {'a': 1, 'b': 2, 'c': 3, 'tie': 1}[s]);
      expect(sorted, ['a', 'tie', 'b', 'c', 'none']);
    });

    test('text: plain is English, blank is missing, fallback is marked', () {
      expect(LocalizedText.fromJson('  ').isEmpty, isTrue);
      expect(LocalizedText.fromJson({'en': ' ', 'es': 'Hola'}).texts, {
        'es': 'Hola',
      });
      final english = LocalizedText.fromJson('Hello');
      expect(english.pick('es')!.text, 'Hello');
      expect(english.pick('es')!.isFallback, isTrue);
      expect(english.pick('en')!.isFallback, isFalse);
      expect(LocalizedText.fromJson({'es': 'Hola'}).pick('en'), isNull);
    });

    test('polygons: inside, outside and bounds', () {
      final l = MapArea.fromJson([
        [0, 0],
        [10, 0],
        [10, 4],
        [4, 4],
        [4, 10],
        [0, 10],
      ])!;
      expect(l.contains(const Offset(2, 8)), isTrue);
      expect(l.contains(const Offset(8, 8)), isFalse);
      expect(l.bounds, const Rect.fromLTRB(0, 0, 10, 10));
    });
  });
}
