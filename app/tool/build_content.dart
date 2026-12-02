// Builds the app's bundled content from docs/data (`KD-bundled-content`).
//
//   cd app
//   dart run tool/build_content.dart
//
// Reads:
//   docs/data/meteoriteCollection.json                  the gallery catalog, one row per specimen
//   docs/data/meteoriteCollectionWithDiscription.json   descriptions and photo file names
//   docs/data/sections.json                             rooms and sections (OI-23)
//   docs/data/photos/                                   meteorite photos, if any (optional)
//
// Writes (overwriting what is there):
//   app/assets/content/meteorites.json
//   app/assets/content/rooms.json
//   app/assets/content/sections.json
//   app/assets/images/<monnigNumber>[-n].<ext>
//
// Field names are SRS §7.2's, camelCase, one file per kind of record
// (architecture §8.2.3), so Firestore documents can use the same names in
// Spring (`KD-firestore`). This conversion runs before a release, never in the
// app. Run it again whenever a file in docs/data changes, and commit the
// output.
import 'dart:convert';
import 'dart:io';

/// Catalog numbers that are wrong in the source files, and what they should
/// be. Each was checked by hand against the meteorite's name.
const _numberCorrections = {
  // Specimen "N1309.2" is NWA 3133, which is M1309 everywhere else.
  'N1309': 'M1309',
  // The description of Benguerir is filed under M12031; the catalog has
  // Benguerir as M1203 (specimen M1203.1).
  'M12031': 'M1203',
};

/// ON_DISPLAY values that mean "in the gallery". "Yes - Admissions Office"
/// is deliberately not one: a visitor can't find it in the gallery.
const _onDisplayValues = {'yes', 'some'};

const _imageExtensions = ['.png', '.jpg', '.jpeg', '.webp'];

final _warnings = <String>[];
void _warn(String message) => _warnings.add(message);

void main() {
  final appDir = File.fromUri(Platform.script).parent.parent;
  final dataDir = Directory('${appDir.parent.path}/docs/data');
  final contentDir = Directory('${appDir.path}/assets/content');
  final imagesDir = Directory('${appDir.path}/assets/images');
  final photosDir = Directory('${dataDir.path}/photos');

  final catalog = _readList('${dataDir.path}/meteoriteCollection.json');
  final described = _readList(
    '${dataDir.path}/meteoriteCollectionWithDiscription.json',
  );
  final layout = _readJson('${dataDir.path}/sections.json');

  final meteorites = _buildMeteorites(catalog, described);
  _attachImages(meteorites, described, photosDir, imagesDir);

  final (rooms, sections) = _buildRoomsAndSections(layout);

  contentDir.createSync(recursive: true);
  _writeJson('${contentDir.path}/meteorites.json', meteorites.values.toList());
  _writeJson('${contentDir.path}/rooms.json', rooms);
  _writeJson('${contentDir.path}/sections.json', sections);

  final withDescription = meteorites.values
      .where((m) => m.containsKey('description'))
      .length;
  final withImages = meteorites.values
      .where((m) => m.containsKey('images'))
      .length;
  final onDisplay = meteorites.values
      .where((m) => m['onDisplay'] == true)
      .length;
  stdout.writeln(
    'Wrote ${meteorites.length} meteorites ($onDisplay on display, '
    '$withDescription with a description, $withImages with photos), '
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
/// meteorite (M8), keyed and sorted by name.
Map<String, Map<String, Object?>> _buildMeteorites(
  List<Map<String, dynamic>> catalog,
  List<Map<String, dynamic>> described,
) {
  final specimensByNumber = <String, List<Map<String, dynamic>>>{};
  for (final row in catalog) {
    final specimen = _text(row['SPECIMEN__']);
    if (specimen == null) {
      _warn(
        'Skipped a catalog row with no specimen number '
        '(${_text(row['METEORITE_']) ?? 'no name'}).',
      );
      continue;
    }
    final number = _monnigNumber(specimen.split('.').first);
    specimensByNumber.putIfAbsent(number, () => []).add(row);
  }

  final descriptions = <String, String>{};
  for (final row in described) {
    final number = _monnigNumber(_text(row['CATALOG']) ?? '');
    final text = _text(row['DESCRIPTION']);
    if (!specimensByNumber.containsKey(number)) {
      _warn(
        'Description for ${_text(row['METEORITE_'])} ($number) matches no '
        'catalog number; not used.',
      );
    } else if (text != null) {
      descriptions[number] = text;
    }
  }

  final records = <Map<String, Object?>>[];
  specimensByNumber.forEach((number, rows) {
    String? first(String key) {
      for (final row in rows) {
        final value = _known(row[key]);
        if (value != null) return value;
      }
      return null;
    }

    final record = <String, Object?>{
      'monnigNumber': number,
      'meteoriteName': _name(number, rows),
      'class': first('CLASS'),
      'group': first('GROUP'),
      'country': first('COUNTRY'),
      'locationFound': first('LOCATION'),
      // Kept as the catalog gives it: a year, a date, or a time and date.
      'dateFound': first('DATE_FOUND'),
      'fall': _yesNo(first('FALL_') ?? first('FALL')),
      'onDisplay': rows.any(
        (r) => _onDisplayValues.contains(_text(r['ON_DISPLAY'])?.toLowerCase()),
      ),
      if (descriptions[number] != null)
        'description': {'en': descriptions[number]},
    }..removeWhere((_, value) => value == null);
    records.add(record);
  });

  records.sort((a, b) {
    final byName = (a['meteoriteName'] as String).toLowerCase().compareTo(
      (b['meteoriteName'] as String).toLowerCase(),
    );
    return byName != 0
        ? byName
        : (a['monnigNumber'] as String).compareTo(b['monnigNumber'] as String);
  });
  return {for (final r in records) r['monnigNumber'] as String: r};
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
// Photos

/// Copies each meteorite's photos into [imagesDir] as `<monnigNumber>.<ext>`
/// (then `-2`, `-3`, ...) and lists them in its `images` field. A photo is
/// found in [photosDir] either by the file name in the descriptions file's
/// PICTURES column, or by being named after the Monnig number (M8.png,
/// M8-2.jpg), which is how new photos should be named (OI-54).
void _attachImages(
  Map<String, Map<String, Object?>> meteorites,
  List<Map<String, dynamic>> described,
  Directory photosDir,
  Directory imagesDir,
) {
  // Start clean so a removed photo doesn't stay in the app.
  if (imagesDir.existsSync()) {
    for (final f in imagesDir.listSync().whereType<File>()) {
      if (_isImage(f.path)) f.deleteSync();
    }
  } else {
    imagesDir.createSync(recursive: true);
  }

  final photos = photosDir.existsSync()
      ? photosDir
            .listSync()
            .whereType<File>()
            .where((f) => _isImage(f.path))
            .toList()
      : <File>[];
  final photosByName = {
    for (final f in photos) _basename(f.path).toLowerCase(): f,
  };

  final sources = <String, List<File>>{};
  void add(String number, File file) {
    final list = sources.putIfAbsent(number, () => []);
    if (!list.any((f) => f.path == file.path)) list.add(file);
  }

  final missing = <String>[];
  for (final row in described) {
    final number = _monnigNumber(_text(row['CATALOG']) ?? '');
    final picture = _text(row['PICTURES']);
    if (picture == null || !meteorites.containsKey(number)) continue;
    final lower = picture.toLowerCase();
    final file =
        photosByName[lower] ??
        _imageExtensions
            .map((ext) => photosByName['$lower$ext'])
            .firstWhere((f) => f != null, orElse: () => null);
    if (file == null) {
      missing.add('$picture ($number)');
    } else {
      add(number, file);
    }
  }

  final byNumber = RegExp(r'^(M\d+)(?:-\d+)?\.[a-z]+$', caseSensitive: false);
  for (final file in photos..sort((a, b) => a.path.compareTo(b.path))) {
    final match = byNumber.firstMatch(_basename(file.path));
    if (match == null) continue;
    final number = match.group(1)!.toUpperCase();
    if (meteorites.containsKey(number)) {
      add(number, file);
    } else {
      _warn('Photo ${_basename(file.path)} matches no catalog number.');
    }
  }

  sources.forEach((number, files) {
    final paths = <String>[];
    for (var i = 0; i < files.length; i++) {
      final ext = _extension(files[i].path).toLowerCase();
      final name = i == 0 ? '$number$ext' : '$number-${i + 1}$ext';
      files[i].copySync('${imagesDir.path}/$name');
      paths.add('assets/images/$name');
    }
    meteorites[number]!['images'] = paths;
  });

  if (missing.isNotEmpty) {
    _warn(
      '${missing.length} photos named in the descriptions file are not in '
      'docs/data/photos: ${missing.join(', ')}.',
    );
  }
}

bool _isImage(String path) =>
    _imageExtensions.contains(_extension(path).toLowerCase());

String _basename(String path) => path.split(Platform.pathSeparator).last;

String _extension(String path) {
  final name = _basename(path);
  final dot = name.lastIndexOf('.');
  return dot < 0 ? '' : name.substring(dot);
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
    rooms.add({'id': room['id'], 'name': room['name'], 'order': room['order']});
    for (final section
        in (room['sections'] as List? ?? []).cast<Map<String, dynamic>>()) {
      sections.add({
        'id': section['id'],
        'roomId': room['id'],
        'name': section['name'],
        'order': section['order'],
        'displayNumbers': section['displayNumbers'] ?? [],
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

// ---------------------------------------------------------------------------
// Helpers

String? _text(Object? value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

/// Like [_text], but "Unknown" counts as missing, so the app shows its own
/// missing-field text (`FR-DATA-missing-field`).
String? _known(Object? value) {
  final s = _text(value);
  return s == null || s.toLowerCase() == 'unknown' ? null : s;
}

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
