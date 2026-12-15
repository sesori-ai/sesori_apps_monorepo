// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'claude_auth_status_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClaudeAuthStatusDto _$ClaudeAuthStatusDtoFromJson(Map json) =>
    _ClaudeAuthStatusDto(
      loggedIn: _boolOrNull(json['loggedIn']),
      authMethod: $enumDecodeNullable(
        _$ClaudeAuthMethodEnumMap,
        json['authMethod'],
        unknownValue: ClaudeAuthMethod.unknown,
      ),
    );

const _$ClaudeAuthMethodEnumMap = {
  ClaudeAuthMethod.oauthToken: 'oauth_token',
  ClaudeAuthMethod.unknown: 'unknown',
};
