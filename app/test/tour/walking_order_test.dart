import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/shared/localized_text.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:monnig_gallery/tour/walking_order.dart';

void main() {
  test('the sample gallery: eight sections, room by room', () {
    final places = WalkingOrder.of(sampleRooms);
    expect(places.map((p) => p.section.id), [
      'asteroids',
      'history',
      'stones',
      'irons',
      'stony-irons',
      'impacts',
      'collisions',
      'texas-meteorites',
    ]);
    expect(
      places.map((p) => '${p.room.id} ${p.position}/${p.sectionsInRoom}'),
      [
        'room-1 1/5',
        'room-1 2/5',
        'room-1 3/5',
        'room-1 4/5',
        'room-1 5/5',
        'room-2 1/2',
        'room-2 2/2',
        'room-3 1/1',
      ],
    );
  });

  test('rooms, then sections, by order; empty rooms skipped', () {
    const name = LocalizedText({'en': 'R'});
    final places = WalkingOrder.of(const [
      Room(
        id: 'b',
        name: name,
        order: 2,
        sections: [
          Section(id: 'b2', name: 'B2', order: 2),
          Section(id: 'b1', name: 'B1', order: 1),
        ],
      ),
      Room(id: 'empty', name: name, order: 1),
      Room(
        id: 'a',
        name: name,
        order: 1,
        sections: [Section(id: 'a1', name: 'A1', order: 1)],
      ),
    ]);
    expect(places.map((p) => p.section.id), ['a1', 'b1', 'b2']);
    expect(places.last.position, 2);
    expect(WalkingOrder.of(const []), isEmpty);
  });
}
