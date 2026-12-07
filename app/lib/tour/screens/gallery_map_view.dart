import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../gallery.dart';

/// What a tap on the map hit: a room's button, a section, or nothing.
typedef MapHit = ({Room? room, Section? section});

/// Which room button or section contains [point], in map units. The theater
/// is tested first and opens nothing; so does anything outside the buttons
/// and sections (`UC-TOUR-view-gallery-map` 5a).
MapHit hitTestGalleryMap(GalleryMap map, List<Room> rooms, Offset point) {
  const nothing = (room: null, section: null);
  if (map.theater?.area?.contains(point) ?? false) return nothing;
  for (final room in rooms) {
    if (room.buttonArea?.contains(point) ?? false) {
      return (room: room, section: null);
    }
  }
  for (final room in rooms) {
    for (final section in room.sections) {
      if (section.region?.contains(point) ?? false) {
        return (room: room, section: section);
      }
    }
  }
  return nothing;
}

/// The largest font size, from [maxSize] down, at which [text] wraps between
/// words to fit [box]. No word is split, and there is no smallest size,
/// because a minimum could cut a name off (docs/design/tour.md, Key
/// decisions). Map labels do not follow the text size setting.
double fitLabelFontSize(
  String text,
  TextStyle style,
  Size box, {
  double maxSize = 14,
}) {
  final words = [
    for (final w in text.split(RegExp(r'\s+')))
      if (w.isNotEmpty) w,
  ];
  bool fits(double size) {
    TextPainter painter(String s) => TextPainter(
      text: TextSpan(text: s, style: style.copyWith(fontSize: size)),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    );
    for (final word in words) {
      final p = painter(word)..layout();
      final wide = p.width > box.width;
      p.dispose();
      if (wide) return false;
    }
    final p = painter(text)..layout(maxWidth: box.width);
    final tall = p.height > box.height;
    p.dispose();
    return !tall;
  }

  // The sizes are maxSize, maxSize - 0.25, and so on, down to the first at
  // or below 0.5, which is kept without a test. The largest that fits is
  // used. A smaller size fits wherever a larger one does, so a binary search
  // finds the same size in about 6 tries instead of up to 54.
  const step = 0.25;
  if (fits(maxSize)) return maxSize;
  final last = ((maxSize - 0.5) / step).ceil();
  var fitting = last;
  var tooBig = 0;
  while (fitting - tooBig > 1) {
    final mid = (fitting + tooBig) ~/ 2;
    if (fits(maxSize - mid * step)) {
      fitting = mid;
    } else {
      tooBig = mid;
    }
  }
  return maxSize - fitting * step;
}

/// The gallery floor plan, scaled to the available width, with the room
/// buttons, section areas and names drawn over it (`UI-room-selection`).
/// Taps are converted to map units and reported as a room or a section, or
/// ignored (5a). If the picture cannot be shown, the whole view, buttons and
/// labels included, is replaced by the 3b message.
class GalleryMapView extends StatefulWidget {
  const GalleryMapView({
    super.key,
    required this.map,
    required this.rooms,
    required this.onRoom,
    required this.onSection,
  });

  final GalleryMap map;
  final List<Room> rooms;
  final ValueChanged<Room> onRoom;
  final void Function(Room room, Section section) onSection;

  @override
  State<GalleryMapView> createState() => _GalleryMapViewState();
}

class _GalleryMapViewState extends State<GalleryMapView> {
  /// The picture that could not be loaded, if any. Another picture (a new
  /// map, or the other mode's) is tried afresh.
  String? _failedPicture;

  void _onPictureError(String picture) {
    if (_failedPicture == picture) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _failedPicture = picture);
    });
  }

  void _onTap(Offset local, double scale) {
    final hit = hitTestGalleryMap(widget.map, widget.rooms, local / scale);
    final room = hit.room;
    if (room == null) return;
    final section = hit.section;
    if (section == null) {
      widget.onRoom(room);
    } else {
      widget.onSection(room, section);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final map = widget.map;
    final picture = map.pictureFor(Theme.of(context).brightness);
    if (!map.canShow || picture == _failedPicture) {
      return Semantics(
        liveRegion: true,
        child: Text(
          l10n.galleryMapNotShown,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
    }

    final colors = GalleryMapColors.of(context);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final labelStyle = TextStyle(
      color: colors.label,
      fontWeight: FontWeight.w600,
      height: 1.15,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = map.size!;
        final scale = constraints.maxWidth / size.width;
        // Decoded at the width it is shown, not the file's 2940 pixels: about
        // a fifth of the memory on a phone, and it looks the same.
        final decodeWidth = constraints.hasBoundedWidth
            ? (constraints.maxWidth * pixelRatio).ceil()
            : null;
        Rect toScreen(Rect r) => Rect.fromLTRB(
          r.left * scale,
          r.top * scale,
          r.right * scale,
          r.bottom * scale,
        );

        var order = 1.0;
        final targets = <Widget>[];
        final labels = <Widget>[];
        for (final room in widget.rooms) {
          final roomName = localizedName(context, room.name);
          final button = room.buttonArea;
          if (button != null) {
            final rect = toScreen(button.bounds);
            targets.add(
              Positioned.fromRect(
                rect: rect,
                child: Semantics(
                  sortKey: OrdinalSortKey(order++),
                  button: true,
                  label: roomName,
                  onTap: () => widget.onRoom(room),
                  child: ExcludeSemantics(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.buttonFill,
                        border: Border.all(color: colors.label, width: 1.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(10 * scale),
                        child: _MapLabel(roomName, style: labelStyle),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
          for (final section in room.sections) {
            final region = section.region;
            if (region == null) continue;
            final name = NotIndicated.text(context, section.name);
            targets.add(
              Positioned.fromRect(
                rect: toScreen(region.bounds),
                child: Semantics(
                  sortKey: OrdinalSortKey(order++),
                  button: true,
                  label: name,
                  onTap: () => widget.onSection(room, section),
                  child: const SizedBox.expand(),
                ),
              ),
            );
            final box = section.labelBox;
            if (box != null) {
              labels.add(
                Positioned.fromRect(
                  rect: toScreen(box),
                  child: _MapLabel(name, style: labelStyle),
                ),
              );
            }
          }
        }

        Widget landmark(Landmark? mark, String word, Alignment alignment) {
          if (mark == null) return const SizedBox.shrink();
          return Positioned.fromRect(
            rect: toScreen(mark.labelBox),
            child: Semantics(
              container: true,
              sortKey: OrdinalSortKey(order++),
              label: word,
              child: ExcludeSemantics(
                child: _MapLabel(word, style: labelStyle, alignment: alignment),
              ),
            ),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _onTap(details.localPosition, scale),
          child: SizedBox(
            width: constraints.maxWidth,
            height: size.height * scale,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    container: true,
                    sortKey: const OrdinalSortKey(0),
                    image: true,
                    label: l10n.galleryMapPictureLabel,
                    child: Image.asset(
                      picture!,
                      cacheWidth: decodeWidth,
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stack) {
                        _onPictureError(picture);
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                Positioned.fill(
                  child: ExcludeSemantics(child: Stack(children: labels)),
                ),
                ...targets,
                landmark(map.entry, l10n.mapEntry, Alignment.centerLeft),
                landmark(map.theater, l10n.mapTheater, Alignment.center),
                landmark(map.exit, l10n.mapExit, Alignment.centerRight),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A name drawn on the map, wrapped between words and shrunk to fit its box.
class _MapLabel extends StatelessWidget {
  const _MapLabel(
    this.text, {
    required this.style,
    this.alignment = Alignment.center,
  });

  final String text;
  final TextStyle style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = constraints.biggest;
        // Measured in the style the label is drawn in: the screen's font and
        // letter spacing, which Text adds to [style].
        final drawn = DefaultTextStyle.of(context).style.merge(style);
        final fontSize = fitLabelFontSize(text, drawn, box);
        return Align(
          alignment: alignment,
          child: Text(
            text,
            textAlign: switch (alignment) {
              Alignment.centerLeft => TextAlign.left,
              Alignment.centerRight => TextAlign.right,
              _ => TextAlign.center,
            },
            textScaler: TextScaler.noScaling,
            style: drawn.copyWith(fontSize: fontSize),
          ),
        );
      },
    );
  }
}
