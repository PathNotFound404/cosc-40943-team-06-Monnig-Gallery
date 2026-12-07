// UC-DAT-view-meteorite step 4 and 3c: class and group terms, and parsing the
// fields the view adds.
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/catalog_terms.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/l10n/app_localizations_en.dart';
import 'package:monnig_gallery/l10n/app_localizations_es.dart';

void main() {
  final en = AppLocalizationsEn();
  final es = AppLocalizationsEs();

  test('every canonical class and named group is in the table', () {
    for (final term in [
      'Ordinary Chondrite',
      'Carbonaceous Chondrite',
      'Enstatite Chondrite',
      'Chondrite',
      'Achondrite',
      'Primitive Achondrite',
      'Differentiated Achondrite',
      'Enstatite Achondrite',
      'Iron',
      'Eucrite',
      'Diogenite',
      'Howardite',
      'Ureilite',
      'Mesosiderite',
      'Pallasite',
      'Aubrite',
      'Angrite',
      'Shergottite',
      'Nakhlite',
      'Chassignite',
      'Acapulcoite',
      'Lodranite',
      'Winonaite',
      'Brachinite',
      'Ungrouped',
      'R Chondrite',
    ]) {
      expect(CatalogTerms.label(term, en), term);
      expect(CatalogTerms.label(term, es), isNot(term), reason: term);
    }
    // The same word in both languages.
    for (final term in ['Rumuruti', 'Lunar']) {
      expect(CatalogTerms.label(term, en), term);
      expect(CatalogTerms.label(term, es), term);
    }
    expect(CatalogTerms.label('Ordinary Chondrite', es), 'Condrita ordinaria');
  });

  test('a term the app does not know is shown as stored', () {
    for (final term in ['H', 'IAB', 'L/LL', 'Pallasite, PMG']) {
      expect(CatalogTerms.label(term, en), term);
      expect(CatalogTerms.label(term, es), term);
    }
  });

  test('composition is read like the other text fields and never throws', () {
    String? read(Object? value) =>
        Meteorite.fromJson({'composition': value}).composition;
    expect(read(' Olivine '), 'Olivine');
    expect(read('x' * 10000), hasLength(10000));
    for (final bad in [
      null,
      '',
      '  ',
      ['Olivine'],
      {'a': 1},
    ]) {
      expect(read(bad), isNull, reason: '$bad');
    }
  });
}
