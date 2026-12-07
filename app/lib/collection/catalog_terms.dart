import '../l10n/app_localizations.dart';

/// The catalog's class and group terms in the selected language
/// (`UC-DAT-view-meteorite` step 4; dat.md, Components).
abstract final class CatalogTerms {
  /// The l10n string for a canonical English [term]. A term the app does not
  /// know, such as a group code (`H`, `IAB`), is returned as stored, so a
  /// value is never hidden.
  static String label(String term, AppLocalizations l10n) => switch (term) {
    'Ordinary Chondrite' => l10n.termOrdinaryChondrite,
    'Carbonaceous Chondrite' => l10n.termCarbonaceousChondrite,
    'Enstatite Chondrite' => l10n.termEnstatiteChondrite,
    'Chondrite' => l10n.termChondrite,
    'Achondrite' => l10n.termAchondrite,
    'Primitive Achondrite' => l10n.termPrimitiveAchondrite,
    'Differentiated Achondrite' => l10n.termDifferentiatedAchondrite,
    'Enstatite Achondrite' => l10n.termEnstatiteAchondrite,
    'Iron' => l10n.termIron,
    'Eucrite' => l10n.termEucrite,
    'Diogenite' => l10n.termDiogenite,
    'Howardite' => l10n.termHowardite,
    'Ureilite' => l10n.termUreilite,
    'Mesosiderite' => l10n.termMesosiderite,
    'Pallasite' => l10n.termPallasite,
    'Aubrite' => l10n.termAubrite,
    'Angrite' => l10n.termAngrite,
    'Shergottite' => l10n.termShergottite,
    'Nakhlite' => l10n.termNakhlite,
    'Chassignite' => l10n.termChassignite,
    'Acapulcoite' => l10n.termAcapulcoite,
    'Lodranite' => l10n.termLodranite,
    'Winonaite' => l10n.termWinonaite,
    'Brachinite' => l10n.termBrachinite,
    'Rumuruti' => l10n.termRumuruti,
    'Lunar' => l10n.termLunar,
    'Ungrouped' => l10n.termUngrouped,
    'R Chondrite' => l10n.termRChondrite,
    _ => term,
  };
}
