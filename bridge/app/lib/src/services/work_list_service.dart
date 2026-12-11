import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/mappers/work_item_mapper.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/work_item.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/work_list_repository.dart";
import "session_notice_service.dart";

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

  /// A name or subtask holds a marker that frames a notice, which could hide
  /// part of the notice that names it from the user.
  noticeMarker,
}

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
/// can, or arrives after the turn. A notice carries every change the agent
/// has not been told about and forgets them only after the send, so telling
/// is at least once. A paused agent is told nothing until it is resumed, and
/// then hears every change made while it was paused in one notice, with the
/// items its duties added meanwhile.
class WorkListService({
  required final SesoriAgentRepository _agents,
  required final WorkListRepository _work,
  required final SessionNoticeService _notices,
  required final Clock _clock,
}) {
  static const int maxNameLength = 200;
  static const int maxSummaryLength = 2000;
  static const int maxDetailsLength = 16000;
  static const int maxNoteLength = 4000;
  static const int maxSubtaskLength = 500;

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
          if (includeCompleted || item.completion == null) item,
      ],
    );
  }

  Future<({SesoriAgent owner, WorkItem item})> getItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    return (owner: target.owner, item: await _item(owner: target.owner, itemId: itemId));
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
      ),
      now: _now(),
    );
  }

  /// Stores that the duty [dutyName] added [item] to the list of [agent],
  /// which is paused and so was not told; the notice that follows its resume
  /// says so with Sesori's changes.
  Future<void> holdDutyAddition({required SesoriAgent agent, required WorkItem item, required String dutyName}) {
    return _work.addChange(
      sessionId: agent.sessionId,
      itemId: item.id,
      itemName: item.name,
      text: "duty “$dutyName” added “${item.name}”",
      now: _now(),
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

  /// Completes the item with an optional [note] on the outcome. An item
  /// already completed keeps its first completion.
  Future<({SesoriAgent owner, WorkItem item})> completeItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
    required String? note,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final checkedNote = _optional(text: note, max: maxNoteLength, refusal: WorkListRefusal.noteTooLong);
    final item = await _edit(
      target: target,
      edit: () async {
        final current = await _item(owner: target.owner, itemId: itemId);
        if (current.completion != null) return (item: current, change: null);
        final item = await _save(
          owner: target.owner,
          item: current.copyWith(
            completion: WorkCompletion(completedAt: _now(), note: checkedNote),
          ),
        );
        return (item: item, change: "completed “${item.name}”");
      },
    );
    return (owner: target.owner, item: item);
  }

  /// Removes the item; returns it as it was.
  Future<({SesoriAgent owner, WorkItem item})> deleteItem({
    required SesoriToolCaller caller,
    required String? agentId,
    required String itemId,
  }) async {
    final target = await _target(caller: caller, agentId: agentId);
    final item = await _edit(
      target: target,
      edit: () async {
        final item = await _item(owner: target.owner, itemId: itemId);
        await _work.delete(sessionId: target.owner.sessionId, itemId: item.id);
        return (item: item, change: "removed “${item.name}”");
      },
    );
    return (owner: target.owner, item: item);
  }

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

  /// Tells agents the changes they have not heard about: [agentId] when
  /// given, such as an agent just resumed, otherwise every agent with
  /// changes waiting, as at startup. Completes once each delivery ends;
  /// never throws.
  Future<void> resumePending({required String? agentId}) async {
    try {
      final deliveries = <Future<void>>[];
      if (agentId != null) {
        final agent = await _agents.agentById(agentId: agentId);
        if (agent == null || agent.role != SesoriAgentRole.agent) return;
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

  /// The open items of [member]'s own list, in list order.
  Future<List<WorkItem>> openItemsOf({required SesoriAgent member}) async => [
    for (final item in _ordered(items: await _work.itemsOf(sessionId: member.sessionId)))
      if (item.completion == null) item,
  ];

  /// The work list of the orchestrator or agent [agentId], retired or not,
  /// or null when there is no such member.
  Future<SesoriWorkList?> workOfAgent({required String agentId}) async {
    final member = await _agents.agentIncludingRetired(agentId: agentId);
    if (member == null) return null;
    return SesoriWorkList(
      items: [for (final item in _ordered(items: await _work.itemsOf(sessionId: member.sessionId))) item.toWire()],
    );
  }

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
    required Future<({WorkItem item, String? change})> Function() edit,
  }) async {
    final told = target.owner.id != target.editor.id;
    final edited = await _work.transaction(
      action: () async {
        final edited = await edit();
        if (edited.change case final text? when told) {
          await _work.addChange(
            sessionId: target.owner.sessionId,
            itemId: edited.item.id,
            itemName: edited.item.name,
            text: text,
            now: _now(),
          );
        }
        return edited;
      },
    );
    // The notice may wait for the agent's turn to end; the tool call does not.
    if (told && edited.change != null) unawaited(_deliver(agent: target.owner));
    return edited.item;
  }

  /// Sends one notice with every change to [agent]'s list it has not been
  /// told about, once it can hear it.
  Future<void> _deliver({required SesoriAgent agent}) async {
    try {
      var batch = const <WorkChange>[];
      final outcome = await _notices.deliver(
        sessionId: agent.sessionId,
        timing: SessionNoticeTiming.derived,
        build: () async {
          // Read again on the agent's lane: it may have paused, or another
          // delivery told these meanwhile.
          final current = await _agents.agentById(agentId: agent.id);
          if (current == null || current.pause != null) return null;
          batch = await _work.changesOf(sessionId: current.sessionId);
          return batch.isEmpty ? null : _notice(agent: current, changes: batch);
        },
        onSent: () => _work.removeChanges(sessionId: agent.sessionId, changes: batch),
      );
      Log.i("Work-list changes for agent ${agent.id}: ${outcome.name}");
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell agent ${agent.id} about changes to its work list", error, stackTrace);
    }
  }

  SessionNotice _notice({required SesoriAgent agent, required List<WorkChange> changes}) {
    final items = <String, SesoriWorkItemRef>{};
    for (final change in changes) {
      items.putIfAbsent(change.itemId, () => SesoriWorkItemRef(id: change.itemId, name: change.itemName));
    }
    return SessionNotice(
      summary: [
        "Sesori changed ${agent.name}'s work list:",
        for (final change in changes) "- ${change.text}",
      ].join("\n"),
      guidance:
          "Sesori, your orchestrator, or one of your duties made the changes above to your work list "
          "(items: ${items.keys.join(", ")}). "
          "Read an item with get_work_item when you need its details; you need not confirm the change.",
      reference: null,
      detail: SesoriNotice.workChanged(agentId: agent.id, agentName: agent.name, items: [...items.values]),
    );
  }

  String _name({required String text}) {
    final trimmed = text.trim();
    if (trimmed.length > maxNameLength) throw const WorkListRefusedException(reason: WorkListRefusal.nameTooLong);
    if (containsSessionNoticeMarker(text: trimmed)) {
      throw const WorkListRefusedException(reason: WorkListRefusal.noticeMarker);
    }
    return trimmed;
  }

  String _subtaskText({required String text}) {
    final trimmed = text.trim();
    if (trimmed.length > maxSubtaskLength) {
      throw const WorkListRefusedException(reason: WorkListRefusal.subtaskTooLong);
    }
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

  /// Open items oldest first, then completed items most recently completed
  /// first.
  static List<WorkItem> _ordered({required List<WorkItem> items}) {
    final open = [
      for (final item in items)
        if (item.completion == null) item,
    ];
    final completed = [
      for (final item in items)
        if (item.completion case final completion?) (item: item, completedAt: completion.completedAt),
    ]..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return [...open, for (final entry in completed) entry.item];
  }

  DateTime _now() => DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true);
}
