import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/content_error_view.dart';
import '../../shared/localized_text.dart';
import '../../shared/localized_text_view.dart';
import '../../shared/not_indicated.dart';
import '../../shared/placeholder_page.dart';
import '../../speech/listen_button.dart';
import '../catalog_terms.dart';
import '../found_date.dart';
import '../meteorite.dart';
import '../meteorite_repository.dart';
import 'favorite_star.dart';
import 'model_3d_screen.dart';
import 'photo_gallery.dart';
import 'similar_meteorites_screen.dart';

/// View meteorite: one meteorite's photos, details and description
/// (`UC-DAT-view-meteorite`).
///
/// It shows the name it was given at once, reads the record again by its
/// Monnig #, and then shows the record that came back (dat.md, Key
/// decisions). The Monnig # itself is not shown. Below the app bar is exactly
/// one of four states: loading, load failed (3a), no longer available (3b),
/// or the details.
///
/// Leaving the view, or opening another screen over it, stops reading: that
/// is `ListenButton`'s job (`FR-TTS-stop-on-leave`). The favorite star is
/// `UC-DAT-save-favorite`'s; the Similar tile and the 3D model tile wait on
/// their own use cases.
class MeteoriteDetailScreen extends StatefulWidget {
  const MeteoriteDetailScreen({super.key, required this.meteorite});

  /// The meteorite the visitor selected, as the list had it.
  final Meteorite meteorite;

  @override
  State<MeteoriteDetailScreen> createState() => _MeteoriteDetailScreenState();
}

enum _Status { loading, failed, notAvailable, loaded }

class _MeteoriteDetailScreenState extends State<MeteoriteDetailScreen> {
  _Status _status = _Status.loading;

  /// What is shown: the list's meteorite, then the record that came back.
  late Meteorite _meteorite = widget.meteorite;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Steps 2 and 3. A result that arrives after the view has closed is
  /// dropped (*a). Try again shows only after a failure, so two loads never
  /// run at once.
  Future<void> _load() async {
    final repository = context.read<MeteoriteRepository>();
    try {
      final record = await repository.getByMonnigNumber(
        widget.meteorite.monnigNumber,
      );
      if (!mounted) return;
      setState(() {
        if (record == null) {
          _status = _Status.notAvailable;
        } else {
          _meteorite = record;
          _status = _Status.loaded;
        }
      });
    } catch (_) {
      // Any failure, not only ContentLoadException, must reach the failed
      // state: otherwise the visitor is left on a spinner with no Try again.
      if (!mounted) return;
      setState(() => _status = _Status.failed);
    }
  }

  void _retry() {
    setState(() => _status = _Status.loading);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(NotIndicated.format(_meteorite.meteoriteName, l10n)),
        // The star only once the details show (UC-DAT-save-favorite PRE-1),
        // last of the actions.
        actions: [
          if (_status == _Status.loaded)
            FavoriteStar(monnigNumber: _meteorite.monnigNumber),
        ],
      ),
      // Not a lazy list: scrolling must not dispose the gallery and lose the
      // visitor's photo.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (_status) {
            _Status.loading => [const ContentLoadingView()],
            _Status.failed => [
              ContentErrorView(
                message: l10n.meteoriteLoadFailed,
                onRetry: _retry,
              ),
            ],
            _Status.notAvailable => [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.meteoriteNotAvailable,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            _Status.loaded => _details(context, l10n),
          },
        ),
      ),
    );
  }

  /// Step 4. A missing field shows "[NOT INDICATED]" (3c).
  List<Widget> _details(BuildContext context, AppLocalizations l10n) {
    final m = _meteorite;
    final name = NotIndicated.format(m.meteoriteName, l10n);
    final locale = Localizations.localeOf(context).toString();
    String? term(String? value) =>
        value == null ? null : CatalogTerms.label(value, l10n);

    // fromJson drops a blank text, so a blank translation falls back too.
    final description = LocalizedText.fromJson(m.descriptions);
    final picked = description.pick(currentLanguageCode(context));

    return [
      PhotoGallery(name: name, images: m.images),
      const SizedBox(height: 16),
      // In the page as well as the app bar, where a long name is cut off.
      Semantics(
        header: true,
        child: Text(name, style: Theme.of(context).textTheme.headlineSmall),
      ),
      const SizedBox(height: 8),
      _Field(l10n.fieldClass, term(m.meteoriteClass)),
      _Field(l10n.fieldGroup, term(m.group)),
      _Field(l10n.fieldComposition, m.composition),
      _Field(l10n.fieldCountry, m.country),
      _Field(l10n.fieldLocation, m.locationFound),
      _Field(l10n.fieldDateFound, FoundDate.format(m.dateFound, locale)),
      _Field(l10n.fieldObservedFall, switch (m.fall) {
        true => l10n.yes,
        false => l10n.no,
        null => null,
      }),
      const SizedBox(height: 8),
      _FieldLabel(l10n.fieldDescription),
      LocalizedDescription(description),
      // Listen only for a description in the selected language (3c3, 4d).
      if (picked != null && !picked.isFallback) ...[
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ListenButton(text: picked.text),
        ),
      ],
      const Divider(height: 32),
      NavTile(
        icon: Icons.compare_arrows,
        title: l10n.similarTitle,
        builder: (_) => SimilarMeteoritesScreen(meteorite: m),
      ),
      NavTile(
        icon: Icons.view_in_ar,
        title: l10n.model3dTitle,
        builder: (_) => Model3dScreen(meteorite: m),
      ),
    ];
  }
}

/// A label with its value below it, so both wrap at every text size
/// (`USE-text-scaling`). Read as one by the screen reader.
class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _FieldLabel(label),
            Text(
              NotIndicated.text(context, value),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      label,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
