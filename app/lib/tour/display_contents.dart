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

  /// The record's own name when it is in the database; may be empty, and is
  /// then shown as "[NOT INDICATED]".
  final String name;
  final Meteorite? meteorite;
}

/// The one rule that decides which meteorites a display shows, used by the
/// section and exhibit screens alike (docs/design/tour.md, Key decisions).
///
/// The meteorites in the database come from their own records: every
/// on-display record whose `section` is this section's id and whose
/// `displayNumber` is this display's number, in the order of every meteorite
/// list (`Meteorite.compareForList`). Hidden records are never sent to the
/// app, so they cannot be listed (4d, exhibit 4c). After them come the
/// display's meteorites that are not in the database, by name, in the order
/// `sections.json` gives them.
abstract final class DisplayContents {
  /// Whether showing [display] needs the meteorite records. A display with
  /// no case number, such as the theater area, cannot be named by a record.
  static bool needsLookup(Display display) => display.number != null;

  /// The rows of every display in [section], in order, from one request.
  ///
  /// Throws [ContentLoadException] if the meteorites cannot be loaded.
  static Future<List<List<DisplayRow>>> resolveSection(
    Section section,
    MeteoriteRepository repository,
  ) async {
    final onDisplay = section.displays.any(needsLookup)
        ? await repository.getOnDisplay()
        : const <Meteorite>[];
    return [for (final d in section.displays) _rows(section, d, onDisplay)];
  }

  /// The rows of one display in [section].
  ///
  /// Throws [ContentLoadException] if the meteorites cannot be loaded.
  static Future<List<DisplayRow>> resolve(
    Section section,
    Display display,
    MeteoriteRepository repository,
  ) async {
    final onDisplay = needsLookup(display)
        ? await repository.getOnDisplay()
        : const <Meteorite>[];
    return _rows(section, display, onDisplay);
  }

  /// The rows of a display that needs no records ([needsLookup] is false).
  static List<DisplayRow> withoutLookup(Display display) =>
      _rows(null, display, const []);

  static List<DisplayRow> _rows(
    Section? section,
    Display display,
    List<Meteorite> onDisplay,
  ) {
    final number = display.number;
    final placed = section == null || number == null
        ? <Meteorite>[]
        : (onDisplay
              .where(
                (m) =>
                    m.onDisplay &&
                    m.section == section.id &&
                    m.displayNumber == number,
              )
              .toList()
            ..sort(Meteorite.compareForList));
    return [
      for (final m in placed) DisplayRow(name: m.meteoriteName, meteorite: m),
      for (final entry in display.meteorites) DisplayRow(name: entry.name),
    ];
  }
}
