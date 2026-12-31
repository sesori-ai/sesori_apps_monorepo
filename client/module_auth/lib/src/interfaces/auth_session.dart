import "package:rxdart/streams.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../models/auth_login_result.dart";
import "../models/auth_state.dart";

/// Reactive view of the current authentication session.
///
/// Provides auth state observation and high-level session
/// operations (get user, invalidate sessions, local logout).
/// Initiates email-based login directly;
/// use [OAuthFlowProvider] for OAuth-based login.
abstract interface class AuthSession() {
  /// Push-based stream of auth state changes. Late subscribers
  /// immediately receive the current value.
  ValueStream<AuthState> get authStateStream;

  /// Synchronous access to the current auth state.
  AuthState get currentState;

  /// Fetches the current user from the auth server.
  /// Returns `null` if not authenticated or on error.
  Future<AuthUser?> getCurrentUser();

  /// Checks only local token storage to determine whether a session appears
  /// usable. This never calls the auth server and does not emit auth state.
  Future<bool> hasLocallyValidSession();

  /// Lets a retried local session check start fresh native storage reads
  /// instead of waiting on one that never returned.
  void forgetPendingLocalSessionReads();

  /// The provider of the last interactive sign-in on this device, or `null`
  /// when there is none. Logout keeps it, so the login screen can mark it.
  Future<AuthProvider?> lastSignedInProvider();

  /// Invalidates all sessions across all devices by calling the auth server.
  /// On success, clears local tokens and emits unauthenticated.
  /// On failure, throws — local tokens are NOT cleared (the server-side
  /// sessions remain valid).
  Future<void> invalidateAllSessions();

  /// Checks for stored tokens and tries to restore a previous session.
  ///
  /// If valid tokens exist and the auth server confirms the user,
  /// emits [AuthState.authenticated] and returns `true`.
  /// Otherwise the state remains unchanged and returns `false`.
  Future<bool> restoreSession();

  /// Restores a previous session from local storage only, without calling the
  /// auth server.
  ///
  /// If a locally valid session and a stored user exist, emits
  /// [AuthState.authenticated] and returns `true`. Otherwise the state remains
  /// unchanged and returns `false`. Use on startup to repopulate the in-memory
  /// session (e.g. the signed-in account) without a network round-trip.
  Future<bool> restoreLocalSession();

  /// Authenticates using email and password.
  /// Throws [Exception] on authentication failure (including 401).
  Future<AuthLoginResult> loginWithEmail({required String email, required String password});

  /// Authenticates using a native Apple Sign-In credential.
  /// Throws [StateError] on authentication failure (including non-2xx responses).
  Future<AuthLoginResult> loginWithApple({required String idToken, required String nonce});

  /// Says that nothing the replaced account left unsent is on this device any
  /// more. Until then every start restores the session as one that replaces it.
  Future<void> confirmReplacedAccountCleared();

  /// Clears local tokens and emits unauthenticated.
  /// Does NOT call the auth server — other devices remain authenticated.
  /// Use for simple sign-out on this device.
  Future<void> logoutCurrentDevice();

  /// Signs out of the account [userId], which the server has just deleted, and
  /// removes what logout keeps: the last sign-in provider and the id kept after
  /// a session that ended. Another account signed in meanwhile stays.
  ///
  /// Never throws: the account is gone, so this always ends signed out.
  Future<void> clearDeletedAccount({required String userId});
}
