import "../../../../services/work_list_service.dart";

/// What a tool result says when [WorkListService] refused a call, for every
/// tool group that edits a work list.
class const WorkListRefusalFormatter() {
  String format({required WorkListRefusal reason}) {
    return switch (reason) {
      WorkListRefusal.notSesori => "Only Sesori and its agents use these tools.",
      WorkListRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can use another member's work list.",
      WorkListRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      WorkListRefusal.unknownItem => "That work list has no item of that id. Find ids with list_work.",
      WorkListRefusal.unknownSubtask => "That item has no subtask of that id. Find ids with get_work_item.",
      WorkListRefusal.nameTooLong => "name is longer than ${WorkListService.maxNameLength} characters.",
      WorkListRefusal.summaryTooLong => "summary is longer than ${WorkListService.maxSummaryLength} characters.",
      WorkListRefusal.detailsTooLong => "details is longer than ${WorkListService.maxDetailsLength} characters.",
      WorkListRefusal.noteTooLong => "note is longer than ${WorkListService.maxNoteLength} characters.",
      WorkListRefusal.subtaskTooLong => "A subtask is longer than ${WorkListService.maxSubtaskLength} characters.",
      WorkListRefusal.reasonTooLong => "reason is longer than ${WorkListService.maxReasonLength} characters.",
      WorkListRefusal.noticeMarker =>
        "A name, subtask, reason or unblock note cannot contain [SESORI NOTICE], [FOR THE AGENT] or "
            "[END SESORI NOTICE]; reword it without them.",
      WorkListRefusal.unreadOutput =>
        "New output arrived since you last read this item; read it with get_work_item, then complete it.",
      WorkListRefusal.inboxResultMissing =>
        "Nothing was completed: an item about the user's answer needs a note, one line on what was done or which work "
            "item carries it on. The user reads it.",
      WorkListRefusal.inboxItemKept =>
        "That item is about the user's answer, so it can't be deleted. Settle it with complete_work_item and a "
            "one-line note.",
      WorkListRefusal.itemCompleted => "That item is completed; only an open or blocked item can be blocked.",
      WorkListRefusal.notBlocked => "That item is not blocked.",
      WorkListRefusal.unknownLinkedItem =>
        "waiting_on names a work item your profile does not have. Find ids with list_work.",
      WorkListRefusal.linkedItemCompleted =>
        "waiting_on names a work item that is already completed, so there is nothing to wait for; go ahead.",
      WorkListRefusal.timeNotInFuture => "waiting_on names a time that already passed.",
      WorkListRefusal.unknownLinkedTodo => "waiting_on names a To-do your profile does not have.",
      WorkListRefusal.unknownLinkedPage => "waiting_on names a question page your profile does not have.",
      WorkListRefusal.linkNotForAgent =>
        "An agent's item can wait only on a To-do or question page filed for that agent (for_agent). Sesori relays "
            "the answers to anything else, so block the item on Sesori instead: leave waiting_on out.",
      WorkListRefusal.linkedTodoDone =>
        "waiting_on names a To-do the user already did, so there is nothing to wait for; go ahead.",
      WorkListRefusal.linkedTodoCantDo =>
        "waiting_on names a To-do the user already rejected as can't do; it will not be done, so decide what "
            "happens instead.",
      WorkListRefusal.linkedTodoWithdrawn =>
        "waiting_on names a withdrawn To-do; link the To-do that replaced it, if any.",
      WorkListRefusal.linkedPageAnswered =>
        "waiting_on names a question page the user already answered, so there is nothing to wait for; act on "
            "its answers.",
      WorkListRefusal.linkedPageRejected =>
        "waiting_on names a question page the user already rejected; act on none of its questions and decide "
            "what happens instead.",
      WorkListRefusal.linkedPageWithdrawn =>
        "waiting_on names a withdrawn question page; link the page that replaced it, if any.",
      WorkListRefusal.pullRequestNotWatched =>
        "waiting_on names a PR no session of your profile watches, so nothing would see it settle; watch it with "
            "watch_pr first.",
      WorkListRefusal.linkedPullRequestApproved =>
        "waiting_on names only a PR whose current head is already approved, so there is nothing to wait for; go ahead. "
            "To hold that PR back for something else, name that in waiting_on too, such as a time.",
      WorkListRefusal.linkedPullRequestMerged =>
        "waiting_on names a PR that is already merged, so there is nothing to wait for; go ahead.",
      WorkListRefusal.linkedPullRequestClosed =>
        "waiting_on names a PR that was closed without merging; decide what happens instead.",
    };
  }
}
