import "package:sesori_shared/sesori_shared.dart";

import "../models/auth_login_result.dart";
import "../models/oauth_flow_errors.dart";
import "../models/oauth_handoff.dart";
import "../models/saved_oauth_flow.dart";

/// Drives the OAuth authorization flow through the auth-server session flow.
///
/// The auth server owns provider redirects and PKCE. Callers open the returned
/// [OAuthHandoff.authUrl], then wait for [pollForResult] to complete after
/// the user confirms the sign-in on the auth-server page (which describes this
/// device).
abstract interface class OAuthFlowProvider() {
  /// Starts an auth-server backed OAuth session for [provider].
  Future<OAuthHandoff> startOAuthFlow({required OAuthProvider provider});

  /// Polls the auth server until the pending OAuth session reaches a terminal result.
  ///
  /// A failed request is tried again until the session expires: the OS cuts
  /// connections while the browser is in front, and networks drop.
  ///
  /// Throws [OAuthFlowDenied] or [OAuthFlowExpired] when the auth server
  /// reports that the user declined or the session expired.
  Future<AuthLoginResult> pollForResult();

  /// The browser sign-in an earlier run of the app started and that can still be
  /// finished, or null. [pollForResult] then waits for its result.
  Future<SavedOAuthFlow?> savedOAuthFlow();

  /// Abandons the OAuth flow that is current when this is called.
  ///
  /// A pending [pollForResult] for that flow ends as superseded and can no
  /// longer save tokens. A flow started after this call is left untouched.
  Future<void> cancelOAuthFlow();
}
