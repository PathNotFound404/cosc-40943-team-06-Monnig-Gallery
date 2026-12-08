import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../catalog_terms.dart';
import '../meteorite_filters.dart';
import '../meteorite_repository.dart';
import '../meteorite_search.dart';

/// The filter panel (`UC-DAT-filter-database` steps 2–4), a modal bottom
/// sheet on the tab's navigator. It replaces the scaffold's FilterScreen
/// (dat.md, Components).
///
/// The title and Close are pinned at the top, Clear all and Apply at the
/// bottom, and the filters scroll between them, so the buttons stay visible
/// at every text size (`USE-text-scaling`).
class FilterPanel extends StatefulWidget {
  const FilterPanel({super.key, required this.applied});

  /// The filters applied on the screen behind, where the panel starts.
  final MeteoriteFilters applied;

  /// Shows the panel. Returns the new filters on Apply, or null on Close, a
  /// tap outside the sheet, or back (4a). The drag is off, so it never
  /// competes with the lists' scrolling (dat.md, Key decisions).
  static Future<MeteoriteFilters?> show(
    BuildContext context,
    MeteoriteFilters applied,
  ) => showModalBottomSheet<MeteoriteFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    builder: (_) => FilterPanel(applied: applied),
  );

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<FilterPanel> {
  /// The panel's working copy. It starts as the applied filters, and only
  /// the visitor's own changes alter it, so applied filters the panel
  /// cannot show (2a) are kept on Apply (2a1).
  late MeteoriteFilters _working = widget.applied;

  /// Null while the choices load.
  FilterOptions? _options;

  @override
  void initState() {
    super.initState();
    context.read<MeteoriteRepository>().getAll().then(
      (meteorites) {
        if (mounted) setState(() => _options = FilterOptions.from(meteorites));
      },
      // 2a: silent. The data filters have no choices and are left out, as a
      // filter with no values always is. Reopening tries again (2a2).
      onError: (Object _) {
        if (mounted) setState(() => _options = FilterOptions.empty);
      },
    );
  }

  void _update(MeteoriteFilters filters) => setState(() => _working = filters);

  /// Step 4. A year range at the catalog's full extent is "All" (dat.md,
  /// Key decisions), so applying with everything at "All" gives empty
  /// filters (4b).
  void _apply() {
    var result = _working;
    final years = _options?.years ?? const <int>[];
    if (years.isNotEmpty &&
        result.years == YearRange(years.first, years.last)) {
      result = result.copyWith(years: () => null);
    }
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.filterTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(child: _content(l10n)),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  // 3c: the panel only; nothing changes behind until Apply.
                  onPressed: () => _update(MeteoriteFilters.none),
                  child: Text(l10n.filterClearAll),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                // Always enabled: no invalid choice can be made.
                child: FilledButton(
                  onPressed: _apply,
                  child: Text(l10n.filterApply),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content(AppLocalizations l10n) {
    final options = _options;
    return ListView(
      shrinkWrap: true,
      children: [
        if (options == null)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: l10n.loading),
            ),
          )
        else ...[
          if (options.classes.isNotEmpty) _classSection(l10n, options.classes),
          if (options.groups.isNotEmpty)
            _listSection(
              name: l10n.filterGroup,
              values: options.groups,
              selected: _working.groups,
              label: (v) => CatalogTerms.label(v, l10n),
              onChanged: (s) => _update(_working.copyWith(groups: s)),
            ),
          if (options.compositions.isNotEmpty)
            _listSection(
              name: l10n.filterComposition,
              values: options.compositions,
              selected: _working.compositions,
              label: (v) => v,
              onChanged: (s) => _update(_working.copyWith(compositions: s)),
            ),
          if (options.countries.isNotEmpty)
            _listSection(
              name: l10n.filterCountry,
              values: options.countries,
              selected: _working.countries,
              label: (v) => v,
              onChanged: (s) => _update(_working.copyWith(countries: s)),
            ),
          if (options.years.isNotEmpty) _yearSection(l10n, options.years),
        ],
        // Not a data filter, so it stays when the choices fail (2a1).
        SwitchListTile(
          title: Text(l10n.filterOnDisplayOnly),
          value: _working.onDisplayOnly,
          onChanged: (on) => _update(_working.copyWith(onDisplayOnly: on)),
        ),
      ],
    );
  }

  /// One multi-select chip per class, A to Z by the label shown.
  Widget _classSection(AppLocalizations l10n, List<String> classes) {
    String label(String v) => CatalogTerms.label(v, l10n);
    final selected = _working.classes;
    return _Section(
      name: l10n.filterClass,
      value: _valueText(l10n, selected, label),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in sortByLabel(classes, label))
                FilterChip(
                  label: Text(label(v)),
                  selected: selected.contains(v),
                  onSelected: (on) => _update(
                    _working.copyWith(
                      classes: on
                          ? {...selected, v}
                          : ({...selected}..remove(v)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _listSection({
    required String name,
    required List<String> values,
    required Set<String> selected,
    required String Function(String) label,
    required ValueChanged<Set<String>> onChanged,
  }) {
    final l10n = AppLocalizations.of(context);
    return _Section(
      name: name,
      value: _valueText(l10n, selected, label),
      children: [
        NarrowingChoiceList(
          name: name,
          values: values,
          selected: selected,
          label: label,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _yearSection(AppLocalizations l10n, List<int> years) {
    final range = _working.years;
    final full = range == null || range == YearRange(years.first, years.last);
    return _Section(
      name: l10n.filterYear,
      value: full
          ? l10n.filterAll
          : l10n.yearRangeValue('${range.from}', '${range.to}'),
      children: [
        YearRangeField(
          years: years,
          range: range,
          onChanged: (r) => _update(_working.copyWith(years: () => r)),
        ),
      ],
    );
  }

  /// "All", or what is selected, by the label shown.
  String _valueText(
    AppLocalizations l10n,
    Set<String> selected,
    String Function(String) label,
  ) => selected.isEmpty
      ? l10n.filterAll
      : sortByLabel(selected, label).map(label).join(', ');
}

/// [values] sorted A to Z, ignoring case, by the label shown, so the order
/// may differ between languages (dat.md, Components).
List<String> sortByLabel(
  Iterable<String> values,
  String Function(String) label,
) => values.toList()
  ..sort((a, b) {
    final byLabel = label(a).toLowerCase().compareTo(label(b).toLowerCase());
    return byLabel != 0 ? byLabel : a.compareTo(b);
  });

/// A collapsible section, collapsed at first, whose header shows the
/// filter's name and current value. Its screen-reader label is both, e.g.
/// "Country found, Mexico, Chile" (the use case's *Accessibility* note).
class _Section extends StatelessWidget {
  const _Section({
    required this.name,
    required this.value,
    required this.children,
  });

  final String name;
  final String value;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: Text(name, semanticsLabel: '$name, $value'),
      subtitle: ExcludeSemantics(child: Text(value)),
      children: children,
    );
  }
}

/// A text box above a checkbox list (`UC-DAT-filter-database` step 2, 3b).
///
/// Typing narrows the list to values whose folded label, as shown, contains
/// the folded text ([MeteoriteSearch.fold]). The selected values are always
/// listed first, outside the narrowing, so typing never hides a selection.
/// When no other value matches, "No value matches" shows below them, and
/// nothing new is selected (3b1). The typed text lives only as long as the
/// sheet.
class NarrowingChoiceList extends StatefulWidget {
  const NarrowingChoiceList({
    super.key,
    required this.name,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  /// The filter's name, the text box's label.
  final String name;
  final List<String> values;
  final Set<String> selected;
  final String Function(String) label;
  final ValueChanged<Set<String>> onChanged;

  @override
  State<NarrowingChoiceList> createState() => _NarrowingChoiceListState();
}

class _NarrowingChoiceListState extends State<NarrowingChoiceList> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fold = MeteoriteSearch.fold(_text.text);
    final selected = sortByLabel(widget.selected, widget.label);
    final others = sortByLabel(
      widget.values.where(
        (v) =>
            !widget.selected.contains(v) &&
            MeteoriteSearch.fold(widget.label(v)).contains(fold),
      ),
      widget.label,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _text,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: widget.name,
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (_) => setState(() {}),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
        ),
        for (final v in [...selected, ...others])
          CheckboxListTile(
            title: Text(widget.label(v)),
            value: widget.selected.contains(v),
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (on) => widget.onChanged(
              on == true
                  ? {...widget.selected, v}
                  : ({...widget.selected}..remove(v)),
            ),
          ),
        if (others.isEmpty && fold.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.noValueMatches),
          ),
      ],
    );
  }
}

/// Year found: two lists, From and To, of the catalog's years
/// (`UC-DAT-filter-database` step 2). Each offers only the years that keep
/// From no later than To, so an invalid range cannot be entered, and no
/// dragging is needed (`USE-screen-reader`). A null [range] is the full
/// extent, "All".
class YearRangeField extends StatelessWidget {
  const YearRangeField({
    super.key,
    required this.years,
    required this.range,
    required this.onChanged,
  });

  /// The catalog's distinct years, lowest first. Never empty.
  final List<int> years;
  final YearRange? range;
  final ValueChanged<YearRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final from = _known(range?.from, years.first);
    final to = _known(range?.to, years.last);
    DropdownButtonFormField<int> list({
      required String label,
      required int value,
      required Iterable<int> choices,
      required YearRange Function(int) change,
    }) => DropdownButtonFormField<int>(
      // A new key per range, so the field shows the value it is given.
      key: ValueKey('$label $from $to'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final y in choices) DropdownMenuItem(value: y, child: Text('$y')),
      ],
      onChanged: (y) {
        if (y != null) onChanged(change(y));
      },
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          list(
            label: l10n.filterFrom,
            value: from,
            choices: years.where((y) => y <= to),
            change: (y) => YearRange(y, to),
          ),
          const SizedBox(height: 8),
          list(
            label: l10n.filterTo,
            value: to,
            choices: years.where((y) => y >= from),
            change: (y) => YearRange(from, y),
          ),
        ],
      ),
    );
  }

  /// [year] if the catalog holds it, otherwise [fallback], so the list
  /// always holds its own value.
  int _known(int? year, int fallback) =>
      year != null && years.contains(year) ? year : fallback;
}
