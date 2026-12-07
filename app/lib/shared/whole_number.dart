/// A whole number from content JSON, written as a number (`6`, `6.0`) or as
/// text (`"6"`), else null. Display numbers are matched with this one rule
/// wherever they are read, so a display and the meteorites in it cannot
/// disagree about how a number is written. Never throws (§8.2.5).
int? wholeNumberFromJson(Object? json) => switch (json) {
  final int n => n,
  final double n when n.isFinite && n == n.roundToDouble() => n.toInt(),
  final String s => int.tryParse(s.trim()),
  _ => null,
};
