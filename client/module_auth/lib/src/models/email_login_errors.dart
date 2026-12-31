/// The auth server found no account with this email and password. It doesn't say
/// which of the two is wrong.
final class const EmailLoginMismatch() implements Exception {
  @override
  String toString() => "Invalid email or password";
}

/// The auth server takes no more email sign-ins from here for about a minute.
final class const EmailLoginTooManyTries() implements Exception {
  @override
  String toString() => "Too many email sign-in tries";
}
