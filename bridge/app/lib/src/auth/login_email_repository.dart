import 'package:sesori_plugin_interface/sesori_plugin_interface.dart' show Console;
import 'package:sesori_shared/sesori_shared.dart';

import 'login_email_api.dart';
import 'token.dart';

class LoginEmailRepository({
  required final LoginEmailApi emailAuthApi,
  required final Future<({String email, String password})> Function() promptForCredentials,
}) {
  static const _maxAttempts = 3;

  /// Asks again after a wrong email or password, up to [_maxAttempts] times.
  Future<TokenData> performEmailLogin() async {
    for (var attempt = 1; ; attempt++) {
      final credentials = await promptForCredentials();
      try {
        final (tokens, username) = await _performEmailLoginInternal(
          email: credentials.email,
          password: credentials.password,
        );
        if (username case final name? when name.isNotEmpty) {
          Console.message('Login successful! Welcome, $name');
        } else {
          Console.message('Login successful!');
        }
        return tokens;
      } on InvalidCredentialsException catch (error) {
        if (attempt == _maxAttempts) rethrow;
        // The hidden password leaves the cursor on the prompt's line.
        Console.message('\n${error.message} Try again.');
      }
    }
  }

  Future<(TokenData, String?)> _performEmailLoginInternal({
    required String email,
    required String password,
  }) async {
    final AuthResponse authResponse;
    try {
      authResponse = await emailAuthApi.loginWithEmail(email: email, password: password);
    } on EmailAuthApiException catch (error) {
      if (error.statusCode == 429) {
        throw RateLimitException();
      }
      // 400: the address or password doesn't have the right form, such as an
      // empty password or "name@gmail".
      if (error.statusCode == 400 || error.statusCode == 401) {
        throw InvalidCredentialsException(cause: error);
      }
      throw EmailLoginExceptionImpl(
        message: "The server answered ${error.statusCode}: ${error.body.trim()}",
        cause: error,
      );
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        EmailLoginExceptionImpl(message: "Couldn't reach Sesori: $error", cause: error),
        stackTrace,
      );
    }

    if (authResponse.accessToken.isEmpty || authResponse.refreshToken.isEmpty) {
      throw EmailLoginExceptionImpl(message: "The server's answer had no tokens.", cause: null);
    }

    return (
      TokenData(
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken,
        lastProvider: AuthProvider.email,
      ),
      authResponse.user.providerUsername,
    );
  }
}
