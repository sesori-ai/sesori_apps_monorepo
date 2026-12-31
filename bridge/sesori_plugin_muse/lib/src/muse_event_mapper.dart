import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "serve/models/muse_acp_frames.dart";
import "serve/muse_acp_update_mapper.dart";

/// The base ACP mapper, naming tools by the Muse tool `MuseServeAgent` puts
/// in each tool call's `_meta`, so Sesori's own tools are recognized.
class MuseEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
}) extends AcpEventMapper {
  /// Muse names an MCP tool `mcp__<server>__<tool>`.
  static const String _sesoriToolPrefix = "mcp__${sesoriMcpServerName}__";

  @override
  String? toolNameForToolUpdate({required Map<String, dynamic> update}) => _museTool(update: update);

  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) => switch (_museTool(update: update)) {
    final String tool when tool.startsWith(_sesoriToolPrefix) => tool.substring(_sesoriToolPrefix.length),
    _ => null,
  };

  /// Without it the bridge drops the step's output too.
  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) {
    final input = update["rawInput"];
    if (_museTool(update: update) != MuseAcpUpdateMapper.shellTool || input is! Map<String, dynamic>) return null;
    try {
      final command = MuseAcpShellInput.fromJson(input).command?.trim();
      return command == null || command.isEmpty ? null : command;
    } on Object catch (error) {
      Log.w("[muse] unreadable shell command (${error.runtimeType}); showing the step as an ordinary tool");
      return null;
    }
  }

  static String? _museTool({required Map<String, dynamic> update}) => switch (update["_meta"]) {
    final Map<String, dynamic> meta => MuseAcpToolMeta.fromJson(meta).museTool,
    _ => null,
  };
}
