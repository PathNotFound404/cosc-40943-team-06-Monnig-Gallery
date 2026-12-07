// UC-DAT-view-meteorite 3c: dates are shown to the precision the record holds.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:monnig_gallery/collection/found_date.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('es');
  });

  void expectDate(String value, {required String en, required String es}) {
    expect(FoundDate.format(value, 'en'), en, reason: value);
    expect(FoundDate.format(value, 'es'), es, reason: value);
  }

  test('a year, a month and a day keep their precision', () {
    expectDate('1951', en: '1951', es: '1951');
    expectDate('1952-06', en: 'Jun 1952', es: 'jun 1952');
    expectDate('1952-06-10', en: 'Jun 10, 1952', es: '10 jun 1952');
  });

  test("the catalog's written dates are read, without the time of day", () {
    for (final value in [
      'June 10, 1952',
      'Jun. 10, 1952',
      'Jun.10. 1952',
      '1105hrs, June 10, 1952',
      '1105 hrs, June 10, 1952',
      '0100hrs., June 10, 1952',
      '2045hrd, June 10, 1952',
      '11:47hrs, June 10, 1952',
      '15:50; June 10, 1952',
    ]) {
      expectDate(value, en: 'Jun 10, 1952', es: '10 jun 1952');
    }
    expectDate('June, 1959', en: 'Jun 1959', es: 'jun 1959');
    expectDate('Jun., 1959', en: 'Jun 1959', es: 'jun 1959');
    expect(FoundDate.format('Sept. 17, 1945', 'en'), contains('17, 1945'));
  });

  test('anything else is missing and never throws', () {
    for (final value in [
      null,
      '',
      'Unknown',
      'garbage',
      '1952-13-40',
      '1952-02-30',
      'Feb. 30, 1952',
      'June 0, 1952',
      '1920 or 1921',
      'before 1776',
      'Mat 2, 1939',
      'De 2, 1939',
      '1950s',
      '10/6/1952',
      '9' * 1000,
    ]) {
      expect(FoundDate.format(value, 'en'), isNull, reason: '$value');
    }
  });
}
