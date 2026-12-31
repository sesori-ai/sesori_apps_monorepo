/// Extracts the command from Claude's Bash tool input without retaining other
/// backend metadata outside the plugin.
abstract final class ClaudeShellCommandMapper() {
  static String? map({required String name, required Object? input}) {
    if (name.toLowerCase() != "bash") return null;
    return command(input: input);
  }

  /// The `command` field of any tool call's input. Only a shell task's call
  /// (`Bash` or `Monitor`) is ever looked up by it, so other tools' entries
  /// are never read.
  static String? command({required Object? input}) {
    if (input case {"command": final String command} when command.isNotEmpty) return command;
    return null;
  }

  /// Whether the call asked for its command to run in the background, so the
  /// turn doesn't wait for it.
  static bool runsInBackground({required Object? input}) => switch (input) {
    {"run_in_background": true} => true,
    _ => false,
  };
}
