// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'claude_global_config_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClaudeGlobalConfigDto _$ClaudeGlobalConfigDtoFromJson(Map json) =>
    _ClaudeGlobalConfigDto(
      oauthAccount: json['oauthAccount'] == null
          ? null
          : ClaudeOAuthAccountDto.fromJson(
              Map<String, dynamic>.from(json['oauthAccount'] as Map),
            ),
    );

_ClaudeOAuthAccountDto _$ClaudeOAuthAccountDtoFromJson(Map json) =>
    _ClaudeOAuthAccountDto(emailAddress: json['emailAddress'] as String?);
