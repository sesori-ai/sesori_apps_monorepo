import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PendingOperations;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/claude_stream_message.dart";
import "../claude_approval_registry.dart";
import "../foundation/claude_message_guard.dart";
import "../models/claude_effort_level.dart";
import "../models/claude_permission_mode.dart";
import "../models/claude_process_purpose.dart";
import "../models/claude_task_status.dart";
import "../models/claude_task_type.dart";
import "../models/claude_tool_use_result.dart";
import "../repositories/claude_session_process_repository.dart";
import "../repositories/claude_transcript_catalog_repository.dart";
import "../repositories/mappers/claude_content_mapper.dart";
import "../repositories/mappers/claude_quota_interruption_mapper.dart";
import "../repositories/mappers/claude_shell_command_mapper.dart";
import "../repositories/models/claude_fork_result.dart";
import "../repositories/models/claude_rewind_point.dart";

/// A queued prompt that the service wrote to Claude's stdin.
final class const ClaudeTurnDispatched({
  required final String sessionId,

  /// The normalized directory the turn was dispatched in, so consumers need
  /// not resolve it again.
  required final String directory,
  required final String promptId,

  /// The uuid Claude keeps for this turn's echo and transcript record.
  required final String messageId,
  required final String? displayText,
  required final String? command,
  required final bool isSteering,
});

/// One prompt accepted for a session but not yet visible as a transcript
/// message. Stays queued (and cancellable until dispatch) from acceptance
/// until its user message is emitted.
final class _QueuedPrompt({
  required final String id,
  required final String? displayText,
  required final String? command,
  required final int attachmentCount,
  required final int createdAt,

  /// Set for a prompt the bridge keeps until the CLI has it.
  required final PluginPromptHold? hold,
}) {
  bool dispatched = false;

  /// Whether the agent reads the prompt; see [ClaudeSessionService.sesoriPromptReachesAgent].
  final Completer<PluginSesoriPromptReach> reachesAgent = Completer<PluginSesoriPromptReach>();

  void settleReach({required PluginSesoriPromptReach reach}) {
    if (!reachesAgent.isCompleted) reachesAgent.complete(reach);
  }
}

/// A running shell task's command line, null when its call carried none, and
/// when the bridge saw it start.
final class const _CommandLaunch({
  required final String? command,
  required final bool inBackground,
  required final DateTime startedAt,
});

final class _SessionTurnState() {
  Future<void> dispatchTail = Future<void>.value();
  final Set<Future<void>> settlements = {};
  int pending = 0;
  int generation = 0;
  int idleGeneration = 0;

  /// The last process exit reported as a failed turn; the prompts it ended
  /// settle one by one but share the one row.
  ClaudeTurnExited? reportedExit;

  /// Non-null while abort interrupts and tears down the resident process.
  /// Sends accepted during that window wait here before establishing fresh
  /// residency.
  Completer<void>? aborting;

  /// Set while the next turn waits for the Mac's keychain to be unlocked.
  /// Completing it has the turn look again at once, as after a Stop.
  Completer<void>? unlockWait;

  void endUnlockWait() {
    if (unlockWait case final wait? when !wait.isCompleted) wait.complete();
  }

  /// True while the CLI runs a turn the bridge did not enqueue.
  ///
  /// A `ScheduleWakeup` loop wakeup starts a turn inside the resident process
  /// with no `enqueueTurn` call: frames stream while [pending] is zero. The
  /// completer keeps that turn visible (busy status, work state, abort) and
  /// gives boundary-requiring sends a future to await until its `result` lands.
  Completer<void>? selfStartedTurn;

  /// When the CLI's pending `ScheduleWakeup` timer fires, or null when none
  /// is scheduled.
  ///
  /// The timer lives only inside the resident process — killing the process
  /// kills the wakeup, and `--resume` does not rearm it (verified against CLI
  /// 2.1.233) — so the idle reap must not tear the process down before the
  /// wakeup fires.
  DateTime? wakeupAt;

  /// Background tasks (sub-agents, shells, workflows) the resident process is
  /// running, by task id. They live only inside that process, so while any is
  /// present the idle reap must not tear it down; every one but a shell also
  /// keeps the session busy. The type is kept for that and for the
  /// scoped-stop rejection count.
  final Map<String, ClaudeTaskType> runningTaskIds = {};

  /// The [runningTaskIds] a sub-agent runs, such as its own shells: they keep
  /// the process resident but are not the main agent's work.
  final Set<String> subAgentOwnedTaskIds = {};

  /// The command line and start of each running [ClaudeTaskType.command]
  /// task, by task id.
  final Map<String, _CommandLaunch> commandLaunches = {};

  /// Command lines of `tool_use` calls whose task has not started yet, by
  /// tool-use id: `task_started` names the call but not its command.
  final Map<String, ({String text, bool inBackground})> commandsByToolUseId = {};

  /// Whether a turn is in progress: a queued or self-started turn, or a
  /// sub-agent or workflow still running. A shell left running once the turn
  /// ended does not count: the reply is done, and the shell's exit wakes the
  /// agent into a turn of its own. Mid-turn every shell is the turn's anyway.
  bool get isBusy =>
      pending > 0 || selfStartedTurn != null || runningTaskIds.values.any((type) => type != ClaudeTaskType.command);

  /// Whether the CLI is doing anything the bridge must keep the process for:
  /// a turn, or a task of any kind, shells included, since they die with it.
  bool get keepsProcess => isBusy || runningTaskIds.isNotEmpty;

  void forgetTask({required String taskId}) {
    runningTaskIds.remove(taskId);
    subAgentOwnedTaskIds.remove(taskId);
    commandLaunches.remove(taskId);
  }

  /// Every resident task died with the process.
  void forgetAllTasks() {
    runningTaskIds.clear();
    subAgentOwnedTaskIds.clear();
    commandLaunches.clear();
    commandsByToolUseId.clear();
  }

  final List<_QueuedPrompt> queue = [];

  /// Queued prompts by id until it is known whether the agent reads them;
  /// Sesori's leave [queue] at their echo, which the bridge makes at once.
  final Map<String, _QueuedPrompt> unsettledPrompts = {};
  PluginQuotaInterruption? quotaCandidate;

  /// The running process's last reading of its plan's limits. It is sent only
  /// when it changes, so it can be hours old.
  ClaudeRateLimitEventMessage? lastRateLimit;
}

/// Serializes Claude dispatch and selection changes while allowing ordinary
/// prompts to steer active turns. Also owns work/idle lifecycle policy and the
/// bridge-owned queued-prompt state.
final class ClaudeSessionService({
  required final ClaudeSessionProcessRepository _processes,
  required final ClaudeTranscriptCatalogRepository _transcripts,
  required final ClaudeApprovalRegistry _approvals,
  required final ServerClock _clock,
  required final ClaudeQuotaInterruptionMapper _quotaMapper,

  /// Resolves the current per-session idle timeout, or null when idle reaping
  /// is disabled. Read whenever an idle timer is armed.
  required final Duration? Function() _resolveIdleTimeout,
  required final Stream<Duration?> _idleTimeoutChanges,
}) {
  this {
    _processes.events
        .listen(
          dropOnError(
            operation: "tracking the session's work",
            sessionIdOf: (event) => event.sessionId,
            handle: _handleProcessEvent,
            failedTurnEnd: null,
          ),
        )
        .addTo(_subscriptions);
    _idleTimeoutChanges.listen(_handleIdleTimeoutChange).addTo(_subscriptions);
  }

  final Map<String, _SessionTurnState> _turns = {};
  final Map<String, PluginSessionStatus> _retryStatuses = {};
  final StreamController<BridgeSseEvent> _events = StreamController.broadcast();

  /// By prompt id, from [takePromptHold] until the [enqueueTurn] that follows it.
  final Map<String, PluginPromptHold> _promptHolds = {};
  final StreamController<ClaudeTurnDispatched> _dispatches = StreamController.broadcast(sync: true);
  final StreamController<({String sessionId, Object cause, bool isSynthetic})> _turnFailures =
      StreamController.broadcast(sync: true);
  final PluginWorkStateController _workState = PluginWorkStateController(initial: PluginWorkState.idle);
  final PendingOperations _inFlightTeardowns = PendingOperations();
  final Map<String, Future<void>> _teardownsBySession = {};
  final CompositeSubscription _subscriptions = CompositeSubscription();
  Future<void>? _disposeFuture;
  bool _disposed = false;

  Stream<BridgeSseEvent> get events => _events.stream;
  Stream<ClaudeTurnDispatched> get dispatches => _dispatches.stream;

  /// Turns that failed with no result to show why, and the cause: a CLI that
  /// never started or exited mid-turn, or a refused launch. A first turn whose
  /// caller still waits for acceptance gets the error instead.
  Stream<({String sessionId, Object cause, bool isSynthetic})> get turnFailures => _turnFailures.stream;
  Stream<PluginWorkState> get workState => _workState.stream;
  PluginWorkState get currentWorkState => _workState.current;

  Map<String, PluginSessionStatus> get sessionStatuses => Map.unmodifiable({
    for (final entry in _turns.entries)
      entry.key:
          _retryStatuses[entry.key] ??
          (entry.value.isBusy ? const PluginSessionStatus.busy() : const PluginSessionStatus.idle()),
  });

  /// Whether the main agent itself works: a queued or self-started turn, or a
  /// background workflow it launched. Background sub-agents and the tasks
  /// they run keep the session busy without it; the sub-agents report as
  /// child sessions instead. A shell left running in the background is no
  /// work of the agent either: it reports as a background command. A
  /// sub-agent's task still running once no sub-agent runs counts as the main
  /// agent's, since no running child shows it.
  bool isMainAgentRunning({required String sessionId}) => switch (_turns[sessionId]) {
    final state? =>
      state.pending > 0 ||
          state.selfStartedTurn != null ||
          state.runningTaskIds.entries.any(
            (task) =>
                task.value == ClaudeTaskType.other &&
                (!state.subAgentOwnedTaskIds.contains(task.key) || !_runsSubAgent(state: state)),
          ),
    null => false,
  };

  /// The shells [sessionId] left running in the background, oldest first.
  ///
  /// Empty while the main agent runs: the CLI announces a foreground shell
  /// with the same frame as a background one, and only once the turn ended is
  /// every shell still running certain to run in the background. A
  /// sub-agent's own shell shows only once no sub-agent runs, since until then
  /// the running child shows it.
  List<PluginBackgroundCommand> backgroundCommands({required String sessionId}) {
    final state = _turns[sessionId];
    if (state == null || isMainAgentRunning(sessionId: sessionId)) return const [];
    final runsSubAgent = _runsSubAgent(state: state);
    return [
      for (final MapEntry(key: taskId, value: launch) in state.commandLaunches.entries)
        if (!runsSubAgent || !state.subAgentOwnedTaskIds.contains(taskId))
          PluginBackgroundCommand(id: taskId, command: launch.command, startedAt: launch.startedAt),
    ];
  }

  /// Every shell that runs in the background, of all sessions: the
  /// ones the CLI was asked to start there, and whatever still runs once the
  /// main agent stopped, other than a running sub-agent's own. Unlike
  /// [backgroundCommands], a working main agent or sub-agent hides none that
  /// was started there.
  List<PluginRunningCommand> allBackgroundCommands() => [
    for (final MapEntry(key: sessionId, value: state) in _turns.entries)
      for (final MapEntry(key: taskId, value: launch) in state.commandLaunches.entries)
        if (launch.inBackground ||
            !isMainAgentRunning(sessionId: sessionId) &&
                (!state.subAgentOwnedTaskIds.contains(taskId) || !_runsSubAgent(state: state)))
          (sessionId: sessionId, command: launch.command),
  ];

  static bool _runsSubAgent({required _SessionTurnState state}) =>
      state.runningTaskIds.containsValue(ClaudeTaskType.subAgent);

  /// Stops one background shell with the CLI's `stop_task`, leaving the turn
  /// and every other task running. A shell that already ended, or a process
  /// that is gone, needs nothing more. The shell's `task_notification`
  /// (`stopped`, which opens no wake-up turn) then settles the session.
  Future<void> stopBackgroundCommand({required String sessionId, required String commandId}) async {
    final state = _turns[sessionId];
    // Every shell dies with its process, so one the bridge no longer holds,
    // or one of a process that is gone, already ended.
    if (state == null ||
        !state.commandLaunches.containsKey(commandId) ||
        !_processes.isResident(sessionId: sessionId)) {
      return;
    }
    final failure = await _processes.stopTask(sessionId: sessionId, taskId: commandId);
    if (failure == null) return;
    final (:cause, :stackTrace) = failure;
    if (cause is TimeoutException) {
      Log.w("[claude] stop_task for $commandId of $sessionId got no answer", cause, stackTrace);
      throw PluginRefusalException(
        operation: "stop_task",
        userFacingReason: "Claude Code did not answer the stop request.",
        cause: cause,
      );
    }
    // The process exited meanwhile, and the shell with it.
    if (!state.commandLaunches.containsKey(commandId)) return;
    // The CLI answers a shell that is gone or already ended with success, so
    // an error is a refusal. Its own words name task ids: they stay in the log.
    Log.w("[claude] stop_task for $commandId of $sessionId refused", cause, stackTrace);
    throw PluginRefusalException(
      operation: "stop_task",
      userFacingReason: "Claude Code refused to stop this command.",
      cause: cause,
    );
  }

  /// Named-session readiness, including retries, queued work and pending input.
  /// [sessionExists] establishes idle for a known nonresident transcript.
  PluginSessionReadiness getSessionReadiness({
    required String sessionId,
    required bool sessionExists,
  }) {
    if (_disposed) return PluginSessionReadiness.unavailable;
    if (_approvals.pendingQuestionsForSession(sessionId: sessionId).isNotEmpty ||
        _approvals.pendingPermissionsForSession(sessionId: sessionId).isNotEmpty) {
      return PluginSessionReadiness.awaitingInput;
    }
    if (_retryStatuses.containsKey(sessionId)) return PluginSessionReadiness.retrying;
    final state = _turns[sessionId];
    if (state?.aborting != null || _teardownsBySession.containsKey(sessionId)) {
      return PluginSessionReadiness.busy;
    }
    if ((state?.queue.isNotEmpty ?? false) || state?.wakeupAt != null) return PluginSessionReadiness.queued;
    if (state?.isBusy ?? false) return PluginSessionReadiness.busy;
    if (state != null || (!_processes.isResident(sessionId: sessionId) && sessionExists)) {
      return PluginSessionReadiness.idle;
    }
    return PluginSessionReadiness.unknown;
  }

  /// The session's accepted-but-not-yet-visible prompts, in dispatch order.
  List<PluginQueuedPrompt> queuedPrompts({required String sessionId}) {
    final state = _turns[sessionId];
    if (state == null) return const [];
    return [
      for (final entry in state.queue)
        PluginQueuedPrompt(
          id: entry.id,
          dispatchState: entry.dispatched
              ? PluginQueuedPromptDispatchState.dispatched
              : PluginQueuedPromptDispatchState.queued,
          text: entry.displayText,
          command: entry.command,
          attachmentCount: entry.attachmentCount,
          createdAt: entry.createdAt,
        ),
    ];
  }

  /// Cancels the not-yet-dispatched queued prompt [promptId].
  ///
  /// Returns whether an entry was removed. A dispatched entry refuses: from
  /// that moment the prompt is a turn, governed by [abort].
  bool cancelQueuedPrompt({required String sessionId, required String promptId}) {
    final state = _turns[sessionId];
    if (state == null) return false;
    final index = state.queue.indexWhere((entry) => entry.id == promptId && !entry.dispatched);
    if (index == -1) return false;
    // The user cancelled it: nothing sends it again.
    state.queue.removeAt(index).settleReach(reach: PluginSesoriPromptReach.read);
    state.endUnlockWait();
    _emitQueueUpdate(sessionId: sessionId, state: state);
    return true;
  }

  /// [hold] is for the prompt [promptId] that [enqueueTurn] gets next.
  void takePromptHold({required String promptId, required PluginPromptHold hold}) => _promptHolds[promptId] = hold;

  /// For the prompt [promptId] accepted by [enqueueTurn]:
  /// [PluginSesoriPromptReach.dropped] once a Stop dropped it before the CLI
  /// read it, either still in this queue or cancelled by the interrupt
  /// (`cancel_queued`) while the CLI held it for a running turn;
  /// [PluginSesoriPromptReach.failed] once its process failed to start or
  /// resume, or exited before the CLI read it; [PluginSesoriPromptReach.read]
  /// once the CLI read it or it ended any other way. Null when that is already
  /// settled.
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      _turns[sessionId]?.unsettledPrompts[promptId]?.reachesAgent.future;

  /// Removes [promptId]'s queued entry once its user message became visible.
  ///
  /// Emits the queue update on the service stream, whose async delivery lands
  /// after the caller's directly-buffered message events — clients therefore
  /// always see the message before the entry disappears and can transform the
  /// queued bubble in place. Returns false when abort or another lifecycle
  /// transition already removed the entry.
  bool consumeQueuedPrompt({required String sessionId, required String promptId}) {
    final state = _turns[sessionId];
    if (state == null) return false;
    final index = state.queue.indexWhere((entry) => entry.id == promptId);
    if (index == -1) return false;
    state.queue.removeAt(index);
    _emitQueueUpdate(sessionId: sessionId, state: state);
    return true;
  }

  /// Queues a prompt or command turn and accepts it immediately.
  ///
  /// The returned future completes at enqueue — never after the turns ahead
  /// of it — so callers holding a client request open respond instantly.
  ///
  /// Ordinary prompts are written with Claude's steering priority as soon as
  /// the resident process is ready. Commands and selection changes retain a
  /// turn boundary. A typed [dispatches] event follows each write so the plugin
  /// can publish the corresponding user message. Dispatch failures surface as
  /// a session error and remove the entry — acceptance is not revoked.
  Future<void> enqueueTurn({
    required String? accountId,
    required String sessionId,
    required String directory,
    required bool createNew,
    required List<PluginPromptPart> parts,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required String promptId,
    required String? displayText,
    required String? command,
    required int attachmentCount,
    required bool isSynthetic,
  }) {
    if (_disposed || parts.isEmpty) {
      return Future.error(StateError("Claude session cannot accept the turn"));
    }
    final state = _turns.putIfAbsent(sessionId, _SessionTurnState.new);
    final entry = _QueuedPrompt(
      id: promptId,
      displayText: displayText,
      command: command,
      attachmentCount: attachmentCount,
      createdAt: _clock.now().millisecondsSinceEpoch,
      hold: _promptHolds.remove(promptId),
    );
    state.queue.add(entry);
    state.unsettledPrompts[promptId] = entry;
    unawaited(entry.reachesAgent.future.whenComplete(() => state.unsettledPrompts.remove(promptId)));
    // The queue goes out ahead of busy, so a client never shows the session
    // working before the prompt that started it.
    _emitQueueUpdate(sessionId: sessionId, state: state);
    _beginTurnAccounting(sessionId: sessionId, state: state);
    final generation = state.generation;
    state.dispatchTail = state.dispatchTail.then(
      (_) => _dispatchTurn(
        accountId: accountId,
        sessionId: sessionId,
        directory: directory,
        createNew: createNew,
        parts: parts,
        model: model,
        effort: effort,
        permissionMode: permissionMode,
        fastMode: fastMode,
        state: state,
        generation: generation,
        mode: _QueuedTurnMode(entry: entry),
        isSynthetic: isSynthetic,
      ),
    );
    return Future.value();
  }

  /// Queues a session's very first turn and completes only when the backend
  /// accepted it, so session creation can roll back a session whose initial
  /// prompt never started. Never used for sends to existing sessions.
  Future<void> enqueueInitialTurn({
    required String? accountId,
    required String sessionId,
    required String directory,
    required bool createNew,
    required List<PluginPromptPart> parts,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required bool isSynthetic,
  }) {
    if (_disposed || parts.isEmpty) {
      return Future.error(StateError("Claude session cannot accept the turn"));
    }
    final acceptance = Completer<void>();
    final state = _turns.putIfAbsent(sessionId, _SessionTurnState.new);
    _beginTurnAccounting(sessionId: sessionId, state: state);
    final generation = state.generation;
    state.dispatchTail = state.dispatchTail.then(
      (_) => _dispatchTurn(
        accountId: accountId,
        sessionId: sessionId,
        directory: directory,
        createNew: createNew,
        parts: parts,
        model: model,
        effort: effort,
        permissionMode: permissionMode,
        fastMode: fastMode,
        state: state,
        generation: generation,
        mode: _BlockingTurnMode(acceptance: acceptance),
        isSynthetic: isSynthetic,
      ),
    );
    return acceptance.future;
  }

  /// Removes the user prompt [beforeMessageId] and everything after it from
  /// the idle session's conversation, then queues [parts] in its place exactly
  /// like [enqueueTurn].
  ///
  /// Claude Code has no live rewind, so the session's process is replaced by
  /// one resumed at the prompt's parent entry. That process holds the cut in
  /// memory and parents the next record to it; the transcript changes only
  /// when the prompt is written. Every refusal therefore comes before
  /// acceptance and leaves the conversation as it was: a prompt with no
  /// resumable entry, or a CLI without `--resume-session-at`, throws
  /// [PluginBranchPointUnavailableException]. Later respawns use plain
  /// `--resume`, which follows the new leaf.
  Future<void> rewindAndEnqueueTurn({
    required String? accountId,
    required String sessionId,
    required String directory,
    required String beforeMessageId,
    required List<PluginPromptPart> parts,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required String promptId,
    required String? displayText,
    required int attachmentCount,
  }) async {
    const operation = "rewindAndSendPrompt";
    if (_disposed) throw StateError("Claude session service is disposed");
    // Read before the transcript lookup, so a deletion meanwhile is noticed.
    final existing = _turns[sessionId];
    final entryUuid = switch (await _transcripts.rewindPointBefore(sessionId: sessionId, messageId: beforeMessageId)) {
      ClaudeRewindEntry(:final entryUuid) => entryUuid,
      ClaudeRewindUnavailable(:final reason) => throw PluginBranchPointUnavailableException(
        operation: operation,
        userFacingReason: switch (reason) {
          ClaudeRewindRefusal.notOnActiveBranch => "This message is no longer in the Claude Code conversation.",
          ClaudeRewindRefusal.firstMessage => "Claude Code can't edit the first message in place.",
          ClaudeRewindRefusal.mergedIntoEarlier =>
            "Claude Code read this message together with the one before it. Edit the earlier one instead.",
          ClaudeRewindRefusal.beforeCompaction =>
            "Claude Code compacted the conversation after this message, so it can't be edited.",
        },
        cause: null,
      ),
    };
    if (_disposed || (existing != null && !identical(_turns[sessionId], existing))) {
      throw StateError("Claude session $sessionId closed before it could be rewound");
    }
    final state = _turns.putIfAbsent(sessionId, _SessionTurnState.new);
    // The bridge rewinds only idle sessions; a wakeup or task that started
    // since, or a shell left running, must not be torn down under the user.
    if (state.keepsProcess || state.aborting != null) {
      throw const PluginOperationException(operation: operation, statusCode: 409, message: "session is busy");
    }
    final entry = _QueuedPrompt(
      id: promptId,
      displayText: displayText,
      command: null,
      attachmentCount: attachmentCount,
      createdAt: _clock.now().millisecondsSinceEpoch,
      hold: null,
    );
    // The edited prompt goes out ahead of busy, as in [enqueueTurn], so a
    // client never counts the respawn's work from a message the edit removes.
    // It is queued at the front: anything queued later arrived after it.
    state.queue.insert(0, entry);
    _emitQueueUpdate(sessionId: sessionId, state: state);
    // The edited prompt's turn starts now: the session is busy, so a second
    // rewind is refused and an armed idle reap cannot end the respawned process.
    _beginTurnAccounting(sessionId: sessionId, state: state);
    final generation = state.generation;
    final respawn = state.dispatchTail.then((_) async {
      final reaping = _teardownsBySession[sessionId];
      if (reaping != null) await reaping;
      if (_disposed || !identical(_turns[sessionId], state)) {
        throw StateError("Claude session $sessionId closed before it could be rewound");
      }
      await _processes.resumeAt(
        accountId: accountId,
        sessionId: sessionId,
        directory: directory,
        entryUuid: entryUuid,
        model: model,
        effort: effort,
        permissionMode: _approvals.permissionModeFor(sessionId: sessionId, requested: permissionMode),
        fastMode: fastMode,
        allowedTools: _approvals.allowedToolsForSession(sessionId: sessionId),
      );
    });
    // The edited prompt takes the chain slot right after the respawn, so a
    // send that arrives meanwhile cannot reach the process first.
    final mode = _QueuedTurnMode(entry: entry);
    state.dispatchTail = respawn.then(
      (_) => _dispatchTurn(
        accountId: accountId,
        sessionId: sessionId,
        directory: directory,
        createNew: false,
        parts: parts,
        model: model,
        effort: effort,
        permissionMode: permissionMode,
        fastMode: fastMode,
        state: state,
        generation: generation,
        mode: mode,
        // Only the user edits a message.
        isSynthetic: false,
      ),
      // The caller receives the respawn's failure below.
      onError: (Object _) {},
    );
    try {
      await respawn;
    } on Object catch (error) {
      _settleQueuedEntry(sessionId: sessionId, state: state, mode: mode);
      _finish(sessionId: sessionId, state: state, outcome: null);
      if (error is ClaudeRewindUnsupportedException) {
        throw PluginBranchPointUnavailableException(
          operation: operation,
          userFacingReason: "This Claude Code version can't edit messages from Sesori.",
          cause: error,
        );
      }
      rethrow;
    }
  }

  /// Creates root session [forkSessionId] whose conversation is
  /// [sessionId]'s through the turn whose last shown message is
  /// [throughMessageId], by writing its transcript. The fork then resumes like
  /// any session on its first prompt.
  ///
  /// The origin's process and queue are never touched, so a later turn may run
  /// meanwhile. A point the transcript cannot cut at, or an origin with no
  /// transcript, throws [PluginBranchPointUnavailableException] before
  /// anything is written.
  Future<void> forkSession({
    required String sessionId,
    required String throughMessageId,
    required String forkSessionId,
  }) async {
    if (_disposed) throw StateError("Claude session service is disposed");
    final result = await _transcripts.forkTranscript(
      sessionId: sessionId,
      throughMessageId: throughMessageId,
      forkSessionId: forkSessionId,
    );
    if (result case ClaudeForkUnavailable(:final reason)) {
      throw PluginBranchPointUnavailableException(
        operation: "forkSession",
        userFacingReason: switch (reason) {
          ClaudeForkRefusal.transcriptMissing => ClaudeSessionService.forkTranscriptMissingReason,
          ClaudeForkRefusal.notOnActiveBranch => "This message is no longer in the Claude Code conversation.",
        },
        cause: null,
      );
    }
  }

  /// Why a session whose conversation Claude Code no longer has cannot fork.
  static const String forkTranscriptMissingReason = "Claude Code no longer has this conversation.";

  void _beginTurnAccounting({required String sessionId, required _SessionTurnState state}) {
    _retryStatuses.remove(sessionId);
    state.pending++;
    state.idleGeneration++;
    if (state.pending == 1) {
      _workState.set(PluginWorkState.busy);
      _emit(BridgeSseSessionStatus(sessionID: sessionId, status: const PluginSessionStatus.busy()));
      _emit(const BridgeSseProjectUpdated());
    }
  }

  Future<void> _dispatchTurn({
    required String? accountId,
    required String sessionId,
    required String directory,
    required bool createNew,
    required List<PluginPromptPart> parts,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required _SessionTurnState state,
    required int generation,
    required _TurnMode mode,
    required bool isSynthetic,
  }) async {
    if (!_isCurrent(sessionId: sessionId, state: state, generation: generation) ||
        _isCancelled(mode: mode, state: state)) {
      mode.settleUnaccepted();
      return _finish(sessionId: sessionId, state: state, outcome: null);
    }
    try {
      final aborting = state.aborting?.future;
      if (aborting != null) await aborting;
      if (!_isCurrent(sessionId: sessionId, state: state, generation: generation) ||
          _isCancelled(mode: mode, state: state)) {
        mode.settleUnaccepted();
        return _finish(sessionId: sessionId, state: state, outcome: null);
      }
      if (_requiresTurnBoundary(
        sessionId: sessionId,
        model: model,
        effort: effort,
        permissionMode: _approvals.permissionModeFor(sessionId: sessionId, requested: permissionMode),
        fastMode: fastMode,
        mode: mode,
      )) {
        final selfStartedTurn = state.selfStartedTurn?.future;
        await Future.wait([
          ...state.settlements,
          ?selfStartedTurn,
        ]);
      }
      if (!_isCurrent(sessionId: sessionId, state: state, generation: generation) ||
          _isCancelled(mode: mode, state: state)) {
        mode.settleUnaccepted();
        return _finish(sessionId: sessionId, state: state, outcome: null);
      }
      final modelBefore = _processes.appliedSelection(sessionId: sessionId)?.model;
      for (var attempt = 1; ; attempt++) {
        try {
          await _processes.ensureResident(
            accountId: accountId,
            sessionId: sessionId,
            directory: directory,
            createNew: createNew,
            purpose: ClaudeProcessPurpose.session,
            model: model,
            effort: effort,
            // Read again here: an Always answered during the boundary wait counts.
            permissionMode: _approvals.permissionModeFor(sessionId: sessionId, requested: permissionMode),
            fastMode: fastMode,
            allowedTools: _approvals.allowedToolsForSession(sessionId: sessionId),
          );
          if (attempt > 1 && _retryStatuses.remove(sessionId) != null) {
            _emit(BridgeSseSessionStatus(sessionID: sessionId, status: const PluginSessionStatus.busy()));
          }
          break;
        } on ClaudeKeychainLockedException catch (error) {
          // Whoever creates a session waits for its first turn's answer.
          if (mode is _BlockingTurnMode) rethrow;
          await _waitForUnlock(sessionId: sessionId, state: state, message: error.waitingMessage, attempt: attempt);
          if (!_isCurrent(sessionId: sessionId, state: state, generation: generation) ||
              _isCancelled(mode: mode, state: state)) {
            mode.settleUnaccepted();
            return _finish(sessionId: sessionId, state: state, outcome: null);
          }
        }
      }
      // The process sends no new reading for a model change, so the old model's own limit would count for the new one.
      final isModelChange = model != null && model != modelBefore;
      if (isModelChange && state.lastRateLimit?.info.rateLimitType.limitedModel != null) state.lastRateLimit = null;
      // Turn off can land while that relaunches the process in accept-edits,
      // after the mode above was read: leave it now that the grant is gone.
      await _processes.switchPermissionMode(
        sessionId: sessionId,
        from: ClaudePermissionMode.acceptEdits,
        to: _approvals.permissionModeFor(sessionId: sessionId, requested: permissionMode),
      );
      final mayHandOver = await mode.mayHandOver();
      if (!mayHandOver ||
          !_isCurrent(sessionId: sessionId, state: state, generation: generation) ||
          _isCancelled(mode: mode, state: state)) {
        mode.settleUnaccepted();
        _settleQueuedEntry(sessionId: sessionId, state: state, mode: mode);
        return _finish(sessionId: sessionId, state: state, outcome: null);
      }
      final dispatch = _processes.sendTurn(
        sessionId: sessionId,
        parts: parts,
        promptId: mode.replayPromptId,
        echoAtOnce: mode.echoesAtOnce,
        keptPromptId: mode.keptPromptId,
        isSynthetic: isSynthetic,
      );
      final isSteering = state.selfStartedTurn != null || state.settlements.isNotEmpty;
      switch (mode) {
        case _BlockingTurnMode(:final acceptance):
          if (!acceptance.isCompleted) acceptance.complete();
        case _QueuedTurnMode(:final entry):
          entry.dispatched = true;
          final echoedAtOnce = isSynthetic && mode.replayPromptId != null;
          unawaited(
            dispatch.reachesAgent.then((reach) {
              entry.settleReach(reach: reach);
              // Its row came from the bridge's own echo; the agent never read
              // it, and the bridge sends it again as a new row.
              final resent = switch (reach) {
                PluginSesoriPromptReach.read || PluginSesoriPromptReach.uncertain => false,
                PluginSesoriPromptReach.dropped || PluginSesoriPromptReach.failed => true,
              };
              if (resent && echoedAtOnce) {
                _emit(
                  BridgeSseMessageRemoved(sessionID: sessionId, messageID: dispatch.messageId, isUnreadNotice: true),
                );
              }
            }),
          );
          _emitQueueUpdate(sessionId: sessionId, state: state);
          if (!_dispatches.isClosed) {
            _dispatches.add(
              ClaudeTurnDispatched(
                sessionId: sessionId,
                directory: directory,
                promptId: entry.id,
                messageId: dispatch.messageId,
                displayText: entry.displayText,
                command: entry.command,
                isSteering: isSteering,
              ),
            );
          }
      }
      late final Future<void> settlement;
      settlement = _settleDispatchedTurn(
        sessionId: sessionId,
        state: state,
        generation: generation,
        mode: mode,
        outcome: dispatch.outcome,
        isSynthetic: isSynthetic,
      ).whenComplete(() => state.settlements.remove(settlement));
      state.settlements.add(settlement);
      unawaited(settlement);
    } on Object catch (error, stack) {
      _failTurn(
        sessionId: sessionId,
        state: state,
        generation: generation,
        mode: mode,
        error: error,
        stack: stack,
        isSynthetic: isSynthetic,
      );
    }
  }

  /// Shows [message] in the chat until the turn gets another try, in
  /// [_unlockRecheck] or once the user stops or cancels it.
  Future<void> _waitForUnlock({
    required String sessionId,
    required _SessionTurnState state,
    required String message,
    required int attempt,
  }) async {
    if (attempt == 1) Log.i("[claude] $sessionId waits for the keychain to be unlocked");
    final status = PluginSessionStatus.retry(
      attempt: attempt,
      message: message,
      next: _clock.now().add(_unlockRecheck).millisecondsSinceEpoch,
    );
    recordRetryStatus(sessionId: sessionId, status: status);
    _emit(BridgeSseSessionStatus(sessionID: sessionId, status: status));
    final wait = state.unlockWait = Completer<void>();
    await Future.any([_clock.delay(duration: _unlockRecheck), wait.future]);
    state.unlockWait = null;
  }

  static const Duration _unlockRecheck = Duration(seconds: 30);

  bool _requiresTurnBoundary({
    required String sessionId,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required _TurnMode mode,
  }) {
    if (mode is _QueuedTurnMode && mode.entry.command != null) return true;
    final applied = _processes.appliedSelection(sessionId: sessionId);
    // A prompt that names no model keeps the one the process runs.
    return applied != null &&
        ((model != null && applied.model != model) ||
            applied.effort != effort ||
            applied.permissionMode != permissionMode ||
            applied.fastMode != fastMode);
  }

  Future<void> _settleDispatchedTurn({
    required String sessionId,
    required _SessionTurnState state,
    required int generation,
    required _TurnMode mode,
    required Future<ClaudeTurnOutcome> outcome,
    required bool isSynthetic,
  }) async {
    try {
      final settled = await outcome;
      _settleQueuedEntry(sessionId: sessionId, state: state, mode: mode);
      if (!_isCurrent(sessionId: sessionId, state: state, generation: generation)) {
        return _finish(sessionId: sessionId, state: state, outcome: null);
      }
      _finish(sessionId: sessionId, state: state, outcome: settled);
    } on Object catch (error, stack) {
      _failTurn(
        sessionId: sessionId,
        state: state,
        generation: generation,
        mode: mode,
        error: error,
        stack: stack,
        isSynthetic: isSynthetic,
      );
    }
  }

  void _failTurn({
    required String sessionId,
    required _SessionTurnState state,
    required int generation,
    required _TurnMode mode,
    required Object error,
    required StackTrace stack,
    required bool isSynthetic,
  }) {
    // A first turn not yet accepted hands the error to its caller instead.
    final callerTakesError = switch (mode) {
      _BlockingTurnMode(:final acceptance) => !acceptance.isCompleted,
      _QueuedTurnMode() => false,
    };
    // Read before the entry is settled: a prompt the user cancelled ends silently.
    final cancelled = _isCancelled(mode: mode, state: state);
    mode.settleError(error: error, stack: stack);
    _settleQueuedEntry(sessionId: sessionId, state: state, mode: mode);
    if (!cancelled && _isCurrent(sessionId: sessionId, state: state, generation: generation)) {
      Log.w("[claude] queued turn failed for $sessionId", error, stack);
      if (!callerTakesError) _turnFailures.add((sessionId: sessionId, cause: error, isSynthetic: isSynthetic));
      _finish(sessionId: sessionId, state: state, outcome: const ClaudeTurnFailed());
    } else {
      _finish(sessionId: sessionId, state: state, outcome: null);
    }
  }

  /// A cancelled queued entry was already removed from the queue; its chained
  /// link must settle without dispatching.
  bool _isCancelled({required _TurnMode mode, required _SessionTurnState state}) =>
      mode is _QueuedTurnMode && !state.queue.contains(mode.entry) && !mode.entry.dispatched;

  /// Removes a queued entry that never became a visible message (interrupt or
  /// failure between dispatch and echo, or a dispatch that threw).
  void _settleQueuedEntry({required String sessionId, required _SessionTurnState state, required _TurnMode mode}) {
    if (mode is! _QueuedTurnMode) return;
    // A deleted/reset session already dropped this state; a stale turn must
    // not publish queue updates after BridgeSseSessionDeleted.
    if (!identical(_turns[sessionId], state)) return;
    if (!state.queue.contains(mode.entry)) return;
    state.queue.remove(mode.entry);
    _emitQueueUpdate(sessionId: sessionId, state: state);
  }

  /// Answers [question] beside whatever the session is doing.
  ///
  /// A resident process is asked as is. Making it resident again would
  /// reapply the turn selection, and an effort change tears the process down,
  /// killing a running main turn. A session with no process is resumed with no
  /// selection, which answers from the resumed conversation (verified on CLI
  /// 2.1.322). That resume runs in the dispatch chain, so a prompt sent
  /// meanwhile still applies its own selection afterwards; if that restarts
  /// the process, this ask fails and the user can retry. A pending idle reap
  /// waits until the ask ends and is then rearmed, so it neither ends the
  /// process under the ask nor leaves a process resumed for it running.
  Future<PluginSideAnswer> askSideQuestion({
    required String? accountId,
    required String sessionId,
    required String directory,
    required String question,
    required List<PluginSideExchange> history,
  }) async {
    if (_disposed) throw StateError("Claude session service is disposed");
    final state = _turns.putIfAbsent(sessionId, _SessionTurnState.new);
    state.idleGeneration++;
    try {
      // An account session is checked in the dispatch chain, where a replaced sign-in is resumed afresh.
      if (!_processes.isResident(sessionId: sessionId) || accountId != null) {
        await _resumeWithoutTurn(accountId: accountId, sessionId: sessionId, directory: directory, state: state);
      }
      return await _processes.sendSideQuestion(sessionId: sessionId, question: question, history: history);
    } finally {
      if (identical(_turns[sessionId], state) && !state.keepsProcess && _processes.isResident(sessionId: sessionId)) {
        _scheduleIdleReap(sessionId: sessionId, state: state);
      }
    }
  }

  /// Makes [sessionId]'s process resident without a turn, resumed with no
  /// selection as for a side question, and arms the idle reap afresh, so the
  /// process stays up for one idle timeout from now and then ends like any
  /// idle process.
  Future<void> startProcess({
    required String? accountId,
    required String sessionId,
    required String directory,
  }) async {
    if (_disposed) throw StateError("Claude session service is disposed");
    final state = _turns.putIfAbsent(sessionId, _SessionTurnState.new);
    try {
      // An account session is checked in the dispatch chain, where a replaced sign-in is resumed afresh.
      if (!_processes.isResident(sessionId: sessionId) || accountId != null) {
        await _resumeWithoutTurn(accountId: accountId, sessionId: sessionId, directory: directory, state: state);
      }
    } finally {
      if (identical(_turns[sessionId], state) && !state.keepsProcess && _processes.isResident(sessionId: sessionId)) {
        _scheduleIdleReap(sessionId: sessionId, state: state);
      }
    }
  }

  /// A missing process, or an idle one on a replaced sign-in, is resumed;
  /// [ClaudeSessionProcessRepository.ensureResident] then replaces the latter.
  Future<bool> _needsResume({required String sessionId, required String? accountId}) async =>
      !_processes.isResident(sessionId: sessionId) ||
      await _processes.runsOnStaleSignIn(sessionId: sessionId, accountId: accountId);

  Future<void> _resumeWithoutTurn({
    required String? accountId,
    required String sessionId,
    required String directory,
    required _SessionTurnState state,
  }) async {
    final residency = state.dispatchTail.then((_) async {
      // Like a turn, the resume waits out an abort's teardown, and a session
      // deleted or disposed meanwhile is not brought back.
      final aborting = state.aborting?.future;
      if (aborting != null) await aborting;
      if (_disposed || !identical(_turns[sessionId], state)) {
        throw StateError("Claude session $sessionId closed before it could be resumed");
      }
      if (!await _needsResume(sessionId: sessionId, accountId: accountId)) return;
      await _processes.ensureResident(
        accountId: accountId,
        sessionId: sessionId,
        directory: directory,
        createNew: false,
        purpose: ClaudeProcessPurpose.session,
        model: null,
        effort: null,
        permissionMode: null,
        fastMode: false,
        allowedTools: _approvals.allowedToolsForSession(sessionId: sessionId),
      );
    });
    // The asker awaits [residency] and receives its failure; the chain only
    // needs to continue past it.
    state.dispatchTail = residency.catchError((Object _) {});
    await residency;
  }

  /// Stops the session's work with the given sub-agent scope.
  ///
  /// `confirm` is refused while typed sub-agents run, with no side effect, so
  /// the caller can ask the user. `keep` leaves the process resident so its
  /// tasks continue and their notifications wake the main agent as usual — but
  /// only while no main turn runs, because the CLI's interrupt would stop the
  /// sub-agents too; `stop`, and `keep` during a live main turn or with
  /// nothing resident, interrupts and tears the process down, cancelling every
  /// task with it.
  Future<PluginAbortResult> abort({required String sessionId, required PluginAbortSubAgentPolicy subAgents}) =>
      _abort(sessionId: sessionId, subAgents: subAgents);

  /// With `stopResumable`, a process with running sub-agents ends without
  /// the CLI's `interrupt`: that counts as the user stopping them, so the CLI
  /// refuses to resume them later ("was stopped and won't be resumed").
  /// Without it they can go on in the next process, and the CLI tells them
  /// which command was cut off (verified on 2.1.353).
  Future<PluginAbortResult> _abort({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
  }) async {
    final state = _turns[sessionId];
    if (state == null) return const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
    final activeAbort = state.aborting;
    if (activeAbort != null) {
      // The in-flight abort may have kept work this caller wants stopped; run
      // the requested scope once its fence releases.
      await activeAbort.future;
      return await _abort(sessionId: sessionId, subAgents: subAgents);
    }
    final runningSubAgents = state.runningTaskIds.values.where((type) => type == ClaudeTaskType.subAgent).length;
    if (subAgents == PluginAbortSubAgentPolicy.confirm && runningSubAgents > 0) {
      return PluginAbortRejectedSubAgentsRunning(
        runningSubAgentCount: runningSubAgents,
        mainAgentRunning: state.pending > 0 || state.selfStartedTurn != null,
        mainAgentOnlySupported: false,
      );
    }
    // A shell left running after the turn is stopped too, as when an archive
    // stops a session with nothing else running.
    if (!state.keepsProcess) {
      _approvals.cancelForSession(sessionId: sessionId);
      return const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
    }
    // The CLI's only stop primitive, `interrupt`, also stops background agents
    // (observed on 2.1.257), so sub-agents can be kept only when no main turn
    // needs interrupting; a `keep` during a live main turn is refused so the
    // caller learns the scope cannot be honored instead of losing the work.
    final keepTasks = subAgents == PluginAbortSubAgentPolicy.keep && runningSubAgents > 0;
    if (keepTasks && (state.pending > 0 || state.selfStartedTurn != null)) {
      return PluginAbortRejectedSubAgentsRunning(
        runningSubAgentCount: runningSubAgents,
        mainAgentRunning: true,
        mainAgentOnlySupported: false,
      );
    }
    final aborting = Completer<void>();
    state.aborting = aborting;
    state.quotaCandidate = null;
    try {
      state.generation++;
      state.idleGeneration++;
      state.endUnlockWait();
      if (state.queue.isNotEmpty) {
        // Never written to the CLI, even when the process was still starting:
        // its dispatch then fails, which would otherwise count it as read.
        for (final entry in state.queue) {
          if (!entry.dispatched) entry.settleReach(reach: PluginSesoriPromptReach.dropped);
        }
        state.queue.clear();
        _emitQueueUpdate(sessionId: sessionId, state: state);
      }
      if (keepTasks) {
        // Nothing to interrupt: the main agent is idle and only background tasks
        // run. The process stays resident for them, pending approvals are left
        // alone (a kept sub-agent may be waiting on one), and the running set
        // keeps the session busy until the tasks report and wake the main agent.
        return const PluginAbortAccepted(workKept: true, subAgentsHandled: false);
      }
      _approvals.cancelForSession(sessionId: sessionId);
      // Teardown kills the CLI's in-process wakeup timer, and `--resume` does
      // not rearm it, so a pending wakeup cannot survive an abort.
      state.wakeupAt = null;
      try {
        if (subAgents != PluginAbortSubAgentPolicy.stopResumable || runningSubAgents == 0) {
          await _processes.interrupt(
            sessionId: sessionId,
            selfStartedTurnEnd: state.selfStartedTurn?.future,
          );
        }
      } on Object catch (error, stack) {
        Log.w("[claude] interrupt failed for $sessionId", error, stack);
      } finally {
        // Claude can emit recovery/meta turns after an acknowledged interrupt.
        // Resume from the persisted transcript in a fresh process instead of
        // allowing that transport backlog to enter the next user turn.
        await _processes.teardown(sessionId: sessionId);
      }
      // Read after the interrupt: a turn that settled while it waited has
      // already sent its idle.
      final wasBusy = state.isBusy;
      state.forgetAllTasks();
      if (identical(_turns[sessionId], state)) {
        _completeSelfStartedTurn(state: state);
        _settleIdle(sessionId: sessionId, state: state, wasBusy: wasBusy);
      }
      return const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
    } finally {
      if (identical(state.aborting, aborting)) state.aborting = null;
      if (!aborting.isCompleted) aborting.complete();
    }
  }

  /// Ends all work because the bridge or the plugin stops, not the user, so
  /// sub-agents stay resumable.
  Future<Set<String>> interruptActiveWork({required Duration budget}) {
    return () async {
      final activeSessionIds = <String>{
        for (final entry in _turns.entries)
          if (entry.value.keepsProcess) entry.key,
      };
      if (activeSessionIds.isEmpty) return const <String>{};
      await Future.wait([
        for (final sessionId in activeSessionIds)
          _abort(sessionId: sessionId, subAgents: PluginAbortSubAgentPolicy.stopResumable),
      ]);
      if (currentWorkState != PluginWorkState.idle) {
        await workState.firstWhere((state) => state == PluginWorkState.idle);
      }
      return Set<String>.unmodifiable(activeSessionIds);
    }().timeout(budget);
  }

  /// Ends the accept-edits grant from Always on a file edit, so the next edit
  /// asks again. A process in accept-edits leaves it first, at once even
  /// mid-turn. If that fails, the grant stays and the error reaches the
  /// caller, so Turn off can be tried again.
  Future<void> stopAcceptingEdits({required String sessionId}) async {
    if (!_approvals.acceptsEdits(sessionId: sessionId)) return;
    await _processes.switchPermissionMode(
      sessionId: sessionId,
      from: ClaudePermissionMode.acceptEdits,
      to: ClaudePermissionMode.standard,
    );
    _approvals.stopAcceptingEdits(sessionId: sessionId);
  }

  Future<void> deleteSession({required String sessionId}) async {
    final state = _turns.remove(sessionId);
    if (state != null) {
      state.generation++;
      state.idleGeneration++;
      state.endUnlockWait();
      _completeSelfStartedTurn(state: state);
    }
    _retryStatuses.remove(sessionId);
    _approvals.forgetSession(sessionId: sessionId);
    final existingTeardown = _teardownsBySession[sessionId];
    if (existingTeardown != null) await existingTeardown;
    await _processes.teardown(sessionId: sessionId);
    _processes.forgetSession(sessionId: sessionId);
    _syncWorkState();
  }

  Future<void> dispose() => _disposeFuture ??= _dispose();

  Future<void> _dispose() async {
    _disposed = true;
    for (final state in _turns.values) {
      state.generation++;
      state.idleGeneration++;
      state.endUnlockWait();
      _completeSelfStartedTurn(state: state);
    }
    await _subscriptions.cancel();
    _approvals.dispose();
    await _processes.dispose();
    await _inFlightTeardowns.drain();
    await _events.close();
    await _dispatches.close();
    await _turnFailures.close();
    await _workState.close();
  }

  bool _isCurrent({required String sessionId, required _SessionTurnState state, required int generation}) =>
      !_disposed && identical(_turns[sessionId], state) && state.generation == generation;

  void _finish({required String sessionId, required _SessionTurnState state, required ClaudeTurnOutcome? outcome}) {
    _retryStatuses.remove(sessionId);
    if (state.pending > 0) state.pending--;
    if (!identical(_turns[sessionId], state)) return;
    if (outcome is ClaudeTurnExited && !identical(outcome, state.reportedExit)) {
      state.reportedExit = outcome;
      _turnFailures.add((sessionId: sessionId, cause: outcome, isSynthetic: false));
    }
    if (outcome is ClaudeTurnFailed || outcome is ClaudeTurnExited) _emit(BridgeSseSessionError(sessionID: sessionId));
    _settleIdle(sessionId: sessionId, state: state, wasBusy: true);
  }

  /// Settles the session once a turn or task ended: publishes idle when no
  /// turn is left in progress, and arms the reap once nothing keeps the
  /// process either. Idle goes out only when [wasBusy], so a shell that ends
  /// after its turn already settled does not end that turn a second time.
  void _settleIdle({required String sessionId, required _SessionTurnState state, required bool wasBusy}) {
    if (state.isBusy) {
      // Background work remains, so the session stays busy, but the summary
      // may have changed: the main agent may have stopped, and sub-agents the
      // ended turn launched now count as running children.
      _emit(const BridgeSseProjectUpdated());
      return;
    }
    // The summary goes out first: it lists the shells the ended turn left
    // running, so a client turns the working row into their row instead of
    // dropping it and bringing theirs back a moment later.
    _emit(const BridgeSseProjectUpdated());
    if (wasBusy) _emit(BridgeSseSessionIdle(sessionID: sessionId));
    _syncWorkState();
    if (!state.keepsProcess) _scheduleIdleReap(sessionId: sessionId, state: state);
  }

  void _handleIdleTimeoutChange(Duration? _) {
    if (_disposed) return;
    for (final entry in _turns.entries) {
      final state = entry.value;
      if (state.keepsProcess ||
          state.aborting != null ||
          !_processes.isResident(sessionId: entry.key) ||
          _teardownsBySession.containsKey(entry.key)) {
        continue;
      }
      _scheduleIdleReap(sessionId: entry.key, state: state);
    }
  }

  void _scheduleIdleReap({required String sessionId, required _SessionTurnState state}) {
    final generation = ++state.idleGeneration;
    final idleTimeout = _resolveIdleTimeout();
    if (idleTimeout == null) return;
    unawaited(() async {
      while (true) {
        await _clock.delay(duration: idleTimeout);
        if (_disposed ||
            !identical(_turns[sessionId], state) ||
            state.keepsProcess ||
            state.idleGeneration != generation) {
          return;
        }
        final wakeupAt = state.wakeupAt;
        if (wakeupAt == null) break;
        // Teardown would silently kill the CLI's in-process wakeup timer, so
        // keep the process resident until the wakeup fires (the fired turn
        // rearms this reap). A wakeup that never fires — the loop ended
        // without a frame the bridge observed — stops deferring one idle
        // timeout past its fire time instead of pinning the process forever.
        if (_clock.now().isAfter(wakeupAt.add(idleTimeout))) break;
      }
      await _tearDownIdle(sessionId: sessionId, state: state, generation: generation);
    }());
  }

  /// Ends [sessionId]'s idle resident process now, as the idle reap would, so
  /// the next turn resumes it in a fresh process that lists its MCP tools
  /// again. Keeps a process that holds a turn, a queued prompt, a task or a
  /// pending wakeup, all of which live only inside it, and one an abort
  /// already ends. Never throws.
  Future<PluginSessionRelease> releaseProcess({required String sessionId}) async {
    if (_disposed || !_processes.isResident(sessionId: sessionId)) return PluginSessionRelease.notHeld;
    // A reap already ends it.
    if (_teardownsBySession.containsKey(sessionId)) return PluginSessionRelease.released;
    final state = _turns[sessionId];
    if (state != null &&
        (state.keepsProcess || state.aborting != null || state.wakeupAt != null || state.queue.isNotEmpty)) {
      Log.i("[claude] kept the process of $sessionId on release: it holds work");
      return PluginSessionRelease.kept;
    }
    // Moving the generation on disarms the idle reap this release replaces.
    final generation = state == null ? 0 : ++state.idleGeneration;
    try {
      await _tearDownIdle(sessionId: sessionId, state: state, generation: generation);
      return PluginSessionRelease.released;
    } on Object catch (error, stackTrace) {
      // The teardown took the process off the resident list before it
      // failed, so the next turn starts a fresh one either way.
      Log.w("[claude] releasing the process of $sessionId failed", error, stackTrace);
      return PluginSessionRelease.released;
    }
  }

  /// Ends the idle [sessionId]'s process, and forgets [state] unless a turn
  /// or a newer reap claimed it meanwhile.
  Future<void> _tearDownIdle({
    required String sessionId,
    required _SessionTurnState? state,
    required int generation,
  }) async {
    final teardown = _processes.teardown(sessionId: sessionId);
    unawaited(_inFlightTeardowns.track(operation: teardown));
    _teardownsBySession[sessionId] = teardown;
    try {
      await teardown;
    } finally {
      if (identical(_teardownsBySession[sessionId], teardown)) {
        unawaited(_teardownsBySession.remove(sessionId));
      }
      if (state != null &&
          identical(_turns[sessionId], state) &&
          state.pending == 0 &&
          state.idleGeneration == generation) {
        _turns.remove(sessionId);
      }
    }
  }

  /// Busy while any process holds work a plugin stop would kill, a shell left
  /// running included.
  void _syncWorkState() =>
      _workState.set(_turns.values.any((state) => state.keepsProcess) ? PluginWorkState.busy : PluginWorkState.idle);

  void _emit(BridgeSseEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  void _emitQueueUpdate({required String sessionId, required _SessionTurnState state}) {
    _emit(
      BridgeSseQueuedPromptsUpdated(
        sessionID: sessionId,
        prompts: queuedPrompts(sessionId: sessionId),
      ),
    );
  }

  void recordRetryStatus({required String sessionId, required PluginSessionStatus status}) {
    if (_turns.containsKey(sessionId)) _retryStatuses[sessionId] = status;
  }

  void _handleProcessEvent(ClaudeSessionProcessEvent event) {
    switch (event) {
      case final ClaudeSessionProcessMessage event:
        _trackQuota(sessionId: event.sessionId, message: event.message);
        // Transition before arming: a frame that both begins a self-started
        // turn and carries a new `ScheduleWakeup` must keep the new schedule.
        _trackSelfStartedTurn(sessionId: event.sessionId, message: event.message);
        _trackRunningTasks(sessionId: event.sessionId, message: event.message);
        _trackWakeupSchedule(sessionId: event.sessionId, message: event.message);
        _settleRetry(sessionId: event.sessionId, message: event.message);
        switch (event.message) {
          case final ClaudeControlRequestMessage request:
            _approvals.handle(
              sessionId: event.sessionId,
              chatFolder: _processes.workingDirectory(sessionId: event.sessionId),
              message: request,
            );
          case ClaudeControlCancelRequestMessage(:final requestId?):
            _approvals.withdraw(sessionId: event.sessionId, requestId: requestId);
          case ClaudeCommandStartedMessage() ||
              ClaudeInitMessage() ||
              ClaudeCompactBoundaryMessage() ||
              ClaudeStatusMessage() ||
              ClaudeTaskStartedMessage() ||
              ClaudeTaskNotificationMessage() ||
              ClaudeApiRetryMessage() ||
              ClaudeAssistantMessage() ||
              ClaudeUserMessage() ||
              ClaudeStreamEventMessage() ||
              ClaudeResultMessage() ||
              ClaudeControlCancelRequestMessage() ||
              ClaudeControlResponseMessage() ||
              ClaudeRateLimitEventMessage() ||
              ClaudeIgnoredMessage() ||
              ClaudeUnknownMessage():
            break;
        }
      case ClaudeSessionProcessTurnUsage():
        break;
      case ClaudeSessionProcessExited():
        final state = _turns[event.sessionId];
        if (state != null) {
          state.quotaCandidate = null;
          // The next process may run on another account, and sends its own.
          state.lastRateLimit = null;
          // The wakeup timer and every resident task died with the process,
          // and `--resume` does not rearm or restart them.
          state.wakeupAt = null;
          final hadWork = state.selfStartedTurn != null || state.runningTaskIds.isNotEmpty;
          final wasBusy = state.isBusy;
          state.forgetAllTasks();
          _completeSelfStartedTurn(state: state);
          // Only work this exit ended may settle idle: the reap's own teardown
          // exits an already-idle session and must not rearm the reap.
          if (hadWork) _settleIdle(sessionId: event.sessionId, state: state, wasBusy: wasBusy);
        }
        _approvals.cancelForSession(sessionId: event.sessionId);
    }
  }

  /// Mirrors the resident process's running background tasks from its typed
  /// task frames. On a CLI without task frames the same ids arrive through the
  /// launching call's typed tool result and the `<task-notification>` text.
  void _trackRunningTasks({required String sessionId, required ClaudeStreamMessage message}) {
    final state = _turns[sessionId];
    if (state == null) return;
    switch (message) {
      case ClaudeTaskStartedMessage(taskId: final taskId?):
        state.runningTaskIds[taskId] = message.taskType;
        // A sub-agent's shell can outlive the sub-agent, so it stays tracked
        // for the process, but it is not the main agent's work.
        if (message.ownedBySubAgent) state.subAgentOwnedTaskIds.add(taskId);
        final command = switch (message.toolUseId) {
          final toolUseId? => state.commandsByToolUseId.remove(toolUseId),
          null => null,
        };
        if (message.taskType == ClaudeTaskType.command) {
          state.commandLaunches[taskId] = _CommandLaunch(
            command: command?.text,
            inBackground: command?.inBackground ?? false,
            startedAt: _clock.now(),
          );
        }
      case ClaudeTaskNotificationMessage(taskId: final taskId?):
        final wasBusy = state.isBusy;
        state.forgetTask(taskId: taskId);
        // A stopped task opens no wake-up turn; if it was the last work, the
        // session is idle now rather than at some later turn.
        _settleIdle(sessionId: sessionId, state: state, wasBusy: wasBusy);
      case ClaudeAssistantMessage():
        // Main- and sub-agent calls alike: a sub-agent's shell can outlive it.
        for (final toolUse in const ClaudeContentMapper().toolUses(content: message.message["content"])) {
          if (ClaudeShellCommandMapper.command(input: toolUse.input) case final command?) {
            state.commandsByToolUseId[toolUse.id] = (
              text: command,
              inBackground: ClaudeShellCommandMapper.runsInBackground(input: toolUse.input),
            );
          }
        }
      case ClaudeResultMessage():
        // A call's task starts before its result returns, so a command whose
        // task has not started by the turn's end never runs as a task.
        state.commandsByToolUseId.clear();
      case ClaudeUserMessage(parentToolUseId: null):
        final wasBusy = state.isBusy;
        switch (message.toolUseResult) {
          case ClaudeToolUseResultAsyncLaunched(:final agentId):
            state.runningTaskIds.putIfAbsent(agentId, () => ClaudeTaskType.subAgent);
          case ClaudeToolUseResultCompleted(agentId: final agentId?):
            state.forgetTask(taskId: agentId);
          case ClaudeToolUseResultCompleted() || ClaudeToolUseResultAbsent() || ClaudeToolUseResultUnknown():
            break;
        }
        for (final notification in message.taskNotifications) {
          state.forgetTask(taskId: notification.taskId);
        }
        if (message.taskNotifications.isNotEmpty) _settleIdle(sessionId: sessionId, state: state, wasBusy: wasBusy);
      case ClaudeInitMessage() ||
          ClaudeCompactBoundaryMessage() ||
          ClaudeStatusMessage() ||
          ClaudeTaskStartedMessage() ||
          ClaudeTaskNotificationMessage() ||
          ClaudeApiRetryMessage() ||
          ClaudeUserMessage() ||
          ClaudeStreamEventMessage() ||
          ClaudeControlRequestMessage() ||
          ClaudeControlCancelRequestMessage() ||
          ClaudeControlResponseMessage() ||
          ClaudeRateLimitEventMessage() ||
          ClaudeIgnoredMessage() ||
          ClaudeCommandStartedMessage() ||
          ClaudeUnknownMessage():
        break;
    }
  }

  /// Mirrors the CLI's pending `ScheduleWakeup` timer from the tool calls that
  /// arm and disarm it.
  ///
  /// The CLI clamps the requested delay, so [_SessionTurnState.wakeupAt] is a
  /// lower-bound estimate; the reap deferral adds the idle timeout as margin.
  void _trackWakeupSchedule({required String sessionId, required ClaudeStreamMessage message}) {
    if (message is! ClaudeAssistantMessage) return;
    final state = _turns[sessionId];
    if (state == null) return;
    for (final toolUse in const ClaudeContentMapper().toolUses(content: message.message["content"])) {
      if (toolUse case ClaudeMappedToolUseContentBlock(name: "ScheduleWakeup", :final Map<Object?, Object?> input)) {
        if (input["stop"] == true) {
          state.wakeupAt = null;
        } else if (input["delaySeconds"] case final num delaySeconds) {
          state.wakeupAt = _clock.now().add(Duration(seconds: delaySeconds.toInt()));
        }
      }
    }
  }

  void _trackQuota({required String sessionId, required ClaudeStreamMessage message}) {
    final state = _turns[sessionId];
    if (state != null && message is ClaudeRateLimitEventMessage) state.lastRateLimit = message;
    if (state == null || state.aborting != null) return;
    switch (message) {
      case ClaudeAssistantMessage(parentToolUseId: final String _) ||
          ClaudeUserMessage(parentToolUseId: final String _) ||
          ClaudeStreamEventMessage(parentToolUseId: final String _):
        return;
      case ClaudeAssistantMessage():
        state.quotaCandidate = _quotaMapper.map(
          message: message,
          lastRateLimit: state.lastRateLimit,
          observedAt: _clock.now(),
        );
      case ClaudeUserMessage() || ClaudeStreamEventMessage(eventType: ClaudeStreamEventType.messageStart):
        // Trailing frames close the current message; only a new message
        // supersedes its quota observation.
        state.quotaCandidate = null;
      case ClaudeResultMessage():
        final candidate = state.quotaCandidate;
        state.quotaCandidate = null;
        if (candidate != null &&
            message.isError &&
            message.terminalReason != ClaudeTerminalReason.abortedStreaming &&
            message.terminalReason != ClaudeTerminalReason.abortedTools) {
          _emit(BridgeSseSessionQuotaBlocked(sessionID: sessionId, interruption: candidate));
        }
      case ClaudeInitMessage() ||
          ClaudeCompactBoundaryMessage() ||
          ClaudeStatusMessage() ||
          ClaudeTaskStartedMessage() ||
          ClaudeTaskNotificationMessage() ||
          ClaudeApiRetryMessage() ||
          ClaudeStreamEventMessage() ||
          ClaudeControlRequestMessage() ||
          ClaudeControlCancelRequestMessage() ||
          ClaudeControlResponseMessage() ||
          ClaudeRateLimitEventMessage() ||
          ClaudeIgnoredMessage() ||
          ClaudeCommandStartedMessage() ||
          ClaudeUnknownMessage():
        break;
    }
  }

  /// Surfaces a turn the CLI started on its own — a fired `ScheduleWakeup` —
  /// as busy/idle exactly like an enqueued turn.
  ///
  /// Only frames that prove turn activity begin one: token stream, assistant
  /// content, a compaction (a wake-up turn that compacts first sends nothing
  /// else until it is done, minutes later), or the completion of a background
  /// task the main agent launched (the CLI follows it with a wake-up turn, so
  /// busy spans launch → task → wake-up without a transient idle). Bookkeeping
  /// frames (`init`, any other `status`, unknown types) do not, so post-turn stragglers cannot re-busy a session,
  /// and forwarded sub-agent frames do not either: they are task activity,
  /// already held by [_SessionTurnState.runningTaskIds]. Neither does a
  /// permission ask: the main agent's own follows its assistant frame, and
  /// one between turns is a background sub-agent's.
  void _trackSelfStartedTurn({required String sessionId, required ClaudeStreamMessage message}) {
    final state = _turns[sessionId];
    if (state == null) return;
    switch (message) {
      case ClaudeStreamEventMessage(parentToolUseId: final String _) ||
          ClaudeAssistantMessage(parentToolUseId: final String _):
        break;
      // A stopped task was killed (an interrupt, a stop_task); the CLI runs no
      // wake-up turn for it, so opening one here would pin the session busy.
      case ClaudeTaskNotificationMessage(status: ClaudeTaskStatus.stopped):
        break;
      // A sub-agent's own task, such as its background shell, reports back to
      // that sub-agent, not to the main agent: the CLI runs no main-agent
      // wake-up turn for it, so opening one would report the main agent
      // running until its next turn ends.
      case ClaudeTaskNotificationMessage(taskId: final taskId?) when state.subAgentOwnedTaskIds.contains(taskId):
        break;
      // A user frame carrying only such notifications (or none) is the same.
      case ClaudeUserMessage()
          when message.taskNotifications.every(
            (notification) =>
                notification.status == ClaudeTaskStatus.stopped ||
                state.subAgentOwnedTaskIds.contains(notification.taskId),
          ):
        break;
      case ClaudeStreamEventMessage() ||
          ClaudeAssistantMessage() ||
          ClaudeTaskNotificationMessage() ||
          ClaudeStatusMessage(isCompacting: true) ||
          ClaudeUserMessage():
        if (state.selfStartedTurn != null || state.pending > 0) return;
        state.selfStartedTurn = Completer<void>();
        // A live turn supersedes the pending-wakeup estimate that started it.
        state.wakeupAt = null;
        state.idleGeneration++;
        _workState.set(PluginWorkState.busy);
        _emit(BridgeSseSessionStatus(sessionID: sessionId, status: const PluginSessionStatus.busy()));
        _emit(const BridgeSseProjectUpdated());
      case ClaudeResultMessage():
        if (state.selfStartedTurn != null) _endSelfStartedTurn(sessionId: sessionId, state: state);
      case ClaudeInitMessage() ||
          ClaudeCompactBoundaryMessage() ||
          ClaudeStatusMessage() ||
          ClaudeTaskStartedMessage() ||
          ClaudeApiRetryMessage() ||
          ClaudeControlRequestMessage() ||
          ClaudeControlCancelRequestMessage() ||
          ClaudeControlResponseMessage() ||
          ClaudeRateLimitEventMessage() ||
          ClaudeIgnoredMessage() ||
          ClaudeCommandStartedMessage() ||
          ClaudeUnknownMessage():
        break;
    }
  }

  /// Returns a retrying session to busy as soon as its retried request streams
  /// output again. Only a new turn or the turn's end clears the status
  /// otherwise, so a recovered retry would stay visible for the whole turn.
  void _settleRetry({required String sessionId, required ClaudeStreamMessage message}) {
    if (message is! ClaudeStreamEventMessage && message is! ClaudeAssistantMessage) return;
    if (_retryStatuses.remove(sessionId) == null) return;
    _emit(BridgeSseSessionStatus(sessionID: sessionId, status: const PluginSessionStatus.busy()));
    _emit(const BridgeSseProjectUpdated());
  }

  void _endSelfStartedTurn({required String sessionId, required _SessionTurnState state}) {
    _completeSelfStartedTurn(state: state);
    _settleIdle(sessionId: sessionId, state: state, wasBusy: true);
  }

  void _completeSelfStartedTurn({required _SessionTurnState state}) {
    final turn = state.selfStartedTurn;
    state.selfStartedTurn = null;
    if (turn != null && !turn.isCompleted) turn.complete();
  }
}

/// How one chained turn reports acceptance and visibility.
sealed class const _TurnMode() {
  String? get replayPromptId;

  /// Whether the prompt is echoed as soon as it is written. Only a turn with
  /// no queued entry needs it: nothing else shows the prompt meanwhile.
  bool get echoesAtOnce;

  /// The id of the prompt when the bridge keeps it until the CLI has it.
  String? get keptPromptId;

  /// Asked right before the CLI gets the prompt: whether it may.
  Future<bool> mayHandOver();

  /// Settles a turn that was dropped before dispatch (stale generation or a
  /// cancelled queued entry).
  void settleUnaccepted();

  /// Settles a turn whose dispatch threw.
  void settleError({required Object error, required StackTrace stack});
}

/// A queued-entry turn accepted before dispatch.
final class const _QueuedTurnMode({required final _QueuedPrompt entry}) extends _TurnMode {
  @override
  String? get replayPromptId => entry.command == null ? entry.id : null;

  /// The queued entry shows the prompt until the CLI echoes it.
  @override
  bool get echoesAtOnce => false;

  @override
  String? get keptPromptId => entry.hold == null ? null : entry.id;

  @override
  Future<bool> mayHandOver() async => await entry.hold?.handOver() ?? true;

  /// Dropped unsent, as by a Stop: the CLI never read it.
  @override
  void settleUnaccepted() => entry.settleReach(reach: PluginSesoriPromptReach.dropped);

  /// Its process failed to start or resume, or its write failed: the CLI
  /// never read it.
  @override
  void settleError({required Object error, required StackTrace stack}) =>
      entry.settleReach(reach: PluginSesoriPromptReach.failed);
}

/// The blocking initial turn: acceptance completes only at dispatch.
final class const _BlockingTurnMode({required final Completer<void> acceptance}) extends _TurnMode {
  @override
  String? get replayPromptId => null;

  /// The opening prompt of a new process, which echoes it only once started.
  @override
  bool get echoesAtOnce => true;

  @override
  String? get keptPromptId => null;

  @override
  Future<bool> mayHandOver() async => true;

  @override
  void settleUnaccepted() {
    if (!acceptance.isCompleted) {
      acceptance.completeError(StateError("Claude turn was cancelled before acceptance"));
    }
  }

  @override
  void settleError({required Object error, required StackTrace stack}) {
    if (!acceptance.isCompleted) acceptance.completeError(error, stack);
  }
}
