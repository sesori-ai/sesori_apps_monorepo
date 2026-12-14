import "dart:async";

import "../services/inbox_service.dart";
import "../services/tool_group_approval_service.dart";

/// Hands the user's answer to an approval To-do to the tool group waiting
/// on it.
class ToolApprovalSettlementListener({
  required final InboxService _inbox,
  required final ToolGroupApprovalService _toolApprovals,
}) {
  StreamSubscription<InboxApprovalSettled>? _settled;

  void start() {
    _settled ??= _inbox.settledApprovals.listen(
      (settled) => _toolApprovals.todoSettled(todoId: settled.todoId, approved: settled.approved),
    );
  }

  Future<void> dispose() async => await _settled?.cancel();
}
