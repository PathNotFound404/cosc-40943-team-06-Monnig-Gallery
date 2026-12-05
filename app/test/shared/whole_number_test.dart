import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/shared/whole_number.dart';

void main() {
  test('a whole number written as a number or as text is read', () {
    expect(wholeNumberFromJson(6), 6);
    expect(wholeNumberFromJson(6.0), 6);
    expect(wholeNumberFromJson('6'), 6);
    expect(wholeNumberFromJson(' 17 '), 17);
  });

  test('anything else is null, and nothing throws', () {
    for (final value in <Object?>[
      6.5,
      double.nan,
      double.infinity,
      '6.0',
      'six',
      '',
      null,
      true,
      [6],
      {'number': 6},
    ]) {
      expect(wholeNumberFromJson(value), isNull, reason: '$value');
    }
  });
}
