import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandExecutor, CommandResult;

import "../models/reply_token_command_exception.dart";

/// Runs the user's reply token command, such as a script that mints a GitHub
/// App installation token.
class ReplyTokenApi({required final CommandExecutor _commandExecutor}) {
  static const Duration commandTimeout = Duration(seconds: 30);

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
      throw ReplyTokenCommandException(executable: executable, exitCode: result.exitCode);
    }
    return token;
  }
}
