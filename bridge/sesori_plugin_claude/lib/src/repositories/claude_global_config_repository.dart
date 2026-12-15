import "../api/claude_global_config_api.dart";

/// What Claude Code's global config says about this computer's login.
class const ClaudeGlobalConfigRepository({required final ClaudeGlobalConfigApi _api}) {
  /// The email of the computer's Claude login, or null when the config keeps
  /// none.
  Future<String?> computerLoginEmail({required Map<String, String> environment}) async =>
      (await _api.read(environment: environment))?.oauthAccount?.emailAddress;
}
