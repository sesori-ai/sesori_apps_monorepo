import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/muse_catalog_probe_api.dart";
import "muse_binary.dart";
import "muse_event_mapper.dart";
import "muse_identity.dart";
import "repositories/muse_catalog_repository.dart";
import "serve/muse_serve_agent.dart";
import "services/muse_session_options_service.dart";

/// Muse Code backend: `muse serve` behind [MuseServeAgent], so the shared ACP
/// machinery drives it.
class MusePlugin._({
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required MuseSessionOptionsService museSessionOptionsService,
  required super.processFactory,
  required final AcpProcessFactory _replayProcessFactory,
  required super.sesoriMcp,
}) extends AcpPlugin {
  factory({
    required String binaryPath,
    required String launchDirectory,
    required Map<String, String> environment,
    required AcpProcessFactory processFactory,
    required SesoriMcpAccess? sesoriMcp,
  }) {
    final configurationTracker = AcpSessionConfigurationTracker();
    final commandTracker = AcpCommandTracker(selectionCommands: const {});
    final childSessionTracker = AcpChildSessionTracker();
    final liveProcessFactory = MuseServeAgent.processFactory(spawn: processFactory, readOnly: false);
    final launchSpec = MuseBinary.serveLaunchSpec(
      binary: binaryPath,
      cwd: launchDirectory,
      environment: environment,
    );
    final museSessionOptionsService = MuseSessionOptionsService(
      commandTracker: commandTracker,
      configurationTracker: configurationTracker,
      repository: MuseCatalogRepository(
        api: MuseCatalogProbeApi(
          client: AcpStdioClient(
            launchSpec: launchSpec,
            processFactory: liveProcessFactory,
            logTag: "muse-catalog",
          ),
        ),
      ),
      launchDirectory: launchDirectory,
      discoveryTimeout: const Duration(seconds: 12),
    );
    return MusePlugin._(
      launchSpec: launchSpec,
      launchDirectory: launchDirectory,
      childSessionTracker: childSessionTracker,
      eventMapper: MuseEventMapper(
        launchDirectory: launchDirectory,
        pluginId: MusePluginIdentity.id,
        configurationTracker: configurationTracker,
        childSessions: childSessionTracker,
      ),
      commandTracker: commandTracker,
      museSessionOptionsService: museSessionOptionsService,
      processFactory: liveProcessFactory,
      replayProcessFactory: MuseServeAgent.processFactory(spawn: processFactory, readOnly: true),
      sesoriMcp: sesoriMcp,
    );
  }

  this
    : super(
        id: MusePluginIdentity.id,
        agentDisplayName: MusePluginIdentity.displayName,
      );

  final MuseSessionOptionsService _museSessionOptionsService = museSessionOptionsService;

  /// Muse's `session/list` treats `workspaceRoot` as an optional filter over every
  /// stored session, paged with `nextCursor`; each row carries its root (1.5.1
  /// schema).
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.complete;

  /// `MuseServeAgent` advertises no auth method: Muse checks its own login and
  /// fails a logged-out turn with the login hint.
  @override
  bool get authenticatesOnConnect => false;

  /// Muse locks a session to the process that holds it, so the holding
  /// process replays it, reading it there without resuming it again.
  @override
  bool get replaysResidentHistoryOnLiveProcess => true;

  /// History for a session this process doesn't hold is read by a read-only
  /// endpoint, which never resumes it.
  @override
  AcpProcessFactory get replayProcessFactory => _replayProcessFactory;

  /// A logged-out Muse starts sessions but fails each turn as ACP
  /// `auth_required`, so the turn's error comes with a login toast.
  @override
  Iterable<BridgeSseEvent> mapPromptFailure({required String sessionId, required Object error}) => [
    if (error is AcpRpcException && error.isAuthRequired) ...[
      BridgeSseSessionSignInFailed(sessionID: sessionId, failsHarness: false),
      BridgeSseTuiToastShow(
        sessionID: sessionId,
        title: "Muse Code needs a login",
        message: MuseBinary.loginActionHint,
        variant: "warning",
      ),
    ],
  ];

  @override
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) => _museSessionOptionsService.captureSessionConfig(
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
  }) async {
    if (model == null && variant == null && agent == null) return;
    final reasoningModelId = model?.providerID == MusePluginIdentity.id ? model?.modelID : null;
    if (!_museSessionOptionsService.hasSnapshot) {
      await _requireOptions(
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
        reasoningModelId: reasoningModelId,
      );
    }
    if (variant != null && !_museSessionOptionsService.hasReasoningForModel(modelId: reasoningModelId)) {
      await _requireOptions(
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
        reasoningModelId: reasoningModelId,
      );
    }
    _museSessionOptionsService.validateTurnSelection(
      operation: operation,
      model: model,
      variant: variant,
      agent: agent,
    );
  }

  @override
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) => _museSessionOptionsService.applyTurnSelection(
    configRepository: configRepository,
    sessionId: sessionId,
    model: model,
    variant: variant,
    agent: agent,
  );

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => _discoverOptions(discoveryMode: discoveryMode, reasoningModelId: null);

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) async => _museSessionOptionsService.agents;

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) async {
    await _requireOptions(discoveryMode: PluginSessionOptionsDiscoveryMode.reuse, reasoningModelId: null);
    return _museSessionOptionsService.providers;
  }

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) async {
    await _requireOptions(discoveryMode: PluginSessionOptionsDiscoveryMode.reuse, reasoningModelId: null);
    return _museSessionOptionsService.commands;
  }

  @override
  void onConnectionReset() => _museSessionOptionsService.resetConnection();

  Future<PluginSessionOptionsDiscoveryResult> _discoverOptions({
    required PluginSessionOptionsDiscoveryMode discoveryMode,
    required String? reasoningModelId,
  }) => _museSessionOptionsService.getSessionOptions(
    discoveryMode: discoveryMode,
    reasoningModelId: reasoningModelId,
  );

  Future<void> _requireOptions({
    required PluginSessionOptionsDiscoveryMode discoveryMode,
    required String? reasoningModelId,
  }) async {
    final result = await _discoverOptions(discoveryMode: discoveryMode, reasoningModelId: reasoningModelId);
    if (result is PluginSessionOptionsDiscoveryFailed) {
      final failure = _museSessionOptionsService.lastDiscoveryFailure;
      if (failure == null) {
        throw const PluginOperationException(
          operation: "session/options",
          message: "Muse Code session options could not be discovered",
        );
      }
      Error.throwWithStackTrace(failure.error, failure.stack);
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _museSessionOptionsService.dispose();
    } on Object catch (error, stack) {
      Log.w("[${MusePluginIdentity.id}] failed to dispose session option discovery", error, stack);
    }
    await super.dispose();
  }
}
