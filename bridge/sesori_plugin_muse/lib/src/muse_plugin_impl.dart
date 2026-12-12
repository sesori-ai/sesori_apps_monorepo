import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/muse_catalog_probe_api.dart";
import "muse_binary.dart";
import "muse_identity.dart";
import "repositories/muse_catalog_repository.dart";
import "services/muse_session_options_service.dart";

/// Muse Code backend over standard ACP v1.
class MusePlugin._({
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required MuseSessionOptionsService museSessionOptionsService,
  required super.processFactory,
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
    final commandTracker = AcpCommandTracker(selectionCommands: MuseCatalogRepository.selectionCommands);
    final childSessionTracker = AcpChildSessionTracker();
    final launchSpec = MuseBinary.launchSpec(
      binary: binaryPath,
      cwd: launchDirectory,
      environment: environment,
      trustWorkspace: true,
    );
    final catalogLaunchSpec = MuseBinary.launchSpec(
      binary: binaryPath,
      cwd: launchDirectory,
      environment: environment,
      trustWorkspace: false,
    );
    final museSessionOptionsService = MuseSessionOptionsService(
      commandTracker: commandTracker,
      configurationTracker: configurationTracker,
      repository: MuseCatalogRepository(
        api: MuseCatalogProbeApi(
          client: AcpStdioClient(
            launchSpec: catalogLaunchSpec,
            processFactory: processFactory,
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
      eventMapper: AcpEventMapper(
        launchDirectory: launchDirectory,
        pluginId: MusePluginIdentity.id,
        configurationTracker: configurationTracker,
        childSessions: childSessionTracker,
      ),
      commandTracker: commandTracker,
      museSessionOptionsService: museSessionOptionsService,
      processFactory: processFactory,
      sesoriMcp: sesoriMcp,
    );
  }

  this
    : super(
        id: MusePluginIdentity.id,
        agentDisplayName: MusePluginIdentity.displayName,
      );

  final MuseSessionOptionsService _museSessionOptionsService = museSessionOptionsService;

  /// Muse's only method, `muse-login`, is a browser device-code flow. While
  /// logged out it mints a new device code at Meta and fails, because the
  /// bridge cannot show the link; so the handshake skips it. Muse checks its
  /// login itself and refuses `session/new` until `muse login` has run.
  @override
  bool get authenticatesOnConnect => false;

  /// Muse locks a session to the process that holds it: a second process's
  /// `session/load` fails with -32021 "already in use" (1.4.28). The holding
  /// process replays it.
  @override
  bool get replaysResidentHistoryOnLiveProcess => true;

  /// A login that expired after setup shows up here, on the live process.
  @override
  Future<PluginSession> createSession({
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
    try {
      return await super.createSession(
        directory: directory,
        parentSessionId: parentSessionId,
        parts: parts,
        origin: origin,
        userVisibleText: userVisibleText,
        variant: variant,
        fastMode: fastMode,
        agent: agent,
        model: model,
      );
    } on AcpRpcException catch (error, stack) {
      Error.throwWithStackTrace(MuseBinary.mapSessionNewFailure(error: error), stack);
    }
  }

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
