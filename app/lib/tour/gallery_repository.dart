import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../shared/content_load_exception.dart';
import '../shared/localized_text.dart';
import 'gallery.dart';

/// The only way screens get the gallery's map, rooms and sections
/// (architecture §5.2, Content Repository). Release 1.0 reads the bundled JSON
/// (`KD-bundled-content`); Spring will read Firestore (`KD-firestore`).
abstract class GalleryRepository {
  /// The floor plan. Never throws: a map that cannot be read comes back as
  /// [GalleryMap.none], and the rooms are listed without it (3b).
  Future<GalleryMap> getMap();

  /// Every room, in walking order, each with its sections in walking order.
  /// May be empty (3c). Throws [ContentLoadException] if the rooms cannot be
  /// loaded (3a); the next call tries again.
  Future<List<Room>> getRooms();

  Future<Room?> getRoom(String roomId);

  /// The section with [sectionId] in any room, or null.
  Future<Section?> getSection(String sectionId);
}

/// The queries, answered from every room (with its sections) in memory. A
/// repository that can load all rooms only has to supply [rooms].
mixin ListGalleryQueries implements GalleryRepository {
  /// Every room, in walking order, each with its sections in walking order.
  Future<List<Room>> rooms();

  @override
  Future<List<Room>> getRooms() async => List.unmodifiable(await rooms());

  @override
  Future<Room?> getRoom(String roomId) async {
    for (final r in await rooms()) {
      if (r.id == roomId) return r;
    }
    return null;
  }

  @override
  Future<Section?> getSection(String sectionId) async {
    for (final r in await rooms()) {
      for (final s in r.sections) {
        if (s.id == sectionId) return s;
      }
    }
    return null;
  }
}

/// Reads `assets/content/rooms.json`, `sections.json` and `gallery-map.json`,
/// which `tool/build_content.dart` builds from docs/data/sections.json
/// (`KD-bundled-content`). Each section names its room by `roomId`, as a
/// Firestore document will. No other code reads these files: in Spring a
/// Firestore repository replaces this class and nothing else (`KD-firestore`).
///
/// The rooms are read once per launch (§8.2.8). Only a successful load is
/// kept; a load already running is shared; a failed load is forgotten, so
/// try again reads the files again (`FR-DATA-load-failure`).
class BundledGalleryRepository with ListGalleryQueries {
  BundledGalleryRepository({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  static const roomsPath = 'assets/content/rooms.json';
  static const sectionsPath = 'assets/content/sections.json';
  static const mapPath = 'assets/content/gallery-map.json';

  final AssetBundle _bundle;
  List<Room>? _rooms;
  Future<List<Room>>? _loading;
  GalleryMap? _map;

  @override
  Future<List<Room>> rooms() async {
    final done = _rooms;
    if (done != null) return done;
    return _loading ??= _loadRooms()
        .then((rooms) => _rooms = rooms)
        .whenComplete(() => _loading = null);
  }

  @override
  Future<GalleryMap> getMap() async {
    final done = _map;
    if (done != null) return done;
    try {
      final map = GalleryMap.fromJson(jsonDecode(await _read(mapPath)));
      if (map.canShow) _map = map;
      return map;
    } catch (error) {
      debugPrint('BundledGalleryRepository: cannot read $mapPath: $error');
      return GalleryMap.none;
    }
  }

  Future<List<Room>> _loadRooms() async {
    try {
      final roomsJson = await _readList(roomsPath);
      final sectionsJson = await _readList(sectionsPath);

      final sectionsByRoom = <String, List<Section>>{};
      for (final json in sectionsJson) {
        final roomId = json['roomId'];
        final section = Section.fromJson(json);
        if (roomId is! String || section.id.isEmpty) continue;
        sectionsByRoom.putIfAbsent(roomId, () => []).add(section);
      }

      final rooms = [
        for (final json in roomsJson)
          if (Room.fromJson(json).id case final id when id.isNotEmpty)
            Room.fromJson(
              json,
              sections: sortByOrder(sectionsByRoom[id] ?? [], (s) => s.order),
            ),
      ];
      if (roomsJson.isNotEmpty && rooms.isEmpty) {
        throw const ContentLoadException('no readable room');
      }
      return List.unmodifiable(sortByOrder(rooms, (r) => r.order));
    } on ContentLoadException catch (error) {
      debugPrint('BundledGalleryRepository: $error');
      rethrow;
    } catch (error) {
      debugPrint('BundledGalleryRepository: cannot read content: $error');
      throw ContentLoadException(error);
    }
  }

  /// Reads past Flutter's asset cache, which would keep a failed load and
  /// make try again fail forever.
  Future<String> _read(String path) => _bundle.loadString(path, cache: false);

  Future<List<Map<String, dynamic>>> _readList(String path) async {
    final json = jsonDecode(await _read(path));
    if (json is! List) throw ContentLoadException('$path is not a list');
    return json.whereType<Map<String, dynamic>>().toList();
  }
}

/// The gallery layout from docs/data/sections.json, hard-coded. Used in
/// tests. Set [error] to make the next loads fail, and back to null to let
/// try again succeed.
class FakeGalleryRepository with ListGalleryQueries {
  FakeGalleryRepository({
    List<Room>? rooms,
    this.map = sampleGalleryMap,
    this.error,
  }) : _rooms = sortByOrder(rooms ?? sampleRooms, (r) => r.order);

  final List<Room> _rooms;
  GalleryMap map;
  ContentLoadException? error;

  /// How many times the rooms were asked for.
  int roomLoads = 0;

  @override
  Future<List<Room>> rooms() async {
    roomLoads++;
    if (error != null) throw error!;
    return _rooms;
  }

  @override
  Future<GalleryMap> getMap() async => map;
}

MapArea _box(double l, double t, double r, double b) =>
    MapArea([Offset(l, t), Offset(r, t), Offset(r, b), Offset(l, b)]);

/// The floor plan's areas, as in the design's table (docs/design/tour.md).
const GalleryMap sampleGalleryMap = GalleryMap(
  picture: 'assets/content/gallery-map.png',
  darkPicture: 'assets/content/gallery-map-dark.png',
  size: Size(1470, 830),
  entry: Landmark(labelBox: Rect.fromLTRB(700, 760, 1020, 830)),
  exit: Landmark(labelBox: Rect.fromLTRB(1030, 760, 1345, 830)),
  theater: Landmark(
    labelBox: Rect.fromLTRB(290, 240, 497, 330),
    area: MapArea([
      Offset(262, 215),
      Offset(525, 215),
      Offset(525, 470),
      Offset(262, 470),
    ]),
  ),
);

final List<Room> sampleRooms = [
  Room(
    id: 'room-1',
    name: const LocalizedText({'en': 'Room 1'}),
    order: 1,
    buttonArea: _box(22, 605, 530, 830),
    sections: [
      Section(
        id: 'asteroids',
        name: 'Asteroids',
        order: 1,
        displays: [Display(number: 2), Display(number: 3)],
        region: _box(545, 410, 757, 750),
        labelBox: const Rect.fromLTRB(550, 420, 752, 740),
      ),
      const Section(
        id: 'history',
        name: 'History',
        order: 2,
        displays: [Display(number: 4), Display(number: 5)],
        region: MapArea([
          Offset(22, 330),
          Offset(525, 330),
          Offset(525, 410),
          Offset(545, 410),
          Offset(545, 585),
          Offset(22, 585),
        ]),
        labelBox: Rect.fromLTRB(32, 480, 535, 575),
      ),
      Section(
        id: 'stones',
        name: 'Stones',
        order: 3,
        displays: [Display(number: 6), Display(number: 7), Display(number: 9)],
        region: _box(22, 38, 440, 330),
        labelBox: const Rect.fromLTRB(32, 48, 430, 205),
      ),
      Section(
        id: 'irons',
        name: 'Irons',
        order: 4,
        displays: [Display(number: 8), Display(number: 11)],
        region: _box(440, 38, 757, 262),
        labelBox: const Rect.fromLTRB(450, 48, 747, 205),
      ),
      Section(
        id: 'stony-irons',
        name: 'Stony Irons',
        order: 5,
        displays: [Display(number: 10), Display(number: 12)],
        region: _box(525, 262, 757, 410),
        labelBox: const Rect.fromLTRB(535, 270, 747, 400),
      ),
    ],
  ),
  Room(
    id: 'room-2',
    name: const LocalizedText({'en': 'Room 2'}),
    order: 2,
    buttonArea: _box(783, 30, 1095, 254),
    sections: [
      Section(
        id: 'impacts',
        name: 'Impacts',
        order: 1,
        displays: [Display(number: 13)],
        region: _box(757, 262, 1105, 562),
        labelBox: const Rect.fromLTRB(767, 272, 1095, 410),
      ),
      Section(
        id: 'collisions',
        name: 'Collisions',
        order: 2,
        displays: [Display(number: 14), Display(number: 15)],
        region: _box(757, 562, 1105, 750),
        labelBox: const Rect.fromLTRB(767, 572, 1095, 740),
      ),
    ],
  ),
  Room(
    id: 'room-3',
    name: const LocalizedText({'en': 'Room 3'}),
    order: 3,
    buttonArea: _box(1115, 30, 1435, 254),
    sections: [
      Section(
        id: 'texas-meteorites',
        name: 'Texas Meteorites',
        order: 1,
        displays: [Display(number: 16), Display(number: 17)],
        region: _box(1105, 262, 1435, 750),
        labelBox: const Rect.fromLTRB(1115, 272, 1425, 436),
      ),
    ],
  ),
];
