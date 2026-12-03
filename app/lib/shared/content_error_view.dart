import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// The shared "could not be loaded" view with a try-again control
/// (`FR-DATA-load-failure`, architecture §8.2.1). Every content screen uses it.
/// It never shows an exception's own message.
class ContentErrorView extends StatelessWidget {
  const ContentErrorView({super.key, this.message, required this.onRetry});

  /// The screen's own message. Defaults to the generic one.
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message ?? l10n.contentLoadFailed,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.tryAgain),
            ),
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
