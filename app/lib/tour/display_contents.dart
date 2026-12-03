import 'package:flutter/foundation.dart';

import '../collection/meteorite.dart';
import '../collection/meteorite_repository.dart';
import 'gallery.dart';

/// One meteorite as a display shows it. With a [meteorite] it can be opened;
/// without one it is not in the database and is shown by [name] only
/// (`UC-TOUR-browse-gallery-section` 4d, `UC-TOUR-view-exhibit` 4b).
@immutable
class DisplayRow {
  const DisplayRow({required this.name, this.meteorite});

  /// The record's own name when it was found, so the two cannot disagree on
  /// screen; may be empty, and is then shown as "[NOT INDICATED]".
  final String name;
  final Meteorite? meteorite;
}

/// The one rule that decides which meteorites a display shows, used by the
/// section and exhibit screens alike (docs/design/tour.md, Key decisions):
/// a listed number with no record is hidden and dropped, an entry with no
/// number is kept by name, and a found record's own name is used. It asks
/// the repository for nothing when no entry has a number.
abstract final class DisplayContents {
  /// Throws [ContentLoadException] if the meteorites cannot be loaded.
  static Future<List<DisplayRow>> resolve(
    Display display,
    MeteoriteRepository repository,
  ) async {
    final rows = <DisplayRow>[];
    for (final entry in display.meteorites) {
      final number = entry.monnigNumber;
      if (number == null) {
        rows.add(DisplayRow(name: entry.name));
        continue;
      }
      final record = await repository.getByMonnigNumber(number);
      if (record == null) continue; // hidden (4d)
      rows.add(DisplayRow(name: record.meteoriteName, meteorite: record));
    }
    return rows;
  }

  /// The rows of a display that lists no numbers, without asking anyone.
  static List<DisplayRow> withoutLookup(Display display) => [
    for (final entry in display.meteorites) DisplayRow(name: entry.name),
  ];
}
