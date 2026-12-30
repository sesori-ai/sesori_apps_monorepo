import "dart:async";
import "dart:collection";

import "package:rxdart/rxdart.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PendingOperations;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/pi_event.dart";
import "../api/models/pi_extension_ui_request.dart";
import "../api/models/pi_rpc_frame.dart";
import "../api/models/pi_session_history_dto.dart";
import "../api/pi_rpc_client.dart";
import "../repositories/mappers/pi_quota_interruption_mapper.dart";
import "../repositories/pi_session_catalog_repository.dart";
import "../repositories/pi_session_process_repository.dart";
import "../trackers/pi_turn_usage_tracker.dart";
import "pi_event_dispatcher.dart";
import "pi_extension_ui_service.dart";

final class const PiSessionBusyException({required final String sessionId}) implements Exception {
  @override
  String toString() => "Pi session is busy";
}

final class const PiTurnCancelledException({required final String sessionId}) implements Exception {
  @override
  String toString() => "Pi turn was cancelled";
}

enum _PiQueueState() {
  visible,
  released,
  cancelled,
}

final class _PiSessionTurnState({required final String initialDirectory}) {
  String directory = initialDirectory;

  /// Admitted turns waiting for their FIFO dispatch attempt.
  final List<_PiTurn> queue = [];

  /// Prompt commands accepted by Pi and governed by its current agent run.
  final List<_PiTurn> inFlight = [];

  /// The one turn currently connecting, selecting, or awaiting prompt acceptance.
  _PiTurn? active;
  Future<void>? idleReap;

  /// Non-null while a stop aborts and tears down the resident process. The
  /// session stays busy until it lands, and turns sent meanwhile wait here
  /// before establishing fresh residency.
  _PiAbort? aborting;
  PluginSessionStatus status = const PluginSessionStatus.idle();

  /// The current resident whose frames may outlive a bridge-admitted prompt.
  int? residentGeneration;
  bool agentRunning = false;

  /// Whether the current agent run already shows its failure, Pi's own or the
  /// bridge's: the run's turns then add no further failed row.
  bool runFailureShown = false;
  PluginQuotaInterruption? quotaCandidate;
  int generation = 0;
  int idleGeneration = 0;

  List<_PiTurn> get turns {
    final result = List<_PiTurn>.of(inFlight);
    final activeTurn = active;
    if (activeTurn != null) result.add(activeTurn);
    result.addAll(queue);
    return result;
  }

  bool get hasAdmittedWork => active != null || inFlight.isNotEmpty || queue.isNotEmpty;
  bool get hasWork => agentRunning || aborting != null || hasAdmittedWork;
}

sealed class _PiTurn({
  required final String promptId,
  required final PiPromptPayload payload,
  required final ({String providerID, String modelID})? model,
  required final PluginSessionVariant? variant,
  required final String? userVisibleText,
}) {
  /// Set for a prompt the bridge keeps until Pi has it.
  PluginPromptHold? hold;
  PiSessionConnection? connection;
  PiSessionSelection? effectiveSelection;
  bool promptDispatched = false;

  /// Whether Pi got it while no run was going, so it takes it at once.
  bool startsRun = false;
  bool userMessageEmitted = false;
  bool responseSucceeded = false;
  bool agentStarted = false;
  bool agentSettled = false;
  bool settlementObservedBeforeAcceptance = false;
  bool settled = false;
}

final class _PiInitialTurn({
  required super.promptId,
  required super.payload,
  required super.model,
  required super.variant,
  required super.userVisibleText,
}) extends _PiTurn;

final class _PiQueuedPromptTurn({
  required super.promptId,
  required super.payload,
  required super.model,
  required super.variant,
  required super.userVisibleText,
  required final String? text,
  required final int attachmentCount,
  required final int createdAt,
}) extends _PiTurn {
  _PiQueueState queueState = _PiQueueState.visible;

  /// Whether the agent reads the prompt; see [PiSessionService.sesoriPromptReachesAgent].
  final Completer<PluginSesoriPromptReach> reachesAgent = Completer<PluginSesoriPromptReach>();

  void settleReach({required PluginSesoriPromptReach reach}) {
    if (!reachesAgent.isCompleted) reachesAgent.complete(reach);
  }

  /// Settles a prompt Pi has not echoed with [reach], unless Pi was starting a
  /// run with it: Pi may then have it without having said so. One written into
  /// a running turn waits in Pi's queue, which ends unread with the run.
  void settleUnechoed({required PluginSesoriPromptReach reach}) => settleReach(
    reach: hold != null && startsRun ? PluginSesoriPromptReach.uncertain : reach,
  );

  PluginQueuedPrompt get presentation => PluginQueuedPrompt(
    id: promptId,
    text: text,
    command: null,
    attachmentCount: attachmentCount,
    createdAt: createdAt,
    dispatchState: promptDispatched
        ? PluginQueuedPromptDispatchState.dispatched
        : PluginQueuedPromptDispatchState.queued,
  );
}

sealed class _PiCommandTurn({
  required super.promptId,
  required super.payload,
  required super.model,
  required super.variant,
  required super.userVisibleText,
  required final Completer<void> acceptance,
}) extends _PiTurn {
  /// True only after Pi produced an authoritative success signal for this command.
  bool accepted = false;
}

final class _PiSlashCommandTurn({
  required super.promptId,
  required super.payload,
  required super.model,
  required super.variant,
  required super.userVisibleText,
  required super.acceptance,
}) extends _PiCommandTurn;

final class _PiCompactionTurn({
  required super.promptId,
  required super.payload,
  required super.model,
  required super.variant,
  required super.userVisibleText,
  required super.acceptance,
  required final String? customInstructions,
}) extends _PiCommandTurn;

final class PiSessionService({
  required final PiSessionProcessRepository processRepository,
  required final PiSessionCatalogRepository catalogRepository,
  required final PiEventDispatcher eventDispatcher,
  required final PiQuotaInterruptionMapper quotaMapper,
  required final PiTurnUsageTracker _turnUsage,
  required final PiExtensionUiService extensionUiService,
  required final ServerClock clock,
  required final Duration? Function() resolveIdleTimeout,
  required final Stream<Duration?> idleTimeoutChanges,
}) {
  this {
    _processes.frames.listen(_handleFrame).addTo(_subscriptions);
    _processes.exits.listen(_handleExit).addTo(_subscriptions);
    idleTimeoutChanges.listen(_handleIdleTimeoutChange).addTo(_subscriptions);
  }

  final PiSessionProcessRepository _processes = processRepository;
  final PiSessionCatalogRepository _catalog = catalogRepository;
  final PiEventDispatcher _dispatcher = eventDispatcher;
  final PiQuotaInterruptionMapper _quotaMapper = quotaMapper;
  final PiExtensionUiService _extensionUi = extensionUiService;
  final ServerClock _clock = clock;
  final Duration? Function() _resolveIdleTimeout = resolveIdleTimeout;
  final Map<String, _PiSessionTurnState> _sessions = {};

  /// By prompt id, from [takePromptHold] until the send that follows it.
  final Map<String, PluginPromptHold> _promptHolds = {};
  final Map<String, String> _pendingNewDirectories = {};
  final PendingOperations _activeIdleReaps = PendingOperations();
  final StreamController<BridgeSseEvent> _events = StreamController.broadcast();
  final PluginWorkStateController _workState = PluginWorkStateController(initial: PluginWorkState.idle);
  final CompositeSubscription _subscriptions = CompositeSubscription();
  Future<void>? _disposeFuture;
  bool _disposed = false;

  Stream<BridgeSseEvent> get events => _events.stream;
  Stream<PluginWorkState> get workState => _workState.stream;
  PluginWorkState get currentWorkState => _workState.current;

  List<PluginQueuedPrompt> queuedPrompts({required String sessionId}) {
    final state = _sessions[sessionId];
    if (state == null) return const [];
    return [
      for (final turn in state.turns)
        if (turn is _PiQueuedPromptTurn && turn.queueState == _PiQueueState.visible) turn.presentation,
    ];
  }

  List<PluginMessageWithParts> withLiveMessages({
    required String sessionId,
    required List<PluginMessageWithParts> history,
  }) {
    final activeCompaction = _dispatcher.activeCompactionMessage(sessionId: sessionId);
    if (activeCompaction == null || history.any((message) => message.info.id == activeCompaction.info.id)) {
      return history;
    }
    return [...history, activeCompaction];
  }

  /// [hold] is for the prompt or command [promptId] sent next.
  void takePromptHold({required String promptId, required PluginPromptHold hold}) => _promptHolds[promptId] = hold;

  /// For the prompt [promptId] accepted by [sendPrompt]:
  /// [PluginSesoriPromptReach.dropped] once a Stop dropped it before Pi
  /// injected it into the conversation (a steered prompt waits for the running
  /// turn's next step, and Pi's abort leaves it in a queue the teardown then
  /// discards); [PluginSesoriPromptReach.failed] once its turn failed before Pi
  /// injected it, as when Pi rejected it or its process exited;
  /// [PluginSesoriPromptReach.read] once Pi injected it or it ended any other
  /// way. Null once that is settled.
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      _sessions[sessionId]?.turns
          .whereType<_PiQueuedPromptTurn>()
          .where((turn) => turn.promptId == promptId && !turn.reachesAgent.isCompleted)
          .firstOrNull
          ?.reachesAgent
          .future;

  bool cancelQueuedPrompt({required String sessionId, required String promptId}) {
    final state = _sessions[sessionId];
    if (state == null) return false;
    final active = state.active;
    if (active is _PiQueuedPromptTurn &&
        active.promptId == promptId &&
        !active.promptDispatched &&
        active.queueState == _PiQueueState.visible) {
      _cancelQueuedPresentation(sessionId: sessionId, state: state, turn: active);
      return true;
    }
    final turn = state.queue
        .whereType<_PiQueuedPromptTurn>()
        .where((turn) => turn.promptId == promptId && turn.queueState == _PiQueueState.visible)
        .firstOrNull;
    if (turn == null) return false;
    state.queue.remove(turn);
    _cancelQueuedPresentation(sessionId: sessionId, state: state, turn: turn);
    _startNext(sessionId: sessionId, state: state);
    return true;
  }

  String? directoryForSession({required String sessionId}) =>
      _sessions[sessionId]?.directory ?? _pendingNewDirectories[sessionId];

  Future<String> prepareNewSession({required String directory, required String? parentSessionId}) async {
    if (_disposed) throw const PiRpcDisposedException();
    final sessionId = _processes.generateSessionId();
    final parent = parentSessionId == null
        ? null
        : await _catalog.resolveSession(sessionId: parentSessionId, knownDirectories: {directory});
    if (parentSessionId != null && parent == null) {
      throw PluginOperationException.notFound(
        operation: "create Pi session",
        message: "Parent Pi session was not found.",
        cause: PiSessionHistoryNotFoundException(sessionId: parentSessionId),
      );
    }
    await _processes.markPendingNew(sessionId: sessionId, directory: directory, parent: parent);
    _pendingNewDirectories[sessionId] = directory;
    return sessionId;
  }

  Map<String, PluginSessionStatus> get sessionStatuses =>
      Map.unmodifiable({for (final entry in _sessions.entries) entry.key: entry.value.status});

  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async {
    if (_disposed) return PluginSessionReadiness.unavailable;
    final sessionExists =
        _sessions.containsKey(sessionId) ||
        _pendingNewDirectories.containsKey(sessionId) ||
        await _catalog.hasPersistedSession(sessionId: sessionId);
    if (_extensionUi.getPendingQuestions(sessionId: sessionId).isNotEmpty) {
      return PluginSessionReadiness.awaitingInput;
    }
    final state = _sessions[sessionId];
    if (state?.status is PluginSessionStatusRetry) return PluginSessionReadiness.retrying;
    if (state?.queue.isNotEmpty ?? false) return PluginSessionReadiness.queued;
    if ((state?.hasWork ?? false) || state?.idleReap != null) return PluginSessionReadiness.busy;
    return sessionExists ? PluginSessionReadiness.idle : PluginSessionReadiness.unknown;
  }

  Future<void> deleteSession({required PluginSession root}) async {
    final sessions = await _catalog.listAllSessions(knownDirectories: {root.directory});
    final descendants = _descendantIds(rootId: root.id, sessions: sessions);
    for (final affected in [root.id, ...descendants]) {
      await forgetSession(sessionId: affected);
      _catalog.forgetSession(sessionId: affected);
    }
    await _catalog.deleteSession(sessionId: root.id, directory: root.directory);
  }

  List<PluginProjectActivitySummary> getActiveSessionsSummary() {
    final statuses = sessionStatuses;
    final sessions = _catalog.sessionSnapshot;
    final activeIds = <String>{};
    for (final entry in statuses.entries) {
      final running = entry.value is PluginSessionStatusBusy || entry.value is PluginSessionStatusRetry;
      final awaitingInput = _extensionUi.getPendingQuestions(sessionId: entry.key).isNotEmpty;
      if (running || awaitingInput) activeIds.add(entry.key);
    }
    final rootIds = <String>{};
    for (final sessionId in activeIds) {
      var rootId = sessionId;
      final visited = {sessionId};
      while (true) {
        final parent = sessions[rootId]?.parentID;
        if (parent == null || !visited.add(parent)) break;
        rootId = parent;
      }
      rootIds.add(rootId);
    }
    final byProject = <String, List<PluginActiveSession>>{};
    for (final rootId in rootIds) {
      final status = statuses[rootId];
      final directory = sessions[rootId]?.directory ?? directoryForSession(sessionId: rootId);
      if (directory == null) continue;
      final descendants = _descendantIds(rootId: rootId, sessions: sessions.values.toList());
      final activeDescendants = [
        for (final id in descendants)
          if (activeIds.contains(id)) id,
      ];
      final activeFamilyIds = [rootId, ...activeDescendants];
      (byProject[directory] ??= []).add(
        PluginActiveSession(
          id: rootId,
          mainAgentRunning: status is PluginSessionStatusBusy || status is PluginSessionStatusRetry,
          awaitingInput: activeFamilyIds.any(
            (sessionId) => _extensionUi.getPendingQuestions(sessionId: sessionId).isNotEmpty,
          ),
          isRetrying: activeFamilyIds.any((sessionId) => statuses[sessionId] is PluginSessionStatusRetry),
          childSessionIds: activeDescendants,
        ),
      );
    }
    return [
      for (final entry in byProject.entries) PluginProjectActivitySummary(id: entry.key, activeSessions: entry.value),
    ];
  }

  Future<void> sendPrompt({
    required String sessionId,
    required String promptId,
    required String directory,
    required List<PluginPromptPart> parts,
    required String? userVisibleText,
    required PluginSessionVariant? variant,
    required ({String providerID, String modelID})? model,
  }) {
    if (_disposed) return Future.error(const PiRpcDisposedException());
    final visibleText = userVisibleText?.trim();
    final payload = _processes.mapPrompt(parts: parts, userVisibleText: userVisibleText);
    _admit(
      sessionId: sessionId,
      directory: directory,
      turn: _PiQueuedPromptTurn(
        promptId: promptId,
        payload: payload,
        model: model,
        variant: variant,
        userVisibleText: userVisibleText,
        text: visibleText == null || visibleText.isEmpty ? null : visibleText,
        attachmentCount: parts.where((part) => part is! PluginPromptPartText).length,
        createdAt: _clock.now().millisecondsSinceEpoch,
      ),
    );
    return Future.value();
  }

  Future<void> sendInitialPrompt({
    required String sessionId,
    required String promptId,
    required String directory,
    required List<PluginPromptPart> parts,
    required String? userVisibleText,
    required PluginSessionVariant? variant,
    required ({String providerID, String modelID})? model,
  }) {
    if (_disposed) return Future.error(const PiRpcDisposedException());
    final payload = _processes.mapPrompt(parts: parts, userVisibleText: userVisibleText);
    _admit(
      sessionId: sessionId,
      directory: directory,
      turn: _PiInitialTurn(
        promptId: promptId,
        payload: payload,
        model: model,
        variant: variant,
        userVisibleText: userVisibleText,
      ),
    );
    return Future.value();
  }

  Future<void> sendCommand({
    required String sessionId,
    required String promptId,
    required String directory,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginSessionVariant? variant,
    required ({String providerID, String modelID})? model,
  }) {
    final (:execution, :visible) = _commandText(
      command: command,
      arguments: arguments,
      userVisibleArguments: userVisibleArguments,
    );
    final acceptance = Completer<void>();
    return _admitCommandTurn(
      sessionId: sessionId,
      directory: directory,
      turn: _PiSlashCommandTurn(
        promptId: promptId,
        payload: PiPromptPayload(message: execution, images: const []),
        model: model,
        variant: variant,
        userVisibleText: visible,
        acceptance: acceptance,
      ),
    );
  }

  Future<void> compact({
    required String sessionId,
    required String promptId,
    required String directory,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginSessionVariant? variant,
    required ({String providerID, String modelID})? model,
  }) {
    final commandText = _commandText(
      command: command,
      arguments: arguments,
      userVisibleArguments: userVisibleArguments,
    );
    final acceptance = Completer<void>();
    return _admitCommandTurn(
      sessionId: sessionId,
      directory: directory,
      turn: _PiCompactionTurn(
        promptId: promptId,
        payload: PiPromptPayload(message: commandText.visible, images: const []),
        model: model,
        variant: variant,
        userVisibleText: commandText.visible,
        acceptance: acceptance,
        customInstructions: arguments.isEmpty ? null : arguments,
      ),
    );
  }

  Future<void> _admitCommandTurn({
    required String sessionId,
    required String directory,
    required _PiCommandTurn turn,
  }) {
    if (_disposed) return Future.error(const PiRpcDisposedException());
    if (_sessions[sessionId]?.hasWork ?? false) {
      return Future.error(PiSessionBusyException(sessionId: sessionId));
    }
    _admit(sessionId: sessionId, directory: directory, turn: turn);
    return turn.acceptance.future;
  }

  ({String execution, String visible}) _commandText({
    required String command,
    required String arguments,
    required String? userVisibleArguments,
  }) {
    final execution = arguments.isEmpty ? "/$command" : "/$command $arguments";
    final visibleArguments = userVisibleArguments?.trim();
    final visible = visibleArguments == null || visibleArguments.isEmpty
        ? "/$command"
        : "/$command $userVisibleArguments";
    return (execution: execution, visible: visible);
  }

  void _admit({required String sessionId, required String directory, required _PiTurn turn}) {
    final state = _sessions.putIfAbsent(sessionId, () => _PiSessionTurnState(initialDirectory: directory));
    state.directory = directory;
    state.idleGeneration++;
    // A stop that began idle counts as work without publishing busy.
    final wasIdle = state.status == const PluginSessionStatus.idle();
    turn.hold = _promptHolds.remove(turn.promptId);
    state.queue.add(turn);
    // The queue goes out ahead of busy, so a client never shows the session
    // working before the prompt that started it.
    if (turn is _PiQueuedPromptTurn) _emitQueueUpdate(sessionId: sessionId, state: state);
    if (wasIdle) {
      state.status = const PluginSessionStatus.busy();
      _emit(
        BridgeSseSessionStatus(
          sessionID: sessionId,
          status: const PluginSessionStatus.busy(),
        ),
      );
      _emit(const BridgeSseProjectUpdated());
    }
    _syncWorkState();
    _startNext(sessionId: sessionId, state: state);
  }

  void _startNext({required String sessionId, required _PiSessionTurnState state}) {
    if (_disposed || state.active != null || state.queue.isEmpty || !identical(_sessions[sessionId], state)) return;
    if (state.inFlight.isNotEmpty && _changesSelection(inFlight: state.inFlight, next: state.queue.first)) return;
    final turn = state.queue.removeAt(0);
    state.active = turn;
    final generation = state.generation;
    unawaited(_runTurn(sessionId: sessionId, state: state, turn: turn, generation: generation));
  }

  bool _changesSelection({required List<_PiTurn> inFlight, required _PiTurn next}) {
    final effectiveSelection = inFlight.last.effectiveSelection;
    if (effectiveSelection == null) return next.model != null || next.variant != null;
    final nextModel = next.model;
    if (nextModel != null && nextModel != effectiveSelection.model) return true;
    final nextVariant = next.variant?.id;
    return nextVariant != null && nextVariant != effectiveSelection.variant.wireValue;
  }

  Future<void> _runTurn({
    required String sessionId,
    required _PiSessionTurnState state,
    required _PiTurn turn,
    required int generation,
  }) async {
    try {
      final aborting = state.aborting;
      if (aborting != null) await aborting.done.future;
      final idleReap = state.idleReap;
      if (idleReap != null) await idleReap;
      if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) {
        throw PiTurnCancelledException(sessionId: sessionId);
      }
      final connection = await _processes.ensureResident(
        sessionId: sessionId,
        resolved: await _catalog.resolveSession(sessionId: sessionId, knownDirectories: {state.directory}),
        knownDirectories: {state.directory},
        model: turn.model,
        variant: turn.variant,
      );
      if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) {
        throw PiTurnCancelledException(sessionId: sessionId);
      }
      state.residentGeneration = connection.generation;
      turn.connection = connection;
      if (state.inFlight.isNotEmpty && _changesSelection(inFlight: state.inFlight, next: turn)) {
        state.active = null;
        turn.connection = null;
        state.queue.insert(0, turn);
        return;
      }
      turn.effectiveSelection = await _processes.applySelection(
        connection: connection,
        model: turn.model,
        variant: turn.variant,
      );
      if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) {
        throw PiTurnCancelledException(sessionId: sessionId);
      }
      if (!(await turn.hold?.handOver() ?? true)) {
        if (turn is _PiQueuedPromptTurn) turn.settleReach(reach: PluginSesoriPromptReach.dropped);
        throw PiTurnCancelledException(sessionId: sessionId);
      }
      if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) {
        throw PiTurnCancelledException(sessionId: sessionId);
      }
      _dispatcher.registerPrompt(
        sessionId: sessionId,
        promptId: turn.promptId,
        executionText: turn.payload.message,
        userVisibleText: turn.userVisibleText,
      );
      turn
        ..promptDispatched = true
        ..startsRun = !state.agentRunning
        ..agentStarted = state.agentRunning;
      if (turn is _PiQueuedPromptTurn) _emitQueueUpdate(sessionId: sessionId, state: state);
      if (turn case _PiCompactionTurn(:final customInstructions)) {
        try {
          await _processes.dispatchCompaction(
            connection: connection,
            customInstructions: customInstructions,
          );
        } finally {
          // Pi writes compaction_end just before its reply, but the reply
          // resumes this await a stream hop ahead of the frames read with it.
          // Let them land first, so the compaction settles before the turn
          // ends and reports the session idle.
          await Future<void>.delayed(Duration.zero);
        }
      } else {
        await _processes.dispatchPrompt(connection: connection, payload: turn.payload);
      }
      if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
      turn.responseSucceeded = true;
      if (turn is _PiCommandTurn) _acceptCommand(turn);
      if (turn is _PiCompactionTurn) {
        _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
        return;
      }
      await Future<void>.delayed(Duration.zero);
      if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
      PiAgentState? observedAgentState;
      if (turn is _PiCommandTurn) {
        observedAgentState = await _processes.getState(connection: connection);
        turn.effectiveSelection = observedAgentState.selection;
        await Future<void>.delayed(Duration.zero);
        if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
      }
      if (turn.agentSettled) {
        _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
        return;
      }
      if (turn.settlementObservedBeforeAcceptance || !turn.agentStarted) {
        var agentState = observedAgentState ?? await _processes.getState(connection: connection);
        turn.effectiveSelection = agentState.selection;
        await Future<void>.delayed(Duration.zero);
        if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
        if (turn.agentSettled) {
          _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
          return;
        }
        var hasAgentWork =
            (turn.agentStarted && !turn.settlementObservedBeforeAcceptance) ||
            agentState.streaming ||
            agentState.pendingMessageCount > 0;
        if (!hasAgentWork && !turn.userMessageEmitted) {
          // Pi acknowledges a prompt after preflight, but an extension command can
          // start an agent turn through its fire-and-forget sendUserMessage API.
          // Keep the accepted turn correlated through a second ordered state
          // barrier so a lifecycle frame delayed behind the first idle snapshot
          // wins over silent-command settlement.
          agentState = await _processes.getState(connection: connection);
          turn.effectiveSelection = agentState.selection;
          await Future<void>.delayed(Duration.zero);
          if (!_isCurrent(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
          if (turn.agentSettled) {
            _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
            return;
          }
          hasAgentWork =
              (turn.agentStarted && !turn.settlementObservedBeforeAcceptance) ||
              agentState.streaming ||
              agentState.pendingMessageCount > 0;
        }
        if (!hasAgentWork) {
          _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
          return;
        }
        turn
          ..agentStarted = true
          ..settlementObservedBeforeAcceptance = false;
        // A new run can show up here before its agent_start: it starts with
        // no failure shown.
        if (!state.agentRunning && agentState.streaming) state.runFailureShown = false;
        state.agentRunning = state.agentRunning || agentState.streaming;
      }
      _moveInFlight(sessionId: sessionId, state: state, turn: turn);
    } on PiTurnCancelledException catch (error, stack) {
      if (turn is _PiCommandTurn && !turn.acceptance.isCompleted) {
        turn.acceptance.completeError(error, stack);
      }
      if (_ownsTurn(sessionId: sessionId, state: state, turn: turn, generation: generation)) {
        _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
      }
    } on Object catch (error, stack) {
      final disposition = _processes.classifyFailure(error: error);
      final acceptedCommandStateFailure = turn is _PiCommandTurn && turn.responseSucceeded && turn.connection != null;
      if (disposition == PiSessionProcessFailureDisposition.connectionExited || acceptedCommandStateFailure) {
        await Future<void>.delayed(Duration.zero);
      }
      if (!_ownsTurn(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
      if (turn is _PiQueuedPromptTurn && turn.queueState == _PiQueueState.cancelled) {
        _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
        return;
      }
      final connection = turn.connection;
      var commandRefreshRequiresTeardown = false;
      if (acceptedCommandStateFailure && connection != null) {
        if (disposition != PiSessionProcessFailureDisposition.connectionExited) {
          _processes.invalidateSelection(connection: connection);
        }
        turn.effectiveSelection = null;
        if (disposition == PiSessionProcessFailureDisposition.request) {
          if (turn.agentSettled) {
            Log.w("[pi] failed to refresh settled command state for session id=$sessionId", error, stack);
            _finish(sessionId: sessionId, state: state, turn: turn, failed: false, failure: null, endsRun: false);
            return;
          }
          if (turn.agentStarted) {
            Log.w("[pi] failed to refresh accepted command state for session id=$sessionId", error, stack);
            _moveInFlight(sessionId: sessionId, state: state, turn: turn);
            return;
          }
          commandRefreshRequiresTeardown = true;
        }
      }
      final connectionFailed =
          connection != null &&
          (commandRefreshRequiresTeardown || disposition != PiSessionProcessFailureDisposition.request);
      if (connectionFailed) {
        _extensionUi.cancelForOwner(
          sessionId: sessionId,
          processGeneration: connection.generation,
        );
        if (disposition != PiSessionProcessFailureDisposition.connectionExited) {
          try {
            await _processes.teardownConnection(connection: connection);
          } on Object catch (teardownError, teardownStack) {
            Log.w("[pi] failed to tear down unusable resident for session id=$sessionId", teardownError, teardownStack);
          }
          if (!_ownsTurn(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
        }
      }
      if (turn is _PiCommandTurn && !turn.acceptance.isCompleted) {
        turn.acceptance.completeError(error, stack);
      }
      if (!_ownsTurn(sessionId: sessionId, state: state, turn: turn, generation: generation)) return;
      final presented = _processes.presentTurnFailure(sessionId: sessionId, error: error);
      Log.w("[pi] admitted turn failed for session id=$sessionId", presented.cause, stack);
      final authenticationRequired = presented is PluginAuthenticationRequiredException;
      if (authenticationRequired) {
        _emit(
          BridgeSseTuiToastShow(
            sessionID: sessionId,
            title: "Pi login required",
            message: presented.message,
            variant: "warning",
          ),
        );
      }
      if (connectionFailed) {
        _finishConnectionTurns(
          sessionId: sessionId,
          state: state,
          processGeneration: connection.generation,
          failure: error,
        );
      } else {
        // Pi rejects a started compaction only after its compaction_end, which
        // already shows the failure note.
        final reported = turn is _PiCompactionTurn && turn.accepted;
        _finish(
          sessionId: sessionId,
          state: state,
          turn: turn,
          failed: !reported,
          failure: reported ? null : error,
          endsRun: false,
        );
      }
      // After the turn's own failure, so the session shows it before the
      // bridge marks Pi as needing a login.
      if (authenticationRequired && !_events.isClosed) _events.addError(presented, stack);
    }
  }

  void _moveInFlight({
    required String sessionId,
    required _PiSessionTurnState state,
    required _PiTurn turn,
  }) {
    if (!identical(state.active, turn)) return;
    state
      ..active = null
      ..inFlight.add(turn);
    _startNext(sessionId: sessionId, state: state);
  }

  void _handleFrame(PiSessionProcessFrame processFrame) {
    final state = _sessions[processFrame.sessionId];
    if (state == null) return;
    if (processFrame.generation == state.aborting?.generation) {
      // Only the stopped response's end still matters: it turns that response
      // into the turn's stopped row and says what it used.
      if (processFrame.frame case PiEventFrame(
        event: PiMessageEndEvent(message: PiAssistantMessageDto()) && final event,
      )) {
        _countUsage(sessionId: processFrame.sessionId, event: event);
        _dispatcher.map(sessionId: processFrame.sessionId, event: event, now: _clock.now()).forEach(_emit);
      }
      return;
    }
    final residentGeneration = state.residentGeneration;
    if (residentGeneration != null && residentGeneration != processFrame.generation) return;
    if (residentGeneration == null) {
      if (!state.hasAdmittedWork) return;
      state.residentGeneration = processFrame.generation;
    }
    state.active?.connection ??= PiSessionConnection(
      sessionId: processFrame.sessionId,
      generation: processFrame.generation,
    );
    final generationTurns = [
      for (final turn in state.turns)
        if (turn.connection?.generation == processFrame.generation) turn,
    ];
    if (processFrame.selectionUpdate case PiSessionSelectionChanged(:final selection)) {
      for (final turn in generationTurns) {
        turn.effectiveSelection = selection;
      }
    }
    switch (processFrame.frame) {
      case PiEventFrame(:final event):
        if (event is PiAgentStartEvent ||
            event is PiAutoRetryStartEvent ||
            event is PiAutoRetryEndEvent && event.success) {
          state.quotaCandidate = null;
        }
        final wasAgentRunning = state.agentRunning;
        if (event is PiAgentStartEvent && !wasAgentRunning) state.runFailureShown = false;
        if (event is PiAgentStartEvent) {
          state.agentRunning = true;
          for (final turn in generationTurns) {
            if (!turn.promptDispatched) continue;
            turn
              ..agentStarted = true
              ..agentSettled = false
              ..settlementObservedBeforeAcceptance = false;
          }
          final belongsToPrompt = generationTurns.any((turn) => turn.promptDispatched);
          if (!wasAgentRunning && !belongsToPrompt) {
            _beginAgentInitiatedTurn(sessionId: processFrame.sessionId, state: state);
          }
        } else if (event is PiAgentSettledEvent) {
          state.agentRunning = false;
          for (final turn in generationTurns) {
            if (!turn.promptDispatched) continue;
            if (turn.responseSucceeded) {
              turn.agentSettled = true;
            } else {
              turn.settlementObservedBeforeAcceptance = true;
            }
          }
        }
        if (event is PiCompactionStartEvent) {
          for (final turn in generationTurns.whereType<_PiCompactionTurn>()) {
            if (!turn.promptDispatched) continue;
            if (!turn.userMessageEmitted) {
              _emitMissingUserMessage(sessionId: processFrame.sessionId, turn: turn);
            }
            _acceptCommand(turn);
          }
        }
        final now = _clock.now();
        if (event is PiAgentStartEvent) _turnUsage.start(sessionId: processFrame.sessionId, now: now);
        if (event is PiMessageEndEvent) _countUsage(sessionId: processFrame.sessionId, event: event);
        final mappedStatus = _dispatcher.sessionStatusFor(event: event, now: now);
        final statusChanged =
            mappedStatus != null &&
            event is! PiAgentStartEvent &&
            event is! PiAgentSettledEvent &&
            state.status != mappedStatus;
        if (statusChanged) state.status = mappedStatus;
        final mappedEvents = _dispatcher.map(sessionId: processFrame.sessionId, event: event, now: now);
        if (event is PiMessageEndEvent) {
          state.quotaCandidate = _quotaMapper.map(
            event: event,
            mappedMessage: mappedEvents.whereType<BridgeSseMessageUpdated>().firstOrNull?.info,
            observedAt: now,
          );
        }
        for (final mapped in mappedEvents) {
          final serviceOwnsLifecycle =
              (event is PiAgentStartEvent || event is PiAgentSettledEvent) &&
              (mapped is BridgeSseSessionStatus || mapped is BridgeSseSessionIdle);
          if (!serviceOwnsLifecycle) _emit(mapped);
          if (mapped is! BridgeSseMessageUpdated) continue;
          final info = mapped.info;
          if (info case PluginMessageError(kind: PluginErrorKind.failure)) state.runFailureShown = true;
          if (info is! PluginMessageUser) continue;
          final promptId = info.promptId;
          if (promptId == null) continue;
          final correlated = _turnForPrompt(state: state, promptId: promptId);
          if (correlated == null) continue;
          correlated.userMessageEmitted = true;
          if (correlated is _PiQueuedPromptTurn) correlated.settleReach(reach: PluginSesoriPromptReach.read);
          if (correlated is _PiQueuedPromptTurn && correlated.queueState == _PiQueueState.visible) {
            _releaseQueuedPresentation(sessionId: processFrame.sessionId, state: state, turn: correlated);
          }
        }
        if (statusChanged) _emit(const BridgeSseProjectUpdated());
        if (event is PiAgentSettledEvent) {
          _emitTurnUsage(sessionId: processFrame.sessionId);
          final candidate = state.quotaCandidate;
          state.quotaCandidate = null;
          if (candidate != null) {
            _emit(BridgeSseSessionQuotaBlocked(sessionID: processFrame.sessionId, interruption: candidate));
          }
          var finishedPromptTurn = false;
          for (final turn in List<_PiTurn>.of(generationTurns)) {
            if (turn.promptDispatched && turn.responseSucceeded) {
              finishedPromptTurn = true;
              _finish(
                sessionId: processFrame.sessionId,
                state: state,
                turn: turn,
                failed: false,
                failure: null,
                endsRun: false,
              );
            }
          }
          if (!finishedPromptTurn && wasAgentRunning && !state.hasWork) {
            _finishAgentInitiatedTurn(sessionId: processFrame.sessionId, state: state);
          }
        }
      case PiExtensionUiFrame(:final request):
        final commandTurn = _pendingCommandTurn(state: state, processGeneration: processFrame.generation);
        if (commandTurn != null && request is PiExtensionDialogRequest) {
          _acceptCommand(commandTurn);
        }
        unawaited(
          _extensionUi
              .handleRequest(
                ownerSessionId: processFrame.sessionId,
                processGeneration: processFrame.generation,
                request: request,
              )
              .catchError(
                (Object error, StackTrace stack) {
                  Log.w("[pi] extension UI routing failed for session id=${processFrame.sessionId}", error, stack);
                },
              ),
        );
      case PiResponseFrame() || PiUnknownFrame():
        break;
    }
  }

  void _beginAgentInitiatedTurn({required String sessionId, required _PiSessionTurnState state}) {
    state.idleGeneration++;
    state.status = const PluginSessionStatus.busy();
    _emit(
      BridgeSseSessionStatus(
        sessionID: sessionId,
        status: const PluginSessionStatus.busy(),
      ),
    );
    _emit(const BridgeSseProjectUpdated());
    _syncWorkState();
  }

  void _finishAgentInitiatedTurn({required String sessionId, required _PiSessionTurnState state}) {
    state.status = const PluginSessionStatus.idle();
    _emit(
      BridgeSseSessionStatus(
        sessionID: sessionId,
        status: const PluginSessionStatus.idle(),
      ),
    );
    _emit(BridgeSseSessionIdle(sessionID: sessionId));
    _emit(const BridgeSseProjectUpdated());
    _syncWorkState();
    _scheduleIdleReap(sessionId: sessionId, state: state);
  }

  _PiTurn? _turnForPrompt({required _PiSessionTurnState state, required String promptId}) {
    for (final turn in state.turns) {
      if (turn.promptId == promptId) return turn;
    }
    return null;
  }

  _PiCommandTurn? _pendingCommandTurn({required _PiSessionTurnState state, required int processGeneration}) {
    for (final turn in state.turns.whereType<_PiCommandTurn>()) {
      if (turn.promptDispatched && turn.connection?.generation == processGeneration) return turn;
    }
    return null;
  }

  /// Adds what the ended call of [event] used. Only Pi's own calls count: a
  /// tool result may carry usage too, but that is an extension's own claim.
  void _countUsage({required String sessionId, required PiMessageEndEvent event}) {
    if (event.message case PiAssistantMessageDto(:final usage?)) _turnUsage.add(sessionId: sessionId, usage: usage);
  }

  void _emitTurnUsage({required String sessionId}) {
    final counted = _turnUsage.take(sessionId: sessionId);
    if (counted != null) _emit(BridgeSseTurnUsage(usage: counted.usage));
  }

  void _clearCompaction({required String sessionId}) {
    _dispatcher.clearCompaction(sessionId: sessionId).forEach(_emit);
  }

  void _handleExit(PiSessionProcessExit exit) {
    _extensionUi.cancelForOwner(sessionId: exit.sessionId, processGeneration: exit.generation);
    final state = _sessions[exit.sessionId];
    if (state == null || state.residentGeneration != exit.generation) return;
    state.residentGeneration = null;
    final affected = [
      for (final turn in state.turns)
        if (turn.connection?.generation == exit.generation) turn,
    ];
    final agentInitiatedTurnFailed = affected.isEmpty && state.agentRunning;
    if (affected.isEmpty && !agentInitiatedTurnFailed) return;
    final exitError = PiRpcProcessExitException(exitCode: exit.exitCode);
    // Pi left a missing login on stderr: its failed rows say so.
    final Object failure = exit.authUnavailable ? PiSessionAuthenticationException(innerError: exitError) : exitError;
    state.quotaCandidate = null;
    _emitTurnUsage(sessionId: exit.sessionId);
    _clearCompaction(sessionId: exit.sessionId);
    state.agentRunning = false;
    if (agentInitiatedTurnFailed) {
      Log.w(
        "[pi] resident process exited during an extension-initiated turn for session id=${exit.sessionId}",
        failure,
      );
      state.status = const PluginSessionStatus.idle();
      _emit(
        BridgeSseSessionStatus(
          sessionID: exit.sessionId,
          status: const PluginSessionStatus.idle(),
        ),
      );
      if (!state.runFailureShown) {
        _emit(
          _dispatcher.turnFailed(
            sessionId: exit.sessionId,
            key: "exit-${exit.generation}",
            model: null,
            message: _processes.turnFailureMessage(sessionId: exit.sessionId, error: failure),
            now: _clock.now(),
          ),
        );
      }
      _emit(BridgeSseSessionError(sessionID: exit.sessionId));
      _emit(BridgeSseSessionIdle(sessionID: exit.sessionId));
      _emit(const BridgeSseProjectUpdated());
      _syncWorkState();
      _scheduleIdleReap(sessionId: exit.sessionId, state: state);
      return;
    }
    final hasUncancelled = affected.any(
      (turn) => turn is! _PiQueuedPromptTurn || turn.queueState != _PiQueueState.cancelled,
    );
    if (hasUncancelled && exit.authUnavailable) {
      _emit(
        BridgeSseTuiToastShow(
          sessionID: exit.sessionId,
          title: "Pi login required",
          message: "Pi has no model available. Run Pi locally and use /login, then try again.",
          variant: "warning",
        ),
      );
    }
    if (hasUncancelled) {
      Log.w("[pi] resident process exited during active turns for session id=${exit.sessionId}", failure);
    }
    for (final turn in affected) {
      final cancelled = turn is _PiQueuedPromptTurn && turn.queueState == _PiQueueState.cancelled;
      _finish(
        sessionId: exit.sessionId,
        state: state,
        turn: turn,
        failed: !cancelled,
        failure: cancelled ? null : failure,
        endsRun: true,
      );
    }
  }

  void _finishConnectionTurns({
    required String sessionId,
    required _PiSessionTurnState state,
    required int processGeneration,
    required Object failure,
  }) {
    _emitTurnUsage(sessionId: sessionId);
    _clearCompaction(sessionId: sessionId);
    if (state.residentGeneration == processGeneration) state.residentGeneration = null;
    state.agentRunning = false;
    final affected = [
      for (final turn in state.turns)
        if (turn.connection?.generation == processGeneration) turn,
    ];
    for (final turn in affected) {
      final cancelled = turn is _PiQueuedPromptTurn && turn.queueState == _PiQueueState.cancelled;
      _finish(
        sessionId: sessionId,
        state: state,
        turn: turn,
        failed: !cancelled,
        failure: cancelled ? null : failure,
        endsRun: true,
      );
    }
  }

  void _finish({
    required String sessionId,
    required _PiSessionTurnState state,
    required _PiTurn turn,
    required bool failed,
    required Object? failure,

    /// Whether [failure] ended the whole agent run (the process exited or the
    /// connection failed), so the run's turns share one failed row.
    required bool endsRun,
  }) {
    if (turn.settled || !identical(_sessions[sessionId], state)) return;
    final owned = identical(state.active, turn) || state.inFlight.contains(turn) || state.queue.contains(turn);
    if (!owned) return;
    turn.settled = true;
    if (turn is _PiQueuedPromptTurn) {
      if (!failed || turn.userMessageEmitted) {
        turn.settleReach(reach: PluginSesoriPromptReach.read);
      } else if (endsRun) {
        turn.settleUnechoed(reach: PluginSesoriPromptReach.failed);
      } else {
        turn.settleReach(reach: PluginSesoriPromptReach.failed);
      }
    }
    if (turn is _PiCommandTurn && !turn.acceptance.isCompleted && failed) {
      turn.acceptance.completeError(
        failure ?? StateError("Pi command failed before acceptance"),
        StackTrace.current,
      );
    }
    if (failed && turn is _PiCompactionTurn) _clearCompaction(sessionId: sessionId);
    final showsFailedRow = failed && failure != null && _showsFailedRow(turn);
    // The bridge lists one it keeps as not sent instead.
    _settleTurnPresentation(
      sessionId: sessionId,
      turn: turn,
      failed: failed,
      keepPrompt: showsFailedRow && turn.hold == null,
    );
    if (identical(state.active, turn)) state.active = null;
    state
      ..inFlight.remove(turn)
      ..queue.remove(turn);
    if (turn is _PiQueuedPromptTurn) {
      _releaseQueuedPresentation(sessionId: sessionId, state: state, turn: turn);
    }
    // The turns of one agent run share its one failed row.
    final sharesRunOutcome = endsRun && turn.agentStarted;
    if (failure != null && showsFailedRow && !(sharesRunOutcome && state.runFailureShown)) {
      if (sharesRunOutcome) state.runFailureShown = true;
      _emit(
        _dispatcher.turnFailed(
          sessionId: sessionId,
          key: turn.promptId,
          model: turn.model,
          message: _processes.turnFailureMessage(sessionId: sessionId, error: failure),
          now: _clock.now(),
        ),
      );
    }
    if (failed) _emit(BridgeSseSessionError(sessionID: sessionId));
    unawaited(_clearPendingWhenPersisted(sessionId: sessionId, directory: state.directory));
    _startNext(sessionId: sessionId, state: state);
    _settleStatus(sessionId: sessionId, state: state);
  }

  /// Whether a failed [turn] needs its own failed row: without one the chat
  /// shows nothing of a turn that ended with no response.
  bool _showsFailedRow(_PiTurn turn) => switch (turn) {
    _PiInitialTurn() || _PiQueuedPromptTurn() => true,
    // A command not yet accepted hands the error to its caller instead.
    _PiSlashCommandTurn(:final accepted) => accepted,
    // Its compaction row ends with the failure note.
    _PiCompactionTurn() => false,
  };

  /// Keeps the session busy while work remains; otherwise publishes idle to the
  /// chat and the activity summary together and arms the reap.
  void _settleStatus({required String sessionId, required _PiSessionTurnState state}) {
    if (state.hasWork) {
      if (state.status != const PluginSessionStatus.busy()) {
        state.status = const PluginSessionStatus.busy();
        _emit(
          BridgeSseSessionStatus(
            sessionID: sessionId,
            status: const PluginSessionStatus.busy(),
          ),
        );
        _emit(const BridgeSseProjectUpdated());
      }
      return;
    }
    state.status = const PluginSessionStatus.idle();
    _emit(
      BridgeSseSessionStatus(
        sessionID: sessionId,
        status: const PluginSessionStatus.idle(),
      ),
    );
    _emit(BridgeSseSessionIdle(sessionID: sessionId));
    _emit(const BridgeSseProjectUpdated());
    _syncWorkState();
    _scheduleIdleReap(sessionId: sessionId, state: state);
  }

  void _acceptCommand(_PiCommandTurn turn) {
    if (turn.acceptance.isCompleted) return;
    turn.accepted = true;
    turn.acceptance.complete();
  }

  void _settleTurnPresentation({
    required String sessionId,
    required _PiTurn turn,
    required bool failed,

    /// Whether the prompt stays in the chat, above the failed row of a turn
    /// that ended without a response, even if Pi never received it.
    required bool keepPrompt,
  }) {
    if (turn.userMessageEmitted) return;
    if (turn case _PiSlashCommandTurn(accepted: true) when failed || !turn.agentStarted) {
      _dispatcher.cancelPrompt(sessionId: sessionId, promptId: turn.promptId);
      _emit(BridgeSsePromptSettled(sessionID: sessionId, promptID: turn.promptId));
      return;
    }
    if ((!failed && turn.promptDispatched) || keepPrompt) {
      _emitMissingUserMessage(sessionId: sessionId, turn: turn);
    } else {
      _dispatcher.cancelPrompt(sessionId: sessionId, promptId: turn.promptId);
    }
  }

  void _emitMissingUserMessage({required String sessionId, required _PiTurn turn}) {
    final now = _clock.now();
    final mappedEvents = _dispatcher.mapUnechoedPrompt(
      sessionId: sessionId,
      promptId: turn.promptId,
      userVisibleText: turn.userVisibleText,
      message: PiUserMessageDto(
        content: [
          if (turn.payload.message.isNotEmpty) PiContentDto.text(text: turn.payload.message),
          ...turn.payload.images.map(PiContentDto.fromJson),
        ],
        timestamp: now.millisecondsSinceEpoch,
      ),
    );
    mappedEvents.forEach(_emit);
    turn.userMessageEmitted = mappedEvents
        .whereType<BridgeSseMessageUpdated>()
        .map((mapped) => mapped.info)
        .whereType<PluginMessageUser>()
        .any((info) => info.promptId == turn.promptId);
  }

  Future<void> _clearPendingWhenPersisted({required String sessionId, required String directory}) async {
    try {
      final resolved = await _catalog.resolveSession(sessionId: sessionId, knownDirectories: {directory});
      if (resolved != null &&
          await _processes.clearPendingWhenPersisted(
            sessionId: sessionId,
            resolved: resolved,
            knownDirectories: {directory},
          )) {
        _pendingNewDirectories.remove(sessionId);
      }
    } on Object catch (error, stack) {
      Log.w("[pi] failed to clear persisted pending marker for session id=$sessionId", error, stack);
    }
  }

  Future<void> abort({required String sessionId}) {
    return _abort(sessionId: sessionId, processExitIsExpected: false);
  }

  Future<void> _abort({
    required String sessionId,
    required bool processExitIsExpected,
  }) async {
    final state = _sessions[sessionId];
    if (state == null) {
      await _processes.teardown(sessionId: sessionId);
      return;
    }
    state.generation++;
    state.idleGeneration++;
    state.quotaCandidate = null;
    final cancelled = state.turns.toList(growable: false);
    final connection = cancelled.firstOrNull?.connection;
    // A repeated stop has no connection left and keeps the first stop's.
    final aborting = _PiAbort(done: Completer(), generation: connection?.generation ?? state.aborting?.generation);
    state.aborting = aborting;
    final hadQueuedPresentations = cancelled.any(
      (turn) => turn is _PiQueuedPromptTurn && turn.queueState == _PiQueueState.visible,
    );
    for (final turn in cancelled) {
      if (turn is _PiQueuedPromptTurn) {
        if (turn.userMessageEmitted) {
          turn.settleReach(reach: PluginSesoriPromptReach.read);
        } else {
          turn.settleUnechoed(reach: PluginSesoriPromptReach.dropped);
        }
        turn.queueState = _PiQueueState.cancelled;
      }
    }
    state
      ..active = null
      ..residentGeneration = null
      ..agentRunning = false
      ..inFlight.clear()
      ..queue.clear();
    for (final turn in cancelled) {
      _settleTurnPresentation(sessionId: sessionId, turn: turn, failed: true, keepPrompt: false);
      if (turn is _PiCommandTurn && !turn.acceptance.isCompleted) {
        turn.acceptance.completeError(PiTurnCancelledException(sessionId: sessionId), StackTrace.current);
      }
    }
    _clearCompaction(sessionId: sessionId);
    if (hadQueuedPresentations) _emitQueueUpdate(sessionId: sessionId, state: state);
    _extensionUi.cancelForOwner(sessionId: sessionId, processGeneration: null);
    var forceTeardown = false;
    try {
      final idleReap = state.idleReap;
      if (idleReap != null) await idleReap;
      if (connection != null) {
        switch (await _processes.abort(connection: connection)) {
          case PiSessionAbortAcknowledged():
            break;
          case PiSessionAbortProcessExited(:final innerError, :final innerStackTrace):
            forceTeardown = true;
            if (!processExitIsExpected) {
              Log.w("[pi] abort command failed for session id=$sessionId", innerError, innerStackTrace);
            }
        }
      }
    } on TimeoutException catch (error, stack) {
      forceTeardown = true;
      if (!processExitIsExpected) {
        Log.w(
          "[pi] abort acknowledgement timed out; forcing process replacement for session id=$sessionId",
          error,
          stack,
        );
      }
    } on Object catch (error, stack) {
      forceTeardown = true;
      Log.w("[pi] abort command failed for session id=$sessionId", error, stack);
    } finally {
      try {
        if (forceTeardown) {
          await _processes.teardown(sessionId: sessionId, gracefulTimeout: Duration.zero);
        } else {
          await _processes.teardown(sessionId: sessionId);
        }
      } finally {
        if (identical(state.aborting, aborting)) state.aborting = null;
        _emitTurnUsage(sessionId: sessionId);
        aborting.done.complete();
        // A prompt sent during the stop keeps the session busy.
        _settleStatus(sessionId: sessionId, state: state);
      }
    }
  }

  Future<Set<String>> interruptActiveWork({required Duration budget}) {
    return () async {
      final activeSessionIds = <String>{
        for (final entry in _sessions.entries)
          if (entry.value.hasWork) entry.key,
      };
      if (activeSessionIds.isEmpty) return const <String>{};
      await Future.wait([
        for (final sessionId in activeSessionIds) _abort(sessionId: sessionId, processExitIsExpected: true),
      ]);
      if (currentWorkState != PluginWorkState.idle) {
        await workState.firstWhere((state) => state == PluginWorkState.idle);
      }
      return Set<String>.unmodifiable(activeSessionIds);
    }().timeout(budget);
  }

  Future<void> forgetSession({required String sessionId}) async {
    final state = _sessions.remove(sessionId);
    _turnUsage.take(sessionId: sessionId);
    if (state != null) {
      state.generation++;
      state.idleGeneration++;
      for (final turn in state.turns) {
        _dispatcher.cancelPrompt(sessionId: sessionId, promptId: turn.promptId);
        if (turn is _PiCommandTurn && !turn.acceptance.isCompleted) {
          turn.acceptance.completeError(PiTurnCancelledException(sessionId: sessionId), StackTrace.current);
        }
        // The session is gone; the bridge skips the notice when it tries again.
        if (turn is _PiQueuedPromptTurn) {
          turn.settleReach(
            reach: turn.userMessageEmitted ? PluginSesoriPromptReach.read : PluginSesoriPromptReach.dropped,
          );
        }
      }
      state
        ..active = null
        ..agentRunning = false
        ..inFlight.clear()
        ..queue.clear();
    }
    final idleReap = state?.idleReap;
    if (idleReap != null) {
      try {
        await idleReap;
      } on Object catch (error, stackTrace) {
        Log.w("[pi] idle process teardown failed while forgetting $sessionId", error, stackTrace);
      }
    }
    _extensionUi.cancelForOwner(sessionId: sessionId, processGeneration: null);
    final pendingDirectory = _pendingNewDirectories.remove(sessionId);
    await _processes.forgetSession(
      sessionId: sessionId,
      knownDirectories: {?state?.directory, ?pendingDirectory},
    );
    _dispatcher.forgetSession(sessionId: sessionId);
    _syncWorkState();
  }

  Set<String> _descendantIds({required String rootId, required List<PluginSession> sessions}) {
    final children = <String, List<String>>{};
    for (final session in sessions) {
      final parent = session.parentID;
      if (parent != null) (children[parent] ??= []).add(session.id);
    }
    final descendants = <String>{};
    final pending = [...?children[rootId]];
    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (!descendants.add(id)) continue;
      pending.addAll(children[id] ?? const []);
    }
    return descendants;
  }

  void _handleIdleTimeoutChange(Duration? _) {
    if (_disposed) return;
    for (final entry in _sessions.entries) {
      final state = entry.value;
      if (state.hasWork || state.residentGeneration == null || state.idleReap != null) continue;
      _scheduleIdleReap(sessionId: entry.key, state: state);
    }
  }

  void _scheduleIdleReap({required String sessionId, required _PiSessionTurnState state}) {
    final generation = ++state.idleGeneration;
    final idleTimeout = _resolveIdleTimeout();
    if (idleTimeout == null) return;
    unawaited(() async {
      await _clock.delay(duration: idleTimeout);
      if (_disposed || !identical(_sessions[sessionId], state) || state.hasWork || state.idleGeneration != generation) {
        return;
      }
      await _tearDownIdle(sessionId: sessionId, state: state, generation: generation);
    }());
  }

  /// Ends [sessionId]'s idle resident process now, as the idle reap would, so
  /// the next turn starts a fresh process that lists its MCP tools again.
  /// Keeps a process that holds work. Never throws.
  Future<PluginSessionRelease> releaseProcess({required String sessionId}) async {
    final state = _sessions[sessionId];
    if (_disposed || state == null || state.residentGeneration == null) return PluginSessionRelease.notHeld;
    // A reap already ends it.
    if (state.idleReap != null) return PluginSessionRelease.released;
    if (state.hasWork) {
      Log.i("[pi] kept the process of $sessionId on release: it holds work");
      return PluginSessionRelease.kept;
    }
    // Moving the generation on disarms the idle reap this release replaces.
    final generation = ++state.idleGeneration;
    try {
      await _tearDownIdle(sessionId: sessionId, state: state, generation: generation);
    } on Object catch (error, stackTrace) {
      // The session no longer counts the process as its own, so the next
      // turn starts a fresh one either way.
      Log.w("[pi] releasing the process of $sessionId failed", error, stackTrace);
    }
    return PluginSessionRelease.released;
  }

  /// Ends the idle [sessionId]'s process, and forgets [state] unless a turn
  /// or a newer reap claimed it meanwhile.
  Future<void> _tearDownIdle({
    required String sessionId,
    required _PiSessionTurnState state,
    required int generation,
  }) async {
    _extensionUi.cancelForOwner(sessionId: sessionId, processGeneration: null);
    state.residentGeneration = null;
    final teardown = _processes.teardown(sessionId: sessionId);
    state.idleReap = teardown;
    unawaited(_activeIdleReaps.track(operation: teardown));
    try {
      await teardown;
    } finally {
      if (identical(state.idleReap, teardown)) state.idleReap = null;
    }
    if (identical(_sessions[sessionId], state) && state.idleGeneration == generation) {
      _sessions.remove(sessionId);
    }
  }

  bool _isCurrent({
    required String sessionId,
    required _PiSessionTurnState state,
    required _PiTurn turn,
    required int generation,
  }) =>
      _ownsTurn(sessionId: sessionId, state: state, turn: turn, generation: generation) &&
      (turn is! _PiQueuedPromptTurn || turn.queueState != _PiQueueState.cancelled);

  bool _ownsTurn({
    required String sessionId,
    required _PiSessionTurnState state,
    required _PiTurn turn,
    required int generation,
  }) =>
      !_disposed &&
      identical(_sessions[sessionId], state) &&
      identical(state.active, turn) &&
      state.generation == generation;

  void _releaseQueuedPresentation({
    required String sessionId,
    required _PiSessionTurnState state,
    required _PiQueuedPromptTurn turn,
  }) {
    if (turn.queueState != _PiQueueState.visible) return;
    turn.queueState = _PiQueueState.released;
    _emitQueueUpdate(sessionId: sessionId, state: state);
  }

  void _cancelQueuedPresentation({
    required String sessionId,
    required _PiSessionTurnState state,
    required _PiQueuedPromptTurn turn,
  }) {
    if (turn.queueState != _PiQueueState.visible) return;
    turn.queueState = _PiQueueState.cancelled;
    // The user cancelled it: nothing sends it again.
    turn.settleReach(reach: PluginSesoriPromptReach.read);
    _emitQueueUpdate(sessionId: sessionId, state: state);
  }

  void _emitQueueUpdate({required String sessionId, required _PiSessionTurnState state}) {
    _emit(
      BridgeSseQueuedPromptsUpdated(
        sessionID: sessionId,
        prompts: queuedPrompts(sessionId: sessionId),
      ),
    );
  }

  void _syncWorkState() => _workState.set(
    _sessions.values.any((state) => state.hasWork) ? PluginWorkState.busy : PluginWorkState.idle,
  );

  void _emit(BridgeSseEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  /// [shutdownBudget] `null` means no deadline.
  Future<void> dispose({Duration? shutdownBudget = const Duration(seconds: 15)}) =>
      _disposeFuture ??= _dispose(shutdownBudget: shutdownBudget);

  Future<void> _dispose({required Duration? shutdownBudget}) async {
    _disposed = true;
    for (final entry in _sessions.entries) {
      final state = entry.value;
      state.generation++;
      state.idleGeneration++;
      for (final turn in state.turns) {
        _dispatcher.cancelPrompt(sessionId: entry.key, promptId: turn.promptId);
        if (turn is _PiQueuedPromptTurn) turn.settleUnechoed(reach: PluginSesoriPromptReach.failed);
        if (turn is _PiCommandTurn && !turn.acceptance.isCompleted) {
          turn.acceptance.completeError(const PiRpcDisposedException(), StackTrace.current);
        }
      }
    }
    await _subscriptions.cancel();
    await _extensionUi.dispose();
    await _processes.dispose(shutdownBudget: shutdownBudget);
    await _activeIdleReaps.drain();
    _sessions.clear();
    _pendingNewDirectories.clear();
    await _events.close();
    await _workState.close();
  }
}

/// A stop in progress.
final class _PiAbort({
  /// Completes once the stop has landed.
  required final Completer<void> done,

  /// The process generation being aborted, or null when no process ran. Its
  /// turn has ended, but Pi still closes the stopped response with an aborted
  /// message end.
  required final int? generation,
});
