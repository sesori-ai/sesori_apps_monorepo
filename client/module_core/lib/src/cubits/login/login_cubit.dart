import "dart:async";
import "dart:io" show TlsException;

import "package:bloc/bloc.dart";
import "package:http/http.dart" show ClientException;
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../platform/url_launcher.dart";
import "../../repositories/models/analytics_delivery_result.dart";
import "../../services/founder_call_service.dart";
import "../../services/installation_analytics_service.dart";
import "login_failed_reason.dart";
import "login_handoff.dart";
import "login_state.dart";

enum _LoginAnalyticsOutcome() {
  open,
  terminal,
}

sealed class _LoginAttempt({required final AuthProvider provider}) {
  _LoginAnalyticsOutcome analyticsOutcome = _LoginAnalyticsOutcome.open;
}

/// An attempt with no browser handoff: email, native Apple, or a browser
/// sign-in whose flow has not started yet.
final class _PendingLoginAttempt({required super.provider}) extends _LoginAttempt;

/// A browser sign-in waiting for the user; it replaces the pending attempt
/// once the flow has started.
final class _BrowserLoginAttempt({
  required super.provider,
  required var LoginHandoff handoff,
}) extends _LoginAttempt {
  /// Whether any launch of the sign-in page, first or reopened, succeeded.
  bool browserEverOpened = false;
}

/// Opaque ownership token for one native Apple sign-in operation.
final class AppleLoginAttempt._({required final _LoginAttempt _attempt});

class LoginCubit({
  required final OAuthFlowProvider _oAuthFlowProvider,
  required final UrlLauncher _urlLauncher,
  required final AuthSession _authSession,
  required final InstallationAnalyticsService _installationAnalyticsService,
  required final FounderCallService _founderCallService,
}) extends Cubit<LoginState> {
  _LoginAttempt? _loginAttempt;

  this : super(const LoginState.idle()) {
    unawaited(_pickUpSavedSignIn());
  }

  @override
  Future<void> close() async {
    _loginAttempt = null;
    return await super.close();
  }

  /// Waits on for a browser sign-in an earlier run of the app started: the OS
  /// can end the app while the user is still in the browser. It isn't reported
  /// as a new attempt; the earlier run already did that.
  Future<void> _pickUpSavedSignIn() async {
    final SavedOAuthFlow? saved;
    try {
      saved = await _oAuthFlowProvider.savedOAuthFlow();
    } on Object catch (error, stackTrace) {
      loge("Failed to read the saved sign-in", error, stackTrace);
      return;
    }
    if (saved == null || isClosed || _loginAttempt != null) return;
    final attempt = _BrowserLoginAttempt(
      provider: saved.provider,
      handoff: LoginHandoff(provider: saved.provider, oauth: saved.handoff, browser: LoginBrowserLaunch.opened),
    )..browserEverOpened = true;
    _loginAttempt = attempt;
    _emitPolling(attempt: attempt);
    try {
      final result = await _oAuthFlowProvider.pollForResult();
      if (!_ownsAttempt(attempt: attempt)) return;
      _completeLogin(attempt: attempt, accountStatus: result.accountStatus);
    } catch (e, st) {
      _failOAuthAttempt(
        attempt: attempt,
        error: e,
        stackTrace: st,
        description: "Picked-up ${saved.provider.label} login",
      );
    }
  }

  Future<bool> loginWithProvider(OAuthProvider provider) async {
    _LoginAttempt attempt = _beginAttempt(provider: provider);
    emit(const LoginState.authenticating());

    try {
      final oauth = await _oAuthFlowProvider.startOAuthFlow(provider: provider);
      if (!_ownsAttempt(attempt: attempt)) return false;
      // The waiting attempt takes over ownership; its analytics outcome is
      // still open because nothing ends an attempt while its flow starts.
      final browserAttempt = _BrowserLoginAttempt(
        provider: provider,
        handoff: LoginHandoff(provider: provider, oauth: oauth, browser: LoginBrowserLaunch.opened),
      );
      _loginAttempt = browserAttempt;
      attempt = browserAttempt;

      _emitPolling(attempt: browserAttempt);
      logd("Opening ${provider.label} auth URL in browser");

      final launched = await _urlLauncher.launch(oauth.authUrl);
      if (!_ownsAttempt(attempt: attempt)) return false;

      // A failed launch keeps waiting: the sign-in page can still be opened
      // by hand or by reopening it.
      _recordLaunch(attempt: browserAttempt, launched: launched);

      final result = await _oAuthFlowProvider.pollForResult();
      if (!_ownsAttempt(attempt: attempt)) return false;
      _completeLogin(attempt: attempt, accountStatus: result.accountStatus);
      return true;
    } catch (e, st) {
      _failOAuthAttempt(attempt: attempt, error: e, stackTrace: st, description: "${provider.label} login");
      return false;
    }
  }

  /// Abandons the browser sign-in that is waiting for the user.
  Future<void> cancel() async {
    final attempt = _currentAttempt;
    if (attempt is! _BrowserLoginAttempt || state is! LoginPolling) return;
    _reportFailedAttempt(
      attempt: attempt,
      cause: _unrecoveredCause(attempt: attempt, cause: .cancelled),
    );
    _loginAttempt = null;
    // Called before any await so the flow is captured before a new one starts.
    final cancellation = _oAuthFlowProvider.cancelOAuthFlow();
    emit(const LoginState.idle());
    try {
      await cancellation;
    } catch (e, st) {
      loge("Failed to cancel the OAuth flow", e, st);
    }
  }

  /// Opens the waiting browser sign-in page again.
  Future<void> reopenBrowser() async {
    final attempt = _currentAttempt;
    if (attempt is! _BrowserLoginAttempt || state is! LoginPolling) return;
    final launched = await _urlLauncher.launch(attempt.handoff.oauth.authUrl);
    if (!_ownsAttempt(attempt: attempt) || state is! LoginPolling) return;
    _recordLaunch(attempt: attempt, launched: launched);
  }

  void _recordLaunch({required _BrowserLoginAttempt attempt, required bool launched}) {
    if (launched) attempt.browserEverOpened = true;
    final handoff = attempt.handoff;
    final browser = launched ? LoginBrowserLaunch.opened : LoginBrowserLaunch.failed;
    if (handoff.browser == browser) return;
    attempt.handoff = LoginHandoff(provider: handoff.provider, oauth: handoff.oauth, browser: browser);
    _emitPolling(attempt: attempt);
  }

  void _emitPolling({required _BrowserLoginAttempt attempt}) {
    emit(LoginState.polling(handoff: attempt.handoff));
  }

  /// The terminal cause of a cancelled or timed-out attempt: one whose browser
  /// never opened, on any launch, reports `launch` instead.
  LoginAttemptFailureCause _unrecoveredCause({
    required _LoginAttempt attempt,
    required LoginAttemptFailureCause cause,
  }) => switch (attempt) {
    _BrowserLoginAttempt(:final browserEverOpened) => browserEverOpened ? cause : LoginAttemptFailureCause.launch,
    _PendingLoginAttempt() => LoginAttemptFailureCause.launch,
  };

  /// Ends an OAuth attempt whose start or poll threw, unless the attempt was
  /// superseded.
  void _failOAuthAttempt({
    required _LoginAttempt attempt,
    required Object error,
    required StackTrace stackTrace,
    required String description,
  }) {
    if (!_ownsAttempt(attempt: attempt)) {
      // Cancelled or replaced: the error only reports the flow being abandoned.
      logd("$description ended after it was superseded", error, stackTrace);
      return;
    }
    loge("$description failed", error, stackTrace);
    switch (error) {
      // No flow has started yet, so the request itself timed out, not the user.
      case TimeoutException() when attempt is _PendingLoginAttempt:
        _reportFailedAttempt(attempt: attempt, cause: LoginAttemptFailureCause.unknown);
        emit(const LoginState.failed(reason: LoginFailedReason.serverUnreachable));
      case TimeoutException() || OAuthFlowExpired():
        _reportFailedAttempt(
          attempt: attempt,
          cause: _unrecoveredCause(attempt: attempt, cause: .timeout),
        );
        emit(const LoginState.timeout());
      case OAuthFlowDenied():
        _reportFailedAttempt(attempt: attempt, cause: LoginAttemptFailureCause.cancelled);
        emit(const LoginState.failed(reason: LoginFailedReason.declined));
      default:
        _reportFailedAttempt(attempt: attempt, cause: LoginAttemptFailureCause.unknown);
        emit(LoginState.failed(reason: _requestFailureReason(error: error)));
    }
  }

  /// Why a sign-in request failed, as far as the user can do something about it.
  LoginFailedReason _requestFailureReason({required Object error}) => switch (error) {
    // package:http wraps a lost connection, but not one lost during the TLS handshake.
    ClientException() || TlsException() || TimeoutException() => LoginFailedReason.serverUnreachable,
    EmailLoginMismatch() => LoginFailedReason.emailPasswordMismatch,
    EmailLoginTooManyTries() => LoginFailedReason.tooManyTries,
    _ => LoginFailedReason.unknown,
  };

  void onMissingFormKey() {
    emit(const LoginState.failed(reason: LoginFailedReason.unknown));
  }

  /// Clears the [LoginFailed] state and returns to idle. Used when the user
  /// dismisses the login failure error notification on the login screen.
  void onDismissedLoginFailureError() {
    if (state is LoginFailed) {
      emit(const LoginState.idle());
    }
  }

  void onMissingAppleIdToken({required AppleLoginAttempt attempt}) {
    final loginAttempt = _ownedOpenAppleAttempt(attempt: attempt);
    if (loginAttempt == null) return;
    _reportFailedAttempt(
      attempt: loginAttempt,
      cause: LoginAttemptFailureCause.authentication,
    );
    emit(const LoginState.failed(reason: LoginFailedReason.appleIdTokenMissing));
  }

  AppleLoginAttempt beginAppleLoginAttempt() {
    final attempt = AppleLoginAttempt._(attempt: _beginAttempt(provider: AuthProvider.apple));
    emit(const LoginState.authenticating());
    return attempt;
  }

  void onAppleSignInCancelled({required AppleLoginAttempt attempt}) {
    final loginAttempt = _ownedOpenAppleAttempt(attempt: attempt);
    if (loginAttempt == null) return;
    _reportFailedAttempt(attempt: loginAttempt, cause: LoginAttemptFailureCause.cancelled);
    emit(const LoginState.idle());
  }

  void onAppleSignInError({required AppleLoginAttempt attempt}) {
    final loginAttempt = _ownedOpenAppleAttempt(attempt: attempt);
    if (loginAttempt == null) return;
    _reportFailedAttempt(attempt: loginAttempt, cause: LoginAttemptFailureCause.unknown);
    emit(const LoginState.failed(reason: LoginFailedReason.unknown));
  }

  Future<bool> loginWithApple({
    required AppleLoginAttempt attempt,
    required String idToken,
    required String nonce,
  }) async {
    final loginAttempt = _ownedOpenAppleAttempt(attempt: attempt);
    if (loginAttempt == null) return false;
    emit(const LoginState.authenticating());

    try {
      final result = await _authSession.loginWithApple(idToken: idToken, nonce: nonce);
      if (!_ownsAttempt(attempt: loginAttempt)) return false;
      _completeLogin(attempt: loginAttempt, accountStatus: result.accountStatus);
      return true;
    } catch (e, st) {
      loge("Apple login failed", e, st);
      if (!_ownsAttempt(attempt: loginAttempt)) return false;
      _reportFailedAttempt(attempt: loginAttempt, cause: LoginAttemptFailureCause.authentication);
      emit(LoginState.failed(reason: _requestFailureReason(error: e)));
      return false;
    }
  }

  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty) {
      emit(const LoginState.failed(reason: LoginFailedReason.emailRequired));
      return false;
    }

    if (password.isEmpty) {
      emit(const LoginState.failed(reason: LoginFailedReason.passwordRequired));
      return false;
    }

    final attempt = _beginAttempt(provider: AuthProvider.email);
    emit(const LoginState.authenticating());

    try {
      final result = await _authSession.loginWithEmail(email: email.trim(), password: password);
      if (!_ownsAttempt(attempt: attempt)) return false;
      _completeLogin(attempt: attempt, accountStatus: result.accountStatus);
      return true;
    } catch (e, st) {
      loge("Email login failed", e, st);
      if (!_ownsAttempt(attempt: attempt)) return false;
      _reportFailedAttempt(attempt: attempt, cause: LoginAttemptFailureCause.authentication);
      emit(LoginState.failed(reason: _requestFailureReason(error: e)));
      return false;
    }
  }

  _LoginAttempt _beginAttempt({required AuthProvider provider}) {
    _reportFailedAttempt(
      attempt: _loginAttempt,
      cause: LoginAttemptFailureCause.unknown,
    );
    final attempt = _PendingLoginAttempt(provider: provider);
    _loginAttempt = attempt;
    _report(
      operation: _installationAnalyticsService.loginAttemptStarted(provider: provider),
      description: "login attempt start",
    );
    return attempt;
  }

  _LoginAttempt? get _currentAttempt => _loginAttempt;

  bool _ownsAttempt({required _LoginAttempt attempt}) => !isClosed && identical(_loginAttempt, attempt);

  _LoginAttempt? _ownedOpenAppleAttempt({required AppleLoginAttempt attempt}) {
    final loginAttempt = attempt._attempt;
    if (loginAttempt.provider != AuthProvider.apple || !_ownsAttempt(attempt: loginAttempt)) {
      return null;
    }
    return loginAttempt.analyticsOutcome == _LoginAnalyticsOutcome.open ? loginAttempt : null;
  }

  void _completeLogin({required _LoginAttempt attempt, required AccountStatus accountStatus}) {
    _reportCompletedAttempt(attempt: attempt, accountStatus: accountStatus);
    // Only a sign-in made here arms the CEO call invitation, so users who
    // were already signed in when they updated never see it by itself.
    unawaited(_founderCallService.recordFreshLogin());
    emit(const LoginState.success());
  }

  void _reportCompletedAttempt({required _LoginAttempt attempt, required AccountStatus accountStatus}) {
    if (!_ownsAttempt(attempt: attempt)) return;
    if (attempt.analyticsOutcome != _LoginAnalyticsOutcome.open) return;
    attempt.analyticsOutcome = _LoginAnalyticsOutcome.terminal;
    _report(
      operation: _installationAnalyticsService.loginAttemptCompleted(
        provider: attempt.provider,
        accountStatus: accountStatus,
      ),
      description: "login attempt completion",
    );
  }

  void _reportFailedAttempt({
    required _LoginAttempt? attempt,
    required LoginAttemptFailureCause cause,
  }) {
    if (attempt == null || !_ownsAttempt(attempt: attempt)) return;
    if (attempt.analyticsOutcome != _LoginAnalyticsOutcome.open) return;
    attempt.analyticsOutcome = _LoginAnalyticsOutcome.terminal;
    _report(
      operation: _installationAnalyticsService.loginAttemptFailed(provider: attempt.provider, cause: cause),
      description: "login attempt failure",
    );
  }

  void _report({
    required Future<AnalyticsDeliveryResult> operation,
    required String description,
  }) {
    unawaited(
      operation.then<void>((_) {}).catchError((Object error, StackTrace stackTrace) {
        logw("Failed to report $description", error, stackTrace);
      }),
    );
  }
}
