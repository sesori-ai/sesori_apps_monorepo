import "dart:async";
import "dart:io" as io;

import "package:http/io_client.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show createLoopbackDirectHttpClient;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show Harness;

import "../open_code_raw_http_client.dart";
import "../runtime/open_code_managed_api.dart";
import "../sse/sse_connection.dart";
import "api/opencode_v2_api.dart";
import "api/sesori_bridge_mcp_api.dart";
import "mappers/v2_form_answer_mapper.dart";
import "mappers/v2_form_answer_validator.dart";
import "repositories/opencode_v2_activity_tracker.dart";
import "repositories/opencode_v2_command_echo_tracker.dart";
import "repositories/opencode_v2_compaction_tracker.dart";
import "repositories/opencode_v2_repository.dart";
import "repositories/opencode_v2_turn_usage_tracker.dart";
import "repositories/v2_message_mapper.dart";
import "repositories/v2_model_mapper.dart";
import "repositories/v2_sesori_tools_repository.dart";
import "services/opencode_v2_service.dart";
import "services/v2_mcp_authentication_service.dart";
import "services/v2_sesori_tools_service.dart";
import "sse/v2_event_mapper.dart";
import "sse/v2_event_parser.dart";

/// V2 composition and transport lifetime. Domain behavior stays in the service.
class OpenCodeV2Plugin._({
  required final OpenCodeV2Service _service,
  required final io.HttpClient _httpClient,
  required final String? _scratchRoot,
  required final bool _outlivesBridge,
  required String serverUrl,
  required String? password,
  required void Function() onConnected,
  required void Function() onDisconnected,
}) implements
    OpenCodeManagedApi,
    FinishedTurnPluginApi,
    McpManagementPluginApi,
    McpAuthenticationPluginApi,
    RestartImpactPluginApi {
  /// OpenCode 2 can run commands in the background but lists none.
  @override
  Future<PluginRestartImpact> restartImpact() async => _outlivesBridge
      ? const PluginRestartGoesOn()
      : throw const PluginOperationException(
          operation: "restartImpact",
          statusCode: 501,
          message: "OpenCode doesn't list its background commands",
        );

  static final _id = Harness.opencode.name;
  static const _parser = V2EventParser();
  final _eventBuffer = BufferedUntilFirstListener<BridgeSseEvent>();
  final _workState = PluginWorkStateController(initial: PluginWorkState.unknown);
  late final SseConnection _sseConnection;
  Future<void>? _initializeFuture;
  bool _disposed = false;

  factory({
    required String serverUrl,
    required String? password,

    /// The bridge's scratch root: the folder sent with requests that name none.
    /// Null for an attached server, whose machine may not have this folder;
    /// such requests then name no folder.
    required String? scratchRoot,

    /// Whether the server runs on when the bridge stops.
    required bool outlivesBridge,

    /// Null when the server cannot carry Sesori's tools.
    required SesoriMcpAccess? sesoriMcp,
    required PathAccessGuard pathAccess,
    required void Function() onConnected,
    required void Function() onDisconnected,
  }) {
    final httpClient = createLoopbackDirectHttpClient()..maxConnectionsPerHost = openCodeMaxConnectionsPerHost;
    final modelMapper = V2ModelMapper(pluginId: _id);
    const messageMapper = V2MessageMapper();
    final client = IOClient(httpClient);
    final api = OpenCodeV2Api(
      client: OpenCodeRawHttpClient(serverURL: serverUrl, password: password, client: client),
      defaultDirectory: scratchRoot,
    );
    final repository = OpenCodeV2Repository(api: api, modelMapper: modelMapper, messageMapper: messageMapper);
    return OpenCodeV2Plugin._(
      service: OpenCodeV2Service(
        repository: repository,
        tracker: OpenCodeV2ActivityTracker(),
        compactions: OpenCodeV2CompactionTracker(),
        commandEchoes: OpenCodeV2CommandEchoTracker(),
        turnUsage: OpenCodeV2TurnUsageTracker(),
        mapper: V2EventMapper(modelMapper: modelMapper, messageMapper: messageMapper),
        modelMapper: modelMapper,
        formAnswerMapper: const V2FormAnswerMapper(),
        formAnswerValidator: const V2FormAnswerValidator(),
        pathAccess: pathAccess,
        mcpAuthentication: V2McpAuthenticationService(repository: repository, pollInterval: const Duration(seconds: 1)),
        sesoriTools: sesoriMcp == null
            ? null
            : V2SesoriToolsService(
                repository: V2SesoriToolsRepository(
                  api: api,
                  bridge: SesoriBridgeMcpApi(client: client),
                ),
                access: sesoriMcp,
                idleRelease: const Duration(hours: 1),
                retryDelay: const Duration(seconds: 30),
                attachWait: const Duration(seconds: 5),
              ),
      ),
      httpClient: httpClient,
      scratchRoot: scratchRoot,
      outlivesBridge: outlivesBridge,
      serverUrl: serverUrl,
      password: password,
      onConnected: onConnected,
      onDisconnected: onDisconnected,
    );
  }

  this {
    _sseConnection = SseConnection(
      targetUrl: serverUrl,
      eventPath: "/api/event",
      password: password,
      onEvent: _handleEvent,
      onReconnect: _refresh,
      onConnected: onConnected,
      onDisconnected: () {
        _service.invalidateBaseline();
        _syncWorkState();
        onDisconnected();
      },
    );
  }

  @override
  String get id => _id;
  @override
  bool get carriesSesoriTools => _service.carriesSesoriTools;
  @override
  Stream<BridgeSseEvent> get events => _eventBuffer.stream;
  @override
  Stream<PluginWorkState> get workState => _workState.stream;
  @override
  PluginWorkState get currentWorkState => _workState.current;

  @override
  Future<PluginMcpInventoryResult> getMcpInventory({required PluginMcpScope scope}) =>
      _service.getMcpInventory(scope: scope);
  @override
  Future<PluginMcpActionResult> executeMcpServerAction({
    required PluginMcpServerTarget target,
    required PluginMcpServerAction action,
  }) => _service.executeMcpServerAction(target: target, action: action);

  @override
  Future<PluginMcpAuthenticationOperation> beginMcpAuthentication({required PluginMcpServerTarget target}) =>
      _service.beginMcpAuthentication(target: target);

  @override
  Future<PluginMcpActionEffectScope> forgetMcpAuthentication({required PluginMcpServerTarget target}) =>
      _service.forgetMcpAuthentication(target: target);

  @override
  Future<void> initialize() => _initializeFuture ??= _initialize();

  Future<void> _initialize() async {
    ({Object error, StackTrace stackTrace})? failure;
    try {
      // Folder-less requests name the scratch root, so it must exist first.
      if (_scratchRoot case final scratchRoot?) {
        await io.Directory(scratchRoot).create(recursive: true);
      }
      await _refresh();
    } on Object catch (error, stackTrace) {
      failure = (error: error, stackTrace: stackTrace);
    }
    if (!_disposed) {
      _sseConnection.start(recoverOnFirstConnect: failure != null);
      if (failure == null) await _sseConnection.firstConnected;
    }
    if (failure case (:final error, :final stackTrace)?) Error.throwWithStackTrace(error, stackTrace);
  }

  Future<void> _refresh() async {
    try {
      final statusChanges = await _service.coldStart();
      if (!_disposed) {
        statusChanges.forEach(_eventBuffer.add);
        _eventBuffer.add(const BridgeSseProjectUpdated());
      }
    } finally {
      if (!_disposed) _syncWorkState();
    }
  }

  Future<void> _handleEvent(String rawData) async {
    if (_disposed) return;
    final envelope = _parser.parse(rawData: rawData);
    if (envelope == null) return;
    final events = await _service.handleEvent(envelope: envelope);
    if (_disposed) return;
    _syncWorkState();
    events.forEach(_eventBuffer.add);
  }

  void _syncWorkState() => _workState.set(_service.workState);

  Future<void> _reply({required Future<void> request}) async {
    await request;
    if (_disposed) return;
    _syncWorkState();
    _eventBuffer.add(const BridgeSseProjectUpdated());
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _sseConnection.stop();
    await Future.wait([_service.disposeMcpAuthentication(), _service.disposeSesoriTools()]);
    _httpClient.close(force: true);
    _service.reset();
    await Future.wait([_eventBuffer.close(), _workState.close()]);
  }

  @override
  Future<Set<String>> interruptActiveWork({required Duration budget}) => () async {
    final ids = await _service.interruptActiveWork();
    if (ids.isNotEmpty && currentWorkState != PluginWorkState.idle) {
      await workState.firstWhere((state) => state == PluginWorkState.idle);
    }
    return ids;
  }().timeout(budget);

  @override
  Future<void> warmUpCommandCatalog() async {
    if (!_disposed) await _service.getCommands(projectId: null);
  }

  @override
  Future<List<PluginProject>> getProjects() => _service.getProjects();
  @override
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({required PluginCatalogCancellationSignal cancellation}) =>
      _service.readCatalogSnapshot(cancellation: cancellation);
  @override
  Future<PluginProject> getProject(String projectId) => _service.getProject(projectId: projectId);
  @override
  Future<List<PluginSession>> getSessions({required String projectId}) => _service.getSessions(projectId: projectId);
  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) => _service.getChildSessions(sessionId: sessionId);
  @override
  Future<Map<String, PluginSessionStatus>> getSessionStatuses() => _service.getSessionStatuses();
  @override
  Future<DateTime?> newestTurnFinishedAt({required String sessionId}) =>
      _service.newestTurnFinishedAt(sessionId: sessionId);
  @override
  Future<List<PluginMessageWithParts>> getSessionMessages(String sessionId) =>
      _service.getMessages(sessionId: sessionId);
  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) => _service.getAgents(projectId: projectId);
  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) =>
      _service.getProviders(projectId: projectId);
  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) => _service.getCommands(projectId: projectId);
  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => _service.getSessionOptions(projectId: projectId);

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
  }) => _service.createSession(
    directory: directory,
    parentSessionId: parentSessionId,
    parts: parts,
    agent: agent,
    model: model,
    variant: variant,
  );
  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) =>
      _service.renameSession(sessionId: sessionId, title: title);
  @override
  Future<void> deleteSession(String sessionId) => _service.deleteSession(sessionId: sessionId);
  @override
  Future<void> archiveSession({required String sessionId}) => _service.archiveSession(sessionId: sessionId);
  @override
  Future<void> deleteWorkspace({required String projectId, required String worktreePath}) =>
      _service.deleteWorkspace(projectId: projectId, worktreePath: worktreePath);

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
  }) => _service.sendPrompt(
    sessionId: sessionId,
    promptId: promptId,
    parts: parts,
    agent: agent,
    model: model,
    variant: variant,
  );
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
  }) => _service.sendCommand(
    sessionId: sessionId,
    promptId: promptId,
    command: command,
    arguments: arguments,
    userVisibleArguments: userVisibleArguments,
    agent: agent,
    model: model,
    variant: variant,
  );

  /// Posts OpenCode's native session compaction, even when a project command
  /// shares the compaction name.
  @override
  Future<PluginCompactionResult> compactSession({
    required String? accountId,
    required String sessionId,
    required String promptId,
  }) async => await _service.compactIfQuiet(sessionId: sessionId, promptId: promptId)
      ? PluginCompactionResult.accepted
      : PluginCompactionResult.sessionBusy;

  @override
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  }) => _service.abortSession(sessionId: sessionId, subAgents: subAgents);
  @override
  Future<List<PluginPendingQuestion>> getPendingQuestions({required String sessionId}) =>
      _service.getPendingQuestions(sessionId: sessionId);
  @override
  Future<List<PluginPendingPermission>> getPendingPermissions({required String sessionId}) =>
      _service.getPendingPermissions(sessionId: sessionId);
  @override
  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<List<String>> answers,
  }) => _reply(
    request: _service.replyToQuestion(questionId: questionId, sessionId: sessionId, answers: answers),
  );
  @override
  Future<void> rejectQuestion({required String questionId, required String? sessionId}) => _reply(
    request: _service.rejectQuestion(questionId: questionId, sessionId: sessionId),
  );
  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) => _reply(
    request: _service.replyToPermission(requestId: requestId, sessionId: sessionId, reply: reply),
  );
  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => _service.buildSummary();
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
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) async => false;
  @override
  Future<PluginSessionSelection?> getSessionSelection({required String sessionId}) =>
      _service.getSessionSelection(sessionId: sessionId);

  @override
  Future<bool> historyConflatesModels({required String modelId, required String otherModelId}) async => false;

  /// OpenCode lists Sesori's tools per folder on an unbound grant, which
  /// carries the agent tools when Sesori had a profile as it was minted, and
  /// checks each call against its root session's own grant. So this reopens
  /// a folder socket opened before that, or one whose `tools/list` got no
  /// valid answer from the bridge, and drops the session's call grant when it
  /// was minted before the first profile, so its next call gets a fresh one.
  /// It keeps the folder while a socket swap would drop calls in flight.
  @override
  Future<PluginSessionRelease> releaseSession({required String sessionId}) =>
      _service.releaseSession(sessionId: sessionId);

  /// The OpenCode server holds every session, so none needs a start.
  @override
  Future<void> startSessionProcess({required String? accountId, required String sessionId}) async {}

  @override
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async =>
      PluginSessionReadiness.unavailable;

  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) => _service.promptCacheLife(sessionId: sessionId);
}
