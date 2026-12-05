// UC-DAT-search-database, "what matches, sort order, 5c" (dat.md, Tests):
// MeteoriteSearch alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_search.dart';

const _sikhote = Meteorite(
  monnigNumber: 'M350.1',
  meteoriteName: 'Sikhote-Alin',
);
const _stLouis = Meteorite(monnigNumber: 'M500.1', meteoriteName: 'St. Louis');
const _gibeon = Meteorite(monnigNumber: 'M12.1', meteoriteName: 'Gibeon');

List<String> _numbers(List<Meteorite>? list) =>
    list!.map((m) => m.monnigNumber).toList();

void main() {
  group('what matches', () {
    test('ignores case, spaces and hyphens', () {
      for (final text in ['sikhote alin', 'SIKHOTE-ALIN', 'sikhotealin']) {
        expect(_numbers(MeteoriteSearch.apply([_sikhote], text)), [
          'M350.1',
        ], reason: text);
      }
    });

    test('ignores every character that is not a letter or digit', () {
      expect(_numbers(MeteoriteSearch.apply([_stLouis], 'st louis')), [
        'M500.1',
      ]);
      const talbachat = Meteorite(
        monnigNumber: 'M1.1',
        meteoriteName: "Talbachat n'ait Isfoul (b)",
      );
      expect(MeteoriteSearch.apply([talbachat], 'nait isfoulb'), hasLength(1));
    });

    test('ignores accents, typed or in the name', () {
      expect(_numbers(MeteoriteSearch.apply([_gibeon], 'gibéon')), ['M12.1']);
      const accented = Meteorite(monnigNumber: 'M2.1', meteoriteName: 'Łódź');
      expect(MeteoriteSearch.apply([accented], 'lodz'), hasLength(1));
      // A decomposed é (e + combining acute) folds to e.
      expect(MeteoriteSearch.apply([_gibeon], 'gibéon'), hasLength(1));
    });

    test('fold turns special letters into their base letters', () {
      expect(MeteoriteSearch.fold('Straße Æ Œ Ø Đ Ł'), 'strasseaeoeodl');
      expect(MeteoriteSearch.fold('Roosevelt Co. 102'), 'rooseveltco102');
    });

    test('matches anywhere in the name', () {
      expect(MeteoriteSearch.apply([_sikhote], 'alin'), hasLength(1));
      expect(MeteoriteSearch.apply([_sikhote], 'xyz'), isEmpty);
    });
  });

  test('sort order: names that start with the text first, then the rest, '
      'each by compareForList', () {
    const meteorites = [
      Meteorite(monnigNumber: 'M3.1', meteoriteName: 'Gold Basin'),
      Meteorite(monnigNumber: 'M2.2', meteoriteName: 'Old Woman'),
      Meteorite(monnigNumber: 'M2.1', meteoriteName: 'old woman'),
      Meteorite(monnigNumber: 'M4.1', meteoriteName: 'Bold'),
      Meteorite(monnigNumber: 'M5.1', meteoriteName: 'Oldham'),
    ];
    expect(_numbers(MeteoriteSearch.apply(meteorites, 'old')), [
      'M2.1',
      'M2.2',
      'M5.1',
      'M4.1',
      'M3.1',
    ]);
  });

  test('5c: a record with no name never matches', () {
    const noName = Meteorite(monnigNumber: 'M9.1', meteoriteName: '');
    expect(MeteoriteSearch.apply([noName, _gibeon], 'g'), [_gibeon]);
  });

  test('3b, 3c: empty, only-spaces and only-punctuation text is no search', () {
    for (final text in ['', '   ', '-.()\'', ' - ']) {
      expect(MeteoriteSearch.apply([_gibeon], text), isNull, reason: text);
    }
  });

  test('a 1,000-character name or text never throws', () {
    final long = Meteorite(monnigNumber: 'M7.1', meteoriteName: 'a' * 1000);
    expect(MeteoriteSearch.apply([long], 'a' * 1000), [long]);
    expect(MeteoriteSearch.apply([_gibeon], 'é-' * 1000), isEmpty);
  });
}
