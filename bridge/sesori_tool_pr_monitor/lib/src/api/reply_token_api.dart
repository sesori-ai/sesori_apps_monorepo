import "dart:async";
import "dart:io" show ProcessException;

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandExecutor, CommandResult;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show Log;

/// Runs the user's reply token command, such as a script that mints a GitHub
/// App installation token.
class ReplyTokenApi({required final CommandExecutor _commandExecutor}) {
  static const Duration commandTimeout = Duration(seconds: 30);

  /// The token [executable] with [arguments] prints, or null when it fails or
  /// prints none. Its output is a secret, so a failure logs only its kind.
  Future<String?> fetchToken({required String executable, required List<String> arguments}) async {
    final CommandResult result;
    try {
      result = await _commandExecutor.run(
        executable: executable,
        arguments: arguments,
        workingDirectory: null,
        environment: null,
        timeout: commandTimeout,
      );
    } on ProcessException catch (error) {
      Log.w("PR monitor: the reply token command $executable could not start (${error.message})");
      return null;
    } on TimeoutException {
      Log.w("PR monitor: the reply token command $executable timed out");
      return null;
    }
    if (result.exitCode != 0) {
      Log.w("PR monitor: the reply token command $executable exited with ${result.exitCode}");
      return null;
    }
    final token = result.stdout.trim();
    if (token.isEmpty) {
      Log.w("PR monitor: the reply token command $executable printed no token");
      return null;
    }
    return token;
  }
}
