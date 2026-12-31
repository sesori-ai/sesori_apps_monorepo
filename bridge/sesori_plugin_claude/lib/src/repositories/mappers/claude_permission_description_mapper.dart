import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show redactSecrets;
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
        text: [
          _name(tool: tool, mcpServer: mcpServer),
          for (final MapEntry(:key, :value) in fields.entries)
            _field(
              name: key,
              value: _masked(name: key, value: value),
            ),
        ].join("\n"),
      ),
    };
  }

  /// `shop: delete_order` for `mcp__shop__delete_order`.
  static String _name({required String tool, required String? mcpServer}) {
    if (mcpServer == null) return tool;
    final prefix = "mcp__${mcpServer.replaceAll(RegExp("[^A-Za-z0-9_-]"), "_")}__";
    return "$mcpServer: ${tool.startsWith(prefix) ? tool.substring(prefix.length) : tool}";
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

  /// Later lines of a value are indented, so they can't pass for a field.
  static String _field({required String name, required Object? value}) {
    final text = value is String ? value : const JsonEncoder.withIndent("  ").convert(value);
    return "$name: ${text.replaceAll("\n", "\n  ")}";
  }

  /// Hides only a field whose own name says it is a secret. Text is never cut:
  /// it can be a command, and the user must see all of it.
  static Object? _masked({required String name, required Object? value}) {
    if (redactSecrets(text: "$name: x") != "$name: x") return "[REDACTED]";
    return switch (value) {
      final Map<dynamic, dynamic> map => {
        for (final MapEntry(:key, :value) in map.entries) "$key": _masked(name: "$key", value: value),
      },
      final List<dynamic> list => [for (final item in list) _masked(name: "", value: item)],
      _ => value,
    };
  }
}
