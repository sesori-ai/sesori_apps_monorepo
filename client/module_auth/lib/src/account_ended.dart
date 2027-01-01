import "interfaces/auth_session.dart";
import "models/auth_state.dart";

extension AccountEnded on AuthSession {
  /// Fires when what the user wrote or said must go, because it belongs to
  /// their account: they logged out, or another account took its place. A session
  /// that only ended keeps it, for when they sign in again.
  Stream<void> get accountEnded {
    String? userId;
    return authStateStream.where((state) {
      switch (state) {
        case AuthAuthenticated(:final user, :final replacesAccount):
          final replaced = replacesAccount || userId != null && userId != user.id;
          userId = user.id;
          return replaced;
        case AuthUnauthenticated(sessionEnded: true):
          return false;
        case AuthUnauthenticated():
          userId = null;
          return true;
        case AuthInitial() || AuthAuthenticating() || AuthFailed():
          return false;
      }
    });
  }
}
