import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/content_load_exception.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/placeholder_page.dart';
import '../gallery.dart';
import '../gallery_repository.dart';
import 'gallery_map_view.dart';
import 'room_screen.dart';
import 'section_screen.dart';
import 'self_guided_tour_screen.dart';
import 'visitor_info_screen.dart';

/// The Map tab: the gallery floor plan with its rooms and sections, and the
/// same rooms as a list under it (`UC-TOUR-view-gallery-map`,
/// `UI-room-selection`). The tour tile and the visitor information button
/// stay in every state.
class GalleryMapScreen extends StatefulWidget {
  const GalleryMapScreen({super.key});

  @override
  State<GalleryMapScreen> createState() => _GalleryMapScreenState();
}

enum _Status { loading, failed, loaded }

class _GalleryMapScreenState extends State<GalleryMapScreen> {
  _Status _status = _Status.loading;
  GalleryMap _map = GalleryMap.none;
  List<Room> _rooms = const [];
  int _attempt = 0;

  /// The last section viewed in the self-guided tour during this session,
  /// so the next start can offer to resume (`UC-TOUR-take-self-guided-tour`
  /// *a1). Kept here because this screen stays mounted for the whole
  /// session; never saved (`DI-no-personal-data`).
  String? _lastTourSectionId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Step 2, and try again (3a2). A result from an older attempt, or one
  /// that arrives after the screen has gone, is dropped.
  Future<void> _load() async {
    final attempt = ++_attempt;
    if (_status != _Status.loading) setState(() => _status = _Status.loading);
    final repository = context.read<GalleryRepository>();
    try {
      // Both files are read at once. getMap never throws, so only the rooms
      // can fail.
      final mapLoad = repository.getMap();
      final rooms = await repository.getRooms();
      final map = await mapLoad;
      if (!mounted || attempt != _attempt) return;
      setState(() {
        _map = map;
        _rooms = rooms;
        _status = _Status.loaded;
      });
    } on ContentLoadException {
      if (!mounted || attempt != _attempt) return;
      setState(() => _status = _Status.failed);
    }
  }

  void _openRoom(Room room) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => RoomScreen(room: room)));

  void _openSection(Room room, Section section) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SectionScreen(room: room, section: section),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.galleryMapTitle),
        actions: [
          IconButton(
            tooltip: l10n.visitorInfoTitle,
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VisitorInfoScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          NavTile(
            icon: Icons.directions_walk,
            title: l10n.startTour,
            builder: (_) => SelfGuidedTourScreen(
              lastSectionId: _lastTourSectionId,
              onSectionViewed: (id) => _lastTourSectionId = id,
            ),
          ),
          const Divider(),
          ...switch (_status) {
            _Status.loading => [const ContentLoadingView()],
            _Status.failed => [
              ContentErrorView(
                message: l10n.galleryMapLoadFailed,
                onRetry: _load,
              ),
            ],
            _Status.loaded when _rooms.isEmpty => [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.galleryMapNotAvailable,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
            _Status.loaded => [
              GalleryMapView(
                map: _map,
                rooms: _rooms,
                onRoom: _openRoom,
                onSection: _openSection,
              ),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(l10n.roomsLabel, style: theme.textTheme.titleMedium),
              ),
              for (final room in _rooms)
                ListTile(
                  leading: const Icon(Icons.meeting_room_outlined),
                  title: Text(localizedName(context, room.name)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openRoom(room),
                ),
            ],
          },
        ],
      ),
    );
  }
}
