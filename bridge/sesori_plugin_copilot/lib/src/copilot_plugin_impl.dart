import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/copilot_catalog_probe_api.dart";
import "copilot_approval_registry.dart";
import "copilot_binary.dart";
import "copilot_event_mapper.dart";
import "copilot_identity.dart";
import "repositories/copilot_catalog_repository.dart";
import "services/copilot_session_options_service.dart";

/// GitHub Copilot CLI backend over standard ACP v1.
///
/// It supports standard cancellation. Since 1.0.115 Copilot sends its
/// `ask_user` questions as standard ACP form elicitation when the client
/// advertises forms.
class CopilotPlugin._({
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required CopilotSessionOptionsService copilotSessionOptionsService,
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
    final commandTracker = AcpCommandTracker(selectionCommands: CopilotCatalogRepository.selectionCommands);
    final childSessionTracker = AcpChildSessionTracker();
    final launchSpec = CopilotBinary.launchSpec(
      binary: binaryPath,
      cwd: launchDirectory,
      environment: environment,
    );
    // Read at every spawn, so a restarted process picks up a toggle. The
    // catalog probe gets the skills too, so the app's command list shows them.
    Future<AcpProcessHandle> spawn(AcpLaunchSpec spec) => processFactory(
      spec.withArguments(arguments: CopilotBinary.skillArguments(skills: sesoriMcp?.skillBundle)),
    );
    final copilotSessionOptionsService = CopilotSessionOptionsService(
      commandTracker: commandTracker,
      configurationTracker: configurationTracker,
      repository: CopilotCatalogRepository(
        api: CopilotCatalogProbeApi(
          client: AcpStdioClient(
            launchSpec: launchSpec,
            processFactory: spawn,
            logTag: "copilot-catalog",
          ),
        ),
      ),
      launchDirectory: launchDirectory,
      discoveryTimeout: const Duration(seconds: 12),
    );
    return CopilotPlugin._(
      launchSpec: launchSpec,
      launchDirectory: launchDirectory,
      childSessionTracker: childSessionTracker,
      eventMapper: CopilotEventMapper(
        launchDirectory: launchDirectory,
        pluginId: CopilotPluginIdentity.id,
        configurationTracker: configurationTracker,
        childSessions: childSessionTracker,
      ),
      commandTracker: commandTracker,
      copilotSessionOptionsService: copilotSessionOptionsService,
      processFactory: spawn,
      sesoriMcp: sesoriMcp,
    );
  }

  this
    : super(
        id: CopilotPluginIdentity.id,
        agentDisplayName: CopilotPluginIdentity.displayName,
      );

  final CopilotSessionOptionsService _copilotSessionOptionsService = copilotSessionOptionsService;

  /// Copilot's unfiltered `session/list` returns every directory's sessions, not
  /// the launch directory's, in 50-row pages chained by `nextCursor`, with no
  /// overall cap; `cwd` only filters it (live-checked on 1.0.129 with 686
  /// sessions across three directories).
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.complete;

  @override
  String? get authMethodId => CopilotBinary.acpAuthMethodId;

  @override
  String? get authenticationFailureActionHint =>
      super.authenticationFailureActionHint == null ? null : CopilotBinary.loginActionHint;

  @override
  bool get supportsFormElicitation => true;

  @override
  Map<String, dynamic>? get initializeCapabilityMeta => CopilotBinary.acpCapabilityMeta;

  CopilotApprovalRegistry? _copilotApprovalRegistry;

  @override
  AcpApprovalRegistry buildApprovalRegistry({required AcpStdioClient client}) =>
      _copilotApprovalRegistry = CopilotApprovalRegistry(
        client: client,
        emit: emitActivityEvent,
        idGenerator: null,
        activeSessionResolver: () => activeTurnSessionId,
      );

  @override
  void handleAgentNotification(AcpNotification notification) {
    super.handleAgentNotification(notification);
    _copilotApprovalRegistry?.followSessionUpdate(params: notification.params);
  }

  @override
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) => _copilotSessionOptionsService.captureSessionConfig(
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
    final reasoningModelId = model?.providerID == CopilotPluginIdentity.id ? model?.modelID : null;
    if (!_copilotSessionOptionsService.hasSnapshot) {
      await _requireOptions(
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
        reasoningModelId: reasoningModelId,
      );
    }
    if (variant != null && !_copilotSessionOptionsService.hasReasoningForModel(modelId: reasoningModelId)) {
      await _requireOptions(
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
        reasoningModelId: reasoningModelId,
      );
    }
    _copilotSessionOptionsService.validateTurnSelection(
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
  }) => _copilotSessionOptionsService.applyTurnSelection(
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
  Future<List<PluginAgent>> getAgents({required String projectId}) async {
    await _requireOptions(discoveryMode: PluginSessionOptionsDiscoveryMode.reuse, reasoningModelId: null);
    return _copilotSessionOptionsService.agents;
  }

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) async {
    await _requireOptions(discoveryMode: PluginSessionOptionsDiscoveryMode.reuse, reasoningModelId: null);
    return _copilotSessionOptionsService.providers;
  }

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) async {
    await _requireOptions(discoveryMode: PluginSessionOptionsDiscoveryMode.reuse, reasoningModelId: null);
    return _copilotSessionOptionsService.commands;
  }

  @override
  void onConnectionReset() => _copilotSessionOptionsService.resetConnection();

  Future<PluginSessionOptionsDiscoveryResult> _discoverOptions({
    required PluginSessionOptionsDiscoveryMode discoveryMode,
    required String? reasoningModelId,
  }) => _copilotSessionOptionsService.getSessionOptions(
    discoveryMode: discoveryMode,
    reasoningModelId: reasoningModelId,
  );

  Future<void> _requireOptions({
    required PluginSessionOptionsDiscoveryMode discoveryMode,
    required String? reasoningModelId,
  }) async {
    final result = await _discoverOptions(discoveryMode: discoveryMode, reasoningModelId: reasoningModelId);
    if (result is PluginSessionOptionsDiscoveryFailed) {
      final failure = _copilotSessionOptionsService.lastDiscoveryFailure;
      if (failure == null) {
        throw const PluginOperationException(
          operation: "session/options",
          message: "GitHub Copilot session options could not be discovered",
        );
      }
      Error.throwWithStackTrace(failure.error, failure.stack);
    }
  }

  /// Copilot joins a prompt's text blocks into one replayed user chunk
  /// (verified 1.0.129), so none continues another.
  @override
  Future<AcpSessionReplayCollector> createSessionReplayCollector({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async => AcpWholeUserChunkReplayCollector(
    standardCollector: collectorFactory(toolPartSuppression: null),
    continuesUserMessage: ({required text}) => false,
  );

  @override
  Future<void> dispose() async {
    try {
      await _copilotSessionOptionsService.dispose();
    } on Object catch (error, stack) {
      Log.w("[${CopilotPluginIdentity.id}] failed to dispose session option discovery", error, stack);
    }
    await super.dispose();
  }
}
