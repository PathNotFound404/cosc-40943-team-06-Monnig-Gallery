import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../meteorite.dart';
import '../meteorite_repository.dart';
import 'meteorite_list.dart';

/// Meteorites currently on display in the gallery
/// (`UC-DAT-view-on-display-items`).
class OnDisplayScreen extends StatefulWidget {
  const OnDisplayScreen({super.key});

  @override
  State<OnDisplayScreen> createState() => _OnDisplayScreenState();
}

class _OnDisplayScreenState extends State<OnDisplayScreen> {
  late final Future<List<Meteorite>> _onDisplay = context
      .read<MeteoriteRepository>()
      .getOnDisplay();

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: AppLocalizations.of(context).onDisplayTitle,
      useCases: const ['UC-DAT-view-on-display-items'],
      children: [MeteoriteList(meteorites: _onDisplay)],
    );
  }
}
