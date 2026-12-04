import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../meteorite.dart';
import 'meteorite_list_item.dart';

/// A short list of meteorites, each a [MeteoriteListItem] that opens its
/// detail screen. Used by the On Display placeholder until
/// `UC-DAT-view-on-display-items` removes it. The Database screen builds its
/// own lazy list.
class MeteoriteList extends StatelessWidget {
  const MeteoriteList({super.key, required this.meteorites});

  /// Create this future once (in initState), not in build, or it reloads on
  /// every rebuild.
  final Future<List<Meteorite>> meteorites;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<List<Meteorite>>(
      future: meteorites,
      builder: (context, snapshot) {
        // TODO: shared error view with retry (architecture §8.2.1).
        final list = snapshot.data;
        if (list == null) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(l10n.noResults)),
          );
        }
        return Column(
          children: [
            for (final m in list) MeteoriteListItem(meteorite: m),
          ],
        );
      },
    );
  }
}
