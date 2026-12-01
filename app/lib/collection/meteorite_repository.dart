import 'meteorite.dart';

/// The only way screens get meteorite records (architecture §5.2, Content
/// Repository). Release 1.0 will read the bundled JSON (`KD-bundled-content`);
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

/// A handful of hard-coded meteorites, loosely based on docs/data, so screens
/// can be built before the real content files exist. Also used in tests.
class FakeMeteoriteRepository implements MeteoriteRepository {
  FakeMeteoriteRepository([List<Meteorite>? meteorites])
    : _meteorites = [...(meteorites ?? sampleMeteorites)]
        ..sort((a, b) => a.meteoriteName.compareTo(b.meteoriteName));

  final List<Meteorite> _meteorites;

  @override
  Future<List<Meteorite>> getAll() async => List.unmodifiable(_meteorites);

  @override
  Future<Meteorite?> getByMonnigNumber(String monnigNumber) async {
    for (final m in _meteorites) {
      if (m.monnigNumber == monnigNumber) return m;
    }
    return null;
  }

  @override
  Future<List<Meteorite>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return getAll();
    return _meteorites
        .where(
          (m) =>
              m.meteoriteName.toLowerCase().contains(q) ||
              m.monnigNumber.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Future<List<Meteorite>> getOnDisplay() async =>
      _meteorites.where((m) => m.onDisplay).toList();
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
