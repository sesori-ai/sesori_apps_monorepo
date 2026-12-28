import "../../../../repositories/models/sesori_agent.dart";
import "../../../../services/work_list_service.dart";

/// The work items that still wait on a withdrawn page or To-do, since a
/// withdrawal ends no wait, and what [reader] does about them; empty when none
/// does.
String withdrawnWaitersText({required List<WorkWaiter> waiters, required SesoriAgentRole reader}) {
  if (waiters.isEmpty) return "";
  return [
    " These work items still wait on it:",
    for (final (:owner, :item) in waiters)
      "- “${item.name}” (item id: ${item.id}) of ${owner.name} (agent id: ${owner.id})",
    switch (reader) {
      SesoriAgentRole.orchestrator =>
        "Tell each agent what replaced it with message_agent, and relink each item with block_work_item, or lift its "
            "block with unblock_work_item.",
      SesoriAgentRole.agent =>
        "Relink your own with block_work_item, or lift its block with unblock_work_item. Tell Sesori about the others "
            "with message_sesori.",
    },
  ].join("\n");
}
