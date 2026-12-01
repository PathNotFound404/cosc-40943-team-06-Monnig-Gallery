import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../meteorite.dart';
import 'meteorite_detail_screen.dart';

/// A list of meteorites, each opening its detail screen. Shared by browse,
/// search, on display, favorites and similar meteorites.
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
            for (final m in list)
              ListTile(
                leading: const Icon(Icons.public),
                title: Text(m.meteoriteName),
                subtitle: Text(m.monnigNumber),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MeteoriteDetailScreen(meteorite: m),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
