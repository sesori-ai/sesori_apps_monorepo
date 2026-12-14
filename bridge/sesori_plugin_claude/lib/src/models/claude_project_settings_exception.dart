/// Why a project's Claude settings file could not be checked.
enum ClaudeProjectSettingsErrorKind() {
  unreadable,
  malformed,
}

/// A project's Claude settings file could not be checked, so nothing was
/// launched. It carries only the path and the kind: the file can hold an API
/// key, and the original read or parse error can quote its contents, so that
/// error is never kept, as a field, a cause or in [toString].
final class const ClaudeProjectSettingsException({
  required final String path,
  required final ClaudeProjectSettingsErrorKind kind,
}) implements Exception {
  @override
  String toString() => "ClaudeProjectSettingsException: $path is ${kind.name}";
}
