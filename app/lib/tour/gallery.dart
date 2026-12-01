import 'package:flutter/foundation.dart';

/// A part of a room with its own topic, e.g. "Irons"
/// (`UC-TOUR-browse-gallery-section`). Shape follows docs/data/sections.json.
@immutable
class Section {
  const Section({
    required this.id,
    required this.name,
    required this.order,
    this.displayNumbers = const [],
  });

  final String id;
  final String name;

  /// Walking order within its room.
  final int order;

  /// The numbered display cases on the floor plan that sit in this section.
  final List<int> displayNumbers;

  factory Section.fromJson(Map<String, dynamic> json) => Section(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    order: json['order'] is int ? json['order'] as int : 0,
    displayNumbers: json['displayNumbers'] is List
        ? (json['displayNumbers'] as List).whereType<int>().toList()
        : const [],
  );
}

/// One of the gallery's rooms (`UI-room-selection`).
@immutable
class Room {
  const Room({
    required this.id,
    required this.name,
    required this.order,
    this.sections = const [],
  });

  final String id;
  final String name;

  /// Walking order through the gallery.
  final int order;
  final List<Section> sections;

  factory Room.fromJson(Map<String, dynamic> json) => Room(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    order: json['order'] is int ? json['order'] as int : 0,
    sections: json['sections'] is List
        ? ((json['sections'] as List)
              .whereType<Map<String, dynamic>>()
              .map(Section.fromJson)
              .toList()
            ..sort((a, b) => a.order.compareTo(b.order)))
        : const [],
  );
}
