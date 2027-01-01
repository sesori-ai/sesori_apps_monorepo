import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show approvalChangeLines;

/// Copilot's `ask_user` form tells the model "The user can also provide a
/// freeform answer" for every choice field, so the model leaves out an
/// "Other" choice. This lets each choice question take free text, which
/// Copilot accepts as the field's own value.
class CopilotApprovalRegistry({
  required AcpStdioClient client,
  required super.emit,
  required super.idGenerator,
  required super.activeSessionResolver,
}) extends AcpApprovalRegistry {
  this
    : super(
        respond: (id, result) => client.respondToServerRequest(id: id, result: result),
        respondError: (id, code, message) =>
            client.respondToServerRequestWithError(id: id, code: code, message: message),
      );

  @override
  String? elicitationCustomAnswerKey({required String choiceKey, required Set<String> propertyKeys}) => choiceKey;

  /// The title of each step that has not ended, by session and step id.
  final Map<(String sessionId, String toolCallId), String> _stepTitles = {};

  /// Notes the steps that approvals are about: Copilot 1.0.129 titles the step
  /// of an MCP tool `server-tool`, and its approval only `tool`.
  void followSessionUpdate({required Map<String, dynamic> params}) {
    if (params case {
      "sessionId": final String sessionId,
      "update": {"toolCallId": final String toolCallId} && final Map<dynamic, dynamic> update,
    }) {
      if (update["status"] case "completed" || "failed") {
        _stepTitles.remove((sessionId, toolCallId));
      } else if (update case {"sessionUpdate": "tool_call", "title": final String title}) {
        _stepTitles[(sessionId, toolCallId)] = title;
      }
    }
  }

  /// Adds the server's name to the approval of an MCP tool.
  @override
  void handleRequest(AcpServerRequest request) {
    if (request.params case {
      "toolCall":
          {"toolCallId": final String toolCallId, "title": final String tool, "kind": "other"} &&
          final Map<dynamic, dynamic> toolCall,
    }) {
      final step = _stepTitles[(resolveSessionId(request.params), toolCallId)];
      if (step != null && step.endsWith("-$tool")) {
        final server = step.substring(0, step.length - tool.length - 1);
        return super.handleRequest(
          AcpServerRequest(
            id: request.id,
            method: request.method,
            params: {
              ...request.params,
              "toolCall": {...toolCall, "title": "$server: $tool"},
            },
          ),
        );
      }
    }
    super.handleRequest(request);
  }

  /// Copilot sends an edit as a unified diff. That of a new file has no change
  /// to show.
  @override
  List<String> permissionChanges({required Map<String, dynamic> toolCall}) {
    final diff = switch (toolCall["rawInput"]) {
      {"diff": final String diff} when !diff.contains(RegExp(r"^--- a/dev/null$", multiLine: true)) => diff,
      _ => "",
    };
    return approvalChangeLines(
      changes: [
        for (final hunk in diff.split(RegExp("^@@.*\n", multiLine: true)).skip(1))
          (
            path: null,
            before: [
              for (final line in hunk.split("\n"))
                if (line.startsWith(RegExp("[ -]"))) "${line.substring(1)}\n",
            ].join(),
            after: [
              for (final line in hunk.split("\n"))
                if (line.startsWith(RegExp("[ +]"))) "${line.substring(1)}\n",
            ].join(),
          ),
      ],
      onlyChanged: true,
    );
  }
}
