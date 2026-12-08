import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/content_load_exception.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../gallery_repository.dart';
import '../walking_order.dart';
import 'section_details.dart';
import 'tour_section_list.dart';

/// The self-guided tour (`UC-TOUR-take-self-guided-tour`): one screen that
/// shows each section in walking order with the section screen's content,
/// its place in the tour, and Previous and Next. Back leaves the tour; the
/// next start in this session offers to resume (\*a).
class SelfGuidedTourScreen extends StatefulWidget {
  const SelfGuidedTourScreen({
    super.key,
    this.lastSectionId,
    this.onSectionViewed,
  });

  /// The last section viewed in this session, if any (\*a1).
  final String? lastSectionId;

  /// Told each section shown, and null when the tour is finished, so a
  /// finished tour is not offered for resuming.
  final ValueChanged<String?>? onSectionViewed;

  @override
  State<SelfGuidedTourScreen> createState() => _SelfGuidedTourScreenState();
}

enum _Status { loading, failed, empty, offer, section, end }

class _SelfGuidedTourScreenState extends State<SelfGuidedTourScreen> {
  _Status _status = _Status.loading;
  List<TourPlace> _places = const [];
  int _index = 0;
  int _resumeIndex = -1;
  bool _entering = false;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Step 2, and try again (2a2). A late or stale result is dropped.
  Future<void> _load() async {
    final attempt = ++_attempt;
    if (_status != _Status.loading) setState(() => _status = _Status.loading);
    try {
      final rooms = await context.read<GalleryRepository>().getRooms();
      if (!mounted || attempt != _attempt) return;
      final places = WalkingOrder.of(rooms);
      _places = places;
      if (places.isEmpty) {
        setState(() => _status = _Status.empty); // 2b
        return;
      }
      // \*a1: no offer for the first section, or for an id not in the list.
      final last = widget.lastSectionId;
      final resume = last == null
          ? -1
          : places.indexWhere((p) => p.section.id == last);
      if (resume > 0) {
        setState(() {
          _resumeIndex = resume;
          _status = _Status.offer;
        });
        _announce(
          AppLocalizations.of(context)
              .tourResumeOffer(_sectionName(places[resume])),
        );
      } else {
        _show(0, entering: false);
      }
    } on ContentLoadException {
      if (!mounted || attempt != _attempt) return;
      setState(() => _status = _Status.failed); // 2a
    }
  }

  String _sectionName(TourPlace place) =>
      NotIndicated.text(context, place.section.name);

  /// Shows the section at [index] (steps 3 and 6), remembers it (\*a1), and
  /// announces it to the screen reader.
  void _show(int index, {required bool entering}) {
    setState(() {
      _index = index;
      _entering = entering;
      _status = _Status.section;
    });
    final place = _places[index];
    widget.onSectionViewed?.call(place.section.id);
    final l10n = AppLocalizations.of(context);
    final roomName = localizedName(context, place.room.name);
    _announce(
      [
        if (entering) l10n.tourEntering(roomName),
        l10n.tourPlace(roomName, place.position, place.sectionsInRoom),
        _sectionName(place),
      ].join('. '),
    );
  }

  void _next() {
    if (_index == _places.length - 1) {
      setState(() => _status = _Status.end); // step 8
      widget.onSectionViewed?.call(null);
      _announce(AppLocalizations.of(context).tourComplete);
      return;
    }
    // Step 6: say which room the visitor is entering, after Next only.
    final entering = _places[_index + 1].room != _places[_index].room;
    _show(_index + 1, entering: entering);
  }

  void _previous() {
    if (_index > 0) _show(_index - 1, entering: false); // 5a
  }

  Future<void> _jump() async {
    final chosen = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => TourSectionList(places: _places, current: _index),
      ),
    );
    if (chosen != null && mounted) _show(chosen, entering: false); // 5b
  }

  void _announce(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget message(String text) => ListView(
      padding: const EdgeInsets.all(16),
      children: [Text(text, style: theme.textTheme.bodyLarge)],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.selfGuidedTourTitle),
        actions: [
          if (_status == _Status.section)
            IconButton(
              tooltip: l10n.tourSectionListButton,
              icon: const Icon(Icons.list),
              onPressed: _jump,
            ),
        ],
      ),
      body: switch (_status) {
        _Status.loading => const ContentLoadingView(),
        _Status.failed => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ContentErrorView(message: l10n.tourLoadFailed, onRetry: _load),
          ],
        ),
        _Status.empty => message(l10n.tourNotAvailable),
        _Status.offer => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.tourResumeOffer(_sectionName(_places[_resumeIndex])),
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _show(_resumeIndex, entering: false),
              child: Text(l10n.tourResume),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _show(0, entering: false),
              child: Text(l10n.tourStartOver),
            ),
          ],
        ),
        _Status.end => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.tourComplete, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: Text(l10n.returnHome),
            ),
          ],
        ),
        _Status.section => _section(context),
      },
    );
  }

  Widget _section(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final place = _places[_index];
    final roomName = localizedName(context, place.room.name);
    final content = <Widget>[
      if (_entering)
        Text(
          l10n.tourEntering(roomName),
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      Text(
        l10n.tourPlace(roomName, place.position, place.sectionsInRoom),
        style: theme.textTheme.labelLarge,
      ),
      const SizedBox(height: 12),
      // A fresh SectionDetails per section.
      SectionDetails(
        key: ValueKey('${place.section.id}#$_index'),
        room: place.room,
        section: place.section,
      ),
    ];
    final controls = _TourControls(
      canGoBack: _index > 0,
      isLast: _index == _places.length - 1,
      onPrevious: _previous,
      onNext: _next,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Previous and Next stay on screen unless they would take more than
        // a third of its height; then they go at the end of the content.
        final fixed =
            _TourControls.heightFor(context, constraints.maxWidth) <=
            constraints.maxHeight / 3;
        final list = ListView(
          // A new section starts at the top.
          key: ValueKey(_index),
          padding: const EdgeInsets.all(16),
          children: [
            ...content,
            if (!fixed) ...[const SizedBox(height: 24), controls],
          ],
        );
        if (!fixed) return list;
        return Column(
          children: [
            Expanded(child: list),
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: controls,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Previous and Next, side by side when both labels fit, else stacked. Next
/// is labeled Finish on the last section (step 7). Both stay enabled while
/// a section loads; Previous is disabled only at the first section (5a1).
class _TourControls extends StatelessWidget {
  const _TourControls({
    required this.canGoBack,
    required this.isLast,
    required this.onPrevious,
    required this.onNext,
  });

  final bool canGoBack;
  final bool isLast;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  static const _gap = 12.0;

  /// Whether the two buttons fit side by side in [width].
  static bool _sideBySide(BuildContext context, double width) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.labelLarge;
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (final label in [l10n.previous, l10n.next, l10n.finish]) {
      final p = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      if (p.width > widest) widest = p.width;
      p.dispose();
    }
    // Label plus icon and padding, in half the width.
    return widest + 72 <= (width - 24 - _gap) / 2;
  }

  /// The height the controls take, padding included.
  static double heightFor(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    final row = scaler.scale(20) + 28;
    final buttons = _sideBySide(context, width) ? row : 2 * row + _gap;
    return buttons + 24;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final previous = OutlinedButton.icon(
      onPressed: canGoBack ? onPrevious : null,
      icon: const Icon(Icons.arrow_back),
      label: Text(l10n.previous),
    );
    final next = FilledButton.icon(
      onPressed: onNext,
      icon: Icon(isLast ? Icons.flag : Icons.arrow_forward),
      label: Text(isLast ? l10n.finish : l10n.next),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_sideBySide(context, constraints.maxWidth + 24)) {
          return Row(
            children: [
              Expanded(child: previous),
              const SizedBox(width: _gap),
              Expanded(child: next),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            next,
            const SizedBox(height: _gap),
            previous,
          ],
        );
      },
    );
  }
}
