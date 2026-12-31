import "dart:async";

import "package:clock/clock.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart"
    show PullRequestTarget, PullRequestWatchService, PullRequestWatchState;

import "../repositories/mappers/work_item_mapper.dart";
import "../repositories/models/question_page.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/todo.dart";
import "../repositories/models/work_item.dart";
import "../repositories/question_page_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/todo_repository.dart";
import "../repositories/work_list_repository.dart";
import "session_notice_service.dart";
import "work_link_text_builder.dart";

/// Why [WorkListService] refused a call.
enum WorkListRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may work on another member's list.
  orchestratorOnly,

  /// The caller's profile has no agent of that id.
  unknownAgent,

  /// The list has no item of that id.
  unknownItem,

  /// The item has no subtask of that id.
  unknownSubtask,
  nameTooLong,
  summaryTooLong,
  detailsTooLong,
  noteTooLong,
  subtaskTooLong,
  reasonTooLong,

  /// A name, subtask, block reason or unblock note holds a marker that frames
  /// a notice, which could hide part of the notice that names it from the
  /// user.
  noticeMarker,

  /// Only an open or blocked item can be blocked.
  itemCompleted,

  /// Only a blocked item can be unblocked.
  notBlocked,

  /// A duty added output to the item since it was last read in full, so it
  /// cannot be completed before that is read.
  unreadOutput,

  /// A link names a work item the profile does not have.
  unknownLinkedItem,

  /// A link names a work item that already completed, so the wait would never
  /// end.
  linkedItemCompleted,

  /// A link names a time that already passed.
  timeNotInFuture,

  /// A link names a To-do the profile does not have.
  unknownLinkedTodo,

  /// A link names a question page the profile does not have.
  unknownLinkedPage,

  /// An agent's item links a To-do or page not filed for that agent.
  linkNotForAgent,

  /// A link names a To-do or page that already settled, so the wait would
  /// never end; each says how it settled.
  linkedTodoDone,
  linkedTodoCantDo,
  linkedTodoWithdrawn,
  linkedPageAnswered,
  linkedPageRejected,
  linkedPageWithdrawn,

  /// A link names a PR no session of the profile watches, so nothing would
  /// see it settle.
  pullRequestNotWatched,

  /// A link names a PR that already settled, so the wait would never end;
  /// each says how it settled.
  linkedPullRequestApproved,
  linkedPullRequestMerged,
  linkedPullRequestClosed,

  /// An item about the user's answer is completed with a note, which the user
  /// reads.
  inboxResultMissing,

  /// An item about the user's answer is completed, never deleted.
  inboxItemKept,
}

/// A link a block asks for, before it is checked and titled.
sealed class const WorkLinkRequest();

/// The item [itemId] on the list of the member [agentId], or on the blocked
/// item's own list when that is null.
final class const WorkLinkRequestWorkItem({required final String? agentId, required final String itemId})
    extends WorkLinkRequest;

final class const WorkLinkRequestTodo({required final String todoId}) extends WorkLinkRequest;

final class const WorkLinkRequestQuestionPage({required final String pageId}) extends WorkLinkRequest;

final class const WorkLinkRequestTime({required final DateTime at}) extends WorkLinkRequest;

final class const WorkLinkRequestPullRequest({required final PullRequestTarget target}) extends WorkLinkRequest;

/// An item on [owner]'s list that waits on something.
typedef WorkWaiter = ({SesoriAgent owner, WorkItem item});

/// An edited item and how its owner's notice tells it; a null change is none.
typedef _WorkEdit = ({WorkItem item, String? change});

class const WorkListRefusedException({required final WorkListRefusal reason}) implements Exception {
  @override
  String toString() => "WorkListRefusedException: ${reason.name}";
}

/// The work lists of each profile's orchestrator and agents: the `work` tool
/// group, `GET /agents/:id/work`, and the items duties add.
///
/// A member works on its own list; the orchestrator also works on its agents'
/// lists. Each of its changes to an agent's list is stored for the agent and
/// told to it in a notice that steers into its running turn where the harness
/// can, or arrives after the turn. A notice carries every change the member
/// has not been told about and forgets them only after the send, so telling
/// is at least once. A paused agent is told nothing until it is resumed, and
/// then hears every change made while it was paused in one notice, with the
/// items its duties added meanwhile. What a duty added while its owner's
/// harness refused notices waits and is told the same way.
///
/// An item can be blocked until links resolve: work items, To-dos, question
/// pages, watched PRs and times. The events that resolve them come through [resolveLinks]
/// and [resolveDueTimes]. When a wait ends, or a link ends in a refusal, the
/// item's owner is told, the orchestrator included.
class WorkListService({
  required final SesoriAgentRepository _agents,
  required final WorkListRepository _work,
  required final QuestionPageRepository _pages,
  required final TodoRepository _todos,
  required final PullRequestWatchService _pullRequests,
  required final SessionNoticeService _notices,
  required final Clock _clock,
}) {
  /// The changes a delivery built its notice of and has not finished sending,
  /// each with the session told. Another delivery there leaves them to it.
  final Set<({String sessionId, String changeId})> _telling = {};

  final StreamController<String> _inboxSettlements = StreamController.broadcast();

  static const int maxNameLength = 200;
  static const int maxSummaryLength = 2000;
  static const int maxDetailsLength = 16000;
  static const int maxNoteLength = 4000;
  static const int maxSubtaskLength = 500;
  static const int maxReasonLength = 500;

  static const WorkLinkTextBuilder _linkText = WorkLinkTextBuilder();

  /// The orchestrator or agent whose list gained, lost or changed an item or
  /// subtask, by any path: an edit, a duty, a carry-over or a wait ending.
  /// Once per stored write, so a burst repeats the member.
  Stream<String> get listChanges => _work.changedSessions
      .asyncMap((sessionId) => _agents.agentForSession(sessionId: sessionId))
      .whereType<SesoriAgent>()
      .map((member) => member.id);

  /// The profile of each question page or To-do whose owner settled it by
  /// completing its item, once that is stored.
  Stream<String> get inboxSettlements => _inboxSettlements.stream;

  /// The list of [agentId], or of the caller when null: its open items, and
  /// its completed ones too when [includeCompleted].
  Future<({SesoriAgent owner, List<WorkItem> items})> listWork({
    required SesoriToolCaller caller,
    required String? agentId,
    required bool includeCompleted,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    return (
      owner: target.owner,
      items: [
        for (final item in _ordered(items: await _work.itemsOf(sessionId: target.owner.sessionId)))
          if (includeCompleted || !item.isCompleted) item,
      ],
    );
  }

  /// The item [itemId] of [agentId]'s list, or of the caller's when null,
  /// with the settled question pages its block waits on, so their answers
  /// can be shown: only those of the owner's profile, as for the relay. Also
  /// the page or To-do the item is about, read now.
  Future<({SesoriAgent owner, WorkItem item, List<QuestionPage> settledPages, QuestionPage? page, Todo? todo})>
  getItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final item = await _work.transaction(
      action: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        // Only the owner's own read counts: Sesori looking at an agent's item
        // does not show the agent the output.
        if (target.owner.id != target.editor.id || !current.hasUnreadOutput) return current;
        // A read, not an edit: the item keeps its updatedAt.
        final read = current.copyWith(lastReadAt: _now());
        await _work.put(sessionId: target.owner.sessionId, item: read);
        return read;
      },
    );
    final inboxItemId = item.inboxItemId;
    final page = inboxItemId == null ? null : await _pages.find(id: inboxItemId);
    final todo = inboxItemId == null ? null : await _todos.find(id: inboxItemId);
    return (
      owner: target.owner,
      item: item,
      page: page?.profileId == target.owner.profileId ? page : null,
      todo: todo?.profileId == target.owner.profileId ? todo : null,
      settledPages: [
        for (final link in item.waitedOn)
          if (link case WorkLinkQuestionPage(:final pageId, resolution: _?))
            if (await _pages.find(id: pageId) case final page? when page.profileId == target.owner.profileId) page,
      ],
    );
  }

  Future<({SesoriAgent owner, WorkItem item})> addItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required WorkItemDraft draft,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final item = await _edit(
      target: target,
      edit: () async {
        final item = await add(owner: target.owner, draft: draft);
        return (item: item, change: "added “${item.name}”");
      },
    );
    return (owner: target.owner, item: item);
  }

  /// Copies [items] of the merged agent [from] onto [into]'s list, blocked
  /// items with their waits, and points every wait on one of them, the
  /// copies' own included, at its copy, all in one transaction. Returns the
  /// items refused, such as one whose text no longer fits.
  Future<List<WorkItem>> carryOver({
    required SesoriAgent from,
    required SesoriAgent into,
    required List<WorkItem> items,
  }) async {
    final refused = <WorkItem>[];
    final told = await _work.transaction(
      action: () async {
        final copies = <String, WorkItem>{};
        for (final item in items) {
          try {
            final draft = WorkItemDraft(
              name: item.name,
              summary: item.summary,
              details: item.details,
              subtasks: [
                for (final subtask in item.subtasks)
                  if (subtask.completedAt == null) subtask.text,
              ],
              dutyId: item.dutyId,
              inboxItemId: item.inboxItemId,
            );
            copies[item.id] = await add(owner: into, draft: draft);
          } on WorkListRefusedException catch (error) {
            Log.w("Could not carry item ${item.id} of agent ${from.id} into ${into.id}: ${error.reason.name}");
            refused.add(item);
          }
        }
        WorkLink moved(WorkLink link) => switch (link) {
          WorkLinkWorkItem(:final agentId, :final itemId, :final itemName, :final resolution) when agentId == from.id =>
            switch (copies[itemId]) {
              WorkItem(:final id) => WorkLinkWorkItem(
                agentId: into.id,
                itemId: id,
                itemName: itemName,
                resolution: resolution,
              ),
              null => link,
            },
          WorkLinkPullRequest() ||
          WorkLinkWorkItem() ||
          WorkLinkTodo() ||
          WorkLinkQuestionPage() ||
          WorkLinkTime() => link,
        };
        for (final item in items) {
          final copy = copies[item.id];
          if (copy == null) continue;
          var text = "added “${copy.name}”";
          if (item.state case WorkItemBlocked(:final block)) {
            final kept = _movedBlock(block: block, moved: moved);
            await _save(
              owner: into,
              item: copy.copyWith(state: WorkItemState.blocked(block: kept)),
            );
            text = "$text, blocked: ${kept.reason}";
          }
          await _work.addChange(
            sessionId: into.sessionId,
            itemId: copy.id,
            itemName: copy.name,
            text: text,
            waitEnded: false,
            now: _now(),
          );
        }
        // Every other wait on a carried item, across profiles as resolving
        // matches; the copies already point at each other, and the retired
        // source's own rows stay as they were.
        await _moveWaits(moved: moved, exceptSessionId: from.sessionId);
        return copies.isNotEmpty;
      },
    );
    if (told) unawaited(_deliver(agent: into));
    return refused;
  }

  /// Adds [draft] to [owner]'s list without telling anyone, as a duty that
  /// tells its owner itself does.
  Future<WorkItem> add({required SesoriAgent owner, required WorkItemDraft draft}) {
    return _work.add(
      sessionId: owner.sessionId,
      draft: WorkItemDraft(
        name: _name(text: draft.name),
        summary: _optional(text: draft.summary, max: maxSummaryLength, refusal: WorkListRefusal.summaryTooLong),
        details: _optional(text: draft.details, max: maxDetailsLength, refusal: WorkListRefusal.detailsTooLong),
        subtasks: [for (final text in draft.subtasks) _subtaskText(text: text)],
        dutyId: draft.dutyId,
        inboxItemId: draft.inboxItemId,
      ),
      now: _now(),
    );
  }

  /// Adds the item about the question page or To-do [inboxItemId], which the
  /// user acted on, to the list of its owner without telling anyone: the agent
  /// [forAgentId] it was filed for while that works in [profileId], otherwise
  /// the profile's orchestrator. Returns the item, the one already there when
  /// it has an unfinished one, or null while nobody can own it. Runs in the
  /// caller's transaction, and shortens [name] rather than refuse it.
  Future<WorkItem?> addInboxItem({
    required String inboxItemId,
    required String profileId,
    required String? forAgentId,
    required String name,
  }) async {
    if ((await openInboxItems())[inboxItemId] case (owner: _, :final item)?) return item;
    final agent = forAgentId == null ? null : await _agents.agentById(agentId: forAgentId);
    final owner = agent?.profileId == profileId ? agent : await _agents.orchestratorOf(profileId: profileId);
    if (owner == null) return null;
    final line = name.replaceAll(RegExp(r"\s+"), " ").trim();
    final unframed = containsSessionNoticeMarker(text: line) ? line.replaceAll("[", "(").replaceAll("]", ")") : line;
    return await add(
      owner: owner,
      draft: WorkItemDraft(
        name: unframed.length <= maxNameLength ? unframed : "${unframed.substring(0, maxNameLength - 1)}…",
        summary: null,
        details: null,
        subtasks: const [],
        dutyId: null,
        inboxItemId: inboxItemId,
      ),
    );
  }

  /// Completes the unfinished item about [inboxItemId], if there is one, with
  /// [note], as its page or To-do needs its owner no more. An owner other than
  /// [editor], the member that ended it, hears so; without one nobody does.
  /// Runs in the caller's transaction; returns the members to [tell] once it
  /// commits.
  Future<List<SesoriAgent>> completeInboxItem({
    required String inboxItemId,
    required String note,
    required SesoriAgent? editor,
  }) async {
    if ((await openInboxItems())[inboxItemId] case (:final owner, :final item)?) {
      final (item: completed, :waiters) = await _complete(owner: owner, item: item, note: note);
      if (editor == null || editor.id == owner.id) return waiters;
      await _work.addChange(
        sessionId: owner.sessionId,
        itemId: item.id,
        itemName: item.name,
        text: "completed “${completed.name}”: $note",
        waitEnded: false,
        now: _now(),
      );
      return [...waiters, owner];
    }
    return const [];
  }

  /// Starts telling each of [members] the changes to its list.
  void tell({required List<SesoriAgent> members}) => _deliverAll(owners: members);

  /// Every unfinished item about a question page or To-do the user acted on,
  /// with its owner, by the id of that page or To-do.
  Future<Map<String, ({SesoriAgent owner, WorkItem item})>> openInboxItems() async => {
    for (final (:sessionId, :item) in await _work.openInboxItems())
      if ((item.inboxItemId, await _agents.agentForSession(sessionId: sessionId)) case (final id?, final owner?))
        id: (owner: owner, item: item),
  };

  /// Moves the unfinished items about the user's answers from the list of
  /// [from], which is leaving the profile, to that profile's orchestrator,
  /// with the waits on them. Without one they go, which ends those waits, and
  /// the inbox adds them again once there is one. Runs in the caller's
  /// transaction; returns the items the orchestrator has now, and the members
  /// to tell once it commits.
  Future<({List<WorkItem> handed, List<SesoriAgent> toTell})> handInboxItemsToOrchestrator({
    required SesoriAgent from,
  }) async {
    final orchestrator = await _agents.orchestratorOf(profileId: from.profileId);
    final handed = <WorkItem>[];
    final toTell = <SesoriAgent>[];
    for (final item in await openItemsOf(member: from)) {
      if (item.inboxItemId == null) continue;
      await _work.delete(sessionId: from.sessionId, itemId: item.id);
      if (orchestrator == null) {
        toTell.addAll(
          await _resolveLinks(
            target: WorkLinkTarget.workItem(agentId: from.id, itemId: item.id),
            outcome: WorkLinkOutcome.deleted,
            detail: null,
          ),
        );
        continue;
      }
      await _save(owner: orchestrator, item: item);
      await _moveWaits(
        moved: (link) => switch (link) {
          WorkLinkWorkItem(:final agentId, :final itemId, :final itemName, :final resolution)
              when agentId == from.id && itemId == item.id =>
            WorkLinkWorkItem(agentId: orchestrator.id, itemId: itemId, itemName: itemName, resolution: resolution),
          WorkLinkPullRequest() ||
          WorkLinkWorkItem() ||
          WorkLinkTodo() ||
          WorkLinkQuestionPage() ||
          WorkLinkTime() => link,
        },
        exceptSessionId: null,
      );
      await _work.addChange(
        sessionId: orchestrator.sessionId,
        itemId: item.id,
        itemName: item.name,
        text: "took over “${item.name}” from ${from.name}",
        waitEnded: false,
        now: _now(),
      );
      handed.add(item);
      toTell.add(orchestrator);
    }
    return (handed: handed, toTell: toTell);
  }

  static WorkBlock _movedBlock({required WorkBlock block, required WorkLink Function(WorkLink link) moved}) =>
      switch (block.until) {
        WorkUnblockLinks(:final links) => block.copyWith(until: WorkUnblock.links(links: links.map(moved).toList())),
        WorkUnblockSesoriDecides() => block,
      };

  /// Applies [moved] to every wait of every blocked item, in every profile,
  /// but for the list of [exceptSessionId].
  Future<void> _moveWaits({
    required WorkLink Function(WorkLink link) moved,
    required String? exceptSessionId,
  }) async {
    for (final blocked in await _work.blockedItems()) {
      if (blocked.sessionId == exceptSessionId) continue;
      if (blocked.item.state case WorkItemBlocked(:final block)) {
        final kept = _movedBlock(block: block, moved: moved);
        if (kept == block) continue;
        await _work.put(
          sessionId: blocked.sessionId,
          item: blocked.item.copyWith(state: WorkItemState.blocked(block: kept)),
        );
      }
    }
  }

  /// The item the duty [dutyId] added to [owner]'s list that is not
  /// completed yet, blocked or not; null when there is none.
  Future<WorkItem?> openDutyItem({required SesoriAgent owner, required String dutyId}) async => [
    for (final item in await _work.itemsOf(sessionId: owner.sessionId))
      if (item.dutyId == dutyId && !item.isCompleted) item,
  ].lastOrNull;

  /// Whether the item [itemId] is still on [owner]'s list and not completed.
  /// A completed item never opens again.
  Future<bool> isUnfinished({required SesoriAgent owner, required String itemId}) async =>
      switch (await _work.item(sessionId: owner.sessionId, itemId: itemId)) {
        final item? => !item.isCompleted,
        null => false,
      };

  /// Gives [item] of [owner]'s list [details] without telling anyone, as a
  /// duty that tells its owner itself does.
  Future<WorkItem> replaceDutyDetails({required SesoriAgent owner, required WorkItem item, required String details}) =>
      _save(
        owner: owner,
        item: item.copyWith(
          details: _optional(text: details, max: maxDetailsLength, refusal: WorkListRefusal.detailsTooLong),
          outputAddedAt: _now(),
        ),
      );

  /// Stores [text], what a duty did to [item] on the list of [agent], which
  /// was not told because it is paused or its harness refused the notice; its
  /// next notice of changes says so with Sesori's. Stores nothing when the
  /// item was completed or deleted meanwhile, or the same already waits, as
  /// when a script duty keeps adding output to one item.
  Future<void> holdDutyChange({required SesoriAgent agent, required WorkItem item, required String text}) {
    return _work.transaction(
      action: () async {
        if (!await isUnfinished(owner: agent, itemId: item.id)) return;
        final waiting = await _work.changesOf(sessionId: agent.sessionId);
        if (waiting.any((change) => change.itemId == item.id && change.text == text)) return;
        await _work.addChange(
          sessionId: agent.sessionId,
          itemId: item.id,
          itemName: item.name,
          text: text,
          waitEnded: false,
          now: _now(),
        );
      },
    );
  }

  /// Forgets what still waits to be told about [item], which a duty added and
  /// which is being completed or deleted: the duty's work needs no notice any
  /// more. Runs in the caller's transaction.
  Future<void> _forgetDutyChanges({required SesoriAgent owner, required WorkItem item}) async {
    if (item.dutyId == null) return;
    await _work.removeChanges(
      sessionId: owner.sessionId,
      changes: [
        for (final change in await _work.changesOf(sessionId: owner.sessionId))
          if (change.itemId == item.id) change,
      ],
    );
  }

  /// Replaces the fields given; a null one keeps its value.
  Future<({SesoriAgent owner, WorkItem item})> updateItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String? name,
    required String? summary,
    required String? details,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final newName = name == null ? null : _name(text: name);
    final newSummary = _optional(text: summary, max: maxSummaryLength, refusal: WorkListRefusal.summaryTooLong);
    final newDetails = _optional(text: details, max: maxDetailsLength, refusal: WorkListRefusal.detailsTooLong);
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        final item = await _save(
          owner: target.owner,
          item: current.copyWith(
            name: newName ?? current.name,
            summary: newSummary ?? current.summary,
            details: newDetails ?? current.details,
          ),
        );
        return (item: item, change: "updated “${item.name}”");
      },
    );
    return (owner: target.owner, item: item);
  }

  /// Completes the items [itemIds], all or none, with an optional [note] on
  /// the outcome. An item already completed keeps its first completion. An
  /// item about the user's answer on a question page or To-do needs the note,
  /// and settles that page or To-do with it in the same transaction. A page
  /// answered in part ends as answered, with the waits on it. One the user only
  /// sent back to refine is withdrawn, which ends no wait, so the result names
  /// the items still waiting on it.
  Future<({SesoriAgent owner, List<WorkItem> items, List<WorkWaiter> stillWaiting})> completeItems({
    required SesoriToolCaller caller,
    required String? agentId,
    required List<String> itemIds,
    required String? note,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final checkedNote = _optional(text: note, max: maxNoteLength, refusal: WorkListRefusal.noteTooLong);
    final waiters = <SesoriAgent>[];
    final settledInbox = <String>[];
    Future<_WorkEdit> complete({required String itemId}) async {
      final current = await _item(owner: target.owner, itemId: itemId);
      if (current.isCompleted) return (item: current, change: null);
      if (current.inboxItemId case final inboxItemId?) {
        if (checkedNote == null) throw const WorkListRefusedException(reason: WorkListRefusal.inboxResultMissing);
        // Its id is one of either, so the other finds nothing.
        final page = await _pages.settleHandedOver(id: inboxItemId, result: checkedNote);
        if (page?.state is QuestionPageAnswered) {
          waiters.addAll(
            await _resolveLinks(
              target: WorkLinkTarget.questionPage(pageId: inboxItemId),
              outcome: WorkLinkOutcome.answered,
              detail: null,
            ),
          );
        }
        await _todos.settleHandedOver(id: inboxItemId, result: checkedNote);
        settledInbox.add(inboxItemId);
      }
      // Sesori completing an agent's item decides for it, read or not.
      if (current.hasUnreadOutput && target.owner.id == target.editor.id) {
        throw const WorkListRefusedException(reason: WorkListRefusal.unreadOutput);
      }
      final (:item, waiters: unblocked) = await _complete(owner: target.owner, item: current, note: checkedNote);
      waiters.addAll(unblocked);
      return (item: item, change: "completed “${item.name}”");
    }

    final items = await _editAll(
      target: target,
      edit: () async => [for (final itemId in itemIds) await complete(itemId: itemId)],
    );
    if (settledInbox.isNotEmpty) _inboxSettlements.add(target.owner.profileId);
    _deliverAll(owners: waiters);
    return (
      owner: target.owner,
      items: items,
      stillWaiting: [
        for (final id in settledInbox)
          for (final waitedOn in [WorkLinkTarget.questionPage(pageId: id), WorkLinkTarget.todo(todoId: id)])
            ...await waitersOf(profileId: target.owner.profileId, target: waitedOn),
      ],
    );
  }

  /// Completes [item] of [owner]'s list and ends the waits on it, in the
  /// caller's transaction, so a wait never outlives what it waits on. Returns
  /// the owners of those waits, to tell once it commits.
  Future<({WorkItem item, List<SesoriAgent> waiters})> _complete({
    required SesoriAgent owner,
    required WorkItem item,
    required String? note,
  }) async {
    final completed = await _save(
      owner: owner,
      item: item.copyWith(
        state: WorkItemState.completed(
          completion: WorkCompletion(completedAt: _now(), note: note),
        ),
      ),
    );
    await _forgetDutyChanges(owner: owner, item: completed);
    return (
      item: completed,
      waiters: await _resolveLinks(
        target: WorkLinkTarget.workItem(agentId: owner.id, itemId: item.id),
        outcome: WorkLinkOutcome.completed,
        detail: null,
      ),
    );
  }

  /// Removes the item; returns it as it was.
  Future<({SesoriAgent owner, WorkItem item})> deleteItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final waiters = <SesoriAgent>[];
    final item = await _edit(
      target: target,
      edit: () async {
        final item = await _item(owner: target.owner, itemId: itemId);
        if (item.inboxItemId != null && !item.isCompleted) {
          throw const WorkListRefusedException(reason: WorkListRefusal.inboxItemKept);
        }
        await _work.delete(sessionId: target.owner.sessionId, itemId: item.id);
        await _forgetDutyChanges(owner: target.owner, item: item);
        waiters.addAll(
          await _resolveLinks(
            target: WorkLinkTarget.workItem(agentId: target.owner.id, itemId: item.id),
            outcome: WorkLinkOutcome.deleted,
            detail: null,
          ),
        );
        return (item: item, change: "removed “${item.name}”");
      },
    );
    _deliverAll(owners: waiters);
    return (owner: target.owner, item: item);
  }

  /// Blocks the item until every link of [waitingOn] resolved, or until
  /// Sesori lifts it by hand when there is none. Re-blocking replaces the
  /// block. The links are checked in the same transaction that stores them.
  Future<({SesoriAgent owner, WorkItem item})> blockItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String reason,
    required List<WorkLinkRequest> waitingOn,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final checkedReason = _noticeText(text: reason, max: maxReasonLength, tooLong: WorkListRefusal.reasonTooLong);
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        if (current.isCompleted) throw const WorkListRefusedException(reason: WorkListRefusal.itemCompleted);
        final now = _now();
        final links = [for (final request in waitingOn) await _link(owner: target.owner, request: request, now: now)];
        // An approved PR can't be the only wait, but beside another one it still holds that PR back.
        if (links.isNotEmpty && links.every((link) => link.resolution != null)) {
          throw const WorkListRefusedException(reason: WorkListRefusal.linkedPullRequestApproved);
        }
        final item = await _save(
          owner: target.owner,
          item: current.copyWith(
            state: WorkItemState.blocked(
              block: WorkBlock(
                reason: checkedReason,
                blockedAt: now,
                until: links.isEmpty ? const WorkUnblock.sesoriDecides() : WorkUnblock.links(links: links),
              ),
            ),
          ),
        );
        return (item: item, change: "blocked “${item.name}”: $checkedReason");
      },
    );
    return (owner: target.owner, item: item);
  }

  /// Lifts the item's block by hand, with an optional [note] on why.
  Future<({SesoriAgent owner, WorkItem item})> unblockItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String? note,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final trimmed = note?.trim();
    final checkedNote = trimmed == null || trimmed.isEmpty
        ? null
        : _noticeText(text: trimmed, max: maxNoteLength, tooLong: WorkListRefusal.noteTooLong);
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        if (current.state is! WorkItemBlocked) throw const WorkListRefusedException(reason: WorkListRefusal.notBlocked);
        final item = await _save(
          owner: target.owner,
          item: current.copyWith(state: WorkItemState.open(waitedOn: current.links)),
        );
        return (item: item, change: ["unblocked “${item.name}”", ?checkedNote].join(": "));
      },
    );
    return (owner: target.owner, item: item);
  }

  /// Resolves every unresolved link, on any member's list, that waits on
  /// [target] as [outcome], and tells each owner whose item it unblocks, or
  /// keeps blocked on a refusal. A target's ids are unique, so a wait still
  /// resolves after either side moved to another profile. A repeated event
  /// changes nothing. Never throws: the event that resolves it already
  /// happened.
  Future<void> resolveLinks({
    required WorkLinkTarget target,
    required WorkLinkOutcome outcome,
    required String? detail,
  }) async {
    try {
      _deliverAll(
        owners: await _work.transaction(
          action: () => _resolveLinks(target: target, outcome: outcome, detail: detail),
        ),
      );
    } on Object catch (error, stackTrace) {
      Log.w("Could not resolve the work-item links to $target as ${outcome.name}", error, stackTrace);
    }
  }

  /// Resolves every time link whose time came as reached, for the timer
  /// pass.
  Future<void> resolveDueTimes() async {
    final now = _now();
    final resolution = WorkLinkResolution(outcome: WorkLinkOutcome.reached, resolvedAt: now, detail: null);
    _deliverAll(
      owners: await _work.transaction(
        action: () => _resolve(
          resolve: (link) => link is WorkLinkTime && !link.at.isAfter(now) ? resolution : null,
        ),
      ),
    );
  }

  /// The items on the lists of [profileId]'s members still waiting on
  /// [target], with their owners. A waiter that moved to another profile is
  /// that profile's to see.
  Future<List<WorkWaiter>> waitersOf({required String profileId, required WorkLinkTarget target}) async {
    final waiters = <WorkWaiter>[];
    for (final blocked in await _work.blockedItemsLinking(target: target)) {
      if (!blocked.item.links.any((link) => link.resolution == null && link.target == target)) continue;
      final owner = await _agents.agentForSession(sessionId: blocked.sessionId);
      if (owner != null && owner.profileId == profileId) waiters.add((owner: owner, item: blocked.item));
    }
    return waiters;
  }

  /// Every target some blocked item still waits on, such as a page a restart
  /// cut off before its settle resolved the waits.
  Future<Set<WorkLinkTarget>> waitedOn() async => {
    for (final blocked in await _work.blockedItems())
      for (final link in blocked.item.links)
        if (link.resolution == null) ?link.target,
  };

  /// Adds an open subtask at the end of the item's subtasks.
  Future<({SesoriAgent owner, WorkItem item, WorkSubtask subtask})> addSubtask({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String text,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final subtask = _work.newSubtask(text: _subtaskText(text: text));
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        final item = await _save(
          owner: target.owner,
          item: current.copyWith(subtasks: [...current.subtasks, subtask]),
        );
        return (item: item, change: "added subtask “${subtask.text}” to “${item.name}”");
      },
    );
    return (owner: target.owner, item: item, subtask: subtask);
  }

  Future<({SesoriAgent owner, WorkItem item})> updateSubtask({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String subtaskId,
    required String text,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final newText = _subtaskText(text: text);
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        final item = await _save(
          owner: target.owner,
          item: _changeSubtask(
            item: current,
            subtaskId: subtaskId,
            change: (subtask) => subtask.copyWith(text: newText),
          ),
        );
        return (item: item, change: "updated subtask “$newText” of “${item.name}”");
      },
    );
    return (owner: target.owner, item: item);
  }

  /// Completes the subtask; one already completed keeps its first
  /// completion.
  Future<({SesoriAgent owner, WorkItem item})> completeSubtask({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String subtaskId,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        final subtask = _subtask(item: current, subtaskId: subtaskId);
        if (subtask.completedAt != null) return (item: current, change: null);
        final now = _now();
        final item = await _save(
          owner: target.owner,
          item: _changeSubtask(
            item: current,
            subtaskId: subtaskId,
            change: (subtask) => subtask.copyWith(completedAt: now),
          ),
        );
        return (item: item, change: "completed subtask “${subtask.text}” of “${item.name}”");
      },
    );
    return (owner: target.owner, item: item);
  }

  Future<({SesoriAgent owner, WorkItem item})> deleteSubtask({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String subtaskId,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        final subtask = _subtask(item: current, subtaskId: subtaskId);
        final item = await _save(
          owner: target.owner,
          item: _changeSubtask(item: current, subtaskId: subtaskId, change: (_) => null),
        );
        return (item: item, change: "removed subtask “${subtask.text}” from “${item.name}”");
      },
    );
    return (owner: target.owner, item: item);
  }

  /// Tells members the changes they have not heard about: the orchestrator or
  /// agent [agentId] when given, such as one just resumed or one a notice just
  /// reached again, otherwise every member with changes waiting, as at
  /// startup. Completes once each delivery ends; never throws.
  Future<void> resumePending({required String? agentId}) async {
    try {
      final deliveries = <Future<void>>[];
      if (agentId != null) {
        final agent = await _agents.agentById(agentId: agentId);
        if (agent == null || (await _work.changesOf(sessionId: agent.sessionId)).isEmpty) return;
        deliveries.add(_deliver(agent: agent));
      } else {
        for (final sessionId in await _work.sessionsWithChanges()) {
          final agent = await _agents.agentForSession(sessionId: sessionId);
          if (agent == null) continue;
          deliveries.add(_deliver(agent: agent));
        }
      }
      await Future.wait(deliveries);
    } on Object catch (error, stackTrace) {
      Log.w(
        "Could not tell the waiting work-list changes${agentId == null ? "" : " to agent $agentId"}",
        error,
        stackTrace,
      );
    }
  }

  /// The open and blocked items of [member]'s own list, in list order.
  Future<List<WorkItem>> openItemsOf({required SesoriAgent member}) async => [
    for (final item in _ordered(items: await _work.itemsOf(sessionId: member.sessionId)))
      if (!item.isCompleted) item,
  ];

  /// The work list of the orchestrator or agent [agentId], retired or not,
  /// or null when there is no such member.
  Future<SesoriWorkList?> workOfAgent({required String agentId}) async {
    final member = await _agents.agentIncludingRetired(agentId: agentId);
    if (member == null) return null;
    final items = _ordered(items: await _work.itemsOf(sessionId: member.sessionId));
    final memberNames = <String, String>{};
    for (final item in items) {
      for (final link in item.links) {
        if (link case WorkLinkWorkItem(:final agentId) when !memberNames.containsKey(agentId)) {
          if (await _agents.agentIncludingRetired(agentId: agentId) case SesoriAgent(:final name)) {
            memberNames[agentId] = name;
          }
        }
      }
    }
    return SesoriWorkList(items: [for (final item in items) item.toWire(memberNames: memberNames)]);
  }

  /// [_resolve] for the links that wait on [target], as [outcome].
  Future<List<SesoriAgent>> _resolveLinks({
    required WorkLinkTarget target,
    required WorkLinkOutcome outcome,
    required String? detail,
  }) {
    final resolution = WorkLinkResolution(outcome: outcome, resolvedAt: _now(), detail: detail);
    return _resolve(resolve: (link) => link.target == target ? resolution : null);
  }

  /// Resolves the unresolved links of every blocked item that [resolve]
  /// gives a resolution, and stores a change for each item whose block
  /// cleared or that a refusal keeps blocked. Runs in the caller's
  /// transaction; returns the owners to tell once it commits.
  Future<List<SesoriAgent>> _resolve({required WorkLinkResolution? Function(WorkLink link) resolve}) async {
    final owners = <SesoriAgent>[];
    final waiting = <String, List<WorkItem>>{};
    for (final blocked in await _work.blockedItems()) {
      if (blocked.item.links.any((link) => link.resolution == null && resolve(link) != null)) {
        (waiting[blocked.sessionId] ??= []).add(blocked.item);
      }
    }
    for (final MapEntry(key: sessionId, value: items) in waiting.entries) {
      final owner = await _agents.agentForSession(sessionId: sessionId);
      if (owner == null) continue;
      var told = false;
      for (final item in items) {
        if (item.state case WorkItemBlocked(:final block)) {
          final change = await _resolveItem(owner: owner, item: item, block: block, resolve: resolve);
          if (change == null) continue;
          await _work.addChange(
            sessionId: owner.sessionId,
            itemId: item.id,
            itemName: item.name,
            text: change,
            waitEnded: true,
            now: _now(),
          );
          told = true;
        }
      }
      if (told) owners.add(owner);
    }
    return owners;
  }

  /// Starts telling each of [owners] about its changes. The notices may wait
  /// for each owner's turn to end; the event does not.
  void _deliverAll({required List<SesoriAgent> owners}) {
    for (final owner in owners) {
      unawaited(_deliver(agent: owner));
    }
  }

  /// Stores [item] with the links [resolve] resolves, and returns the change
  /// its owner hears: the block cleared, or a refusal keeps it. Null when
  /// nothing resolved, or the wait goes on silently.
  Future<String?> _resolveItem({
    required SesoriAgent owner,
    required WorkItem item,
    required WorkBlock block,
    required WorkLinkResolution? Function(WorkLink link) resolve,
  }) async {
    final links = <WorkLink>[];
    final resolvedNow = <WorkLink>[];
    for (final link in item.links) {
      final resolution = link.resolution == null ? resolve(link) : null;
      if (resolution == null) {
        links.add(link);
      } else {
        final resolved = link.copyWith(resolution: resolution);
        links.add(resolved);
        resolvedNow.add(resolved);
      }
    }
    if (resolvedNow.isEmpty) return null;
    final kept = block.copyWith(until: WorkUnblock.links(links: links));
    final cleared = !kept.waitsOnSesori && links.every((link) => link.resolution != null);
    await _save(
      owner: owner,
      item: item.copyWith(
        state: cleared ? WorkItemState.open(waitedOn: links) : WorkItemState.blocked(block: kept),
      ),
    );
    if (cleared) return "Unblocked: “${item.name}” — ${_linkText.cardStatuses(links: links)}";
    final refusals = [
      for (final link in resolvedNow)
        if (link.resolution?.outcome.keepsBlock ?? false) link,
    ];
    if (refusals.isEmpty) return null;
    return "Still blocked: “${item.name}” — ${_linkText.cardStatuses(links: refusals)}; Sesori decides";
  }

  /// Checks [request] for a block on [owner]'s list and makes its link, already resolved for an approved PR.
  Future<WorkLink> _link({required SesoriAgent owner, required WorkLinkRequest request, required DateTime now}) async {
    switch (request) {
      case WorkLinkRequestTime(:final at):
        if (!at.isAfter(now)) throw const WorkListRefusedException(reason: WorkListRefusal.timeNotInFuture);
        return WorkLinkTime(at: at.toUtc(), resolution: null);
      case WorkLinkRequestWorkItem(:final agentId, :final itemId):
        final member = agentId == null ? owner : await _agents.agentById(agentId: agentId);
        final linked = member == null || member.profileId != owner.profileId
            ? null
            : await _work.item(sessionId: member.sessionId, itemId: itemId);
        if (member == null || linked == null) {
          throw const WorkListRefusedException(reason: WorkListRefusal.unknownLinkedItem);
        }
        if (linked.isCompleted) throw const WorkListRefusedException(reason: WorkListRefusal.linkedItemCompleted);
        return WorkLinkWorkItem(agentId: member.id, itemId: linked.id, itemName: linked.name, resolution: null);
      case WorkLinkRequestTodo(:final todoId):
        final todo = await _todos.find(id: todoId);
        if (todo == null || todo.profileId != owner.profileId) {
          throw const WorkListRefusedException(reason: WorkListRefusal.unknownLinkedTodo);
        }
        _requireFiledFor(owner: owner, forAgentId: todo.forAgentId);
        final settled = switch (todo.state) {
          TodoOpen() => null,
          TodoDone() => WorkListRefusal.linkedTodoDone,
          TodoCantDo() => WorkListRefusal.linkedTodoCantDo,
          TodoWithdrawn() => WorkListRefusal.linkedTodoWithdrawn,
        };
        if (settled != null) throw WorkListRefusedException(reason: settled);
        return WorkLinkTodo(todoId: todo.id, title: todo.title, resolution: null);
      case WorkLinkRequestQuestionPage(:final pageId):
        final page = await _pages.find(id: pageId);
        if (page == null || page.profileId != owner.profileId) {
          throw const WorkListRefusedException(reason: WorkListRefusal.unknownLinkedPage);
        }
        _requireFiledFor(owner: owner, forAgentId: page.forAgentId);
        final settled = switch (page.state) {
          QuestionPagePending() => null,
          QuestionPageAnswered() => WorkListRefusal.linkedPageAnswered,
          QuestionPageRejected() => WorkListRefusal.linkedPageRejected,
          QuestionPageWithdrawn() => WorkListRefusal.linkedPageWithdrawn,
        };
        if (settled != null) throw WorkListRefusedException(reason: settled);
        return WorkLinkQuestionPage(pageId: page.page.id, title: page.page.title, resolution: null);
      case WorkLinkRequestPullRequest(:final target):
        final members = await _agents.membersOfProfile(profileId: owner.profileId);
        final state = await _pullRequests.watchStateIn(
          sessionIds: {for (final member in members) member.sessionId},
          target: target,
        );
        final refusal = switch (state) {
          PullRequestWatchState.open || PullRequestWatchState.approved => null,
          PullRequestWatchState.none => WorkListRefusal.pullRequestNotWatched,
          PullRequestWatchState.merged => WorkListRefusal.linkedPullRequestMerged,
          PullRequestWatchState.closed => WorkListRefusal.linkedPullRequestClosed,
        };
        if (refusal != null) throw WorkListRefusedException(reason: refusal);
        final resolution = state == PullRequestWatchState.approved
            ? WorkLinkResolution(outcome: WorkLinkOutcome.approved, resolvedAt: now, detail: null)
            : null;
        // Lowercased, as the events that resolve it name it.
        return WorkLinkPullRequest(repo: target.repositoryKey, number: target.number, resolution: resolution);
    }
  }

  /// An agent's item may wait only on a To-do or page filed for that agent,
  /// whose answer reaches it directly; Sesori's items may wait on any.
  static void _requireFiledFor({required SesoriAgent owner, required String? forAgentId}) {
    if (owner.role == SesoriAgentRole.agent && forAgentId != owner.id) {
      throw const WorkListRefusedException(reason: WorkListRefusal.linkNotForAgent);
    }
  }

  /// The links of [item]'s block; none when it waits on no link.
  /// Whose list a call works on: [agentId]'s, or the caller's own when null.
  /// [editor] is the caller.
  Future<({SesoriAgent owner, SesoriAgent editor})> _target({
    required SesoriToolCaller caller,
    required String? agentId,
  }) async {
    final editor =
        await _agents.agentForSession(sessionId: caller.sessionId) ??
        (throw const WorkListRefusedException(reason: WorkListRefusal.notSesori));
    if (agentId == null || agentId == editor.id) return (owner: editor, editor: editor);
    if (editor.role != SesoriAgentRole.orchestrator) {
      throw const WorkListRefusedException(reason: WorkListRefusal.orchestratorOnly);
    }
    final agent = await _agents.agentById(agentId: agentId);
    if (agent == null || agent.profileId != editor.profileId || agent.role != SesoriAgentRole.agent) {
      throw const WorkListRefusedException(reason: WorkListRefusal.unknownAgent);
    }
    return (owner: agent, editor: editor);
  }

  Future<WorkItem> _item({required SesoriAgent owner, required String itemId}) async =>
      await _work.item(sessionId: owner.sessionId, itemId: itemId) ??
      (throw const WorkListRefusedException(reason: WorkListRefusal.unknownItem));

  Future<WorkItem> _save({required SesoriAgent owner, required WorkItem item}) async {
    final saved = item.copyWith(updatedAt: _now());
    await _work.put(sessionId: owner.sessionId, item: saved);
    return saved;
  }

  /// Runs [edit] on the owner's list in one transaction, so concurrent edits
  /// of an item cannot drop each other's, and stores the change it names
  /// with it when the orchestrator made it to an agent's list. Then starts
  /// telling the agent. A null change, such as completing a completed item,
  /// tells nothing.
  Future<WorkItem> _edit({
    required ({SesoriAgent owner, SesoriAgent editor}) target,
    required Future<_WorkEdit> Function() edit,
  }) async {
    final [item] = await _editAll(target: target, edit: () async => [await edit()]);
    return item;
  }

  /// [_edit] for several items in one transaction.
  Future<List<WorkItem>> _editAll({
    required ({SesoriAgent owner, SesoriAgent editor}) target,
    required Future<List<_WorkEdit>> Function() edit,
  }) async {
    final told = target.owner.id != target.editor.id;
    final edited = await _work.transaction(
      action: () async {
        final edited = await edit();
        for (final (:item, :change) in edited) {
          if (change == null || !told) continue;
          await _work.addChange(
            sessionId: target.owner.sessionId,
            itemId: item.id,
            itemName: item.name,
            text: change,
            waitEnded: false,
            now: _now(),
          );
        }
        return edited;
      },
    );
    // The notice may wait for the agent's turn to end; the tool call does not.
    if (told && edited.any((entry) => entry.change != null)) unawaited(_deliver(agent: target.owner));
    return [for (final (:item, change: _) in edited) item];
  }

  /// Sends one notice with every change to [agent]'s list it has not been
  /// told about, once it can hear it. [agent] may be the orchestrator.
  Future<void> _deliver({required SesoriAgent agent}) async {
    var batch = const <WorkChange>[];
    ({String sessionId, String changeId}) keyOf(WorkChange change) => (sessionId: agent.sessionId, changeId: change.id);
    try {
      final outcome = await _notices.deliver(
        sessionId: agent.sessionId,
        timing: SessionNoticeTiming.derived,
        build: () async {
          // Read again on the agent's lane: it may have paused, or another
          // delivery told these meanwhile.
          final current = await _agents.agentById(agentId: agent.id);
          if (current == null || current.pause != null) return null;
          // A build run again reads its own batch anew.
          _telling.removeAll(batch.map(keyOf));
          batch = [
            for (final change in await _work.changesOf(sessionId: current.sessionId))
              if (!_telling.contains(keyOf(change))) change,
          ];
          _telling.addAll(batch.map(keyOf));
          return batch.isEmpty ? null : _notice(agent: current, changes: batch);
        },
        onSent: () => _work.removeChanges(sessionId: agent.sessionId, changes: batch),
      );
      Log.i("Work-list changes for agent ${agent.id}: ${outcome.name}");
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell agent ${agent.id} about changes to its work list", error, stackTrace);
    } finally {
      _telling.removeAll(batch.map(keyOf));
    }
  }

  SessionNotice _notice({required SesoriAgent agent, required List<WorkChange> changes}) {
    final items = <String, SesoriWorkItemRef>{};
    for (final change in changes) {
      items.putIfAbsent(change.itemId, () => SesoriWorkItemRef(id: change.itemId, name: change.itemName));
    }
    final ids = items.keys.join(", ");
    final heading = switch (agent.role) {
      SesoriAgentRole.orchestrator => "Your work list changed:",
      SesoriAgentRole.agent => "Sesori changed ${agent.name}'s work list:",
    };
    const waits =
        "An unblocked item names how each of its waits ended, and you decide the next step; a refusal keeps it "
        "blocked until Sesori decides. ";
    const read = "Read an item with get_work_item when you need its details; you need not confirm the change.";
    return SessionNotice(
      // Oldest first, so the last line about an item is its state. Edits are
      // told as someone's changes under a heading per run; an ended wait
      // says itself.
      summary: [
        for (final (index, change) in changes.indexed)
          if (change.waitEnded)
            change.text
          else ...[
            if (index == 0 || changes[index - 1].waitEnded) heading,
            "- ${change.text}",
          ],
      ].join("\n"),
      guidance: switch (agent.role) {
        SesoriAgentRole.orchestrator =>
          "Your duties, an agent that left your profile, or waits that ended or changed, made the changes above to your work list (items: $ids). "
              "$waits$read",
        SesoriAgentRole.agent =>
          "Sesori, your orchestrator, one of your duties, or a wait that ended made the changes above to your work "
              "list (items: $ids). $waits$read",
      },
      reference: null,
      detail: SesoriNotice.workChanged(agentId: agent.id, agentName: agent.name, items: [...items.values]),
    );
  }

  String _name({required String text}) =>
      _noticeText(text: text, max: maxNameLength, tooLong: WorkListRefusal.nameTooLong);

  String _subtaskText({required String text}) =>
      _noticeText(text: text, max: maxSubtaskLength, tooLong: WorkListRefusal.subtaskTooLong);

  /// [text] trimmed, checked for a notice that will name it.
  static String _noticeText({required String text, required int max, required WorkListRefusal tooLong}) {
    final trimmed = text.trim();
    if (trimmed.length > max) throw WorkListRefusedException(reason: tooLong);
    if (containsSessionNoticeMarker(text: trimmed)) {
      throw const WorkListRefusedException(reason: WorkListRefusal.noticeMarker);
    }
    return trimmed;
  }

  /// [text] trimmed, or null when it is absent or blank.
  static String? _optional({required String? text, required int max, required WorkListRefusal refusal}) {
    final trimmed = text?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length > max) throw WorkListRefusedException(reason: refusal);
    return trimmed;
  }

  static WorkSubtask _subtask({required WorkItem item, required String subtaskId}) =>
      item.subtasks.where((subtask) => subtask.id == subtaskId).firstOrNull ??
      (throw const WorkListRefusedException(reason: WorkListRefusal.unknownSubtask));

  /// [item] with the subtask [subtaskId] replaced by what [change] makes of
  /// it, or removed when that is null.
  static WorkItem _changeSubtask({
    required WorkItem item,
    required String subtaskId,
    required WorkSubtask? Function(WorkSubtask subtask) change,
  }) {
    _subtask(item: item, subtaskId: subtaskId);
    return item.copyWith(
      subtasks: [
        for (final subtask in item.subtasks)
          if (subtask.id != subtaskId) subtask else ?change(subtask),
      ],
    );
  }

  /// Open and blocked items oldest first, then completed items most recently
  /// completed first.
  static List<WorkItem> _ordered({required List<WorkItem> items}) {
    final open = [
      for (final item in items)
        if (!item.isCompleted) item,
    ];
    final completed = [
      for (final item in items)
        if (item.state case WorkItemCompleted(:final completion)) (item: item, completedAt: completion.completedAt),
    ]..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return [...open, for (final entry in completed) entry.item];
  }

  DateTime _now() => DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true);
}
