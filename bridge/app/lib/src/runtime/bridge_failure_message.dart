import "package:http/http.dart" as http;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Console, Log;

import "../auth/login_email_api.dart";
import "../auth/login_oauth_service.dart";
import "../auth/token_refresh_exception.dart";
import "../persistence/bridge_log_file.dart";
import "bridge_runtime_server_exception.dart";

const unexpectedBridgeFailureMessage = "Sesori stopped because of an unexpected problem. Run `sesori-bridge` again.";

/// Ends a quiet terminal's bridge with one sentence for the person reading it,
/// and keeps the cause and stack trace in [logFile].
void reportBridgeFailure({
  required BridgeLogFile logFile,
  required String message,
  required Object error,
  required StackTrace stackTrace,
}) {
  Log.e("Bridge startup or session failed", error, stackTrace);
  Console.error("\n$message\n${logFile.detailsHint}");
}

/// What went wrong and what to do next. A failure not known here gets a general
/// sentence, never a guessed cause.
String bridgeFailureMessage({required Object error}) => switch (error) {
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
  _ => unexpectedBridgeFailureMessage,
};
