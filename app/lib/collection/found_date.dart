import 'package:intl/intl.dart';

/// Formats a record's `dateFound` text for the view, only to the precision
/// it holds (`UC-DAT-view-meteorite`, architecture §8.2.2).
///
/// It reads `YYYY`, `YYYY-MM` and `YYYY-MM-DD`, and the catalog's own English
/// forms, which the bundled file still holds: `July, 1959` and
/// `1145hrs, Nov. 22, 2004` (dat.md, Key decisions). A time of day is dropped.
abstract final class FoundDate {
  static final _iso = RegExp(r'^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?$');

  /// `1145hrs,`, `1830 hrs,`, `2045hrd,`, `11:47hrs,` or `15:50;`.
  static final _leadingTime = RegExp(
    r'^(?:\d{1,2}[:.]?\d{2}\s*hr[sd]|\d{1,2}:\d{2})[\s.,;]*',
  );

  /// A month name, an optional day, and a year.
  static final _written = RegExp(
    r'^([A-Za-z]+)[\s.,]*(?:(\d{1,2})[\s.,]+)?(\d{4})$',
  );

  static const _months = [
    'january',
    'february',
    'march',
    'april',
    'may',
    'june',
    'july',
    'august',
    'september',
    'october',
    'november',
    'december',
  ];

  /// [value] in [locale]'s date format, or null when it is missing, is not a
  /// date this reads (`1920 or 1921`), or is impossible (`1952-13-40`).
  /// Never throws (`ROB-no-crash-on-bad-data`).
  static String? format(String? value, String locale) {
    try {
      final parts = _date(value);
      if (parts == null) return null;
      final (date, month, day) = parts;
      final format = month == null
          ? DateFormat.y(locale)
          : day == null
          ? DateFormat.yMMM(locale)
          : DateFormat.yMMMd(locale);
      return format.format(date);
    } catch (_) {
      return null;
    }
  }

  /// The year of [value], or null exactly when [format] gives null for it,
  /// so the filter and the view agree on which records have a year
  /// (`UC-DAT-filter-database`; dat.md, Components). Never throws.
  static int? year(String? value) {
    try {
      return _date(value)?.$1.year;
    } catch (_) {
      return null;
    }
  }

  /// The date [value] names, with the month and day it gives, or null when
  /// it is missing, unreadable or impossible.
  static (DateTime, int?, int?)? _date(String? value) {
    if (value == null) return null;
    final parts = _parse(value.trim());
    if (parts == null) return null;
    final (year, month, day) = parts;
    final date = DateTime.utc(year, month ?? 1, day ?? 1);
    // DateTime rolls an impossible date over into another one.
    if (date.month != (month ?? 1) || date.day != (day ?? 1)) return null;
    return (date, month, day);
  }

  static (int, int?, int?)? _parse(String text) {
    final iso = _iso.firstMatch(text);
    if (iso != null) {
      return (int.parse(iso[1]!), _number(iso[2]), _number(iso[3]));
    }
    final written = _written.firstMatch(text.replaceFirst(_leadingTime, ''));
    if (written == null) return null;
    final month = _monthNumber(written[1]!);
    if (month == null) return null;
    return (int.parse(written[3]!), month, _number(written[2]));
  }

  static int? _number(String? digits) =>
      digits == null ? null : int.parse(digits);

  /// A full month name, or its first three or more letters (`Sept`).
  static int? _monthNumber(String name) {
    if (name.length < 3) return null;
    final index = _months.indexWhere((m) => m.startsWith(name.toLowerCase()));
    return index < 0 ? null : index + 1;
  }
}
