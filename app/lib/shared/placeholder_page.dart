import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'screen_title.dart';

/// A temporary screen: a title, the use cases it will implement, and links
/// to the screens it leads to. Replace each one when its use case is built.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.useCases,
    this.actions,
    this.children = const [],
  });

  final String title;

  /// The `UC-*` identifiers this screen implements. Developer-facing only,
  /// so they are not localized; they disappear with the placeholder.
  final List<String> useCases;
  final List<Widget>? actions;

  /// Whatever the screen shows so far: links, fake data, a ListenButton.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(actions: actions),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ScreenTitle(title),
          const SizedBox(height: 8),
          Text(l10n.placeholderNotice, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final uc in useCases)
                Chip(
                  label: Text(uc, style: theme.textTheme.labelSmall),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const Divider(height: 32),
          ...children,
        ],
      ),
    );
  }
}

/// A list row that opens another screen. Used by placeholders for links.
class NavTile extends StatelessWidget {
  const NavTile({
    super.key,
    required this.title,
    required this.builder,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: icon == null ? null : Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute(builder: builder)),
    );
  }
}
