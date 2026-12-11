import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart"
    show PullRequestLinkedWork, PullRequestLinkedWorkRepository, PullRequestTarget;

import "../../repositories/models/work_item.dart";
import "../../repositories/sesori_agent_repository.dart";
import "../../repositories/work_list_repository.dart";

/// The PR monitor's view of the work lists: a PR's merge waits for every
/// blocked item, on any member's list, that links the PR and still has an
/// open subtask. A link the PR's approval already resolved still counts: the
/// item stays blocked on something else. An item with no open subtask only
/// waits for the PR, such as one completed once it merges, so it holds
/// nothing.
class BridgePullRequestLinkedWorkRepositoryImpl({
  required final WorkListRepository _work,
  required final SesoriAgentRepository _agents,
}) implements PullRequestLinkedWorkRepository {
  @override
  Future<List<PullRequestLinkedWork>> openWorkLinking({required PullRequestTarget target}) async {
    final link = WorkLinkTarget.pullRequest(repo: target.repositoryKey, number: target.number);
    final linkedWork = <PullRequestLinkedWork>[];
    for (final (:sessionId, :item) in await _work.blockedItemsLinking(target: link)) {
      if (!item.subtasks.any((subtask) => subtask.completedAt == null)) continue;
      final owner = await _agents.agentForSession(sessionId: sessionId);
      if (owner == null) continue;
      linkedWork.add(
        PullRequestLinkedWork(itemId: item.id, itemName: item.name, ownerId: owner.id, ownerName: owner.name),
      );
    }
    return linkedWork;
  }
}
