import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart"
    show PullRequestLinkedWork, PullRequestLinkedWorkRepository, PullRequestTarget;

import "../../repositories/models/work_item.dart";
import "../../repositories/sesori_agent_repository.dart";
import "../../repositories/work_list_repository.dart";

/// The PR monitor's view of the work lists: a PR's merge waits for every
/// blocked item, on any member's list, that links the PR and still has an
/// open subtask. An item with no open subtask only waits for the PR, such as
/// one completed once it merges, so it holds nothing.
class BridgePullRequestLinkedWorkRepositoryImpl({
  required final WorkListRepository _work,
  required final SesoriAgentRepository _agents,
}) implements PullRequestLinkedWorkRepository {
  @override
  Future<List<PullRequestLinkedWork>> openWorkLinking({required PullRequestTarget target}) async {
    final link = WorkLinkTarget.pullRequest(repo: target.repositoryKey, number: target.number);
    final linkedWork = <PullRequestLinkedWork>[];
    for (final (:sessionId, :item) in await _work.blockedItems()) {
      if (!_holdsMerge(item: item, link: link)) continue;
      final owner = await _agents.agentForSession(sessionId: sessionId);
      if (owner == null) continue;
      linkedWork.add(
        PullRequestLinkedWork(itemId: item.id, itemName: item.name, ownerId: owner.id, ownerName: owner.name),
      );
    }
    return linkedWork;
  }

  static bool _holdsMerge({required WorkItem item, required WorkLinkTarget link}) => switch (item.state) {
    WorkItemBlocked(block: WorkBlock(until: WorkUnblockLinks(:final links))) =>
      links.any((each) => each.target == link) && item.subtasks.any((subtask) => subtask.completedAt == null),
    _ => false,
  };
}
