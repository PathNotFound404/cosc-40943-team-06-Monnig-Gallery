import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart';

import '../shared/localized_text.dart';
import '../shared/whole_number.dart';

/// A shape on the gallery map, in the picture's own units (1470 × 830 for
/// the current drawing), so one set of numbers holds at every screen size.
@immutable
class MapArea {
  const MapArea(this.points);

  /// The corners, in order. At least three.
  final List<Offset> points;

  Rect get bounds {
    var l = points.first.dx, t = points.first.dy;
    var r = l, b = t;
    for (final p in points) {
      if (p.dx < l) l = p.dx;
      if (p.dx > r) r = p.dx;
      if (p.dy < t) t = p.dy;
      if (p.dy > b) b = p.dy;
    }
    return Rect.fromLTRB(l, t, r, b);
  }

  /// Whether [point] is inside the polygon (even-odd rule).
  bool contains(Offset point) {
    var inside = false;
    for (var i = 0, j = points.length - 1; i < points.length; j = i++) {
      final a = points[i], b = points[j];
      if ((a.dy > point.dy) != (b.dy > point.dy) &&
          point.dx < (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }

  /// `[[x, y], ...]` with at least three numeric points, else null: a
  /// missing or malformed area is not drawn and cannot be tapped.
  static MapArea? fromJson(Object? json) {
    if (json is! List || json.length < 3) return null;
    final points = <Offset>[];
    for (final p in json) {
      if (p is! List || p.length != 2 || p[0] is! num || p[1] is! num) {
        return null;
      }
      points.add(Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()));
    }
    return MapArea(points);
  }
}

/// `[left, top, right, bottom]` with left < right and top < bottom, else null.
Rect? mapRectFromJson(Object? json) {
  if (json is! List || json.length != 4 || json.any((v) => v is! num)) {
    return null;
  }
  final v = json.cast<num>().map((n) => n.toDouble()).toList();
  if (v[0] >= v[2] || v[1] >= v[3]) return null;
  return Rect.fromLTRB(v[0], v[1], v[2], v[3]);
}

/// [items] in walking order: a missing `order` goes last, and equal orders
/// keep the order they came in (Dart's own sort is not stable).
List<T> sortByOrder<T>(Iterable<T> items, int? Function(T) orderOf) {
  final indexed = items.toList().asMap().entries.toList()
    ..sort((a, b) {
      final oa = orderOf(a.value), ob = orderOf(b.value);
      if (oa != ob) {
        if (oa == null) return 1;
        if (ob == null) return -1;
        return oa.compareTo(ob);
      }
      return a.key.compareTo(b.key);
    });
  return [for (final e in indexed) e.value];
}

int? _order(Object? json) => json is int ? json : null;

String _id(Object? json) => json is String || json is num ? '$json'.trim() : '';

/// A meteorite in a display that is **not in the database**, listed in
/// `sections.json` by name only. It is shown by name and cannot be selected
/// (`UC-TOUR-browse-gallery-section` 4d, `UC-TOUR-view-exhibit` 4b).
///
/// Meteorites that are in the database are not listed here: each record in
/// `meteorites.json` names its own section and display, and the tour reads
/// them from there (`DisplayContents`), so the two files cannot disagree.
@immutable
class DisplayedMeteorite {
  const DisplayedMeteorite({required this.name});

  final String name;

  /// Null when the entry is left out: it has no name, or it has a
  /// `monnigNumber`. A numbered meteorite is placed by its own record, and
  /// reading it here too would list it twice or show a hidden one by name.
  static DisplayedMeteorite? fromJson(Object? json) {
    if (json is! Map) return null;
    if (json['monnigNumber'] != null) return null;
    final rawName = json['name'];
    final name = rawName is String ? rawName.trim() : '';
    if (name.isEmpty) return null;
    return DisplayedMeteorite(name: name);
  }
}

/// A case in a section, holding meteorites (glossary: Display). It has a
/// case [number] from the floor plan, a [name], or both; a display such as
/// the theater area may have only a name.
@immutable
class Display {
  const Display({
    this.number,
    this.name = '',
    this.description = const LocalizedText(),
    this.meteorites = const [],
  });

  final int? number;

  /// One English text in release 1.0; empty when it has none.
  final String name;
  final LocalizedText description;

  /// Meteorites here that are not in the database, by name. The ones in the
  /// database are found by [number] (`DisplayContents`).
  final List<DisplayedMeteorite> meteorites;

  /// Null when it has neither a number nor a name, so it is left out.
  static Display? fromJson(Object? json) {
    if (json is! Map) return null;
    final number = json['number'] is int ? json['number'] as int : null;
    final rawName = json['name'];
    final name = rawName is String ? rawName.trim() : '';
    if (number == null && name.isEmpty) return null;
    final list = json['meteorites'];
    return Display(
      number: number,
      name: name,
      description: LocalizedText.fromJson(json['description']),
      meteorites: list is List
          ? list.map(DisplayedMeteorite.fromJson).nonNulls.toList()
          : const [],
    );
  }
}

/// A part of a room with its own topic, e.g. "Irons"
/// (`UC-TOUR-browse-gallery-section`). Shape follows docs/data/sections.json.
@immutable
class Section {
  const Section({
    required this.id,
    required this.name,
    this.order,
    this.description = const LocalizedText(),
    this.displays = const [],
    this.region,
    this.labelBox,
  });

  final String id;

  /// One English text in release 1.0; empty when missing.
  final String name;

  /// Walking order within its room; null when missing (goes last).
  final int? order;

  final LocalizedText description;

  /// Its displays, in walking order. A missing or malformed list is empty.
  final List<Display> displays;

  /// Where the section is on the map, or null if it cannot be tapped there.
  final MapArea? region;

  /// Where its name is drawn on the map.
  final Rect? labelBox;

  factory Section.fromJson(Map<String, dynamic> json) => Section(
    id: _id(json['id']),
    name: json['name'] is String ? (json['name'] as String).trim() : '',
    order: _order(json['order']),
    description: LocalizedText.fromJson(json['description']),
    displays: json['displays'] is List
        ? (json['displays'] as List).map(Display.fromJson).nonNulls.toList()
        : const [],
    region: MapArea.fromJson(json['region']),
    labelBox: mapRectFromJson(json['labelBox']),
  );
}

/// One of the gallery's rooms (`UI-room-selection`).
@immutable
class Room {
  const Room({
    required this.id,
    required this.name,
    this.order,
    this.description = const LocalizedText(),
    this.buttonArea,
    this.sections = const [],
  });

  final String id;

  /// Per language; shown in the selected language, else English, and never
  /// marked as not translated.
  final LocalizedText name;

  /// Walking order through the gallery; null when missing (goes last).
  final int? order;
  final LocalizedText description;

  /// The room's button beside the map, or null if it has no button there.
  final MapArea? buttonArea;
  final List<Section> sections;

  /// The id [Room.fromJson] would read, without reading the rest, so the
  /// room's sections can be found before it is built.
  static String idOf(Map<String, dynamic> json) => _id(json['id']);

  /// [sections] are given separately, because they come from their own file.
  factory Room.fromJson(Map<String, dynamic> json, {List<Section>? sections}) =>
      Room(
        id: idOf(json),
        name: LocalizedText.fromJson(json['name']),
        order: _order(json['order']),
        description: LocalizedText.fromJson(json['description']),
        buttonArea: MapArea.fromJson(json['buttonArea']),
        sections: sections ?? const [],
      );
}

/// Something drawn on the map that is labeled but cannot be tapped
/// (`UC-TOUR-view-gallery-map` step 4): the entry, the exit, the theater.
@immutable
class Landmark {
  const Landmark({required this.labelBox, this.area});

  final Rect labelBox;

  /// The theater's area. Taps inside it open nothing (5a).
  final MapArea? area;

  static Landmark? fromJson(Object? json) {
    if (json is! Map) return null;
    final box = mapRectFromJson(json['labelBox']);
    if (box == null) return null;
    return Landmark(labelBox: box, area: MapArea.fromJson(json['area']));
  }
}

/// The gallery floor plan: its picture (and the dark mode one), the
/// picture's size in map units, and its landmarks. With no [picture] or
/// [size], the map cannot be shown (3b).
@immutable
class GalleryMap {
  const GalleryMap({
    this.picture,
    this.darkPicture,
    this.size,
    this.entry,
    this.exit,
    this.theater,
  });

  /// Nothing to show: the rooms are listed without a map (3b).
  static const none = GalleryMap();

  final String? picture;

  /// The same floor plan in dark mode's colors, the same size as [picture].
  /// Without one, dark mode shows [picture].
  final String? darkPicture;

  final Size? size;
  final Landmark? entry;
  final Landmark? exit;
  final Landmark? theater;

  bool get canShow => picture != null && size != null;

  /// The picture for the screen's [brightness].
  String? pictureFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkPicture ?? picture : picture;

  factory GalleryMap.fromJson(Object? json) {
    if (json is! Map) return none;
    String? path(Object? value) =>
        value is String && value.trim().isNotEmpty ? value.trim() : null;
    final w = json['width'], h = json['height'];
    final hasSize = w is num && h is num && w > 0 && h > 0;
    final landmarks = json['landmarks'] is Map ? json['landmarks'] as Map : {};
    return GalleryMap(
      picture: path(json['picture']),
      darkPicture: path(json['darkPicture']),
      size: hasSize ? Size(w.toDouble(), h.toDouble()) : null,
      entry: Landmark.fromJson(landmarks['entry']),
      exit: Landmark.fromJson(landmarks['exit']),
      theater: Landmark.fromJson(landmarks['theater']),
    );
  }
}
