import 'package:flutter/material.dart';

/// Every color and font comes from here, never a literal in a screen
/// (architecture §8.2.4). The seed is a placeholder until the Monnig
/// branding is supplied (`CO-monnig-branding`).
abstract final class AppTheme {
  static const Color _seed = Color(0xFF4D2C7A);

  static ThemeData get light => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
    useMaterial3: true,
  );

  static ThemeData get dark => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
  );
}
