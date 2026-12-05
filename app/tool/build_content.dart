// Builds the app's bundled content from docs/data (`KD-bundled-content`).
//
//   cd app
//   dart run tool/build_content.dart
//
// Reads (never changes):
//   docs/data/meteoriteCollection.json                  the gallery catalog, one row per specimen
//   docs/data/meteoriteCollectionWithDiscription.json   descriptions and photo names
//   docs/data/sections.json                             rooms, sections and the map (OI-23)
//
// Writes (overwriting what is there):
//   app/assets/content/meteorites.json
//   app/assets/content/rooms.json
//   app/assets/content/sections.json
//   app/assets/content/gallery-map.json
//
// Every column of the source data is kept, renamed to camelCase (SRS §7.2,
// architecture §8.2.3), so Firestore documents can use the same names in
// Spring (`KD-firestore`). Values are kept as written, "Unknown" included;
// only empty values are left out. Each meteorite record holds:
//   - summary fields the app uses (name, class, onDisplay, ...), taken from
//     the catalog;
//   - `specimens`: every catalog row for that meteorite, all columns;
//   - `description` and `picture` from the descriptions file, and
//     `descriptionRecord`: that file's other columns, which often disagree
//     with the catalog. The catalog wins in the summary fields.
//
// This conversion runs before a release, never in the app. Run it again
// whenever a file in docs/data changes, and commit the output.
import 'dart:convert';
import 'dart:io';

/// Catalog numbers that are wrong in the source files, and what they should
/// be. Used only to match records; the original numbers stay in the output
/// (`specimenNumber`, `descriptionRecord.catalog`).
const _numberCorrections = {
  // Specimen "N1309.2" is NWA 3133, which is M1309 everywhere else.
  'N1309': 'M1309',
  // The description of Benguerir is filed under M12031; the catalog has
  // Benguerir as M1203 (specimen M1203.1).
  'M12031': 'M1203',
};

/// Catalog columns and their names in the content files.
const _catalogFields = {
  'SPECIMEN__': 'specimenNumber',
  'METEORITE_': 'meteoriteName',
  'CLASS': 'class',
  'GROUP': 'group',
  'CLAN': 'clan',
  'TYPE': 'type',
  'COUNTRY': 'country',
  'LOCATION': 'locationFound',
  'DATE_FOUND': 'dateFound',
  'FALL_': 'fall',
  'FALL': 'fallAlt',
  'CIRCUMSTAN': 'circumstances',
  'WEIGHT_OF_': 'weight',
  'TOTAL_KNOW': 'totalKnownWeight',
  'ON_DISPLAY': 'onDisplay',
  'ON_LOAN_': 'onLoan',
  'TEACHING_C': 'teachingCollection',
  'NOTES': 'notes',
  'FIELD_14': 'field14',
  'FIELD_25': 'field25',
};

/// Descriptions-file columns that go in `descriptionRecord`. DESCRIPTION and
/// PICTURES go on the meteorite itself.
const _descriptionFields = {
  'CATALOG': 'catalog',
  'METEORITE_': 'meteoriteName',
  'CATEGORY': 'category',
  'CLASS': 'class',
  'GROUP': 'group',
  'LOCATION': 'locationFound',
  'DATE_FOUND': 'dateFound',
};

final _warnings = <String>{};
void _warn(String message) => _warnings.add(message);

void main() {
  final appDir = File.fromUri(Platform.script).parent.parent;
  final dataDir = Directory('${appDir.parent.path}/docs/data');
  final contentDir = Directory('${appDir.path}/assets/content');

  final catalog = _readList('${dataDir.path}/meteoriteCollection.json');
  final described = _readList(
    '${dataDir.path}/meteoriteCollectionWithDiscription.json',
  );
  final layout = _readJson('${dataDir.path}/sections.json');

  final meteorites = _buildMeteorites(catalog, described);
  final (rooms, sections) = _buildRoomsAndSections(layout);
  final map = _buildMap(layout);

  contentDir.createSync(recursive: true);
  _writeJson('${contentDir.path}/meteorites.json', meteorites);
  _writeJson('${contentDir.path}/rooms.json', rooms);
  _writeJson('${contentDir.path}/sections.json', sections);
  _writeJson('${contentDir.path}/gallery-map.json', map);

  final specimens = meteorites.fold<int>(
    0,
    (n, m) => n + (m['specimens'] as List).length,
  );
  final onDisplay = meteorites.where((m) => m['onDisplay'] == true).length;
  final withDescription = meteorites
      .where((m) => m.containsKey('description'))
      .length;
  stdout.writeln(
    'Wrote ${meteorites.length} meteorites ($specimens specimens, '
    '$onDisplay on display, $withDescription with a description), '
    '${rooms.length} rooms and ${sections.length} sections.',
  );
  if (_warnings.isNotEmpty) {
    stdout.writeln('\n${_warnings.length} warnings:');
    for (final w in _warnings) {
      stdout.writeln('  - $w');
    }
  }
}

// ---------------------------------------------------------------------------
// Meteorites

/// Groups the catalog's specimen rows (M8.1, M8.2, ...) into one record per
/// meteorite (M8), sorted by name.
List<Map<String, Object?>> _buildMeteorites(
  List<Map<String, dynamic>> catalog,
  List<Map<String, dynamic>> described,
) {
  final rowsByNumber = <String, List<Map<String, dynamic>>>{};
  final noNumber = <Map<String, dynamic>>[];
  for (final row in catalog) {
    final specimen = _text(row['SPECIMEN__']);
    if (specimen == null) {
      noNumber.add(row);
    } else {
      final number = _monnigNumber(specimen.split('.').first);
      rowsByNumber.putIfAbsent(number, () => []).add(row);
    }
  }

  // A row with no specimen number joins the meteorite with its name.
  for (final row in noNumber) {
    final name = _text(row['METEORITE_'])?.toLowerCase();
    final match = rowsByNumber.values.where(
      (rows) => rows.any((r) => _text(r['METEORITE_'])?.toLowerCase() == name),
    );
    if (name != null && match.isNotEmpty) {
      match.first.add(row);
    } else {
      _warn(
        'Catalog row with no specimen number and no matching name '
        '(${_text(row['METEORITE_']) ?? 'no name'}); not used.',
      );
    }
  }

  final records = <String, Map<String, Object?>>{};
  rowsByNumber.forEach((number, rows) {
    /// The first known value of [key] among the specimens, else the first
    /// value at all (which may be "Unknown").
    String? first(String key) {
      String? fallback;
      for (final row in rows) {
        final value = _text(row[key]);
        if (value == null) continue;
        if (value.toLowerCase() != 'unknown') return value;
        fallback ??= value;
      }
      return fallback;
    }

    records[number] = {
      'monnigNumber': number,
      'meteoriteName': _name(number, rows),
      'class': first('CLASS'),
      'group': first('GROUP'),
      'country': first('COUNTRY'),
      'locationFound': first('LOCATION'),
      // Kept as the catalog gives it: a year, a date, or a time and date.
      'dateFound': first('DATE_FOUND'),
      'fall': _yesNo(first('FALL_') ?? first('FALL')),
      // Only "Yes" counts; "Some", "Yes - Admissions Office" and the rest
      // don't, for now. Each specimen keeps its own text.
      'onDisplay': rows.any(
        (r) => _text(r['ON_DISPLAY'])?.toLowerCase() == 'yes',
      ),
      'specimens': [for (final r in rows) _rename(r, _catalogFields)],
    }..removeWhere((_, value) => value == null);
  });

  for (final row in described) {
    final number = _monnigNumber(_text(row['CATALOG']) ?? '');
    final record = records[number];
    if (record == null) {
      _warn(
        'Description for ${_text(row['METEORITE_'])} ($number) matches no '
        'catalog number; not used.',
      );
      continue;
    }
    final description = _text(row['DESCRIPTION']);
    final picture = _text(row['PICTURES']);
    if (description != null) record['description'] = {'en': description};
    if (picture != null) record['picture'] = picture;
    record['descriptionRecord'] = _rename(row, _descriptionFields);
  }

  return records.values.toList()..sort((a, b) {
    final byName = (a['meteoriteName'] as String).toLowerCase().compareTo(
      (b['meteoriteName'] as String).toLowerCase(),
    );
    return byName != 0
        ? byName
        : (a['monnigNumber'] as String).compareTo(b['monnigNumber'] as String);
  });
}

/// [row]'s non-empty values under their new names, in [names]' order. Warns
/// about a column [names] doesn't know, so a new column isn't lost silently.
Map<String, Object?> _rename(
  Map<String, dynamic> row,
  Map<String, String> names,
) {
  for (final key in row.keys) {
    if (!names.containsKey(key) &&
        key != 'DESCRIPTION' &&
        key != 'PICTURES') {
      _warn('Unknown column "$key"; add it to build_content.dart.');
    }
  }
  return {
    for (final e in names.entries)
      if (_value(row[e.key]) != null) e.value: _value(row[e.key]),
  };
}

/// "157" → "M157", "n1309" → "M1309" (see [_numberCorrections]).
String _monnigNumber(String raw) {
  var number = raw.trim().toUpperCase();
  if (RegExp(r'^\d+$').hasMatch(number)) number = 'M$number';
  return _numberCorrections[number] ?? number;
}

/// The name most of a meteorite's specimens use; warns if they disagree.
String _name(String number, List<Map<String, dynamic>> rows) {
  final counts = <String, int>{};
  for (final row in rows) {
    final name = _text(row['METEORITE_']);
    if (name != null) counts[name] = (counts[name] ?? 0) + 1;
  }
  if (counts.isEmpty) {
    _warn('$number has no name in the catalog.');
    return number;
  }
  final names = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  if (names.length > 1) {
    _warn(
      '$number has specimens named ${names.join(' / ')}; using '
      '"${names.first}".',
    );
  }
  return names.first;
}

// ---------------------------------------------------------------------------
// Rooms and sections

/// Splits sections.json's nested rooms into one list of rooms and one list
/// of sections, each section naming its `roomId`.
(List<Map<String, Object?>>, List<Map<String, Object?>>) _buildRoomsAndSections(
  Object? layout,
) {
  if (layout is! Map || layout['rooms'] is! List) {
    _fail('docs/data/sections.json has no "rooms" list.');
  }
  final rooms = <Map<String, Object?>>[];
  final sections = <Map<String, Object?>>[];
  for (final room in (layout['rooms'] as List).cast<Map<String, dynamic>>()) {
    rooms.add({
      'id': room['id'],
      'name': room['name'],
      'order': room['order'],
      if (room['description'] != null) 'description': room['description'],
      if (room['buttonArea'] != null) 'buttonArea': room['buttonArea'],
    });
    for (final section
        in (room['sections'] as List? ?? []).cast<Map<String, dynamic>>()) {
      sections.add({
        'id': section['id'],
        'roomId': room['id'],
        'name': section['name'],
        'order': section['order'],
        if (section['description'] != null)
          'description': section['description'],
        'displays': _displays(section),
        if (section['region'] != null) 'region': section['region'],
        if (section['labelBox'] != null) 'labelBox': section['labelBox'],
      });
    }
  }
  rooms.sort((a, b) => (a['order'] as int).compareTo(b['order'] as int));

  // The entry and exit rooms are the first and last in walking order; check
  // that sections.json agrees, since they aren't written out separately.
  if (rooms.isNotEmpty &&
      (layout['entry'] != rooms.first['id'] ||
          layout['exit'] != rooms.last['id'])) {
    _warn(
      'sections.json says entry ${layout['entry']} and exit '
      '${layout['exit']}, but walking order starts at ${rooms.first['id']} '
      'and ends at ${rooms.last['id']}.',
    );
  }
  return (rooms, sections);
}

/// A section's displays, in walking order (docs/design/tour.md, Content
/// rules). docs/data/sections.json may list them in full, as `displays`, or
/// only by case number, as `displayNumbers`, which become displays with no
/// name and no meteorites.
List<Object?> _displays(Map<String, dynamic> section) {
  final displays = section['displays'];
  if (displays is List) return displays;
  final numbers = section['displayNumbers'];
  if (numbers is! List) return [];
  return [
    for (final n in numbers) {'number': n, 'meteorites': <Object?>[]},
  ];
}

/// The gallery map: its picture, size and landmarks (docs/design/tour.md,
/// Content rules). Copied as written; the app checks each field when it
/// reads it, and the bundled content test checks the real file.
Map<String, Object?> _buildMap(Object? layout) {
  final map = layout is Map ? layout['map'] : null;
  if (map is! Map) {
    _warn('docs/data/sections.json has no "map"; the app will list the rooms '
        'without a map.');
    return {};
  }
  return Map<String, Object?>.from(map);
}

// ---------------------------------------------------------------------------
// Helpers

/// [value] as trimmed text, or null if empty.
String? _text(Object? value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

/// [value] as the source gives it (a string trimmed, a number as is), or
/// null if empty.
Object? _value(Object? value) => value is String ? _text(value) : value;

bool? _yesNo(String? value) => switch (value?.toLowerCase()) {
  'yes' => true,
  'no' => false,
  _ => null,
};

Object? _readJson(String path) {
  final file = File(path);
  if (!file.existsSync()) _fail('Missing $path');
  return jsonDecode(file.readAsStringSync());
}

List<Map<String, dynamic>> _readList(String path) {
  final json = _readJson(path);
  if (json is! List) _fail('$path is not a JSON list.');
  return json.cast<Map<String, dynamic>>();
}

void _writeJson(String path, Object value) {
  File(
    path,
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(value)}\n');
}

Never _fail(String message) {
  stderr.writeln(message);
  exit(1);
}
