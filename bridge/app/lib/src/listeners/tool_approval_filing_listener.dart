import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriApprovalReplyTokenCommand;

import "../repositories/models/todo.dart";
import "../services/inbox_service.dart";
import "../services/tool_group_approval_service.dart";

/// Files the approval To-dos tool groups ask for. A listener because the
/// inbox is built after the tool groups it serves.
class ToolApprovalFilingListener({
  required final ToolGroupApprovalService _toolApprovals,
  required final InboxService _inbox,
}) {
  StreamSubscription<ToolApprovalTodoRequest>? _requests;
  bool _started = false;
  bool _disposed = false;

  /// Withdraws the tool group approvals an earlier bridge left open, whose
  /// requests went with it, then files new ones. Never throws.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      for (final todo in await _inbox.openApprovals()) {
        if (todo.kind case TodoApproval(approval: SesoriApprovalReplyTokenCommand())) {
          await _inbox.withdrawApproval(
            todoId: todo.id,
            reason: "The bridge restarted before you answered. The agent can ask again.",
          );
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Withdrawing the tool group approvals a restart left failed", error, stackTrace);
    }
    if (_disposed) return;
    _requests = _toolApprovals.todoRequests.listen((request) => unawaited(_file(request: request)));
  }

  Future<void> _file({required ToolApprovalTodoRequest request}) async {
    final Todo todo;
    try {
      todo = await _inbox.fileApproval(
        asker: request.asker,
        title: request.title,
        details: request.details,
        approval: request.approval,
      );
    } on Object catch (error, stackTrace) {
      Log.w("Filing a tool group's approval To-do failed", error, stackTrace);
      _toolApprovals.todoNotStored(request: request);
      return;
    }
    _toolApprovals.todoStored(request: request, todoId: todo.id);
    // The title names no secret, so the push can say it too.
    await _inbox.announceApproval(todo: todo, pushTitle: request.title);
  }

  Future<void> dispose() async {
    _disposed = true;
    await _requests?.cancel();
  }
}
