import "interfaces/auth_session.dart";
import "models/auth_state.dart";

extension AccountEnded on AuthSession {
  /// Fires when what the user wrote or said must go, because it belongs to
  /// their account: they signed out, or another account took its place.
  Stream<void> get accountEnded {
    String? userId;
    return authStateStream.where((state) {
      switch (state) {
        case AuthAuthenticated(:final user):
          final replaced = userId != null && userId != user.id;
          userId = user.id;
          return replaced;
        case AuthUnauthenticated():
          userId = null;
          return true;
        case AuthInitial() || AuthAuthenticating() || AuthFailed():
          return false;
      }
    });
  }
}
