import "package:freezed_annotation/freezed_annotation.dart";

part "codex_auth_file_dto.freezed.dart";
part "codex_auth_file_dto.g.dart";

/// The part of a Codex home's `auth.json` Sesori reads: only the ID token,
/// for its email claim. The access and refresh tokens are never parsed.
@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class CodexAuthFileDto with _$CodexAuthFileDto {
  const factory({required CodexAuthFileTokensDto? tokens}) = _CodexAuthFileDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexAuthFileDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class CodexAuthFileTokensDto with _$CodexAuthFileTokensDto {
  const factory({@JsonKey(name: "id_token") required String? idToken}) = _CodexAuthFileTokensDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexAuthFileTokensDtoFromJson(json);
}

/// The one claim Sesori reads from a Codex ID token's payload.
@Freezed(fromJson: true, toJson: false)
sealed class CodexIdTokenClaimsDto with _$CodexIdTokenClaimsDto {
  const factory({required String? email}) = _CodexIdTokenClaimsDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexIdTokenClaimsDtoFromJson(json);
}
