import 'package:flutter/foundation.dart';

import '../shared/whole_number.dart';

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
    this.composition,
    this.country,
    this.locationFound,
    this.dateFound,
    this.fall,
    this.onDisplay = false,
    this.section,
    this.displayNumber,
    this.descriptions = const {},
    this.images = const [],
  });

  /// The gallery's catalog number, e.g. "M8". Unique.
  final String monnigNumber;
  final String meteoriteName;

  /// `class` in the data dictionary (renamed: `class` is a Dart keyword).
  final String? meteoriteClass;
  final String? group;

  /// No source column holds it yet (`OI-56`), so today it is always missing.
  final String? composition;
  final String? country;
  final String? locationFound;

  /// As the record gives it; often only a year (architecture §8.2.2).
  final String? dateFound;

  /// Whether the fall was observed.
  final bool? fall;
  final bool onDisplay;

  /// Where an on-display meteorite is: the id of its gallery section (as in
  /// `sections.json`) and its display case number. The tour lists a
  /// display's meteorites from these (docs/design/tour.md, Key decisions).
  final String? section;
  final int? displayNumber;

  /// Description by language code ("en", "es").
  final Map<String, String> descriptions;

  /// Asset paths of the meteorite's pictures ([assetPathFor]); the first is
  /// the list image.
  final List<String> images;

  /// The description in [languageCode], or null if it has no translation
  /// (`FR-LANG-content-fallback` decides what the screen shows then).
  String? descriptionFor(String languageCode) => descriptions[languageCode];

  /// The order of every meteorite list (`UC-DAT-browse-database`, *Sort
  /// order*): A to Z by name ignoring case, equal names by [monnigNumber],
  /// and records with no name last. Names are not translated, so the order
  /// is the same in every language.
  static int compareForList(Meteorite a, Meteorite b) {
    final aNoName = a.meteoriteName.isEmpty;
    final bNoName = b.meteoriteName.isEmpty;
    if (aNoName != bNoName) return aNoName ? 1 : -1;
    final byName = a.meteoriteName.toLowerCase().compareTo(
      b.meteoriteName.toLowerCase(),
    );
    if (byName != 0) return byName;
    return a.monnigNumber.compareTo(b.monnigNumber);
  }

  /// Builds a meteorite from a content-file record. Never throws on a
  /// missing or wrongly typed field (`ROB-no-crash-on-bad-data`).
  factory Meteorite.fromJson(Map<String, dynamic> json) {
    // A scalar is kept as its text (398 becomes "398"); a list, an object
    // or a blank value counts as missing (dat.md, Components).
    String? text(String key) {
      final value = json[key];
      if (value is! String && value is! num && value is! bool) return null;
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
      composition: text('composition'),
      country: text('country'),
      locationFound: text('locationFound'),
      dateFound: text('dateFound'),
      fall: json['fall'] is bool ? json['fall'] as bool : null,
      onDisplay: json['onDisplay'] == true,
      section: text('section'),
      // A whole number, also when the file gives it as text ("6").
      // The same rule as a display's own number (TOUR), so they match.
      displayNumber: wholeNumberFromJson(json['displayNumber']),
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
          ? [
              for (final image in rawImages.whereType<String>())
                if (image.trim().isNotEmpty) assetPathFor(image.trim()),
            ]
          : const [],
    );
  }

  /// Where bundled meteorite pictures live (pubspec.yaml `assets`).
  static const imageDirectory = 'assets/images/';

  /// The asset path for an `images` entry. Content files name a picture by
  /// its filename ("Toluca.png"), which is looked up in [imageDirectory]; an
  /// entry that already has a folder is kept as written.
  static String assetPathFor(String image) =>
      image.contains('/') ? image : '$imageDirectory$image';
}
