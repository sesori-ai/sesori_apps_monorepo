import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show approvalChangeLines;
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
    // Only once the harness connected to Sesori's server: the session's
    // server wins a name clash, but a failed load leaves a user server of
    // that name in place.
    return toolName != null &&
        GrokSessionProtocol.sesoriToolOfUseTool(toolName: toolName) != null &&
        _holdsSesoriServer(sessionId: sessionId);
  }

  /// Grok wraps what an MCP tool is called with in the input of its own tool.
  @override
  Map<String, Object?> permissionArguments({required Map<String, Object?> input}) => {
    for (final MapEntry(:key, :value) in input.entries)
      if (key == "tool_input" && value is Map)
        for (final MapEntry(:key, :value) in value.entries) "$key": value
      else if (key != "variant" && key != "tool_name")
        key: value,
  };

  /// Grok sends an edit as its own tool's input, without a diff.
  @override
  List<String> permissionChanges({required Map<String, dynamic> toolCall}) => switch (toolCall["rawInput"]) {
    {"old_string": final String before, "new_string": final String after} && final Map<dynamic, dynamic> input => [
      ...approvalChangeLines(before: before, after: after, onlyChanged: false),
      if (input["replace_all"] == true) "replace_all: true",
    ],
    _ => const [],
  };
}
