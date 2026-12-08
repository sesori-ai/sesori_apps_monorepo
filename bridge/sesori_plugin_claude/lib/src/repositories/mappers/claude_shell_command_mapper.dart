/// Extracts the command from Claude's Bash tool input without retaining other
/// backend metadata outside the plugin.
abstract final class ClaudeShellCommandMapper() {
  static String? map({required String name, required Object? input}) {
    if (name.toLowerCase() != "bash" || input is! Map) return null;
    final command = input["command"];
    return command is String && command.isNotEmpty ? command : null;
  }

  static const _summaryLimit = 200;

  /// The first line of a `Bash` or `Monitor` call's command, capped at 200
  /// characters, for naming a running shell on one line. A cut command ends
  /// with an ellipsis.
  static String? summary({required Object? input}) {
    if (input case {"command": final String command}) {
      final lines = command.trim().split("\n");
      final first = lines.first.trimRight();
      if (first.isEmpty) return null;
      if (first.length > _summaryLimit) return "${first.substring(0, _summaryLimit)}\u2026";
      return lines.length > 1 ? "$first \u2026" : first;
    }
    return null;
  }
}
