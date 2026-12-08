/// Extracts the command from Claude's Bash tool input without retaining other
/// backend metadata outside the plugin.
abstract final class ClaudeShellCommandMapper() {
  static String? map({required String name, required Object? input}) {
    if (name.toLowerCase() != "bash") return null;
    return command(input: input);
  }

  /// The command of a `Bash` or `Monitor` call, which both take `command`.
  static String? command({required Object? input}) {
    if (input case {"command": final String command} when command.isNotEmpty) return command;
    return null;
  }
}
