import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';

void main() {
  Meteorite read(Object? description) =>
      Meteorite.fromJson({'description': description});

  test('a plain-text description is the English one', () {
    final m = read('A stone.');
    expect(m.descriptionFor('en'), 'A stone.');
    expect(m.descriptionFor('es'), isNull);
  });

  test('descriptions by language are kept', () {
    final m = read({'en': 'A stone.', 'es': 'Una piedra.'});
    expect(m.descriptionFor('es'), 'Una piedra.');
  });

  test('a blank or wrongly typed description is none', () {
    expect(read('  ').descriptionFor('en'), isNull);
    expect(read(7).descriptionFor('en'), isNull);
  });
}
