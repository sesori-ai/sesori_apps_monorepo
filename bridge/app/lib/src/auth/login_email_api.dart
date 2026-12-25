import "dart:convert";

import "package:http/http.dart" as http;
import "package:sesori_shared/sesori_shared.dart";

class LoginEmailApi({required final String authBackendUrl}) {
  Future<AuthResponse> loginWithEmail({required String email, required String password}) async {
    final uri = Uri.parse("$authBackendUrl/${AuthProvider.email.apiAuthPath}");

    final body = jsonEncode({"email": email, "password": password});

    final response = await http.post(
      uri,
      headers: {"Content-Type": "application/json"},
      body: body,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw EmailAuthApiException(statusCode: response.statusCode, body: response.body);
    }

    return AuthResponse.fromJson(jsonDecodeMap(response.body));
  }
}

abstract class EmailLoginException() implements Exception {
  String get message;

  /// The error this login failure was translated from, when there is one.
  Object? get cause;
}

class EmailAuthApiException({required final int statusCode, required final String body})
    implements EmailLoginException {
  @override
  final String message = "EmailAuthApiException: status $statusCode | body $body";

  @override
  Object? get cause => null;

  @override
  String toString() => message;
}

class EmailLoginExceptionImpl({@override required final String message, @override required final Object? cause})
    implements EmailLoginException {
  @override
  String toString() => "EmailLoginException: $message";
}

class InvalidCredentialsException({@override required final Object? cause}) implements EmailLoginException {
  @override
  final String message = "Wrong email or password.";

  @override
  String toString() => "InvalidCredentialsException: $message";
}

class RateLimitException() implements EmailLoginException {
  @override
  final String message = "Rate limit exceeded. Please try again later.";

  @override
  Object? get cause => null;

  @override
  String toString() => "RateLimitException: $message";
}
