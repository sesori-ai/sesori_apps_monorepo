import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../platform/route_dispatcher.dart";

/// Shows the sign-in screen as soon as the account is signed out, whether the
/// user logged out here or the auth server ended the session.
@lazySingleton
class SignedOutDispatcher({
  required final AuthSession _authSession,
  required final RouteDispatcher _routeDispatcher,
}) {
  StreamSubscription<AuthState>? _authSubscription;

  /// Call once at startup.
  void start() {
    _authSubscription ??= _authSession.authStateStream
        .where((state) => state is AuthUnauthenticated)
        .listen((_) => _routeDispatcher.returnToSignIn());
  }

  @disposeMethod
  Future<void> dispose() async {
    await _authSubscription?.cancel();
  }
}
