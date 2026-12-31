import "dart:math";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show Harness;

import "api/cursor_acp_api.dart";
import "api/models/cursor_mcp_tool_dto.dart";
import "cursor_approval_registry.dart";
import "cursor_binary.dart";
import "cursor_event_mapper.dart";
import "models/cursor_catalog_models.dart";
import "repositories/cursor_catalog_repository.dart";
import "repositories/cursor_generated_image_reader.dart";
import "repositories/cursor_sesori_server_name_repository.dart";
import "repositories/mappers/cursor_subagent_mapper.dart";
import "repositories/mappers/cursor_task_mapper.dart";
import "repositories/trackers/cursor_task_replay_tracker.dart";
import "services/cursor_catalog_service.dart";
import "services/cursor_session_cleanup_service.dart";
import "services/cursor_session_options_service.dart";
import "services/cursor_workspace_trust_service.dart";
import "trackers/cursor_catalog_tracker.dart";

/// Cursor backend over ACP plus Cursor's config-option model picker.
///
/// Cursor uses standard ACP cancellation to stop an active turn before a
/// same-session follow-up dispatches. A selection write Cursor rejects fails
/// the turn through the base fail-closed selection policy, so a turn never runs
/// on options the user did not pick.
class CursorPlugin._({
  required super.launchSpec,
  required super.launchDirectory,
  required CursorEventMapper mapper,
  required super.childSessionTracker,
  required final CursorCatalogService _catalogService,
  required final AcpCommandListener _catalogCommandListener,
  required final CursorCatalogTracker _catalogTracker,
  required CursorSessionOptionsService cursorSessionOptionsService,
  required final AcpSessionConfigurationTracker _configurationTracker,
  required final CursorTaskMapper _taskMapper,
  required super.commandTracker,
  required final CursorSessionCleanupService _sessionCleanupService,
  required final CursorWorkspaceTrustService _workspaceTrust,
  required final CursorSesoriServerNameRepository _sesoriServerNames,
  required super.processFactory,
  required super.sesoriMcp,
}) extends AcpPlugin implements PersistedSessionCleanupApi {
  static final String pluginId = Harness.cursor.name;
  static const String _providerId = "cursor";

  /// Draws each session's server name, which must not be guessable ahead of
  /// time by whoever writes an `mcp.json`.
  final Random _launchNames = Random.secure();

  factory({
    String binaryPath = CursorBinary.defaultBinary,
    required String launchDirectory,
    required String? apiEndpoint,
    required AcpProcessFactory processFactory,
    required SesoriMcpAccess? sesoriMcp,
    required CursorSessionCleanupService sessionCleanupService,
    required CursorWorkspaceTrustService workspaceTrust,
    required CursorSesoriServerNameRepository sesoriServerNames,
  }) {
    final launchSpec = CursorBinary.launchSpec(
      binary: binaryPath,
      cwd: launchDirectory,
      apiEndpoint: apiEndpoint,
    );
    final catalogApi = CursorAcpApi(
      launchSpec: launchSpec,
      processFactory: processFactory,
      pluginId: pluginId,
    );
    final catalogRepository = CursorCatalogRepository(
      api: catalogApi,
      launchScope: launchDirectory,
    );
    final catalogTracker = CursorCatalogTracker();
    final commandTracker = AcpCommandTracker(selectionCommands: const {});
    final childSessionTracker = AcpChildSessionTracker();
    final stagedCommandTracker = AcpCommandTracker(selectionCommands: const {});
    final configurationTracker = AcpSessionConfigurationTracker();
    const taskMapper = CursorTaskMapper();
    final catalogCommandListener = AcpCommandListener(
      notifications: catalogApi.notifications,
      tracker: stagedCommandTracker,
    );
    final catalogService = CursorCatalogService(
      repository: catalogRepository,
      tracker: catalogTracker,
      commandTracker: commandTracker,
      stagedCommandTracker: stagedCommandTracker,
      totalTimeout: const Duration(seconds: 12),
      maxCandidates: 8,
    );
    final cursorSessionOptionsService = CursorSessionOptionsService(
      catalogService: catalogService,
      catalogTracker: catalogTracker,
      commandTracker: commandTracker,
      workspaceTrust: workspaceTrust,
      launchDirectory: launchDirectory,
    );
    // The mapper needs the plugin's active-turn resolver and the plugin is
    // constructed with the mapper; `plugin` is assigned immediately below,
    // before any notification can invoke the closure.
    late final CursorPlugin plugin;
    final mapper = CursorEventMapper(
      launchDirectory: launchDirectory,
      pluginId: pluginId,
      configurationTracker: configurationTracker,
      childSessions: childSessionTracker,
      generatedImageReader: const CursorGeneratedImageReader(),
      subagentMapper: const CursorSubagentMapper(),
      activeSessionResolver: () => plugin.activeTurnSessionId,
    );
    return plugin = CursorPlugin._(
      launchSpec: launchSpec,
      launchDirectory: launchDirectory,
      childSessionTracker: childSessionTracker,
      mapper: mapper,
      processFactory: processFactory,
      sesoriMcp: sesoriMcp,
      catalogService: catalogService,
      catalogCommandListener: catalogCommandListener,
      catalogTracker: catalogTracker,
      cursorSessionOptionsService: cursorSessionOptionsService,
      configurationTracker: configurationTracker,
      taskMapper: taskMapper,
      commandTracker: commandTracker,
      sessionCleanupService: sessionCleanupService,
      workspaceTrust: workspaceTrust,
      sesoriServerNames: sesoriServerNames,
    );
  }

  this
    : super(
        id: pluginId,
        agentDisplayName: "Cursor",
        eventMapper: mapper,
      );

  final CursorSessionOptionsService _sessionOptionsService = cursorSessionOptionsService;
  String? _appliedModelId;
  String? _appliedModeId;
  String? _appliedThoughtLevelId;

  /// cursor-agent's `session/list` reads its one global `acp-sessions` store in a
  /// single unpaged reply; `cwd` only filters it (read in the pinned 2026.12.15 bundle).
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.complete;

  @override
  String? get authMethodId => CursorBinary.acpAuthMethodId;

  /// Cursor's `authenticate` also goes over the network, so only its own
  /// refusal means nobody is signed in. Any other answer, such as no
  /// connection, stays a failure the next message retries.
  @override
  Object mapInitializationFailure({required Object error}) {
    if (error is! PluginAuthenticationRequiredException) return error;
    final cause = error.cause;
    if (cause is! AcpRpcException) return error;
    if (!_refusesLogin(error: cause)) return cause;
    return PluginAuthenticationRequiredException(
      operation: error.operation,
      actionHint: CursorBinary.loginActionHint(binaryPath: launchSpec.command),
      recovery: error.recovery,
      message: error.message,
      cause: cause,
    );
  }

  /// A login the server rejects comes with the server's status in `details`.
  /// Without any login Cursor starts its browser sign-in, and says in `message`
  /// that no browser opened (as on a server) or that nobody finished it.
  static bool _refusesLogin({required AcpRpcException error}) =>
      error.isAuthRequired ||
      switch (error.data) {
        {"details": final String details} => details.startsWith("[unauthenticated]"),
        {"message": final String message} =>
          message.startsWith("Failed to open browser for login") || message.startsWith("Login failed or timed out"),
        _ => false,
      };

  /// Cursor caches Anthropic models for 5 minutes. Its other models cache
  /// for 30 minutes or longer, which Sesori treats as unknown.
  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async {
    final modelId =
        _configurationTracker.snapshotForSession(sessionId: sessionId).modelId ?? _catalogTracker.currentModelId;
    if (modelId == null) return null;
    final family = modelId.split(RegExp("[-.]")).first;
    return _anthropicFamilies.contains(family) ? const Duration(minutes: 5) : null;
  }

  /// The first word of Cursor's ids for Anthropic models, such as `sonnet-4.6`.
  static const Set<String> _anthropicFamilies = {"claude", "sonnet", "opus", "haiku", "fable"};

  @override
  Future<AcpSessionReplayCollector> createSessionReplayCollector({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async {
    final standardCollector = collectorFactory(toolPartSuppression: null);
    return CursorTaskReplayTracker(
      sessionId: sessionId,
      standardCollector: standardCollector,
      taskMapper: _taskMapper,
    );
  }

  /// Cursor refuses sessions in folders it does not trust; opening a project
  /// in Sesori trusts it.
  @override
  Future<void> prepareSessionDirectory({required String directory}) => _workspaceTrust.trust(directory: directory);

  @override
  AcpScopedStopCapability get scopedStopCapability => AcpScopedStopCapability.rootSessionCancel;

  @override
  Map<String, dynamic>? get initializeCapabilityMeta => CursorBinary.acpCapabilityMeta;

  @override
  AcpApprovalRegistry buildApprovalRegistry({required AcpStdioClient client}) {
    return CursorApprovalRegistry(
      client: client,
      emit: emitActivityEvent,
      onFireAndForgetNotification: handleAgentNotification,
      idGenerator: null,
      activeSessionResolver: () => activeTurnSessionId,
      sesoriServerNameOf: connectedSesoriServerName,
    );
  }

  @override
  SesoriMcpLaunch harnessSesoriLaunch({required SesoriMcpLaunch launch, required String? sessionId}) {
    // A session keeps its name: its transcript has it, and Cursor calls the
    // tools again by the name it finds there.
    final kept = sessionId == null ? null : _sesoriServerNames.nameOf(sessionId: sessionId);
    return SesoriMcpLaunch(
      serverName: kept ?? CursorMcpProtocol.launchServerName(random: _launchNames),
      url: launch.url,
      token: launch.token,
      carriesAgentTools: launch.carriesAgentTools,
    );
  }

  @override
  void onSesoriLaunchBound({required SesoriMcpLaunch launch, required String sessionId}) =>
      _sesoriServerNames.keep(sessionId: sessionId, serverName: launch.serverName);

  @override
  Future<void> deleteSession(String sessionId) async {
    await super.deleteSession(sessionId);
    _sesoriServerNames.forget(sessionId: sessionId);
  }

  @override
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) {
    final capture = _catalogService.captureSessionConfig(
      result: result,
      fromNewSession: fromNewSession,
      thoughtLevelModelId: null,
      captureThoughtLevelDefault: fromNewSession,
    );
    _applyCaptureToEventMapper(capture: capture, sessionId: sessionId);
  }

  void _applyCaptureToEventMapper({
    required CursorCatalogCaptureResult capture,
    required String? sessionId,
  }) {
    _configurationTracker.setProcessDefaults(
      modelId: _catalogTracker.currentModelId,
      providerId: _providerId,
    );
    final loadedModelId = capture.loadedModelId;
    if (sessionId != null && loadedModelId != null) {
      _configurationTracker.setSessionOverride(
        sessionId: sessionId,
        modelId: loadedModelId,
        providerId: _providerId,
      );
    }
  }

  /// Refuses a send whose model, mode or reasoning level Cursor's catalog no
  /// longer lists. [applyTurnSelection] skips an unlisted option, so the turn
  /// would otherwise run on whatever Cursor last had. An option kind the
  /// catalog has not reported yet is not checked.
  @override
  Future<void> validateTurnSelection({
    required String operation,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    final requestedModel = model?.modelID;
    final hasRequestedModel = requestedModel != null && requestedModel.isNotEmpty;
    if (hasRequestedModel && _catalogTracker.models.isNotEmpty && !_catalogTracker.hasModel(modelId: requestedModel)) {
      throw PluginStaleOptionsException(operation: operation, message: "Cursor no longer offers the selected model");
    }
    if (agent != null &&
        agent.isNotEmpty &&
        _catalogTracker.modes.isNotEmpty &&
        _catalogTracker.resolveModeId(agent: agent) == null) {
      throw PluginStaleOptionsException(operation: operation, message: "Cursor no longer offers the selected mode");
    }
    final requestedVariant = variant?.id;
    if (requestedVariant == null || requestedVariant.isEmpty) return;
    final modelId = hasRequestedModel
        ? requestedModel
        : _configurationTracker.snapshotForSession(sessionId: sessionId).modelId ?? _catalogTracker.currentModelId;
    // The variants the picker offers: the model's own, else the provisional set.
    final variants = modelId == null ? const <String>[] : _catalogTracker.variantsForModel(modelId: modelId);
    if (variants.isNotEmpty && !variants.contains(requestedVariant)) {
      throw PluginStaleOptionsException(
        operation: operation,
        message: "Cursor no longer offers the selected reasoning level",
      );
    }
  }

  @override
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    final requestedModel = model?.modelID;
    final useDefault = requestedModel == null || requestedModel.isEmpty;
    final targetModel = useDefault
        ? _configurationTracker.snapshotForSession(sessionId: sessionId).modelId
        : requestedModel;
    final modelConfigId = _catalogTracker.modelConfigId;
    if (targetModel != null &&
        targetModel.isNotEmpty &&
        modelConfigId != null &&
        _catalogTracker.hasModel(modelId: targetModel)) {
      if (targetModel != _appliedModelId) {
        await _setConfig(
          configRepository: configRepository,
          sessionId: sessionId,
          configId: modelConfigId,
          value: targetModel,
        );
        _appliedModelId = targetModel;
        _appliedThoughtLevelId = null;
      }
      _configurationTracker.setSessionOverride(
        sessionId: sessionId,
        modelId: targetModel,
        providerId: _providerId,
      );
    }

    final requestedMode = _catalogTracker.resolveModeId(agent: agent) ?? _catalogTracker.defaultModeId;
    final modeConfigId = _catalogTracker.modeConfigId;
    if (requestedMode != null &&
        modeConfigId != null &&
        _catalogTracker.hasModeOption(modeId: requestedMode) &&
        requestedMode != _appliedModeId) {
      await _setConfig(
        configRepository: configRepository,
        sessionId: sessionId,
        configId: modeConfigId,
        value: requestedMode,
      );
      _appliedModeId = requestedMode;
    }

    final thoughtLevelModelId =
        _configurationTracker.snapshotForSession(sessionId: sessionId).modelId ?? _catalogTracker.currentModelId;
    final thoughtLevel = thoughtLevelModelId == null
        ? null
        : _catalogTracker.thoughtLevelForModel(modelId: thoughtLevelModelId);
    final requestedThoughtLevel = variant != null && variant.id.isNotEmpty ? variant.id : thoughtLevel?.defaultValue;
    if (requestedThoughtLevel != null &&
        thoughtLevel != null &&
        requestedThoughtLevel != _appliedThoughtLevelId &&
        thoughtLevel.variants.contains(requestedThoughtLevel)) {
      await _setConfig(
        configRepository: configRepository,
        sessionId: sessionId,
        configId: thoughtLevel.configId,
        value: requestedThoughtLevel,
      );
      _appliedThoughtLevelId = requestedThoughtLevel;
    }
  }

  Future<void> _setConfig({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required String configId,
    required String value,
  }) async {
    final AcpNewSessionResult? result;
    try {
      result = await configRepository.setConfigOption(
        sessionId: sessionId,
        configId: configId,
        value: value,
      );
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(
        PluginStaleOptionsException(
          operation: "session/set_config_option",
          message: "Cursor rejected $configId=$value",
          cause: error,
        ),
        stack,
      );
    }
    if (result == null) return;
    final capture = _catalogService.captureSessionConfig(
      result: result,
      fromNewSession: false,
      thoughtLevelModelId: configId == _catalogTracker.modelConfigId ? value : null,
      captureThoughtLevelDefault: configId == _catalogTracker.modelConfigId,
    );
    _applyCaptureToEventMapper(capture: capture, sessionId: sessionId);
  }

  @override
  void onConnectionReset() {
    _appliedModelId = null;
    _appliedModeId = null;
    _appliedThoughtLevelId = null;
  }

  Future<void> warmCatalog() async {
    try {
      await _sessionOptionsService.warmCatalog();
    } on Object catch (error, stack) {
      Log.w(
        "[cursor] warmCatalog failed; will populate lazily",
        error,
        stack,
      );
    }
  }

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) =>
      _sessionOptionsService.listCommands(projectId: projectId);

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => _sessionOptionsService.getSessionOptions(
    projectId: projectId,
    discoveryMode: discoveryMode,
  );

  @override
  String commandForDispatch({required String command}) => _sessionOptionsService.backendCommandFor(command: command);

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) async {
    return await _sessionOptionsService.listAgents(projectId: projectId);
  }

  @override
  Future<void> deletePersistedSession({required String backendSessionId}) {
    // A session deleted while Cursor was not running.
    _sesoriServerNames.forget(sessionId: backendSessionId);
    return _sessionCleanupService.deletePersistedSession(
      backendSessionId: backendSessionId,
    );
  }

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) async {
    return await _sessionOptionsService.listProviders(projectId: projectId);
  }

  @override
  Future<void> dispose() async {
    try {
      await _catalogCommandListener.dispose();
    } on Object catch (error, stack) {
      Log.w("[cursor] failed to dispose catalog command listener", error, stack);
    }
    try {
      await _catalogService.dispose();
    } on Object catch (error, stack) {
      Log.w("[cursor] failed to dispose catalog service", error, stack);
    }
    await _sesoriServerNames.flush();
    await super.dispose();
  }
}
