import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show approvalToolCallLines;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "claude_shell_command_mapper.dart";

/// Says what a permission request is about, as Markdown, from the tool's real
/// input. The request's own `description` is not enough: for a command it is
/// the model's wording, which can differ from the command, and without that
/// wording it is the command's first 50 characters.
abstract final class ClaudePermissionDescriptionMapper() {
  static const _unsaid = "Claude didn't say what it wants to run";

  static String map({required String tool, required Object? input, required String? mcpServer}) {
    if (input is! Map) return _unsaid;
    final fields = input.cast<String, Object?>();
    return switch (tool) {
      "Bash" => _command(fields: fields),
      "Read" || "Write" || "Edit" => _file(fields: fields),
      _ => markdownCodeBlock(
        text: approvalToolCallLines(
          server: mcpServer,
          tool: _name(tool: tool, mcpServer: mcpServer),
          arguments: fields,
        ).join("\n"),
      ),
    };
  }

  /// `delete_order` for `mcp__shop__delete_order`.
  static String _name({required String tool, required String? mcpServer}) {
    if (mcpServer == null) return tool;
    final prefix = "mcp__${mcpServer.replaceAll(RegExp("[^A-Za-z0-9_-]"), "_")}__";
    return tool.startsWith(prefix) ? tool.substring(prefix.length) : tool;
  }

  static String _command({required Map<String, Object?> fields}) {
    final command = markdownCodeBlock(text: ClaudeShellCommandMapper.command(input: fields) ?? "");
    final description = switch (fields["description"]) {
      final String text => markdownWords(text: text),
      _ => "",
    };
    return [
      if (fields["dangerouslyDisableSandbox"] == true) "Runs outside Claude's sandbox.",
      command.isEmpty ? _unsaid : command,
      if (description.isNotEmpty) "Claude's description: $description",
    ].join("\n\n");
  }

  static String _file({required Map<String, Object?> fields}) {
    final path = fields["file_path"];
    if (path is! String || path.trim().isEmpty) return _unsaid;
    return markdownCodeBlock(
      text: [
        path,
        if (fields case {"old_string": final String before, "new_string": final String after}) ...[
          for (final line in before.split("\n")) "- $line",
          for (final line in after.split("\n")) "+ $line",
        ],
        if (fields["replace_all"] == true) "replace_all: true",
      ].join("\n"),
    );
  }
}
