import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../services/inbox_service.dart";
import "../services/tool_group_approval_service.dart";

/// Files the approval To-dos tool groups ask for, and hands each answer back
/// to the group waiting on it. One listener for both directions of a single
/// handoff, which exists because the inbox is built after the tool groups it
/// serves.
class ToolApprovalTodoListener({
  required final ToolGroupApprovalService _toolApprovals,
  required final InboxService _inbox,
}) {
  StreamSubscription<ToolApprovalTodoRequest>? _requests;
  StreamSubscription<InboxApprovalSettled>? _settled;

  void start() {
    if (_requests != null) return;
    _requests = _toolApprovals.todoRequests.listen((request) => unawaited(_file(request: request)));
    _settled = _inbox.settledApprovals.listen(
      (settled) => _toolApprovals.todoSettled(todoId: settled.todoId, approved: settled.approved),
    );
  }

  Future<void> _file({required ToolApprovalTodoRequest request}) async {
    String? todoId;
    try {
      todoId = (await _inbox.fileApproval(
        asker: request.asker,
        title: request.title,
        details: request.details,
        approval: request.approval,
      )).id;
    } on Object catch (error, stackTrace) {
      Log.w("Filing a tool group's approval To-do failed", error, stackTrace);
    }
    // Already completed when the bridge began to stop meanwhile.
    if (!request.filed.isCompleted) request.filed.complete(todoId);
  }

  Future<void> dispose() async {
    await _requests?.cancel();
    await _settled?.cancel();
  }
}
