import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../models/claude_authentication_exception.dart";
import "models/claude_auth_status_dto.dart";

/// Runs `claude auth status`.
final class ClaudeAuthStatusApi({
  required final CommandExecutor _executor,
  required final String _binaryPath,
  required final Map<String, String> _environment,
  final Duration _timeout = const Duration(seconds: 10),
}) {
  /// The status Claude Code reports when given [oauthToken] as
  /// `CLAUDE_CODE_OAUTH_TOKEN`.
  Future<ClaudeAuthStatusDto> withOAuthToken({required String oauthToken}) async {
    final result = await _executor.runHarnessCheck(
      executable: _binaryPath,
      arguments: const ["auth", "status"],
      workingDirectory: null,
      environment: {..._environment, "CLAUDE_CODE_OAUTH_TOKEN": oauthToken},
      timeout: _timeout,
    );
    if (result.exitCode != 0) {
      throw ClaudeAuthenticationException(message: "Claude Code auth status exited with code ${result.exitCode}");
    }
    return ClaudeAuthStatusDto.fromJson(jsonDecodeMap(result.stdout));
  }
}
