import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../shared/content_load_exception.dart';
import 'meteorite.dart';

/// The only way screens get meteorite records (architecture §5.2, Content
/// Repository). Release 1.0 reads the bundled JSON (`KD-bundled-content`);
/// Spring will read Firestore (`KD-firestore`). Screens never know which.
abstract class MeteoriteRepository {
  /// Every readable meteorite, in [Meteorite.compareForList] order
  /// (`UC-DAT-browse-database`). Throws `ContentLoadException` when the
  /// content cannot be loaded (3a).
  Future<List<Meteorite>> getAll();

  /// The meteorite with this Monnig number, or null if there is none.
  Future<Meteorite?> getByMonnigNumber(String monnigNumber);

  /// Meteorites whose name or Monnig number contains [query], ignoring case
  /// (`UC-DAT-search-database`).
  Future<List<Meteorite>> search(String query);

  /// Meteorites currently on display in the gallery
  /// (`UC-DAT-view-on-display-items`).
  Future<List<Meteorite>> getOnDisplay();
}

/// The queries, answered from a list of every meteorite in memory. A
/// repository that can load the whole list (the bundled file now, one
/// Firestore read per launch in Spring) only has to supply [records].
mixin ListMeteoriteQueries implements MeteoriteRepository {
  /// Every meteorite, unmodifiable, in [Meteorite.compareForList] order.
  Future<List<Meteorite>> records();

  @override
  Future<List<Meteorite>> getAll() => records();

  @override
  Future<Meteorite?> getByMonnigNumber(String monnigNumber) async {
    for (final m in await records()) {
      if (m.monnigNumber == monnigNumber) return m;
    }
    return null;
  }

  @override
  Future<List<Meteorite>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return getAll();
    return (await records())
        .where(
          (m) =>
              m.meteoriteName.toLowerCase().contains(q) ||
              m.monnigNumber.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Future<List<Meteorite>> getOnDisplay() async =>
      (await records()).where((m) => m.onDisplay).toList();
}

/// Reads `assets/content/meteorites.json` (`KD-bundled-content`). No other
/// code reads the content files: in Spring a Firestore repository replaces
/// this class and nothing else (`KD-firestore`).
///
/// The file is parsed once per launch and the sorted list kept in memory
/// (architecture §8.2.8). Only a successful load is kept: a call made while
/// a load is running shares that load, and after a failed load the next call
/// reads the file again (`UC-DAT-browse-database` 3a2).
class BundledMeteoriteRepository with ListMeteoriteQueries {
  BundledMeteoriteRepository({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/content/meteorites.json';

  final AssetBundle _bundle;
  List<Meteorite>? _cache;
  Future<List<Meteorite>>? _loading;

  @override
  Future<List<Meteorite>> records() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _loading ??= _load()
        .then((list) => _cache = list)
        .whenComplete(() => _loading = null);
  }

  /// Throws [ContentLoadException] if the file is missing, is not valid JSON
  /// (a truncated file is not), is not a list, or has entries but none that
  /// can be read (3a). An empty list is 3b, not a failure. Entries that are
  /// not objects, or have no `monnigNumber`, are left out (3c2).
  Future<List<Meteorite>> _load() async {
    Object? json;
    try {
      // cache: false, so a failed read is never replayed by the bundle and
      // the 1.5 MB text is not kept beside the parsed list.
      json = jsonDecode(await _bundle.loadString(assetPath, cache: false));
    } catch (error) {
      return _fail('cannot read $assetPath: $error');
    }
    if (json is! List) return _fail('$assetPath is not a JSON array');

    final meteorites = <Meteorite>[];
    for (final entry in json) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final meteorite = Meteorite.fromJson(entry);
        if (meteorite.monnigNumber.isNotEmpty) meteorites.add(meteorite);
      } catch (error) {
        // fromJson should never throw (ROB-no-crash-on-bad-data); if it
        // does, that one record is left out like any unreadable one.
        debugPrint('BundledMeteoriteRepository: skipped a record: $error');
      }
    }
    if (json.isNotEmpty && meteorites.isEmpty) {
      return _fail('$assetPath has no readable record');
    }
    meteorites.sort(Meteorite.compareForList);
    return List<Meteorite>.unmodifiable(meteorites);
  }

  Never _fail(String cause) {
    debugPrint('BundledMeteoriteRepository: $cause');
    throw ContentLoadException(cause);
  }
}

/// A handful of hard-coded meteorites, loosely based on docs/data. Used in
/// tests. Sorted like the real repository.
class FakeMeteoriteRepository with ListMeteoriteQueries {
  FakeMeteoriteRepository([List<Meteorite>? meteorites])
    : _meteorites = List<Meteorite>.unmodifiable(
        <Meteorite>[...(meteorites ?? sampleMeteorites)]
          ..sort(Meteorite.compareForList),
      );

  final List<Meteorite> _meteorites;

  @override
  Future<List<Meteorite>> records() async => _meteorites;
}

/// Fake records. Not authoritative: real content comes from docs/data.
const List<Meteorite> sampleMeteorites = [
  Meteorite(
    monnigNumber: 'M8',
    meteoriteName: 'Toluca',
    meteoriteClass: 'Iron',
    group: 'IAB',
    country: 'Mexico',
    locationFound: 'Xiquipilco, Mexico State, Mexico',
    dateFound: '1776',
    fall: false,
    onDisplay: true,
    descriptions: {
      'en':
          'The Toluca meteorite was found before 1776 in Xiquipilco, Mexico. '
          'The gallery is home to 15 pieces of it.',
      'es':
          'El meteorito Toluca fue hallado antes de 1776 en Xiquipilco, '
          'México. La galería alberga 15 piezas de él.',
    },
  ),
  Meteorite(
    monnigNumber: 'M350',
    meteoriteName: 'Sikhote-Alin',
    meteoriteClass: 'Iron',
    group: 'IIAB',
    country: 'Russia',
    locationFound: 'Primorskiy Kray, Russia',
    dateFound: '1947',
    fall: true,
    onDisplay: true,
    descriptions: {
      'en':
          'This meteorite was seen falling in Eastern Siberia on the morning '
          'of February 12, 1947.',
    },
  ),
  Meteorite(
    monnigNumber: 'M398',
    meteoriteName: 'Abbott',
    meteoriteClass: 'Stone',
    group: 'H',
    country: 'USA',
    locationFound: 'Colfax County, New Mexico, USA',
    dateFound: '1951',
    fall: false,
  ),
  Meteorite(
    monnigNumber: 'M129',
    meteoriteName: 'Springwater',
    meteoriteClass: 'Stony-iron',
    group: 'Pallasite',
    country: 'Canada',
    onDisplay: true,
  ),
  Meteorite(
    monnigNumber: 'M1431',
    meteoriteName: 'NWA 5000',
    meteoriteClass: 'Stone',
    group: 'Lunar',
  ),
];
