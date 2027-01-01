import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice, SesoriWorkItemRef;

import "../repositories/models/one_off_task.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_continuation_record.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/work_item.dart";
import "../repositories/network_reachability_repository.dart";
import "../repositories/one_off_task_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/session_continuation_repository.dart";
import "../repositories/session_interruption_repository.dart";
import "../repositories/work_list_repository.dart";
import "check_in_service.dart";
import "session_notice_service.dart";

/// Keeps Sesori's agents working through their lists: an agent that sits
/// idle for [idleGrace] with open, unblocked items is woken, after its turn,
/// to continue them. It is not woken while it is paused, has a turn
/// running, or waits out a model's usage limit, and each wake needs
/// [CheckInService.allowAutoWake]. When [wakesWithoutProgress] wakes in a
/// row left its list unchanged, it is not woken again until the list
/// changes, and its orchestrator is told once. While the computer is offline
/// no wake could move an agent on, so it gets one more wake instead.
///
/// All of it is kept in memory: a restart starts every agent's grace and
/// count over, which costs at most a few extra wakes.
class AgentWorkLoopService({
  required final SesoriProfileRepository _profiles,
  required final SesoriAgentRepository _agents,
  required final WorkListRepository _work,
  required final SessionInterruptionRepository _interruptions,
  required final SessionContinuationRepository _continuations,
  required final OneOffTaskRepository _oneOffTasks,
  required final CheckInService _checkIns,
  required final SessionNoticeService _notices,
  required final NetworkReachabilityRepository _network,
  required final Clock _clock,
}) {
  static const Duration idleGrace = Duration(minutes: 10);
  static const int wakesWithoutProgress = 2;

  /// Since when each agent has been seen idle with open items, by agent id.
  final Map<String, DateTime> _idleSince = {};

  /// Each agent's wakes in a row and the list they left, by agent id.
  final Map<String, ({_ListFingerprint fingerprint, int count})> _wakes = {};

  /// The agents whose orchestrator was told, or is being told, they made no
  /// progress.
  final Set<String> _noProgressTold = {};

  /// The agents with a wake still waiting to be sent: a session that is idle
  /// but not ready for a prompt holds it, and the loop adds no second one.
  final Set<String> _pending = {};

  /// Wakes, after their turn, the idle agents of every profile that is not
  /// archived whose grace has passed. Never awaits a delivery.
  Future<void> runDue() async {
    final now = _clock.now();
    for (final profile in await _profiles.listProfiles()) {
      if (profile.archivedAt != null) continue;
      final members = await _agents.membersOfProfile(profileId: profile.id);
      final orchestrator = members.where((member) => member.role == SesoriAgentRole.orchestrator).firstOrNull;
      for (final agent in members) {
        if (agent.role != SesoriAgentRole.agent) continue;
        await _check(agent: agent, orchestrator: orchestrator, now: now);
      }
    }
  }

  Future<void> _check({required SesoriAgent agent, required SesoriAgent? orchestrator, required DateTime now}) async {
    if (_pending.contains(agent.id)) return;
    if (agent.pause != null ||
        await _interruptions.hasRunningTurn(sessionId: agent.sessionId) ||
        await _waitsOnModelLimit(sessionId: agent.sessionId, now: now)) {
      _idleSince.remove(agent.id);
      return;
    }
    final items = await _work.itemsOf(sessionId: agent.sessionId);
    final open = _openRefs(items: items);
    if (open.isEmpty) {
      _idleSince.remove(agent.id);
      _wakes.remove(agent.id);
      _noProgressTold.remove(agent.id);
      return;
    }
    final fingerprint = _fingerprintOf(items: items);
    // The list moved since the last wake: the agent made progress, and it
    // is idle from now.
    if (_wakes[agent.id] case final wakes? when wakes.fingerprint != fingerprint) {
      _wakes.remove(agent.id);
      _noProgressTold.remove(agent.id);
      _idleSince.remove(agent.id);
    }
    final idleSince = _idleSince.putIfAbsent(agent.id, () => now);
    if (now.difference(idleSince) < idleGrace) return;
    if ((_wakes[agent.id]?.count ?? 0) >= wakesWithoutProgress) {
      if (orchestrator != null && _noProgressTold.add(agent.id)) {
        unawaited(_tellStalled(agent: agent, orchestrator: orchestrator, fingerprint: fingerprint));
      }
      return;
    }
    // The next try comes one grace later, whether or not this one is sent.
    _idleSince.remove(agent.id);
    _pending.add(agent.id);
    unawaited(_wake(agent: agent, fingerprint: fingerprint));
  }

  /// Whether the session waits for a model's usage limit to reset: until a
  /// known reset, until the next recheck of a paused continuation, or, with
  /// no known reset, until something else moves the session on.
  Future<bool> _waitsOnModelLimit({required String sessionId, required DateTime now}) async =>
      switch ((await _continuations.read(sessionId: sessionId)).outcome) {
        SessionContinuationResetKnown(:final resetAt) => now.isBefore(resetAt),
        SessionContinuationPaused(:final recheckAt) => now.isBefore(recheckAt),
        SessionContinuationResetUnknown() => true,
        SessionContinuationNone() ||
        SessionContinuationConsumed() ||
        SessionContinuationSubmitted() ||
        SessionContinuationCancelled() ||
        SessionContinuationSubmissionFailed() => false,
      };

  Future<void> _wake({required SesoriAgent agent, required _ListFingerprint fingerprint}) async {
    var counted = false;
    final outcome = await _notices.deliver(
      sessionId: agent.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      // Decided again on the agent's lane: it may have paused, emptied its
      // list or hit a model limit meanwhile.
      build: () async {
        final current = await _agents.agentById(agentId: agent.id);
        if (current == null || current.pause != null) return null;
        if (await _waitsOnModelLimit(sessionId: current.sessionId, now: _clock.now())) return null;
        final open = _openRefs(items: await _work.itemsOf(sessionId: current.sessionId));
        if (open.isEmpty) return null;
        final tasks = await _oneOffTasks.unreportedOf(agentId: current.id);
        counted = _checkIns.allowAutoWake();
        return counted ? _continueNotice(agent: current, items: open, tasks: tasks) : null;
      },
      onSent: null,
    );
    _pending.remove(agent.id);
    // Only a wake that is sent uses the cap: one the harness refused gives
    // its turn back.
    if (counted && outcome != SessionNoticeOutcome.sent) _checkIns.returnAutoWake();
    if (outcome == SessionNoticeOutcome.sent) {
      final count = switch (_wakes[agent.id]) {
        final wakes? when wakes.fingerprint == fingerprint => wakes.count + 1,
        _ => 1,
      };
      _wakes[agent.id] = (fingerprint: fingerprint, count: count);
    }
    Log.i("Work-loop wake of agent ${agent.id}: ${outcome.name}");
  }

  Future<void> _tellStalled({
    required SesoriAgent agent,
    required SesoriAgent orchestrator,
    required _ListFingerprint fingerprint,
  }) async {
    // Asked only once its wakes made no progress, so an agent at work costs
    // no lookup.
    if (!await _network.isOnline()) {
      _noProgressTold.remove(agent.id);
      _wakes[agent.id] = (fingerprint: fingerprint, count: wakesWithoutProgress - 1);
      _idleSince[agent.id] = _clock.now();
      Log.i("No-progress notice for agent ${agent.id}: held while offline");
      return;
    }
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      // Decided again on the orchestrator's lane: the agent may have moved
      // on, or left the profile, while its turn ran.
      build: () async {
        final current = await _agents.agentById(agentId: agent.id);
        if (current == null || current.profileId != orchestrator.profileId) return null;
        final items = await _work.itemsOf(sessionId: current.sessionId);
        if (items.isEmpty || _fingerprintOf(items: items) != fingerprint) return null;
        return _stalledNotice(
          agent: current,
          items: _openRefs(items: items),
        );
      },
      onSent: null,
    );
    // A notice not sent, because it failed or no longer applied, is decided
    // again one grace later.
    if (outcome != SessionNoticeOutcome.sent) {
      _noProgressTold.remove(agent.id);
      _idleSince[agent.id] = _clock.now();
    }
    Log.i("No-progress notice for agent ${agent.id}: ${outcome.name}");
  }

  static SessionNotice _stalledNotice({required SesoriAgent agent, required List<SesoriWorkItemRef> items}) =>
      SessionNotice(
        summary: "${agent.name} made no progress on its open work",
        guidance:
            "Sesori woke ${agent.name} (agent_id: ${agent.id}) $wakesWithoutProgress times for these open, unblocked "
            "items on its work list, and its list did not change: ${_itemList(items: items)}. It is not woken again "
            "until its list changes. Find out what holds it up and act: message it, block an item on what it waits "
            "for, or move the work.",
        reference: null,
        detail: SesoriNotice.agentStalled(agentId: agent.id, agentName: agent.name, items: items),
      );

  /// For a non-empty list.
  static _ListFingerprint _fingerprintOf({required List<WorkItem> items}) => (
    itemCount: items.length,
    newestUpdate: items.map((item) => item.updatedAt).reduce((a, b) => a.isAfter(b) ? a : b),
  );

  static List<SesoriWorkItemRef> _openRefs({required List<WorkItem> items}) => [
    for (final item in items)
      if (item.isActionable) SesoriWorkItemRef(id: item.id, name: item.name),
  ];

  /// [tasks] are the one-off tasks it still waits for, named so that it starts
  /// none of them twice.
  static SessionNotice _continueNotice({
    required SesoriAgent agent,
    required List<SesoriWorkItemRef> items,
    required List<OneOffTask> tasks,
  }) => SessionNotice(
    summary: [
      "Sesori woke ${agent.name} to continue its open work:",
      for (final item in items) "- ${item.name}",
    ].join("\n"),
    guidance:
        "These items on your work list are open and not blocked: ${_itemList(items: items)}. Continue with "
        "them. Block one that can't move (block_work_item, saying what it waits on), and complete one that is "
        "done."
        "${tasks.isEmpty ? "" : " You still wait for the answer of your one-off task ${tasks.map((task) => "“${task.name}”").join(", ")}. Don't start it again."}",
    reference: null,
    detail: SesoriNotice.continueWork(agentId: agent.id, agentName: agent.name, items: items),
  );

  static String _itemList({required List<SesoriWorkItemRef> items}) =>
      items.map((item) => "“${item.name}” (id: ${item.id})").join(", ");
}

/// What the loop compares to see whether an agent's list moved: any added,
/// deleted or edited item changes it.
typedef _ListFingerprint = ({int itemCount, DateTime newestUpdate});
