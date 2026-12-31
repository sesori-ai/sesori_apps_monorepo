import "dart:async";

import "../api/codex_app_server_api.dart";
import "../api/codex_callback_api.dart";
import "../api/models/codex_account_dto.dart";
import "models/codex_oauth_challenge.dart";

final class const CodexAuthenticationChallenge({
  required final Uri verificationUri,
  required final String userCode,
});

final class const CodexAuthenticationException({
  required final String message,
  required final Object? cause,
}) implements Exception {
  @override
  String toString() => "CodexAuthenticationException: $message";
}

/// Owns Codex's private login identifier and completion correlation.
class CodexAuthenticationRepository({
  required final CodexAppServerApi _appServerApi,
  required final CodexCallbackApi _callbackApi,
  required final Duration _requestTimeout,
}) {
  StreamSubscription<CodexAccountLoginCompletedNotificationDto>? _completionSubscription;
  Completer<void>? _completion;
  String? _loginId;
  CodexOAuthChallenge? _browserChallenge;

  /// Follows the outcome of the login started last.
  void _listenForCompletion() {
    if (_completion != null) return;
    final completion = Completer<void>();
    _completion = completion;
    _completionSubscription = _appServerApi.accountLoginCompletions.listen(
      (event) {
        final loginId = _loginId;
        if (loginId == null || event.loginId != loginId || completion.isCompleted) {
          return;
        }
        if (event.success) {
          completion.complete();
        } else {
          completion.completeError(
            CodexAuthenticationException(
              message: "Codex login did not complete",
              cause: event.error,
            ),
            StackTrace.current,
          );
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!completion.isCompleted) {
          completion.completeError(error, stackTrace);
        }
      },
    );
  }

  /// Starts a sign-in through the browser. Codex ends it when another login
  /// starts, so [start] may follow when this fails.
  Future<CodexOAuthChallenge> startBrowser() async {
    _listenForCompletion();
    final response = await _appServerApi.startBrowserLogin(timeout: _requestTimeout);
    _loginId = response.loginId;
    final challenge = CodexOAuthChallenge.parse(value: response.authUrl);
    _browserChallenge = challenge;
    return challenge;
  }

  /// Hands the sign-in page's return to Codex. Its errors say what went wrong.
  Future<void> submitRedirect({required Uri redirectUri}) async {
    final challenge = _browserChallenge;
    if (challenge == null) throw StateError("No Codex browser login waits for a return");
    challenge.validateCallback(callback: redirectUri);
    try {
      switch (await _callbackApi.submitLogin(callbackUri: redirectUri)) {
        case CodexLoginCallbackAnswer.received:
          return;
        case CodexLoginCallbackAnswer.opensLocalPage:
          await _callbackApi.submit(callbackUri: challenge.localSuccessUri);
          await waitForCompletion().timeout(_requestTimeout);
      }
    } on Object catch (error, stackTrace) {
      // Codex already reported the outcome, and with it the listener closed.
      if (_completion?.isCompleted ?? false) return;
      Error.throwWithStackTrace(
        CodexAuthenticationException(
          message: "Codex did not take the sign-in's return (${error.runtimeType})",
          cause: null,
        ),
        stackTrace,
      );
    }
  }

  Future<CodexAuthenticationChallenge> start() async {
    _browserChallenge = null;
    _listenForCompletion();
    final response = await _appServerApi.startDeviceLogin(
      timeout: _requestTimeout,
    );
    _loginId = response.loginId;
    final verificationUri = Uri.tryParse(response.verificationUrl);
    if (verificationUri == null || verificationUri.scheme != "https" || verificationUri.host.isEmpty) {
      throw const CodexAuthenticationException(
        message: "Codex returned an invalid device verification URL",
        cause: null,
      );
    }
    return CodexAuthenticationChallenge(
      verificationUri: verificationUri,
      userCode: response.userCode,
    );
  }

  Future<void> waitForCompletion() {
    final completion = _completion;
    if (completion == null) {
      throw StateError("Codex authentication has not started");
    }
    return completion.future;
  }

  /// The signed-in account's email, or null when the login has none.
  Future<String?> readEmail() async {
    final response = await _appServerApi.readAccount(timeout: _requestTimeout);
    return response.account?.email;
  }

  Future<void> cancel() async {
    final loginId = _loginId;
    if (loginId == null) return;
    await _appServerApi.cancelLogin(
      loginId: loginId,
      timeout: _requestTimeout,
    );
  }

  Future<void> dispose() async {
    await _completionSubscription?.cancel();
    _completionSubscription = null;
    _callbackApi.close();
  }
}
