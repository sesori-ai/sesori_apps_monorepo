import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show sesoriMcpServerName, sesoriToolNameAfter;

import "repositories/mappers/antigravity_protocol_mapper.dart";

class AntigravityEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
  required final AntigravityProtocolMapper _protocolMapper,
}) extends AcpEventMapper {
  /// Antigravity titles an MCP tool call `<server>_<tool>`, one underscore
  /// between them, and names no server, so a user or repository server named
  /// `sesori_bridge` or `sesori_bridge_*` would also match. The mark only
  /// changes how a client shows the call: approvals go by session, never by it.
  static const String _sesoriToolPrefix = "${sesoriMcpServerName}_";

  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) =>
      _protocolMapper.shellCommandForToolUpdate(update: update);

  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) => switch (update["title"]) {
    final String title => sesoriToolNameAfter(prefix: _sesoriToolPrefix, qualifiedName: title),
    _ => null,
  };

  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) =>
      _protocolMapper.normalizeSessionUpdate(params: params);
}
