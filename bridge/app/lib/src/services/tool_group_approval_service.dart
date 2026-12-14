import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginOperationException;
import "package:sesori_shared/sesori_shared.dart" show PermissionReply, SesoriInboxApproval;
import "package:sesori_tool_interface/sesori_tool_interface.dart"
    show
        SesoriToolApproval,
        SesoriToolApprovalAllowed,
        SesoriToolApprovalDropped,
        SesoriToolApprovalOutcome,
        SesoriToolApprovalShown,
        SesoriToolGroupId;

import "../repositories/agent_approval_repository.dart";
import "../repositories/models/agent_approval_change.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "permission_auto_approval_service.dart";

/// A tool group's approval for a Sesori agent, to file as an approval To-do
/// in [asker]'s profile. Report what became of it with
/// [ToolGroupApprovalService.todoStored] or [ToolGroupApprovalService.todoNotStored].
final class const ToolApprovalTodoRequest({
  required final SesoriAgent asker,
  required final String title,
  required final String details,
  required final SesoriInboxApproval approval,
});

/// The Allow requests Sesori tool groups make for their agents, shown as
/// agent approvals beside the tasks' and wake-ups'. Each request waits here
/// until the user answers it, or the bridge begins to stop.
///
/// Approve everything answers for the user: when it covers both the asking
/// session and the root session the request would show on, the change is
/// allowed with no card.
///
/// A reply token command a Sesori agent asks for is an approval To-do
/// instead, which Approve everything never answers: an agent's session is
/// always in it, and the command runs as the user. [todoRequests] hands it
/// to be filed, and [todoSettled] answers it.
class ToolGroupApprovalService({
  required final AgentApprovalRepository _approvals,
  required final SessionRepository _sessions,
  required final SesoriAgentRepository _agents,
  required final PermissionAutoApprovalService _autoApproval,
}) {
  /// The open requests by request id. In memory only, as every agent approval.
  final Map<String, Completer<SesoriToolApprovalOutcome>> _waiting = {};

  /// The approval To-dos being filed: whether each was stored, and its
  /// answer. Then those waiting for the user, by To-do id.
  final Map<ToolApprovalTodoRequest, ({Completer<bool> stored, Completer<SesoriToolApprovalOutcome> answer})> _filing =
      {};
  final Map<String, Completer<SesoriToolApprovalOutcome>> _waitingTodos = {};

  /// Not broadcast, so requests made before the filer listens wait for it.
  final StreamController<ToolApprovalTodoRequest> _todoRequests = StreamController();
  bool _closed = false;

  /// The approval To-dos to file.
  Stream<ToolApprovalTodoRequest> get todoRequests => _todoRequests.stream;

  /// Asks the user to allow [groupId]'s change for [sessionId]'s agent.
  Future<SesoriToolApproval> request({
    required SesoriToolGroupId groupId,
    required String sessionId,
    required String title,
    required String body,
  }) async {
    if (_closed) return const SesoriToolApprovalDropped();
    final String rootSessionId;
    try {
      rootSessionId = (await _sessions.resolveSessionFamily(
        sessionId: sessionId,
        operation: SessionOperation.requestToolApproval,
      )).rootSessionId;
    } on PluginOperationException catch (error, stackTrace) {
      Log.w("Dropped a ${groupId.value} approval for session $sessionId", error, stackTrace);
      return const SesoriToolApprovalDropped();
    }
    if (await _autoApproval.isYolo(sessionId: sessionId) && await _autoApproval.isYolo(sessionId: rootSessionId)) {
      return const SesoriToolApprovalAllowed();
    }
    // The bridge may have begun to stop during the reads.
    if (_closed) return const SesoriToolApprovalDropped();
    final completer = Completer<SesoriToolApprovalOutcome>();
    final requestId = _approvals.add(
      sessionId: sessionId,
      // A sub-agent's request shows on its root session, like plugin permissions.
      displaySessionId: rootSessionId == sessionId ? null : rootSessionId,
      change: ToolGroupAgentChange(title: title),
      description: body,
    );
    _waiting[requestId] = completer;
    Log.i("Session $sessionId asked for a ${groupId.value} approval ($requestId)");
    return SesoriToolApprovalShown(answer: completer.future);
  }

  /// Asks the user to let [groupId] run [command] for each PR reply: an
  /// approval To-do when [sessionId] is a Sesori agent's, the card [request]
  /// shows otherwise. [body] describes it for apps that don't know the To-do.
  Future<SesoriToolApproval> requestReplyToken({
    required SesoriToolGroupId groupId,
    required String sessionId,
    required String title,
    required String body,
    required String command,
  }) async {
    if (_closed) return const SesoriToolApprovalDropped();
    final asker = await _agents.agentForSession(sessionId: sessionId);
    if (asker == null) return await request(groupId: groupId, sessionId: sessionId, title: title, body: body);
    final sessionTitle = await _sessions.getSessionTitle(sessionId: sessionId);
    if (_closed) return const SesoriToolApprovalDropped();
    final todoRequest = ToolApprovalTodoRequest(
      asker: asker,
      title: title,
      details: body,
      approval: SesoriInboxApproval.replyTokenCommand(
        command: command,
        sessionId: sessionId,
        sessionTitle: sessionTitle,
      ),
    );
    final stored = Completer<bool>();
    final answer = Completer<SesoriToolApprovalOutcome>();
    _filing[todoRequest] = (stored: stored, answer: answer);
    _todoRequests.add(todoRequest);
    if (!await stored.future) return const SesoriToolApprovalDropped();
    Log.i("Session $sessionId asked for a ${groupId.value} approval To-do");
    return SesoriToolApprovalShown(answer: answer.future);
  }

  /// [request] is stored as the approval To-do [todoId]; its answer is
  /// awaited from now on, before the user can see it.
  void todoStored({required ToolApprovalTodoRequest request, required String todoId}) {
    final filing = _filing.remove(request);
    if (filing == null) return;
    _waitingTodos[todoId] = filing.answer;
    filing.stored.complete(true);
  }

  /// [request] could not be stored, which drops it.
  void todoNotStored({required ToolApprovalTodoRequest request}) => _filing.remove(request)?.stored.complete(false);

  /// The user answered the approval To-do [todoId]; nothing happens when no
  /// group waits on it.
  void todoSettled({required String todoId, required bool approved}) {
    _waitingTodos
        .remove(todoId)
        ?.complete(approved ? SesoriToolApprovalOutcome.allowed : SesoriToolApprovalOutcome.rejected);
  }

  /// Hands the user's [reply] to the group waiting on [requestId].
  void settle({required String requestId, required PermissionReply reply}) {
    _waiting
        .remove(requestId)
        ?.complete(
          reply == PermissionReply.reject ? SesoriToolApprovalOutcome.rejected : SesoriToolApprovalOutcome.allowed,
        );
  }

  /// Ends every open request unanswered, and answers later ones the same
  /// way, so nothing waiting on an approval holds up the bridge's stop.
  void dispose() {
    _closed = true;
    final waiting = [..._waiting.values, ..._waitingTodos.values];
    final filing = [..._filing.values];
    _waiting.clear();
    _filing.clear();
    _waitingTodos.clear();
    unawaited(_todoRequests.close());
    for (final completer in waiting) {
      completer.complete(SesoriToolApprovalOutcome.dropped);
    }
    for (final (:stored, answer: _) in filing) {
      stored.complete(false);
    }
  }
}
