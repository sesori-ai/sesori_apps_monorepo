import "package:json_annotation/json_annotation.dart";

/// How `claude auth status` says Claude Code authenticates. Only the value
/// Sesori acts on is named.
enum ClaudeAuthMethod() {
  /// `CLAUDE_CODE_OAUTH_TOKEN`, which an added account's launches set.
  @JsonValue("oauth_token")
  oauthToken,
  unknown,
}
