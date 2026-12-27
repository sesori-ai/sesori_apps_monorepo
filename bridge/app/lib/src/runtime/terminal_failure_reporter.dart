import "package:http/http.dart" as http;
import "package:meta/meta.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Console, Log;

import "../auth/login_email_api.dart";
import "../auth/login_oauth_service.dart";
import "../auth/token_refresh_exception.dart";
import "../persistence/bridge_log_file.dart";
import "bridge_runtime_server_exception.dart";

/// Tells the person reading a quiet terminal in one sentence why the bridge
/// ended or can't reach Sesori, and keeps the details in the log file.
class TerminalFailureReporter({required final BridgeLogFile _logFile}) {
  static const _unexpectedMessage = "Sesori stopped because of an unexpected problem. Run `sesori-bridge` again.";

  /// A failed start or session.
  void reportFailure({required Object error, required StackTrace stackTrace}) => _report(
    message: messageFor(error: error),
    error: error,
    stackTrace: stackTrace,
  );

  /// An uncaught error. It can come from any part of the bridge, so its type
  /// doesn't tell what went wrong.
  void reportCrash({required Object error, required StackTrace stackTrace}) =>
      _report(message: _unexpectedMessage, error: error, stackTrace: stackTrace);

  /// A running bridge that can't get back to Sesori and keeps trying.
  void reportOffline() => Console.warning("\nCan't reach Sesori. Still trying. ${_logFile.detailsHint}");

  void reportBackOnline() => Console.message("\nConnected to Sesori again.");

  void _report({required String message, required Object error, required StackTrace stackTrace}) {
    Log.e("Bridge startup or session failed", error, stackTrace);
    Console.error("\n$message\n${_logFile.detailsHint}");
  }

  /// What went wrong and what to do next. A failure not known here gets a
  /// general sentence, never a guessed cause.
  @visibleForTesting
  String messageFor({required Object error}) => switch (error) {
    http.ClientException() || EmailLoginExceptionImpl(cause: http.ClientException()) =>
      "Couldn't reach Sesori. Check your internet connection, then run `sesori-bridge` again.",
    OAuthLoginException(:final failure) => switch (failure) {
      OAuthLoginFailure.denied => "The sign-in was cancelled. Run `sesori-bridge` again to sign in.",
      OAuthLoginFailure.expired => "The sign-in wasn't finished in time. Run `sesori-bridge` again to sign in.",
      OAuthLoginFailure.failed => "The sign-in didn't work. Run `sesori-bridge` again to sign in.",
    },
    InvalidCredentialsException() => "Wrong email or password. Run `sesori-bridge` again to sign in.",
    RateLimitException() => "Too many sign-in attempts. Wait a few minutes, then run `sesori-bridge` again.",
    EmailLoginExceptionImpl() => "The sign-in didn't work. Run `sesori-bridge` again to sign in.",
    TokenRefreshException(statusCode: 401) => "Your Sesori sign-in has expired. Run `sesori-bridge` again to sign in.",
    BridgeRuntimeServerException(:final message) => message,
    _ => _unexpectedMessage,
  };
}
