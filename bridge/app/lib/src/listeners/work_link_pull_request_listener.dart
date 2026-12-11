import "dart:async";

import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart" show PullRequestSettled, PullRequestSettlement;

import "../repositories/models/work_item.dart";
import "../services/work_list_service.dart";

/// Resolves the work-item links that wait on each watched PR the PR monitor
/// sees approved at its head, merged or closed. A repeated event changes
/// nothing.
class WorkLinkPullRequestListener({
  required final Stream<PullRequestSettled> _settled,
  required final WorkListService _work,
}) {
  StreamSubscription<PullRequestSettled>? _subscription;

  void start() {
    if (_subscription != null) return;
    // resolveLinks never throws; it logs its own failures.
    _subscription = _settled.listen(
      (settled) => unawaited(
        _work.resolveLinks(
          target: WorkLinkTarget.pullRequest(repo: settled.target.repositoryKey, number: settled.target.number),
          outcome: switch (settled.outcome) {
            PullRequestSettlement.approved => WorkLinkOutcome.approved,
            PullRequestSettlement.merged => WorkLinkOutcome.merged,
            PullRequestSettlement.closed => WorkLinkOutcome.closed,
          },
          detail: null,
        ),
      ),
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}
