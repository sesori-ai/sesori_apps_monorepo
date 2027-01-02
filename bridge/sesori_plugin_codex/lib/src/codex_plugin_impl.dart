import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show normalizeProjectDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart" show ManagedRuntimeApi;
import "package:sesori_shared/sesori_shared.dart" show Harness;

import "api/codex_app_server_api.dart";
import "api/codex_callback_api.dart";
import "api/models/codex_correlatable_item_event_dto.dart";
import "api/models/codex_image_bearing_item_dto.dart";
import "api/models/codex_pending_input.dart";
import "api/models/codex_rollout_dto.dart";
import "api/models/codex_sub_agent_item_dto.dart";
import "api/models/codex_sub_agent_item_event_dto.dart";
import "api/models/codex_token_usage_dto.dart";
import "api/models/codex_turn_dto.dart";
import "api/parsers/codex_command_execution_parser.dart";
import "api/parsers/codex_file_change_parser.dart";
import "api/parsers/codex_image_bearing_item_parser.dart";
import "api/parsers/codex_question_parser.dart";
import "api/parsers/codex_sub_agent_item_parser.dart";
import "approval_registry.dart";
import "codex_app_server_client.dart";
import "codex_event_mapper.dart";
import "models/codex_collaboration_mode.dart";
import "repositories/codex_mcp_authentication_repository.dart";
import "repositories/codex_mcp_repository.dart";
import "repositories/codex_mcp_script_tracker.dart";
import "repositories/codex_message_repository.dart";
import "repositories/codex_model_repository.dart";
import "repositories/codex_rate_limit_repository.dart";
import "repositories/codex_skill_repository.dart";
import "repositories/codex_thread_repository.dart";
import "repositories/codex_tool_lifecycle_tracker.dart";
import "repositories/codex_tool_outcome_repository.dart";
import "repositories/codex_turn_usage_tracker.dart";
import "repositories/mappers/codex_mcp_mapper.dart";
import "repositories/mappers/codex_question_mapper.dart";
import "repositories/mappers/codex_user_agent_mapper.dart";
import "repositories/mappers/codex_weekly_allowance_mapper.dart";
import "repositories/models/codex_projected_tool.dart";
import "repositories/models/codex_resumed_thread.dart";
import "repositories/models/codex_thread_record.dart";
import "services/codex_account_server_service.dart";
import "services/codex_idle_thread_release_service.dart";
import "services/codex_mcp_authentication_service.dart";
import "services/codex_rollout_tailer.dart";
import "services/codex_session_service.dart";

/// The Codex request surface over one `codex app-server` WebSocket.
///
/// Sessions are read from `~/.codex/session_index.jsonl` and rollout files.
/// The live path uses the app-server:
///
///   - [createSession] → `thread/start` (+ first `turn/start` if parts are
///     supplied) so users can start a new codex conversation from mobile.
///   - [sendPrompt]    → `turn/start` on an existing thread.
///   - [abortSession]  → `turn/interrupt` against the active turn.
///   - The server notification stream is pumped through [CodexEventMapper]
///     into [events] so mobile UI gets live streaming output.
///   - Live session status (running/idle) is tracked from `turn/started`
///     and `turn/completed` notifications so [getSessionStatuses] returns
///     non-empty data while sessions are alive.
///   - Approvals, questions and MCP forms arrive as server requests and are
///     answered through the [ApprovalRegistry].
class CodexPlugin._({
  required final String _serverUrl,
  required final CodexWebSocketChannelFactory _channelFactory,
  required final CodexAppServerClient Function()? _clientFactory,
  required final CodexAccountServerService _accountServers,
  required final CodexSessionService _sessionService,
  required final CodexMessageRepository _messageRepository,
  required final CodexEventMapper _eventMapper,
  required final CodexRolloutTailer _rolloutTailer,
  required final CodexToolLifecycleTracker _toolLifecycleTracker,
  required final CodexMcpScriptTracker _mcpScriptTracker,
  required final CodexTurnUsageTracker _turnUsage,
  required final CodexToolOutcomeRepository _toolOutcomeRepository,
  required final CodexCommandExecutionParser _commandExecutionParser,
  required final CodexFileChangeParser _fileChangeParser,
  required final CodexImageBearingItemParser _imageBearingItemParser,
  required final CodexSubAgentItemParser _subAgentItemParser,
  required final String _projectCwd,

  /// Fires once the WebSocket transport has completed its `initialize`
  /// handshake; the runtime descriptor wires this into its status reporter.
  /// (The disconnect signal is wired directly into the app-server client by the
  /// default client factory below.)
  required final void Function()? _onConnected,

  /// Forwarded to the runtime descriptor's status reporter when the transport
  /// drops. Wrapped by [_handleClientDisconnected] so cached connection state
  /// is reset before the reporter is told.
  required final void Function()? _onDisconnected,

  /// Completes when the managed app-server process exits. The plugin learns of
  /// a socket close and a process exit separately, and only a live process is
  /// reconnected at once; an exit belongs to the runtime monitor.
  required final Future<void> _runtimeExit,
  required final Duration _keepaliveInterval,
  required final CodexIdleThreadReleaseService _idleThreads,
}) implements
    AccountProcessesPluginApi,
    BridgeDerivedProjectsPluginApi,
    ManagedRuntimeApi,
    RestartImpactPluginApi,
    McpManagementPluginApi,
    McpConnectorSetupPluginApi,
    McpAuthenticationPluginApi,
    FormInteractionPluginApi,
    SessionExternalActionsPluginApi,
    SessionForkPluginApi,
    SessionRewindPluginApi,
    SideQuestionPluginApi,
    SubAgentResumePluginApi,
    WeeklyAllowancePluginApi {
  /// Codex doesn't know a stopped sub-agent until its agent resumes it: a
  /// message alone answers "agent not found".
  @override
  String? subAgentResumeStep({required String sessionId}) =>
      'call resume_agent with id "$sessionId", then send it a message with send_input';

  @override
  Future<PluginRestartImpact> restartImpact() async => switch (await _sessionService.allBackgroundCommands()) {
    final commands? => PluginRestartStops(backgroundCommands: commands),
    null => throw const PluginOperationException(
      operation: "restartImpact",
      statusCode: 501,
      message: "this Codex has no list of background commands",
    ),
  };

  /// Moves the account's sessions to the computer's login, then stops its
  /// app-server, which withdraws its open questions and approvals. A turn
  /// that was running ends with the account-removed row, since its server is
  /// gone.
  @override
  Future<void> stopAccountProcesses({required String accountId}) async {
    final threadIds = _sessionService.leaveAccount(accountId: accountId);
    await _accountServers.stop(accountId: accountId);
    await _closeThreadsOfGoneServer(threadIds: threadIds, accountRemoved: true);
  }

  /// Ends the running turns of an account server that exited on its own. Each
  /// ends failed with the generic row, since nothing said why; the threads
  /// stay on the account, whose next request starts a fresh server.
  Future<void> _endTurnsOfExitedAccountServer({required String accountId}) =>
      _closeThreadsOfGoneServer(threadIds: _accountServers.threadsOn(accountId: accountId), accountRemoved: false);

  /// Ends the running turn of each of [threadIds] and its sub-agents with a
  /// failed `turn/completed`, then closes them, since their server is gone.
  /// A removed account's turn shows the account-removed row; any other gets
  /// the generic row from its failed completion.
  Future<void> _closeThreadsOfGoneServer({required List<String> threadIds, required bool accountRemoved}) async {
    // What the server already sent lands first, and may announce more
    // sub-agents of these threads, which close with them.
    await _notificationWork;
    final closing = {
      ...threadIds,
      for (final threadId in threadIds) ..._sessionService.scopedDescendantSessionIds(sessionId: threadId),
    };
    for (final threadId in closing) {
      final turnId = _activeTurnByThread[threadId];
      if (turnId != null) {
        if (accountRemoved) {
          _eventMapper.snapshotStreamedReplies(threadId: threadId).forEach(_eventBuffer.add);
          _eventBuffer.add(_eventMapper.accountRemoved(threadId: threadId, turnId: turnId));
        }
        _enqueueNotification(_failedTurnCompleted(threadId: threadId, turnId: turnId));
      }
      // Each thread is closed, so a later turn resumes it. This also retires a
      // busy sub-agent that has no turn id yet, releasing its parent's idle.
      _enqueueNotification(CodexServerNotification(method: "thread/closed", params: {"threadId": threadId}));
    }
    await _notificationWork;
  }

  /// The `turn/completed` a server that is gone can no longer send.
  CodexServerNotification _failedTurnCompleted({required String threadId, required String turnId}) =>
      CodexServerNotification(
        method: "turn/completed",
        params: {
          "threadId": threadId,
          "turn": {"id": turnId, "status": CodexTurnStatus.failed.name},
        },
      );

  @override
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async =>
      PluginSessionReadiness.unavailable;

  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async => CodexModelRepository.promptCacheLife;

  static final String pluginId = Harness.codex.name;
  static const Duration _renameRetryDelay = Duration(milliseconds: 100);
  static const Duration _renameRetryTimeout = Duration(seconds: 2);

  final BufferedUntilFirstListener<BridgeSseEvent> _eventBuffer;
  final PluginWorkStateController _workState = PluginWorkStateController(initial: PluginWorkState.unknown);
  // Nullable: when the caller injects a factory (tests) we use it verbatim;
  // otherwise [_ensureConnected] builds the default client itself so it can
  // wire the client's disconnect signal into [_handleClientDisconnected].
  CodexAppServerClient? _client;

  /// Sends each thread's requests to the server the thread lives on, for the
  /// current connection.
  CodexAppServerTransport? _routing;
  Future<bool>? _connectFuture;
  StreamSubscription<CodexServerNotification>? _notificationSubscription;
  StreamSubscription<CodexServerRequest>? _serverRequestSubscription;
  StreamSubscription<CodexServerNotification>? _accountNotificationSubscription;
  StreamSubscription<CodexServerRequest>? _accountServerRequestSubscription;
  StreamSubscription<String>? _accountExitSubscription;
  Future<void> _notificationWork = Future<void>.value();
  StreamSubscription<CodexRolloutAppend>? _rolloutSubscription;
  ApprovalRegistry? _approvalRegistry;
  CodexMcpRepository? _mcpRepository;
  CodexRateLimitRepository? _rateLimitRepository;
  CodexMcpAuthenticationService? _mcpAuthentication;

  /// Periodic no-op RPC timer. codex `app-server` closes a connection that goes
  /// idle (no JSON-RPC traffic) after a few minutes and then exits the process;
  /// with the bridge waiting between prompts that would tear down the whole
  /// session. A cheap read RPC on this cadence keeps the connection live.
  Timer? _keepaliveTimer;

  /// Most recent turn id observed per thread, used to target
  /// `turn/interrupt`. Cleared on `turn/completed` / `error`.
  final Map<String, String> _activeTurnByThread = {};

  /// Running session status keyed by thread id — fed by `turn/started`,
  /// `turn/completed`, `error` notifications.
  final Map<String, PluginSessionStatus> _sessionStatuses = {};

  /// Successful `turn/start` calls not yet corroborated by a server
  /// notification. This closes the response-to-notification gap without
  /// exposing codex turn identifiers outside the plugin.
  final Set<String> _provisionalAcceptedTurnThreadIds = {};

  /// Stop requests received after an active status but before Codex exposes the
  /// turn id. The matching `turn/started` is interrupted as soon as it arrives.
  final Set<String> _interruptOnTurnStartThreadIds = {};

  /// Threads whose running turn a user Stop interrupted, until that turn's
  /// `turn/completed` arrives; only those turns end with a live stopped row,
  /// so a shutdown's interrupts never say Stopped.
  final Set<String> _userStoppedThreadIds = {};

  /// In-flight turn requests authorize the next authoritative `turn/started`
  /// to replace a stale active id left behind by a missing terminal event.
  final Map<String, int> _pendingTurnRequestRevisionByThread = {};

  /// Advances whenever authoritative turn evidence wins a `turn/start`
  /// response race, preventing that response from restoring stale busy state.
  final Map<String, int> _turnEvidenceRevisionByThread = {};

  /// Deleted thread identities cannot accept new provisional turn evidence
  /// until codex supplies an authoritative new thread lifecycle.
  final Set<String> _deletedThreadIds = {};

  /// Sessions a transport drop idled while active, until a live connection
  /// answers their resume. Only the socket may have dropped, so the resume
  /// learns whether their turn is still running; until then the work state is
  /// unknown rather than idle.
  final Set<String> _sessionsIdledByDisconnect = {};

  /// The running turn of each session a transport drop idled, until its
  /// resume answers. When the runtime exited instead, no resume can finish the
  /// turn, so it ends failed.
  final Map<String, String> _turnsCutByDisconnect = {};

  /// Side questions in flight, by thread: each samples the loaded thread, so
  /// an idle release must wait for them.
  final Map<String, int> _sideQuestionsByThread = {};

  bool _runtimeExited = false;

  /// Whether the current connection finished its handshake. Only a drop of
  /// such a connection reconnects at once, so a failing handshake never chains
  /// into another attempt.
  bool _connectionEstablished = false;

  /// Normalized project directory per thread, learned the moment a thread is
  /// started or resumed — before its rollout is flushed to disk. codex reports
  /// a session under its own cwd, and the bridge derives one project per cwd, so
  /// a fresh non-launch session must be attributed to its real directory
  /// immediately (rename responses and live rename events) rather than falling
  /// back to the launch cwd until the rollout appears on disk.
  final Map<String, String> _threadDirectory = {};

  new composed({
    required String serverUrl,
    required CodexWebSocketChannelFactory channelFactory,
    required CodexAppServerClient Function()? clientFactory,
    required CodexAccountServerService accountServers,
    required CodexSessionService sessionService,
    required CodexMessageRepository messageRepository,
    required CodexEventMapper eventMapper,
    required CodexRolloutTailer rolloutTailer,
    required CodexToolLifecycleTracker toolLifecycleTracker,
    required CodexMcpScriptTracker mcpScriptTracker,
    required CodexTurnUsageTracker turnUsage,
    required CodexToolOutcomeRepository toolOutcomeRepository,
    required CodexCommandExecutionParser commandExecutionParser,
    required CodexFileChangeParser fileChangeParser,
    required CodexImageBearingItemParser imageBearingItemParser,
    required CodexSubAgentItemParser subAgentItemParser,
    required String projectCwd,
    required void Function()? onConnected,
    required void Function()? onDisconnected,
    required Future<void> runtimeExit,
    required Duration keepaliveInterval,
    required CodexIdleThreadReleaseService idleThreads,
  }) : this._(
         serverUrl: serverUrl,
         channelFactory: channelFactory,
         clientFactory: clientFactory,
         accountServers: accountServers,
         sessionService: sessionService,
         messageRepository: messageRepository,
         eventMapper: eventMapper,
         rolloutTailer: rolloutTailer,
         toolLifecycleTracker: toolLifecycleTracker,
         mcpScriptTracker: mcpScriptTracker,
         turnUsage: turnUsage,
         toolOutcomeRepository: toolOutcomeRepository,
         commandExecutionParser: commandExecutionParser,
         fileChangeParser: fileChangeParser,
         imageBearingItemParser: imageBearingItemParser,
         subAgentItemParser: subAgentItemParser,
         projectCwd: projectCwd,
         onConnected: onConnected,
         onDisconnected: onDisconnected,
         runtimeExit: runtimeExit,
         keepaliveInterval: keepaliveInterval,
         idleThreads: idleThreads,
       );

  this : _eventBuffer = BufferedUntilFirstListener<BridgeSseEvent>() {
    _rolloutSubscription = _rolloutTailer.appends.listen(
      _handleRolloutAppend,
    );
    unawaited(
      _runtimeExit.then((_) {
        _runtimeExited = true;
        return _endTurnsCutByRuntimeExit();
      }),
    );
  }

  String get serverUrl => _serverUrl;

  @override
  String get id => pluginId;

  @override
  Stream<BridgeSseEvent> get events => _eventBuffer.stream;

  @override
  Future<PluginMcpInventoryResult> getMcpInventory({required PluginMcpScope scope}) async {
    final repository = _mcpRepository;
    return repository == null
        ? scope is PluginMcpProjectScope
              ? const PluginMcpInventoryUnavailable(
                  reason: PluginMcpInventoryUnavailableReason.unsupportedScope,
                  message: "Codex MCP inventory supports harness and existing thread scopes, not projects.",
                )
              : const PluginMcpInventoryUnavailable(
                  reason: PluginMcpInventoryUnavailableReason.liveSessionRequired,
                  message: "Connect the Codex runtime before inspecting MCP servers.",
                )
        : await repository.read(scope: scope);
  }

  @override
  Future<PluginMcpActionResult> executeMcpServerAction({
    required PluginMcpServerTarget target,
    required PluginMcpServerAction action,
  }) async => const PluginMcpActionUnavailable(reason: PluginMcpActionUnavailableReason.unsupportedScope);

  @override
  Future<PluginMcpConnectorSetupResult> resolveMcpConnectorSetup({
    required PluginMcpConnectorOfferTarget target,
  }) async {
    final repository = _mcpRepository;
    return repository == null
        ? PluginMcpConnectorSetupUnavailable(
            reason: target.scope is PluginMcpProjectScope
                ? PluginMcpConnectorSetupUnavailableReason.unsupportedScope
                : PluginMcpConnectorSetupUnavailableReason.liveSessionRequired,
          )
        : await repository.resolveSetup(target: target);
  }

  @override
  Future<PluginMcpAuthenticationOperation> beginMcpAuthentication({required PluginMcpServerTarget target}) async {
    final authentication = _mcpAuthentication;
    if (authentication == null) {
      throw PluginMcpAuthenticationUnavailableException(
        reason: target.scope is PluginMcpProjectScope
            ? PluginMcpAuthenticationUnavailableReason.unsupportedScope
            : PluginMcpAuthenticationUnavailableReason.liveSessionRequired,
      );
    }
    return await authentication.begin(target: target);
  }

  @override
  Future<PluginMcpActionEffectScope> forgetMcpAuthentication({required PluginMcpServerTarget target}) async =>
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.notSupported,
      );

  /// Connects when needed: the app-server is the only source.
  @override
  Future<PluginWeeklyAllowance?> readWeeklyAllowance() async {
    if (!await _ensureConnected()) return null;
    return await _rateLimitRepository?.readWeeklyAllowance();
  }

  @override
  Stream<PluginWorkState> get workState => _workState.stream;

  @override
  PluginWorkState get currentWorkState => _workState.current;

  /// Lazily opens the WS connection, performs `initialize`, and starts
  /// piping server notifications into the bridge event buffer.
  ///
  /// Memoises the in-flight future so concurrent callers share one
  /// connection attempt; subsequent calls return the cached result.
  Future<bool> _ensureConnected() {
    final existing = _connectFuture;
    if (existing != null) return existing;
    final future = () async {
      final client = _createClient();
      _client = client;
      try {
        await _sessionService.hydratePersistedChildAncestry();
        final initialized = await client.connect();
        final appServerApi = CodexAppServerApi(client: client);
        final routing = _accountServers.routing(shared: client);
        _routing = routing;
        final codexVersion = const CodexUserAgentMapper().codexVersion(userAgent: initialized.userAgent);
        final inventory = CodexMcpRepository(
          appServerApi: appServerApi,
          mapper: CodexMcpMapper(codexVersion: codexVersion),
        );
        _mcpRepository = inventory;
        _rateLimitRepository = CodexRateLimitRepository(
          appServerApi: appServerApi,
          mapper: const CodexWeeklyAllowanceMapper(),
        );
        _mcpAuthentication = CodexMcpAuthenticationService(
          inventory: inventory,
          repository: CodexMcpAuthenticationRepository(
            appServerApi: appServerApi,
            callbackApi: CodexCallbackApi.direct(budget: const Duration(seconds: 10)),
            timeoutSecs: 180,
          ),
        );
        _sessionService.attachAppServerRepositories(
          threadRepository: CodexThreadRepository(
            appServerApi: CodexAppServerApi(client: routing),
            codexVersion: codexVersion,
          ),
          accountThreadRepository: ({required accountId}) => CodexThreadRepository(
            appServerApi: CodexAppServerApi(client: _accountServers.forAccount(accountId: accountId)),
            codexVersion: codexVersion,
          ),
          modelRepository: CodexModelRepository(appServerApi: appServerApi),
          skillRepository: CodexSkillRepository(appServerApi: appServerApi),
        );
        _subscribeToNotifications(client: client);
        _attachApprovalRegistry(client: client);
        _startKeepalive();
        _idleThreads.start(holdsWork: _threadTreeHoldsWork);
        _onConnected?.call();
        _connectionEstablished = true;
        unawaited(_resumeSessionsIdledByDisconnect());
        return true;
      } catch (error, stackTrace) {
        Log.w("[codex] connecting to the app-server failed", error, stackTrace);
        // A drop during the handshake already released the shared state, which
        // a later attempt may own by now.
        if (identical(_client, client)) {
          final authentication = _mcpAuthentication;
          _mcpAuthentication = null;
          _client = null;
          _routing = null;
          _mcpRepository = null;
          _rateLimitRepository = null;
          _sessionService.detachAppServerRepositories();
          _connectFuture = null;
          await authentication?.dispose();
        }
        await client.dispose();
        return await Future<bool>.error(error);
      }
    }();
    final connectFuture = future.catchError((Object _) => false);
    _connectFuture = connectFuture;
    return connectFuture;
  }

  /// Builds the app-server client: the injected factory verbatim (tests), or
  /// the default client with its disconnect signal wired into
  /// [_handleClientDisconnected].
  CodexAppServerClient _createClient() {
    final injected = _clientFactory;
    if (injected != null) return injected();
    return CodexAppServerClient(
      serverUrl: _serverUrl,
      onDisconnected: _handleClientDisconnected,
      channelFactory: _channelFactory,
    );
  }

  /// Invoked when the underlying transport drops unexpectedly. Resets the
  /// cached connection state (so [_ensureConnected] no longer hands back a
  /// stale successful future for a dead socket and instead re-establishes on
  /// the next call), idles connection-scoped activity until the next connection
  /// resumes it, and forwards the signal to the runtime descriptor's status
  /// reporter. When an established connection drops while a session awaits
  /// that resume and the process still runs, the next connection starts at
  /// once; otherwise it waits for the next request.
  void _handleClientDisconnected() {
    final wasEstablished = _connectionEstablished;
    _connectionEstablished = false;
    final registry = _approvalRegistry;
    final effectiveStatuses = _sessionService.effectiveSessionStatuses(
      ownStatuses: _sessionStatusSnapshot(),
    );
    final activeSessionIds = {
      for (final entry in effectiveStatuses.entries)
        if (_isActiveStatus(status: entry.value)) entry.key,
      ..._sessionService.deferredRootIds,
    };
    final hadVisibleActivity = activeSessionIds.isNotEmpty || (registry?.hasAnyPendingInput ?? false);
    _sessionService.cancelOpenSubAgents(sessionIds: null).forEach(_eventBuffer.add);
    _connectFuture = null;
    _client = null;
    _routing = null;
    // Account servers go with the shared one, so a turn never outlives the
    // connection that shows it.
    unawaited(_accountServers.stopAll());
    _mcpRepository = null;
    _rateLimitRepository = null;
    final authentication = _mcpAuthentication;
    _mcpAuthentication = null;
    unawaited(
      authentication?.dispose().catchError((Object error, StackTrace stackTrace) {
        Log.w("[codex] MCP authentication cleanup failed after disconnect", error, stackTrace);
      }),
    );
    _sessionService.detachAppServerRepositories();
    _rolloutTailer.stopAll();
    _toolLifecycleTracker.clear();
    _mcpScriptTracker.clear();
    _eventMapper.resetLiveItemTimes();
    _keepaliveTimer?.cancel();
    _keepaliveTimer = null;
    _idleThreads.stop();
    unawaited(
      _serverRequestSubscription?.cancel().catchError((Object error, StackTrace stackTrace) {
        Log.w("[codex] failed to cancel server-request subscription after disconnect", error, stackTrace);
      }),
    );
    _serverRequestSubscription = null;
    _approvalRegistry = null;
    unawaited(registry?.dispose());
    _sessionStatuses.clear();
    for (final sessionId in activeSessionIds) {
      if (_activeTurnByThread[sessionId] case final turnId?) _turnsCutByDisconnect[sessionId] = turnId;
    }
    _activeTurnByThread.clear();
    _sessionsIdledByDisconnect.addAll(activeSessionIds);
    for (final sessionId in activeSessionIds) {
      _eventBuffer.add(BridgeSseSessionIdle(sessionID: sessionId));
    }
    if (hadVisibleActivity) {
      _eventBuffer.add(const BridgeSseProjectUpdated());
    }
    _provisionalAcceptedTurnThreadIds.clear();
    _interruptOnTurnStartThreadIds.clear();
    _pendingTurnRequestRevisionByThread.clear();
    for (final threadId in _turnEvidenceRevisionByThread.keys.toList()) {
      _advanceTurnEvidenceRevision(threadId: threadId);
    }
    _workState.set(PluginWorkState.unknown);
    _onDisconnected?.call();
    // A turn the server keeps running must not show idle until the next user
    // action. A drop during a handshake, or with no session to resume, waits
    // for the next request.
    if (_runtimeExited) {
      unawaited(_endTurnsCutByRuntimeExit());
    } else if (wasEstablished && _sessionsIdledByDisconnect.isNotEmpty) {
      unawaited(_ensureConnected());
    }
  }

  /// Ends each turn a drop cut off once the runtime exited, whichever of the
  /// two the plugin learns of first: the server is gone, so the turn failed.
  ///
  /// A turn whose terminal notification arrived before the drop is still in
  /// the queue: it keeps its own ending, so the queue drains first.
  Future<void> _endTurnsCutByRuntimeExit() async {
    await _notificationWork;
    for (final MapEntry(key: threadId, value: turnId) in _turnsCutByDisconnect.entries) {
      _eventMapper.endFailedTurn(threadId: threadId, turnId: turnId).forEach(_eventBuffer.add);
    }
    _turnsCutByDisconnect.clear();
  }

  /// Wires the codex notification stream into the bridge event buffer,
  /// while side-effecting on a few notifications to keep session-status
  /// and turn-id bookkeeping current.
  void _subscribeToNotifications({required CodexAppServerClient client}) {
    _notificationSubscription = client.notifications.listen(_enqueueNotification);
    // The account servers' stream outlives connections; one subscription
    // serves them all.
    _accountNotificationSubscription ??= _accountServers.notifications.listen(_enqueueNotification);
    _accountExitSubscription ??= _accountServers.exits.listen(
      (accountId) => unawaited(_endTurnsOfExitedAccountServer(accountId: accountId)),
    );
  }

  void _enqueueNotification(CodexServerNotification notification) {
    // Not queued: the approval request that names this change is not either.
    if (_fileChangeParser.parse(notification: notification) case final change?) {
      _approvalRegistry?.followFileChange(change: change);
    }
    // Serialize notification side effects so a terminal rollout drain cannot
    // let session.idle overtake its final tool update.
    _notificationWork = _notificationWork.then((_) => _handleNotification(notification: notification)).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      // Never the error itself: its text can quote the notification.
      Log.e("[codex] failed to map app-server notification: ${error.runtimeType}", null, stackTrace);
    });
  }

  /// Announces a turn's token usage once it ended, whatever its status.
  void _trackTurnUsage({required CodexServerNotification notification}) {
    final CodexServerNotification(:method, :params, :threadId) = notification;
    if (method == "thread/tokenUsage/updated") {
      _turnUsage.observeUsage(update: CodexTokenUsageUpdatedDto.fromJson(params));
      return;
    }
    if (method != "turn/started" && method != "turn/completed") return;
    final turnId = _notificationTurnId(params: params);
    if (threadId == null || turnId == null) return;
    if (method == "turn/started") {
      _turnUsage.observeTurnStarted(threadId: threadId, turnId: turnId);
    } else if (_turnUsage.takeTurn(threadId: threadId, turnId: turnId) case final usage?) {
      _eventBuffer.add(BridgeSseTurnUsage(usage: usage));
    }
  }

  Future<void> _handleNotification({required CodexServerNotification notification}) async {
    // Codex reconnects by itself and the turn goes on: only the error it gives up with ends it.
    if (notification case CodexServerNotification(method: "error", params: {"willRetry": true})) return;
    if (notification.method == "thread/started") {
      final thread = _sessionService.decodeStartedNotificationParams(
        params: notification.params,
      );
      if (thread == null) return;
      _maintainThreadStarted(thread: thread);
      _eventMapper.mapThreadStarted(record: thread).forEach(_eventBuffer.add);
      return;
    }
    _trackTurnUsage(notification: notification);
    final threadId = notification.threadId;
    if (threadId != null) _idleThreads.noteActivity(threadId: threadId);
    if (threadId != null && _deletedThreadIds.contains(threadId)) {
      await _interruptDeletedThreadIfStarted(
        notification: notification,
        threadId: threadId,
      );
      return;
    }
    if (_isSupersededTurnLifecycleNotification(notification: notification)) return;
    _approvalRegistry?.handleRequest(CodexPendingNotification(notification: notification));
    final subAgentItem = _subAgentItemParser.parse(notification: notification);
    if (subAgentItem case CodexSubAgentActivity(
      lifecycle: CodexCorrelatableItemLifecycle.started,
      kind: CodexSubAgentActivityKind.started,
      threadId: final parentId,
      :final itemId,
      :final agentThreadId,
      :final agentPath,
      :final model,
      :final reasoningEffort,
    )) {
      // Probe-confirmed ordering persists `spawn_agent` before this activity.
      // Drain first so its generic card and agent metadata exist; the service
      // replaces that exact call id once child-owned prompt text is known.
      _rolloutTailer.drain(sessionId: parentId);
      await _announceSubAgentThread(
        parentId: parentId,
        childId: agentThreadId,
        callId: itemId,
        agentPath: agentPath,
        model: model,
        reasoningEffort: reasoningEffort,
      );
    } else if (subAgentItem case CodexSubAgentActivity(:final kind, :final agentThreadId)) {
      final status = switch (kind) {
        CodexSubAgentActivityKind.completed => PluginToolStatus.completed,
        CodexSubAgentActivityKind.interrupted => PluginToolStatus.cancelled,
        CodexSubAgentActivityKind.started ||
        CodexSubAgentActivityKind.interacted ||
        CodexSubAgentActivityKind.unknown => null,
      };
      if (status != null) {
        _sessionService
            .finishSubAgent(
              childSessionId: agentThreadId,
              status: status,
              turnId: null,
            )
            .forEach(_eventBuffer.add);
      }
    }
    final command = _commandExecutionParser.parse(
      notification: notification,
    );
    final correlatableItem = command ?? _fileChangeParser.parse(notification: notification);
    if (notification.method == "turn/started" && threadId != null) {
      // Calls initiated through this plugin start tailing before turn/start.
      // This fallback covers a turn started by another app-server client. That
      // turn is already running, so its path lookup must not hold up the
      // notifications behind this one.
      unawaited(_rolloutTailer.start(sessionId: threadId));
    }
    final drainThreadId = correlatableItem?.threadId ?? threadId;
    final isCorrelatableItemStarted = correlatableItem?.lifecycle == CodexCorrelatableItemLifecycle.started;
    if (drainThreadId != null && (notification.method == "item/completed" || isCorrelatableItemStarted)) {
      // Codex persists the response item before emitting its stable lifecycle
      // event. Drain now so polling latency cannot split one tool identity.
      _rolloutTailer.drain(sessionId: drainThreadId);
    }
    final terminalHistory =
        notification.method == "turn/completed" ||
        notification.method == "error" ||
        notification.method == "thread/closed" ||
        (notification.method == "thread/status/changed" &&
            _eventMapper.isIdleThreadStatus(raw: notification.params["status"]));
    if (terminalHistory && threadId != null) {
      await _rolloutTailer.finish(sessionId: threadId);
      if (_isSupersededTurnLifecycleNotification(notification: notification)) return;
      for (final tool in _toolLifecycleTracker.observeTerminalNotification(
        notification: notification,
      )) {
        _mapProjectedTool(threadId: threadId, tool: tool).forEach(_eventBuffer.add);
      }
    }
    // Keep work state busy until the terminal rollout drain has emitted its
    // final tool updates. Forced runtime teardown waits for this transition
    // before disconnecting the generation's event stream.
    final subAgentTerminalEvents = _subAgentTerminalEvents(notification: notification);
    final stoppedTurnEvents =
        notification.method == "turn/completed" && threadId != null && _userStoppedThreadIds.remove(threadId)
        ? _eventMapper.mapStoppedTurn(threadId: threadId, params: notification.params)
        : const <BridgeSseEvent>[];
    // A turn that ended before its connection dropped keeps its own ending.
    // This runs after the rollout drain above, since a drop during it records
    // the turn as cut off.
    if (notification.method == "turn/completed" &&
        threadId != null &&
        _turnsCutByDisconnect[threadId] == _notificationTurnId(params: notification.params)) {
      _turnsCutByDisconnect.remove(threadId);
    }
    final activityChanged = _maintainBookkeeping(notification: notification);
    final projectedTool = correlatableItem == null
        ? _toolLifecycleTracker.observeUncorrelatedAppServerItem(
            notification: notification,
            imageGeneration: _parseImageGeneration(
              notification: notification,
            ),
          )
        : _toolLifecycleTracker.observeCorrelatableAppServerItem(
            event: correlatableItem,
            notification: notification,
          );
    if (command != null && projectedTool != null && !_deletedThreadIds.contains(command.threadId)) {
      try {
        await _toolOutcomeRepository.recordCommandOutcome(
          command: command,
          canonicalCallId: projectedTool.canonicalId,
        );
      } on Object catch (error, stackTrace) {
        Log.w(
          "[codex] failed to persist structured tool error for ${command.threadId}/${projectedTool.canonicalId}",
          error,
          stackTrace,
        );
      }
    }
    final mappedThreadId = correlatableItem?.threadId ?? threadId;
    final mappedEvents = switch ((projectedTool, mappedThreadId)) {
      (final tool?, final toolThreadId?) => _mapProjectedTool(threadId: toolThreadId, tool: tool),
      _ => _eventMapper.map(notification: notification, correlatableItem: correlatableItem),
    };
    _sessionService
        .coordinateSessionEvents(
          sessionId: mappedThreadId,
          sessionIsIdle: mappedThreadId != null && _sessionStatuses[mappedThreadId] is PluginSessionStatusIdle,
          activityChanged: activityChanged,
          sessionClosed: notification.method == "thread/closed",
          events: [...subAgentTerminalEvents, ...stoppedTurnEvents, ...mappedEvents],
        )
        .forEach(_eventBuffer.add);
    if (notification.method == "turn/started" && threadId != null) {
      _interruptPendingStartIfReady(threadId: threadId);
    }
  }

  /// Dispatches the typed activity fact to Layer 3 and buffers the ordered
  /// child-session events it returns. Generic mapper context remains shared
  /// with every live thread so later child events keep their model and project.
  Future<bool> _announceSubAgentThread({
    required String parentId,
    required String childId,
    required String callId,
    required String? agentPath,
    required String? model,
    required String? reasoningEffort,
  }) async {
    if (_deletedThreadIds.contains(parentId) || _deletedThreadIds.contains(childId)) return false;
    // The child's `thread/status/changed` normally precedes the activity item;
    // preserve it when present and otherwise announce the child as idle.
    final status = _sessionStatuses[childId] ?? const PluginSessionStatus.idle();
    final announcement = await _sessionService.handleSubAgentStarted(
      childThreadId: childId,
      parentThreadId: parentId,
      callId: callId,
      parentDirectory: _directoryForSession(sessionId: parentId),
      agentPath: agentPath,
      model: model,
      reasoningEffort: reasoningEffort,
      status: status,
    );
    if (announcement == null) return false;
    final child = announcement.child;
    _sessionStatuses[childId] = announcement.status;
    _eventMapper.setThreadTime(record: child);
    _eventMapper.setThreadModel(threadId: childId, model: child.model);
    _eventMapper.setThreadEffort(threadId: childId, effort: child.reasoningEffort);
    _eventMapper.setThreadProvider(threadId: childId, provider: child.modelProvider);
    _eventMapper.setThreadParent(threadId: childId, parentId: child.parentId);
    final directory = child.directory;
    if (directory != null) _recordThreadDirectory(threadId: childId, directory: directory);
    announcement.events.forEach(_eventBuffer.add);
    _syncWorkState();
    return true;
  }

  List<BridgeSseEvent> _subAgentTerminalEvents({required CodexServerNotification notification}) {
    final childId = notification.threadId;
    if (childId == null) return const [];
    final status = switch (notification.method) {
      "turn/completed" => switch (_turnStatus(params: notification.params)) {
        "failed" => PluginToolStatus.error,
        "interrupted" => PluginToolStatus.cancelled,
        _ => PluginToolStatus.completed,
      },
      "error" => PluginToolStatus.error,
      "thread/closed" => PluginToolStatus.cancelled,
      _ => null,
    };
    return status == null
        ? const []
        : _sessionService.finishSubAgent(
            childSessionId: childId,
            status: status,
            turnId: notification.method == "thread/closed" ? null : _notificationTurnId(params: notification.params),
          );
  }

  String? _turnStatus({required Map<String, dynamic> params}) {
    final turn = params["turn"];
    if (turn is! Map) return null;
    return switch (turn["status"]) {
      null => null,
      final String status => status,
      _ => throw const FormatException("Codex turn status is not a string"),
    };
  }

  CodexImageGenerationItemDto? _parseImageGeneration({
    required CodexServerNotification notification,
  }) {
    if (notification.method != "item/started" && notification.method != "item/completed") {
      return null;
    }
    final item = notification.params["item"];
    if (item is! Map || item["type"] != "imageGeneration") {
      return null;
    }
    final parsed = _imageBearingItemParser.parse(
      item: Map<String, dynamic>.from(item),
    );
    return parsed is CodexImageGenerationItemDto ? parsed : null;
  }

  List<BridgeSseEvent> _mapProjectedTool({
    required String threadId,
    required CodexProjectedTool tool,
  }) {
    if (_sessionService.hasRenderedSubAgentTile(
      sessionId: threadId,
      callId: tool.canonicalId,
    )) {
      return const [];
    }
    return _eventMapper.mapProjectedTool(
      threadId: threadId,
      tool: tool,
    );
  }

  void _handleRolloutAppend(CodexRolloutAppend append) {
    final tools = _toolLifecycleTracker.observeRolloutLine(
      threadId: append.sessionId,
      line: append.line,
    );
    final replacedScriptId = _mcpScriptTracker.observe(threadId: append.sessionId, line: append.line);
    if (replacedScriptId == null) {
      for (final tool in tools) {
        _mapProjectedTool(threadId: append.sessionId, tool: tool).forEach(_eventBuffer.add);
      }
    } else {
      _eventBuffer.add(
        BridgeSseMessageRemoved(sessionID: append.sessionId, messageID: replacedScriptId, isUnreadNotice: false),
      );
    }
    final subAgentFact = _messageRepository.subAgentRolloutFact(
      line: append.line,
      previousLine: append.previousLine,
    );
    if (subAgentFact != null) {
      _sessionService
          .observeSubAgentRolloutFact(
            sessionId: append.sessionId,
            fact: subAgentFact,
          )
          .forEach(_eventBuffer.add);
    }
    if (append.line case CodexRolloutEventMessageLineDto(
      :final timestamp,
      payload: CodexRolloutTaskCompleteEventDto(
        :final turnId,
        error: final error?,
      ),
    )) {
      final message = error.message;
      if (turnId.isNotEmpty && message.trim().isNotEmpty) {
        _eventBuffer.add(
          _eventMapper.mapRolloutTerminalError(
            threadId: append.sessionId,
            turnId: turnId,
            message: message,
            timestamp: timestamp,
          ),
        );
      }
    }
  }

  void _maintainThreadStarted({required CodexThreadRecord thread}) {
    _recordAuthoritativeThreadCreation(threadId: thread.id);
    _sessionStatuses[thread.id] = const PluginSessionStatus.idle();
    final directory = thread.directory;
    if (directory != null) _recordThreadDirectory(threadId: thread.id, directory: directory);
    _syncWorkState();
  }

  /// Wires codex server-originated requests (approval prompts and
  /// elicitations) through the [ApprovalRegistry] so they surface as
  /// bridge permission/question events.
  void _attachApprovalRegistry({required CodexAppServerClient client}) {
    late final ApprovalRegistry registry;
    registry = ApprovalRegistry(
      emit: (event) => _emitApprovalEvent(registry: registry, event: event),
      respond: (id, result) => id is CodexAccountRequestId
          ? _accountServers.respond(id: id, result: result)
          : client.respondToServerRequest(id: id, result: result),
      respondError: (id, code, message) => id is CodexAccountRequestId
          ? _accountServers.respondWithError(id: id, code: code, message: message)
          : client.respondToServerRequestWithError(id: id, code: code, message: message),
      resolvePendingInputScope: _sessionService.pendingInputScope,
      questionParser: const CodexQuestionParser(),
      questionMapper: const CodexQuestionMapper(),
      idGenerator: null,
      sendAsyncAnswer: ({required sessionId, required text}) => _startTurn(
        threadId: sessionId,
        promptId: null,
        parts: [PluginPromptPart.text(text: text)],
        model: null,
        variant: null,
        collaborationMode: null,
        // Unlike model/effort, this async-answer path has no bridge-supplied
        // fastMode selection to apply; omitting it (see _startTurn) leaves
        // the thread's current service tier untouched instead of resetting it.
        fastMode: null,
      ),
    );
    _approvalRegistry = registry;
    // This plugin owns both app-server streams. Both pending-input sources
    // enter the same registry, with notifications retaining their serialized
    // lifecycle/child-scope processing above.
    _serverRequestSubscription = client.serverRequests.listen(
      (request) => registry.handleRequest(CodexPendingRequest(request: request)),
    );
    // Account servers stop with the connection, so their requests always meet
    // the current registry.
    _accountServerRequestSubscription ??= _accountServers.serverRequests.listen(_handleAccountServerRequest);
  }

  void _handleAccountServerRequest(CodexServerRequest request) {
    final registry = _approvalRegistry;
    if (registry != null) {
      registry.handleRequest(CodexPendingRequest(request: request));
      return;
    }
    Log.w("[codex] an account server asked ${request.method} while the app-server is disconnected");
    if (request.id case final CodexAccountRequestId id) {
      _accountServers.respondWithError(id: id, code: -32603, message: "app-server disconnected");
    }
  }

  void _emitApprovalEvent({required ApprovalRegistry registry, required BridgeSseEvent event}) {
    if (identical(_approvalRegistry, registry)) _syncWorkState();
    _eventBuffer.add(event);
    _eventBuffer.add(const BridgeSseProjectUpdated());
  }

  /// Starts (or restarts) the idle-keepalive timer. Sends a cheap read RPC on
  /// the connection every [_keepaliveInterval] so codex `app-server` never sees
  /// the connection as idle long enough to close it and exit (verified: a
  /// connection with no traffic is closed within a few minutes, whereas one
  /// kept warm with periodic RPCs survives indefinitely).
  void _startKeepalive() {
    _keepaliveTimer?.cancel();
    _keepaliveTimer = Timer.periodic(_keepaliveInterval, (_) => _sendKeepalive());
  }

  void _sendKeepalive() {
    final client = _client;
    if (client == null) return;
    // Keep this local-only: `model/list` can refresh Codex's remote model cache,
    // turning weak connectivity into a repeated child-process timeout.
    unawaited(
      client
          .request(
            method: "thread/loaded/list",
            params: const <String, dynamic>{},
            timeout: _keepaliveInterval,
          )
          .catchError((Object _) => null),
    );
  }

  bool _isSupersededTurnLifecycleNotification({required CodexServerNotification notification}) {
    final threadId = notification.threadId;
    if (threadId == null) return false;
    final tracksTurnIdentity = switch (notification.method) {
      "turn/started" || "turn/completed" || "error" || "thread/status/changed" => true,
      _ => false,
    };
    if (!tracksTurnIdentity) return false;

    final activeTurnId = _activeTurnByThread[threadId];
    final notificationTurnId = _notificationTurnId(params: notification.params);
    final hasPendingTurnRequest = _hasCurrentPendingTurnRequest(threadId: threadId);
    if (notification.method == "turn/started" &&
        (_provisionalAcceptedTurnThreadIds.contains(threadId) || hasPendingTurnRequest)) {
      return false;
    }
    if (activeTurnId != null && notificationTurnId != null && activeTurnId != notificationTurnId) {
      return true;
    }
    return notification.method == "thread/status/changed" &&
        _eventMapper.isIdleThreadStatus(raw: notification.params["status"]) &&
        notificationTurnId == null &&
        (activeTurnId != null || _provisionalAcceptedTurnThreadIds.contains(threadId) || hasPendingTurnRequest);
  }

  String? _notificationTurnId({required Map<String, dynamic> params}) {
    final turn = params["turn"];
    Object? value = turn is Map ? turn["id"] : null;
    value ??= params["turnId"];
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _interruptDeletedThreadIfStarted({
    required CodexServerNotification notification,
    required String threadId,
  }) async {
    if (notification.method != "turn/started" || !_interruptOnTurnStartThreadIds.contains(threadId)) return;
    final turnId = _notificationTurnId(params: notification.params);
    if (turnId == null) {
      Log.w("[codex] deleted session $threadId started without an interruptible turn id");
      return;
    }
    final routing = _routing;
    if (routing == null) return;
    _interruptOnTurnStartThreadIds.remove(threadId);
    PluginStopSource.sessionDeleted.logAttempt(pluginId: id, sessionId: threadId);
    try {
      await routing.request(
        method: "turn/interrupt",
        params: {"threadId": threadId, "turnId": turnId},
        timeout: codexRequestTimeout,
      );
    } on CodexRpcException catch (error, stackTrace) {
      final backendAlreadyIdle =
          error.code == -32602 || error.code == -32600 && error.message == "no active turn to interrupt";
      if (!backendAlreadyIdle) {
        Log.w("[codex] failed to interrupt deleted session $threadId after its turn started", error, stackTrace);
      }
    } on Object catch (error, stackTrace) {
      Log.w("[codex] failed to interrupt deleted session $threadId after its turn started", error, stackTrace);
    }
  }

  bool _maintainBookkeeping({required CodexServerNotification notification}) {
    final params = notification.params;
    final threadId = notification.threadId;
    switch (notification.method) {
      case "turn/started":
        if (threadId == null) return false;
        if (!_recordAuthoritativeTurnEvidence(threadId: threadId)) return false;
        final turnId = _notificationTurnId(params: params);
        _sessionService.observeTurnStarted(
          sessionId: threadId,
          turnId: turnId,
        );
        if (turnId != null) _activeTurnByThread[threadId] = turnId;
        return _setSessionStatus(threadId: threadId, status: const PluginSessionStatus.busy());
      case "turn/completed":
        if (threadId == null) return false;
        if (!_recordAuthoritativeTurnEvidence(threadId: threadId)) return false;
        _interruptOnTurnStartThreadIds.remove(threadId);
        _activeTurnByThread.remove(threadId);
        return _setSessionStatus(threadId: threadId, status: const PluginSessionStatus.idle());
      case "error":
        if (threadId == null) return false;
        if (!_recordAuthoritativeTurnEvidence(threadId: threadId)) return false;
        _interruptOnTurnStartThreadIds.remove(threadId);
        _activeTurnByThread.remove(threadId);
        // PluginSessionStatus has no explicit "error" — surfacing as idle
        // and letting the mapped BridgeSseSessionError carry the signal.
        return _setSessionStatus(threadId: threadId, status: const PluginSessionStatus.idle());
      case "thread/status/changed":
        if (threadId == null) return false;
        final idle = _eventMapper.isIdleThreadStatus(raw: params["status"]);
        if ((idle || !_hasCurrentPendingTurnRequest(threadId: threadId)) &&
            !_recordAuthoritativeTurnEvidence(threadId: threadId)) {
          return false;
        }
        if (idle) {
          _interruptOnTurnStartThreadIds.remove(threadId);
          _activeTurnByThread.remove(threadId);
        }
        return _setSessionStatus(
          threadId: threadId,
          status: idle ? const PluginSessionStatus.idle() : const PluginSessionStatus.busy(),
        );
      case "thread/closed":
        if (threadId == null) return false;
        if (!_deletedThreadIds.contains(threadId)) {
          _recordAuthoritativeTurnEvidence(threadId: threadId);
        }
        _approvalRegistry?.cancelForSession(sessionId: threadId);
        _interruptOnTurnStartThreadIds.remove(threadId);
        _activeTurnByThread.remove(threadId);
        final wasActive = _isActiveStatus(status: _sessionStatuses.remove(threadId));
        _sessionService.observeSessionStatus(
          sessionId: threadId,
          status: const PluginSessionStatus.idle(),
        );
        // The app-server unloaded this thread; a later turn must resume it.
        _sessionService.markThreadUnloaded(threadId: threadId);
        _syncWorkState();
        return wasActive;
    }
    return false;
  }

  bool _setSessionStatus({required String threadId, required PluginSessionStatus status}) {
    final wasActive = _isActiveStatus(status: _sessionStatuses[threadId]);
    _sessionStatuses[threadId] = status;
    _sessionService.observeSessionStatus(sessionId: threadId, status: status);
    _syncWorkState();
    return wasActive != _isActiveStatus(status: status);
  }

  bool _isActiveStatus({required PluginSessionStatus? status}) =>
      status is PluginSessionStatusBusy || status is PluginSessionStatusRetry;

  /// Cold-start hook the runtime descriptor awaits before reporting the
  /// plugin ready: opens the WebSocket, performs the `initialize` handshake,
  /// and starts pumping notifications. Idempotent — concurrent and repeat
  /// callers share the single in-flight connection. Throws when the cold-start
  /// fails so the descriptor can surface a degraded status.
  Future<void> initialize() async {
    final connected = await _ensureConnected();
    if (!connected) {
      throw StateError("codex app-server cold-start failed for $_serverUrl");
    }
    _syncWorkState();
  }

  /// codex is a [BridgeDerivedProjectsPluginApi], so the bridge derives the
  /// project list from these sessions. Each carries its real rollout cwd as its
  /// directory so the bridge groups it under the right project.
  ///
  /// [knownDirectories] preserves sessions already attributed to stored
  /// projects while discovery excludes new Codex Desktop projectless chats.
  @override
  Future<List<PluginSession>> listAllSessions({required Set<String> knownDirectories}) async =>
      await _sessionService.listAllSessions(knownDirectories: knownDirectories);

  @override
  String get launchDirectory => _projectCwd;

  /// No-op: codex's global rollout index self-resolves every session's cwd,
  /// so the bridge's stored-directory hint adds nothing. (Spelled out because
  /// this class `implements` the plugin interface rather than extending it,
  /// so the interface's no-op default does not apply.)
  @override
  void primeSessionDirectory({required String sessionId, required String directory}) {}

  @override
  Future<List<PluginSession>> getSessions({required String projectId}) async =>
      await _sessionService.getSessions(projectId: projectId);

  @override
  Future<List<PluginCommand>> getCommands({
    required String? projectId,
  }) async {
    await _connectedClient();
    return await _sessionService.getCommands(projectId: projectId);
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async {
    await _connectedClient();
    return await _sessionService.getSessionOptions(projectId: projectId);
  }

  @override
  Future<PluginSession> createSession({
    required String? accountId,
    required String directory,
    required String? parentSessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required String? userVisibleText,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    await _connectedClient();
    final thread = await _sessionService.startThread(
      accountId: accountId,
      cwd: directory,
      model: model?.modelID,
      fastMode: fastMode,
    );
    _eventMapper.setThreadTime(record: thread);
    final threadId = thread.id;
    _turnUsage.recordNewThread(threadId: threadId);
    _recordAuthoritativeThreadCreation(threadId: threadId);
    // codex's ThreadStartResponse carries the resolved model alongside the
    // thread; record it so live-streamed assistant messages are stamped with
    // the model the user actually chose, not the global config default.
    _eventMapper.setThreadModel(
      threadId: threadId,
      model: thread.model ?? model?.modelID,
    );
    _eventMapper.setThreadEffort(threadId: threadId, effort: thread.reasoningEffort);
    final resolvedDirectory = thread.directory ?? normalizeProjectDirectory(directory: directory);
    // Record the thread's directory BEFORE the first turn: turn/start can emit
    // notifications (e.g. a cwd-less thread/name/updated) while the rollout is
    // still unwritten, and without this the mapper would attribute those
    // events to the launch cwd — making a non-launch project's client drop
    // them as a project mismatch. Also covers lookups before the rollout is
    // flushed (rename response, live rename event).
    _recordThreadDirectory(threadId: threadId, directory: resolvedDirectory);
    if (parts.isNotEmpty) {
      // thread/start has no `effort` field, so the chosen reasoning effort is
      // applied on this first turn (and sticks for subsequent ones).
      await _startTurn(
        threadId: threadId,
        // A session's first turn carries no client prompt id; its echo simply
        // stays unattributed, exactly as before.
        promptId: null,
        parts: parts,
        model: null,
        variant: variant,
        fastMode: fastMode,
        collaborationMode: CodexCollaborationMode.fromAgent(agent: agent),
      );
    }
    return _sessionService.toPluginSession(
      thread: thread,
      fallbackDirectory: resolvedDirectory,
      parentSessionId: parentSessionId,
    );
  }

  @override
  Future<void> sendPrompt({
    required String? accountId,
    required String sessionId,
    required String promptId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    await _connectedClient();
    _sessionService.useAccount(threadId: sessionId, accountId: accountId);
    await _requireEffortAvailable(threadId: sessionId, model: model, variant: variant, operation: "sendPrompt");
    await _startTurn(
      threadId: sessionId,
      promptId: promptId,
      parts: parts,
      model: model,
      variant: variant,
      fastMode: fastMode,
      collaborationMode: CodexCollaborationMode.fromAgent(agent: agent),
    );
  }

  /// `thread/revert` to just before the turn [beforeMessageId] opens, then
  /// the ordinary `turn/start`. The revert runs before the turn's rollout
  /// tail starts, because it moves the thread to a new rollout.
  @override
  Future<void> rewindAndSendPrompt({
    required String? accountId,
    required String sessionId,
    required String beforeMessageId,
    required String promptId,
    required List<PluginPromptPart> parts,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    await _connectedClient();
    _sessionService.useAccount(threadId: sessionId, accountId: accountId);
    await _requireEffortAvailable(
      threadId: sessionId,
      model: model,
      variant: variant,
      operation: "rewindAndSendPrompt",
    );
    final turnId = await _sessionService.rewindTurnId(
      threadId: sessionId,
      beforeMessageId: beforeMessageId,
      parts: parts,
    );
    // Applied before the revert, which may still refuse the edit.
    final evidenceRevision = _turnEvidenceRevisionByThread[sessionId] ?? 0;
    final resumed = await _sessionService.resumeThreadIfNeeded(threadId: sessionId, force: false);
    _applyResumedThread(threadId: sessionId, resumed: resumed, evidenceRevision: evidenceRevision);
    final forcedResume = await _sessionService.revertThread(threadId: sessionId, beforeTurnId: turnId);
    _applyResumedThread(threadId: sessionId, resumed: forcedResume, evidenceRevision: evidenceRevision);
    await _startTurn(
      threadId: sessionId,
      promptId: promptId,
      parts: parts,
      model: model,
      variant: variant,
      fastMode: fastMode,
      collaborationMode: CodexCollaborationMode.fromAgent(agent: agent),
    );
  }

  /// `thread/fork` through the native turn [throughMessageId] ends. Codex
  /// announces the fork with `thread/started`, which emits its
  /// session.created.
  @override
  Future<PluginSession> forkSession({
    required String? accountId,
    required String sessionId,
    required String throughMessageId,
  }) async {
    await _connectedClient();
    _sessionService.useAccount(threadId: sessionId, accountId: accountId);
    final thread = await _sessionService.forkThread(threadId: sessionId, throughMessageId: throughMessageId);
    final threadId = thread.id;
    _turnUsage.recordRestoredThread(threadId: threadId);
    _eventMapper.setThreadTime(record: thread);
    _recordAuthoritativeThreadCreation(threadId: threadId);
    _eventMapper.setThreadModel(threadId: threadId, model: thread.model);
    _eventMapper.setThreadEffort(threadId: threadId, effort: thread.reasoningEffort);
    final directory = thread.directory ?? _directoryForSession(sessionId: sessionId);
    _recordThreadDirectory(threadId: threadId, directory: directory);
    return _sessionService.toPluginSession(thread: thread, fallbackDirectory: directory, parentSessionId: null);
  }

  @override
  Future<PluginSideAnswer> askSideQuestion({
    required String? accountId,
    required String sessionId,
    required String question,
    required List<PluginSideExchange> history,
  }) async {
    await _connectedClient();
    _sessionService.useAccount(threadId: sessionId, accountId: accountId);
    _sideQuestionsByThread.update(sessionId, (count) => count + 1, ifAbsent: () => 1);
    try {
      // Codex samples only a loaded thread. A resume can also reveal a turn
      // still running, which then becomes the active turn below.
      final evidenceRevision = _turnEvidenceRevisionByThread[sessionId] ?? 0;
      final resumed = await _sessionService.resumeThreadIfNeeded(threadId: sessionId, force: false);
      _applyResumedThread(threadId: sessionId, resumed: resumed, evidenceRevision: evidenceRevision);
      return await _sessionService.askSideQuestion(
        threadId: sessionId,
        activeTurnId: _activeTurnByThread[sessionId],
        question: question,
        history: history,
      );
    } finally {
      final remaining = (_sideQuestionsByThread[sessionId] ?? 1) - 1;
      if (remaining > 0) {
        _sideQuestionsByThread[sessionId] = remaining;
      } else {
        _sideQuestionsByThread.remove(sessionId);
      }
      _idleThreads.noteActivity(threadId: sessionId);
    }
  }

  @override
  Future<List<PluginQueuedPrompt>> getQueuedPrompts({required String sessionId}) async => const [];

  /// It hands each prompt over within the send itself.
  @override
  bool takePromptHold({required String promptId, required PluginPromptHold hold}) => false;

  /// Every prompt it accepts reaches the agent.
  @override
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      null;

  @override
  Future<PluginSessionSelection?> getSessionSelection({required String sessionId}) async => null;

  @override
  Future<bool> historyConflatesModels({required String modelId, required String otherModelId}) async => false;

  /// The release unloads the thread, so the next turn's resume loads it
  /// afresh and lists Sesori's tools again.
  @override
  Future<PluginSessionRelease> releaseSession({required String sessionId}) =>
      _idleThreads.releaseNow(threadId: sessionId, holdsWork: _threadTreeHoldsWork);

  /// Loads the thread with no turn, so its MCP servers can be read and signed
  /// in to. The idle release unloads it again like any idle thread.
  @override
  Future<void> startSessionProcess({required String? accountId, required String sessionId}) async {
    await _connectedClient();
    _sessionService.useAccount(threadId: sessionId, accountId: accountId);
    // A resume can reveal a turn still running, which becomes the active turn.
    final evidenceRevision = _turnEvidenceRevisionByThread[sessionId] ?? 0;
    final resumed = await _sessionService.resumeThreadIfNeeded(threadId: sessionId, force: false);
    _applyResumedThread(threadId: sessionId, resumed: resumed, evidenceRevision: evidenceRevision);
    _idleThreads.noteActivity(threadId: sessionId);
  }

  @override
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) async => false;

  @override
  Future<void> sendCommand({
    required String? accountId,
    required String sessionId,
    required String promptId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    await _connectedClient();
    _sessionService.useAccount(threadId: sessionId, accountId: accountId);
    await _requireEffortAvailable(threadId: sessionId, model: model, variant: variant, operation: "sendCommand");
    if (model != null) {
      _eventMapper.setThreadModel(threadId: sessionId, model: model.modelID);
    }
    final evidenceRevision = _recordPendingTurnRequest(threadId: sessionId);
    try {
      await _rolloutTailer.start(sessionId: sessionId);
      final dispatch = await _sessionService.sendCommand(
        threadId: sessionId,
        cwd: _directoryForSession(sessionId: sessionId),
        command: command,
        arguments: arguments,
        // See _startTurn: Codex echoes this on the command's user item.
        clientUserMessageId: promptId,
        model: model?.modelID,
        effort: variant?.id,
        collaborationMode: CodexCollaborationMode.fromAgent(agent: agent),
        fastMode: fastMode,
      );
      _applyResumedThread(
        threadId: sessionId,
        resumed: dispatch.resumedThread,
        evidenceRevision: evidenceRevision,
      );
      final resolvedModel = dispatch.resolvedModel;
      if (resolvedModel != null) {
        _eventMapper.setThreadModel(threadId: sessionId, model: resolvedModel);
      }
      final resolvedEffort = dispatch.resolvedEffort;
      if (resolvedEffort != null) {
        _eventMapper.setThreadEffort(threadId: sessionId, effort: resolvedEffort);
      }
      final turnId = dispatch.turnId;
      if (turnId != null) {
        _recordAcceptedTurn(
          threadId: sessionId,
          turnId: turnId,
          evidenceRevision: evidenceRevision,
        );
      } else {
        _clearPendingTurnRequest(
          threadId: sessionId,
          evidenceRevision: evidenceRevision,
        );
        _eventBuffer.add(BridgeSsePromptSettled(sessionID: sessionId, promptID: promptId));
      }
      _syncWorkState();
    } on Object {
      _clearPendingTurnRequest(
        threadId: sessionId,
        evidenceRevision: evidenceRevision,
      );
      _rolloutTailer.stop(sessionId: sessionId);
      rethrow;
    }
  }

  /// Starts Codex's `thread/compact/start` through the compaction command.
  @override
  Future<PluginCompactionResult> compactSession({
    required String? accountId,
    required String sessionId,
    required String promptId,
  }) async {
    // Connect first, so the busy check is the last read before dispatch.
    await _connectedClient();
    if (_sessionHoldsWork(sessionId: sessionId)) {
      return PluginCompactionResult.sessionBusy;
    }
    await sendCommand(
      accountId: accountId,
      origin: PluginPromptOrigin.user,
      sessionId: sessionId,
      promptId: promptId,
      command: CodexSessionService.compactionCommandName,
      arguments: "",
      userVisibleArguments: null,
      variant: null,
      fastMode: false,
      agent: null,
      model: null,
    );
    return PluginCompactionResult.accepted;
  }

  @override
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  }) async {
    // Codex has exact per-thread interrupts, but no atomic subtree primitive.
    // Snapshot the complete known scope before policy handling or side effects.
    final descendantSessionIds = <String>{
      ..._sessionService.scopedDescendantSessionIds(sessionId: sessionId),
      ...knownSubAgentSessionIds,
    };
    final activeDescendantSessionIds = {
      for (final descendantId in descendantSessionIds)
        if (_sessionHoldsWork(sessionId: descendantId)) descendantId,
    };
    final mainAgentRunning = _sessionHoldsWork(sessionId: sessionId);

    if (subAgents == PluginAbortSubAgentPolicy.confirm && activeDescendantSessionIds.isNotEmpty) {
      return PluginAbortRejectedSubAgentsRunning(
        runningSubAgentCount: activeDescendantSessionIds.length,
        mainAgentRunning: mainAgentRunning,
        mainAgentOnlySupported: true,
      );
    }

    if (subAgents == PluginAbortSubAgentPolicy.keep && activeDescendantSessionIds.isNotEmpty) {
      if (mainAgentRunning) {
        await _abortSessions(sessionIds: {sessionId}, userStop: true);
      }
      return const PluginAbortAccepted(workKept: true, subAgentsHandled: false);
    }

    final sessionIdsToStop = <String>{sessionId};
    if (subAgents != PluginAbortSubAgentPolicy.keep) {
      sessionIdsToStop.addAll(activeDescendantSessionIds);
    }
    await _abortSessions(sessionIds: sessionIdsToStop, userStop: true);
    return const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
  }

  bool _hasTurnOrAdmissionEvidence({required String sessionId}) =>
      _activeTurnByThread.containsKey(sessionId) ||
      _provisionalAcceptedTurnThreadIds.contains(sessionId) ||
      _hasCurrentPendingTurnRequest(threadId: sessionId) ||
      _isActiveStatus(status: _sessionStatuses[sessionId]) ||
      _sessionService.isActiveTrackedChild(sessionId: sessionId);

  /// Whether [sessionId] runs a turn, is about to, or waits on a permission,
  /// question or form.
  bool _sessionHoldsWork({required String sessionId}) =>
      _hasTurnOrAdmissionEvidence(sessionId: sessionId) ||
      (_approvalRegistry?.pendingSessionIds.contains(sessionId) ?? false);

  /// Whether any thread in [threadId]'s sub-agent tree holds work, so letting
  /// go of [threadId] now could interrupt it. A running parent may still
  /// message an idle sub-agent.
  bool _threadTreeHoldsWork({required String threadId}) {
    final rootId = _sessionService.rootSessionId(sessionId: threadId) ?? threadId;
    final tree = {rootId, ..._sessionService.scopedDescendantSessionIds(sessionId: rootId)};
    return _sessionService.deferredRootIds.contains(rootId) ||
        tree.any(
          (sessionId) =>
              _sessionsIdledByDisconnect.contains(sessionId) ||
              _interruptOnTurnStartThreadIds.contains(sessionId) ||
              _sideQuestionsByThread.containsKey(sessionId) ||
              _sessionHoldsWork(sessionId: sessionId),
        );
  }

  /// [userStop] marks a Stop's interrupts, whose turns end with a stopped row.
  Future<void> _abortSessions({required Set<String> sessionIds, required bool userStop}) => Future.wait([
    // Construct every future before awaiting, so one exact-thread failure
    // cannot prevent another target in the immutable snapshot from starting.
    for (final sessionId in sessionIds) _abortSession(sessionId: sessionId, userStop: userStop),
  ]);

  Future<void> _abortSession({required String sessionId, required bool userStop}) async {
    final hasTurnOrAdmissionEvidence = _hasTurnOrAdmissionEvidence(sessionId: sessionId);
    if (userStop && hasTurnOrAdmissionEvidence) _userStoppedThreadIds.add(sessionId);
    final pendingNativeTurnId = _approvalRegistry?.pendingNativeTurnIdForSession(sessionId: sessionId);
    _approvalRegistry?.cancelForSession(sessionId: sessionId);
    final turnId = _activeTurnByThread[sessionId] ?? pendingNativeTurnId;
    if (turnId == null) {
      if (hasTurnOrAdmissionEvidence) {
        _interruptOnTurnStartThreadIds.add(sessionId);
      }
      _syncWorkState();
      return;
    }
    _interruptOnTurnStartThreadIds.remove(sessionId);
    final routing = _routing;
    if (routing == null) {
      _syncWorkState();
      return;
    }
    var backendAlreadyIdle = false;
    try {
      await routing.request(
        method: "turn/interrupt",
        params: {"threadId": sessionId, "turnId": turnId},
        timeout: codexRequestTimeout,
      );
    } on CodexRpcException catch (error) {
      // If the turn already completed before our interrupt arrived,
      // codex returns a "not found" — treat as already-aborted.
      final noActiveTurn = error.code == -32600 && error.message == "no active turn to interrupt";
      if (error.code != -32602 && !noActiveTurn) rethrow;
      backendAlreadyIdle = true;
      // The turn had already ended on its own, so nothing was stopped.
      _userStoppedThreadIds.remove(sessionId);
      await _queueAlreadyIdleTurnReconciliation(
        sessionId: sessionId,
        turnId: turnId,
      );
    } finally {
      if (!backendAlreadyIdle && _activeTurnByThread[sessionId] == turnId) {
        _activeTurnByThread.remove(sessionId);
      }
      _syncWorkState();
    }
  }

  void _interruptPendingStartIfReady({required String threadId}) {
    if (!_interruptOnTurnStartThreadIds.remove(threadId)) return;
    unawaited(
      // The Stop that deferred this interrupt has already marked the thread.
      _abortSession(sessionId: threadId, userStop: false).catchError((Object error, StackTrace stackTrace) {
        Log.e(
          "[codex] failed to interrupt pending-start session $threadId",
          error,
          stackTrace,
        );
      }),
    );
  }

  Future<void> _queueAlreadyIdleTurnReconciliation({
    required String sessionId,
    required String turnId,
  }) async {
    final terminal = CodexServerNotification(
      method: "turn/completed",
      params: {
        "threadId": sessionId,
        "turn": {"id": turnId, "status": "interrupted"},
      },
    );
    int? retiredTurnRevision;
    final drain = _notificationWork.then<void>((_) async {
      if (_activeTurnByThread[sessionId] != turnId) return;
      if (!_recordAuthoritativeTurnEvidence(threadId: sessionId)) return;
      _activeTurnByThread.remove(sessionId);
      retiredTurnRevision = _turnEvidenceRevisionByThread[sessionId];
      await _finishAlreadyIdleTurn(
        sessionId: sessionId,
        terminal: terminal,
      );
    });
    final guardedDrain = drain.catchError((Object error, StackTrace stackTrace) {
      Log.e(
        "[codex] failed to drain an already-completed abort for $sessionId/$turnId",
        error,
        stackTrace,
      );
    });
    _notificationWork = guardedDrain;
    await guardedDrain;

    final revision = retiredTurnRevision;
    if (revision == null) return;
    final reconciliation = _notificationWork.then<void>((_) {
      if ((_turnEvidenceRevisionByThread[sessionId] ?? 0) != revision || _activeTurnByThread.containsKey(sessionId)) {
        return;
      }
      final activityChanged = _setSessionStatus(threadId: sessionId, status: const PluginSessionStatus.idle());
      _sessionService
          .coordinateSessionEvents(
            sessionId: sessionId,
            sessionIsIdle: true,
            activityChanged: activityChanged,
            sessionClosed: false,
            events: _eventMapper.map(notification: terminal, correlatableItem: null),
          )
          .forEach(_eventBuffer.add);
    });
    final guarded = reconciliation.catchError((Object error, StackTrace stackTrace) {
      Log.e(
        "[codex] failed to reconcile an already-completed abort for $sessionId/$turnId",
        error,
        stackTrace,
      );
    });
    _notificationWork = guarded;
    await guarded;
  }

  Future<void> _finishAlreadyIdleTurn({
    required String sessionId,
    required CodexServerNotification terminal,
  }) async {
    _subAgentTerminalEvents(notification: terminal).forEach(_eventBuffer.add);
    try {
      await _rolloutTailer.finish(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      _rolloutTailer.stop(sessionId: sessionId);
      Log.w(
        "[codex] failed to drain the completed rollout while reconciling abort for $sessionId",
        error,
        stackTrace,
      );
    }
    for (final tool in _toolLifecycleTracker.observeTerminalNotification(notification: terminal)) {
      _mapProjectedTool(threadId: sessionId, tool: tool).forEach(_eventBuffer.add);
    }
  }

  @override
  Future<Set<String>> interruptActiveWork({required Duration budget}) {
    return () async {
      final activeSessionIds = <String>{
        ..._provisionalAcceptedTurnThreadIds,
        ..._activeTurnByThread.keys,
        for (final entry in _pendingTurnRequestRevisionByThread.entries)
          if (_hasCurrentPendingTurnRequest(threadId: entry.key)) entry.key,
        for (final entry in _sessionStatuses.entries)
          if (_isActiveStatus(status: entry.value)) entry.key,
        ...?_approvalRegistry?.pendingSessionIds,
      };
      if (activeSessionIds.isEmpty) return const <String>{};

      // Codex records no interrupted message, so this is the text's only copy.
      for (final sessionId in activeSessionIds) {
        _eventMapper.snapshotStreamedReplies(threadId: sessionId).forEach(_eventBuffer.add);
      }
      await _abortSessions(sessionIds: activeSessionIds, userStop: false);
      await _notificationWork;
      if (currentWorkState != PluginWorkState.idle) {
        await workState.firstWhere((state) => state == PluginWorkState.idle);
      }
      return Set<String>.unmodifiable(activeSessionIds);
    }().timeout(budget);
  }

  /// Refuses a reasoning effort Codex no longer lists for [model], unless the
  /// thread already runs with it. A gone model is left to Codex, whose own
  /// error in the chat names it.
  Future<void> _requireEffortAvailable({
    required String threadId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String operation,
  }) async {
    if (model == null || variant == null || variant.id.isEmpty) return;
    if (!_sessionService.lacksEffort(modelId: model.modelID, effort: variant.id)) return;
    // The resume reports the effort of a thread this bridge has not run yet.
    final evidenceRevision = _turnEvidenceRevisionByThread[threadId] ?? 0;
    final resumed = await _sessionService.resumeThreadIfNeeded(threadId: threadId, force: false);
    _applyResumedThread(threadId: threadId, resumed: resumed, evidenceRevision: evidenceRevision);
    if (_eventMapper.threadEffort(threadId: threadId) == variant.id) return;
    throw PluginStaleOptionsException(
      operation: operation,
      message: "Codex no longer offers the selected effort",
    );
  }

  Future<void> _startTurn({
    required String threadId,
    required String? promptId,
    required List<PluginPromptPart> parts,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required CodexCollaborationMode? collaborationMode,
    required bool? fastMode,
  }) async {
    if (model != null) {
      // A turn/start model override applies to this turn and subsequent ones,
      // so update the per-thread model used to stamp live assistant messages.
      _eventMapper.setThreadModel(threadId: threadId, model: model.modelID);
    }
    // The bridge carries codex's reasoning effort as the session "variant": the
    // id is a codex ReasoningEffort token (low/medium/high/xhigh) that maps
    // straight onto turn/start's `effort` override (applies to this turn and
    // subsequent ones). A null/empty variant lets the selected collaboration
    // mode supply its own default (Plan uses medium), or Codex use the model's
    // defaultReasoningEffort when no collaboration mode was selected.
    final effort = variant?.id;
    // Capture the current EOF before Codex can append this turn's response
    // items. `start` is idempotent when turn/started arrives afterwards. The
    // pending request is recorded first so a stop during the lookup sees it.
    final evidenceRevision = _recordPendingTurnRequest(threadId: threadId);
    try {
      await _rolloutTailer.start(sessionId: threadId);
      final dispatch = await _sessionService.startTurn(
        threadId: threadId,
        parts: parts,
        // Codex echoes this on the user item it publishes, so that item can
        // carry the prompt id back to clients.
        clientUserMessageId: promptId,
        model: model?.modelID,
        effort: effort == null || effort.isEmpty ? null : effort,
        collaborationMode: collaborationMode,
        fastMode: fastMode,
      );
      if (!dispatch.started) {
        _clearPendingTurnRequest(
          threadId: threadId,
          evidenceRevision: evidenceRevision,
        );
        _rolloutTailer.stop(sessionId: threadId);
        return;
      }
      _applyResumedThread(
        threadId: threadId,
        resumed: dispatch.resumedThread,
        evidenceRevision: evidenceRevision,
      );
      final resolvedModel = dispatch.resolvedModel;
      if (resolvedModel != null) {
        _eventMapper.setThreadModel(threadId: threadId, model: resolvedModel);
      }
      final resolvedEffort = dispatch.resolvedEffort;
      if (resolvedEffort != null) {
        _eventMapper.setThreadEffort(threadId: threadId, effort: resolvedEffort);
      }
      final turnId = dispatch.turnId;
      if (turnId != null) {
        _recordAcceptedTurn(
          threadId: threadId,
          turnId: turnId,
          evidenceRevision: evidenceRevision,
        );
      }
      _syncWorkState();
    } on Object {
      _clearPendingTurnRequest(
        threadId: threadId,
        evidenceRevision: evidenceRevision,
      );
      _rolloutTailer.stop(sessionId: threadId);
      rethrow;
    }
  }

  void _recordAcceptedTurn({
    required String threadId,
    required String turnId,
    required int evidenceRevision,
  }) {
    if (_deletedThreadIds.contains(threadId) || (_turnEvidenceRevisionByThread[threadId] ?? 0) != evidenceRevision) {
      return;
    }
    // COMPATIBILITY 2026-11-03 (v1.12.0): With Codex app-server 0.147 and older,
    // a steered input can return a fresh submission id instead of the existing
    // active turn id. Preserve authoritative lifecycle evidence until its
    // terminal event. Remove once the minimum supported Codex is newer than
    // 0.147 and returns the active turn id.
    if (!_activeTurnByThread.containsKey(threadId)) {
      _activeTurnByThread[threadId] = turnId;
      _provisionalAcceptedTurnThreadIds.add(threadId);
    }
    _sessionService.observeSessionStatus(
      sessionId: threadId,
      status: const PluginSessionStatus.busy(),
    );
  }

  bool _recordAuthoritativeTurnEvidence({required String threadId}) {
    if (_deletedThreadIds.contains(threadId)) return false;
    _provisionalAcceptedTurnThreadIds.remove(threadId);
    _pendingTurnRequestRevisionByThread.remove(threadId);
    _advanceTurnEvidenceRevision(threadId: threadId);
    return true;
  }

  void _recordAuthoritativeThreadCreation({required String threadId}) {
    _deletedThreadIds.remove(threadId);
    _provisionalAcceptedTurnThreadIds.remove(threadId);
    _interruptOnTurnStartThreadIds.remove(threadId);
    _pendingTurnRequestRevisionByThread.remove(threadId);
    _advanceTurnEvidenceRevision(threadId: threadId);
  }

  int _recordPendingTurnRequest({required String threadId}) {
    final revision = _turnEvidenceRevisionByThread[threadId] ?? 0;
    _pendingTurnRequestRevisionByThread[threadId] = revision;
    _syncWorkState();
    return revision;
  }

  bool _hasCurrentPendingTurnRequest({required String threadId}) =>
      _pendingTurnRequestRevisionByThread[threadId] == (_turnEvidenceRevisionByThread[threadId] ?? 0);

  void _clearPendingTurnRequest({
    required String threadId,
    required int evidenceRevision,
  }) {
    if (_pendingTurnRequestRevisionByThread[threadId] == evidenceRevision) {
      _pendingTurnRequestRevisionByThread.remove(threadId);
      _interruptOnTurnStartThreadIds.remove(threadId);
      _syncWorkState();
    }
  }

  void _advanceTurnEvidenceRevision({required String threadId}) {
    _turnEvidenceRevisionByThread[threadId] = (_turnEvidenceRevisionByThread[threadId] ?? 0) + 1;
  }

  /// Applies a `thread/resume` response and returns the status it reports, or
  /// null when turn evidence newer than [evidenceRevision] superseded it. A
  /// still-running turn turns the session busy; an idle report is left to the
  /// caller, because a turn about to start may already be on its way.
  PluginSessionStatus? _applyResumedThread({
    required String threadId,
    required CodexResumedThread? resumed,
    required int evidenceRevision,
  }) {
    if (resumed == null) return null;
    _turnUsage.recordRestoredThread(threadId: threadId);
    final CodexResumedThread(:thread, :runningTurnId) = resumed;
    _sessionService.observeResumedThread(
      thread: thread,
      status: _sessionStatuses[threadId] ?? const PluginSessionStatus.idle(),
    );
    _eventMapper.setThreadTime(record: thread);
    _eventMapper.setThreadModel(threadId: threadId, model: thread.model);
    _eventMapper.setThreadEffort(threadId: threadId, effort: thread.reasoningEffort);
    _eventMapper.setThreadProvider(threadId: threadId, provider: thread.modelProvider);
    _eventMapper.setThreadParent(threadId: threadId, parentId: thread.parentId);
    // A thread resumed from a prior bridge run never re-emits `thread/started`,
    // so learn its directory here (from the resume payload, else its rollout)
    // to keep live rename events attributed to its real project.
    _recordThreadDirectory(
      threadId: threadId,
      directory: thread.directory ?? _directoryForSession(sessionId: threadId),
    );
    if (_deletedThreadIds.contains(threadId) || (_turnEvidenceRevisionByThread[threadId] ?? 0) != evidenceRevision) {
      return null;
    }
    if (runningTurnId == null) return const PluginSessionStatus.idle();
    _activeTurnByThread[threadId] = runningTurnId;
    unawaited(_rolloutTailer.start(sessionId: threadId));
    const busy = PluginSessionStatus.busy();
    if (_setSessionStatus(threadId: threadId, status: busy)) {
      _sessionService
          .coordinateSessionEvents(
            sessionId: threadId,
            sessionIsIdle: false,
            activityChanged: true,
            sessionClosed: false,
            events: [BridgeSseSessionStatus(sessionID: threadId, status: busy)],
          )
          .forEach(_eventBuffer.add);
    }
    return busy;
  }

  /// Resumes the sessions transport drops idled. Each shows what the server
  /// reports now: busy while its turn still runs, otherwise idle with the final
  /// reply that finished during the outage. A resume cut off by another drop
  /// keeps its session for the next connection; [_syncWorkState] keeps the
  /// work state unknown while any session is left.
  Future<void> _resumeSessionsIdledByDisconnect() async {
    await Future.wait([
      for (final sessionId in _sessionsIdledByDisconnect.toList())
        _resumeSessionIdledByDisconnect(sessionId: sessionId),
    ]);
    _syncWorkState();
  }

  Future<void> _resumeSessionIdledByDisconnect({required String sessionId}) async {
    final client = _client;
    try {
      final evidenceRevision = _turnEvidenceRevisionByThread[sessionId] ?? 0;
      final resumed = await _sessionService.resumeThreadIfNeeded(threadId: sessionId, force: false);
      final status = _applyResumedThread(threadId: sessionId, resumed: resumed, evidenceRevision: evidenceRevision);
      _sessionsIdledByDisconnect.remove(sessionId);
      _turnsCutByDisconnect.remove(sessionId);
      // Busy, or null when a prompt resumed the thread first or a turn event
      // arrived meanwhile: live events carry the session from here.
      if (status is! PluginSessionStatusIdle) return;
      // The turn ended during the outage, so its final reply never streamed.
      // Clients already show idle; recording it replays finished tools as such.
      _setSessionStatus(threadId: sessionId, status: status);
      final messages = await getSessionMessages(sessionId);
      // A turn that started during the read now carries the session.
      if ((_turnEvidenceRevisionByThread[sessionId] ?? 0) != evidenceRevision) return;
      final reply = messages.where((message) => message.info is! PluginMessageUser).lastOrNull;
      if (reply == null) return;
      _eventBuffer.add(BridgeSseMessageUpdated(info: reply.info));
      for (final part in reply.parts) {
        _eventBuffer.add(BridgeSseMessagePartUpdated(part: part));
      }
    } on Object catch (error, stackTrace) {
      Log.w("[codex] failed to restore session $sessionId after reconnecting", error, stackTrace);
      // The connection survived, so the failure is the thread's own and a
      // retry would fail again: leave it idle, as a reload would.
      if (identical(_client, client)) {
        _sessionsIdledByDisconnect.remove(sessionId);
        _turnsCutByDisconnect.remove(sessionId);
      }
    }
  }

  bool _isEmptyRollout({required CodexRpcException error}) {
    final message = error.message.toLowerCase();
    return error.code == -32603 &&
        message.contains("failed to read session metadata") &&
        message.contains("rollout") &&
        message.contains(" is empty");
  }

  Future<CodexAppServerClient> _connectedClient() async {
    final ok = await _ensureConnected();
    final client = _client;
    if (!ok || client == null) {
      throw StateError("codex app-server is not connected");
    }
    return client;
  }

  @override
  Future<PluginSession> renameSession({
    required String sessionId,
    required String title,
  }) async {
    final client = await _connectedClient();
    Stopwatch? retryClock;
    for (var attempt = 1; ; attempt++) {
      final requestTimeout = retryClock == null
          ? const Duration(seconds: 30)
          : _renameRetryTimeout - retryClock.elapsed;
      if (requestTimeout <= Duration.zero) {
        throw TimeoutException("Codex session rename retry deadline elapsed");
      }
      try {
        await client.request(
          method: "thread/name/set",
          params: {"threadId": sessionId, "name": title},
          timeout: requestTimeout,
        );
        break;
      } on CodexRpcException catch (error) {
        // thread/start can return after creating the rollout but before its
        // initial session metadata has been flushed. Retry only that transient
        // app-server failure; unrelated rename failures remain immediate.
        if (!_isEmptyRollout(error: error)) rethrow;
        retryClock ??= Stopwatch()..start();
        if (retryClock.elapsed + _renameRetryDelay > _renameRetryTimeout) rethrow;
        Log.d(
          "Codex rollout metadata is not ready for session $sessionId; "
          "retrying rename after attempt $attempt",
        );
        await Future<void>.delayed(_renameRetryDelay);
      }
    }
    final directory = _directoryForSession(sessionId: sessionId);
    return PluginSession(
      id: sessionId,
      projectID: directory,
      directory: directory,
      parentID: null,
      title: title,
      time: null,
    );
  }

  /// The normalized project directory for [sessionId]: the in-memory directory
  /// learned when the thread was started/resumed (authoritative before the
  /// rollout is flushed), then the session's rollout cwd, then the launch cwd —
  /// so a session is attributed to its real project even in the flush window.
  String _directoryForSession({required String sessionId}) {
    final known = _threadDirectory[sessionId];
    if (known != null) return known;
    final fromRollout = _sessionService.rolloutDirectoryForSession(sessionId: sessionId);
    if (fromRollout == null) return normalizeProjectDirectory(directory: _projectCwd);
    // A session's cwd never changes: learn it once rather than re-reading the
    // rollout on every activity summary.
    _recordThreadDirectory(threadId: sessionId, directory: fromRollout);
    return fromRollout;
  }

  /// Records [directory] as [threadId]'s normalized project directory and feeds
  /// it to the event mapper so live session events carry the same cwd-derived
  /// project id the bridge derives (otherwise the mobile session list drops
  /// them as a project mismatch for a non-launch session).
  void _recordThreadDirectory({required String threadId, required String directory}) {
    final normalized = normalizeProjectDirectory(directory: directory);
    _threadDirectory[threadId] = normalized;
    _eventMapper.setThreadDirectory(threadId: threadId, directory: normalized);
  }

  /// Removes a codex session by deleting its rollout JSONL and dropping
  /// the matching entry from `session_index.jsonl`.
  ///
  /// If the session is currently running, the active turn is interrupted
  /// first so codex isn't left writing to a file the bridge just deleted.
  /// Errors during cleanup are logged and swallowed — mobile expects
  /// best-effort delete semantics.
  @override
  Future<void> deleteSession(String sessionId) async {
    final sessionIds = await _sessionService.getSessionSubtreeIds(sessionId: sessionId);
    _sessionService.markSessionsDeleted(sessionIds: sessionIds);
    for (final deletedId in sessionIds) {
      _deletedThreadIds.add(deletedId);
      _provisionalAcceptedTurnThreadIds.remove(deletedId);
      if (!_activeTurnByThread.containsKey(deletedId) && _sessionService.isActiveTrackedChild(sessionId: deletedId)) {
        _interruptOnTurnStartThreadIds.add(deletedId);
      } else {
        _interruptOnTurnStartThreadIds.remove(deletedId);
      }
      _pendingTurnRequestRevisionByThread.remove(deletedId);
      _advanceTurnEvidenceRevision(threadId: deletedId);
    }
    for (final deletedId in sessionIds) {
      if (!_activeTurnByThread.containsKey(deletedId)) continue;
      PluginStopSource.sessionDeleted.logAttempt(pluginId: id, sessionId: deletedId);
      try {
        await _abortSession(sessionId: deletedId, userStop: false);
      } on Object catch (error, stackTrace) {
        Log.w("[codex] failed to abort session $deletedId before deletion; continuing", error, stackTrace);
      }
    }
    for (final deletedId in sessionIds) {
      _approvalRegistry?.cancelForSession(sessionId: deletedId);
    }
    final lifecycleEvents = await _sessionService.deleteSessionSubtree(sessionIds: sessionIds);
    for (final deletedId in sessionIds) {
      _activeTurnByThread.remove(deletedId);
      _sessionStatuses.remove(deletedId);
      _threadDirectory.remove(deletedId);
      _rolloutTailer.stop(sessionId: deletedId);
      _toolLifecycleTracker.clearThread(threadId: deletedId);
      _mcpScriptTracker.clearThread(threadId: deletedId);
      _eventMapper.forgetThread(threadId: deletedId);
    }
    lifecycleEvents.forEach(_eventBuffer.add);
    _syncWorkState();
  }

  @override
  Future<void> archiveSession({required String sessionId}) async {
    // An archived session refuses replies, so nothing could ever answer its
    // pending input.
    _approvalRegistry?.cancelForSession(sessionId: sessionId);
    // Codex moves archived rollouts out of the readable session catalog, while
    // the bridge contract intentionally keeps archive state local-only.
    // Explicitly retained as commented code rather than deleted at reviewer
    // request to document the disabled backend behavior.
    // try {
    //   final client = await _connectedClient();
    //   await client.request(
    //     method: "thread/archive",
    //     params: {"threadId": sessionId},
    //   );
    // } catch (_) {
    //   // Best-effort — mobile DB archive state is authoritative.
    // }
  }

  @override
  Future<void> deleteWorkspace({
    required String projectId,
    required String worktreePath,
  }) async {
    // Codex does not manage worktrees.
  }

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) =>
      _sessionService.getChildSessions(sessionId: sessionId);

  Map<String, PluginSessionStatus> _sessionStatusSnapshot() => {
    ..._sessionStatuses,
    for (final sessionId in _provisionalAcceptedTurnThreadIds) sessionId: const PluginSessionStatus.busy(),
  };

  @override
  Future<Map<String, PluginSessionStatus>> getSessionStatuses() async =>
      _sessionService.effectiveSessionStatuses(ownStatuses: _sessionStatusSnapshot());

  @override
  Future<List<PluginMessageWithParts>> getSessionMessages(
    String sessionId,
  ) async {
    final read = await _sessionService.prepareSessionMessageRead(
      sessionId: sessionId,
    );
    if (read == null) return const [];
    // Let queued app-server activity update after the synchronous rollout
    // snapshot before deciding whether interrupted tools are truly idle.
    await Future<void>.delayed(Duration.zero);
    return _sessionService.getSessionMessages(
      sessionId: sessionId,
      read: read,
      sessionStatus: _sessionStatusForReplay(sessionId: sessionId),
    );
  }

  PluginSessionStatus _sessionStatusForReplay({required String sessionId}) {
    if (_activeTurnByThread.containsKey(sessionId) || _provisionalAcceptedTurnThreadIds.contains(sessionId)) {
      return const PluginSessionStatus.busy();
    }
    return _sessionStatuses[sessionId] ?? const PluginSessionStatus.busy();
  }

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) => _sessionService.getAgents(projectId: projectId);

  @override
  Future<List<PluginPendingForm>> getPendingForms({required String sessionId}) async =>
      _approvalRegistry?.pendingFormsForSession(sessionId: sessionId) ?? const [];

  @override
  Future<PluginFormSubmissionResult> replyToForm({
    required String requestId,
    required String sessionId,
    required Map<String, PluginFormValue> values,
  }) async =>
      _approvalRegistry?.replyForm(requestId: requestId, sessionId: sessionId, values: values) ??
      const PluginFormAlreadySettled();

  @override
  Future<PluginFormDismissalResult> declineForm({
    required String requestId,
    required String sessionId,
    required PluginFormDismissalChoice choice,
  }) async =>
      _approvalRegistry?.declineForm(requestId: requestId, sessionId: sessionId, choice: choice) ??
      PluginFormDismissalResult.alreadySettled;

  @override
  Future<List<PluginPendingExternalAction>> getPendingExternalActions({required String sessionId}) async =>
      _approvalRegistry?.pendingExternalActionsForSession(sessionId: sessionId) ?? const [];

  @override
  Future<PluginExternalActionReply> replyToExternalAction({
    required String requestId,
    required String sessionId,
    required PluginExternalActionChoice choice,
  }) async =>
      _approvalRegistry?.replyExternalAction(requestId: requestId, sessionId: sessionId, choice: choice) ??
      PluginExternalActionReply.alreadySettled;

  @override
  Future<List<PluginPendingQuestion>> getPendingQuestions({
    required String sessionId,
  }) async => _approvalRegistry?.pendingQuestionsForSessionTree(sessionId: sessionId) ?? const [];

  @override
  Future<List<PluginPendingPermission>> getPendingPermissions({
    required String sessionId,
  }) async => _approvalRegistry?.pendingPermissionsForSessionTree(sessionId: sessionId) ?? const [];

  @override
  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<List<String>> answers,
  }) async {
    final registry = _approvalRegistry;
    if (registry == null) return;
    if (registry.isTypedMcpRequest(requestId: questionId)) {
      if (!registry.cancelLegacyMcpRequest(requestId: questionId, sessionId: sessionId)) {
        throw const PluginOperationException.notFound(
          operation: "cancelMcpRequest",
          message: "owning session is required",
        );
      }
      return;
    }
    await registry.replyQuestion(requestId: questionId, answers: answers);
  }

  @override
  Future<void> rejectQuestion({
    required String questionId,
    required String? sessionId,
  }) async {
    final registry = _approvalRegistry;
    if (registry == null) return;
    if (registry.isTypedMcpRequest(requestId: questionId)) {
      if (!registry.cancelLegacyMcpRequest(requestId: questionId, sessionId: sessionId)) {
        throw const PluginOperationException.notFound(
          operation: "cancelMcpRequest",
          message: "owning session is required",
        );
      }
      return;
    }
    await registry.rejectQuestion(requestId: questionId);
  }

  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) async {
    final registry = _approvalRegistry;
    if (registry == null) return;
    // Read the refused item before the reply settles and forgets the entry.
    final refused = registry.refusedCommandItem(requestId: requestId, reply: reply);
    registry.replyPermission(requestId: requestId, reply: reply);
    if (refused != null) {
      _toolLifecycleTracker.markUserRefused(threadId: refused.threadId, itemId: refused.itemId);
    }
  }

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) =>
      _sessionService.getProviders(projectId: projectId);

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() {
    final statuses = _sessionStatusSnapshot();
    return _sessionService.getActiveSessionsSummary(
      ownStatuses: statuses,
      pendingInputSessionIds: _approvalRegistry?.pendingSessionIds ?? const <String>{},
      projectIdBySession: {
        for (final sessionId in statuses.keys) sessionId: _directoryForSession(sessionId: sessionId),
      },
    );
  }

  @override
  Future<void> dispose() async {
    _mcpRepository = null;
    _rateLimitRepository = null;
    final authentication = _mcpAuthentication;
    _mcpAuthentication = null;
    _keepaliveTimer?.cancel();
    _keepaliveTimer = null;
    _idleThreads.stop();
    ({Object error, StackTrace stackTrace})? firstFailure;
    Future<void> capture(Future<void> Function() cleanup) async {
      try {
        await cleanup();
      } on Object catch (error, stackTrace) {
        firstFailure ??= (error: error, stackTrace: stackTrace);
      }
    }

    await capture(() => authentication?.dispose() ?? Future<void>.value());
    await capture(() => _notificationSubscription?.cancel() ?? Future<void>.value());
    _notificationSubscription = null;
    await capture(() => _serverRequestSubscription?.cancel() ?? Future<void>.value());
    _serverRequestSubscription = null;
    await capture(() => _accountNotificationSubscription?.cancel() ?? Future<void>.value());
    _accountNotificationSubscription = null;
    await capture(() => _accountExitSubscription?.cancel() ?? Future<void>.value());
    _accountExitSubscription = null;
    await capture(() => _accountServerRequestSubscription?.cancel() ?? Future<void>.value());
    _accountServerRequestSubscription = null;
    await capture(_accountServers.stopAll);
    await capture(() => _notificationWork);
    await capture(() => _rolloutSubscription?.cancel() ?? Future<void>.value());
    _rolloutSubscription = null;
    await capture(_rolloutTailer.dispose);
    await capture(() => _approvalRegistry?.dispose() ?? Future<void>.value());
    _approvalRegistry = null;
    await capture(() => _client?.dispose() ?? Future<void>.value());
    _client = null;
    _routing = null;
    _sessionService.detachAppServerRepositories();
    _toolLifecycleTracker.clear();
    _mcpScriptTracker.clear();
    await capture(_eventBuffer.close);
    await capture(_workState.close);
    if (firstFailure case (:final error, :final stackTrace)?) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  void _syncWorkState() {
    final busy =
        _provisionalAcceptedTurnThreadIds.isNotEmpty ||
        _activeTurnByThread.isNotEmpty ||
        _pendingTurnRequestRevisionByThread.keys.any((threadId) => _hasCurrentPendingTurnRequest(threadId: threadId)) ||
        (_approvalRegistry?.hasAnyPendingInput ?? false) ||
        _sessionStatuses.values.any(
          (status) => status is PluginSessionStatusBusy || status is PluginSessionStatusRetry,
        );
    if (busy) {
      _workState.set(PluginWorkState.busy);
    } else if (_sessionsIdledByDisconnect.isNotEmpty) {
      // A session a drop idled may still be running until its resume answers.
      _workState.set(PluginWorkState.unknown);
    } else {
      _workState.set(PluginWorkState.idle);
    }
  }
}
