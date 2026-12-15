// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'codex_auth_file_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CodexAuthFileDto _$CodexAuthFileDtoFromJson(Map json) => _CodexAuthFileDto(
  tokens: json['tokens'] == null
      ? null
      : CodexAuthFileTokensDto.fromJson(
          Map<String, dynamic>.from(json['tokens'] as Map),
        ),
);

_CodexAuthFileTokensDto _$CodexAuthFileTokensDtoFromJson(Map json) =>
    _CodexAuthFileTokensDto(idToken: json['id_token'] as String?);

_CodexIdTokenClaimsDto _$CodexIdTokenClaimsDtoFromJson(Map json) =>
    _CodexIdTokenClaimsDto(email: json['email'] as String?);
