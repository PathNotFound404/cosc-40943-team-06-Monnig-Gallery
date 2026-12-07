import 'package:flutter/foundation.dart';

import 'gallery.dart';

/// One stop of the self-guided tour: a section, its room, and where it is
/// in that room ("section 2 of 5"). The tour has no other kind of stop: it
/// walks the same rooms and sections as the map (team decision, 2026-11-20).
@immutable
class TourPlace {
  const TourPlace({
    required this.room,
    required this.section,
    required this.position,
    required this.sectionsInRoom,
  });

  final Room room;
  final Section section;

  /// 1-based place of [section] within [room].
  final int position;
  final int sectionsInRoom;
}

/// The tour's order (`UC-TOUR-take-self-guided-tour` step 2): rooms in
/// walking order, then each room's sections in walking order. A room with no
/// sections is skipped. Pure Dart, so it is tested without a screen.
abstract final class WalkingOrder {
  static List<TourPlace> of(List<Room> rooms) => [
    for (final room in sortByOrder(rooms, (r) => r.order))
      if (sortByOrder(room.sections, (s) => s.order) case final sections
          when sections.isNotEmpty)
        for (final (i, section) in sections.indexed)
          TourPlace(
            room: room,
            section: section,
            position: i + 1,
            sectionsInRoom: sections.length,
          ),
  ];
}
