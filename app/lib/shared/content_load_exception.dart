/// The one failure a Content Repository raises when content cannot be loaded
/// (architecture §8.2.1, `FR-DATA-load-failure`).
///
/// Screens show it with `ContentErrorView` and never show its message; the
/// cause is logged by the repository with `debugPrint` only (§8.2.7).
class ContentLoadException implements Exception {
  const ContentLoadException([this.cause]);

  /// What went wrong underneath, for developers only. Never shown to the
  /// visitor. A message, or the error that was caught.
  final Object? cause;

  @override
  String toString() => 'ContentLoadException: ${cause ?? ''}';
}
