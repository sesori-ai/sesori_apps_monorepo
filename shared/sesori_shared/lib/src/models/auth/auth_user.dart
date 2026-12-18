import "package:freezed_annotation/freezed_annotation.dart";

import "../../converters/auth_provider_converter.dart";
import "auth_provider.dart";

part "auth_user.freezed.dart";
part "auth_user.g.dart";

@Freezed(fromJson: true, toJson: true)
sealed class AuthUser with _$AuthUser {
  const factory({
    required String id,
    @authProviderConverter required AuthProvider provider,
    required String providerUserId,
    required String? providerUsername,

    /// The account's own email address. Null when the auth server predates it,
    /// or for a user stored before it was sent.
    required String? email,
  }) = _AuthUser;

  factory fromJson(Map<String, dynamic> json) => _$AuthUserFromJson(json);
}
