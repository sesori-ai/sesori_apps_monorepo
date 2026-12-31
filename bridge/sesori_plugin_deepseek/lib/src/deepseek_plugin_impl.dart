import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/deepseek_acp_api.dart";
import "api/models/deepseek_protocol_dto.dart";
import "deepseek_approval_registry.dart";
import "deepseek_event_mapper.dart";
import "repositories/deepseek_history_repository.dart";
import "runtime/deepseek_probed_version.dart";
import "services/deepseek_session_options_service.dart";
import "services/deepseek_session_service.dart";

class DeepSeekPlugin({
  required super.launchSpec,
  required super.launchDirectory,
  required final DeepSeekEventMapper mapper,
  required super.childSessionTracker,
  required final DeepSeekAcpApi api,
  required final DeepSeekHistoryRepository historyRepository,
  required final DeepSeekSessionService deepSeekSessionService,
  required final DeepSeekSessionOptionsService deepSeekSessionOptionsService,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
  required final DeepSeekProbedVersion probedVersion,
}) extends AcpPlugin implements SesoriToolsPluginApi {
  this
    : super(
        id: mapper.pluginId,
        agentDisplayName: "DeepSeek",
        eventMapper: mapper,
      );

  /// The adapter's unfiltered `session/list` reads every project under the
  /// bridge-owned state directory in keyset pages; `cwd` only filters that scan.
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.complete;

  DeepSeekApprovalRegistry? _deepSeekApprovalRegistry;

  @override
  AcpApprovalRegistry buildApprovalRegistry({required AcpStdioClient client}) =>
      _deepSeekApprovalRegistry = DeepSeekApprovalRegistry(
        client: client,
        emit: emitActivityEvent,
        idGenerator: null,
        activeSessionResolver: () => activeTurnSessionId,
        api: api,
      );

  @override
  void handleAgentNotification(AcpNotification notification) {
    super.handleAgentNotification(notification);
    _deepSeekApprovalRegistry?.followSessionUpdate(params: notification.params);
  }

  @override
  AcpScopedStopCapability get scopedStopCapability => AcpScopedStopCapability.completeNativeAtomic;

  @override
  Future<AcpScopedStopResult> stopScopedTree({
    required AcpStdioClient client,
    required AcpScopedStopTarget target,
  }) => deepSeekSessionService.stopScopedTree(client: client, target: target);

  @override
  Future<AcpChildCancelResult> cancelChild({
    required AcpStdioClient client,
    required String sessionId,
    required String childSessionId,
  }) => deepSeekSessionService.cancelChild(client: client, sessionId: sessionId, childSessionId: childSessionId);

  /// Adapters before 0.3.0 reject `mcpServers`, so only newer ones get Sesori's tools.
  @override
  bool get carriesSesoriTools => switch (initializeResult) {
    final result? => DeepSeekSessionService.carriesSesoriTools(
      adapterVersion: deepSeekSessionService.adapterVersion(initializeResult: result),
    ),
    null => false,
  };

  /// Asked for every new session, load and release, so a replacement process
  /// running an older adapter gets no server, not even a session's cached launch.
  @override
  bool get offersSesoriServer => carriesSesoriTools;

  @override
  void captureLiveInitializeResult(AcpInitializeResult result) => mapper.resetLiveState();

  /// Also records the running adapter's version, so the descriptor answers
  /// for it while the plugin is stopped.
  @override
  void validateInitializeResult(AcpInitializeResult result) {
    probedVersion.record(version: deepSeekSessionService.adapterVersion(initializeResult: result));
    deepSeekSessionService.validateInitializeResult(result);
  }

  @override
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) => deepSeekSessionOptionsService.captureSessionConfig(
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
  }) async => deepSeekSessionOptionsService.validateTurnSelection(
    operation: operation,
    sessionId: sessionId,
    cwd: directoryForSession(sessionId: sessionId),
    model: model,
    variant: variant,
  );

  @override
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) => deepSeekSessionOptionsService.applyTurnSelection(
    configRepository: configRepository,
    sessionId: sessionId,
    model: model,
    variant: variant,
  );

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async => await deepSeekSessionOptionsService.getSessionOptions(
    client: await requireConnectedClient(),
    cwd: projectId,
  );

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) async =>
      await deepSeekSessionOptionsService.listAgents(
        client: await requireConnectedClient(),
        cwd: projectId,
      );

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) async =>
      await deepSeekSessionOptionsService.listProviders(
        client: await requireConnectedClient(),
        cwd: projectId,
      );

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) async =>
      await deepSeekSessionOptionsService.listCommands(
        client: await requireConnectedClient(),
        cwd: projectId ?? launchDirectory,
      );

  /// DeepSeek serves its commands from its own catalog, not an ACP
  /// `available_commands_update`.
  @override
  Future<List<PluginCommand>> replayCommands({required String sessionId}) async =>
      await getCommands(projectId: directoryForSession(sessionId: sessionId));

  Map<String, dynamic>? _sessionMetadata(AcpSessionInfo info) {
    final value = info.metadata?[DeepSeekAcpApi.initializeMetadataKey];
    return value is Map ? value.cast<String, dynamic>() : null;
  }

  @override
  String? sessionParentId(AcpSessionInfo info) {
    final value = _sessionMetadata(info)?["parentSessionId"];
    return value is String && value.trim().isNotEmpty ? value : null;
  }

  @override
  int? sessionCreatedAtMs(AcpSessionInfo info) {
    final createdAt = _sessionMetadata(info)?["createdAt"];
    return switch (createdAt) {
      final num value => value.round(),
      final String value => DateTime.tryParse(value)?.millisecondsSinceEpoch,
      _ => super.sessionCreatedAtMs(info),
    };
  }

  @override
  Map<String, dynamic>? outboundPromptMeta({
    required String sessionId,
    required String messageId,
  }) => {
    DeepSeekAcpApi.initializeMetadataKey: DeepSeekPromptMetadataDto(messageId: messageId).toJson(),
  };

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async {
    final persistedSessions = await listAllSessions(knownDirectories: const {});
    return deepSeekSessionService.getChildSessions(
      sessionId: sessionId,
      directory: mapper.projectForSession(
        sessionId: childSessionTracker.rootOf(sessionId: sessionId),
      ),
      persistedSessions: persistedSessions,
    );
  }

  @override
  Future<List<PluginMessageWithParts>> replaySessionMessages({required String sessionId}) async =>
      await historyRepository.getMessages(
        client: await requireConnectedClient(),
        sessionId: sessionId,
      );

  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) async =>
      await deepSeekSessionService.rename(
        client: await requireConnectedClient(),
        sessionId: sessionId,
        title: title,
        directory: directoryForSession(sessionId: sessionId),
      );
}
