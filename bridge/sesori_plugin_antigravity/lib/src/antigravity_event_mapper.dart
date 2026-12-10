import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show sesoriMcpServerName, sesoriToolNames;

import "repositories/mappers/antigravity_protocol_mapper.dart";

class AntigravityEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
  required final AntigravityProtocolMapper _protocolMapper,
}) extends AcpEventMapper {
  /// Antigravity titles an MCP tool call `<server>_<tool>`, one underscore
  /// between them, and names no server. So only a title whose rest is exactly
  /// one of [sesoriToolNames] is marked: `sesori_bridge_reports` calling `list`
  /// is not. A user or repository server named `sesori_bridge`, or one whose
  /// name and tool join into a Sesori title (`sesori_bridge_list` calling
  /// `agents`), still matches. The mark only changes how a client shows the
  /// call: approvals go by session, never by it.
  static const String _sesoriToolPrefix = "${sesoriMcpServerName}_";

  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) =>
      _protocolMapper.shellCommandForToolUpdate(update: update);

  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) => switch (update["title"]) {
    final String title when title.startsWith(_sesoriToolPrefix) => switch (title.substring(_sesoriToolPrefix.length)) {
      final name when sesoriToolNames.contains(name) => name,
      _ => null,
    },
    _ => null,
  };

  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) =>
      _protocolMapper.normalizeSessionUpdate(params: params);
}
