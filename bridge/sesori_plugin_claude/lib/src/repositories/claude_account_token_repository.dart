import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/claude_account_token_storage.dart";
import "../api/models/claude_auth_method.dart";
import "../api/models/claude_auth_status_dto.dart";
import "claude_authentication_repository.dart";

/// Claude Code on this computer would not use an added account's token: an
/// API key, gateway token, `apiKeyHelper` or cloud provider takes precedence.
final class const ClaudeAccountOverriddenException() implements Exception {
  static const String userMessage =
      "Claude Code on this computer is set up with an API key, gateway token or cloud provider, "
      "which takes precedence over added accounts. Remove that setting to use accounts.";

  @override
  String toString() => "ClaudeAccountOverriddenException";
}

/// Saves the token `claude setup-token` printed for an added account.
final class ClaudeAccountTokenRepository({
  required final HostProcessCommandExecutor _executor,
  required final String _binaryPath,
  required final Map<String, String> _environment,
  required final ClaudeAccountTokenStorage _storage,
  final Duration _probeTimeout = const Duration(seconds: 10),
}) {
  /// Stores [token] as [accountId]'s, but only once Claude Code reports it
  /// would authenticate with it. Throws [ClaudeAccountOverriddenException]
  /// when another credential would win, and stores nothing.
  Future<void> save({required String accountId, required String token}) async {
    final result = await _executor.run(
      executable: _binaryPath,
      arguments: const ["auth", "status"],
      workingDirectory: null,
      environment: {..._environment, "CLAUDE_CODE_OAUTH_TOKEN": token},
      timeout: _probeTimeout,
    );
    if (result.exitCode != 0) {
      throw ClaudeAuthenticationException(message: "Claude Code auth status exited with code ${result.exitCode}");
    }
    final status = ClaudeAuthStatusDto.fromJson(jsonDecodeMap(result.stdout));
    if (status.authMethod != ClaudeAuthMethod.oauthToken) throw const ClaudeAccountOverriddenException();
    await _storage.write(accountId: accountId, token: token);
  }
}
