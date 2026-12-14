/// A login failure. Its message never carries the sign-in URL, the code or a token.
final class ClaudeAuthenticationException({required final String message}) implements Exception {
  @override
  String toString() => "ClaudeAuthenticationException: $message";
}
