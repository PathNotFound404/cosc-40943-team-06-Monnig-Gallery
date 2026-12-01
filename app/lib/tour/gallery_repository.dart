import 'gallery.dart';

/// The only way screens get the gallery's rooms and sections (architecture
/// §5.2, Content Repository). Will read the bundled sections.json.
abstract class GalleryRepository {
  /// Every room, in walking order.
  Future<List<Room>> getRooms();

  Future<Room?> getRoom(String roomId);

  /// The section with [sectionId] in any room, or null.
  Future<Section?> getSection(String sectionId);
}

/// The gallery layout from docs/data/sections.json, hard-coded.
class FakeGalleryRepository implements GalleryRepository {
  FakeGalleryRepository([List<Room>? rooms])
    : _rooms = [...(rooms ?? sampleRooms)]
        ..sort((a, b) => a.order.compareTo(b.order));

  final List<Room> _rooms;

  @override
  Future<List<Room>> getRooms() async => List.unmodifiable(_rooms);

  @override
  Future<Room?> getRoom(String roomId) async {
    for (final r in _rooms) {
      if (r.id == roomId) return r;
    }
    return null;
  }

  @override
  Future<Section?> getSection(String sectionId) async {
    for (final r in _rooms) {
      for (final s in r.sections) {
        if (s.id == sectionId) return s;
      }
    }
    return null;
  }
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
