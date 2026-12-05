import 'package:flutter/material.dart';

import '../gallery.dart';
import 'section_details.dart';

/// One gallery section (`UC-TOUR-browse-gallery-section`), opened from a room
/// screen or the map with the room and section that arrived with the map.
/// Back returns to the screen that opened it (\*a). There is no Listen here.
class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.room, required this.section});

  final Room room;
  final Section section;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [SectionDetails(room: room, section: section)],
      ),
    );
  }
}
