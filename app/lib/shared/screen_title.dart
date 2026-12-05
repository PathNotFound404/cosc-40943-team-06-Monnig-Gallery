import 'package:flutter/material.dart';

/// A screen's title, shown at the top of the page instead of in the app bar.
///
/// An app bar title is one line, cut off with "…" when it does not fit, so
/// long titles were lost at the larger text sizes and in Spanish. This one
/// wraps. The app bar keeps only Back and the screen's actions.
///
/// Screen readers still hear it as the screen's name: it is a heading and,
/// where the platform does this for app bar titles, it names the route.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The same platforms AppBar names the route on.
    final namesRoute = switch (theme.platform) {
      TargetPlatform.android ||
      TargetPlatform.fuchsia ||
      TargetPlatform.linux ||
      TargetPlatform.windows => true,
      TargetPlatform.iOS || TargetPlatform.macOS => null,
    };
    return Semantics(
      header: true,
      namesRoute: namesRoute,
      child: Text(title, style: theme.textTheme.headlineSmall),
    );
  }
}
