import "package:freezed_annotation/freezed_annotation.dart";

part "claude_global_config_dto.freezed.dart";
part "claude_global_config_dto.g.dart";

/// The part of Claude Code's global config (`.claude.json`) Sesori reads: only
/// the email of the computer's claude.ai login.
@Freezed(fromJson: true, toJson: false)
sealed class ClaudeGlobalConfigDto with _$ClaudeGlobalConfigDto {
  const factory({required ClaudeOAuthAccountDto? oauthAccount}) = _ClaudeGlobalConfigDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeGlobalConfigDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class ClaudeOAuthAccountDto with _$ClaudeOAuthAccountDto {
  const factory({required String? emailAddress}) = _ClaudeOAuthAccountDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeOAuthAccountDtoFromJson(json);
}
