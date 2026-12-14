/// The project's own Claude settings set a credential that would take
/// precedence over the selected added account, so nothing was launched.
final class const ClaudeProjectCredentialException() implements Exception {
  @override
  String toString() => "ClaudeProjectCredentialException";
}
