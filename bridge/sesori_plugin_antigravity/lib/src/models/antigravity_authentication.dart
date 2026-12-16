class const AntigravityAuthenticationException({
  required final String message,
  required final Object? cause,
}) implements Exception {
  @override
  String toString() => "Antigravity authentication: $message";
}
