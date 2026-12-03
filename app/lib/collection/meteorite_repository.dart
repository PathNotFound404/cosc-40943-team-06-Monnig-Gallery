import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'meteorite.dart';

/// The only way screens get meteorite records (architecture §5.2, Content
/// Repository). Release 1.0 reads the bundled JSON (`KD-bundled-content`);
/// Spring will read Firestore (`KD-firestore`). Screens never know which.
abstract class MeteoriteRepository {
  /// Every meteorite, in alphabetical order by name.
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
  /// Every meteorite, in alphabetical order by name.
  Future<List<Meteorite>> records();

  @override
  Future<List<Meteorite>> getAll() async => List.unmodifiable(await records());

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

/// Reads `assets/content/meteorites.json`, which `tool/build_content.dart`
/// builds from docs/data (`KD-bundled-content`). The file is read once, on
/// first use. No other code reads the content files: in Spring a Firestore
/// repository replaces this class and nothing else (`KD-firestore`).
class BundledMeteoriteRepository with ListMeteoriteQueries {
  BundledMeteoriteRepository({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/content/meteorites.json';

  final AssetBundle _bundle;
  Future<List<Meteorite>>? _records;

  @override
  Future<List<Meteorite>> records() => _records ??= _load();

  Future<List<Meteorite>> _load() async {
    try {
      final json = jsonDecode(await _bundle.loadString(assetPath));
      final meteorites = json is List
          ? json
                .whereType<Map<String, dynamic>>()
                .map(Meteorite.fromJson)
                .where((m) => m.monnigNumber.isNotEmpty)
                .toList()
          : <Meteorite>[];
      return meteorites..sort(_byName);
    } catch (error) {
      // A missing or broken file shows an empty collection, not a crash
      // (`ROB-no-crash-on-bad-data`).
      debugPrint('BundledMeteoriteRepository: cannot read $assetPath: $error');
      return const [];
    }
  }
}

/// A handful of hard-coded meteorites, loosely based on docs/data. Used in
/// tests.
class FakeMeteoriteRepository with ListMeteoriteQueries {
  FakeMeteoriteRepository([List<Meteorite>? meteorites])
    : _meteorites = [...(meteorites ?? sampleMeteorites)]..sort(_byName);

  final List<Meteorite> _meteorites;

  @override
  Future<List<Meteorite>> records() async => _meteorites;
}

int _byName(Meteorite a, Meteorite b) =>
    a.meteoriteName.toLowerCase().compareTo(b.meteoriteName.toLowerCase());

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
