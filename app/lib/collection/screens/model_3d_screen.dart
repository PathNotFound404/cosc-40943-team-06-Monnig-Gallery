import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/placeholder_page.dart';
import '../meteorite.dart';

/// A 3D model of [meteorite] (`UC-DAT-view-3d-model`). Depends on 3D scans
/// existing.
class Model3dScreen extends StatelessWidget {
  const Model3dScreen({super.key, required this.meteorite});

  final Meteorite meteorite;

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: AppLocalizations.of(context).model3dTitle,
      useCases: const ['UC-DAT-view-3d-model'],
    );
  }
}
