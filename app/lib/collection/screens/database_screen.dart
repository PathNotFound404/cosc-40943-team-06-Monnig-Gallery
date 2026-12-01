import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../meteorite.dart';
import '../meteorite_repository.dart';
import 'favorites_screen.dart';
import 'filter_screen.dart';
import 'meteorite_list.dart';
import 'on_display_screen.dart';

/// Database tab: browse and search the collection
/// (`UC-DAT-browse-database`, `UC-DAT-search-database`).
class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends State<DatabaseScreen> {
  late Future<List<Meteorite>> _results;

  @override
  void initState() {
    super.initState();
    _results = context.read<MeteoriteRepository>().getAll();
  }

  void _search(String query) {
    setState(() {
      _results = context.read<MeteoriteRepository>().search(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderPage(
      title: l10n.databaseTitle,
      useCases: const ['UC-DAT-browse-database', 'UC-DAT-search-database'],
      actions: [
        IconButton(
          tooltip: l10n.filter,
          icon: const Icon(Icons.filter_list),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const FilterScreen())),
        ),
      ],
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
          ),
          onChanged: _search,
        ),
        const SizedBox(height: 8),
        NavTile(
          icon: Icons.visibility_outlined,
          title: l10n.onDisplayTitle,
          builder: (_) => const OnDisplayScreen(),
        ),
        NavTile(
          icon: Icons.star_outline,
          title: l10n.favoritesTitle,
          builder: (_) => const FavoritesScreen(),
        ),
        const Divider(),
        MeteoriteList(meteorites: _results),
      ],
    );
  }
}
