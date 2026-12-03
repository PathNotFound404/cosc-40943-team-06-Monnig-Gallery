import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/placeholder_page.dart';
import '../gallery.dart';
import '../gallery_repository.dart';
import 'room_screen.dart';
import 'self_guided_tour_screen.dart';
import 'visitor_info_screen.dart';

/// Map tab: the gallery floor plan divided into its rooms
/// (`UC-TOUR-view-gallery-map`, `UI-room-selection`). Placeholder: lists the
/// rooms instead of drawing docs/data/modern-monning-map.svg.
class GalleryMapScreen extends StatefulWidget {
  const GalleryMapScreen({super.key});

  @override
  State<GalleryMapScreen> createState() => _GalleryMapScreenState();
}

class _GalleryMapScreenState extends State<GalleryMapScreen> {
  late final Future<List<Room>> _rooms = context
      .read<GalleryRepository>()
      .getRooms();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderPage(
      title: l10n.galleryMapTitle,
      useCases: const ['UC-TOUR-view-gallery-map'],
      actions: [
        IconButton(
          tooltip: l10n.visitorInfoTitle,
          icon: const Icon(Icons.info_outline),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const VisitorInfoScreen())),
        ),
      ],
      children: [
        NavTile(
          icon: Icons.directions_walk,
          title: l10n.startTour,
          builder: (_) => const SelfGuidedTourScreen(),
        ),
        const Divider(),
        FutureBuilder<List<Room>>(
          future: _rooms,
          builder: (context, snapshot) {
            final rooms = snapshot.data;
            if (rooms == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return Column(
              children: [
                for (final room in rooms)
                  NavTile(
                    icon: Icons.meeting_room_outlined,
                    title: localizedName(context, room.name),
                    builder: (_) => RoomScreen(room: room),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
