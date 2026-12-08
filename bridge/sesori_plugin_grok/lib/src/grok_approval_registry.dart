import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/models/grok_session_notification_dto.dart";

/// Grok asks its own permission before every MCP tool. For Sesori's tools the
/// bridge already asks before any change, so this registry allows those calls
/// once without asking again.
class GrokApprovalRegistry({
  required AcpStdioClient client,
  required super.emit,
  required super.idGenerator,
  required super.activeSessionResolver,
  required final bool Function({required String sessionId}) _holdsSesoriServer,
}) extends AcpApprovalRegistry {
  this
    : super(
        respond: (id, result) => client.respondToServerRequest(id: id, result: result),
        respondError: (id, code, message) =>
            client.respondToServerRequestWithError(id: id, code: code, message: message),
      );

  @override
  bool preAllowsPermission({required String sessionId, required Map<String, dynamic> params}) {
    final GrokPermissionToolCallDto? toolCall;
    try {
      toolCall = GrokPermissionRequestDto.fromJson(params).toolCall;
    } on Object catch (error, stackTrace) {
      Log.w("[grok] permission request could not be parsed; asking the user", error, stackTrace);
      return false;
    }
    if (toolCall?.meta?.tool?.name != GrokSessionProtocol.useToolName) return false;
    final toolName = toolCall?.rawInput?.toolName;
    // A session given Sesori's server has no user server of that name,
    // because the session's one wins.
    return toolName != null &&
        GrokSessionProtocol.sesoriToolOfUseTool(toolName: toolName) != null &&
        _holdsSesoriServer(sessionId: sessionId);
  }
}
