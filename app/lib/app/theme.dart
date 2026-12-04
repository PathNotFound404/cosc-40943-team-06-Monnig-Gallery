import 'package:flutter/material.dart';

/// Every color and font comes from here, never a literal in a screen
/// (architecture §8.2.4). The seed is a placeholder until the Monnig
/// branding is supplied (`CO-monnig-branding`).
abstract final class AppTheme {
  static const Color _seed = Color(0xFF4D2C7A);

  static ThemeData get light => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
    useMaterial3: true,
    extensions: const [GalleryMapColors.standard],
  );

  static ThemeData get dark => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
    extensions: const [GalleryMapColors.dark],
  );
}

/// Colors drawn over the gallery map picture, one set for each mode's
/// picture (docs/design/tour.md, Key decisions).
@immutable
class GalleryMapColors extends ThemeExtension<GalleryMapColors> {
  const GalleryMapColors({required this.label, required this.buttonFill});

  /// The drawing's own dark ink.
  static const standard = GalleryMapColors(
    label: Color(0xFF2A2438),
    buttonFill: Color(0xFFFFFFFF),
  );

  /// The dark picture's ink and background: the standard colors as
  /// `tool/build_dark_map.dart` turns them, so the names match the walls and
  /// the buttons match the screen.
  static const dark = GalleryMapColors(
    label: Color(0xFFE7DFFF),
    buttonFill: Color(0xFF151218),
  );

  /// Names, landmarks and room button outlines.
  final Color label;

  /// The inside of a room button.
  final Color buttonFill;

  static GalleryMapColors of(BuildContext context) =>
      Theme.of(context).extension<GalleryMapColors>() ?? standard;

  @override
  GalleryMapColors copyWith({Color? label, Color? buttonFill}) =>
      GalleryMapColors(
        label: label ?? this.label,
        buttonFill: buttonFill ?? this.buttonFill,
      );

  @override
  GalleryMapColors lerp(GalleryMapColors? other, double t) => other == null
      ? this
      : GalleryMapColors(
          label: Color.lerp(label, other.label, t)!,
          buttonFill: Color.lerp(buttonFill, other.buttonFill, t)!,
        );
}
