import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../collection/meteorite_repository.dart';
import '../../collection/screens/meteorite_list_item.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../../speech/listen_button.dart';
import '../display_contents.dart';
import '../gallery.dart';

/// One exhibit: a display's name, its room and section, its description with
/// Listen, and its meteorites (`UC-TOUR-view-exhibit`). It is opened from a
/// section screen or the tour with the display that arrived with the map,
/// and looks its meteorites up again (docs/design/tour.md, Key decisions).
///
/// Leaving the screen stops reading: that is `ListenButton`'s job
/// (`FR-TTS-stop-on-leave`, docs/design/tts.md), so this screen has no code
/// for it.
class ExhibitScreen extends StatefulWidget {
  const ExhibitScreen({
    super.key,
    required this.room,
    required this.section,
    required this.display,
  });

  final Room room;
  final Section section;
  final Display display;

  /// The display's name, or "Display" and its case number.
  static String titleOf(BuildContext context, Display display) =>
      display.name.isNotEmpty || display.number == null
      ? display.name
      : AppLocalizations.of(context).exhibitTitle(display.number!);

  @override
  State<ExhibitScreen> createState() => _ExhibitScreenState();
}

enum _Status { loading, failed, loaded }

class _ExhibitScreenState extends State<ExhibitScreen> {
  _Status _status = _Status.loading;
  List<DisplayRow> _rows = const [];
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    if (DisplayContents.needsLookup(widget.display)) {
      _load();
    } else {
      _rows = DisplayContents.withoutLookup(widget.display);
      _status = _Status.loaded;
    }
  }

  /// Step 2, and try again (2a2). A late or stale result is dropped.
  Future<void> _load() async {
    final attempt = ++_attempt;
    if (_status != _Status.loading) setState(() => _status = _Status.loading);
    final repository = context.read<MeteoriteRepository>();
    try {
      final rows = await DisplayContents.resolve(
        widget.section,
        widget.display,
        repository,
      );
      if (!mounted || attempt != _attempt) return;
      setState(() {
        _rows = rows;
        _status = _Status.loaded;
      });
    } catch (_) {
      // Any failure, not only ContentLoadException, must reach the failed
      // state: otherwise the visitor is left on a spinner with no Try again.
      if (!mounted || attempt != _attempt) return;
      setState(() => _status = _Status.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = NotIndicated.text(
      context,
      ExhibitScreen.titleOf(context, widget.display),
    );
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.headlineSmall),
          ),
          const SizedBox(height: 4),
          Text(
            localizedName(context, widget.room.name),
            style: theme.textTheme.titleSmall,
          ),
          Text(
            NotIndicated.text(context, widget.section.name),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          ...switch (_status) {
            _Status.loading => [const ContentLoadingView()],
            _Status.failed => [
              ContentErrorView(message: l10n.exhibitLoadFailed, onRetry: _load),
            ],
            _Status.loaded => _details(context),
          },
        ],
      ),
    );
  }

  List<Widget> _details(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final picked = widget.display.description.pick(
      currentLanguageCode(context),
    );
    return [
      LocalizedDescription(widget.display.description),
      // Listen only for a description in the selected language, as on the
      // meteorite view (docs/design/tour.md, Key decisions). With no
      // meteorites, Listen is still offered (4a1).
      if (picked != null && !picked.isFallback) ...[
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ListenButton(text: picked.text),
        ),
      ],
      if (_rows.isNotEmpty) ...[
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(l10n.meteoritesLabel, style: theme.textTheme.titleMedium),
        ),
        for (final row in _rows)
          if (row.meteorite case final meteorite?)
            MeteoriteListItem(meteorite: meteorite)
          else
            // Not in the database (4b): plain text, not a disabled button.
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Text(
                NotIndicated.text(context, row.name),
                style: theme.textTheme.bodyLarge,
              ),
            ),
      ],
    ];
  }
}
