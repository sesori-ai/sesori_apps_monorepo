import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/omp_acp_api.dart";
import "api/omp_user_mcp_api.dart";
import "models/omp_catalog_models.dart";
import "omp_approval_registry.dart";
import "omp_binary.dart";
import "omp_event_mapper.dart";
import "omp_identity.dart";
import "repositories/mappers/omp_harness_turn_mapper.dart";
import "repositories/mappers/omp_skill_mapper.dart";
import "repositories/omp_catalog_repository.dart";
import "repositories/omp_session_cleanup_repository.dart";
import "repositories/omp_steering_repository.dart";
import "services/omp_catalog_service.dart";
import "services/omp_session_cleanup_service.dart";
import "services/omp_session_options_service.dart";
import "services/omp_steering_service.dart";
import "trackers/omp_catalog_tracker.dart";
import "trackers/omp_compaction_tracker.dart";

/// Oh My Pi backend over ACP.
///
/// OMP replaces an in-flight same-session turn when another `session/prompt`
/// arrives, so a busy follow-up is steered through `_session/steering` when the
/// process advertises it and otherwise uses the shared stop-and-send. It
/// supports standard form elicitation. Independent sessions retain stock ACP's
/// per-session turn lanes, while project-scoped model/mode/thinking catalog and
/// persisted-session cleanup run over isolated scratch processes.
class OmpPlugin._({
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required final OmpCatalogService _catalogService,
  required final OmpSessionOptionsService _ompSessionOptionsService,
  required final OmpSessionCleanupService _cleanupService,
  required final OmpSteeringService _steeringService,
  required final OmpEventMapper _ompEventMapper,
  required final AcpProcessFactory _replaySpawn,
  required super.processFactory,
  required super.sesoriMcp,
}) extends AcpPlugin implements PersistedSessionCleanupApi {
  factory({
    required String binaryPath,
    required String launchDirectory,
    required String? scratchDirectory,
    required AcpProcessFactory processFactory,
    required SesoriMcpAccess? sesoriMcp,
    required OmpUserMcpApi userMcp,
    required ServerClock clock,
  }) {
    final launchSpec = OmpBinary.launchSpec(
      binary: binaryPath,
      cwd: launchDirectory,
      sessionDirectory: null,
    );
    final configurationTracker = AcpSessionConfigurationTracker();
    final commandTracker = AcpCommandTracker(selectionCommands: OmpCatalogRepository.selectionCommands);
    final childSessionTracker = AcpChildSessionTracker();
    // Read at every spawn, so a restarted process picks up a toggle. The
    // catalog lease gets the skills too, so the app's command list shows them.
    Future<AcpProcessHandle> spawn(AcpLaunchSpec spec) => processFactory(
      spec.withArguments(arguments: OmpBinary.skillArguments(skills: sesoriMcp?.skillBundle)),
    );
    // Only the live process loads the user's MCP servers; the catalog,
    // cleanup and history-replay processes would start them for nothing. A
    // broken user config or overlay write must not stop OMP from starting.
    Future<AcpProcessHandle> liveSpawn(AcpLaunchSpec spec) async {
      List<String> overlay = const [];
      try {
        overlay = await userMcp.overlayArguments();
      } on Object catch (error, stack) {
        // Safe to log whole: the API redacts parse errors, and a FileSystemException names only its path and OS error.
        Log.w("[${OmpPluginIdentity.id}] starting without the user's MCP servers", error, stack);
      }
      return await spawn(spec.withArguments(arguments: overlay));
    }

    final catalogApi = OmpAcpApi(
      binaryPath: binaryPath,
      processFactory: spawn,
      logTag: "${OmpPluginIdentity.id}-catalog",
      isolateSessionHistory: true,
      scratchParent: scratchDirectory,
    );
    final catalogRepository = OmpCatalogRepository(api: catalogApi);
    final catalogTracker = OmpCatalogTracker();
    final catalogService = OmpCatalogService(
      repository: catalogRepository,
      tracker: catalogTracker,
      totalTimeout: const Duration(seconds: 20),
    );
    final ompSessionOptionsService = OmpSessionOptionsService(
      catalogService: catalogService,
      tracker: catalogTracker,
      repository: catalogRepository,
      configurationTracker: configurationTracker,
      launchDirectory: launchDirectory,
    );
    final cleanupService = OmpSessionCleanupService(
      repository: OmpSessionCleanupRepository(
        api: OmpAcpApi(
          binaryPath: binaryPath,
          processFactory: processFactory,
          logTag: "${OmpPluginIdentity.id}-cleanup",
          isolateSessionHistory: false,
          scratchParent: scratchDirectory,
        ),
      ),
      launchDirectory: launchDirectory,
      totalTimeout: const Duration(seconds: 20),
      maxPages: 50,
    );
    late final OmpPlugin plugin;
    final eventMapper = OmpEventMapper(
      launchDirectory: launchDirectory,
      pluginId: OmpPluginIdentity.id,
      configurationTracker: configurationTracker,
      childSessions: childSessionTracker,
      compactionTracker: OmpCompactionTracker(clock: clock),
      hasPendingTurn: ({required sessionId}) => plugin.hasPendingTurn(sessionId: sessionId),
      clock: clock,
    );
    return plugin = OmpPlugin._(
      launchSpec: launchSpec,
      launchDirectory: launchDirectory,
      childSessionTracker: childSessionTracker,
      eventMapper: eventMapper,
      ompEventMapper: eventMapper,
      commandTracker: commandTracker,
      catalogService: catalogService,
      ompSessionOptionsService: ompSessionOptionsService,
      cleanupService: cleanupService,
      steeringService: OmpSteeringService(repository: OmpSteeringRepository(api: catalogApi)),
      processFactory: liveSpawn,
      replaySpawn: spawn,
      sesoriMcp: sesoriMcp,
    );
  }

  this
    : super(
        id: OmpPluginIdentity.id,
        agentDisplayName: OmpPluginIdentity.displayName,
      );

  /// OMP's unfiltered `session/list` scans every session bucket (`SessionManager.listAll`)
  /// in 50-row pages with `nextCursor`; the cwd form only reads one bucket.
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.complete;

  @override
  String? get authMethodId => OmpBinary.acpAuthMethodId;

  @override
  AcpProcessFactory get replayProcessFactory => _replaySpawn;

  /// Oh My Pi caches for 5 minutes by default ("short" retention), and an
  /// Anthropic subscription seat for an hour. The seat is not visible over
  /// ACP, so this answers the shorter life, which stays warm on either.
  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async => const Duration(minutes: 5);

  @override
  bool get supportsFormElicitation => true;

  /// On 18.19.0 and 18.20.0, a second `omp acp` process that loads a session
  /// this process holds writes a full copy as a new "open-elsewhere" session
  /// when it exits, which shows up as a duplicate untitled session (18.20.1
  /// stopped writing it; PATH installs can still be older). Loading it on
  /// the holding process returns the session already in memory and writes
  /// nothing.
  @override
  bool get replaysResidentHistoryOnLiveProcess => true;

  @override
  AcpApprovalRegistry buildApprovalRegistry({required AcpStdioClient client}) => OmpApprovalRegistry(
    client: client,
    emit: emitActivityEvent,
    idGenerator: null,
    activeSessionResolver: () => activeTurnSessionId,
  );

  /// From 18.18.9 until 18.20.1 (fixed there, not in 18.20.0), ACP session
  /// deletion persists an empty untitled replacement session
  /// (https://github.com/can1357/oh-my-pi/issues/19068), and `session/new`
  /// alone still writes an empty untitled session file at once, which
  /// `session/list` returns with `messageCount` 0 through 19.4.6. From 19.4.7
  /// OMP hides those stubs from `session/list` itself and deletes them on
  /// `session/close` (verified on 19.4.8); the filter stays for older PATH
  /// installs. An entry with zero messages and no title holds nothing to
  /// show: it is that leftover or a session never prompted, and one Sesori
  /// created keeps its bridge row.
  /// A missing or non-int count keeps the entry.
  @override
  bool includeListedSession({required AcpSessionInfo info}) {
    final title = info.title;
    final hasTitle = title != null && title.trim().isNotEmpty;
    final messageCount = info.metadata?["messageCount"];
    return hasTitle || messageCount is! int || messageCount != 0;
  }

  /// OMP advertises `_session/steering` per process in its `initialize`
  /// result. Without it, follow-ups keep the shared stop-and-send.
  @override
  bool get supportsActiveTurnSteering {
    final result = initializeResult;
    return result != null && _steeringService.supportsSteering(result: result);
  }

  @override
  Future<AcpSteeringOutcome> steerActiveTurn({
    required AcpStdioClient client,
    required String sessionId,
    required List<Map<String, dynamic>> prompt,
  }) => _steeringService.steer(client: client, sessionId: sessionId, prompt: prompt);

  /// OMP before 18.20.1 answers `-32003` ("Agent is already processing…")
  /// when its session runs a turn no client prompt owns, such as the wake it
  /// starts for a background job's result after a prompt ends. Steering is
  /// refused then too, and OMP rejects the prompt before recording it. From
  /// 18.20.1 the prompt stays open until the job's follow-up turn ends and
  /// OMP queues a second prompt instead (verified on 18.21.0).
  @override
  bool isBusyPromptRejection({required AcpRpcException error}) => error.code == _sessionBusyCode;

  static const int _sessionBusyCode = -32003;

  @override
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) => _ompSessionOptionsService.captureSessionConfig(
    result,
    sessionId: sessionId,
    fromNewSession: fromNewSession,
  );

  @override
  Future<void> validateTurnSelection({
    required String operation,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async => _ompSessionOptionsService.validateTurnSelection(
    operation: operation,
    sessionId: sessionId,
    projectId: knownSessionDirectory(sessionId: sessionId),
    model: model,
    variant: variant,
    agent: agent,
  );

  @override
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    await _ompSessionOptionsService.applyTurnSelection(
      configRepository: configRepository,
      sessionId: sessionId,
      projectId: directoryForSession(sessionId: sessionId),
      model: model,
      variant: variant,
      agent: agent,
    );
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async {
    final result = await _ompSessionOptionsService.getSessionOptions(
      projectId: projectId,
      discoveryMode: discoveryMode,
    );
    return switch (result) {
      OmpOptionsObserved(:final options) => PluginSessionOptionsDiscoveryResult.observed(options: options),
      OmpOptionsNoModels() => const PluginSessionOptionsDiscoveryResult.authenticationRequired(
        actionHint: "Open OMP locally, run /login, then retry.",
      ),
      OmpOptionsDiscoveryFailed() => const PluginSessionOptionsDiscoveryResult.failed(),
    };
  }

  @override
  Future<List<PluginMessageWithParts>> replaySessionMessages({required String sessionId}) async =>
      const OmpSkillMapper().nameSkillRuns(
        messages: const OmpHarnessTurnMapper().withoutHarnessTurns(
          messages: await super.replaySessionMessages(sessionId: sessionId),
        ),
      );

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) =>
      _ompSessionOptionsService.listCommands(projectId: projectId);

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) =>
      _ompSessionOptionsService.listAgents(projectId: projectId);

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) =>
      _ompSessionOptionsService.listProviders(projectId: projectId);

  @override
  Future<void> deletePersistedSession({required String backendSessionId}) =>
      _cleanupService.deletePersistedSession(backendSessionId: backendSessionId);

  @override
  Future<void> deleteSession(String sessionId) async {
    await super.deleteSession(sessionId);
    _ompSessionOptionsService.forgetSession(sessionId: sessionId);
  }

  @override
  void onConnectionReset() {
    _ompSessionOptionsService.resetConnection();
    _ompEventMapper.endCompactionsAfterExit().forEach(emitEvent);
  }

  /// A running automatic compaction keeps its session busy: OMP is working,
  /// and holds a prompt sent meanwhile until the compaction ends. A turn
  /// waiting on a provider retry shows that retry.
  @override
  Future<Map<String, PluginSessionStatus>> getSessionStatuses() async {
    final statuses = await super.getSessionStatuses();
    final compacting = _ompEventMapper.compactingSessionIds;
    final retrying = _ompEventMapper.retryStatuses;
    if (compacting.isEmpty && retrying.isEmpty) return statuses;
    return Map.unmodifiable({
      ...statuses,
      for (final sessionId in compacting) sessionId: const PluginSessionStatus.busy(),
      ...retrying,
    });
  }

  @override
  Iterable<BridgeSseEvent> mapPromptFailure({
    required String sessionId,
    required Object error,
  }) {
    if (!_isMissingModel(error)) return const [];
    return [
      BridgeSseTuiToastShow(
        sessionID: sessionId,
        title: "Oh My Pi needs a model",
        message: "Open OMP locally, run /login, then retry.",
        variant: "warning",
      ),
    ];
  }

  /// From 18.6.3, OMP refuses to reopen a stored session whose saved model can
  /// no longer be used (renamed id, removed credentials, removed local model)
  /// and fails `session/load`/`session/resume` with an internal error whose
  /// details read `Could not restore model <provider/id>`. Upstream fails
  /// closed on purpose, so explain it rather than show the internal error.
  @override
  String? unrestorableSessionMessage({required AcpRpcException error}) {
    const prefix = "Could not restore model ";
    if (error case AcpRpcException(code: -32603, data: {"details": final String details})
        when details.startsWith(prefix)) {
      final model = details.substring(prefix.length).trim();
      return "${OmpPluginIdentity.displayName} can no longer restore this session's model ($model).";
    }
    return null;
  }

  @override
  Future<void> dispose() async {
    try {
      await _catalogService.dispose();
    } on Object catch (error, stack) {
      Log.w("[${OmpPluginIdentity.id}] failed to dispose catalog service", error, stack);
    }
    try {
      await _cleanupService.dispose();
    } on Object catch (error, stack) {
      Log.w("[${OmpPluginIdentity.id}] failed to dispose cleanup service", error, stack);
    }
    await super.dispose();
  }

  static bool _isMissingModel(Object error) {
    if (error is! AcpRpcException || error.code != -32603) return false;
    final data = error.data;
    if (data is! Map) return false;
    final details = data["details"];
    return details is String && details.startsWith("No model selected.");
  }
}
