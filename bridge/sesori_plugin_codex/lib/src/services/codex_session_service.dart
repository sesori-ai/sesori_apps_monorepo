import "dart:async";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show normalizeProjectDirectory, sesoriAgentInstructions;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../codex_config_reader.dart";
import "../codex_metadata_repository.dart";
import "../models/codex_background_terminals.dart";
import "../models/codex_collaboration_mode.dart";
import "../models/codex_fork_refusal.dart";
import "../models/codex_replay_tool_disposition.dart";
import "../models/codex_rewind_refusal.dart";
import "../models/codex_unsubscribe_result.dart";
import "../repositories/codex_catalog_repository.dart";
import "../repositories/codex_message_repository.dart";
import "../repositories/codex_model_repository.dart";
import "../repositories/codex_skill_repository.dart";
import "../repositories/codex_sub_agent_tracker.dart";
import "../repositories/codex_thread_repository.dart";
import "../repositories/codex_tool_outcome_repository.dart";
import "../repositories/mappers/codex_session_mapper.dart";
import "../repositories/models/codex_resumed_thread.dart";
import "../repositories/models/codex_session_deletion.dart";
import "../repositories/models/codex_session_record.dart";
import "../repositories/models/codex_sub_agent_rollout_fact.dart";
import "../repositories/models/codex_thread_record.dart";
import "codex_account_server_service.dart";
import "codex_side_question_prompt_builder.dart";

final class const CodexSessionMessageRead._({
  required final CodexPreparedMessageRead _messages,
  required final List<CodexThreadRecord> _children,
  required final Map<String, CodexSubAgentReplayData> _childReplayDataById,
  required final Map<String, PluginToolStatus> _structuredToolStatusByCallId,
  required final CodexConfigDefaults _config,
});

final class const CodexSubAgentThreadAnnouncement({
  required final CodexThreadRecord child,
  required final PluginSessionStatus status,
  required final List<BridgeSseEvent> events,
});

/// Layer-3 coordination for the migrated Codex session operations.
class CodexSessionService({
  required final CodexCatalogRepository _catalogRepository,
  required final CodexMessageRepository _messageRepository,
  required final CodexMetadataRepository _metadataRepository,
  required final CodexToolOutcomeRepository _toolOutcomeRepository,
  required final CodexSubAgentTracker _subAgentTracker,
  required final CodexSessionMapper _sessionMapper,
  required final SesoriMcpAccess _sesoriMcp,
  required final CodexAccountServerService _accountServers,
  required final String _launchDirectory,
}) {
  static const String compactionCommandName = "compact";

  static final PluginCommand _compactionCommand = PluginCommand.compaction(name: compactionCommandName);

  static const _sideQuestionPromptBuilder = CodexSideQuestionPromptBuilder();

  CodexThreadRepository? _threadRepository;
  CodexThreadRepository Function({required String accountId})? _accountThreadRepository;
  CodexModelRepository? _modelRepository;
  CodexSkillRepository? _skillRepository;
  final Set<String> _loadedThreads = {};

  /// `thread/unsubscribe` requests still in flight. A resume waits for its
  /// thread's, so Codex never sees the unsubscribe after the resume that
  /// subscribes again.
  final Map<String, Future<void>> _releasingThreads = {};

  /// Released threads whose `thread/unsubscribe` got no answer: Codex may or
  /// may not have dropped the subscription. The next turn resumes them like
  /// any released thread, and a later release retries the unsubscribe.
  final Set<String> _unconfirmedUnsubscribes = {};

  /// Released threads whose `thread/closed` a release waits for, so the
  /// thread's writer lock is free when the release returns.
  final Map<String, Completer<void>> _closingThreads = {};

  /// How long a release waits for Codex to unload the thread it let go of.
  /// Codex unloads an idle thread at once (see `thread_unload_delay_secs`);
  /// this only bounds a slow shutdown.
  static const Duration _unloadTimeout = Duration(seconds: 5);

  /// The `thread/resume` in flight per thread. A second caller shares it
  /// instead of resuming again, and a release skips the thread, so the
  /// unsubscribe never races the resume.
  final Map<String, Future<CodexResumedThread>> _pendingResumes = {};
  final Map<String, String> _threadModels = {};

  /// The models Codex last listed; empty until it listed them once.
  List<PluginModel> _listedModels = const [];

  /// The folders Codex listed each command for since the start.
  final Map<String, Set<String>> _commandDirectories = {};
  final Set<String> _announcedSubAgentThreadIds = {};
  final Set<String> _deletedSubAgentThreadIds = {};

  /// [threadRepository] routes each thread's requests to the server the
  /// thread lives on; [accountThreadRepository] starts threads on an
  /// account's server.
  void attachAppServerRepositories({
    required CodexThreadRepository threadRepository,
    required CodexThreadRepository Function({required String accountId}) accountThreadRepository,
    required CodexModelRepository modelRepository,
    required CodexSkillRepository skillRepository,
  }) {
    _threadRepository = threadRepository;
    _accountThreadRepository = accountThreadRepository;
    _modelRepository = modelRepository;
    _skillRepository = skillRepository;
  }

  void detachAppServerRepositories() {
    _threadRepository = null;
    _accountThreadRepository = null;
    _modelRepository = null;
    _skillRepository = null;
    _loadedThreads.clear();
    _unconfirmedUnsubscribes.clear();
    _pendingResumes.clear();
    // The dropped connection unloads what it held, so no release waits for a
    // `thread/closed` it will never get.
    for (final closing in _closingThreads.values) {
      closing.complete();
    }
    _closingThreads.clear();
    // An unsubscribe still in flight is kept: a resume waits for it to settle
    // even across a reconnect. The dropped connection fails it promptly.
    _threadModels.clear();
    _announcedSubAgentThreadIds.clear();
    _deletedSubAgentThreadIds.clear();
    _subAgentTracker.clear();
  }

  Future<List<PluginSession>> listAllSessions({required Set<String> knownDirectories}) =>
      _catalogRepository.listAllSessions(knownDirectories: knownDirectories);

  Future<List<PluginSession>> getSessions({required String projectId}) =>
      _catalogRepository.getSessions(projectId: projectId);

  /// Persisted children of [sessionId] plus the live children this connection
  /// learned that Codex has not flushed to a rollout yet.
  Future<List<PluginSession>> getChildSessions({required String sessionId}) async {
    final persisted = await _catalogRepository.getChildSessions(sessionId: sessionId);
    final persistedIds = {for (final session in persisted) session.id};
    return [
      ...persisted,
      for (final child in _subAgentTracker.childrenOf(parentId: sessionId))
        if (!persistedIds.contains(child.id))
          _sessionMapper.mapThread(
            record: child,
            fallbackDirectory: _launchDirectory,
            parentSessionId: child.parentId,
          ),
    ];
  }

  /// Restores persisted parent relationships before a new app-server
  /// connection can deliver child approval requests. Persisted children are
  /// inactive until live status evidence says otherwise.
  Future<void> hydratePersistedChildAncestry() async {
    final List<CodexSessionRecord> records;
    try {
      records = await _catalogRepository.listSessionRecords();
    } on Object catch (error, stackTrace) {
      Log.w("[codex] failed to hydrate persisted child ancestry", error, stackTrace);
      return;
    }
    final pending = {
      for (final record in records)
        if (record.parentId != null) record.id: record,
    };
    while (pending.isNotEmpty) {
      var progressed = false;
      for (final record in pending.values.toList(growable: false)) {
        if (pending.containsKey(record.parentId)) continue;
        _recordPersistedChild(record: record);
        pending.remove(record.id);
        progressed = true;
      }
      if (progressed) continue;
      Log.w("[codex] skipped cyclic persisted child ancestry");
      break;
    }
  }

  void _recordPersistedChild({required CodexSessionRecord record}) =>
      _subAgentTracker.record(child: _sessionMapper.mapPersistedThread(record: record));

  List<CodexThreadRecord> knownChildThreads({required String sessionId}) =>
      _subAgentTracker.childrenOf(parentId: sessionId);

  /// Resolves and records a child named by `subAgentActivity started`, then
  /// maps its ordered creation/status events. A repeated activity returns
  /// `null` and never announces the child twice. The activity's resolved
  /// [model] and [reasoningEffort] win over the child's `thread/read` values.
  Future<CodexSubAgentThreadAnnouncement?> handleSubAgentStarted({
    required String childThreadId,
    required String parentThreadId,
    required String callId,
    required String parentDirectory,
    required String? agentPath,
    required String? model,
    required String? reasoningEffort,
    required PluginSessionStatus status,
  }) async {
    if (_deletedSubAgentThreadIds.contains(parentThreadId) ||
        _deletedSubAgentThreadIds.contains(childThreadId) ||
        !_announcedSubAgentThreadIds.add(childThreadId)) {
      return null;
    }
    final threadRepository = _connectedThreadRepository;
    // Record the activity's authoritative ancestry before best-effort
    // `thread/read`: approval requests arrive on an independent stream and
    // must resolve to the root even while that enrichment is in flight. A
    // child hydrated from disk is known but has not yet been announced on
    // this connection, so preserve its metadata and continue.
    final trackedChild = _subAgentTracker.child(sessionId: childThreadId);
    var child = switch (trackedChild) {
      null => CodexThreadRecord(
        id: childThreadId,
        name: agentPath,
        directory: parentDirectory,
        createdAt: null,
        updatedAt: null,
        model: model,
        reasoningEffort: reasoningEffort,
        modelProvider: null,
        parentId: parentThreadId,
        agentNickname: null,
        agentPath: agentPath,
      ),
      // The activity's resolved model and effort also win when `thread/read`
      // below fails for a child already known from disk.
      final tracked => CodexThreadRecord(
        id: tracked.id,
        name: tracked.name,
        directory: tracked.directory,
        createdAt: tracked.createdAt,
        updatedAt: tracked.updatedAt,
        model: model ?? tracked.model,
        reasoningEffort: reasoningEffort ?? tracked.reasoningEffort,
        modelProvider: tracked.modelProvider,
        parentId: tracked.parentId,
        agentNickname: tracked.agentNickname,
        agentPath: tracked.agentPath,
      ),
    };
    if (trackedChild == null && !_subAgentTracker.record(child: child)) {
      _announcedSubAgentThreadIds.remove(childThreadId);
      return null;
    }
    // The observed 0.148.0 sequence reports a pre-start idle status before
    // this authoritative activity fact, then active afterwards. Treat the
    // child as pending now so a root completion cannot slip through that gap.
    final startedStatus = _isActiveStatus(status: status) ? status : const PluginSessionStatus.busy();
    _subAgentTracker.setChildActive(childId: childThreadId, active: true);
    CodexThreadRecord? read;
    try {
      read = await threadRepository.readThread(threadId: childThreadId);
    } on Object catch (error, stackTrace) {
      Log.w(
        "[codex] failed to read sub-agent thread $childThreadId of $parentThreadId; using the activity item",
        error,
        stackTrace,
      );
    }
    if (!identical(_threadRepository, threadRepository) ||
        _deletedSubAgentThreadIds.contains(parentThreadId) ||
        _deletedSubAgentThreadIds.contains(childThreadId)) {
      return null;
    }
    if (read != null) {
      child = CodexThreadRecord(
        id: childThreadId,
        name: read.agentNickname ?? read.name ?? agentPath,
        directory: parentDirectory,
        createdAt: read.createdAt,
        updatedAt: read.updatedAt,
        model: model ?? read.model,
        reasoningEffort: reasoningEffort ?? read.reasoningEffort,
        modelProvider: read.modelProvider,
        parentId: parentThreadId,
        agentNickname: read.agentNickname,
        agentPath: agentPath ?? trackedChild?.agentPath,
      );
      _subAgentTracker.replaceChild(child: child);
    }
    final tile = _subAgentTracker.observeStarted(
      child: child,
      callId: callId,
      status: PluginToolStatus.running,
    );
    return CodexSubAgentThreadAnnouncement(
      child: child,
      status: startedStatus,
      events: [
        ..._sessionMapper.mapChildStarted(
          child: child,
          fallbackDirectory: _launchDirectory,
          status: startedStatus,
        ),
        if (tile != null) _sessionMapper.mapSubAgentTile(task: tile),
      ],
    );
  }

  List<BridgeSseEvent> observeSubAgentRolloutFact({
    required String sessionId,
    required CodexSubAgentRolloutFact fact,
  }) {
    final task = switch (fact) {
      CodexSubAgentSpawnFact() => _subAgentTracker.observeSpawn(parentId: sessionId, fact: fact),
      CodexSubAgentInitialInputFact() => _subAgentTracker.observeInitialInput(childId: sessionId, fact: fact),
      CodexSubAgentStartedActivityFact() => null,
    };
    return task == null ? const [] : [_sessionMapper.mapSubAgentTile(task: task)];
  }

  bool hasRenderedSubAgentTile({required String sessionId, required String callId}) =>
      _subAgentTracker.hasRenderedTile(parentId: sessionId, callId: callId);

  List<BridgeSseEvent> finishSubAgent({
    required String childSessionId,
    required PluginToolStatus status,
    required String? turnId,
  }) {
    final task = _subAgentTracker.finish(
      childId: childSessionId,
      status: status,
      turnId: turnId,
    );
    return task == null ? const [] : [_sessionMapper.mapSubAgentTile(task: task)];
  }

  List<BridgeSseEvent> cancelOpenSubAgents({required Set<String>? sessionIds}) => [
    for (final task in _subAgentTracker.cancelOpen(sessionIds: sessionIds)) _sessionMapper.mapSubAgentTile(task: task),
  ];

  Set<String> get deferredRootIds => _subAgentTracker.deferredRootIds;

  bool isActiveTrackedChild({required String sessionId}) => _subAgentTracker.isChildActive(sessionId: sessionId);

  /// The root session [sessionId]'s sub-agent tree rolls up to, or null for a
  /// root.
  String? rootSessionId({required String sessionId}) => _subAgentTracker.rootOf(sessionId: sessionId);

  /// Every persisted or live descendant currently known below [sessionId].
  Set<String> scopedDescendantSessionIds({required String sessionId}) => Set.unmodifiable(
    _subAgentTracker.descendantsOf(parentId: sessionId).map((child) => child.id),
  );

  void markSessionsDeleted({required Iterable<String> sessionIds}) {
    _deletedSubAgentThreadIds.addAll(sessionIds);
  }

  /// The source sessions whose pending input belongs on [sessionId]'s screen,
  /// plus the top-most root id each snapshot should use for display routing.
  ({String displaySessionId, List<String> sourceSessionIds}) pendingInputScope({
    required String sessionId,
  }) {
    final displaySessionId = _subAgentTracker.rootOf(sessionId: sessionId) ?? sessionId;
    return (
      displaySessionId: displaySessionId,
      sourceSessionIds: [
        sessionId,
        for (final child in _subAgentTracker.descendantsOf(parentId: sessionId)) child.id,
      ],
    );
  }

  /// Restores canonical child ancestry from a resumed thread response. This
  /// path replaces the live spawn activity after a bridge reconnect.
  void observeResumedThread({
    required CodexThreadRecord thread,
    required PluginSessionStatus status,
  }) {
    final parentId = thread.parentId;
    if (parentId == null ||
        _deletedSubAgentThreadIds.contains(parentId) ||
        _deletedSubAgentThreadIds.contains(thread.id)) {
      return;
    }
    _subAgentTracker.record(child: thread);
    _subAgentTracker.setChildActive(
      childId: thread.id,
      active: _isActiveStatus(status: status),
    );
  }

  void observeTurnStarted({
    required String sessionId,
    required String? turnId,
  }) {
    _subAgentTracker.cancelDeferredRootIdle(rootId: sessionId);
    if (turnId != null) {
      _subAgentTracker.observeTurnStarted(childId: sessionId, turnId: turnId);
    }
  }

  void observeSessionStatus({required String sessionId, required PluginSessionStatus status}) =>
      _subAgentTracker.setChildActive(
        childId: sessionId,
        active: _isActiveStatus(status: status),
      );

  /// Applies root/child busy policy to already-mapped notification events and
  /// returns the complete ordered sequence the plugin should buffer.
  List<BridgeSseEvent> coordinateSessionEvents({
    required String? sessionId,
    required bool sessionIsIdle,
    required bool activityChanged,
    required bool sessionClosed,
    required Iterable<BridgeSseEvent> events,
  }) {
    final mappedEvents = events.toList(growable: false);
    final coordinated = <BridgeSseEvent>[
      if (sessionClosed && activityChanged && sessionId != null && _subAgentTracker.isChild(sessionId: sessionId))
        BridgeSseSessionStatus(
          sessionID: sessionId,
          status: const PluginSessionStatus.idle(),
        ),
    ];
    final shouldDeferIdle =
        sessionId != null && sessionIsIdle && _subAgentTracker.busyChildIds(rootId: sessionId).isNotEmpty;
    for (final event in mappedEvents) {
      if (shouldDeferIdle && _isSessionIdleEvent(event: event, sessionId: sessionId)) {
        _subAgentTracker.deferRootIdle(rootId: sessionId);
      } else {
        coordinated.add(event);
      }
    }
    final releasedRoot = sessionId == null ? null : _subAgentTracker.releaseRootIdleIfSettled(childId: sessionId);
    if (releasedRoot != null) {
      coordinated.addAll(_rootIdleEvents(rootId: releasedRoot));
    }
    if (activityChanged || releasedRoot != null) {
      coordinated.add(const BridgeSseProjectUpdated());
    }
    return coordinated;
  }

  Map<String, PluginSessionStatus> effectiveSessionStatuses({
    required Map<String, PluginSessionStatus> ownStatuses,
  }) {
    final effective = Map<String, PluginSessionStatus>.of(ownStatuses);
    for (final rootId in _subAgentTracker.activeRootIds) {
      if (!_isActiveStatus(status: effective[rootId])) {
        effective[rootId] = const PluginSessionStatus.busy();
      }
    }
    return Map.unmodifiable(effective);
  }

  List<PluginProjectActivitySummary> getActiveSessionsSummary({
    required Map<String, PluginSessionStatus> ownStatuses,
    required Set<String> pendingInputSessionIds,
    required Map<String, String> projectIdBySession,
  }) {
    final rootSessionIds = {
      for (final sessionId in ownStatuses.keys)
        if (!_subAgentTracker.isChild(sessionId: sessionId)) sessionId,
      ..._subAgentTracker.activeRootIds,
      for (final sessionId in pendingInputSessionIds) _subAgentTracker.rootOf(sessionId: sessionId) ?? sessionId,
    };
    final byProject = <String, List<PluginActiveSession>>{};
    for (final sessionId in rootSessionIds) {
      final running = _isActiveStatus(status: ownStatuses[sessionId]);
      final descendants = _subAgentTracker.descendantsOf(parentId: sessionId);
      final awaitingInput =
          pendingInputSessionIds.contains(sessionId) ||
          descendants.any((child) => pendingInputSessionIds.contains(child.id));
      final busyChildIds = _subAgentTracker.busyChildIds(rootId: sessionId);
      if (!running && !awaitingInput && busyChildIds.isEmpty) continue;
      final projectId = projectIdBySession[sessionId] ?? directoryForSession(sessionId: sessionId);
      (byProject[projectId] ??= []).add(
        PluginActiveSession(
          id: sessionId,
          mainAgentRunning: running,
          awaitingInput: awaitingInput,
          isRetrying: false,
          childSessionIds: busyChildIds,
        ),
      );
    }
    return [
      for (final entry in byProject.entries)
        PluginProjectActivitySummary(
          id: entry.key,
          activeSessions: entry.value,
        ),
    ];
  }

  /// The named session and every persisted or live descendant below it.
  Future<List<String>> getSessionSubtreeIds({required String sessionId}) async {
    List<CodexSessionRecord> persisted;
    try {
      persisted = await _catalogRepository.listSessionRecords();
    } on Object catch (error, stackTrace) {
      Log.w(
        "[codex] failed to enumerate persisted descendants of $sessionId; deleting known live descendants only",
        error,
        stackTrace,
      );
      persisted = const [];
    }
    final childrenByParent = <String, Set<String>>{};
    for (final record in persisted) {
      final parentId = record.parentId;
      if (parentId != null) (childrenByParent[parentId] ??= {}).add(record.id);
    }
    for (final child in _subAgentTracker.descendantsOf(parentId: sessionId)) {
      final parentId = child.parentId;
      if (parentId != null) (childrenByParent[parentId] ??= {}).add(child.id);
    }
    final subtree = <String>[sessionId];
    final seen = <String>{sessionId};
    for (var index = 0; index < subtree.length; index++) {
      for (final childId in childrenByParent[subtree[index]] ?? const <String>{}) {
        if (seen.add(childId)) subtree.add(childId);
      }
    }
    return subtree;
  }

  /// Deletes the already-resolved subtree child-first and clears all
  /// service-owned child lifecycle state. Returns any root-idle events released
  /// when the named session itself was a child of a retained root.
  Future<List<BridgeSseEvent>> deleteSessionSubtree({required List<String> sessionIds}) async {
    if (sessionIds.isEmpty) return const [];
    markSessionsDeleted(sessionIds: sessionIds);
    for (final sessionId in sessionIds) {
      _subAgentTracker.setChildActive(childId: sessionId, active: false);
    }
    final tileEvents = cancelOpenSubAgents(sessionIds: sessionIds.toSet());
    final releasedRoot = _subAgentTracker.releaseRootIdleIfSettled(childId: sessionIds.first);
    for (final sessionId in sessionIds.reversed) {
      await _deleteSession(sessionId: sessionId);
    }
    _subAgentTracker.forget(sessionId: sessionIds.first);
    return [
      ...tileEvents,
      if (releasedRoot != null) ...[
        ..._rootIdleEvents(rootId: releasedRoot),
        const BridgeSseProjectUpdated(),
      ],
    ];
  }

  bool _isSessionIdleEvent({required BridgeSseEvent event, required String sessionId}) =>
      (event is BridgeSseSessionIdle && event.sessionID == sessionId) ||
      (event is BridgeSseSessionStatus && event.sessionID == sessionId);

  List<BridgeSseEvent> _rootIdleEvents({required String rootId}) => [
    BridgeSseSessionStatus(
      sessionID: rootId,
      status: const PluginSessionStatus.idle(),
    ),
    BridgeSseSessionIdle(sessionID: rootId),
  ];

  bool _isActiveStatus({required PluginSessionStatus? status}) =>
      status is PluginSessionStatusBusy || status is PluginSessionStatusRetry;

  Future<List<PluginCommand>> getCommands({required String? projectId}) async {
    return (await _resolveCommands(projectId: projectId)).commands;
  }

  Future<({List<PluginCommand> commands, bool usedFallback})> _resolveCommands({
    required String? projectId,
  }) async {
    final target = normalizeProjectDirectory(directory: projectId ?? _launchDirectory);
    final List<PluginCommand> commands;
    try {
      commands = await _connectedSkillRepository.listCommands(cwd: target);
      for (final command in commands) {
        (_commandDirectories[command.name] ??= {}).add(target);
      }
    } on Object catch (error, stackTrace) {
      Log.w(
        "[codex] skill discovery failed; exposing compact only",
        error,
        stackTrace,
      );
      return (commands: [_compactionCommand], usedFallback: true);
    }
    if (commands.any((command) => command.name == compactionCommandName)) {
      return (commands: commands, usedFallback: false);
    }
    return (commands: [...commands, _compactionCommand], usedFallback: false);
  }

  Future<List<PluginAgent>> getAgents({required String projectId}) async {
    final options = await _resolveModelOptions(projectId: projectId);
    return options.agents;
  }

  Future<PluginProvidersResult> getProviders({
    required String projectId,
  }) async {
    final options = await _resolveModelOptions(projectId: projectId);
    return options.providers;
  }

  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({required String projectId}) async {
    final modelOptionsFuture = _resolveModelOptions(projectId: projectId);
    final commandsFuture = _resolveCommands(projectId: projectId);
    final (modelOptions, commands) = await (modelOptionsFuture, commandsFuture).wait;
    return PluginSessionOptionsDiscoveryResult.observed(
      options: PluginSessionOptions(
        agents: modelOptions.agents,
        providers: modelOptions.providers,
        commands: commands.commands,
        completeness: modelOptions.usedFallback || commands.usedFallback
            ? PluginSessionOptionsCompleteness.partial
            : PluginSessionOptionsCompleteness.complete,
      ),
    );
  }

  /// Starts the thread on [accountId]'s server, or on the shared one.
  Future<CodexThreadRecord> startThread({
    required String? accountId,
    required String cwd,
    required String? model,
    required bool fastMode,
  }) async {
    final accountThreadRepository = _accountThreadRepository;
    if (accountThreadRepository == null) throw StateError("codex app-server API is not connected");
    final repository = accountId == null ? _connectedThreadRepository : accountThreadRepository(accountId: accountId);
    final sesoriMcp = _sesoriMcp.mint();
    await _loadSesoriSkills();
    final thread = await repository.startThread(
      cwd: cwd,
      model: model,
      fastMode: fastMode,
      developerInstructions: await _developerInstructions(cwd: cwd),
      sesoriMcp: sesoriMcp,
    );
    if (sesoriMcp != null) _sesoriMcp.bind(launch: sesoriMcp, backendSessionId: thread.id);
    _accountServers.assign(threadId: thread.id, accountId: accountId);
    _loadedThreads.add(thread.id);
    _rememberThreadModel(threadId: thread.id, model: thread.model ?? model);
    return thread;
  }

  /// Routes [threadId] to the server of the account it runs on, as
  /// [_accountFor] resolves it. A thread that moves, because its account was
  /// removed or the user switched its session to another account, is resumed
  /// on its new server by the next turn.
  void useAccount({required String threadId, required String? accountId}) {
    final wanted = _accountFor(threadId: threadId, binding: accountId);
    final routed = _accountServers.isRouted(threadId: threadId);
    final previous = _accountServers.accountOf(threadId: threadId);
    if (routed && previous == wanted) return;
    _accountServers.assign(threadId: threadId, accountId: wanted);
    if (!routed) return;
    _loadedThreads.remove(threadId);
    unawaited(_stopUnusedAccountServer(accountId: previous));
  }

  /// Moves every thread of the removed [accountId] to the shared server
  /// before its server stops, so no request naming one starts that server
  /// again; each resumes there with its next turn. Returns the moved threads,
  /// with the sub-agents they spawned that the server never reported.
  List<String> leaveAccount({required String accountId}) {
    final onAccount = _accountServers.threadsOn(accountId: accountId);
    final threadIds = {
      ...onAccount,
      for (final threadId in onAccount)
        for (final child in _subAgentTracker.descendantsOf(parentId: threadId)) child.id,
    }.toList();
    for (final threadId in threadIds) {
      _accountServers.assign(threadId: threadId, accountId: null);
      _loadedThreads.remove(threadId);
      _unconfirmedUnsubscribes.remove(threadId);
    }
    return threadIds;
  }

  /// The one lookup from a session to its account. A session's binding is
  /// set when it is created, changes when the user switches its account, and
  /// reads null once that account is removed, which puts it on the
  /// computer's login. A sub-agent's own binding is
  /// always null: it runs where its root session does.
  String? _accountFor({required String threadId, required String? binding}) {
    final rootId = _subAgentTracker.rootOf(sessionId: threadId);
    if (rootId == null || !_accountServers.isRouted(threadId: rootId)) return binding;
    return _accountServers.accountOf(threadId: rootId);
  }

  Future<CodexResumedThread?> resumeThreadIfNeeded({
    required String threadId,
    required bool force,
  }) async {
    // Checked first, so a turn on a loaded thread still waits for a forced
    // resume in flight.
    final pending = _pendingResumes[threadId];
    if (pending != null) {
      // The caller that started the resume applies what it reveals.
      await pending;
      return null;
    }
    if (!force && _loadedThreads.contains(threadId)) return null;
    final resume = _resumeThread(threadId: threadId);
    _pendingResumes[threadId] = resume;
    try {
      return await resume;
    } finally {
      _pendingResumes.removeWhere((id, entry) => id == threadId && identical(entry, resume));
    }
  }

  Future<CodexResumedThread> _resumeThread({required String threadId}) async {
    // A reconnect while this awaits leaves it to the new connection's callers.
    final repository = _connectedThreadRepository;
    await _releasingThreads[threadId];
    // The rollout's directory adds the thread's project config layers, whose
    // developer_instructions the resume would otherwise replace.
    final cwd = (await _catalogRepository.findSessionById(sessionId: threadId))?.cwd;
    final sesoriMcp = _sesoriMcp.mint();
    if (sesoriMcp != null) _sesoriMcp.bind(launch: sesoriMcp, backendSessionId: threadId);
    await _loadSesoriSkills();
    final developerInstructions = await _developerInstructions(cwd: cwd);
    _throwIfReconnected(repository: repository);
    final CodexResumedThread resumed;
    try {
      resumed = await repository.resumeThread(
        threadId: threadId,
        developerInstructions: developerInstructions,
        sesoriMcp: sesoriMcp,
      );
    } on TimeoutException {
      // Codex may still have applied the resume, so the thread may be
      // subscribed: the next turn resumes it again, and a release retries.
      if (identical(_threadRepository, repository)) {
        _loadedThreads.remove(threadId);
        _unconfirmedUnsubscribes.add(threadId);
      }
      rethrow;
    }
    _throwIfReconnected(repository: repository);
    _loadedThreads.add(threadId);
    _unconfirmedUnsubscribes.remove(threadId);
    _rememberThreadModel(threadId: threadId, model: resumed.thread.model);
    return resumed;
  }

  void _throwIfReconnected({required CodexThreadRepository repository}) {
    if (!identical(_threadRepository, repository)) {
      throw StateError("codex app-server connection closed before thread/resume finished");
    }
  }

  /// The native turn [beforeMessageId] opens in [threadId], for
  /// [revertThread]. Checks what the edited turn would refuse ([parts]'
  /// attachments) too, so every refusal comes before the revert, which can't
  /// be undone. Changes nothing.
  Future<String> rewindTurnId({
    required String threadId,
    required String beforeMessageId,
    required List<PluginPromptPart> parts,
  }) async {
    _connectedThreadRepository.validateTurnInput(parts: parts);
    final rolloutPath = await _catalogRepository.findRolloutPath(sessionId: threadId);
    if (rolloutPath == null) throw CodexRewindRefusal.unknownMessage.toException(cause: null);
    return _messageRepository.rewindTurnId(
      read: await _messageRepository.prepareMessageRead(rolloutPath: rolloutPath, sessionId: threadId),
      messageId: beforeMessageId,
    );
  }

  /// Removes [beforeTurnId] and every later turn from the loaded [threadId],
  /// so the caller's next `turn/start` sends the edited prompt. Returns the
  /// forced resume an app-server restart needed, for the caller to apply.
  Future<CodexResumedThread?> revertThread({required String threadId, required String beforeTurnId}) async {
    final threadRepository = _connectedThreadRepository;
    CodexResumedThread? resumed;
    try {
      await threadRepository.revertThread(threadId: threadId, beforeTurnId: beforeTurnId);
    } on CodexThreadNotFoundException {
      // The app-server restarted since the thread was loaded: one forced
      // resume, as for `turn/start`.
      resumed = await resumeThreadIfNeeded(threadId: threadId, force: true);
      await threadRepository.revertThread(threadId: threadId, beforeTurnId: beforeTurnId);
    }
    // The revert wrote a new current rollout; the next turn's tail and every
    // history read must follow it at once, not after the next scan.
    try {
      await _catalogRepository.refresh();
    } on Object catch (error, stackTrace) {
      Log.w("[codex] rollout catalog refresh after reverting $threadId failed", error, stackTrace);
    }
    return resumed;
  }

  /// Forks [threadId] through the native turn holding [throughMessageId]
  /// into a new persisted thread in the same directory, without loading or
  /// disturbing the source, which may be running a later turn. Every refusal
  /// comes before Codex creates anything.
  Future<CodexThreadRecord> forkThread({
    required String threadId,
    required String throughMessageId,
  }) async {
    // An old runtime is the reason even when its rollout names the message
    // in a way the turn lookup below can't place.
    _connectedThreadRepository.checkForkSupported();
    final source = await _catalogRepository.findSessionById(sessionId: threadId);
    if (source == null) throw CodexForkRefusal.missingSession.toException(cause: null);
    final lastTurnId = _messageRepository.forkTurnId(
      read: await _messageRepository.prepareMessageRead(rolloutPath: source.rolloutPath, sessionId: threadId),
      messageId: throughMessageId,
    );
    final sesoriMcp = _sesoriMcp.mint();
    await _loadSesoriSkills();
    final fork = await _connectedThreadRepository.forkThread(
      threadId: threadId,
      lastTurnId: lastTurnId,
      developerInstructions: await _developerInstructions(cwd: source.cwd),
      sesoriMcp: sesoriMcp,
    );
    if (sesoriMcp != null) _sesoriMcp.bind(launch: sesoriMcp, backendSessionId: fork.id);
    // The fork is loaded on the source's server.
    _accountServers.assign(
      threadId: fork.id,
      accountId: _accountServers.accountOf(threadId: threadId),
    );
    _loadedThreads.add(fork.id);
    _rememberThreadModel(threadId: fork.id, model: fork.model);
    // The fork wrote its rollout; history reads must find it before the next
    // scan.
    try {
      await _catalogRepository.refresh();
    } on Object catch (error, stackTrace) {
      Log.w("[codex] rollout catalog refresh after forking $threadId failed", error, stackTrace);
    }
    return fork;
  }

  /// Answers [question] on the loaded [threadId] from a throwaway copy of the
  /// thread, so a running turn continues and nothing is written to it.
  /// [activeTurnId] is the turn running now, if any; otherwise the copy is
  /// taken after the thread's latest turn.
  Future<PluginSideAnswer> askSideQuestion({
    required String threadId,
    required String? activeTurnId,
    required String question,
    required List<PluginSideExchange> history,
  }) async {
    final threadRepository = _connectedThreadRepository;
    final expectedTurnId = activeTurnId ?? await threadRepository.latestTurnId(threadId: threadId);
    if (expectedTurnId == null) return const PluginSideRefused(reason: PluginSideRefusal.noTurnYet);
    final prompt = _sideQuestionPromptBuilder.build(
      question: question,
      history: history,
      maxBytes: threadRepository.samplePromptMaxBytes,
    );
    if (prompt == null) return const PluginSideRefused(reason: PluginSideRefusal.tooLong);
    return await threadRepository.sampleThread(threadId: threadId, expectedTurnId: expectedTurnId, prompt: prompt);
  }

  /// The user's own developer instructions followed by the Sesori note, the
  /// way Codex's TUI adds its own surface note. A thread's
  /// `developerInstructions` replaces the configured value, so sending only
  /// the note would drop the user's. Codex does not persist them, so every
  /// start and resume sends them.
  Future<String> _developerInstructions({required String? cwd}) async {
    final configured = await _connectedThreadRepository.readDeveloperInstructions(cwd: cwd);
    if (configured == null) return sesoriAgentInstructions;
    return "$configured\n\n$sesoriAgentInstructions";
  }

  Future<
    ({CodexResumedThread? resumedThread, String? resolvedModel, String? resolvedEffort, String? turnId, bool started})
  >
  startTurn({
    required String threadId,
    required List<PluginPromptPart> parts,
    required String? clientUserMessageId,
    required String? model,
    required String? effort,
    required CodexCollaborationMode? collaborationMode,
    required bool? fastMode,
  }) async {
    Future<
      ({CodexResumedThread? resumedThread, String? resolvedModel, String? resolvedEffort, String? turnId, bool started})
    >
    start(
      _PreparedTurn prepared,
    ) async {
      final turnId = await _connectedThreadRepository.startTurn(
        threadId: threadId,
        parts: parts,
        skill: null,
        clientUserMessageId: clientUserMessageId,
        model: prepared.model,
        effort: prepared.effort,
        collaborationMode: prepared.mode,
        fastMode: fastMode,
      );
      if (turnId != null) {
        _rememberThreadModel(threadId: threadId, model: prepared.model);
      }
      return (
        resumedThread: prepared.resumedThread,
        resolvedModel: prepared.model,
        resolvedEffort: prepared.effort,
        turnId: turnId,
        started: turnId != null,
      );
    }

    final prepared = await _prepareTurn(
      threadId: threadId,
      forceResume: false,
      model: model,
      effort: effort,
      collaborationMode: collaborationMode,
    );
    try {
      return await start(prepared);
    } on CodexThreadNotFoundException {
      // Exactly one forced-resume retry; the resume may change the thread's
      // model, so everything derived from it is recomputed.
      return await start(
        await _prepareTurn(
          threadId: threadId,
          forceResume: true,
          model: model,
          effort: effort,
          collaborationMode: collaborationMode,
        ),
      );
    }
  }

  Future<({CodexResumedThread? resumedThread, String? resolvedModel, String? resolvedEffort, String? turnId})>
  sendCommand({
    required String threadId,
    required String cwd,
    required String command,
    required String arguments,
    required String? clientUserMessageId,
    required String? model,
    required String? effort,
    required CodexCollaborationMode? collaborationMode,
    required bool fastMode,
  }) async {
    Future<String?> dispatch(_PreparedTurn prepared) => _dispatchCommand(
      threadId: threadId,
      cwd: cwd,
      command: command,
      arguments: arguments,
      clientUserMessageId: clientUserMessageId,
      model: prepared.model,
      effort: prepared.effort,
      collaborationMode: prepared.mode,
      fastMode: fastMode,
    );

    var prepared = await _prepareTurn(
      threadId: threadId,
      forceResume: false,
      model: model,
      effort: effort,
      collaborationMode: collaborationMode,
    );
    String? turnId;
    try {
      turnId = await dispatch(prepared);
    } on CodexThreadNotFoundException {
      // Exactly one forced-resume retry; the resume may change the thread's
      // model, so everything derived from it is recomputed.
      prepared = await _prepareTurn(
        threadId: threadId,
        forceResume: true,
        model: model,
        effort: effort,
        collaborationMode: collaborationMode,
      );
      turnId = await dispatch(prepared);
    }
    if (command != compactionCommandName) {
      _rememberThreadModel(threadId: threadId, model: prepared.model);
    }
    return (
      resumedThread: prepared.resumedThread,
      resolvedModel: command == compactionCommandName ? null : prepared.model,
      resolvedEffort: command == compactionCommandName ? null : prepared.effort,
      turnId: turnId,
    );
  }

  /// Resumes the thread when needed and derives the model, collaboration mode
  /// and effort a turn or command runs with.
  Future<_PreparedTurn> _prepareTurn({
    required String threadId,
    required bool forceResume,
    required String? model,
    required String? effort,
    required CodexCollaborationMode? collaborationMode,
  }) async {
    final resumedThread = await resumeThreadIfNeeded(threadId: threadId, force: forceResume);
    final turnModel = await _resolveTurnModel(
      threadId: threadId,
      requestedModel: model,
      collaborationMode: collaborationMode,
    );
    final turnMode = _resolveCollaborationMode(model: turnModel, collaborationMode: collaborationMode);
    return (
      resumedThread: resumedThread,
      model: turnModel,
      mode: turnMode,
      effort: effort ?? turnMode?.defaultReasoningEffort,
    );
  }

  Future<String?> _dispatchCommand({
    required String threadId,
    required String cwd,
    required String command,
    required String arguments,
    required String? clientUserMessageId,
    required String? model,
    required String? effort,
    required CodexCollaborationMode? collaborationMode,
    required bool fastMode,
  }) async {
    if (command == compactionCommandName) {
      await _connectedThreadRepository.compactThread(threadId: threadId);
      return null;
    }
    final invocation = arguments.isEmpty ? "\$$command" : "\$$command $arguments";
    // The model reads the same `$name` text either way; naming the skill as
    // well lets the transcript show it as the `/name` the user picked.
    String? skillPath;
    var isGone = false;
    try {
      skillPath = await _connectedSkillRepository.findSkillPath(cwd: cwd, name: command);
      isGone = skillPath == null && await _wasDropped(command: command);
    } on Object catch (error, stackTrace) {
      Log.w("[codex] skill lookup failed; invoking it by text only", error, stackTrace);
    }
    // Codex would answer it as ordinary text.
    if (isGone) {
      throw const PluginStaleOptionsException(
        operation: "sendCommand",
        message: "Codex no longer offers the selected command",
      );
    }
    return await _connectedThreadRepository.startTurn(
      threadId: threadId,
      parts: [PluginPromptPart.text(text: invocation)],
      skill: skillPath == null ? null : (name: command, path: skillPath),
      clientUserMessageId: clientUserMessageId,
      model: model,
      effort: effort,
      collaborationMode: collaborationMode,
      fastMode: fastMode,
    );
  }

  /// Whether every folder that listed [command] since the start dropped it.
  /// False when none did: a session can run in a worktree of a project whose
  /// list was not read yet, and only the project may have the command.
  Future<bool> _wasDropped({required String command}) async {
    final directories = _commandDirectories[command];
    if (directories == null) return false;
    for (final directory in directories) {
      if (await _connectedSkillRepository.findSkillPath(cwd: directory, name: command) != null) return false;
    }
    return true;
  }

  /// Whether Codex lists the model [modelId] without the reasoning [effort].
  /// False until its models were read, and for a model it names no efforts for.
  bool lacksEffort({required String modelId, required String effort}) => _listedModels.any(
    (model) => model.id == modelId && model.variants.isNotEmpty && !model.variants.contains(effort),
  );

  Future<String?> _resolveTurnModel({
    required String threadId,
    required String? requestedModel,
    required CodexCollaborationMode? collaborationMode,
  }) async {
    if (requestedModel != null && requestedModel.isNotEmpty) {
      return requestedModel;
    }
    if (collaborationMode == null) return null;
    return _threadModels[threadId] ??
        (await _catalogRepository.findSessionById(sessionId: threadId))?.model ??
        _metadataRepository.readConfigDefaults().model;
  }

  CodexCollaborationMode? _resolveCollaborationMode({
    required String? model,
    required CodexCollaborationMode? collaborationMode,
  }) {
    // An unmodeled turn already has Default semantics; Plan must not silently
    // degrade into execution mode when its required model is unavailable.
    if (model == null && collaborationMode == CodexCollaborationMode.defaultMode) {
      return null;
    }
    return collaborationMode;
  }

  void _rememberThreadModel({
    required String threadId,
    required String? model,
  }) {
    if (model != null && model.isNotEmpty) {
      _threadModels[threadId] = model;
    }
  }

  CodexThreadRecord? decodeStartedNotificationParams({
    required Map<String, dynamic> params,
  }) => _threadRepository?.decodeStartedNotificationParams(params: params);

  PluginSession toPluginSession({
    required CodexThreadRecord thread,
    required String fallbackDirectory,
    required String? parentSessionId,
  }) => _sessionMapper.mapThread(
    record: thread,
    fallbackDirectory: fallbackDirectory,
    parentSessionId: parentSessionId,
  );

  /// Codex unloaded [threadId] (`thread/closed`), which also frees its
  /// writer lock for a release waiting on it.
  void markThreadUnloaded({required String threadId}) {
    _loadedThreads.remove(threadId);
    _closingThreads.remove(threadId)?.complete();
  }

  /// The threads this connection may still be subscribed to: the ones it
  /// started, resumed or forked and still holds, and the released ones whose
  /// unsubscribe got no answer.
  Set<String> get releasableThreadIds => {..._loadedThreads, ..._unconfirmedUnsubscribes};

  /// Each command the [releasableThreadIds] left running in the
  /// background, or null when this Codex has no list of them.
  Future<List<PluginRunningCommand>?> allBackgroundCommands() async {
    final commands = <PluginRunningCommand>[];
    for (final threadId in releasableThreadIds) {
      final running = await _connectedThreadRepository.backgroundCommands(threadId: threadId);
      if (running == null) return null;
      commands.addAll([for (final command in running) (sessionId: threadId, command: command)]);
    }
    return commands;
  }

  Future<CodexBackgroundTerminals> backgroundTerminals({required String threadId}) =>
      _connectedThreadRepository.backgroundTerminals(threadId: threadId);

  /// Lets go of [threadId] and waits until Codex unloaded it, so another
  /// account's server or another Codex app can write to it as soon as this
  /// returns. The next turn resumes it, which subscribes this connection
  /// again. A refused unsubscribe leaves the thread as it was before, and an
  /// unanswered one leaves it to resume afresh; either way a later release
  /// retries it. A thread being resumed is skipped. Answers whether the next
  /// turn resumes the thread afresh.
  Future<PluginSessionRelease> releaseThread({required String threadId}) async {
    final repository = _threadRepository;
    if (repository == null) return PluginSessionRelease.notHeld;
    if (_pendingResumes.containsKey(threadId)) return PluginSessionRelease.kept;
    final wasLoaded = _loadedThreads.remove(threadId);
    final wasUnconfirmed = _unconfirmedUnsubscribes.remove(threadId);
    if (!wasLoaded && !wasUnconfirmed) return PluginSessionRelease.notHeld;
    final release = _unsubscribe(repository: repository, threadId: threadId, wasLoaded: wasLoaded);
    final tracked = release.then((_) {});
    _releasingThreads[threadId] = tracked;
    final refused = await release;
    _releasingThreads.removeWhere((id, pending) => id == threadId && identical(pending, tracked));
    if (refused) return PluginSessionRelease.kept;
    await _stopUnusedAccountServer(accountId: _accountServers.accountOf(threadId: threadId));
    return PluginSessionRelease.released;
  }

  /// Stops [accountId]'s server once none of its threads is loaded, being
  /// resumed or awaiting an unsubscribe answer.
  Future<void> _stopUnusedAccountServer({required String? accountId}) async {
    if (accountId == null) return;
    final resident = {..._loadedThreads, ..._pendingResumes.keys, ..._unconfirmedUnsubscribes};
    if (resident.any((threadId) => _accountServers.accountOf(threadId: threadId) == accountId)) return;
    await _accountServers.stop(accountId: accountId);
  }

  /// [wasLoaded] tells whether the thread was confirmed loaded before this
  /// attempt; otherwise an earlier unsubscribe got no answer, and a refused
  /// retry says nothing about whether that one took effect.
  /// Answers true when Codex refused the unsubscribe on the live connection,
  /// so the thread stays as it was.
  Future<bool> _unsubscribe({
    required CodexThreadRepository repository,
    required String threadId,
    required bool wasLoaded,
  }) async {
    // Registered before the unsubscribe: Codex may unload the thread before
    // it answers.
    final closing = _closingThreads[threadId] = Completer<void>();
    try {
      final result = await repository.unsubscribeThread(threadId: threadId);
      // A dropped connection already lost its subscription.
      if (result == CodexUnsubscribeResult.refused && identical(_threadRepository, repository)) {
        (wasLoaded ? _loadedThreads : _unconfirmedUnsubscribes).add(threadId);
        return true;
      }
      if (result == CodexUnsubscribeResult.unsubscribed) {
        await closing.future.timeout(
          _unloadTimeout,
          onTimeout: () =>
              Log.w("[codex] thread $threadId still loaded ${_unloadTimeout.inSeconds} s after its release"),
        );
      }
    } on Object catch (error, stackTrace) {
      Log.w("[codex] unsubscribe from idle thread $threadId got no answer", error, stackTrace);
      if (identical(_threadRepository, repository)) _unconfirmedUnsubscribes.add(threadId);
    } finally {
      if (identical(_closingThreads[threadId], closing)) _closingThreads.remove(threadId);
    }
    return false;
  }

  String directoryForSession({required String sessionId}) =>
      rolloutDirectoryForSession(sessionId: sessionId) ?? normalizeProjectDirectory(directory: _launchDirectory);

  /// The normalized cwd recorded in [sessionId]'s rollout, or null before the
  /// rollout exists.
  String? rolloutDirectoryForSession({required String sessionId}) {
    final cwd = _catalogRepository.cachedSessionById(sessionId: sessionId)?.cwd;
    return cwd == null ? null : normalizeProjectDirectory(directory: cwd);
  }

  Future<void> _deleteSession({required String sessionId}) async {
    final deletion = await _catalogRepository.deleteSession(sessionId: sessionId);
    if (deletion == CodexSessionDeletion.keptForForks) await _archiveKeptThread(threadId: sessionId);
    if (deletion != CodexSessionDeletion.failed) {
      try {
        await _toolOutcomeRepository.deleteSession(sessionId: sessionId);
      } on Object catch (error, stackTrace) {
        Log.w(
          "[codex] failed to delete persisted tool outcomes for $sessionId",
          error,
          stackTrace,
        );
      }
    }
    _loadedThreads.remove(sessionId);
    _threadModels.remove(sessionId);
    await _stopUnusedAccountServer(accountId: _accountServers.accountOf(threadId: sessionId));
  }

  /// Moves the rollouts a fork still builds on out of Codex's own thread
  /// list; forks read their history from the archive as well.
  Future<void> _archiveKeptThread({required String threadId}) async {
    final repository = _threadRepository;
    if (repository == null) {
      Log.w("[codex] kept rollouts of deleted $threadId stay listed in Codex: app-server not connected");
      return;
    }
    try {
      await repository.archiveThread(threadId: threadId);
    } on Object catch (error, stackTrace) {
      Log.w("[codex] failed to archive the kept rollouts of deleted $threadId", error, stackTrace);
    }
  }

  Future<CodexSessionMessageRead?> prepareSessionMessageRead({
    required String sessionId,
  }) async {
    final path = await _catalogRepository.findRolloutPath(sessionId: sessionId);
    if (path == null) return null;
    final messages = await _messageRepository.prepareMessageRead(rolloutPath: path, sessionId: sessionId);
    final childReplayDataById = <String, CodexSubAgentReplayData>{};
    final children = <CodexThreadRecord>[];
    if (messages.hasSubtasks) {
      for (final record in await _catalogRepository.listSessionRecords()) {
        if (record.parentId != sessionId) continue;
        children.add(_sessionMapper.mapPersistedThread(record: record));
        try {
          final childRead = await _messageRepository.prepareMessageRead(
            rolloutPath: record.rolloutPath,
            sessionId: record.id,
          );
          childReplayDataById[record.id] = _messageRepository.subAgentReplayData(read: childRead);
        } on Object catch (error, stackTrace) {
          Log.w("[codex] failed to read sub-agent terminal state for ${record.id}", error, stackTrace);
        }
      }
    }
    Map<String, PluginToolStatus> structuredToolStatusByCallId;
    try {
      structuredToolStatusByCallId = await _toolOutcomeRepository.readStatuses(
        sessionId: sessionId,
      );
    } on Object catch (error, stackTrace) {
      Log.w(
        "[codex] failed to read persisted tool outcomes for $sessionId",
        error,
        stackTrace,
      );
      structuredToolStatusByCallId = const {};
    }
    return CodexSessionMessageRead._(
      messages: messages,
      children: children,
      childReplayDataById: childReplayDataById,
      structuredToolStatusByCallId: structuredToolStatusByCallId,
      config: _metadataRepository.readConfigDefaults(),
    );
  }

  List<PluginMessageWithParts> getSessionMessages({
    required String sessionId,
    required CodexSessionMessageRead read,
    required PluginSessionStatus sessionStatus,
  }) {
    return _messageRepository.projectMessages(
      read: read._messages,
      sessionId: sessionId,
      children: [
        ...knownChildThreads(sessionId: sessionId),
        ...read._children,
      ],
      replayToolDisposition: switch (sessionStatus) {
        PluginSessionStatusIdle() => CodexReplayToolDisposition.terminalize,
        PluginSessionStatusBusy() || PluginSessionStatusRetry() => CodexReplayToolDisposition.preserveRunning,
      },
      structuredToolStatusByCallId: read._structuredToolStatusByCallId,
      childReplayDataById: read._childReplayDataById,
      config: read._config,
    );
  }

  /// Resolves project defaults across the rollout catalog and Codex config.
  Future<({String? modelID, String providerID})> resolveModelDefaults({
    required String projectId,
  }) async {
    final records = await _catalogRepository.listSessionRecords();
    final config = _metadataRepository.readConfigDefaults();
    final target = normalizeProjectDirectory(directory: projectId);
    for (final record in records) {
      final directory = normalizeProjectDirectory(
        directory: record.cwd ?? _launchDirectory,
      );
      if (directory == target || p.isWithin(target, directory)) {
        return (
          modelID: record.model ?? config.model,
          providerID: record.modelProvider ?? config.effectiveModelProvider,
        );
      }
    }
    return (
      modelID: config.model,
      providerID: config.effectiveModelProvider,
    );
  }

  String? selectCatalogDefaultModel({
    required String? scopedModelID,
    required List<String> catalogModelIds,
    required String? catalogDefaultId,
  }) {
    if (scopedModelID != null && catalogModelIds.contains(scopedModelID)) {
      return scopedModelID;
    }
    if (catalogDefaultId != null) return catalogDefaultId;
    return catalogModelIds.isEmpty ? null : catalogModelIds.first;
  }

  Future<
    ({
      List<PluginAgent> agents,
      PluginProvidersResult providers,
      bool usedFallback,
    })
  >
  _resolveModelOptions({required String projectId}) async {
    // Live model discovery overlaps the rollout catalog scan.
    final catalogFuture = _listModels();
    final (:modelID, :providerID) = await resolveModelDefaults(
      projectId: projectId,
    );
    final catalogResult = await catalogFuture;
    final catalog = catalogResult.catalog;
    final models = catalog.models.isEmpty
        ? [
            if (modelID != null)
              PluginModel(
                fastMode: null,
                id: modelID,
                name: modelID,
                variants: const [],
                family: null,
                isAvailable: true,
                releaseDate: null,
              ),
          ]
        : catalog.models;
    final selectedModelID = selectCatalogDefaultModel(
      scopedModelID: modelID,
      catalogModelIds: [for (final model in models) model.id],
      catalogDefaultId: catalog.defaultModelID,
    );
    final agentModel = selectedModelID == null
        ? null
        : PluginAgentModel(
            modelID: selectedModelID,
            providerID: providerID,
            variant: null,
          );
    return (
      // Only the default is advertised: Plan is a harness mode, not an agent.
      agents: [
        PluginAgent(
          name: CodexCollaborationMode.defaultMode.agentName,
          description: CodexCollaborationMode.defaultMode.description,
          model: agentModel,
          mode: PluginAgentMode.primary,
          hidden: false,
        ),
      ],
      providers: PluginProvidersResult(
        providers: selectedModelID == null
            ? const []
            : [
                PluginProvider(
                  id: providerID,
                  name: _providerDisplayName(providerID: providerID),
                  authType: PluginProviderAuthType.unknown,
                  models: models,
                  defaultModelID: selectedModelID,
                ),
              ],
      ),
      usedFallback: catalogResult.usedFallback || (catalog.models.isEmpty && modelID != null),
    );
  }

  Future<({CodexModelCatalog catalog, bool usedFallback})> _listModels() async {
    final repository = _modelRepository;
    if (repository == null) {
      return (
        catalog: (defaultModelID: null, models: const <PluginModel>[]),
        usedFallback: true,
      );
    }
    try {
      final catalog = await repository.listModels();
      _listedModels = catalog.models;
      return (catalog: catalog, usedFallback: false);
    } on Object catch (error, stackTrace) {
      Log.w(
        "[codex] model discovery failed; using configured fallback",
        error,
        stackTrace,
      );
      return (
        catalog: (defaultModelID: null, models: const <PluginModel>[]),
        usedFallback: true,
      );
    }
  }

  String _providerDisplayName({required String providerID}) {
    return switch (providerID.toLowerCase()) {
      "openai" => "OpenAI",
      "anthropic" => "Anthropic",
      "google" => "Google",
      "mistral" => "Mistral",
      "groq" => "Groq",
      "xai" => "xAI",
      "deepseek" => "DeepSeek",
      "azure" => "Azure OpenAI",
      "amazon-bedrock" || "bedrock" => "Amazon Bedrock",
      _ => providerID,
    };
  }

  CodexThreadRepository get _connectedThreadRepository {
    final repository = _threadRepository;
    if (repository == null) {
      throw StateError("codex app-server API is not connected");
    }
    return repository;
  }

  /// Codex loads Sesori's skills from the app-server's extra skill roots,
  /// which serve every thread, so each launch sets them: a group toggled since
  /// the last launch reaches the next one. A failure leaves the thread with
  /// `get_guide` alone.
  Future<void> _loadSesoriSkills() async {
    try {
      await _connectedSkillRepository.setExtraRoots(roots: [?_sesoriMcp.skillBundle?.skillsRoot]);
    } on Object catch (error, stackTrace) {
      Log.w("[codex] loading Sesori's skills failed", error, stackTrace);
    }
  }

  CodexSkillRepository get _connectedSkillRepository {
    final repository = _skillRepository;
    if (repository == null) {
      throw StateError("codex app-server API is not connected");
    }
    return repository;
  }
}

typedef _PreparedTurn = ({
  CodexResumedThread? resumedThread,
  String? model,
  CodexCollaborationMode? mode,
  String? effort,
});
