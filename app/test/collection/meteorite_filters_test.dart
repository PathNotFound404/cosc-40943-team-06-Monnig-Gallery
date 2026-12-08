// UC-DAT-filter-database: how filters combine (OR within, AND across), 6c,
// activeCount (POST-1) and the panel's choices (step 2). dat.md, Tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_filters.dart';

void main() {
  const toluca = Meteorite(
    monnigNumber: 'M8.1',
    meteoriteName: 'Toluca',
    meteoriteClass: 'Iron',
    group: 'IAB',
    country: 'Mexico',
    dateFound: '1776',
    onDisplay: true,
  );
  const sikhote = Meteorite(
    monnigNumber: 'M350.1',
    meteoriteName: 'Sikhote-Alin',
    meteoriteClass: 'Iron',
    group: 'IIAB',
    country: 'Russia',
    dateFound: '0105hrs, Feb. 12, 1947',
  );
  const abbott = Meteorite(
    monnigNumber: 'M398.1',
    meteoriteName: 'Abbott',
    meteoriteClass: 'Ordinary Chondrite',
    group: 'H',
    country: 'USA',
    dateFound: '1951-06',
    onDisplay: true,
  );
  // No country and no year (6c).
  const noCountryNoYear = Meteorite(
    monnigNumber: 'M1.1',
    meteoriteName: 'Nowhere',
    meteoriteClass: 'Iron',
    group: 'IAB',
    dateFound: 'Unknown',
  );
  const all = [abbott, noCountryNoYear, sikhote, toluca];

  List<String> names(List<Meteorite> list) => [
    for (final m in list) m.meteoriteName,
  ];

  group('apply', () {
    test('empty filters return the list as it is (4b)', () {
      expect(MeteoriteFilters.none.apply(all), same(all));
    });

    test('values within one filter are ORed', () {
      final filters = MeteoriteFilters(countries: {'Mexico', 'Russia'});
      expect(names(filters.apply(all)), ['Sikhote-Alin', 'Toluca']);
    });

    test('filters are ANDed, and the input order is kept', () {
      final filters = MeteoriteFilters(classes: {'Iron'}, groups: {'IAB', 'H'});
      expect(names(filters.apply(all)), ['Nowhere', 'Toluca']);
    });

    test('a value matches only by exact equality with the stored value', () {
      expect(MeteoriteFilters(countries: {'mexico'}).apply(all), isEmpty);
      expect(MeteoriteFilters(countries: {'Mex'}).apply(all), isEmpty);
    });

    test('a record with no country is excluded only while country is set '
        '(6c)', () {
      expect(
        names(MeteoriteFilters(classes: {'Iron'}).apply(all)),
        contains('Nowhere'),
      );
      expect(
        names(MeteoriteFilters(countries: {'Mexico'}).apply(all)),
        isNot(contains('Nowhere')),
      );
    });

    test('the year range includes both ends and reads written dates', () {
      expect(names(MeteoriteFilters(years: YearRange(1947, 1951)).apply(all)), [
        'Abbott',
        'Sikhote-Alin',
      ]);
      // "0105hrs, ..." is 1947, not 105.
      expect(
        names(MeteoriteFilters(years: YearRange(100, 200)).apply(all)),
        isEmpty,
      );
    });

    test('a record with no year is excluded only while the year filter is '
        'set (6c)', () {
      expect(
        names(MeteoriteFilters(years: YearRange(1, 3000)).apply(all)),
        isNot(contains('Nowhere')),
      );
    });

    test('onDisplayOnly keeps only records on display', () {
      expect(names(MeteoriteFilters(onDisplayOnly: true).apply(all)), [
        'Abbott',
        'Toluca',
      ]);
    });

    test('a 1,000-character value and unreadable dates never throw', () {
      final long = 'x' * 1000;
      final odd = [
        Meteorite(
          monnigNumber: 'M2.1',
          meteoriteName: long,
          meteoriteClass: long,
          country: long,
          dateFound: '9' * 1000,
        ),
        const Meteorite(
          monnigNumber: 'M3.1',
          meteoriteName: 'Odd',
          dateFound: '1952-13-40',
        ),
      ];
      expect(
        MeteoriteFilters(
          classes: {long},
          countries: {long},
          years: const YearRange(1, 3000),
        ).apply(odd),
        isEmpty,
      );
      expect(MeteoriteFilters(classes: {long}).apply(odd), hasLength(1));
    });
  });

  group('activeCount', () {
    test('counts each filter not at "All" (POST-1)', () {
      expect(MeteoriteFilters.none.activeCount, 0);
      expect(MeteoriteFilters.none.isEmpty, isTrue);
      expect(MeteoriteFilters(countries: {'Mexico', 'Chile'}).activeCount, 1);
      expect(
        MeteoriteFilters(
          classes: {'Iron'},
          groups: {'IAB'},
          compositions: {'x'},
          countries: {'Mexico'},
          years: YearRange(1900, 1950),
          onDisplayOnly: true,
        ).activeCount,
        6,
      );
    });
  });

  test('filters with the same choices are equal', () {
    expect(
      MeteoriteFilters(countries: {'Mexico', 'Chile'}),
      MeteoriteFilters(countries: {'Chile', 'Mexico'}),
    );
    expect(
      MeteoriteFilters(countries: {'Chile', 'Mexico'}).hashCode,
      MeteoriteFilters(countries: {'Mexico', 'Chile'}).hashCode,
    );
    expect(
      MeteoriteFilters(years: YearRange(1, 2)),
      isNot(MeteoriteFilters(years: YearRange(1, 3))),
    );
    expect(MeteoriteFilters.none, isNot(MeteoriteFilters(onDisplayOnly: true)));
  });

  group('FilterOptions.from', () {
    test('gives each filter its distinct stored values as exact strings', () {
      final options = FilterOptions.from([
        ...all,
        const Meteorite(
          monnigNumber: 'M9.1',
          meteoriteName: 'Variant',
          meteoriteClass: 'Ordinary chondrite',
          country: 'Mexico',
        ),
      ]);
      expect(options.classes.toSet(), {
        'Iron',
        'Ordinary Chondrite',
        'Ordinary chondrite',
      });
      expect(options.groups.toSet(), {'IAB', 'IIAB', 'H'});
      expect(options.countries.toSet(), {'Mexico', 'Russia', 'USA'});
      expect(options.countries, hasLength(3));
    });

    test('gives the distinct years in order, and no year for a record '
        'without one', () {
      final options = FilterOptions.from([
        ...all,
        const Meteorite(
          monnigNumber: 'M5',
          meteoriteName: 'B',
          dateFound: '1776',
        ),
      ]);
      expect(options.years, [1776, 1947, 1951]);
    });

    test('a filter no record has a value for has no choices', () {
      expect(FilterOptions.from(all).compositions, isEmpty);
      expect(FilterOptions.from(const []).years, isEmpty);
    });
  });
}
