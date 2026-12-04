/// The one failure a Content Repository raises when content cannot be loaded
/// (architecture §8.2.1, `FR-DATA-load-failure`).
///
/// Screens show it with `ContentErrorView` and never show its message; the
/// cause is logged by the repository with `debugPrint` only (§8.2.7).
class ContentLoadException implements Exception {
  const ContentLoadException([this.detail = '']);

  /// For developers only. Never shown to the visitor.
  final String detail;

  @override
  String toString() => 'ContentLoadException: $detail';
}
