import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// The shared "could not be loaded" view, with a way to try again
/// (`FR-DATA-load-failure`, architecture §8.2.1). Every content screen uses
/// it. It never shows an exception's own message.
class ContentErrorView extends StatelessWidget {
  const ContentErrorView({super.key, required this.onRetry, this.message});

  /// Called when the visitor selects Try again.
  final VoidCallback onRetry;

  /// What failed, in the selected language. Defaults to the generic
  /// "could not be loaded" message.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.error_outline,
              size: 48,
              color: theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message ?? l10n.contentLoadFailed,
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(l10n.tryAgain),
          ),
        ],
      ),
    );
  }
}

/// The shared loading state, with a label for the screen reader.
class ContentLoadingView extends StatelessWidget {
  const ContentLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: CircularProgressIndicator(
          semanticsLabel: AppLocalizations.of(context).loading,
        ),
      ),
    );
  }
}
