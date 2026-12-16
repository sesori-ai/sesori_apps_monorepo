enum AntigravityAuthenticationHint() {
  authenticationRequired,
  tokenPresent,
}

/// Prepared profile and environment used unchanged by sign-in, live and probe launches.
final class AntigravityPreparedProfile({required final String geminiHome, required Map<String, String> environment}) {
  final Map<String, String> environment = Map.unmodifiable(environment);
}

class const AntigravityProfileException({
  required final String message,
  required final Object? cause,
}) implements Exception {
  @override
  String toString() => "Antigravity profile: $message";
}
