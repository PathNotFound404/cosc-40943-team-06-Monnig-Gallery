/// The one typed failure a Content Repository raises when content cannot be
/// loaded (architecture §8.2.1, `FR-DATA-load-failure`). Screens catch it and
/// show [ContentErrorView]; they never show its message.
class ContentLoadException implements Exception {
  const ContentLoadException(this.cause);

  /// What went wrong underneath, for debug logs only (§8.2.7).
  final Object? cause;

  @override
  String toString() => 'ContentLoadException: $cause';
}
