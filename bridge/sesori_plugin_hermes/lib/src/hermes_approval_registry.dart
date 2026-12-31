import "package:acp_plugin/acp_plugin.dart";

import "hermes_event_mapper.dart";

/// Takes back approvals that Hermes stopped waiting for on its own.
///
/// Hermes sends no `$/cancel_request`. When nobody answers a command's
/// approval in time (`approvals.timeout`, 300 s by default) it only fails the
/// command's own step, whose id differs from the approval's. When someone
/// else answers, it closes the approval's own tool call (verified live and in
/// `acp_adapter/gateway_server.py` on `1.0.8` and `1.1.2`).
class HermesApprovalRegistry({
  required AcpStdioClient client,
  required super.emit,
  required super.idGenerator,
  required super.activeSessionResolver,
  required final HermesEventMapper _eventMapper,
}) extends AcpApprovalRegistry {
  this
    : super(
        respond: (id, result) => client.respondToServerRequest(id: id, result: result),
        respondError: (id, code, message) =>
            client.respondToServerRequestWithError(id: id, code: code, message: message),
      );

  final List<_AskedApproval> _asked = [];

  /// The commands of the steps that have not ended, by session and step.
  final Map<(String sessionId, String toolCallId), String> _commands = {};

  @override
  void handleServerRequest({required AcpServerRequest request}) {
    if (request.params case {
      "sessionId": final String sessionId,
      "toolCall": {"toolCallId": final String toolCallId} && final Map<Object?, Object?> toolCall,
    }) {
      _asked.add((
        requestId: request.id,
        sessionId: sessionId,
        toolCallId: toolCallId,
        command: switch (toolCall["rawInput"]) {
          {"command": final String command} => command.trim(),
          _ => null,
        },
      ));
    }
    super.handleServerRequest(request: request);
  }

  /// Follows the steps of a session, to notice an approval that ended.
  void followSessionUpdate({required Map<String, dynamic> params}) {
    if (params case {
      "sessionId": final String sessionId,
      "update": {"toolCallId": final String toolCallId} && final Map<String, dynamic> update,
    }) {
      final step = (sessionId, toolCallId);
      switch (update["sessionUpdate"]) {
        case "tool_call":
          if (_eventMapper.shellCommandForToolUpdate(update: update) case final command?) _commands[step] = command;
        case "tool_call_update":
          if (update["status"] != "completed" && update["status"] != "failed") return;
          final command = _commands.remove(step);
          _end(asked: _asked.where((asked) => asked.sessionId == sessionId && asked.toolCallId == toolCallId));
          if (command == null || !HermesEventMapper.isUnansweredApproval(update: update)) return;
          final same = _asked.where((asked) => asked.sessionId == sessionId && asked.command == command);
          // Two open approvals for the same command cannot be told apart.
          if (same.length == 1) _end(asked: same);
      }
    }
  }

  void _end({required Iterable<_AskedApproval> asked}) {
    for (final ended in asked.toList()) {
      _asked.remove(ended);
      // Does nothing for an approval the user answered here.
      withdrawServerRequest(requestId: ended.requestId);
    }
  }
}

typedef _AskedApproval = ({Object requestId, String sessionId, String toolCallId, String? command});
