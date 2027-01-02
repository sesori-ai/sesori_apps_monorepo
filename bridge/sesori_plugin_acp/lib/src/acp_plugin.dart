import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show normalizeProjectDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart" show dropOnError;

import "acp_approval_registry.dart";
import "acp_command_listener.dart";
import "acp_command_tracker.dart";
import "acp_event_mapper.dart";
import "acp_output_interceptor.dart";
import "acp_pending_registry.dart";
import "acp_process_factory.dart";
import "acp_protocol.dart";
import "acp_session_directory_batch.dart";
import "acp_session_loader.dart";
import "acp_stdio_client.dart";
import "api/acp_agent_api.dart";
import "models/acp_scoped_stop.dart";
import "repositories/acp_session_config_repository.dart";
import "repositories/mappers/acp_replay_invocation_mapper.dart";
import "repositories/trackers/acp_child_session_tracker.dart";
import "unknown_option_kind_log.dart";

/// Preferred live activation method when both capabilities are advertised.
enum AcpResidencyPreference() {
  loadFirst,
  resumeFirst,
}

/// Whether one harness's *unfiltered* `session/list` (all pages, following
/// `nextCursor`) already holds everything its `session/list {cwd}` scans could
/// add. It decides whether [AcpPlugin.listAllSessions] also scans each known
/// directory.
enum AcpUnfilteredListCoverage() {
  /// Verified: no scoped call returns a session the unfiltered list lacks. The
  /// list may itself be bounded (Hermes filters `cwd` inside the same capped
  /// window). Scans are skipped once the last page was read and every row
  /// carried its `cwd`; a row without one still gets the scans to repair its
  /// directory.
  complete,

  /// A scoped call can return sessions the unfiltered list lacks (it filters
  /// by the process directory by default, or caps rows across all directories
  /// before a per-directory cap), it pages without a cursor the bridge follows,
  /// or it is unverified: per-directory scans stay.
  partial,
}

/// An interrupt request's outcome, not a synthetic child lifecycle transition.
enum AcpChildCancelResult() {
  interrupted,
  notCancellable,
  unknownChild,
}

/// What a harness's native steering did with a follow-up for a running turn.
enum AcpSteeringOutcome() {
  /// The running turn took the input; the agent delivers it at its next
  /// boundary and the turn's `session/prompt` keeps owning the run.
  injected,

  /// No running turn could take the input, which reached no agent queue; the
  /// bridge sends it as the next turn.
  notAdmitted,
}

/// Native scoped-stop authority one ACP harness can guarantee.
enum AcpScopedStopCapability() {
  unsupported,
  rootSessionCancel,
  perChildSnapshot,
  completeNativeAtomic,
}

/// Base [BridgeDerivedProjectsPluginApi] implementation for any ACP (Agent
/// Client Protocol) agent driven over stdio.
///
/// ACP backends have no project concept — each session just carries a `cwd` —
/// so the bridge derives the project list from [listAllSessions] and owns all
/// project/session persistence itself; the plugin stores nothing on disk.
///
/// Every policy and behavior hook has a bridge-safe default, so a compliant agent
/// needs only identity, launch spec, trackers, its option catalog and its
/// [unfilteredListCoverage]. A harness
/// overrides what differs: protocol policies ([authMethodId], [authMethodAllowlist], [initializeClientIdentity],
/// [initializeCapabilityMeta], [supportsFormElicitation], [sessionCloseSettlementTimeout],
/// [rootSessionCancelSettlementTimeout]) and behavior hooks ([buildApprovalRegistry],
/// [onConnectionReset], [commandForDispatch], [supportsActiveTurnSteering] with
/// [steerActiveTurn]). Every harness implements the
/// option/catalog surface ([getSessionOptions], [getAgents], [getProviders]) from its
/// own catalog, and may override [getCommands].
///
/// Unlike the codex plugin (which connects to a process listening on a ws
/// port), this owns the agent subprocess: it spawns lazily on first use and
/// reaps it on [dispose].
abstract class AcpPlugin({
  @override required final String id,

  /// Human-facing agent name reported in the plugin diagnostics.
  required final String agentDisplayName,
  required final AcpLaunchSpec launchSpec,
  required String launchDirectory,

  /// The live event mapper (subclasses may pass a specialized one). Its
  /// `pluginId` is also the `agent` stamped on live and replayed messages.
  required final AcpEventMapper eventMapper,

  /// The composition-owned sub-agent tracker [eventMapper] pushes lifecycle
  /// facts into; the plugin only reads its snapshots and clears it.
  required final AcpChildSessionTracker childSessionTracker,

  /// Snapshot of the agent's advertised slash commands, fed by the
  /// notification listener and served by [getCommands].
  required final AcpCommandTracker _commandTracker,
  required final AcpProcessFactory _processFactory,

  /// Sesori's own MCP server for the sessions this plugin activates, or null
  /// when the harness does not take it (its descriptor's
  /// `injectsSesoriTools` is false).
  required final SesoriMcpAccess? _sesoriMcp,
}) extends BridgeDerivedProjectsPluginApi implements DeletedSessionWorkPluginApi {
  @override
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async =>
      PluginSessionReadiness.unavailable;

  /// Unknown, unless a harness knows its cache life and says so.
  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async => null;

  this : _eventBuffer = BufferedUntilFirstListener<BridgeSseEvent>() {
    _childSessionChanges = childSessionTracker.changes.listen(_onChildSessionsChanged);
  }

  /// Bridge launch CWD (canonicalized) — the directory the bridge seeds as an
  /// always-present project, and the fallback attribution for sessions whose
  /// own directory is unknown.
  @override
  final String launchDirectory = normalizeProjectDirectory(directory: launchDirectory);

  final BufferedUntilFirstListener<BridgeSseEvent> _eventBuffer;
  StreamSubscription<AcpChildSessionTrackerChange>? _childSessionChanges;

  AcpCommandListener? _commandListener;

  /// sessionId -> the canonical directory the session lives in. Populated on
  /// create and on every `session/list` hit, so a turn/history load runs in
  /// the session's own `cwd` (not the launch directory), events attribute to
  /// the right project, and the activity summary groups correctly. In-memory
  /// only: the bridge's stored rows are the durable attribution.
  final Map<String, String> _sessionDirectories = {};

  /// sessionId -> the Sesori MCP launch its activations carry. One launch per
  /// session, so every `session/load` re-sends the same server and a reload
  /// never re-mints a token, unless [releaseSession] asked for a fresh one.
  final Map<String, SesoriMcpLaunch> _sesoriMcpLaunches = {};

  /// Sessions [releaseSession] owes a reload, with the launch minted for it
  /// (null while agent tools are off). Each stays resident; the launch is
  /// minted once per owed reload and reused by every retry until a load
  /// carries it.
  final Map<String, SesoriMcpLaunch?> _sesoriReloads = {};

  /// How long [releaseSession] waits for its reload before answering kept.
  /// Tests shorten it; nothing else overrides it.
  Duration get releaseReloadWait => const Duration(minutes: 1);

  /// JSON-RPC "method not found".
  static const int _rpcMethodNotFound = -32601;

  /// JSON-RPC "invalid params", which some agents also answer a load with.
  static const int _rpcInvalidParams = -32602;

  /// ACP's resource-not-found code.
  static const int _rpcResourceNotFound = -32002;

  /// What GitHub Copilot's invalid-params refusal says when it is asked to
  /// load a session it already holds.
  static const String _alreadyLoadedRefusal = "already loaded";

  // Cold-recovery fallbacks must never block a later repository-backed prime.
  final Map<String, String> _recoveredSessionDirectories = {};

  /// Every canonical directory the bridge has hinted at this run (see
  /// [listAllSessions]). Internal enumerations that have no hints of their own
  /// scan these too, so a never-enumerated prior-run session in a bridge-known
  /// directory is still discoverable when the agent lacks the unfiltered
  /// `session/list` form.
  final Set<String> _hintedDirectories = {};

  AcpStdioClient? _client;
  Future<bool>? _connectFuture;
  ({PluginAuthenticationRequiredException error, StackTrace stackTrace})? _authenticationFailure;
  StreamSubscription<AcpNotification>? _notificationSubscription;
  StreamSubscription<AcpServerRequest>? _serverRequestSubscription;
  AcpPendingRegistry<Object>? _approvalRegistry;
  AcpInitializeResult? _initResult;

  /// Emits after each successful (re)connect — including a lazy reconnect that
  /// follows [resetConnectionAfterExit] — so the lifecycle wrapper can re-arm
  /// its exit watch on the new client and flip back to ready. Broadcast (no
  /// buffering): the initial connect, driven by the wrapper directly, is not a
  /// subscriber so it is not double-handled.
  final StreamController<void> _connected = StreamController<void>.broadcast();
  Stream<void> get onConnected => _connected.stream;
  final StreamController<String?> _authenticationFailures = StreamController<String?>.broadcast();
  Stream<String?> get onAuthenticationFailure => _authenticationFailures.stream;
  final PluginWorkStateController _workState = PluginWorkStateController(initial: PluginWorkState.unknown);

  Stream<PluginWorkState> get workState => _workState.stream;
  PluginWorkState get currentWorkState => _workState.current;

  final Map<String, PluginSessionStatus> _sessionStatuses = {};

  /// The initial user messages this bridge process synthesized, by session.
  /// History replay reuses that message identity to avoid a load/SSE race
  /// rendering the same prompt twice, and its time because ACP replay carries
  /// none.
  final Map<String, AcpReplayInitialUserMessage> _syntheticInitialPrompts = {};

  /// Per-session turn-queue state. ACP agents run one turn per session at a
  /// time, so turns are serialized behind each session's chain here; all
  /// decisions live on this class — the state object only holds fields.
  final Map<String, _SessionTurnState> _turnStates = {};

  /// Agent updates and server requests that raced stdin admission for an
  /// accepted existing-session prompt. Hold both until the admitted user
  /// message and any preceding tool update have entered the event stream.
  final Map<String, List<AcpNotification>> _promptWriteNotifications = {};
  final Map<String, List<AcpServerRequest>> _promptWriteServerRequests = {};
  final Set<String> _cancelledPromptWriteSessions = {};

  /// Exact selection retained when an already-created empty session cannot be
  /// configured yet. Its first prompt retries before dispatch.
  final Map<String, _TurnSelection> _pendingSelections = {};

  /// Sessions with a `session/prompt` currently in flight, in dispatch order.
  /// Per-session serialization guarantees a session appears at most once.
  final List<String> _inFlightTurnSessions = [];
  bool _disposed = false;

  /// By prompt id, from [takePromptHold] until the send that follows it.
  final Map<String, PluginPromptHold> _promptHolds = {};

  /// Set while a deleted session may still be working in the agent process:
  /// [_syncWorkState] ends the process once no other session is loaded in it.
  /// A loaded session keeps it even while idle, because it may have left a
  /// command running in the background that ACP does not report.
  bool _endProcessWhenUnused = false;

  /// The deliberate process end under way, if any. The next connection waits
  /// for it, so two processes never hold the same sessions.
  Future<void>? _endingProcess;

  /// The retirements under way, by deleted session.
  final Map<String, Future<void>> _retiringSessions = {};

  /// Session creations in flight, which no session's own state shows yet.
  int _pendingCreations = 0;

  /// The most recently dispatched turn's session. Retained past turn end so a
  /// server request landing on the turn boundary still resolves to the right
  /// conversation.
  String? _lastTurnSessionId;

  /// The session to attribute a mid-turn server request that carries no
  /// `sessionId` of its own (see [AcpApprovalRegistry.resolveSessionId]).
  ///
  /// Precise when exactly one turn is in flight. With concurrent turns on
  /// multiple sessions ACP gives no request→turn correlation, so the most
  /// recent dispatch is used and the ambiguity is logged. With no turn in
  /// flight, the last dispatched turn's session is returned (boundary case).
  String? get activeTurnSessionId {
    if (_inFlightTurnSessions.length == 1) return _inFlightTurnSessions.single;
    if (_inFlightTurnSessions.isNotEmpty) {
      Log.w(
        "[$id] ${_inFlightTurnSessions.length} turns in flight; attributing "
        "sessionId-less server request to the most recent dispatch",
      );
      return _inFlightTurnSessions.last;
    }
    return _lastTurnSessionId;
  }

  /// Whether [sessionId] was given Sesori's MCP server and the harness
  /// connected to it with the session's current launch, so a `sesori_bridge`
  /// tool in it is Sesori's own. Sending the server is not enough: a harness
  /// that fails to load it keeps a user server of that name.
  bool holdsSesoriServer({required String sessionId}) => connectedSesoriServerName(sessionId: sessionId) != null;

  /// The server name [sessionId]'s current launch carries, once its harness
  /// connected with it (see [holdsSesoriServer]); null otherwise.
  String? connectedSesoriServerName({required String sessionId}) {
    final launch = _sesoriMcpLaunches[sessionId];
    final sesoriMcp = _sesoriMcp;
    if (launch == null || sesoriMcp == null || !sesoriMcp.connected(launch: launch)) return null;
    return launch.serverName;
  }

  /// Sesori's MCP access while this harness offers the server now (see
  /// [offersSesoriServer]): new sessions, reloads, releases and skill bundles
  /// all go through it.
  SesoriMcpAccess? get _sesoriMcpAccess => offersSesoriServer ? _sesoriMcp : null;

  /// Sessions resident in the live agent process (created via `session/new` or
  /// resumed via `session/load` this run). ACP agents hold sessions in memory
  /// per process, so a session from a prior bridge run must be re-loaded before
  /// a turn or the agent rejects it ("session not found").
  final Set<String> _residentSessions = {};

  /// Sessions the live agent process created. A session it only loaded may
  /// still run a turn of an earlier process, which its close does not end.
  final Set<String> _createdSessions = {};

  /// Sessions whose `session/update` notifications are currently dropped — a
  /// resume `session/load` is in flight and its history replay must not leak
  /// into the live stream.
  final Set<String> _suppressedSessions = {};

  /// Per-session count of dropped replay notifications, read by the resume
  /// load's drain to detect when the replay stream has gone quiet. Keyed per
  /// session so two sessions resuming concurrently don't reset each other's
  /// quiet-window detection.
  final Map<String, int> _suppressedReplayCounts = {};

  /// Per-session sinks for a history replay running on the live process; its
  /// replay notifications go here instead of the live stream.
  final Map<String, void Function(AcpNotification notification)> _liveReplaySinks = {};

  /// Whether this connection's agent rejected an *unfiltered* `session/list`
  /// (the ACP spec's global enumeration — `cwd` is only a filter). Remembered
  /// per connection so a non-compliant agent is asked once, not on every
  /// enumeration; reset on respawn since a replacement process may comply.
  bool _bareSessionListUnsupported = false;

  /// Whether this agent's unfiltered `session/list` holds everything its
  /// per-directory scans could add. Every harness states it, from its agent's
  /// verified behavior; an unverified one is [AcpUnfilteredListCoverage.partial].
  AcpUnfilteredListCoverage get unfilteredListCoverage;

  // --- Protocol policies (bridge-safe defaults; override what differs) ---

  /// Auth method id to call if the agent reports it requires auth. `null`
  /// picks the first advertised non-terminal method — the headless bridge can
  /// never complete an interactive terminal flow (see [AcpAgentApi.initialize]).
  String? get authMethodId => null;

  /// Optional allowlist applied when [authMethodId] is `null`. The stock
  /// behavior accepts every advertised non-terminal method.
  Set<String>? get authMethodAllowlist => null;

  /// Whether the handshake sends `authenticate` when the agent advertises auth
  /// methods. An agent whose only method is an interactive sign-in turns this
  /// off: it checks its own login and refuses `session/new` with
  /// [AcpRpcException.isAuthRequired] while logged out. The plugin that turns
  /// this off owns mapping that refusal to its local-login state.
  bool get authenticatesOnConnect => true;

  /// Standard client identity used consistently by live and replay connections.
  AcpClientIdentity get initializeClientIdentity => acpDefaultClientIdentity;

  /// Non-standard capability hints sent under `clientCapabilities._meta`
  /// (e.g. Cursor's `parameterizedModelPicker`).
  Map<String, dynamic>? get initializeCapabilityMeta => null;

  /// Whether this agent should be told the client supports standard ACP forms
  /// (`elicitation/create`).
  bool get supportsFormElicitation => false;

  /// Deadline for the `initialize` (and `authenticate`) handshake of every
  /// agent process this plugin spawns. A timeout tears the process down.
  Duration get initializeTimeout => AcpAgentApi.defaultRequestTimeout;

  /// Maximum time deletion waits for a cancelled target turn, once before
  /// `session/close` and once more after it.
  Duration get sessionCloseSettlementTimeout => const Duration(seconds: 5);

  /// Deadline for `session/close`. Longer than the 10 s Hermes gives a running
  /// turn to end before it answers.
  Duration get sessionCloseTimeout => const Duration(seconds: 15);

  Duration get rootSessionCancelSettlementTimeout => const Duration(seconds: 20);

  /// Chooses only among advertised capabilities. Never retries arbitrary errors
  /// using a second method. History replay remains session/load.
  AcpResidencyPreference get residencyPreference => AcpResidencyPreference.loadFirst;

  /// Whether history for a session resident in the live process is replayed
  /// by `session/load` on that process instead of a separate replay process.
  /// A harness that copies a session another of its processes holds (OMP)
  /// opts in; while a turn on the session runs, such a replay throws
  /// [PluginSessionHistoryBusyException] because its output would interleave
  /// with the turn's.
  bool get replaysResidentHistoryOnLiveProcess => false;

  /// A concrete plugin delegates to its injected composition factory. The client
  /// remains the pre-log interception and failure-cleanup owner.
  AcpOutputInterceptors createOutputInterceptors() => (stdout: null, stderr: null);

  // --- Behavior hooks ---

  /// Maps the user-selected slash command to the command name sent to the ACP
  /// agent. The original name remains authoritative for client-facing events.
  String commandForDispatch({required String command}) => command;

  /// Whether the live agent can take a follow-up prompt into its running
  /// prompt turn without a cancel. Read as each follow-up arrives, so a
  /// harness may derive it from the current [initializeResult]. ACP v1 has no
  /// standard steering operation, so the base uses stop-and-send for the
  /// user's prompts and defers Sesori's ([PluginPromptDeferredException]).
  bool get supportsActiveTurnSteering => false;

  /// Delivers [prompt] (ACP content blocks) into [sessionId]'s running prompt
  /// turn. Called only while [supportsActiveTurnSteering] is true and a prompt
  /// turn on [sessionId] is in flight. A thrown error is logged and the
  /// follow-up is settled as if the harness could not steer: the user's stops
  /// the turn, Sesori's is deferred.
  Future<AcpSteeringOutcome> steerActiveTurn({
    required AcpStdioClient client,
    required String sessionId,
    required List<Map<String, dynamic>> prompt,
  }) => throw UnsupportedError("$id does not support active-turn steering");

  /// Whether [error] rejected a `session/prompt` only because the agent is
  /// running a turn no Sesori prompt started, such as one it began itself for
  /// a background result. The agent took nothing from the prompt, so it is
  /// sent again every second until the agent takes it. ACP defines no such
  /// rejection, so the base classifies none.
  bool isBusyPromptRejection({required AcpRpcException error}) => false;

  /// Whether [error] refused a `session/close` because the agent does not know
  /// the session, so nothing can be running on it.
  bool isUnknownSessionRefusal({required AcpRpcException error}) =>
      error.method == AcpRpcException.responseMethod && error.code == _rpcResourceNotFound;

  /// Optional `_meta` for `session/new`, `session/load` and `session/resume`
  /// on a live process and for the history process's `session/load`, given
  /// Sesori's skills ([skills]; null when there are none).
  Map<String, dynamic>? sessionActivationMeta({required SesoriSkillBundle? skills}) => null;

  /// Runs before every `session/new`, `session/load` and `session/resume` in
  /// [directory], on the live process and the history process alike. Cursor
  /// trusts the folder here, since it refuses sessions in untrusted folders.
  Future<void> prepareSessionDirectory({required String directory}) async {}

  /// Optional top-level metadata for an outbound `session/prompt` request.
  Map<String, dynamic>? outboundPromptMeta({
    required String sessionId,
    required String messageId,
  }) => null;

  /// Builds the approval registry. Override to return a harness-specific
  /// subclass (e.g. one that also handles `cursor/ask_question`). The base
  /// registry resolves sessionId-less server requests to the active turn's
  /// session (see [activeTurnSessionId]), same as the Cursor subclass.
  AcpPendingRegistry<Object> buildApprovalRegistry({required AcpStdioClient client}) {
    return AcpApprovalRegistry.forClient(
      client: client,
      emit: emitActivityEvent,
      idGenerator: null,
      activeSessionResolver: () => activeTurnSessionId,
    );
  }

  /// Captures the model/mode catalog from a `session/new` or `session/load`
  /// result (config-option ids, available models/modes, current values) and
  /// seeds the configuration tracker's process fallback. When [sessionId] is
  /// known, the session's current model is recorded for per-message stamping.
  ///
  /// [fromNewSession] distinguishes a `session/new` response — the only source
  /// that carries the backend's *new-session default* model/mode — from a
  /// `session/load` (resume or history replay), which replays some existing
  /// session's own model and must never redefine the default. The
  /// `sessionId`'s presence alone can't tell them apart because both new and
  /// load operations can supply one. Base does nothing; harnesses with a model
  /// catalog (Cursor's `configOptions` picker, OMP, Hermes) override.
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) {}

  /// Session-local variant stamped on replayed assistant messages after
  /// [captureSessionConfig] observes the `session/load` result. Base ACP has no
  /// variant state; harnesses with a session-specific variant may override.
  String? replayVariantForSession({required String sessionId}) => null;

  /// Creates a replay-local collector after directory attribution is warmed
  /// but before the dedicated replay process starts. Harnesses may prepare
  /// immutable context and wrap one correctly configured standard collector;
  /// they must not read or mutate live mapper/tracker state.
  Future<AcpSessionReplayCollector> createSessionReplayCollector({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async => collectorFactory(toolPartSuppression: null);

  /// Whether [notification] is historical output from a resume `session/load`
  /// and must stay out of the live event stream while its session is in the
  /// suppression window. Standard session updates are replayable except the
  /// process-wide command catalog; harnesses extend this for replay-specific
  /// notification methods.
  bool isResumeReplayNotification(AcpNotification notification) {
    if (notification.method != AcpMethods.sessionUpdate) return false;
    final update = notification.params["update"];
    return update is! Map || update["sessionUpdate"] != "available_commands_update";
  }

  /// Refuses a send, before it is accepted, whose [model], [variant] or
  /// [agent] the harness no longer offers for [sessionId], by throwing
  /// [PluginStaleOptionsException]. A selection rejected later, when the turn
  /// applies it, can only fail that accepted turn. Base checks nothing.
  Future<void> validateTurnSelection({
    required String operation,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {}

  /// Applies the requested [model], [variant], and [agent] for a turn on
  /// [sessionId] before the prompt is dispatched. [configRepository] writes
  /// standard `session/set_config_option` on the connection the turn runs on;
  /// a harness extension (Hermes's `session/set_model`) goes through the
  /// harness's own repository over the live [client]. Called from
  /// [createSession] and from [sendPrompt]/[sendCommand], so a
  /// mid-conversation switch takes effect. Base does nothing (the agent's
  /// defaults are used). Cursor overrides to drive its model / mode / effort
  /// config writes.
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {}

  /// Validates harness-specific initialize metadata for live and replay
  /// connections without mutating live process state.
  void validateInitializeResult(AcpInitializeResult result) {}

  /// Translate only initialization failures; ordinary turn failures never use this hook.
  Object mapInitializationFailure({required Object error}) => error;

  /// Captures initialize-owned state only for the live connection. Replay uses
  /// a separate process and must not replace live process defaults.
  void captureLiveInitializeResult(AcpInitializeResult result) {}

  /// Bounded cold-connection recovery before the live process is advertised.
  Future<void> recoverSessionDirectories() => Future<void>.value();

  /// Turns of Sesori's sessions that already run outside a newly started agent
  /// process, for a harness whose turns outlive it: each session's future
  /// completes, never with an error, once its turn is over. Asked before the
  /// connection is advertised. Must never throw.
  Future<Map<String, Future<void>>> turnsRunningOutsideProcess() async => const {};

  /// User-facing reason when [error], a rejected `session/load` or
  /// `session/resume` that re-activates a prior-run session before a turn,
  /// means the agent cannot reopen that session as stored. The turn then fails
  /// with this message instead of prompting a session the agent never loaded;
  /// the next turn still retries the re-activation. Base recognizes nothing.
  String? unrestorableSessionMessage({required AcpRpcException error}) => null;

  /// Additional privacy-safe events for a prompt failure. The generic session
  /// error is always emitted separately.
  Iterable<BridgeSseEvent> mapPromptFailure({
    required String sessionId,
    required Object error,
  }) => const [];

  /// Invoked when the agent subprocess is torn down for a respawn (see
  /// [resetConnectionAfterExit]). The replacement process starts with none of
  /// the prior process's applied state, so a subclass that caches process-global
  /// selections (e.g. Cursor's last-applied model/mode) MUST clear that cache
  /// here — otherwise it will skip re-applying them on the fresh agent and run a
  /// turn on the wrong model/mode. Base does nothing.
  void onConnectionReset() {}

  // --- Protected accessors for subclasses ---

  String? get authenticationFailureActionHint => _authenticationFailure?.error.actionHint;

  AcpStdioClient? get client => _client;
  AcpInitializeResult? get initializeResult => _initResult;
  Future<AcpStdioClient> requireConnectedClient() => _connectedClient();
  void emitEvent(BridgeSseEvent event) => _eventBuffer.add(event);

  /// Whether [sessionId] has an accepted prompt that has not settled yet.
  bool hasPendingTurn({required String sessionId}) => (_turnStates[sessionId]?.pending ?? 0) > 0;

  /// Returns the normalized directory already attributed to [sessionId].
  /// Unknown sessions use the plugin's launch directory.
  String directoryForSession({required String sessionId}) =>
      knownSessionDirectory(sessionId: sessionId) ?? launchDirectory;

  /// The normalized directory attributed to [sessionId], or null while it is
  /// unknown, for example for a persisted session not loaded since launch.
  String? knownSessionDirectory({required String sessionId}) =>
      _sessionDirectories[sessionId] ?? _recoveredSessionDirectories[sessionId];

  /// Records an authoritative directory discovered by a harness-specific
  /// catalog and updates both operation routing and event attribution.
  void attributeSessionDirectory({required String sessionId, required String directory}) {
    if (sessionId.isEmpty || directory.trim().isEmpty) return;
    final canonical = normalizeProjectDirectory(directory: directory);
    _hintedDirectories.add(canonical);
    _sessionDirectories[sessionId] = canonical;
    eventMapper.setSessionProject(sessionId: sessionId, directory: canonical);
  }

  /// Explicit import/cold recovery only; this performs no filesystem scan and
  /// cannot replace a directory already known by live operations or DB hints.
  void registerRecoveredSessionDirectories({required AcpSessionDirectoryBatch batch}) {
    for (final entry in batch.directories.entries) {
      if (_sessionDirectories.containsKey(entry.key)) continue;
      final canonical = normalizeProjectDirectory(directory: entry.value);
      _recoveredSessionDirectories[entry.key] = canonical;
      _hintedDirectories.add(canonical);
      eventMapper.setSessionProject(sessionId: entry.key, directory: canonical);
    }
  }

  /// The single handler for agent-originated notifications: replay suppression,
  /// then mapping through [eventMapper] into the event buffer. Also the forward
  /// target for fire-and-forget extension *requests* acknowledged and
  /// re-injected by an approval registry's `handleExtensionRequest` override
  /// (see `CursorApprovalRegistry`), so both wire shapes share one mapping path.
  void handleAgentNotification(AcpNotification notification) => dropOnError(
    operation: "reading an update of $id",
    handle: () => _handleAgentNotification(notification),
    answerDropped: null,
  );

  void _handleAgentNotification(AcpNotification notification) {
    if (notification.method == AcpMethods.cancelRequest) {
      // OMP sends this when steering supersedes a pending approval.
      if (notification.params["requestId"] case final Object requestId) {
        _approvalRegistry?.withdrawServerRequest(requestId: requestId);
      }
      return;
    }
    final sid = notification.params["sessionId"];
    if (sid is String && childSessionTracker.isDeleted(sessionId: sid)) return;
    if (sid is String && isResumeReplayNotification(notification)) {
      if (_liveReplaySinks[sid] case final sink?) {
        sink(notification);
        return;
      }
    }
    if (sid is String && _suppressedSessions.contains(sid) && isResumeReplayNotification(notification)) {
      // Replay from an in-flight resume-load — drop so old history does not
      // re-stream into the live conversation or reconstruct stale live state.
      _suppressedReplayCounts[sid] = (_suppressedReplayCounts[sid] ?? 0) + 1;
      return;
    }
    if (sid is String &&
        eventMapper.shouldBufferDuringPromptWrite(notification: notification) &&
        _isPromptFrameWriting(sessionId: sid)) {
      _promptWriteNotifications.putIfAbsent(sid, () => []).add(notification);
      return;
    }
    final events = eventMapper.map(notification);
    events.forEach(_eventBuffer.add);
    // A turn another client sent, such as Hermes's own app on the gateway it
    // shares with Sesori, streams here without its prompt and without an end.
    for (final event in events) {
      if (event is BridgeSseMessagePartDelta && !_runsTurn(sessionId: event.sessionID)) {
        _eventBuffer.add(BridgeSseSessionHistoryIncomplete(sessionID: event.sessionID));
      }
    }
  }

  /// Whether Sesori's own prompt, a turn the harness started itself, or a
  /// sub-agent runs in [sessionId].
  bool _runsTurn({required String sessionId}) =>
      _inFlightTurnSessions.contains(sessionId) ||
      childSessionTracker.hasRootHold(sessionId: sessionId) ||
      childSessionTracker.isChild(sessionId: sessionId);

  void handleAgentServerRequest({required AcpServerRequest request}) {
    final registry = _approvalRegistry;
    if (registry == null) return;
    logUnknownAcpOptionKinds(harness: id, request: request);
    final attribution = _serverRequestAttribution(request: request);
    switch (attribution) {
      case AcpToolCallSessionFound(:final sessionId) when childSessionTracker.isDeleted(sessionId: sessionId):
      case AcpToolCallSessionAmbiguous():
        registry.rejectAmbiguousServerRequest(request: request);
      case AcpToolCallSessionNotFound():
        _askRegistry(registry: registry, request: request);
      case AcpToolCallSessionFound(:final sessionId):
        // Pin sessionless attribution at receipt: another concurrent turn can
        // dispatch before this request leaves the prompt-write buffer.
        final routedRequest = _serverRequestWithSession(request: request, sessionId: sessionId);
        if (_isPromptFrameWriting(sessionId: sessionId)) {
          _promptWriteServerRequests.putIfAbsent(sessionId, () => []).add(routedRequest);
          return;
        }
        _askRegistry(registry: registry, request: routedRequest);
    }
  }

  void _askRegistry({required AcpPendingRegistry<Object> registry, required AcpServerRequest request}) => dropOnError(
    operation: "reading a request of $id",
    handle: () => registry.handleServerRequest(request: request),
    answerDropped: () => _client?.respondToServerRequestWithError(
      id: request.id,
      code: -32602,
      message: "The bridge could not read this request.",
    ),
  );

  AcpServerRequest _serverRequestWithSession({required AcpServerRequest request, required String sessionId}) {
    final explicitSessionId = request.params["sessionId"];
    if (explicitSessionId is String && explicitSessionId.trim().isNotEmpty) return request;
    return AcpServerRequest(
      id: request.id,
      method: request.method,
      params: {...request.params, "sessionId": sessionId},
    );
  }

  AcpToolCallSessionLookup _serverRequestAttribution({required AcpServerRequest request}) {
    final rawSessionId = request.params["sessionId"];
    if (rawSessionId != null && rawSessionId is! String) return const AcpToolCallSessionNotFound();
    final explicit = rawSessionId is String ? rawSessionId.trim() : null;
    if (explicit != null && explicit.isNotEmpty) return AcpToolCallSessionFound(sessionId: explicit);
    final toolLookup = _serverRequestToolSessionLookup(request: request);
    if (toolLookup is! AcpToolCallSessionNotFound) return toolLookup;
    // A deleted session's leftover turn may have sent it, and must not get it
    // approved through another session.
    if (_inFlightTurnSessions.any((sessionId) => childSessionTracker.isDeleted(sessionId: sessionId))) {
      return const AcpToolCallSessionAmbiguous();
    }
    final activeSessionId = activeTurnSessionId;
    return activeSessionId == null
        ? const AcpToolCallSessionNotFound()
        : AcpToolCallSessionFound(sessionId: activeSessionId);
  }

  AcpToolCallSessionLookup _serverRequestToolSessionLookup({required AcpServerRequest request}) {
    final toolCallIds = <String>{};
    final topLevelToolCallId = request.params["toolCallId"];
    if (topLevelToolCallId is String && topLevelToolCallId.isNotEmpty) {
      toolCallIds.add(topLevelToolCallId);
    }
    final toolCall = request.params["toolCall"];
    if (toolCall is Map) {
      final nestedToolCallId = toolCall["toolCallId"];
      if (nestedToolCallId is String && nestedToolCallId.isNotEmpty) {
        toolCallIds.add(nestedToolCallId);
      }
    }
    if (toolCallIds.length > 1) return const AcpToolCallSessionAmbiguous();
    if (toolCallIds.isEmpty) return const AcpToolCallSessionNotFound();
    final toolCallId = toolCallIds.single;
    final sessionIds = <String>{};
    switch (eventMapper.lookupSessionForToolCallId(toolCallId: toolCallId)) {
      case AcpToolCallSessionFound(:final sessionId):
        sessionIds.add(sessionId);
      case AcpToolCallSessionAmbiguous():
        return const AcpToolCallSessionAmbiguous();
      case AcpToolCallSessionNotFound():
        break;
    }
    for (final entry in _promptWriteNotifications.entries) {
      if (entry.value.any((notification) {
        final update = notification.params["update"];
        return update is Map && update["toolCallId"] == toolCallId;
      })) {
        sessionIds.add(entry.key);
      }
    }
    return switch (sessionIds.toList(growable: false)) {
      [final sessionId] => AcpToolCallSessionFound(sessionId: sessionId),
      [] => const AcpToolCallSessionNotFound(),
      _ => const AcpToolCallSessionAmbiguous(),
    };
  }

  bool _isPromptFrameWriting({required String sessionId}) =>
      _turnStates[sessionId]?.queue.any((entry) => entry.phase == _QueuedAcpPromptPhase.writing) ?? false;

  void _flushPromptWriteEvents({required String sessionId}) {
    final notifications = _promptWriteNotifications.remove(sessionId);
    notifications?.forEach(handleAgentNotification);
    final requests = _promptWriteServerRequests.remove(sessionId);
    final registry = _approvalRegistry;
    if (requests != null && registry != null) {
      for (final request in requests) {
        _askRegistry(registry: registry, request: request);
      }
    }
    if (_cancelledPromptWriteSessions.remove(sessionId)) {
      registry?.cancelForSession(sessionId: sessionId);
    }
  }

  void _dropPromptWriteEvents({required String sessionId}) {
    _promptWriteNotifications.remove(sessionId);
    _promptWriteServerRequests.remove(sessionId);
    _cancelledPromptWriteSessions.remove(sessionId);
  }

  /// Approval state participates in the activity summary, so invalidate that
  /// summary after forwarding each approval transition.
  void emitActivityEvent(BridgeSseEvent event) {
    if (_client != null) _syncWorkState();
    _eventBuffer.add(event);
    _eventBuffer.add(const BridgeSseProjectUpdated());
  }

  // --- BridgePluginApi ---

  @override
  Stream<BridgeSseEvent> get events => _eventBuffer.stream;

  /// Spawns the short-lived history-replay process: the live factory unless a
  /// plugin keeps live-only launch arguments off it.
  AcpProcessFactory get replayProcessFactory => _processFactory;

  AcpStdioClient _createClient({required String logTag, required AcpProcessFactory processFactory}) {
    final interceptors = createOutputInterceptors();
    return AcpStdioClient(
      launchSpec: launchSpec,
      processFactory: processFactory,
      logTag: logTag,
      stdoutInterceptor: interceptors.stdout,
      stderrInterceptor: interceptors.stderr,
    );
  }

  Future<bool> ensureConnected() {
    final existing = _connectFuture;
    if (existing != null) return existing;
    final future = () async {
      _authenticationFailure = null;
      if (_endingProcess case final ending?) await ending;
      final client = _createClient(logTag: id, processFactory: _processFactory);
      _client = client;
      try {
        await client.connect();
        _commandListener = AcpCommandListener(
          notifications: client.notifications,
          tracker: _commandTracker,
        );
        _notificationSubscription = client.notifications.listen(handleAgentNotification);
        final registry = buildApprovalRegistry(client: client);
        _approvalRegistry = registry;
        _serverRequestSubscription = client.serverRequests.listen(
          (request) => handleAgentServerRequest(request: request),
        );
        final initResult = await _initialize(client);
        captureLiveInitializeResult(initResult);
        await recoverSessionDirectories();
        for (final MapEntry(key: sessionId, value: ended) in (await turnsRunningOutsideProcess()).entries) {
          _followTurnOutsideProcess(sessionId: sessionId, ended: ended);
        }
        _initResult = initResult;
        _syncWorkState();
        if (!_connected.isClosed) _connected.add(null);
        return true;
      } catch (error, stackTrace) {
        Log.e("[$id] failed to connect to the agent", error, stackTrace);
        await _commandListener?.dispose();
        _commandListener = null;
        if (error is PluginAuthenticationRequiredException) {
          _authenticationFailure = (error: error, stackTrace: stackTrace);
          if (!_authenticationFailures.isClosed) _authenticationFailures.add(authenticationFailureActionHint);
        }
        _workState.set(PluginWorkState.unknown);
        await client.dispose();
        if (identical(_client, client)) {
          _client = null;
          _connectFuture = null;
        }
        return await Future<bool>.error(error, stackTrace);
      }
    }();
    final connectFuture = future.catchError((Object _) => false);
    _connectFuture = connectFuture;
    return connectFuture;
  }

  /// Runs the ACP `initialize` handshake (and `authenticate` if the agent
  /// advertises an auth method) on [client] with this plugin's policies,
  /// returning the parsed result. Does not store it — the caller decides (the
  /// live connect persists it as [_initResult]; the replay client in
  /// [getSessionMessages] keeps it local so it never clobbers the live
  /// capabilities). A non-v1 negotiation fails the handshake (degrading the
  /// plugin) rather than driving the agent with a protocol it rejected.
  Future<AcpInitializeResult> _initialize(AcpStdioClient client) async {
    try {
      final api = AcpAgentApi(client: client);
      final result = authenticatesOnConnect
          ? await api.initialize(
              clientIdentity: initializeClientIdentity,
              formElicitation: supportsFormElicitation,
              capabilityMeta: initializeCapabilityMeta,
              authMethodId: authMethodId,
              authMethodAllowlist: authMethodAllowlist,
              timeout: initializeTimeout,
            )
          : await api.initializeWithoutAuthentication(
              clientIdentity: initializeClientIdentity,
              formElicitation: supportsFormElicitation,
              capabilityMeta: initializeCapabilityMeta,
              timeout: initializeTimeout,
            );
      validateInitializeResult(result);
      return result;
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(mapInitializationFailure(error: error), stackTrace);
    }
  }

  Future<AcpStdioClient> _connectedClient() async {
    final ok = await ensureConnected();
    final client = _client;
    if (!ok || client == null) {
      if (_authenticationFailure case final failure?) {
        Error.throwWithStackTrace(failure.error, failure.stackTrace);
      }
      throw StateError("$id agent is not connected");
    }
    return client;
  }

  /// Tears down the cached ACP connection after the agent subprocess exits, so
  /// the next [ensureConnected] spawns a fresh agent instead of writing to the
  /// dead process. The lifecycle wrapper calls this from its exit watch when an
  /// unexpected exit flips the plugin to degraded; without it the cached
  /// `_connectFuture`/`_client` keep reporting a successful connection and
  /// requests are written to the exited process until they fail or time out.
  ///
  /// Resident sessions are forgotten: the replacement process holds no sessions
  /// until they are re-created or resumed via `session/load`. The event channel
  /// is left intact — the plugin stays alive, only the connection is reset.
  /// Never throws.
  Future<void> resetConnectionAfterExit() async {
    // Children lived only inside the dead process: their tiles end cancelled,
    // they go idle, and any root idle they were holding back is released.
    childSessionTracker.cancelAll().forEach(_eventBuffer.add);
    childSessionTracker.clear();
    _workState.set(PluginWorkState.unknown);
    _connectFuture = null;
    _authenticationFailure = null;
    _initResult = null;
    _residentSessions.clear();
    _createdSessions.clear();
    _bareSessionListUnsupported = false;
    _commandTracker.clear();
    // Let subclasses drop any process-global state cached against the dead agent
    // (e.g. Cursor's applied model/mode) so it is re-applied on the next turn.
    onConnectionReset();
    await _teardownConnection();
  }

  /// Detaches and disposes the live connection's collaborators (notification
  /// and server-request subscriptions, command listener, approval registry,
  /// client). The fields are cleared before the first await so a concurrent
  /// [ensureConnected] never sees a stale connection, and each step is isolated
  /// so a failure in one (e.g. a hung subscription) cannot skip a later one
  /// (e.g. reaping the agent subprocess). Never throws — log and continue.
  Future<void> _teardownConnection() async {
    final deletedWorkLeft = _endProcessWhenUnused;
    _endProcessWhenUnused = false;
    Future<void>? notificationCancellation;
    try {
      notificationCancellation = _notificationSubscription?.cancel();
    } on Object catch (e, st) {
      Log.w("[$id] failed to cancel notification subscription", e, st);
    }
    _notificationSubscription = null;
    Future<void>? serverRequestCancellation;
    try {
      serverRequestCancellation = _serverRequestSubscription?.cancel();
    } on Object catch (e, st) {
      Log.w("[$id] failed to cancel server-request subscription", e, st);
    }
    _serverRequestSubscription = null;
    _promptWriteNotifications.clear();
    _promptWriteServerRequests.clear();
    _cancelledPromptWriteSessions.clear();
    final commandListener = _commandListener;
    _commandListener = null;
    final registry = _approvalRegistry;
    _approvalRegistry = null;
    final client = _client;
    _client = null;
    try {
      await notificationCancellation;
    } on Object catch (e, st) {
      Log.w("[$id] failed to cancel notification subscription", e, st);
    }
    try {
      await serverRequestCancellation;
    } on Object catch (e, st) {
      Log.w("[$id] failed to cancel server-request subscription", e, st);
    }
    try {
      await commandListener?.dispose();
    } on Object catch (e, st) {
      Log.w("[$id] failed to cancel command subscription", e, st);
    }
    try {
      await registry?.dispose();
    } on Object catch (e, st) {
      Log.w("[$id] failed to dispose approval registry", e, st);
    }
    try {
      await client?.dispose();
      if (deletedWorkLeft) Log.i("[$id] agent process ended after the deletion");
    } on Object catch (e, st) {
      Log.w("[$id] failed to dispose client", e, st);
    }
  }

  /// Enumerates every session the agent will report, by unioning:
  ///
  ///  - one *unfiltered* `session/list` (per the ACP spec `cwd` is only a
  ///    filter), so sessions living in directories the bridge never recorded
  ///    (e.g. created via the agent's own CLI) still surface — matching how
  ///    codex's global rollout index behaves; and
  ///  - a `session/list {cwd}` scan per directory — the bridge's
  ///    [knownDirectories] (stored project paths and worktree paths), the
  ///    launch directory, and every directory this run has attributed a
  ///    session to — because the cwd-filtered form is the shape verified
  ///    against live cursor-agent.
  ///
  /// When [unfilteredListCoverage] is complete, the unfiltered list was read
  /// to its last page and every row carried its `cwd`, the per-directory scans
  /// are skipped: a busy data directory has hundreds of known directories,
  /// each a round trip before the first session starts.
  ///
  /// Fail-soft: an agent that rejects the unfiltered form is remembered for
  /// this connection and not asked again; a failed per-directory scan is
  /// logged and skipped so one bad directory cannot empty the enumeration; an
  /// unreachable agent yields `[]` so the bridge still serves its stored
  /// project rows.
  @override
  Future<List<PluginSession>> listAllSessions({required Set<String> knownDirectories}) async {
    final AcpStdioClient client;
    try {
      client = await _connectedClient();
    } on PluginAuthenticationRequiredException {
      rethrow;
    } on Object catch (error) {
      Log.w("[$id] listAllSessions: agent unreachable; serving no sessions", error);
      return const [];
    }
    if (!(_initResult?.agentCapabilities.listSessions ?? false)) return const [];

    _hintedDirectories.addAll({
      for (final directory in knownDirectories)
        if (directory.trim().isNotEmpty) normalizeProjectDirectory(directory: directory),
    });
    final directories = <String>{
      launchDirectory,
      ..._hintedDirectories,
      ..._sessionDirectories.values,
    };

    final sessionsById = <String, PluginSession>{};
    // Session ids whose directory came only from the launch-directory fallback
    // (the unfiltered list returned them without a `cwd`). A later cwd-scoped
    // scan that returns the same session knows its real directory, so it must
    // replace the fallback attribution rather than be dropped by dedup.
    final fallbackAttributed = <String>{};
    var unfilteredListedAll = false;
    if (!_bareSessionListUnsupported) {
      try {
        final unfiltered = await _listSessionPages(client, cwd: null);
        unfilteredListedAll =
            unfiltered.exhausted &&
            switch (unfilteredListCoverage) {
              AcpUnfilteredListCoverage.complete => true,
              AcpUnfilteredListCoverage.partial => false,
            };
        for (final info in unfiltered.sessions) {
          if (info.sessionId.isEmpty) continue;
          sessionsById[info.sessionId] = _toPluginSession(
            info,
            fallbackDirectory: launchDirectory,
            fallbackIsAuthoritative: false,
          );
          final hasCwd = info.cwd?.trim().isNotEmpty ?? false;
          if (!hasCwd) fallbackAttributed.add(info.sessionId);
        }
      } on PluginAuthenticationRequiredException {
        rethrow;
      } on Object catch (error) {
        // Only a genuine "unsupported RPC" (method-not-found / invalid-params)
        // means this agent will never serve the unfiltered form — memoize that.
        // A transient failure (timeout, process-exit race, other agent error)
        // must NOT be memoized, or a one-off blip would permanently drop the
        // only path that finds sessions outside the bridge's hinted directories.
        if (error is AcpRpcException && (error.code == _rpcMethodNotFound || error.code == _rpcInvalidParams)) {
          _bareSessionListUnsupported = true;
          Log.d("[$id] unfiltered session/list unsupported (code ${error.code}); per-directory scans only");
        } else {
          Log.d("[$id] unfiltered session/list failed transiently; will retry next enumeration: $error");
        }
      }
    }
    if (unfilteredListedAll && fallbackAttributed.isEmpty) return sessionsById.values.toList(growable: false);
    for (final directory in directories) {
      try {
        for (final info in (await _listSessionPages(client, cwd: directory)).sessions) {
          if (info.sessionId.isEmpty) continue;
          // A cwd-scoped hit is authoritative for the session's directory, so
          // it fills a session not seen yet AND repairs one the unfiltered
          // pass could only attribute to the launch fallback.
          if (!sessionsById.containsKey(info.sessionId) || fallbackAttributed.remove(info.sessionId)) {
            sessionsById[info.sessionId] = _toPluginSession(
              info,
              fallbackDirectory: directory,
              fallbackIsAuthoritative: true,
            );
          }
        }
      } on PluginAuthenticationRequiredException {
        rethrow;
      } on Object catch (error, stack) {
        Log.w("[$id] session/list failed for $directory; skipping", error, stack);
      }
    }
    return sessionsById.values.toList(growable: false);
  }

  @override
  Future<List<PluginSession>> getSessions({required String projectId}) async {
    final AcpStdioClient client;
    try {
      client = await _connectedClient();
    } on PluginAuthenticationRequiredException {
      rethrow;
    } on Object catch (error) {
      Log.w("[$id] getSessions: agent unreachable; serving no sessions", error);
      return const [];
    }
    if (!(_initResult?.agentCapabilities.listSessions ?? false)) return const [];
    final target = normalizeProjectDirectory(directory: projectId);
    try {
      return [
        for (final info in (await _listSessionPages(client, cwd: target)).sessions)
          _toPluginSession(
            info,
            fallbackDirectory: target,
            fallbackIsAuthoritative: true,
          ),
      ];
    } on PluginAuthenticationRequiredException {
      rethrow;
    } on Object catch (error, stack) {
      Log.w("[$id] session/list failed for $target; serving no sessions", error, stack);
      return const [];
    }
  }

  /// Fetches the full `session/list` result for [cwd] (null = unfiltered),
  /// following `nextCursor` pagination. Bounded so an agent that never
  /// exhausts its cursor cannot spin the bridge forever. `exhausted` is true
  /// only when the last page was read: no later-page failure, no page bound.
  ///
  /// Only a **first-page** failure propagates: it is authoritative for whether
  /// the form is supported (so the caller can memoize `-32601`/`-32602`). A
  /// later-page failure means the form works but pagination hit a snag — the
  /// pages gathered so far are returned rather than discarding a proven-good
  /// first page (and the caller must not memoize a mid-pagination error as
  /// "unsupported").
  Future<({List<AcpSessionInfo> sessions, bool exhausted})> _listSessionPages(
    AcpStdioClient client, {
    required String? cwd,
  }) async {
    const maxPages = 50;
    final infos = <AcpSessionInfo>[];
    final api = AcpAgentApi(client: client);
    String? cursor;
    for (var page = 0; page < maxPages; page++) {
      final AcpSessionListResult result;
      try {
        result = await api.listSessionsPage(
          cwd: cwd,
          cursor: cursor,
          timeout: AcpAgentApi.defaultRequestTimeout,
        );
      } on PluginAuthenticationRequiredException {
        rethrow;
      } on Object catch (error, stack) {
        if (page == 0) rethrow;
        Log.w(
          "[$id] session/list page $page for ${cwd ?? "(all)"} failed; "
          "returning ${infos.length} gathered so far",
          error,
          stack,
        );
        return (sessions: infos, exhausted: false);
      }
      infos.addAll(result.sessions.where((info) => includeListedSession(info: info)));
      final next = result.nextCursor;
      if (next == null || next.isEmpty) return (sessions: infos, exhausted: true);
      cursor = next;
    }
    Log.w("[$id] session/list for ${cwd ?? "(all)"} stopped at $maxPages pages");
    return (sessions: infos, exhausted: false);
  }

  String? sessionParentId(AcpSessionInfo info) => null;

  /// Whether a `session/list` entry is a real session the bridge should list;
  /// a harness overrides this to drop entries it knows are not.
  bool includeListedSession({required AcpSessionInfo info}) => true;

  int? sessionCreatedAtMs(AcpSessionInfo info) => info.updatedAtMs;

  PluginSession _toPluginSession(
    AcpSessionInfo info, {
    required String fallbackDirectory,
    required bool fallbackIsAuthoritative,
  }) {
    // The session belongs to its own cwd, canonicalized so it matches the
    // project id the bridge derives from the same value. A missing OR blank cwd
    // falls back to the directory that was scanned — the same `trim().isNotEmpty`
    // guard the caller uses to flag fallback attribution, so the two stay
    // consistent (a bare `?? ` would let `""` through to the process cwd).
    final rawCwd = info.cwd;
    final hasCwd = rawCwd != null && rawCwd.trim().isNotEmpty;
    final directory = normalizeProjectDirectory(directory: hasCwd ? rawCwd : fallbackDirectory);
    final directoryIsAuthoritative = hasCwd || fallbackIsAuthoritative;
    final id = info.sessionId;
    // A cwd-scoped response is authoritative even when its item omits cwd. Only
    // the unfiltered launch fallback remains eligible for a stored bridge prime
    // to repair.
    if (id.isNotEmpty) {
      if (directoryIsAuthoritative) _sessionDirectories[id] = directory;
      eventMapper.setSessionProject(
        sessionId: id,
        directory: knownSessionDirectory(sessionId: id) ?? directory,
      );
      eventMapper.setSessionSnapshot(
        sessionId: id,
        title: info.title,
        createdMs: sessionCreatedAtMs(info) ?? info.updatedAtMs,
        updatedMs: info.updatedAtMs,
      );
    }
    final effectiveDirectory = id.isEmpty ? directory : knownSessionDirectory(sessionId: id) ?? directory;
    final ts = info.updatedAtMs;
    return PluginSession(
      id: id,
      projectID: effectiveDirectory,
      directory: effectiveDirectory,
      parentID: sessionParentId(info),
      title: info.title,
      time: ts == null ? null : PluginSessionTime(created: sessionCreatedAtMs(info) ?? ts, updated: ts, archived: null),
    );
  }

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) async =>
      // Served from the `available_commands_update` snapshot — ACP advertises
      // commands via that notification, not a request endpoint.
      _commandTracker.commands;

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
    _pendingCreations++;
    try {
      return await _createSession(
        directory: directory,
        parentSessionId: parentSessionId,
        parts: parts,
        userVisibleText: userVisibleText,
        variant: variant,
        agent: agent,
        model: model,
      );
    } finally {
      _pendingCreations--;
      if (_client != null) _syncWorkState();
    }
  }

  Future<PluginSession> _createSession({
    required String directory,
    required String? parentSessionId,
    required List<PluginPromptPart> parts,
    required String? userVisibleText,
    required PluginSessionVariant? variant,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    final client = await _connectedClient();
    // The session lives in its own cwd (for a dedicated session that is the
    // worktree path). Canonicalized so it matches the project id the bridge
    // derives from it; the bridge's stored row folds a worktree session back
    // under the project the user opened.
    final canonicalDirectory = normalizeProjectDirectory(directory: directory);
    await prepareSessionDirectory(directory: directory);
    final sesoriMcp = _sesoriMcpAccess;
    final launch = _harnessLaunch(minted: sesoriMcp?.mint(), sessionId: null);
    final session = await AcpAgentApi(client: client).newSession(
      cwd: directory,
      sesoriMcp: launch,
      meta: sessionActivationMeta(skills: sesoriMcp?.skillBundle),
      timeout: AcpAgentApi.defaultRequestTimeout,
    );
    if (sesoriMcp != null && launch != null) {
      sesoriMcp.bind(launch: launch, backendSessionId: session.sessionId);
      onSesoriLaunchBound(launch: launch, sessionId: session.sessionId);
      _sesoriMcpLaunches[session.sessionId] = launch;
    }
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    _sessionDirectories[session.sessionId] = canonicalDirectory;
    eventMapper.setSessionProject(sessionId: session.sessionId, directory: canonicalDirectory);
    // Seed the snapshot so a title event during the creation race (before the
    // bridge has a stored row to enrich from) still carries a sane time.
    eventMapper.setSessionSnapshot(
      sessionId: session.sessionId,
      title: null,
      createdMs: createdAt,
      updatedMs: createdAt,
    );
    // A session/new response is the authoritative source of the backend's
    // new-session default model/mode.
    captureSessionConfig(session, sessionId: session.sessionId, fromNewSession: true);
    try {
      await validateTurnSelection(
        operation: "createSession",
        sessionId: session.sessionId,
        model: model,
        variant: variant,
        agent: agent,
      );
    } on Object {
      // Nothing was accepted, so the session session/new just made is closed
      // and forgotten instead of being left behind beside the corrected retry.
      _residentSessions.add(session.sessionId);
      try {
        await deleteSession(session.sessionId);
      } on Object catch (error, stackTrace) {
        Log.w("[$id] failed to close session ${session.sessionId} after its selection was refused", error, stackTrace);
      }
      rethrow;
    }
    // session/new leaves the session resident in the agent process.
    _residentSessions.add(session.sessionId);
    _createdSessions.add(session.sessionId);
    _sessionStatuses[session.sessionId] = const PluginSessionStatus.idle();
    final created = PluginSession(
      id: session.sessionId,
      projectID: canonicalDirectory,
      directory: canonicalDirectory,
      parentID: parentSessionId,
      title: null,
      time: PluginSessionTime(created: createdAt, updated: createdAt, archived: null),
    );
    emitEvent(eventMapper.mapCreatedSession(session: created));
    final visibleParts = [
      if (userVisibleText != null && userVisibleText.trim().isNotEmpty) PluginPromptPart.text(text: userVisibleText),
      ...parts.whereType<PluginPromptPartFileData>(),
    ];
    final initialPromptEvents = eventMapper.mapInitialPrompt(
      sessionId: session.sessionId,
      parts: visibleParts,
      createdAtMs: createdAt,
    );
    if (initialPromptEvents.isNotEmpty) {
      _syntheticInitialPrompts[session.sessionId] = (
        id: AcpEventMapper.initialUserMessageId(session.sessionId),
        time: eventMapper.localUserMessageTime(createdAtMs: createdAt),
        texts: {
          for (final sent in [parts, visibleParts])
            sent.whereType<PluginPromptPartText>().map((part) => part.text).join(),
        },
      );
      initialPromptEvents.forEach(emitEvent);
    }
    if (parts.isEmpty) {
      // No first turn to carry the selection: apply it now so the session's
      // model/mode are in place for whichever turn comes first later.
      try {
        await applyTurnSelection(
          configRepository: AcpSessionConfigRepository(
            api: AcpAgentApi(client: await _connectedClient()),
          ),
          sessionId: session.sessionId,
          model: model,
          variant: variant,
          agent: agent,
        );
      } on Object catch (error, stack) {
        _pendingSelections[session.sessionId] = _TurnSelection(
          model: model,
          variant: variant,
          agent: agent,
        );
        Log.w(
          "[$id] initial selection for ${session.sessionId} failed; retrying before first turn",
          error,
          stack,
        );
        _eventBuffer.add(
          BridgeSseTuiToastShow(
            sessionID: session.sessionId,
            title: "Session options not applied",
            message: "The selected options will be retried before the first turn.",
            variant: "warning",
          ),
        );
      }
    } else {
      // A fresh session has an empty chain, so this dispatches immediately;
      // the selection is applied inside the turn like every other prompt.
      final blocks = _contentBlocks(joinAdjacentPromptTextParts(parts: parts));
      if (blocks.isNotEmpty) {
        _enqueueTurn(
          sessionId: session.sessionId,
          turn: _InitialAcpTurn(
            blocks: blocks,
            messageId: AcpEventMapper.initialUserMessageId(session.sessionId),
            model: model,
            variant: variant,
            agent: agent,
          ),
        );
      }
    }
    return created;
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
    final hold = _promptHolds.remove(promptId);
    // Acceptance gate: an unreachable agent fails the send itself; the turn
    // re-resolves the client at dispatch time (see [_runTurn]).
    await _connectedClient();
    await validateTurnSelection(
      operation: "sendPrompt",
      sessionId: sessionId,
      model: model,
      variant: variant,
      agent: agent,
    );
    _recordSessionActivity(sessionId);
    final text = parts
        .whereType<PluginPromptPartText>()
        .map((part) => part.text)
        .where((part) => part.trim().isNotEmpty)
        .join("\n\n")
        .trim();
    final joinedParts = joinAdjacentPromptTextParts(parts: parts);
    final blocks = _contentBlocks(joinedParts);
    if (blocks.isEmpty) return;
    final turn = _QueuedAcpTurn(
      blocks: blocks,
      messageId: AcpEventMapper.sentUserMessageId(promptId: promptId),
      model: model,
      variant: variant,
      agent: agent,
      queuedPrompt: _QueuedAcpPrompt(
        presentation: PluginQueuedPrompt(
          dispatchState: PluginQueuedPromptDispatchState.queued,
          id: promptId,
          text: text.isEmpty ? null : text,
          command: null,
          attachmentCount: parts.where((part) => part is! PluginPromptPartText).length,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
        visibleParts: List.unmodifiable(joinedParts),
        hold: hold,
      ),
    );
    final steeringClient = _steeringClientFor(sessionId: sessionId, followUp: turn);
    if (steeringClient == null) {
      switch (origin) {
        // The user's prompt is answered now: it stops the running turn and
        // goes out first.
        case PluginPromptOrigin.user:
          _enqueueTurn(sessionId: sessionId, turn: turn).unsettledPrompts[promptId] = turn.queuedPrompt;
          _cancelActiveTurnForQueuedInput(sessionId: sessionId);
        // Sesori's never stops the agent's work nor waits in this queue,
        // which a stop or a restart would empty: its sender sends it again at
        // the next idle.
        case PluginPromptOrigin.sesori when _isSessionWorking(sessionId: sessionId):
          throw const PluginPromptDeferredException(operation: "sendPrompt");
        // Accepted before it is dispatched: its reach says whether it went out.
        case PluginPromptOrigin.sesori:
          _enqueueTurn(sessionId: sessionId, turn: turn).unsettledPrompts[promptId] = turn.queuedPrompt;
      }
      return;
    }
    // The follow-up still joins the chain: a user's input the agent does not
    // admit then dispatches after the running turn, and accounting stays busy
    // throughout. Its link waits for the attempt before it may dispatch; the
    // link starts asynchronously, so assigning the attempt after enqueueing
    // is always seen. Slash commands are never steered: the agent runs them
    // only through `session/prompt`, so sendCommand keeps stop-and-send.
    final predecessor = _turnStates[sessionId]?.queue
        .where((entry) => entry.phase == _QueuedAcpPromptPhase.steering)
        .lastOrNull;
    final queuedPrompt = turn.queuedPrompt;
    queuedPrompt.phase = _QueuedAcpPromptPhase.steering;
    final state = _enqueueTurn(sessionId: sessionId, turn: turn);
    final attempt = queuedPrompt.steeringAttempt = _steerFollowUp(
      client: steeringClient,
      sessionId: sessionId,
      state: state,
      turn: turn,
      predecessor: predecessor,
      origin: origin,
    );
    switch (origin) {
      case PluginPromptOrigin.user:
        state.unsettledPrompts[promptId] = queuedPrompt;
      // Accepted only once it is in the running turn; anything else left
      // nothing behind (see [_settleUnsteeredFollowUp]).
      case PluginPromptOrigin.sesori:
        await attempt;
        if (queuedPrompt.phase != _QueuedAcpPromptPhase.steered) {
          throw const PluginPromptDeferredException(operation: "sendPrompt");
        }
    }
  }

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
    final hold = _promptHolds.remove(promptId);
    // A catalog cached before these were filtered can still offer them.
    if (_commandTracker.selectionCommands.contains(command)) {
      throw const PluginStaleOptionsException(operation: "sendCommand", message: "set through the session selection");
    }
    await _connectedClient();
    await validateTurnSelection(
      operation: "sendCommand",
      sessionId: sessionId,
      model: model,
      variant: variant,
      agent: agent,
    );
    _enqueueCommand(
      sessionId: sessionId,
      promptId: promptId,
      hold: hold,
      command: command,
      arguments: arguments,
      userVisibleArguments: userVisibleArguments,
      variant: variant,
      agent: agent,
      model: model,
    );
    _cancelActiveTurnForQueuedInput(sessionId: sessionId);
  }

  /// The native command this harness compacts a session with. [compactSession]
  /// sends it only while the live command list advertises it.
  String get compactionCommandName => "compact";

  /// Sends [compactionCommandName] as a command turn with the session's current
  /// selection, but only to a quiet session: unlike [sendCommand], it never
  /// cancels a running turn.
  @override
  Future<PluginCompactionResult> compactSession({
    required String? accountId,
    required String sessionId,
    required String promptId,
  }) async {
    final client = await _connectedClient();
    if (!_commandTracker.hasSnapshot && !_isSessionWorking(sessionId: sessionId)) {
      // A fresh agent process advertises its commands only once a session
      // loads, so load this one before reading them. Chained like a turn's
      // own load, so a turn sent meanwhile waits for it.
      final state = _turnStates.putIfAbsent(sessionId, _SessionTurnState.new);
      final load = state.tail.then((_) => _ensureResident(client: client, sessionId: sessionId, state: state));
      state.tail = load;
      await load;
    }
    final commands = await getCommands(projectId: directoryForSession(sessionId: sessionId));
    if (!commands.any((command) => command.name == compactionCommandName)) return PluginCompactionResult.unsupported;
    // Checked after the last await, so the enqueue below sees the same state.
    if (_isSessionWorking(sessionId: sessionId)) return PluginCompactionResult.sessionBusy;
    _enqueueCommand(
      sessionId: sessionId,
      promptId: promptId,
      hold: null,
      command: compactionCommandName,
      arguments: "",
      userVisibleArguments: null,
      variant: null,
      agent: null,
      model: null,
    );
    return PluginCompactionResult.accepted;
  }

  /// Whether [sessionId] runs or holds a turn, runs an autonomous turn, or
  /// waits for an answer.
  bool _isSessionWorking({required String sessionId}) =>
      _inFlightTurnSessions.contains(sessionId) ||
      hasPendingTurn(sessionId: sessionId) ||
      childSessionTracker.hasRootHold(sessionId: sessionId) ||
      (_approvalRegistry?.hasPendingInput(sessionId: sessionId) ?? false);

  void _enqueueCommand({
    required String sessionId,
    required String promptId,
    required PluginPromptHold? hold,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginSessionVariant? variant,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) {
    final backendCommand = commandForDispatch(command: command);
    final body = arguments.isEmpty ? "/$backendCommand" : "/$backendCommand $arguments";
    final visibleArguments = userVisibleArguments?.trim();
    final visibleBody = visibleArguments == null || visibleArguments.isEmpty
        ? "/$command"
        : "/$command $userVisibleArguments";
    _recordSessionActivity(sessionId);
    final blocks = _contentBlocks([PluginPromptPart.text(text: body)]);
    if (blocks.isEmpty) return;
    final queuedPrompt = _QueuedAcpPrompt(
      presentation: PluginQueuedPrompt(
        dispatchState: PluginQueuedPromptDispatchState.queued,
        id: promptId,
        text: visibleArguments == null || visibleArguments.isEmpty ? null : visibleArguments,
        command: command,
        attachmentCount: 0,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
      visibleParts: [PluginPromptPart.text(text: visibleBody)],
      hold: hold,
    );
    final state = _enqueueTurn(
      sessionId: sessionId,
      turn: _QueuedAcpTurn(
        blocks: blocks,
        messageId: AcpEventMapper.sentUserMessageId(promptId: promptId),
        model: model,
        variant: variant,
        agent: agent,
        queuedPrompt: queuedPrompt,
      ),
    );
    // Nobody asks for one the bridge doesn't keep.
    if (hold != null) state.unsettledPrompts[promptId] = queuedPrompt;
  }

  /// One agent process serves every session, so this lets go of the idle
  /// [sessionId]'s Sesori launch rather than of a process: the session stays
  /// resident, and is loaded again now with a freshly minted launch, so the
  /// agent reconnects the changed server and lists Sesori's tools afresh. The
  /// fresh token matters: on a load whose server config, header included, is
  /// unchanged, Oh My Pi reuses the tool list it keeps on disk and Grok keeps
  /// the old server. The load is chained on the session's turns like
  /// [compactSession]'s, so no turn or live-process history read overlaps it,
  /// and it is done before this answers, so the takeover notice that follows
  /// runs on the new tools. A load that fails for now answers
  /// [PluginSessionRelease.kept], so the notice waits and tries again.
  ///
  /// Keeps a session with a turn running or queued, an autonomous turn, a
  /// question waiting for an answer, or a sub-agent still working. Holds
  /// nothing on a harness that takes no Sesori server, for a session with
  /// neither residency nor launch, or for one the agent can neither load nor
  /// resume, or refuses to load.
  @override
  Future<PluginSessionRelease> releaseSession({required String sessionId}) async {
    if (_sesoriMcpAccess == null) return PluginSessionRelease.notHeld;
    if (_isSessionWorking(sessionId: sessionId) || childSessionTracker.hasActiveWorkForRoot(sessionId: sessionId)) {
      return PluginSessionRelease.kept;
    }
    bool holdsNothing() => !_residentSessions.contains(sessionId) && !_sesoriMcpLaunches.containsKey(sessionId);
    if (_residentSessions.contains(sessionId)) {
      final capabilities = _initResult?.agentCapabilities;
      if (capabilities == null || !(capabilities.loadSession || capabilities.resumeSession)) {
        return PluginSessionRelease.notHeld;
      }
    } else if (holdsNothing()) {
      return PluginSessionRelease.notHeld;
    }
    final AcpStdioClient client;
    try {
      client = await _connectedClient();
    } on Object catch (error, stack) {
      Log.w("[$id] could not reach the agent to reload $sessionId with Sesori's tools", error, stack);
      return PluginSessionRelease.kept;
    }
    // A prompt sent while the agent connected would put the reload behind its
    // whole turn, and a session deleted meanwhile holds nothing; checked
    // after the last await, so the chaining below sees the same state.
    if (holdsNothing()) return PluginSessionRelease.notHeld;
    if (_isSessionWorking(sessionId: sessionId) || childSessionTracker.hasActiveWorkForRoot(sessionId: sessionId)) {
      return PluginSessionRelease.kept;
    }
    _sesoriReloads.putIfAbsent(sessionId, () => _mintLaunch(sessionId: sessionId));
    final state = _turnStates.putIfAbsent(sessionId, _SessionTurnState.new);
    final reload = state.tail.then((_) => _ensureResident(client: client, sessionId: sessionId, state: state));
    state.tail = reload.then<void>((_) {}, onError: (Object _) {});
    final String? failure;
    try {
      failure = await reload.timeout(releaseReloadWait);
    } on TimeoutException {
      Log.w("[$id] the reload of $sessionId with Sesori's tools is still running; keeping it for now");
      return PluginSessionRelease.kept;
    }
    if (!identical(_turnStates[sessionId], state)) return PluginSessionRelease.notHeld;
    if (failure == null) return PluginSessionRelease.released;
    // A load the agent refused for good cleared the mark; one that failed for
    // now left it for the next attempt.
    return _sesoriReloads.containsKey(sessionId) ? PluginSessionRelease.kept : PluginSessionRelease.notHeld;
  }

  @override
  Future<List<PluginQueuedPrompt>> getQueuedPrompts({required String sessionId}) async {
    final state = _turnStates[sessionId];
    if (state == null) return const [];
    return List.unmodifiable(state.queue.map((entry) => entry.presentation));
  }

  @override
  bool takePromptHold({required String promptId, required PluginPromptHold hold}) {
    _promptHolds[promptId] = hold;
    return true;
  }

  /// For a prompt [sendPrompt] or [sendCommand] queued:
  /// [PluginSesoriPromptReach.read] once the agent got it or the user cancelled
  /// it, [PluginSesoriPromptReach.failed] once its turn failed or the plugin
  /// closed before that, [PluginSesoriPromptReach.dropped] once a stop or
  /// delete ended it first, and [PluginSesoriPromptReach.uncertain] once either
  /// happened while the agent was being given it. Asked once, right after the
  /// send. Null for a Sesori prompt the running turn took in by steering, which
  /// the agent read.
  @override
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      _turnStates[sessionId]?.unsettledPrompts.remove(promptId)?.reachesAgent.future;

  @override
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) async {
    final state = _turnStates[sessionId];
    if (state == null) return false;
    final index = state.queue.indexWhere((entry) => entry.presentation.id == promptId);
    if (index == -1) return false;
    final entry = state.queue[index];
    if (entry.phase != _QueuedAcpPromptPhase.queued) return false;
    state.queue.removeAt(index);
    entry.phase = _QueuedAcpPromptPhase.cancelled;
    // The user's cancel ends it, so its sender does not send it again.
    entry.settleReach(reach: PluginSesoriPromptReach.read);
    _emitQueueUpdate(sessionId: sessionId, state: state);
    return true;
  }

  /// The live client to steer [followUp] into [sessionId]'s running prompt
  /// turn with, or null when the follow-up must use stop-and-send: the harness
  /// cannot steer, no prompt turn is in flight (an autonomous turn has no
  /// prompt to join), an earlier input still waits to dispatch (steering would
  /// overtake it), or the follow-up changes the running turn's selection.
  AcpStdioClient? _steeringClientFor({required String sessionId, required _QueuedAcpTurn followUp}) {
    final client = _client;
    final state = _turnStates[sessionId];
    final active = state?.activeSelection;
    if (client == null || state == null || active == null || !supportsActiveTurnSteering) return null;
    if (state.queue.any((entry) => entry.phase == _QueuedAcpPromptPhase.queued)) return null;
    final keepsSelection =
        (followUp.model == null || followUp.model == active.model) &&
        (followUp.variant == null || followUp.variant == active.variant) &&
        (followUp.agent == null || followUp.agent == active.agent);
    return keepsSelection ? client : null;
  }

  /// Hands a busy-session follow-up to the harness's native steering. An
  /// admitted input is published as sent; one the agent does not admit, or a
  /// failed request, is settled by [_settleUnsteeredFollowUp]. A follow-up
  /// behind an unresolved [predecessor] attempt waits for it and steers only
  /// after the predecessor was steered, so it can never overtake it. An abort
  /// during the attempt discards the follow-up, as it does a prompt whose
  /// frame is still writing.
  Future<void> _steerFollowUp({
    required AcpStdioClient client,
    required String sessionId,
    required _SessionTurnState state,
    required _QueuedAcpTurn turn,
    required _QueuedAcpPrompt? predecessor,
    required PluginPromptOrigin origin,
  }) async {
    final queuedPrompt = turn.queuedPrompt;
    final generation = state.generation;
    bool aborted() => state.generation != generation || queuedPrompt.phase == _QueuedAcpPromptPhase.cancelled;
    if (predecessor != null) {
      final predecessorAttempt = predecessor.steeringAttempt;
      if (predecessorAttempt != null) await predecessorAttempt;
      if (aborted()) return _discardAbortedFollowUp(sessionId: sessionId, state: state, queuedPrompt: queuedPrompt);
      switch (predecessor.phase) {
        case _QueuedAcpPromptPhase.steered:
          break;
        // A dropped Sesori prompt stopped nothing, so the user's own still
        // has to.
        case _QueuedAcpPromptPhase.cancelled:
          return _settleUnsteeredFollowUp(
            sessionId: sessionId,
            state: state,
            queuedPrompt: queuedPrompt,
            origin: origin,
            stopTurn: true,
          );
        // Queued behind the turn, after stopping it if it was the user's.
        case _QueuedAcpPromptPhase.queued || _QueuedAcpPromptPhase.steering || _QueuedAcpPromptPhase.writing:
          return _settleUnsteeredFollowUp(
            sessionId: sessionId,
            state: state,
            queuedPrompt: queuedPrompt,
            origin: origin,
            stopTurn: false,
          );
      }
    }
    final mayHandOver = await queuedPrompt.mayHandOver();
    if (!mayHandOver || aborted()) {
      return _discardAbortedFollowUp(sessionId: sessionId, state: state, queuedPrompt: queuedPrompt);
    }
    final AcpSteeringOutcome outcome;
    try {
      outcome = await steerActiveTurn(client: client, sessionId: sessionId, prompt: turn.blocks);
    } on Object catch (error, stack) {
      // Anything but the agent's own error reply, such as a timeout or an
      // ended process, leaves open whether it took the follow-up.
      if (error case AcpRpcException(method: AcpRpcException.responseMethod)) {
        await queuedPrompt.hold?.takeBack();
      } else if (queuedPrompt.hold != null) {
        // Sent again after the turn, the agent could get it twice.
        Log.w("[$id] can't tell whether $sessionId took a follow-up", error, stack);
        queuedPrompt.settleReach(reach: PluginSesoriPromptReach.uncertain);
        return _discardFollowUp(sessionId: sessionId, state: state, queuedPrompt: queuedPrompt);
      }
      if (aborted()) return _discardAbortedFollowUp(sessionId: sessionId, state: state, queuedPrompt: queuedPrompt);
      Log.w("[$id] steering a follow-up into $sessionId failed", error, stack);
      return _settleUnsteeredFollowUp(
        sessionId: sessionId,
        state: state,
        queuedPrompt: queuedPrompt,
        origin: origin,
        stopTurn: true,
      );
    }
    if (outcome == AcpSteeringOutcome.notAdmitted) await queuedPrompt.hold?.takeBack();
    if (aborted()) {
      if (outcome == AcpSteeringOutcome.injected && queuedPrompt.hold != null) {
        queuedPrompt.settleReach(reach: PluginSesoriPromptReach.uncertain);
      }
      return _discardAbortedFollowUp(sessionId: sessionId, state: state, queuedPrompt: queuedPrompt);
    }
    switch (outcome) {
      case AcpSteeringOutcome.injected:
        queuedPrompt.phase = _QueuedAcpPromptPhase.steered;
        if (identical(_turnStates[sessionId], state)) {
          eventMapper.closeAssistantMessageAtUserBoundary(sessionId: sessionId).forEach(_eventBuffer.add);
          _publishSentPrompt(sessionId: sessionId, state: state, turn: turn);
        }
      case AcpSteeringOutcome.notAdmitted:
        Log.d("[$id] follow-up for $sessionId was not admitted into a running turn");
        _settleUnsteeredFollowUp(
          sessionId: sessionId,
          state: state,
          queuedPrompt: queuedPrompt,
          origin: origin,
          stopTurn: false,
        );
    }
  }

  void _discardAbortedFollowUp({
    required String sessionId,
    required _SessionTurnState state,
    required _QueuedAcpPrompt queuedPrompt,
  }) {
    Log.d("[$id] discarding a follow-up for $sessionId whose steering attempt an abort overtook");
    _discardFollowUp(sessionId: sessionId, state: state, queuedPrompt: queuedPrompt);
  }

  void _discardFollowUp({
    required String sessionId,
    required _SessionTurnState state,
    required _QueuedAcpPrompt queuedPrompt,
  }) {
    queuedPrompt.phase = _QueuedAcpPromptPhase.cancelled;
    if (state.queue.remove(queuedPrompt) && identical(_turnStates[sessionId], state)) {
      _emitQueueUpdate(sessionId: sessionId, state: state);
    }
  }

  /// A follow-up steering did not take. The user's goes back to the queue and
  /// dispatches after the running turn, which [stopTurn] stops first so it is
  /// answered now. Sesori's is dropped without stopping anything: its
  /// [sendPrompt] defers it, and its sender sends it again at the next idle.
  void _settleUnsteeredFollowUp({
    required String sessionId,
    required _SessionTurnState state,
    required _QueuedAcpPrompt queuedPrompt,
    required PluginPromptOrigin origin,
    required bool stopTurn,
  }) {
    final current = identical(_turnStates[sessionId], state);
    switch (origin) {
      case PluginPromptOrigin.user:
        queuedPrompt.phase = _QueuedAcpPromptPhase.queued;
        if (current) _emitQueueUpdate(sessionId: sessionId, state: state);
        if (current && stopTurn) _cancelActiveTurnForQueuedInput(sessionId: sessionId);
      case PluginPromptOrigin.sesori:
        queuedPrompt.phase = _QueuedAcpPromptPhase.cancelled;
        if (state.queue.remove(queuedPrompt) && current) _emitQueueUpdate(sessionId: sessionId, state: state);
    }
  }

  /// Busy-session follow-ups must reach the agent immediately. Without native
  /// steering (see [supportsActiveTurnSteering]), the new input stays queued,
  /// the active turn gets the standard ACP cancel, and the queue dispatches
  /// once it settles.
  void _cancelActiveTurnForQueuedInput({required String sessionId}) {
    final hasPromptTurn = _inFlightTurnSessions.contains(sessionId);
    final hasAutonomousTurn = childSessionTracker.hasRootHold(sessionId: sessionId);
    if (!hasPromptTurn && !hasAutonomousTurn) return;
    PluginStopSource.queuedPrompt.logAttempt(pluginId: id, sessionId: sessionId);
    if (hasPromptTurn && _isPromptFrameWriting(sessionId: sessionId)) {
      _cancelledPromptWriteSessions.add(sessionId);
    }
    _client?.notify(
      method: AcpMethods.sessionCancel,
      params: {"sessionId": sessionId},
    );
    _approvalRegistry?.cancelForSession(sessionId: sessionId);
  }

  void _recordSessionActivity(String sessionId) {
    _eventBuffer.add(
      eventMapper.mapSessionActivity(
        sessionId: sessionId,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  /// The directory a session should be loaded/operated in — its own canonical
  /// directory when known, else the launch directory.
  @override
  void primeSessionDirectory({required String sessionId, required String directory}) {
    if (sessionId.isEmpty || directory.trim().isEmpty) return;
    final canonical = normalizeProjectDirectory(directory: directory);
    // Remember the directory for internal warm-up scans regardless — the hint
    // set widens future enumerations even when this session is already known.
    _hintedDirectories.add(canonical);
    // A hint, not an override: a directory learned from the agent itself
    // (enumeration hit, session/new) stays authoritative.
    if (_sessionDirectories.containsKey(sessionId)) return;
    _sessionDirectories[sessionId] = canonical;
    eventMapper.setSessionProject(sessionId: sessionId, directory: canonical);
  }

  /// Ensures [sessionId] is resident in the agent process before a turn. A
  /// session created/resumed this run is already resident; one from a prior
  /// bridge run is re-loaded via `session/load` (its history replay suppressed
  /// so it does not re-stream into the live conversation). Called only from
  /// inside a session's serialized turn, so per-session loads never overlap —
  /// each load owns its whole suppression window. Never throws for load
  /// failures — the turn proceeds and surfaces any error itself, except that
  /// an [unrestorableSessionMessage] is returned for the turn to fail with.
  ///
  /// A turn sent while a [releaseSession] reload is still owed fails too when
  /// that reload fails, rather than run on the agent's old tool list; a
  /// transient failure loads again next turn.
  ///
  /// [state] is the turn state this load is chained on: a session deleted
  /// since then is not loaded at all.
  Future<String?> _ensureResident({
    required AcpStdioClient client,
    required String sessionId,
    required _SessionTurnState state,
  }) async {
    if (!identical(_turnStates[sessionId], state)) return null;
    final refreshing = _sesoriReloads.containsKey(sessionId);
    if (_residentSessions.contains(sessionId) && !refreshing) return null;
    final message = await _loadResident(client: client, sessionId: sessionId, state: state);
    if (message != null || !refreshing || !_sesoriReloads.containsKey(sessionId)) return message;
    return _sesoriReloadFailedMessage;
  }

  /// [_ensureResident] for a turn. A session the live process still holds
  /// runs the turn on its old tools when the reload [releaseSession] owed it
  /// fails: the turn may be the takeover notice the bridge sends anyway once
  /// it stops waiting, and failing it would lose the notice. A later release
  /// tries again.
  Future<String?> _ensureResidentForTurn({
    required AcpStdioClient client,
    required String sessionId,
    required _SessionTurnState state,
  }) async {
    final refreshing = _sesoriReloads.containsKey(sessionId);
    final message = await _ensureResident(client: client, sessionId: sessionId, state: state);
    if (message == null || !refreshing || !_residentSessions.contains(sessionId)) return message;
    Log.w("[$id] running a turn of $sessionId on the tools it had: its reload with Sesori's tools failed");
    _sesoriReloads.remove(sessionId);
    return null;
  }

  static const String _sesoriReloadFailedMessage =
      "The agent could not reload this session with Sesori's tools, so the message was not sent. Send it again.";

  /// Performs the resume `session/load` for [_ensureResident]. Marks the
  /// session resident only on success — or on a *permanently unsupported*
  /// load (the no-reload-loop guarantee) — so a transiently failed load
  /// (timeout, RPC hiccup) is retried on the next turn instead of leaving the
  /// conversation unrecoverable until the agent respawns.
  Future<String?> _loadResident({
    required AcpStdioClient client,
    required String sessionId,
    required _SessionTurnState state,
  }) async {
    // An agent that cannot reload a session cannot refresh its tools either:
    // fail the turn [releaseSession] reloads for once, then carry on.
    final refreshing = _sesoriReloads.containsKey(sessionId);
    final loadSupported = _initResult?.agentCapabilities.loadSession ?? false;
    final resumeSupported = _initResult?.agentCapabilities.resumeSession ?? false;
    if (!loadSupported && !resumeSupported) {
      // No way to re-activate a prior-run session — memoize residency so
      // turns proceed without re-checking.
      _markResident(sessionId: sessionId);
      return refreshing ? _sesoriReloadFailedMessage : null;
    }
    // A prior-run session may not have been enumerated yet this run (e.g. a
    // prompt issued straight from a push notification), so its directory is
    // unknown and the load below would run in the launch directory instead of
    // the session's own cwd. Enumerating warms [_sessionDirectories] as a side
    // effect — the scan covers the unfiltered list plus every bridge-hinted
    // directory seen this run ([_hintedDirectories]); fail-soft, so at worst
    // the prior fallback behaviour remains.
    if (knownSessionDirectory(sessionId: sessionId) == null) {
      await listAllSessions(knownDirectories: const {});
      if (!identical(_turnStates[sessionId], state)) return null;
    }
    if (resumeSupported && (!loadSupported || residencyPreference == AcpResidencyPreference.resumeFirst)) {
      // Preferred/only available resume re-activates the session with NO
      // history replay, so no suppression window is needed.
      return await _resumeResident(client: client, sessionId: sessionId, state: state);
    }
    _suppressedSessions.add(sessionId);
    _suppressedReplayCounts.remove(sessionId);
    try {
      final result = await _loadOnLiveProcess(client: client, sessionId: sessionId, refreshing: refreshing);
      // Keep suppressing until the (post-response) replay stream goes quiet.
      await _drainReplay(() => _suppressedReplayCounts[sessionId] ?? 0);
      if (await _deletedDuringLoad(client: client, sessionId: sessionId, state: state)) return null;
      // A resume load: capture the catalog + this session's own model, but do
      // not let it redefine the new-session default. Only now, so a deleted
      // session's selection never lands back in a cache.
      captureSessionConfig(result, sessionId: sessionId, fromNewSession: false);
      _markResident(sessionId: sessionId);
    } on AcpRpcException catch (error, stack) {
      if (error.code == _rpcMethodNotFound || error.code == _rpcInvalidParams) {
        // The agent advertised loadSession but rejects the RPC/shape — a retry
        // cannot succeed, so memoize residency to avoid a load loop and let
        // the prompt surface any real error itself.
        Log.w("[$id] session/load unsupported (code ${error.code}); proceeding without resume-load", error, stack);
        if (await _deletedDuringLoad(client: client, sessionId: sessionId, state: state)) return null;
        _markResident(sessionId: sessionId);
        if (refreshing) return _sesoriReloadFailedMessage;
      } else {
        // Transient agent error: stay non-resident so the next turn retries
        // the load instead of prompting a session the agent never loaded.
        Log.w("[$id] resume-load of $sessionId failed; will retry on next turn", error, stack);
        return unrestorableSessionMessage(error: error);
      }
    } on Object catch (error, stack) {
      // Timeout / process blip: same retry-on-next-turn policy as above.
      Log.w("[$id] resume-load of $sessionId failed; will retry on next turn", error, stack);
    } finally {
      _suppressedSessions.remove(sessionId);
      _suppressedReplayCounts.remove(sessionId);
    }
    return null;
  }

  /// The `session/load` of [_loadResident]. When [refreshing] a session the
  /// live process still holds, an agent that refuses to load it again because
  /// it is already loaded (GitHub Copilot, -32602) gets it closed and loaded
  /// once more, with the same fresh launch; any other failure is left to the
  /// caller. Once closed, the session is no longer resident until a load
  /// succeeds. The refusal is handled whether or not the session still counts
  /// as resident here: after a close that timed out, the agent may hold it
  /// still. It runs chained on the session's turns (a turn's own load, or
  /// [releaseSession]'s), so no prompt is in flight for a Stop to reach, and a
  /// live-process history read, chained the same way, waits for it; other
  /// agents read history on the short-lived history process.
  Future<AcpNewSessionResult> _loadOnLiveProcess({
    required AcpStdioClient client,
    required String sessionId,
    required bool refreshing,
  }) async {
    final api = AcpAgentApi(client: client);
    final launch = _sesoriMcpLaunchFor(sessionId: sessionId);
    final directory = directoryForSession(sessionId: sessionId);
    await prepareSessionDirectory(directory: directory);
    Future<AcpNewSessionResult> load() => api.loadSession(
      sessionId: sessionId,
      cwd: directory,
      sesoriMcp: launch,
      meta: sessionActivationMeta(skills: _sesoriMcpAccess?.skillBundle),
      timeout: const Duration(minutes: 2),
    );
    final canClose = _initResult?.agentCapabilities.closeSession ?? false;
    if (!refreshing || !canClose) return await load();
    try {
      return await load();
    } on AcpRpcException catch (error, stack) {
      if (error.code != _rpcInvalidParams || !error.message.toLowerCase().contains(_alreadyLoadedRefusal)) rethrow;
      Log.w("[$id] reload of held session $sessionId refused; closing it and loading again", error, stack);
    }
    // Failures from here on are never a load the agent refuses for good, so
    // they leave the session to load again rather than marked resident. A
    // close that times out may still have closed it, so it stops counting as
    // resident before the close: the next load then finds it either way.
    _residentSessions.remove(sessionId);
    try {
      await api.closeSession(sessionId: sessionId, timeout: AcpAgentApi.defaultRequestTimeout);
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(_ReloadAfterCloseException(cause: error), stack);
    }
    try {
      return await load();
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(_ReloadAfterCloseException(cause: error), stack);
    }
  }

  /// Re-activates [sessionId] via `session/resume` for an agent that
  /// advertises `sessionCapabilities.resume` but not `loadSession`. Without
  /// this, the session would be marked resident with no RPC at all and the
  /// next `session/prompt` after a bridge restart would hit a session the
  /// fresh agent process never loaded. Same residency policy as the load
  /// path: resident on success or on a permanently unsupported RPC; transient
  /// failures retry on the next turn.
  Future<String?> _resumeResident({
    required AcpStdioClient client,
    required String sessionId,
    required _SessionTurnState state,
  }) async {
    final refreshing = _sesoriReloads.containsKey(sessionId);
    try {
      final directory = directoryForSession(sessionId: sessionId);
      await prepareSessionDirectory(directory: directory);
      final result = await AcpAgentApi(client: client).resumeSession(
        sessionId: sessionId,
        cwd: directory,
        sesoriMcp: _sesoriMcpLaunchFor(sessionId: sessionId),
        meta: sessionActivationMeta(skills: _sesoriMcpAccess?.skillBundle),
        timeout: const Duration(minutes: 2),
      );
      // The resume result carries the modes/configOptions catalog (and this
      // session's current selection) — capture it, but never as the
      // new-session default, and only for a session not deleted meanwhile.
      if (await _deletedDuringLoad(client: client, sessionId: sessionId, state: state)) return null;
      captureSessionConfig(result, sessionId: sessionId, fromNewSession: false);
      _markResident(sessionId: sessionId);
    } on AcpRpcException catch (error, stack) {
      if (error.code == _rpcMethodNotFound || error.code == _rpcInvalidParams) {
        Log.w("[$id] session/resume unsupported (code ${error.code}); proceeding without resume", error, stack);
        if (await _deletedDuringLoad(client: client, sessionId: sessionId, state: state)) return null;
        _markResident(sessionId: sessionId);
        if (refreshing) return _sesoriReloadFailedMessage;
      } else {
        Log.w("[$id] session/resume of $sessionId failed; will retry on next turn", error, stack);
        return unrestorableSessionMessage(error: error);
      }
    } on Object catch (error, stack) {
      Log.w("[$id] session/resume of $sessionId failed; will retry on next turn", error, stack);
    }
    return null;
  }

  /// Whether [sessionId] was deleted while a load or resume chained on
  /// [state] ran: [deleteSession] drops the turn state and, finding the
  /// session not yet resident again, may not close it, so this closes it on
  /// the agent instead of marking it resident.
  Future<bool> _deletedDuringLoad({
    required AcpStdioClient client,
    required String sessionId,
    required _SessionTurnState state,
  }) async {
    if (identical(_turnStates[sessionId], state)) return false;
    if (_initResult?.agentCapabilities.closeSession ?? false) {
      try {
        await AcpAgentApi(client: client)
            .closeSession(sessionId: sessionId, timeout: AcpAgentApi.defaultRequestTimeout);
      } on Object catch (error, stack) {
        Log.w("[$id] could not close $sessionId, deleted while it loaded", error, stack);
      }
    }
    return true;
  }

  /// Marks [sessionId] resident after a load or resume, which also carried
  /// any fresh launch [releaseSession] asked for.
  void _markResident({required String sessionId}) {
    _residentSessions.add(sessionId);
    _sesoriReloads.remove(sessionId);
  }

  /// The Sesori MCP launch [sessionId] is activated with on the live process:
  /// the one it already has, or a launch minted and bound now. Null when this
  /// harness takes no Sesori server or the user turned agent tools off.
  SesoriMcpLaunch? _sesoriMcpLaunchFor({required String sessionId}) {
    if (!offersSesoriServer) {
      _sesoriMcpLaunches.remove(sessionId);
      return null;
    }
    final SesoriMcpLaunch? launch;
    if (_sesoriReloads.containsKey(sessionId)) {
      // A retried reload hands the same launch over again.
      launch = _sesoriReloads[sessionId];
      if (launch != null) _sesoriMcp?.resetConnection(launch: launch);
    } else if (_sesoriMcpLaunches[sessionId] case final existing?) {
      // The harness loads the server anew, and may fail to: wait for it to
      // connect again before trusting its tools.
      _sesoriMcp?.resetConnection(launch: existing);
      return existing;
    } else {
      launch = _mintLaunch(sessionId: sessionId);
    }
    if (launch == null) {
      _sesoriMcpLaunches.remove(sessionId);
      return null;
    }
    return _sesoriMcpLaunches[sessionId] = launch;
  }

  /// A launch minted and bound to [sessionId] now, or null when this harness
  /// takes no Sesori server or the user turned agent tools off.
  SesoriMcpLaunch? _mintLaunch({required String sessionId}) {
    final sesoriMcp = _sesoriMcpAccess;
    final launch = _harnessLaunch(minted: sesoriMcp?.mint(), sessionId: sessionId);
    if (sesoriMcp == null || launch == null) return null;
    sesoriMcp.bind(launch: launch, backendSessionId: sessionId);
    onSesoriLaunchBound(launch: launch, sessionId: sessionId);
    return launch;
  }

  SesoriMcpLaunch? _harnessLaunch({required SesoriMcpLaunch? minted, required String? sessionId}) =>
      minted == null ? null : harnessSesoriLaunch(launch: minted, sessionId: sessionId);

  /// The launch handed to the harness for a freshly minted [launch]; the base
  /// hands it over as is. A harness whose permission request names the server
  /// only in text overrides this to give each session a server name of its
  /// own, which no server the user or a repository configured can share.
  /// [sessionId] is null for a session not created yet. Keep the token.
  SesoriMcpLaunch harnessSesoriLaunch({required SesoriMcpLaunch launch, required String? sessionId}) => launch;

  /// Called once [launch], as [harnessSesoriLaunch] answered it, belongs to
  /// [sessionId], so a harness can keep the server name for the next launch.
  void onSesoriLaunchBound({required SesoriMcpLaunch launch, required String sessionId}) {}

  /// Whether a session activated now may get Sesori's server, including the
  /// launch it already holds; the base always may. A harness whose
  /// eligibility can change while the bridge runs, such as one whose older
  /// releases reject `mcpServers` and whose process can be replaced by one,
  /// overrides this: a session created or loaded after it changed gets no
  /// server instead of its cached launch, and a release holds nothing.
  bool get offersSesoriServer => true;

  /// Queues a prompt turn on [sessionId]'s serialization chain. Accepted
  /// existing-session prompts stay in [getQueuedPrompts] until their ACP frame
  /// is written; an initial create turn has no separate queue presentation.
  /// Returns the session's turn state the link was queued on.
  _SessionTurnState _enqueueTurn({
    required String sessionId,
    required _AcpTurn turn,
  }) {
    final state = _turnStates.putIfAbsent(sessionId, _SessionTurnState.new);
    if (turn case _QueuedAcpTurn(:final queuedPrompt)) {
      state.queue.add(queuedPrompt);
      // The queue goes out ahead of busy, so a client never shows the session
      // working before the prompt that started it.
      _emitQueueUpdate(sessionId: sessionId, state: state);
    }
    _countPendingTurn(sessionId: sessionId, state: state);
    final expectedGeneration = state.generation;
    // Each link isolates its own failure (_runTurn never throws), so one
    // failed turn cannot poison the chain for the turns queued behind it.
    state.tail = state.tail.then(
      (_) => _runTurn(
        sessionId: sessionId,
        state: state,
        expectedGeneration: expectedGeneration,
        turn: turn,
      ),
    );
    return state;
  }

  void _countPendingTurn({required String sessionId, required _SessionTurnState state}) {
    state.pending++;
    if (state.pending == 1) {
      _workState.set(PluginWorkState.busy);
      _sessionStatuses[sessionId] = const PluginSessionStatus.busy();
      _eventBuffer.add(
        BridgeSseSessionStatus(
          sessionID: sessionId,
          status: const PluginSessionStatus.busy(),
        ),
      );
      _eventBuffer.add(const BridgeSseProjectUpdated());
    }
  }

  /// Puts a turn this process does not run on [sessionId]'s chain until [ended]
  /// completes: the session is busy and later prompts wait behind it.
  void _followTurnOutsideProcess({required String sessionId, required Future<void> ended}) {
    final state = _turnStates.putIfAbsent(sessionId, _SessionTurnState.new);
    // Followed since an earlier process of this run, or a turn of this one.
    if (state.pending > 0) return;
    _countPendingTurn(sessionId: sessionId, state: state);
    state.runsOutsideProcess = true;
    state.tail = state.tail.then((_) async {
      await ended;
      // A stop under way decides first whether the prompts behind still go out.
      await state.outsideStop;
      state.runsOutsideProcess = false;
      if (_disposed) return;
      _finishTurn(sessionId: sessionId, state: state, turn: null, failed: false, refused: false);
    });
  }

  Future<bool> _waitForAutonomousTurn({
    required String sessionId,
    required _SessionTurnState state,
    required int expectedGeneration,
    required _AcpTurn turn,
  }) async {
    while (!_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn) &&
        childSessionTracker.hasRootHold(sessionId: sessionId)) {
      await childSessionTracker.waitForRootHoldChange(sessionId: sessionId);
    }
    return _turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn);
  }

  /// Runs one serialized turn: resolves the live client, makes the session
  /// resident, applies the turn's model/mode selection, dispatches
  /// `session/prompt`, and settles the queue accounting. All of it runs here —
  /// inside the chain — so a turn queued behind an in-flight prompt survives
  /// an agent respawn (the client captured at enqueue time may have exited;
  /// re-resolving spawns a replacement and the dispatch-time resume-load makes
  /// the session resident in it), a queued turn retries a transiently failed
  /// resume-load itself, and a selection applied at enqueue time can't flip a
  /// process-global selection (Cursor's) under the previous, still-running
  /// turn. The abort generation is re-checked after every await: an abort
  /// landing mid-connect/mid-load/mid-selection must still drop the
  /// not-yet-dispatched turn instead of starting a fresh agent run right
  /// after the cancel.
  Future<void> _runTurn({
    required String sessionId,
    required _SessionTurnState state,
    required int expectedGeneration,
    required _AcpTurn turn,
  }) async {
    if (turn case _QueuedAcpTurn(:final queuedPrompt)) {
      final steeringAttempt = queuedPrompt.steeringAttempt;
      if (steeringAttempt != null) await steeringAttempt;
      if (queuedPrompt.phase == _QueuedAcpPromptPhase.steered) {
        queuedPrompt.settleReach(reach: PluginSesoriPromptReach.read);
        // Delivered inside the turn ahead of it; only the accounting remains.
        _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
        return;
      }
    }
    // Aborted turns were never dispatched, so no per-turn error event — just
    // settle the accounting (idle emission when the count reaches 0).
    if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
      _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
      return;
    }
    state.activeSettlement = Completer<void>();
    if (await _waitForAutonomousTurn(
      sessionId: sessionId,
      state: state,
      expectedGeneration: expectedGeneration,
      turn: turn,
    )) {
      _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
      return;
    }
    final AcpStdioClient client;
    try {
      client = await _connectedClient();
    } on Object catch (error, stack) {
      // An abort that landed while the reconnect was in flight already
      // discarded this turn — settle it silently instead of surfacing a
      // session error for a prompt the user cancelled.
      if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
        Log.d("[$id] queued turn on $sessionId aborted during reconnect: $error");
        _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
        return;
      }
      // The send was already accepted, so a dead/unrespawnable agent must
      // surface as a failed turn, not a silent drop.
      if (error is PluginAuthenticationRequiredException) {
        _eventBuffer.addError(error, stack);
      }
      Log.w("[$id] could not reach the agent for a queued turn on $sessionId", error, stack);
      _failUndispatchedTurn(
        sessionId: sessionId,
        state: state,
        turn: turn,
        message: switch (error) {
          PluginAuthenticationRequiredException(:final actionHint?) => actionHint,
          _ => _promptFailureMessage(error: error),
        },
      );
      return;
    }
    if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
      _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
      return;
    }
    final unrestorableMessage = await _ensureResidentForTurn(client: client, sessionId: sessionId, state: state);
    if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
      _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
      return;
    }
    if (unrestorableMessage != null) {
      // The agent would reject this prompt for a session it never loaded, so
      // fail the turn with the explanation instead.
      _failUndispatchedTurn(sessionId: sessionId, state: state, turn: turn, message: unrestorableMessage);
      return;
    }
    final pendingSelection = _pendingSelections[sessionId];
    final selectedModel = turn.model ?? pendingSelection?.model;
    final selectedVariant = turn.variant ?? pendingSelection?.variant;
    final selectedAgent = turn.agent ?? pendingSelection?.agent;
    try {
      await applyTurnSelection(
        configRepository: AcpSessionConfigRepository(api: AcpAgentApi(client: client)),
        sessionId: sessionId,
        model: selectedModel,
        variant: selectedVariant,
        agent: selectedAgent,
      );
      _pendingSelections.remove(sessionId);
    } on Object catch (error, stack) {
      // A turn stopped or cancelled meanwhile was never sent: it ends silently.
      if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
        Log.w("[$id] queued turn on $sessionId cancelled during selection", error, stack);
        _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
        return;
      }
      // Fail closed: a prompt must not silently run on a model or mode the
      // user did not pick.
      Log.w("[$id] applyTurnSelection for $sessionId failed; dropping turn", error, stack);
      _failUndispatchedTurn(
        sessionId: sessionId,
        state: state,
        turn: turn,
        message: _promptFailureMessage(error: error),
      );
      return;
    }
    if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
      _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
      return;
    }
    // Re-check immediately before dispatch because a child may have started
    // an autonomous root turn while connection, resume, or selection awaited.
    Future<bool> cancelledBeforeDispatch() => _waitForAutonomousTurn(
      sessionId: sessionId,
      state: state,
      expectedGeneration: expectedGeneration,
      turn: turn,
    );
    if (await cancelledBeforeDispatch() ||
        // Once more after the hand-over is recorded, which takes a moment.
        (turn is _QueuedAcpTurn && (!await turn.queuedPrompt.mayHandOver() || await cancelledBeforeDispatch()))) {
      _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
      return;
    }
    eventMapper.beginTurn(sessionId: sessionId, messageId: turn.messageId);
    _inFlightTurnSessions.add(sessionId);
    state.activeSelection = _TurnSelection(model: selectedModel, variant: selectedVariant, agent: selectedAgent);
    _lastTurnSessionId = sessionId;
    try {
      if (turn case _QueuedAcpTurn(:final queuedPrompt)) {
        queuedPrompt.phase = _QueuedAcpPromptPhase.writing;
        _emitQueueUpdate(sessionId: sessionId, state: state);
      }
      final meta = outboundPromptMeta(sessionId: sessionId, messageId: turn.messageId);
      final params = {
        "sessionId": sessionId,
        "prompt": turn.blocks,
        "_meta": ?meta,
      };
      final dispatched = await client.dispatchSessionRequest(
        method: AcpMethods.sessionPrompt,
        params: params,
        sessionId: sessionId,
        inactivityTimeout: _promptInactivityTimeout,
      );
      if (turn case _QueuedAcpTurn(:final queuedPrompt)) {
        queuedPrompt.settleReach(reach: PluginSesoriPromptReach.read);
      }
      _markTurnDispatched(sessionId: sessionId, state: state, turn: turn);
      final response = await _awaitPromptResponse(
        client: client,
        sessionId: sessionId,
        params: params,
        firstResponse: dispatched.response,
        state: state,
        expectedGeneration: expectedGeneration,
        turn: turn,
      );
      if (response == null) {
        // Stopped while the busy agent still had not taken the prompt.
        _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
        return;
      }
      _retireInputOfEndedTurn(sessionId: sessionId);
      final rawResult = switch (response.raw) {
        null => const <String, dynamic>{},
        final Map<dynamic, dynamic> map => map.cast<String, dynamic>(),
        final raw => throw FormatException("session/prompt result is not an object: ${raw.runtimeType}"),
      };
      final result = AcpPromptResult.fromJson(rawResult);
      final String? endedMessage;
      switch (result.stopReason) {
        case AcpStopReason.maxTokens || AcpStopReason.maxTurnRequests:
          endedMessage = null;
        case AcpStopReason.endTurn || AcpStopReason.cancelled:
          if (result.stopReason == AcpStopReason.cancelled && state.userStopGeneration == expectedGeneration) {
            eventMapper.mapUserStop(sessionId: sessionId).forEach(_eventBuffer.add);
          } else if (!_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
            eventMapper.mapPermissionRefusal(sessionId: sessionId).forEach(_eventBuffer.add);
          }
          endedMessage = null;
        case AcpStopReason.refusal:
          endedMessage = "$agentDisplayName declined this request.";
        case AcpStopReason.unknown:
          Log.e("[$id] session/prompt for $sessionId ended with unknown stopReason ${rawResult["stopReason"]}");
          endedMessage = _stoppedBeforeFinishingMessage;
      }
      if (endedMessage != null && !eventMapper.showedHaltNotice(sessionId: sessionId)) {
        _eventBuffer.add(eventMapper.mapPromptError(sessionId: sessionId, message: endedMessage));
      }
      _finishTurn(
        sessionId: sessionId,
        state: state,
        turn: turn,
        failed: result.stopReason == AcpStopReason.unknown,
        refused: result.stopReason == AcpStopReason.refusal,
      );
    } on Object catch (error, stack) {
      _dropPromptWriteEvents(sessionId: sessionId);
      // Only an agent error response ends the agent's turn; a local timeout
      // leaves the agent possibly still waiting on the user.
      if (error is AcpRpcException) _retireInputOfEndedTurn(sessionId: sessionId);
      // A stopped turn the agent then failed or lost instead of answering
      // `cancelled` ends as the stop, not as a failure.
      if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) {
        Log.w("[$id] stopped session/prompt for $sessionId ended without a cancelled response", error, stack);
        if (state.userStopGeneration == expectedGeneration) {
          eventMapper.mapUserStop(sessionId: sessionId).forEach(_eventBuffer.add);
        }
        _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: false, refused: false);
        return;
      }
      // The phone's send already returned success, so a dispatch or later
      // backend failure must remain observable rather than silently dropping
      // the accepted prompt.
      Log.w("[$id] accepted session/prompt for $sessionId failed", error, stack);
      // An agent can explain the failure in the turn itself before failing the
      // prompt (Hermes does); that halt notice is the turn's one notice.
      if (!eventMapper.showedHaltNotice(sessionId: sessionId)) {
        _eventBuffer.add(
          eventMapper.mapPromptError(
            sessionId: sessionId,
            message: _promptFailureMessage(error: error),
          ),
        );
      }
      _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: true, refused: false);
      mapPromptFailure(sessionId: sessionId, error: error).forEach(_eventBuffer.add);
    }
  }

  /// Fails [turn] before its prompt reached the agent: the same inline error
  /// card as for a rejected prompt says why. The prompt stays visible: the
  /// bridge lists one it holds as not sent, any other is published.
  void _failUndispatchedTurn({
    required String sessionId,
    required _SessionTurnState state,
    required _AcpTurn turn,
    required String message,
  }) {
    eventMapper.beginTurn(sessionId: sessionId, messageId: turn.messageId);
    final isKeptByBridge = turn is _QueuedAcpTurn && turn.queuedPrompt.hold != null;
    if (!isKeptByBridge) _markTurnDispatched(sessionId: sessionId, state: state, turn: turn);
    _eventBuffer.add(eventMapper.mapPromptError(sessionId: sessionId, message: message));
    _finishTurn(sessionId: sessionId, state: state, turn: turn, failed: true, refused: false);
  }

  static const Duration _promptInactivityTimeout = Duration(minutes: 30);
  static const Duration _busyPromptRetryInterval = Duration(seconds: 1);

  /// Awaits a dispatched `session/prompt` response. A prompt the agent rejects
  /// as busy (see [isBusyPromptRejection]) is sent again every
  /// [_busyPromptRetryInterval]; its user message is already shown, and the
  /// session stays busy meanwhile. Returns null when a stop or delete ends the
  /// wait. Once [_promptInactivityTimeout] has passed, the last rejection is
  /// rethrown instead of resending, and fails the turn like any other.
  Future<({Object? raw})?> _awaitPromptResponse({
    required AcpStdioClient client,
    required String sessionId,
    required Map<String, Object?> params,
    required Future<dynamic> firstResponse,
    required _SessionTurnState state,
    required int expectedGeneration,
    required _AcpTurn turn,
  }) async {
    final waited = Stopwatch()..start();
    var response = firstResponse;
    while (true) {
      final AcpRpcException busyRejection;
      final StackTrace busyStack;
      try {
        return (raw: await response);
      } on AcpRpcException catch (error, stack) {
        if (!isBusyPromptRejection(error: error)) rethrow;
        busyRejection = error;
        busyStack = stack;
      }
      if (identical(response, firstResponse)) {
        Log.i("[$id] agent is busy with its own turn on $sessionId; resending the prompt until it takes it");
      }
      await Future<void>.delayed(_busyPromptRetryInterval);
      if (_turnWasCancelled(state: state, expectedGeneration: expectedGeneration, turn: turn)) return null;
      if (waited.elapsed >= _promptInactivityTimeout) Error.throwWithStackTrace(busyRejection, busyStack);
      final dispatched = await client.dispatchSessionRequest(
        method: AcpMethods.sessionPrompt,
        params: params,
        sessionId: sessionId,
        inactivityTimeout: _promptInactivityTimeout,
      );
      response = dispatched.response;
    }
  }

  /// The agent answered [sessionId]'s `session/prompt`, so its turn is over and
  /// it cannot still be waiting on that session's approvals or questions. Some
  /// agents abandon one silently (Hermes after its own approval timeout), so
  /// retire what is left the same way as a request the agent withdrew.
  void _retireInputOfEndedTurn({required String sessionId}) =>
      _approvalRegistry?.withdrawForSession(sessionId: sessionId);

  /// The agent's own explanation of a failed turn when it gave one; otherwise
  /// a plain line, never a raw exception text such as "Bad state: ...".
  String _promptFailureMessage({required Object error}) {
    if (error case AcpRpcException(method: AcpRpcException.responseMethod, :final data)) {
      final Object? details = data is Map<Object?, Object?> ? data["details"] : null;
      if (details case final String details when details.trim().isNotEmpty) return details;
      if (error.hasAgentMessage) return error.message;
    }
    return _stoppedBeforeFinishingMessage;
  }

  /// The plain line for a turn that ended without an explanation from the
  /// agent; the cause stays in the logs.
  String get _stoppedBeforeFinishingMessage => "$agentDisplayName stopped before finishing. Try again.";

  bool _turnWasCancelled({
    required _SessionTurnState state,
    required int expectedGeneration,
    required _AcpTurn turn,
  }) =>
      state.generation != expectedGeneration ||
      switch (turn) {
        _InitialAcpTurn() => false,
        _QueuedAcpTurn(:final queuedPrompt) => queuedPrompt.phase == _QueuedAcpPromptPhase.cancelled,
      };

  void _markTurnDispatched({
    required String sessionId,
    required _SessionTurnState state,
    required _AcpTurn turn,
  }) {
    if (!identical(_turnStates[sessionId], state)) {
      _dropPromptWriteEvents(sessionId: sessionId);
      return;
    }
    if (turn is! _QueuedAcpTurn) return;
    _publishSentPrompt(sessionId: sessionId, state: state, turn: turn);
    _flushPromptWriteEvents(sessionId: sessionId);
  }

  /// Publishes [turn]'s canonical user message and drops its queue entry.
  void _publishSentPrompt({
    required String sessionId,
    required _SessionTurnState state,
    required _QueuedAcpTurn turn,
  }) {
    final queuedPrompt = turn.queuedPrompt;
    eventMapper
        .mapSentPrompt(
          sessionId: sessionId,
          messageId: turn.messageId,
          promptId: queuedPrompt.presentation.id,
          parts: queuedPrompt.visibleParts,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        )
        .forEach(_eventBuffer.add);
    if (state.queue.remove(queuedPrompt)) _emitQueueUpdate(sessionId: sessionId, state: state);
  }

  void _emitQueueUpdate({required String sessionId, required _SessionTurnState state}) {
    _eventBuffer.add(
      BridgeSseQueuedPromptsUpdated(
        sessionID: sessionId,
        prompts: [for (final entry in state.queue) entry.presentation],
      ),
    );
  }

  /// Settles one finished (or dropped) turn: removes the in-flight marker,
  /// decrements the session's pending count, emits idle when the last queued
  /// turn is done, and surfaces a session error for a failed/refused turn.
  /// [turn] is null for one that ran outside the process.
  void _finishTurn({
    required String sessionId,
    required _SessionTurnState state,
    required _AcpTurn? turn,
    required bool failed,
    required bool refused,
  }) {
    // A turn that never went out: failed when it failed, dropped when a stop,
    // cancel or delete ended it first. Already read once dispatched.
    if (turn case _QueuedAcpTurn(:final queuedPrompt)) {
      queuedPrompt.settleUnread(reach: failed ? PluginSesoriPromptReach.failed : PluginSesoriPromptReach.dropped);
    }
    if (_disposed) return;
    _inFlightTurnSessions.remove(sessionId);
    state.activeSelection = null;
    final settlement = state.activeSettlement;
    state.activeSettlement = null;
    if (settlement != null && !settlement.isCompleted) settlement.complete();
    if (state.pending > 0) state.pending--;
    // A session deleted mid-turn already dropped this state object from
    // [_turnStates]; its detached accounting above must still settle, but it
    // must not resurrect the deleted session's status entry or emit
    // idle/error events for it.
    if (!identical(_turnStates[sessionId], state)) {
      _syncWorkState();
      return;
    }
    if (turn case _QueuedAcpTurn(:final queuedPrompt) when state.queue.remove(queuedPrompt)) {
      _emitQueueUpdate(sessionId: sessionId, state: state);
    }
    eventMapper.finalizeTurn(sessionId: sessionId).forEach(_eventBuffer.add);
    if (state.pending == 0) {
      // A running sub-agent keeps the root busy after its own turn settles:
      // the idle reaper and safe stops must not kill it, and the completion
      // push must fire once, after the last child. The root stays busy in
      // [_sessionStatuses] and idles from [_onChildSessionsChanged] once its
      // busy set empties.
      if (!childSessionTracker.hasActiveWorkForRoot(sessionId: sessionId)) {
        _emitRootIdle(sessionId: sessionId);
      } else {
        // The summary's main agent stopped running while its children go on.
        _eventBuffer.add(const BridgeSseProjectUpdated());
      }
    }
    _syncWorkState();
    if (failed || refused) {
      _eventBuffer.add(BridgeSseSessionError(sessionID: sessionId));
    }
  }

  void _emitRootIdle({required String sessionId}) {
    _sessionStatuses[sessionId] = const PluginSessionStatus.idle();
    _eventBuffer.add(BridgeSseSessionIdle(sessionID: sessionId));
    _eventBuffer.add(const BridgeSseProjectUpdated());
  }

  /// Consumes an asynchronous [childSessionTracker] running-set change after
  /// the mapper has published that child's lifecycle events. Releases every
  /// deferred root whose own turn and children have settled, invalidates the
  /// activity summary for other child-set changes, then re-derives work state.
  void _onChildSessionsChanged(AcpChildSessionTrackerChange change) {
    final rootSessionId = change.rootSessionId;
    final rootState = _turnStates[rootSessionId];
    if (childSessionTracker.hasRootHold(sessionId: rootSessionId) &&
        _sessionStatuses[rootSessionId] == const PluginSessionStatus.idle()) {
      // The backend started a turn of its own after the root went idle.
      _sessionStatuses[rootSessionId] = const PluginSessionStatus.busy();
      _eventBuffer.add(
        BridgeSseSessionStatus(sessionID: rootSessionId, status: const PluginSessionStatus.busy()),
      );
    }
    final releasesDeferredIdle =
        (rootState?.pending ?? 0) == 0 &&
        _sessionStatuses[rootSessionId] == const PluginSessionStatus.busy() &&
        !childSessionTracker.hasActiveWorkForRoot(sessionId: rootSessionId);
    if (releasesDeferredIdle) {
      _emitRootIdle(sessionId: rootSessionId);
    } else {
      _eventBuffer.add(const BridgeSseProjectUpdated());
    }
    if (_client != null) _syncWorkState();
  }

  Map<String, dynamic>? _promptPartToContentBlock(PluginPromptPart part) {
    return switch (part) {
      PluginPromptPartText(:final text) => textContentBlock(text),
      PluginPromptPartFileUrl(:final url, :final filename) => {
        "type": "resource_link",
        "uri": url,
        "name": filename ?? url,
      },
      // ACP defines inline image/audio content blocks (base64 `data` +
      // `mimeType`); map those so a phone attachment is not silently lost.
      // Other mime types have no ACP inline block and are dropped.
      PluginPromptPartFileData(:final mime, :final base64) => _inlineContentBlock(mime: mime, base64: base64),
    };
  }

  List<Map<String, dynamic>> _contentBlocks(List<PluginPromptPart> parts) =>
      parts.map(_promptPartToContentBlock).whereType<Map<String, dynamic>>().toList(growable: false);

  Map<String, dynamic>? _inlineContentBlock({required String mime, required String base64}) {
    final type = switch (mime.split("/").first.toLowerCase()) {
      "image" => "image",
      "audio" => "audio",
      _ => null,
    };
    if (type == null) return null;
    return {"type": type, "mimeType": mime, "data": base64};
  }

  /// Standard ACP alone cannot promise scoped child stops.
  AcpScopedStopCapability get scopedStopCapability => AcpScopedStopCapability.unsupported;

  Future<AcpChildCancelResult> cancelChild({
    required AcpStdioClient client,
    required String sessionId,
    required String childSessionId,
  }) => throw UnsupportedError("$id does not support scoped child cancellation");

  /// Stops native work and orders cancellation of its pending input on the stream.
  /// Callers fence local queued turns without racing the native input owner.
  Future<AcpScopedStopResult> stopScopedTree({
    required AcpStdioClient client,
    required AcpScopedStopTarget target,
  }) => throw UnsupportedError("$id does not support complete scoped cancellation");

  @override
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  }) => _abortSessionScope(
    sessionId: sessionId,
    subAgents: subAgents,
    useAtomicStop: useAtomicStop,
    knownSubAgentSessionIds: knownSubAgentSessionIds,
    userStop: true,
  );

  /// Stops [sessionId]'s scope. A [userStop] makes the turn it cancels end
  /// with a stopped row; a shutdown interrupt is not one.
  Future<PluginAbortResult> _abortSessionScope({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
    required bool userStop,
  }) async {
    if (scopedStopCapability == AcpScopedStopCapability.unsupported) {
      final state = _turnStates[sessionId];
      final runsOutside = state != null && state.runsOutsideProcess;
      if (runsOutside) {
        final stop = stopTurnOutsideProcess(sessionId: sessionId);
        state.outsideStop = stop;
        if (!await stop) {
          return const PluginAbortNotPerformed(reason: PluginAbortRefusalReason.turnStopUnconfirmed);
        }
      }
      if (userStop) _markUserStop(sessionId: sessionId);
      // The process runs no turn of its own then, so there is none to cancel.
      await _abortSession(sessionId: sessionId, sendSessionCancel: !runsOutside);
      return const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
    }
    if (scopedStopCapability == AcpScopedStopCapability.rootSessionCancel) {
      return await _abortRootSessionOnly(sessionId: sessionId, subAgents: subAgents, userStop: userStop);
    }

    final allDescendantSessionIds = {
      ...knownSubAgentSessionIds,
      ...childSessionTracker.childSessionIds(sessionId: sessionId),
    }..remove(sessionId);
    final independentResidentSessionIds = {
      for (final descendantSessionId in allDescendantSessionIds)
        if (_residentSessions.contains(descendantSessionId)) descendantSessionId,
    };

    bool belongsToIndependentScope({required String childSessionId}) {
      String? currentSessionId = childSessionId;
      while (currentSessionId != null && currentSessionId != sessionId) {
        if (independentResidentSessionIds.contains(currentSessionId)) return true;
        currentSessionId = childSessionTracker.parentOf(sessionId: currentSessionId);
      }
      return false;
    }

    final children = childSessionTracker.runningChildren(sessionId: sessionId);
    final mainScopeChildren = [
      for (final child in children)
        if (!belongsToIndependentScope(childSessionId: child.childSessionId)) child,
    ];
    final namedChild = childSessionTracker.runningChild(sessionId: sessionId);
    // Queue presence is logical work for keep/confirm even before load admits
    // the session. Native target selection below remains residency-based.
    final hasOwnPrompt = (_turnStates[sessionId]?.pending ?? 0) > 0;
    final activeSubAgentSessionIds = {
      ...children.map((child) => child.childSessionId),
      for (final descendantSessionId in allDescendantSessionIds)
        if ((_turnStates[descendantSessionId]?.pending ?? 0) > 0 ||
            independentResidentSessionIds.contains(descendantSessionId) &&
                childSessionTracker.hasActiveWorkForSession(sessionId: descendantSessionId))
          descendantSessionId,
    };
    final mainRunning = hasOwnPrompt || namedChild != null;
    final mainOnlySupported =
        (hasOwnPrompt || namedChild == null || namedChild.isBackground) &&
        mainScopeChildren.every((child) => child.isBackground);
    if (activeSubAgentSessionIds.isNotEmpty &&
        (subAgents == PluginAbortSubAgentPolicy.confirm ||
            subAgents == PluginAbortSubAgentPolicy.keep && mainRunning && !mainOnlySupported)) {
      return PluginAbortRejectedSubAgentsRunning(
        runningSubAgentCount: activeSubAgentSessionIds.length,
        mainAgentRunning: mainRunning,
        mainAgentOnlySupported: mainOnlySupported,
      );
    }
    final hasRetainedSubAgentWork =
        activeSubAgentSessionIds.isNotEmpty || childSessionTracker.hasActiveWorkForRoot(sessionId: sessionId);
    if (subAgents == PluginAbortSubAgentPolicy.keep && hasRetainedSubAgentWork && !mainRunning) {
      return const PluginAbortAccepted(workKept: true, subAgentsHandled: true);
    }
    if (userStop) _markUserStop(sessionId: sessionId);

    if (useAtomicStop && subAgents != PluginAbortSubAgentPolicy.keep) {
      if (scopedStopCapability == AcpScopedStopCapability.completeNativeAtomic) {
        for (final targetSessionId in {sessionId, ...allDescendantSessionIds}) {
          _prepareSessionAbort(sessionId: targetSessionId, cancelBufferedInputs: false);
        }
        final client = _client;
        if (client == null) {
          return const PluginAbortAccepted(workKept: false, subAgentsHandled: true);
        }
        final parentSessionId = childSessionTracker.parentOf(sessionId: sessionId);
        final targets = <AcpScopedStopTarget>[
          if (_residentSessions.contains(sessionId))
            AcpScopedStopSessionTarget(sessionId: sessionId)
          else if (parentSessionId != null)
            AcpScopedStopChildTarget(parentSessionId: parentSessionId, childSessionId: sessionId),
          for (final descendantSessionId in independentResidentSessionIds)
            AcpScopedStopSessionTarget(sessionId: descendantSessionId),
        ];
        // Calling every hook constructs and dispatches every native request before
        // Future.wait observes a response. Its default behavior still waits for
        // every already-dispatched request when one fails.
        final stopFutures = [
          for (final target in targets) stopScopedTree(client: client, target: target),
        ];
        final results = await Future.wait(stopFutures);
        return PluginAbortAccepted(
          workKept: results.any((result) => result.workKept),
          subAgentsHandled: true,
        );
      }

      final targetBySessionId = <String, ({String sessionId, String? parentSessionId})>{
        sessionId: (
          sessionId: sessionId,
          parentSessionId: childSessionTracker.parentOf(sessionId: sessionId),
        ),
        for (final child in children)
          child.childSessionId: (
            sessionId: child.childSessionId,
            parentSessionId: child.parentSessionId,
          ),
      };
      for (final residentSessionId in independentResidentSessionIds) {
        targetBySessionId.putIfAbsent(
          residentSessionId,
          () => (
            sessionId: residentSessionId,
            parentSessionId: childSessionTracker.parentOf(sessionId: residentSessionId),
          ),
        );
      }
      final targets = List<({String sessionId, String? parentSessionId})>.unmodifiable(targetBySessionId.values);

      // Fence every accepted queue, prompt write, and pending interaction in
      // the named scope before the first native cancellation is issued.
      final preparationFutures = [
        for (final targetSessionId in {sessionId, ...allDescendantSessionIds})
          _abortSession(sessionId: targetSessionId, sendSessionCancel: false),
      ];
      await Future.wait(preparationFutures);
      // Root is first in insertion order. Construct all futures before waiting
      // so one failed request cannot prevent another selected target's attempt.
      final cancelFutures = [
        for (final target in targets)
          _cancelPreparedScopedSession(
            sessionId: target.sessionId,
            parentSessionId: target.parentSessionId,
          ),
      ];
      final results = await Future.wait(cancelFutures);
      return PluginAbortAccepted(
        workKept: results.any((result) => result == AcpChildCancelResult.notCancellable),
        subAgentsHandled: false,
      );
    }

    final mainResult = await _cancelScopedSession(
      sessionId: sessionId,
      parentSessionId: childSessionTracker.parentOf(sessionId: sessionId),
    );
    return PluginAbortAccepted(
      workKept: activeSubAgentSessionIds.isNotEmpty || mainResult == AcpChildCancelResult.notCancellable,
      subAgentsHandled: false,
    );
  }

  Future<PluginAbortResult> _abortRootSessionOnly({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool userStop,
  }) async {
    // Must remain first: this refusal promises that no local or native
    // cancellation side effect occurred. Only the root accepts a native
    // cancel; a sub-agent session stops with its root.
    if (childSessionTracker.isChild(sessionId: sessionId)) {
      return const PluginAbortNotPerformed(reason: PluginAbortRefusalReason.subAgentStopUnsupported);
    }

    final runningChildCount = childSessionTracker.runningChildren(sessionId: sessionId).length;
    final state = _turnStates[sessionId];
    if (runningChildCount > 0 &&
        subAgents != PluginAbortSubAgentPolicy.stop &&
        subAgents != PluginAbortSubAgentPolicy.stopResumable) {
      return PluginAbortRejectedSubAgentsRunning(
        runningSubAgentCount: runningChildCount,
        mainAgentRunning: (state?.pending ?? 0) > 0,
        mainAgentOnlySupported: false,
      );
    }

    final activeSettlement = state?.activeSettlement?.future;
    if (userStop) _markUserStop(sessionId: sessionId);
    _prepareSessionAbort(sessionId: sessionId, cancelBufferedInputs: true);
    final client = _client;
    client?.notify(method: AcpMethods.sessionCancel, params: {"sessionId": sessionId});
    // Match _abortSession: native cancellation precedes input resolution so
    // unblocking a permission/question cannot start more work first. The root
    // cancel cascades to every descendant, so their pending input goes too;
    // a child blocked on a permission would otherwise stall the cascade.
    _approvalRegistry?.cancelForSession(sessionId: sessionId);
    for (final childSessionId in childSessionTracker.childSessionIds(sessionId: sessionId)) {
      _approvalRegistry?.cancelForSession(sessionId: childSessionId);
    }
    if (activeSettlement != null && client != null) {
      try {
        await activeSettlement.timeout(rootSessionCancelSettlementTimeout);
      } on TimeoutException catch (cause) {
        throw PluginOperationException(
          operation: "abortSession",
          statusCode: 502,
          message: "Root cancellation was issued, but its active turn did not settle before the stop deadline",
          cause: cause,
        );
      }
    }

    final survivingChildCount = childSessionTracker.runningChildren(sessionId: sessionId).length;
    if (survivingChildCount > 0) {
      final cause = StateError("$survivingChildCount sub-agent(s) survived root cancellation");
      throw PluginOperationException(
        operation: "abortSession",
        statusCode: 502,
        message: "Root cancellation settled without stopping every sub-agent",
        cause: cause,
      );
    }
    // The confirmed cascade stopped every child that was running.
    return PluginAbortAccepted(workKept: false, subAgentsHandled: runningChildCount > 0);
  }

  Future<AcpChildCancelResult> _cancelScopedSession({
    required String sessionId,
    required String? parentSessionId,
  }) async {
    // Residency, not a turn still waiting for load, determines native session
    // authority. A queued-only root is fenced locally without a fake target;
    // a retained nonresident child still uses its exact direct parent.
    final standardCancel = _residentSessions.contains(sessionId);
    await _abortSession(sessionId: sessionId, sendSessionCancel: standardCancel);
    if (standardCancel || parentSessionId == null) return AcpChildCancelResult.interrupted;
    return await _cancelPreparedScopedSession(sessionId: sessionId, parentSessionId: parentSessionId);
  }

  Future<AcpChildCancelResult> _cancelPreparedScopedSession({
    required String sessionId,
    required String? parentSessionId,
  }) async {
    final standardCancel = _residentSessions.contains(sessionId);
    final client = _client;
    if (standardCancel) {
      client?.notify(method: AcpMethods.sessionCancel, params: {"sessionId": sessionId});
      return AcpChildCancelResult.interrupted;
    }
    if (parentSessionId == null) return AcpChildCancelResult.interrupted;
    if (client == null) return AcpChildCancelResult.unknownChild;
    try {
      return await cancelChild(client: client, sessionId: parentSessionId, childSessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("[$id] child cancellation failed: parent=$parentSessionId child=$sessionId", error, stackTrace);
      rethrow;
    }
  }

  /// Records that the user stopped [sessionId]'s current turn. Runs before the
  /// stop bumps the generation that turn captured.
  void _markUserStop({required String sessionId}) {
    final state = _turnStates[sessionId];
    if (state != null) state.userStopGeneration = state.generation;
  }

  void _prepareSessionAbort({required String sessionId, required bool cancelBufferedInputs}) {
    // Discard only work accepted before this stop. A later prompt captures the
    // incremented generation and is never cleaned up from the stop response.
    final state = _turnStates[sessionId];
    if (state != null) {
      state.generation++;
      var removedQueuedPrompt = false;
      for (final entry in state.queue) {
        // A steering attempt still in flight is dropped too; its reply is
        // discarded when it arrives.
        if (entry.phase == _QueuedAcpPromptPhase.queued || entry.phase == _QueuedAcpPromptPhase.steering) {
          entry.phase = _QueuedAcpPromptPhase.cancelled;
          removedQueuedPrompt = true;
        }
      }
      if (removedQueuedPrompt) {
        state.queue.removeWhere((entry) => entry.phase == _QueuedAcpPromptPhase.cancelled);
        _emitQueueUpdate(sessionId: sessionId, state: state);
      }
    }
    if (cancelBufferedInputs && _isPromptFrameWriting(sessionId: sessionId)) {
      _cancelledPromptWriteSessions.add(sessionId);
    }
    // The backend may never report the end of a turn it started itself, so a
    // stop ends it here. A prompt still pending finalizes the text when it settles.
    if (childSessionTracker.releaseRootHolds(rootSessionId: sessionId) && (state?.pending ?? 0) == 0) {
      eventMapper.finalizeTurn(sessionId: sessionId).forEach(_eventBuffer.add);
    }
  }

  Future<void> _abortSession({required String sessionId, required bool sendSessionCancel}) async {
    // Aborting means "stop this conversation now": drop the queued-but-
    // undispatched turns first so they don't dispatch after the cancel. The
    // in-flight turn (if any) ends via the agent's cancellation, which
    // resolves its `session/prompt` future and settles the accounting.
    _prepareSessionAbort(sessionId: sessionId, cancelBufferedInputs: true);
    final client = _client;
    if (client == null) return;
    if (sendSessionCancel) {
      client.notify(method: AcpMethods.sessionCancel, params: {"sessionId": sessionId});
    }
    // ACP requires the client to resolve any permission/question the cancelled
    // turn was blocked on; otherwise the agent keeps waiting on that JSON-RPC
    // request and the phone shows a stale prompt.
    _approvalRegistry?.cancelForSession(sessionId: sessionId);
  }

  Future<Set<String>> interruptActiveWork({required Duration budget}) {
    return () async {
      final activeSessionIds = <String>{
        if (scopedStopCapability != AcpScopedStopCapability.unsupported)
          for (final entry in _turnStates.entries)
            if (entry.value.pending > 0) entry.key,
        for (final summary in getActiveSessionsSummary())
          for (final session in summary.activeSessions) ...[session.id, ...session.childSessionIds],
        for (final rootSessionId in childSessionTracker.activeRootSessionIds) ...[
          rootSessionId,
          ...childSessionTracker.busyChildIds(sessionId: rootSessionId),
        ],
        ...?_approvalRegistry?.pendingSessionIds,
      };
      if (activeSessionIds.isEmpty) return const <String>{};

      if (scopedStopCapability != AcpScopedStopCapability.unsupported) {
        final roots = {
          for (final sessionId in activeSessionIds) childSessionTracker.rootOf(sessionId: sessionId),
        };
        await Future.wait([
          for (final sessionId in roots)
            _abortSessionScope(
              sessionId: sessionId,
              subAgents: PluginAbortSubAgentPolicy.stop,
              useAtomicStop: true,
              knownSubAgentSessionIds: childSessionTracker.childSessionIds(sessionId: sessionId).toSet(),
              userStop: false,
            ),
        ]);
      } else {
        await Future.wait([
          for (final sessionId in activeSessionIds)
            _abortSessionScope(
              sessionId: sessionId,
              subAgents: PluginAbortSubAgentPolicy.stop,
              useAtomicStop: false,
              knownSubAgentSessionIds: const {},
              userStop: false,
            ),
        ]);
        childSessionTracker.cancelAll().forEach(_eventBuffer.add);
      }
      if (currentWorkState != PluginWorkState.idle) {
        await workState.firstWhere((state) => state == PluginWorkState.idle);
      }
      return Set<String>.unmodifiable(activeSessionIds);
    }().timeout(budget);
  }

  @override
  Future<PluginSession> renameSession({
    required String sessionId,
    required String title,
  }) async {
    // ACP has no standard rename; honour the contract optimistically so any
    // local UI cache stays consistent. The mobile DB is authoritative.
    final directory = directoryForSession(sessionId: sessionId);
    return PluginSession(
      id: sessionId,
      projectID: directory,
      directory: directory,
      parentID: null,
      title: title,
      time: null,
    );
  }

  /// Forgets the session and cancels its work, then returns: the caller's
  /// deletion must not wait for the agent, nor fail on its account. What the
  /// agent still has to do follows in [_retireDeletedSession].
  @override
  Future<void> deleteSession(String sessionId) async {
    final state = _turnStates[sessionId];
    final settlement = state?.activeSettlement?.future;
    final client = _client;
    final resident = _residentSessions.contains(sessionId);
    final created = _createdSessions.contains(sessionId);
    final hadActiveChildren = childSessionTracker.hasActiveWorkForSession(sessionId: sessionId);
    // No await before the session is forgotten: a second delete must find nothing.
    Future<void>? cancelling;
    if ((state?.pending ?? 0) > 0) {
      PluginStopSource.sessionDeleted.logAttempt(pluginId: id, sessionId: sessionId);
      cancelling = _abortSession(sessionId: sessionId, sendSessionCancel: true);
    }
    // A turn that ends after the deletion reports no stop.
    state?.userStopGeneration = null;
    _forgetSession(sessionId: sessionId);
    await cancelling;
    // A sub-agent is loaded under its root, so only its running work counts.
    final retiring = client != null && (resident || hadActiveChildren)
        ? _retireDeletedSession(
            client: client,
            sessionId: sessionId,
            settlement: settlement,
            resident: resident,
            created: created,
            hadActiveChildren: hadActiveChildren,
          )
        : _retiringSessions[sessionId] ?? stopTurnOutsideProcess(sessionId: sessionId);
    _retiringSessions[sessionId] = retiring;
    unawaited(
      retiring.whenComplete(() {
        _retiringSessions.remove(sessionId);
      }),
    );
  }

  @override
  Future<void> deletedSessionWorkEnded({required String sessionId}) async => await _retiringSessions[sessionId];

  /// Ends [sessionId]'s turn that runs outside the agent process, for a harness
  /// whose turns outlive it. Asked to stop such a turn, and for a deleted
  /// session whose work the process can't show as ended. True when no turn runs
  /// any more. Must never throw.
  Future<bool> stopTurnOutsideProcess({required String sessionId}) async => false;

  /// Closes a deleted session on the agent. When the agent can't show that the
  /// session's work stopped, its process ends once no other session is loaded
  /// in it. Completes once that work has ended. Never throws.
  Future<void> _retireDeletedSession({
    required AcpStdioClient client,
    required String sessionId,
    required Future<void>? settlement,
    required bool resident,
    required bool created,
    required bool hadActiveChildren,
  }) async {
    await _waitForSettlement(settlement: settlement);
    final closed = resident && (_initResult?.agentCapabilities.closeSession ?? false)
        ? await _closeDeletedSession(client: client, sessionId: sessionId)
        : _DeletedSessionClose.notConfirmed;
    if (closed == _DeletedSessionClose.closed) await _waitForSettlement(settlement: settlement);
    final closeEndedTurn = closed == _DeletedSessionClose.closed && created;
    final stoppedOutside = !closeEndedTurn && await stopTurnOutsideProcess(sessionId: sessionId);
    // The process is ending or gone already, so there is nothing left to end.
    if (!identical(_client, client)) return await _waitForProcessEnd(client: client);
    final mayStillWork = switch (closed) {
      _DeletedSessionClose.unknownSession => false,
      _DeletedSessionClose.unanswered => hadActiveChildren || !stoppedOutside,
      _DeletedSessionClose.closed || _DeletedSessionClose.notConfirmed =>
        hadActiveChildren || (!stoppedOutside && _inFlightTurnSessions.contains(sessionId)),
    };
    if (mayStillWork) {
      _endProcessWhenUnused = true;
      Log.w(
        "[$id] deleted session $sessionId may still be working; the agent process ends once "
        "the ${_residentSessions.length} other sessions loaded in it are gone",
      );
    }
    // This may also have been the last session that kept the process.
    _syncWorkState();
    if (mayStillWork) await _waitForProcessEnd(client: client);
  }

  Future<void> _waitForProcessEnd({required AcpStdioClient client}) async {
    try {
      await client.processExit;
    } on Object catch (error, stackTrace) {
      Log.w("[$id] could not observe the agent process end", error, stackTrace);
    }
  }

  Future<void> _waitForSettlement({required Future<void>? settlement}) async =>
      await settlement?.timeout(sessionCloseSettlementTimeout, onTimeout: () {});

  Future<_DeletedSessionClose> _closeDeletedSession({
    required AcpStdioClient client,
    required String sessionId,
  }) async {
    try {
      await AcpAgentApi(client: client).closeSession(sessionId: sessionId, timeout: sessionCloseTimeout);
      return _DeletedSessionClose.closed;
    } on AcpRpcException catch (error, stackTrace) {
      if (isUnknownSessionRefusal(error: error)) return _DeletedSessionClose.unknownSession;
      Log.e(
        "[$id] session/close for deleted session $sessionId refused, data: ${_withoutTranscript(data: error.data)}",
        error,
        stackTrace,
      );
      return _DeletedSessionClose.notConfirmed;
    } on Object catch (error, stackTrace) {
      // A process that ended took the answer with it; there is nothing to report.
      if (identical(_client, client)) {
        Log.e("[$id] session/close for deleted session $sessionId got no answer", error, stackTrace);
      }
      return _DeletedSessionClose.unanswered;
    }
  }

  /// Error [data] for the local log, without the fields ACP carries prompt and
  /// transcript content in.
  static Object? _withoutTranscript({required Object? data}) => switch (data) {
    final Map<dynamic, dynamic> map => {
      for (final MapEntry(:key, :value) in map.entries)
        key: const {"prompt", "content", "text"}.contains(key) ? "***" : _withoutTranscript(data: value),
    },
    final List<dynamic> list => [for (final item in list) _withoutTranscript(data: item)],
    _ => data,
  };

  void _forgetSession({required String sessionId}) {
    _approvalRegistry?.cancelForSession(sessionId: sessionId);
    _turnStates.remove(sessionId);
    _pendingSelections.remove(sessionId);
    if (_lastTurnSessionId == sessionId) _lastTurnSessionId = null;
    _sessionStatuses.remove(sessionId);
    _syntheticInitialPrompts.remove(sessionId);
    _residentSessions.remove(sessionId);
    _createdSessions.remove(sessionId);
    _sesoriReloads.remove(sessionId);
    _sesoriMcpLaunches.remove(sessionId);
    _sessionDirectories.remove(sessionId);
    _recoveredSessionDirectories.remove(sessionId);
    // Drops the session's project attribution, its model/provider override and
    // all other per-session mapper caches (turn counters, started parts, live
    // tools) so nothing accumulates for a deleted session.
    eventMapper.forgetSession(sessionId);
    // Descendants own their pending input and caches under their own ids;
    // retire both before dropping their tracker records.
    for (final childId in childSessionTracker.childSessionIds(sessionId: sessionId)) {
      _approvalRegistry?.cancelForSession(sessionId: childId);
      eventMapper.forgetSession(childId);
    }
    childSessionTracker.forgetSession(sessionId: sessionId);
  }

  @override
  Future<void> archiveSession({required String sessionId}) async {
    // Best-effort — mobile DB archive state is authoritative. An archived
    // session refuses replies, so nothing could ever answer its pending input,
    // including input buffered by a prompt write still in flight.
    if (_isPromptFrameWriting(sessionId: sessionId)) {
      _cancelledPromptWriteSessions.add(sessionId);
    }
    _approvalRegistry?.cancelForSession(sessionId: sessionId);
  }

  @override
  Future<void> deleteWorkspace({
    required String projectId,
    required String worktreePath,
  }) async {
    // ACP agents don't manage worktrees.
  }

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async => const [];

  /// Roots from this plugin's turn accounting, children from the tracker: the
  /// two key sets are disjoint, and neither side decides for the other.
  @override
  Future<Map<String, PluginSessionStatus>> getSessionStatuses() async =>
      Map.unmodifiable({..._sessionStatuses, ...childSessionTracker.childStatuses});

  /// Replayed history with each advertised slash command named on its user
  /// turn. The commands are read after the replay, which refreshes them.
  @override
  Future<List<PluginMessageWithParts>> getSessionMessages(
    String sessionId,
  ) async {
    final messages = await replaySessionMessages(sessionId: sessionId);
    final List<PluginCommand> commands;
    try {
      commands = await replayCommands(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      // The history still loads; its command runs show as plain turns.
      Log.w("[$id] could not read commands to name replayed runs of $sessionId", error, stackTrace);
      return messages;
    }
    return const AcpReplayInvocationMapper().nameInvocations(messages: messages, commands: commands);
  }

  /// The commands that name replayed `/name args` turns: the advertised
  /// snapshot. A harness whose catalog isn't advertised over ACP overrides.
  Future<List<PluginCommand>> replayCommands({required String sessionId}) async => _commandTracker.commands;

  /// The session's history as the harness replays it. Standard ACP replays
  /// through `session/load`; a harness with its own history read overrides.
  Future<List<PluginMessageWithParts>> replaySessionMessages({
    required String sessionId,
  }) async {
    if (_turnStates[sessionId]?.runsOutsideProcess ?? false) {
      throw const PluginSessionHistoryBusyException(
        operation: "session/load history replay",
        message: "a turn is running outside the process",
      );
    }
    // After a restart this replay can be the FIRST ACP call for a stored
    // worktree session (session-detail loads messages + detail in parallel,
    // and the messages handler hits the plugin directly), so its directory may
    // be unknown and the load below would run in the launch directory. Warm
    // attribution first — same fail-soft enumeration the resume path uses.
    if (knownSessionDirectory(sessionId: sessionId) == null) {
      await listAllSessions(knownDirectories: const {});
    }
    AcpReplayCollector collectorFactory({required AcpReplayToolPartSuppression? toolPartSuppression}) =>
        AcpReplayCollector(
          sessionUpdateNormalizer: eventMapper.normalizeSessionUpdate,
          shellCommandResolver: eventMapper.shellCommandForToolUpdate,
          toolNameResolver: eventMapper.toolNameForToolUpdate,
          sesoriToolResolver: eventMapper.sesoriToolForToolUpdate,
          sessionId: sessionId,
          // Replayed messages must carry the same `agent` the live mapper stamps,
          // or a reloaded session reports a different agent than the live one did.
          agentId: eventMapper.pluginId,
          initialUserMessage: _syntheticInitialPrompts[sessionId],
          messageIdOverride: null,
          messageTimeResolver: null,
          // Reclassify a halt notice (e.g. Cursor's account/plan gate) the same way
          // the live stream does, so reloaded history renders it identically.
          haltClassifier: eventMapper.classifyHaltNotice,
          toolPartReplacement: null,
          toolPartSuppression: toolPartSuppression,
        );
    if (replaysResidentHistoryOnLiveProcess && _residentSessions.contains(sessionId)) {
      return await _replayResidentHistory(sessionId: sessionId, collectorFactory: collectorFactory);
    }
    final directory = directoryForSession(sessionId: sessionId);
    await prepareSessionDirectory(directory: directory);
    // History via `session/load` replay on a dedicated short-lived client so
    // replayed updates don't interleave with the live session's stream.
    final replayClient = _createClient(logTag: "$id-replay", processFactory: replayProcessFactory);
    late final AcpSessionReplayCollector replayCollector;
    List<PluginMessageWithParts> buildReplay() => replayCollector.buildWithAssistantSelection(
      modelId: eventMapper.modelForSession(sessionId: sessionId),
      providerId: eventMapper.providerForSession(sessionId: sessionId),
      variant: replayVariantForSession(sessionId: sessionId),
    );
    StreamSubscription<AcpNotification>? sub;
    AcpCommandListener? commandListener;
    List<BridgeSseEvent>? deferredCommandRefresh;
    void flushDeferredCommandRefresh() {
      final events = deferredCommandRefresh;
      if (events == null) return;
      deferredCommandRefresh = null;
      events.forEach(_eventBuffer.add);
    }

    try {
      replayCollector = await createSessionReplayCollector(
        sessionId: sessionId,
        collectorFactory: collectorFactory,
      );
      await replayClient.connect();
      final replayInit = await _initialize(replayClient);
      if (!replayInit.agentCapabilities.loadSession) {
        // History is genuinely unavailable on this agent — an empty thread,
        // not a failure: the session must stay usable for new prompts.
        return const [];
      }
      if (!replayClient.isConnected) {
        // The replay agent died right after the handshake — a failure, not an
        // empty thread (wrapped into the typed failure below).
        throw StateError("replay agent exited during initialization");
      }
      var received = 0;
      commandListener = AcpCommandListener(
        notifications: replayClient.notifications,
        tracker: _commandTracker,
      );
      sub = replayClient.notifications.listen((notification) {
        received++;
        dropOnError(
          operation: "replaying the history of $id",
          handle: () {
            replayCollector.consumeNotification(notification: notification);
            if (notification.method == AcpMethods.sessionUpdate) {
              final update = notification.params["update"];
              if (update is Map && update["sessionUpdate"] == "available_commands_update") {
                deferredCommandRefresh = eventMapper.map(notification);
              }
            }
          },
          answerDropped: null,
        );
      });
      final AcpNewSessionResult result;
      try {
        // A short-lived history process runs no turn, so it gets no server.
        // It still gets the live session's activation meta: the commands it
        // advertises replace the shared snapshot, which would otherwise lose
        // the commands that meta adds (Grok's Sesori skill).
        result = await AcpAgentApi(client: replayClient).loadSession(
          sessionId: sessionId,
          cwd: directory,
          sesoriMcp: null,
          meta: sessionActivationMeta(skills: _sesoriMcpAccess?.skillBundle),
          timeout: const Duration(minutes: 2),
        );
      } on AcpRpcException catch (error, stackTrace) {
        if (error.code == _rpcMethodNotFound || error.code == _rpcInvalidParams) {
          // cursor-agent rejects `session/load` for some stored sessions with
          // method-not-found / invalid-params (e.g. a session created by a
          // prior agent process, or whose worktree was moved/removed). That is
          // not a transport failure, so degrade to whatever history replayed
          // before the rejection — fail-soft like the no-loadSession branch
          // above — keeping the session openable and promptable instead of
          // 502ing the whole detail view. Nothing is memoized: every open
          // retries the load, so a rejection caused by a stale cwd recovers
          // once a later enumeration repairs the session's directory. This
          // catch is scoped to the load request alone — a rejected handshake
          // (initialize/authenticate) must keep surfacing as the typed
          // failure below, per the getSessionMessages contract.
          Log.w(
            "[$id] session/load rejected for $sessionId (code ${error.code}); "
            "showing collected history",
            error,
            stackTrace,
          );
          // A command snapshot replayed before the rejection already mutated
          // the process-global tracker, so consumers still need the refresh
          // nudge — same flush as the success path below.
          flushDeferredCommandRefresh();
          return buildReplay();
        }
        // Any other RPC error is a genuine load failure — wrapped typed below.
        rethrow;
      }
      // The load result also carries the model/mode catalog (and the loaded
      // session's current model) — capture it so the picker is populated and
      // replayed messages are stamped with the session's real model.
      captureSessionConfig(result, sessionId: sessionId, fromNewSession: false);
      // The ACP spec replays the whole thread via `session/update` BEFORE the
      // `session/load` response resolves, but cursor-agent streams later turns
      // AFTER it. Drain until the replay stream goes quiet so multi-turn history
      // is captured in full, bounded so a chatty agent can't hang the request.
      await _drainReplay(() => received);
      flushDeferredCommandRefresh();
      return buildReplay();
    } on PluginAuthenticationRequiredException {
      flushDeferredCommandRefresh();
      rethrow;
    } on Object catch (error, stackTrace) {
      flushDeferredCommandRefresh();
      _throwReplayFailure(sessionId: sessionId, error: error, stackTrace: stackTrace);
    } finally {
      try {
        await sub?.cancel();
      } on Object catch (e, st) {
        Log.w("[$id] failed to cancel replay subscription", e, st);
      }
      try {
        await commandListener?.dispose();
      } on Object catch (e, st) {
        Log.w("[$id] failed to cancel replay command subscription", e, st);
      }
      try {
        await replayClient.dispose();
      } on Object catch (e, st) {
        Log.w("[$id] failed to dispose replay client", e, st);
      }
    }
  }

  /// Replays [sessionId]'s history on the live process that holds it. The
  /// replay joins the session's turn chain while no turn is pending, so a
  /// prompt accepted meanwhile waits behind it and its output never lands in
  /// the snapshot.
  Future<List<PluginMessageWithParts>> _replayResidentHistory({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async {
    final state = _turnStates.putIfAbsent(sessionId, _SessionTurnState.new);
    if (state.pending > 0) {
      throw const PluginSessionHistoryBusyException(
        operation: "session/load history replay",
        message: "a turn is running on the live process",
      );
    }
    final replay = state.tail.then(
      (_) => _loadResidentHistory(sessionId: sessionId, collectorFactory: collectorFactory),
    );
    // Each link isolates its own failure, as _enqueueTurn's links do.
    state.tail = replay.then<void>((_) {}, onError: (Object _) {});
    return await replay;
  }

  Future<List<PluginMessageWithParts>> _loadResidentHistory({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async {
    try {
      final collector = await createSessionReplayCollector(
        sessionId: sessionId,
        collectorFactory: collectorFactory,
      );
      var received = 0;
      _liveReplaySinks[sessionId] = (notification) {
        received++;
        collector.consumeNotification(notification: notification);
      };
      // The live process keeps the session after this load, and some agents
      // replace its servers on every load, so it re-sends the session's own.
      final directory = directoryForSession(sessionId: sessionId);
      await prepareSessionDirectory(directory: directory);
      final result = await AcpAgentApi(client: await _connectedClient()).loadSession(
        sessionId: sessionId,
        cwd: directory,
        sesoriMcp: _sesoriMcpLaunchFor(sessionId: sessionId),
        meta: sessionActivationMeta(skills: _sesoriMcpAccess?.skillBundle),
        timeout: const Duration(minutes: 2),
      );
      captureSessionConfig(result, sessionId: sessionId, fromNewSession: false);
      // That load carried any fresh launch [releaseSession] asked for.
      _sesoriReloads.remove(sessionId);
      // Notifications reach the sink through async streams, so the response
      // can resolve while replayed updates are still queued.
      await _drainReplay(() => received);
      return collector.buildWithAssistantSelection(
        modelId: eventMapper.modelForSession(sessionId: sessionId),
        providerId: eventMapper.providerForSession(sessionId: sessionId),
        variant: replayVariantForSession(sessionId: sessionId),
      );
    } on PluginAuthenticationRequiredException {
      rethrow;
    } on Object catch (error, stackTrace) {
      _throwReplayFailure(sessionId: sessionId, error: error, stackTrace: stackTrace);
    } finally {
      _liveReplaySinks.remove(sessionId);
    }
  }

  /// Rethrows a failed history replay as its typed failure.
  Never _throwReplayFailure({required String sessionId, required Object error, required StackTrace stackTrace}) {
    if (error is AcpRpcException) {
      final unrestorableMessage = unrestorableSessionMessage(error: error);
      if (unrestorableMessage != null) {
        // The agent refuses to reopen this session as stored; the typed
        // failure lets the bridge serve the history it already holds.
        Error.throwWithStackTrace(
          PluginSessionUnrestorableException(
            operation: "session/load history replay",
            message: unrestorableMessage,
            cause: error,
          ),
          stackTrace,
        );
      }
    }
    // A broken replay (connect/init/auth/load failure) must stay
    // distinguishable from a genuinely empty thread: surface it as a typed
    // failure (the bridge router maps it to a 502 and the phone renders a
    // retry state) instead of swallowing it into an empty list.
    Error.throwWithStackTrace(
      PluginOperationException(
        operation: "session/load history replay",
        message: "history replay for $sessionId failed",
        cause: error,
      ),
      stackTrace,
    );
  }

  /// Waits until the replay `session/update` stream goes quiet — no new
  /// notification within one [quiet] window — bounded by [max]. [count] returns
  /// the running number of replay notifications seen so far.
  Future<void> _drainReplay(
    int Function() count, {
    Duration quiet = const Duration(milliseconds: 250),
    Duration max = const Duration(seconds: 6),
  }) async {
    var elapsed = Duration.zero;
    var last = -1;
    while (elapsed < max) {
      final snapshot = count();
      if (snapshot == last) return;
      last = snapshot;
      await Future<void>.delayed(quiet);
      elapsed += quiet;
    }
  }

  @override
  Future<List<PluginPendingQuestion>> getPendingQuestions({
    required String sessionId,
  }) async => _approvalRegistry?.pendingForSession(sessionId: sessionId) ?? const [];

  @override
  Future<List<PluginPendingPermission>> getPendingPermissions({
    required String sessionId,
  }) async => _approvalRegistry?.pendingPermissionsForSession(sessionId: sessionId) ?? const [];

  @override
  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<List<String>> answers,
  }) async {
    await _approvalRegistry?.replyQuestion(requestId: questionId, answers: answers);
  }

  @override
  Future<void> rejectQuestion({required String questionId, required String? sessionId}) async {
    // The registry is keyed by the bridge question id; it already knows the
    // session (and clears the pending entry, so awaiting-input drops), so the
    // sessionId argument is not needed here.
    await _approvalRegistry?.rejectQuestion(requestId: questionId);
  }

  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) async {
    final toolCallId = _approvalRegistry?.permissionToolCallId(requestId: requestId);
    if (_approvalRegistry?.replyPermission(requestId: requestId, reply: reply) ?? false) {
      eventMapper.recordPermissionReply(sessionId: sessionId, toolCallId: toolCallId, reply: reply);
    }
  }

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() {
    final registry = _approvalRegistry;

    // Surface a session only when it has live activity: the agent is running
    // (a `session/prompt` turn is in flight) or it is blocked awaiting a user
    // answer/permission. Idle sessions are not "active" and are dropped, which
    // also means a fully idle agent yields an empty summary (no project row) —
    // matching the OpenCode plugin's "only active worktrees" contract.
    //
    // Rows are roots; a root's running sub-agents ride along as
    // `childSessionIds` (finished children drop out). ACP has no retry
    // concept, so `isRetrying` is always false.
    // Group active sessions under the project (directory) each belongs to, so
    // the per-project activity badge lands on the right project — sessions can
    // live in different opened directories, not just the launch CWD.
    final byProject = <String, List<PluginActiveSession>>{};
    for (final sessionId in _sessionStatuses.keys) {
      // A session with any unfinished turn (running or queued behind one)
      // counts as running, so it stays active until its last turn settles.
      final running = (_turnStates[sessionId]?.pending ?? 0) > 0;
      final awaiting = registry?.hasPendingInput(sessionId: sessionId) ?? false;
      final busyChildren = childSessionTracker.busyChildIds(sessionId: sessionId);
      final autonomousRootTurn = childSessionTracker.hasRootHold(sessionId: sessionId);
      if (!running && !awaiting && busyChildren.isEmpty && !autonomousRootTurn) continue;
      (byProject[directoryForSession(sessionId: sessionId)] ??= []).add(
        PluginActiveSession(
          id: sessionId,
          mainAgentRunning: running || autonomousRootTurn,
          awaitingInput: awaiting,
          isRetrying: false,
          childSessionIds: List.unmodifiable(busyChildren),
        ),
      );
    }
    if (byProject.isEmpty) return const [];

    return [
      for (final entry in byProject.entries) PluginProjectActivitySummary(id: entry.key, activeSessions: entry.value),
    ];
  }

  Future<void> dispose() async {
    _disposed = true;
    // None of these goes out any more, even behind a turn that outlives this process.
    for (final entry in [for (final state in _turnStates.values) ...state.queue]) {
      if (entry.phase == _QueuedAcpPromptPhase.queued) entry.phase = _QueuedAcpPromptPhase.cancelled;
      entry.settleUnread(reach: PluginSesoriPromptReach.failed);
    }
    // dispose() must not throw — every step below is isolated (see
    // [_teardownConnection]); the stream closes are best-effort too.
    if (_endingProcess case final ending?) await ending;
    await _teardownConnection();
    try {
      await _childSessionChanges?.cancel();
    } on Object catch (e, st) {
      Log.w("[$id] failed to cancel child-session subscription", e, st);
    }
    _childSessionChanges = null;
    try {
      await childSessionTracker.dispose();
    } on Object catch (e, st) {
      Log.w("[$id] failed to close child-session tracker", e, st);
    }
    try {
      await _eventBuffer.close();
    } on Object catch (e, st) {
      Log.w("[$id] failed to close event buffer", e, st);
    }
    try {
      await _connected.close();
    } on Object catch (e, st) {
      Log.w("[$id] failed to close connected stream", e, st);
    }
    try {
      await _authenticationFailures.close();
    } on Object catch (e, st) {
      Log.w("[$id] failed to close authentication-failure stream", e, st);
    }
    try {
      await _workState.close();
    } on Object catch (e, st) {
      Log.w("[$id] failed to close work-state stream", e, st);
    }
  }

  void _syncWorkState() {
    final busy =
        _turnStates.values.any((state) => state.pending > 0) ||
        (_approvalRegistry?.hasAnyPendingInput ?? false) ||
        // A sub-agent and its autonomous root settlement live only inside the
        // resident process: no safe stop or suspension while either runs.
        childSessionTracker.hasActiveWork;
    _workState.set(busy ? PluginWorkState.busy : PluginWorkState.idle);
    if (_endProcessWhenUnused && !busy && _residentSessions.isEmpty && _pendingCreations == 0) _endProcess();
  }

  /// Ends the agent process on purpose; the next use starts a new one.
  void _endProcess() {
    Log.i("[$id] no other session is loaded; ending the agent process a deleted session may still be working in");
    final ending = resetConnectionAfterExit();
    _endingProcess = ending;
    unawaited(ending.whenComplete(() => _endingProcess = null));
    // No session is loaded any more, so a safe stop may go ahead.
    _workState.set(PluginWorkState.idle);
  }
}

/// What `session/close` showed about a deleted session's work.
enum _DeletedSessionClose() {
  closed,
  unknownSession,

  /// The agent refused, or offers no `session/close`.
  notConfirmed,
  unanswered,
}

/// Mutable per-session turn-queue fields. [AcpPlugin] owns all the logic —
/// this only carries the chain tail the session's turns serialize behind, the
/// count of unfinished turns, and the abort generation used to drop
/// queued-but-undispatched turns.
class _SessionTurnState() {
  /// Completion of the session's most recently queued turn.
  Future<void> tail = Future<void>.value();

  /// Settlement of this session's currently executing connect/load/selection/
  /// prompt operation. Queued turns blocked on another session's process lane
  /// do not participate in deletion's close deadline.
  Completer<void>? activeSettlement;

  /// Turns enqueued but not yet finished (including the running one).
  int pending = 0;

  /// Whether the turn at the head of the chain runs outside the agent process.
  bool runsOutsideProcess = false;

  /// The latest stop of that turn; true once no turn runs any more.
  Future<bool>? outsideStop;

  /// Existing-session prompts accepted but not yet dispatched to ACP.
  final List<_QueuedAcpPrompt> queue = [];

  /// Accepted prompts whose reach the bridge has yet to ask for, by prompt id;
  /// see [AcpPlugin.sesoriPromptReachesAgent].
  final Map<String, _QueuedAcpPrompt> unsettledPrompts = {};

  /// Effective selection of this session's in-flight `session/prompt`; null
  /// while none is in flight. A follow-up that keeps it may be steered.
  _TurnSelection? activeSelection;

  /// Bumped by abort/delete; a queued turn dispatches only if the generation
  /// it captured at enqueue time is still current.
  int generation = 0;

  /// The [generation] a user stop ended, so the turn it cancelled ends with a
  /// stopped row; null until the user first stops the session. A shutdown
  /// interrupt leaves it alone.
  int? userStopGeneration;
}

sealed class const _AcpTurn({
  required final List<Map<String, dynamic>> blocks,
  required final String messageId,
  required final ({String providerID, String modelID})? model,
  required final PluginSessionVariant? variant,
  required final String? agent,
});

final class const _InitialAcpTurn({
  required super.blocks,
  required super.messageId,
  required super.model,
  required super.variant,
  required super.agent,
}) extends _AcpTurn;

final class const _QueuedAcpTurn({
  required super.blocks,
  required super.messageId,
  required super.model,
  required super.variant,
  required super.agent,
  required final _QueuedAcpPrompt queuedPrompt,
}) extends _AcpTurn;

class _QueuedAcpPrompt({
  required PluginQueuedPrompt presentation,
  required final List<PluginPromptPart> visibleParts,

  /// Set for a prompt the bridge keeps until the agent has it.
  required final PluginPromptHold? hold,
}) {
  final PluginQueuedPrompt _presentation = presentation;
  _QueuedAcpPromptPhase phase = _QueuedAcpPromptPhase.queued;

  /// The native steering request for this follow-up, when one was sent. Its
  /// chain link waits for it before deciding whether to dispatch.
  Future<void>? steeringAttempt;

  /// Whether the prompt may go to the agent now.
  Future<bool> mayHandOver() async => await hold?.handOver() ?? true;

  /// Whether the agent got the prompt.
  final Completer<PluginSesoriPromptReach> reachesAgent = Completer<PluginSesoriPromptReach>();

  /// Settles [reachesAgent] once; later calls are ignored.
  void settleReach({required PluginSesoriPromptReach reach}) {
    if (!reachesAgent.isCompleted) reachesAgent.complete(reach);
  }

  /// Settles [reachesAgent] with [reach], unless the agent was being given the
  /// prompt: whether it has it is then unknown.
  void settleUnread({required PluginSesoriPromptReach reach}) {
    final isBeingGiven = switch (phase) {
      _QueuedAcpPromptPhase.steering || _QueuedAcpPromptPhase.writing => hold != null,
      _QueuedAcpPromptPhase.queued || _QueuedAcpPromptPhase.steered || _QueuedAcpPromptPhase.cancelled => false,
    };
    settleReach(reach: isBeingGiven ? PluginSesoriPromptReach.uncertain : reach);
  }

  PluginQueuedPrompt get presentation => _presentation.copyWith(
    dispatchState: phase == _QueuedAcpPromptPhase.queued
        ? PluginQueuedPromptDispatchState.queued
        : PluginQueuedPromptDispatchState.dispatched,
  );
}

enum _QueuedAcpPromptPhase() {
  queued,

  /// A native steering request is in flight; like [writing], the entry is
  /// dispatched and can no longer be cancelled individually.
  steering,

  /// The running turn took the input; its own link never dispatches.
  steered,
  writing,
  cancelled,
}

class const _TurnSelection({
  required final ({String providerID, String modelID})? model,
  required final PluginSessionVariant? variant,
  required final String? agent,
});

/// A held session's reload failed after the session was closed for it, so it
/// is no longer loaded on the agent: never a refusal that marks it resident.
final class _ReloadAfterCloseException({required final Object cause}) implements Exception {
  @override
  String toString() => "Reload after close failed: $cause";
}
