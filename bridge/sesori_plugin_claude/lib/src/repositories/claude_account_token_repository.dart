import "../api/claude_account_token_storage.dart";
import "../api/claude_auth_status_api.dart";
import "../api/models/claude_auth_method.dart";

/// Claude Code on this computer would not use an added account's token: an
/// API key, gateway token, `apiKeyHelper` or cloud provider takes precedence.
final class const ClaudeAccountOverriddenException() implements Exception {
  static const String userMessage =
      "Claude Code on this computer is set up with an API key, gateway token or cloud provider, "
      "which takes precedence over added accounts. Remove that setting to use accounts.";

  @override
  String toString() => "ClaudeAccountOverriddenException";
}

/// Saves the token `claude setup-token` printed for the added account [_accountId].
final class ClaudeAccountTokenRepository({
  required final String _accountId,
  required final ClaudeAuthStatusApi _statusApi,
  required final ClaudeAccountTokenStorage _storage,
}) {
  /// Stores [token], but only once Claude Code reports it would authenticate
  /// with it. Throws [ClaudeAccountOverriddenException] when another
  /// credential would win, and stores nothing.
  Future<void> save({required String token}) async {
    final status = await _statusApi.withOAuthToken(oauthToken: token);
    if (status.authMethod != ClaudeAuthMethod.oauthToken) throw const ClaudeAccountOverriddenException();
    await _storage.write(accountId: _accountId, token: token);
  }
}
