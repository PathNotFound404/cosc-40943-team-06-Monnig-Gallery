import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../collection/meteorite_repository.dart';
import '../../collection/screens/meteorite_detail_screen.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/content_load_exception.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../display_contents.dart';
import '../gallery.dart';
import 'exhibit_screen.dart';

/// A section's content (`UC-TOUR-browse-gallery-section` step 4): its name
/// and room, which are always shown, then exactly one of loading, load
/// failed (3a), or its description and displays with their meteorites. The
/// section screen and the self-guided tour both show it. It does not scroll
/// itself: the screen that holds it owns one scroll view.
class SectionDetails extends StatefulWidget {
  const SectionDetails({super.key, required this.room, required this.section});

  final Room room;
  final Section section;

  @override
  State<SectionDetails> createState() => _SectionDetailsState();
}

enum _Status { loading, failed, loaded }

class _SectionDetailsState extends State<SectionDetails> {
  _Status _status = _Status.loading;
  List<List<DisplayRow>> _rows = const [];
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    final displays = widget.section.displays;
    if (displays.any((d) => d.listsNumbers)) {
      _load();
    } else {
      // Nothing to look up: the details show at once, and the meteorite
      // repository is never asked (docs/design/tour.md, Key decisions).
      _rows = [for (final d in displays) DisplayContents.withoutLookup(d)];
      _status = _Status.loaded;
    }
  }

  /// Step 2, and try again (3a2). A result that arrives after the screen has
  /// closed, or from an older attempt, is dropped.
  Future<void> _load() async {
    final attempt = ++_attempt;
    if (_status != _Status.loading) setState(() => _status = _Status.loading);
    final repository = context.read<MeteoriteRepository>();
    try {
      final rows = [
        for (final d in widget.section.displays)
          await DisplayContents.resolve(d, repository),
      ];
      if (!mounted || attempt != _attempt) return;
      setState(() {
        _rows = rows;
        _status = _Status.loaded;
      });
    } on ContentLoadException {
      if (!mounted || attempt != _attempt) return;
      setState(() => _status = _Status.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final section = widget.section;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            NotIndicated.text(context, section.name),
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          localizedName(context, widget.room.name),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        ...switch (_status) {
          _Status.loading => [const ContentLoadingView()],
          _Status.failed => [
            ContentErrorView(message: l10n.sectionLoadFailed, onRetry: _load),
          ],
          _Status.loaded => _details(context),
        },
      ],
    );
  }

  List<Widget> _details(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final section = widget.section;
    return [
      LocalizedDescription(section.description),
      const SizedBox(height: 24),
      Semantics(
        header: true,
        child: Text(l10n.displaysLabel, style: theme.textTheme.titleMedium),
      ),
      if (section.displays.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(l10n.sectionNoDisplays, style: theme.textTheme.bodyLarge),
        ),
      for (final (i, display) in section.displays.indexed) ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.inventory_2_outlined),
          title: Text(ExhibitScreen.titleOf(context, display)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ExhibitScreen(
                room: widget.room,
                section: section,
                display: display,
              ),
            ),
          ),
        ),
        for (final row in _rows[i])
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 40),
            child: row.meteorite == null
                // Not in the database: plain text, not a disabled button.
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      NotIndicated.text(context, row.name),
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                : ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(NotIndicated.text(context, row.name)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            MeteoriteDetailScreen(meteorite: row.meteorite!),
                      ),
                    ),
                  ),
          ),
      ],
    ];
  }
}
