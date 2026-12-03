import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'gallery.dart';

/// The only way screens get the gallery's rooms and sections (architecture
/// §5.2, Content Repository). Release 1.0 reads the bundled JSON
/// (`KD-bundled-content`); Spring will read Firestore (`KD-firestore`).
abstract class GalleryRepository {
  /// Every room, in walking order.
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

/// Reads `assets/content/rooms.json` and `assets/content/sections.json`,
/// which `tool/build_content.dart` builds from docs/data/sections.json
/// (`KD-bundled-content`). Each section names its room by `roomId`, as a
/// Firestore document will. The files are read once, on first use. No other
/// code reads them: in Spring a Firestore repository replaces this class and
/// nothing else (`KD-firestore`).
class BundledGalleryRepository with ListGalleryQueries {
  BundledGalleryRepository({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  static const roomsPath = 'assets/content/rooms.json';
  static const sectionsPath = 'assets/content/sections.json';

  final AssetBundle _bundle;
  Future<List<Room>>? _rooms;

  @override
  Future<List<Room>> rooms() => _rooms ??= _load();

  Future<List<Room>> _load() async {
    try {
      final roomsJson = await _readList(roomsPath);
      final sectionsJson = await _readList(sectionsPath);

      final sectionsByRoom = <String, List<Section>>{};
      for (final json in sectionsJson) {
        final roomId = json['roomId']?.toString();
        if (roomId == null) continue;
        sectionsByRoom
            .putIfAbsent(roomId, () => [])
            .add(Section.fromJson(json));
      }

      return roomsJson.map((json) {
        final room = Room.fromJson(json);
        return Room(
          id: room.id,
          name: room.name,
          order: room.order,
          sections: (sectionsByRoom[room.id] ?? [])
            ..sort((a, b) => a.order.compareTo(b.order)),
        );
      }).toList()..sort((a, b) => a.order.compareTo(b.order));
    } catch (error) {
      // A missing or broken file shows no rooms, not a crash
      // (`ROB-no-crash-on-bad-data`).
      debugPrint('BundledGalleryRepository: cannot read content: $error');
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> _readList(String path) async {
    final json = jsonDecode(await _bundle.loadString(path));
    return json is List ? json.whereType<Map<String, dynamic>>().toList() : [];
  }
}

/// The gallery layout from docs/data/sections.json, hard-coded. Used in
/// tests.
class FakeGalleryRepository with ListGalleryQueries {
  FakeGalleryRepository([List<Room>? rooms])
    : _rooms = [...(rooms ?? sampleRooms)]
        ..sort((a, b) => a.order.compareTo(b.order));

  final List<Room> _rooms;

  @override
  Future<List<Room>> rooms() async => _rooms;
}

const List<Room> sampleRooms = [
  Room(
    id: 'room-1',
    name: 'Room 1',
    order: 1,
    sections: [
      Section(
        id: 'asteroids',
        name: 'Asteroids',
        order: 1,
        displayNumbers: [2, 3],
      ),
      Section(id: 'history', name: 'History', order: 2, displayNumbers: [4, 5]),
      Section(
        id: 'stones',
        name: 'Stones',
        order: 3,
        displayNumbers: [6, 7, 9],
      ),
      Section(id: 'irons', name: 'Irons', order: 4, displayNumbers: [8, 11]),
      Section(
        id: 'stony-irons',
        name: 'Stony Irons',
        order: 5,
        displayNumbers: [10, 12],
      ),
    ],
  ),
  Room(
    id: 'room-2',
    name: 'Room 2',
    order: 2,
    sections: [
      Section(id: 'impacts', name: 'Impacts', order: 1, displayNumbers: [13]),
      Section(
        id: 'collisions',
        name: 'Collisions',
        order: 2,
        displayNumbers: [14, 15],
      ),
    ],
  ),
  Room(
    id: 'room-3',
    name: 'Room 3',
    order: 3,
    sections: [
      Section(
        id: 'texas-meteorites',
        name: 'Texas Meteorites',
        order: 1,
        displayNumbers: [16, 17],
      ),
    ],
  ),
];
