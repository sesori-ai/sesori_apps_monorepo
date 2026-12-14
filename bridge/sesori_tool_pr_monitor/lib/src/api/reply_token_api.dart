import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show CommandExecutor, CommandResult, redactSecrets;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show Log;

import "../models/reply_token_command_exception.dart";

/// Runs the user's reply token command, such as a script that mints a GitHub
/// App installation token.
class ReplyTokenApi({required final CommandExecutor _commandExecutor}) {
  static const Duration commandTimeout = Duration(seconds: 30);

  /// The most of a failed command's stderr kept for diagnostics.
  static const int stderrLimit = 500;

  /// The token [executable] with [arguments] prints. Throws when it cannot
  /// start, times out, fails or prints nothing.
  Future<String> fetchToken({required String executable, required List<String> arguments}) async {
    final CommandResult result = await _commandExecutor.run(
      executable: executable,
      arguments: arguments,
      workingDirectory: null,
      environment: null,
      timeout: commandTimeout,
    );
    final token = result.stdout.trim();
    if (result.exitCode != 0 || token.isEmpty) {
      final stderr = redactSecrets(text: result.stderr.trim());
      final error = ReplyTokenCommandException(
        executable: executable,
        exitCode: result.exitCode,
        stderr: stderr.length > stderrLimit ? "${stderr.substring(0, stderrLimit)}…" : stderr,
      );
      Log.w("PR monitor: $error; stderr: ${error.stderr}");
      throw error;
    }
    return token;
  }
}
