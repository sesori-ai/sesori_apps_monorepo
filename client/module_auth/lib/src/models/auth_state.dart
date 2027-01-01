import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "auth_state.freezed.dart";

@Freezed()
sealed class AuthState with _$AuthState {
  const factory initial() = AuthInitial;

  /// [sessionEnded] is true when the server ended the session and the user did
  /// not log out: what they left unsent waits for them to sign in again.
  const factory unauthenticated({@Default(false) bool sessionEnded}) = AuthUnauthenticated;
  const factory authenticating() = AuthAuthenticating;

  /// [replacesAccount] is true for a sign-in with another account than the one
  /// this device was signed in to last, or when that one is not known. It is
  /// true again at each start until what the other one left unsent is cleared.
  const factory authenticated({
    required AuthUser user,
    @Default(false) bool replacesAccount,
  }) = AuthAuthenticated;
  const factory failed({required String error}) = AuthFailed;
}
