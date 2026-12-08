import 'package:flutter/foundation.dart';

import 'found_date.dart';
import 'meteorite.dart';

/// A from and to year, both included (`UC-DAT-filter-database` step 2).
@immutable
class YearRange {
  const YearRange(this.from, this.to);

  final int from;
  final int to;

  bool contains(int year) => year >= from && year <= to;

  @override
  bool operator ==(Object other) =>
      other is YearRange && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// The filters the visitor applied (`UC-DAT-filter-database`). Immutable,
/// with value equality, so the screen can tell when the panel returned what
/// was already applied (dat.md, Components).
///
/// An empty set, or a null [years], means that filter is at "All". A value
/// matches a record by exact equality with the stored value, as
/// [Meteorite.fromJson] trimmed it; spelling variants are a data issue
/// (`OI-62`).
@immutable
class MeteoriteFilters {
  const MeteoriteFilters({
    this.classes = const {},
    this.groups = const {},
    this.compositions = const {},
    this.countries = const {},
    this.years,
    this.onDisplayOnly = false,
  });

  /// Every filter at "All".
  static const none = MeteoriteFilters();

  final Set<String> classes;
  final Set<String> groups;
  final Set<String> compositions;
  final Set<String> countries;
  final YearRange? years;
  final bool onDisplayOnly;

  /// How many of the six filters are not at "All" (POST-1).
  int get activeCount => [
    classes.isNotEmpty,
    groups.isNotEmpty,
    compositions.isNotEmpty,
    countries.isNotEmpty,
    years != null,
    onDisplayOnly,
  ].where((active) => active).length;

  bool get isEmpty => activeCount == 0;

  /// The records that match: any selected value within a filter (OR), every
  /// filter across them (AND) (the use case's *How filters combine* note).
  /// Keeps the input order. A record with no value for a filter that is set
  /// does not match it (6c1). Empty filters return [meteorites] as it is
  /// (4b). Never throws.
  List<Meteorite> apply(List<Meteorite> meteorites) {
    if (isEmpty) return meteorites;
    return meteorites.where(matches).toList();
  }

  bool matches(Meteorite m) {
    bool inSet(Set<String> selected, String? value) =>
        selected.isEmpty || (value != null && selected.contains(value));
    final range = years;
    if (range != null) {
      final year = FoundDate.year(m.dateFound);
      if (year == null || !range.contains(year)) return false;
    }
    return inSet(classes, m.meteoriteClass) &&
        inSet(groups, m.group) &&
        inSet(compositions, m.composition) &&
        inSet(countries, m.country) &&
        (!onDisplayOnly || m.onDisplay);
  }

  MeteoriteFilters copyWith({
    Set<String>? classes,
    Set<String>? groups,
    Set<String>? compositions,
    Set<String>? countries,
    YearRange? Function()? years,
    bool? onDisplayOnly,
  }) => MeteoriteFilters(
    classes: classes ?? this.classes,
    groups: groups ?? this.groups,
    compositions: compositions ?? this.compositions,
    countries: countries ?? this.countries,
    years: years != null ? years() : this.years,
    onDisplayOnly: onDisplayOnly ?? this.onDisplayOnly,
  );

  @override
  bool operator ==(Object other) =>
      other is MeteoriteFilters &&
      setEquals(other.classes, classes) &&
      setEquals(other.groups, groups) &&
      setEquals(other.compositions, compositions) &&
      setEquals(other.countries, countries) &&
      other.years == years &&
      other.onDisplayOnly == onDisplayOnly;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(classes),
    Object.hashAllUnordered(groups),
    Object.hashAllUnordered(compositions),
    Object.hashAllUnordered(countries),
    years,
    onDisplayOnly,
  );
}

/// The choices the filter panel offers, from the loaded list, not from a
/// list kept in the app (the use case's *Values come from the data* note).
///
/// A filter that no record has a value for has no choices, and the panel
/// leaves it out (the use case's Assumptions); today that is composition
/// (`OI-56`).
@immutable
class FilterOptions {
  const FilterOptions({
    this.classes = const [],
    this.groups = const [],
    this.compositions = const [],
    this.countries = const [],
    this.years = const [],
  });

  /// No choices for any data filter (2a1).
  static const empty = FilterOptions();

  /// Distinct stored values, as exact strings, in no particular order: the
  /// panel sorts them by the label it shows.
  final List<String> classes;
  final List<String> groups;
  final List<String> compositions;
  final List<String> countries;

  /// Distinct years ([FoundDate.year]), lowest first.
  final List<int> years;

  /// Never throws. A record with no year, or an unreadable one, adds no
  /// year.
  static FilterOptions from(List<Meteorite> meteorites) {
    final classes = <String>{};
    final groups = <String>{};
    final compositions = <String>{};
    final countries = <String>{};
    final years = <int>{};
    for (final m in meteorites) {
      if (m.meteoriteClass case final v?) classes.add(v);
      if (m.group case final v?) groups.add(v);
      if (m.composition case final v?) compositions.add(v);
      if (m.country case final v?) countries.add(v);
      if (FoundDate.year(m.dateFound) case final v?) years.add(v);
    }
    return FilterOptions(
      classes: List.unmodifiable(classes),
      groups: List.unmodifiable(groups),
      compositions: List.unmodifiable(compositions),
      countries: List.unmodifiable(countries),
      years: List.unmodifiable(years.toList()..sort()),
    );
  }
}
