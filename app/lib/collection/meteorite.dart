import 'package:flutter/foundation.dart';

/// One meteorite in the Monnig collection. Field names follow the data
/// dictionary (SRS §7.2) and the content files (architecture §8.2.3).
///
/// Every field except [monnigNumber] and [meteoriteName] may be missing;
/// screens show a missing field as "[NOT INDICATED]" (`FR-DATA-missing-field`).
@immutable
class Meteorite {
  const Meteorite({
    required this.monnigNumber,
    required this.meteoriteName,
    this.meteoriteClass,
    this.group,
    this.country,
    this.locationFound,
    this.dateFound,
    this.fall,
    this.onDisplay = false,
    this.descriptions = const {},
    this.images = const [],
  });

  /// The gallery's catalog number, e.g. "M8". Unique.
  final String monnigNumber;
  final String meteoriteName;

  /// `class` in the data dictionary (renamed: `class` is a Dart keyword).
  final String? meteoriteClass;
  final String? group;
  final String? country;
  final String? locationFound;

  /// As the record gives it; often only a year (architecture §8.2.2).
  final String? dateFound;

  /// Whether the fall was observed.
  final bool? fall;
  final bool onDisplay;

  /// Description by language code ("en", "es").
  final Map<String, String> descriptions;

  /// Asset paths of the meteorite's pictures; the first is the list image.
  final List<String> images;

  /// The description in [languageCode], or null if it has no translation
  /// (`FR-LANG-content-fallback` decides what the screen shows then).
  String? descriptionFor(String languageCode) => descriptions[languageCode];

  /// Builds a meteorite from a content-file record. Never throws on a
  /// missing or wrongly typed field (`ROB-no-crash-on-bad-data`).
  factory Meteorite.fromJson(Map<String, dynamic> json) {
    String? text(String key) {
      final value = json[key];
      if (value == null) return null;
      final s = value.toString().trim();
      return s.isEmpty ? null : s;
    }

    final rawDescriptions = json['description'];
    final rawImages = json['images'];
    return Meteorite(
      monnigNumber: text('monnigNumber') ?? '',
      meteoriteName: text('meteoriteName') ?? '',
      meteoriteClass: text('class'),
      group: text('group'),
      country: text('country'),
      locationFound: text('locationFound'),
      dateFound: text('dateFound'),
      fall: json['fall'] is bool ? json['fall'] as bool : null,
      onDisplay: json['onDisplay'] == true,
      descriptions: rawDescriptions is Map
          ? {
              for (final e in rawDescriptions.entries)
                if (e.value is String) e.key.toString(): e.value as String,
            }
          // The content file also gives plain text, which is English.
          : rawDescriptions is String && rawDescriptions.trim().isNotEmpty
          ? {'en': rawDescriptions.trim()}
          : const {},
      images: rawImages is List
          ? rawImages.whereType<String>().toList()
          : const [],
    );
  }
}
