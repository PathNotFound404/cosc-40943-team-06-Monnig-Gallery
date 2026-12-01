import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../preferences/preferences.dart';
import '../../shared/placeholder_page.dart';
import '../../speech/listen_button.dart';
import '../meteorite.dart';
import 'model_3d_screen.dart';
import 'similar_meteorites_screen.dart';

/// One meteorite's details and description, with Listen
/// (`UC-DAT-view-meteorite`, `UC-TTS-listen-to-content`).
/// The favorite star (`UC-DAT-save-favorite`) is not wired up yet.
class MeteoriteDetailScreen extends StatelessWidget {
  const MeteoriteDetailScreen({super.key, required this.meteorite});

  final Meteorite meteorite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = context.watch<Preferences>().current.language;
    final description = meteorite.descriptionFor(language.code);
    // TODO: English fallback marked "not translated" (FR-LANG-content-fallback).

    Widget field(String label, String? value) => ListTile(
      dense: true,
      title: Text(label),
      subtitle: Text(value ?? l10n.notIndicated),
    );

    return PlaceholderPage(
      title: meteorite.meteoriteName,
      useCases: const [
        'UC-DAT-view-meteorite',
        'UC-DAT-save-favorite',
        'UC-TTS-listen-to-content',
        'UC-TTS-control-playback',
      ],
      actions: [
        IconButton(
          tooltip: l10n.favoritesTitle,
          icon: const Icon(Icons.star_outline),
          onPressed: null,
        ),
      ],
      children: [
        field(l10n.fieldMonnigNumber, meteorite.monnigNumber),
        field(l10n.fieldClass, meteorite.meteoriteClass),
        field(l10n.fieldGroup, meteorite.group),
        field(l10n.fieldLocation, meteorite.locationFound),
        field(l10n.fieldDateFound, meteorite.dateFound),
        if (description != null) ...[
          const SizedBox(height: 8),
          Text(description),
          const SizedBox(height: 8),
          // Listen appears only when there is text in the selected language.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ListenButton(text: description),
          ),
        ],
        const Divider(height: 32),
        NavTile(
          icon: Icons.compare_arrows,
          title: l10n.similarTitle,
          builder: (_) => SimilarMeteoritesScreen(meteorite: meteorite),
        ),
        NavTile(
          icon: Icons.view_in_ar,
          title: l10n.model3dTitle,
          builder: (_) => Model3dScreen(meteorite: meteorite),
        ),
      ],
    );
  }
}
