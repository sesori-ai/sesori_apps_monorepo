import "package:freezed_annotation/freezed_annotation.dart";

import "auth_user.dart";

part "auth_me_response.freezed.dart";
part "auth_me_response.g.dart";

/// Response of `GET /auth/me`: the authenticated user's profile.
@Freezed(fromJson: true, toJson: false)
sealed class AuthMeResponse with _$AuthMeResponse {
  const factory({
    required AuthUser user,

    // COMPATIBILITY 2026-12-31 (v2.0.3): auth servers without account deletion omit this field, and absence means
    // the account can't be deleted from the app. Make it required once every deployed auth server sends it.
    @Default(false) bool accountDeletion,
  }) = _AuthMeResponse;

  factory fromJson(Map<String, dynamic> json) => _$AuthMeResponseFromJson(json);
}
