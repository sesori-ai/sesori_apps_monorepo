import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "hermes_event_mapper.dart";

/// Takes back approvals that Hermes stopped waiting for on its own.
///
/// Hermes sends no `$/cancel_request`. When nobody answers an approval in time
/// (`approvals.timeout`, 300 s by default) it only fails the step it was for,
/// whose id differs from the approval's. When someone else answers, it closes the approval's own tool call (verified live and in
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

  /// What each step that has not ended would do, by session and step.
  final Map<(String sessionId, String toolCallId), _Work> _running = {};

  /// How the approvals that ended without an answer from here did, by the
  /// request id clients answer.
  final Map<String, PluginPermissionEnd> _ends = {};

  /// How the approval [requestId] ended without an answer from here, or null
  /// when it did not or Hermes left it open to doubt.
  PluginPermissionEnd? endOf({required String requestId}) => _ends[requestId];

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
        work: switch (toolCall["rawInput"]) {
          {"command": final String command} => (kind: _WorkKind.command, what: command.trim()),
          {"tool": "write_file" || "patch", "arguments": {"path": final String path}} => (
            kind: _WorkKind.edit,
            what: path,
          ),
          _ => null,
        },
      ));
    }
    super.handleServerRequest(request: request);
  }

  /// The step the approval [requestId] is for. Hermes gives an approval an id
  /// of its own, so the step is the one running with the same work. Two running
  /// steps with the same work cannot be told apart.
  @override
  String? permissionToolCallId({required String requestId}) {
    final acpId = pendingPermissionPayload(requestId: requestId)?.acpId;
    for (final asked in _asked.where((a) => a.requestId == acpId && a.work != null)) {
      final steps = [
        for (final MapEntry(key: (sessionId, toolCallId), value: work) in _running.entries)
          if (sessionId == asked.sessionId && work == asked.work) toolCallId,
      ];
      if (steps case [final step]) return step;
    }
    return super.permissionToolCallId(requestId: requestId);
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
          if (_workOf(update: update) case final work?) _running[step] = work;
        case "tool_call_update":
          if (update["status"] != "completed" && update["status"] != "failed") return;
          for (final closed in _asked.where((a) => a.sessionId == sessionId && a.toolCallId == toolCallId).toList()) {
            // At the end of a turn Hermes also closes what it stopped waiting
            // for earlier: then the step has ended already.
            final waits = _running.entries.any((entry) => entry.key.$1 == sessionId && entry.value == closed.work);
            _end(asked: closed, end: waits ? PluginPermissionEnd.answeredElsewhere : null);
          }
          final work = _running.remove(step);
          final end = HermesEventMapper.permissionEndOf(update: update);
          if (work == null || end == null) return;
          final same = _asked.where((a) => a.sessionId == sessionId && a.work == work).toList();
          // Two open approvals for the same work cannot be told apart.
          if (same.length == 1) _end(asked: same.single, end: end);
      }
    }
  }

  _Work? _workOf({required Map<String, dynamic> update}) {
    if (_eventMapper.shellCommandForToolUpdate(update: update) case final command?) {
      return (kind: _WorkKind.command, what: command);
    }
    return switch (update) {
      {"kind": "edit", "locations": [{"path": final String path}]} => (kind: _WorkKind.edit, what: path),
      _ => null,
    };
  }

  void _end({required _AskedApproval asked, required PluginPermissionEnd? end}) {
    _asked.remove(asked);
    // Withdraws nothing for an approval the user answered here.
    final withdrawn = withdrawWhere(matches: (payload) => payload.acpId == asked.requestId);
    if (end != null) _ends.addAll({for (final id in withdrawn) id: end});
  }
}

enum _WorkKind() {
  command,
  edit,
}

typedef _Work = ({_WorkKind kind, String what});

typedef _AskedApproval = ({Object requestId, String sessionId, String toolCallId, _Work? work});
