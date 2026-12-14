/// A project's Claude settings file is not a JSON object. It names only the
/// file: the parser's own error quotes the contents, which can hold a key.
final class const ClaudeProjectSettingsMalformedException({required final String path}) implements Exception {
  @override
  String toString() => "ClaudeProjectSettingsMalformedException: $path is not a JSON object";
}
