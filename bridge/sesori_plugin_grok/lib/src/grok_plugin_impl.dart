import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/grok_acp_api.dart";
import "api/grok_session_store_api.dart";
import "api/models/grok_session_notification_dto.dart";
import "grok_approval_registry.dart";
import "grok_binary.dart";
import "grok_event_mapper.dart";
import "grok_identity.dart";
import "repositories/grok_catalog_repository.dart";
import "repositories/grok_session_catalog_repository.dart";
import "repositories/grok_session_config_repository.dart";
import "repositories/grok_session_control_repository.dart";
import "repositories/grok_session_history_repository.dart";
import "repositories/grok_turn_usage_repository.dart";
import "repositories/mappers/grok_session_replay_collector.dart";
import "services/grok_session_options_service.dart";
import "services/grok_session_service.dart";
import "services/grok_turn_usage_service.dart";
import "trackers/grok_catalog_tracker.dart";
import "trackers/grok_compaction_tracker.dart";
import "trackers/grok_turn_usage_tracker.dart";

/// Grok Build backend over ACP v1 with plugin-local legacy model selection.
class GrokPlugin._({
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
  required GrokSessionOptionsService grokSessionOptionsService,
  required final GrokSessionService _sessionService,
  required final GrokTurnUsageService _turnUsageService,
}) extends AcpPlugin {
  factory({
    required String binaryPath,
    required String launchDirectory,
    required Map<String, String> environment,
    required AcpProcessFactory processFactory,
    required SesoriMcpAccess? sesoriMcp,
    required ServerClock clock,
  }) {
    final configurationTracker = AcpSessionConfigurationTracker();
    // Grok's native `/always-approve` skips every permission prompt, which the
    // session's approval mode owns.
    final commandTracker = AcpCommandTracker(selectionCommands: const {"always-approve"});
    final childSessionTracker = AcpChildSessionTracker();
    final api = GrokAcpApi(
      binaryPath: binaryPath,
      processFactory: processFactory,
      environment: environment,
    );
    final grokSessionOptionsService = GrokSessionOptionsService(
      catalogRepository: GrokCatalogRepository(api: api),
      configRepository: GrokSessionConfigRepository(api: api),
      catalogTracker: GrokCatalogTracker(),
      configurationTracker: configurationTracker,
      commandTracker: commandTracker,
      launchDirectory: launchDirectory,
      pluginId: GrokPluginIdentity.id,
      displayName: GrokPluginIdentity.displayName,
      discoveryTimeout: const Duration(seconds: 15),
    );
    final sessionStoreApi = GrokSessionStoreApi.forHome(
      environment: environment,
      pluginId: GrokPluginIdentity.id,
    );
    final turnUsageTracker = GrokTurnUsageTracker();
    final sessionCatalogRepository = GrokSessionCatalogRepository(api: sessionStoreApi);
    return GrokPlugin._(
      launchSpec: GrokBinary.launchSpec(
        binary: binaryPath,
        cwd: launchDirectory,
        environment: environment,
      ),
      launchDirectory: launchDirectory,
      childSessionTracker: childSessionTracker,
      eventMapper: GrokEventMapper(
        launchDirectory: launchDirectory,
        pluginId: GrokPluginIdentity.id,
        configurationTracker: configurationTracker,
        childSessions: childSessionTracker,
        compactionTracker: GrokCompactionTracker(clock: clock),
        turnUsageTracker: turnUsageTracker,
      ),
      commandTracker: commandTracker,
      processFactory: processFactory,
      sesoriMcp: sesoriMcp,
      grokSessionOptionsService: grokSessionOptionsService,
      sessionService: GrokSessionService(
        catalogRepository: sessionCatalogRepository,
        controlRepository: GrokSessionControlRepository(api: api),
        historyRepository: GrokSessionHistoryRepository(api: sessionStoreApi),
        liveTracker: childSessionTracker,
      ),
      turnUsageService: GrokTurnUsageService(
        repository: GrokTurnUsageRepository(api: api, tracker: turnUsageTracker),
      ),
    );
  }

  this
    : super(
        id: GrokPluginIdentity.id,
        agentDisplayName: GrokPluginIdentity.displayName,
      );

  final GrokSessionOptionsService _grokSessionOptionsService = grokSessionOptionsService;

  /// Grok's paged `session/list` stops at its over-fetch cap (about 100 rows)
  /// across every directory, so older sessions need the per-directory form.
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.partial;

  /// Since 2.0 one Grok process owns an open session, so a second process may
  /// not load it for its history.
  @override
  bool get replaysResidentHistoryOnLiveProcess => true;

  @override
  AcpScopedStopCapability get scopedStopCapability => AcpScopedStopCapability.perChildSnapshot;

  /// `_meta.pluginDirs` loads Sesori's Claude-style plugin for this session
  /// only, so its skills surface as `sesori:<name>`. A Grok without the field
  /// ignores it, where `agent --plugin-dir` would stop the process starting.
  @override
  Map<String, dynamic>? sessionActivationMeta({required SesoriSkillBundle? skills}) => switch (skills) {
    final skills? => {
      "pluginDirs": [skills.pluginRoot],
    },
    null => null,
  };

  @override
  Future<AcpChildCancelResult> cancelChild({
    required AcpStdioClient client,
    required String sessionId,
    required String childSessionId,
  }) => _sessionService.cancelChild(
    client: client,
    parentSessionId: sessionId,
    childSessionId: childSessionId,
  );

  @override
  AcpApprovalRegistry buildApprovalRegistry({required AcpStdioClient client}) => GrokApprovalRegistry(
    client: client,
    emit: emitActivityEvent,
    idGenerator: null,
    activeSessionResolver: () => activeTurnSessionId,
    holdsSesoriServer: holdsSesoriServer,
  );

  @override
  Set<String> get authMethodAllowlist => GrokAcpApi.headlessAuthMethodIds;

  @override
  String? get authenticationFailureActionHint => super.authenticationFailureActionHint == null
      ? null
      : "Run `grok login` or configure a headless Grok credential locally, then retry.";

  @override
  void validateInitializeResult(AcpInitializeResult result) =>
      _grokSessionOptionsService.validateInitializeResult(result: result);

  @override
  void captureLiveInitializeResult(AcpInitializeResult result) =>
      _grokSessionOptionsService.captureInitializeResult(result: result);

  @override
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) => _grokSessionOptionsService.captureSessionConfig(
    result: result,
    sessionId: sessionId,
    fromNewSession: fromNewSession,
  );

  @override
  String? replayVariantForSession({required String sessionId}) =>
      _grokSessionOptionsService.reasoningEffortForSession(sessionId: sessionId);

  @override
  Future<AcpSessionReplayCollector> createSessionReplayCollector({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async {
    final context = await _sessionService.prepareReplayContext(
      sessionId: sessionId,
      fallbackDirectory: directoryForSession(sessionId: sessionId),
    );
    return GrokSessionReplayCollector(
      sessionId: sessionId,
      standardCollector: collectorFactory(
        toolPartSuppression: GrokSessionProtocol.isSpawnSubagentUpdate,
      ),
      context: context,
    );
  }

  @override
  Future<void> validateTurnSelection({
    required String operation,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async => _grokSessionOptionsService.validateTurnSelection(
    operation: operation,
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
    final liveClient = client;
    if (liveClient == null) throw StateError("Grok ACP client is not connected");
    await _grokSessionOptionsService.applyTurnSelection(
      liveClient: liveClient,
      sessionId: sessionId,
      model: model,
      variant: variant,
    );
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => _grokSessionOptionsService.getSessionOptions(discoveryMode: discoveryMode);

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) => _grokSessionOptionsService.listAgents();

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) => _grokSessionOptionsService.listProviders();

  @override
  void onConnectionReset() {
    _grokSessionOptionsService.resetConnection();
    _turnUsageService.reset();
  }

  @override
  void handleAgentNotification(AcpNotification notification) {
    super.handleAgentNotification(notification);
    final liveClient = client;
    if (liveClient == null) return;
    for (final counting in _turnUsageService.countEndedTurns(client: liveClient)) {
      unawaited(_emitTurnUsage(counting: counting));
    }
  }

  Future<void> _emitTurnUsage({required Future<PluginTurnUsage?> counting}) async {
    final usage = await counting;
    if (usage != null) emitEvent(BridgeSseTurnUsage(usage: usage));
  }

  @override
  bool isResumeReplayNotification(AcpNotification notification) =>
      super.isResumeReplayNotification(notification) ||
      notification.method == GrokSessionProtocol.updateMethod ||
      notification.method == GrokSessionProtocol.notificationMethod;

  // Grok's `session/list` is verified to return roots only. Child parentage is
  // added by [_sessionService] after the root list is mapped, avoiding a
  // persisted-tree scan for every root through the generic parent hook.
  @override
  Future<List<PluginSession>> listAllSessions({required Set<String> knownDirectories}) async {
    final listedSessions = await super.listAllSessions(knownDirectories: knownDirectories);
    final listedById = {for (final session in listedSessions) session.id: session};
    final sessions = _sessionService.includeChildrenInAllSessions(sessions: listedSessions);
    for (final session in sessions) {
      final listed = listedById[session.id];
      if (listed == null || listed.directory != session.directory) {
        attributeSessionDirectory(sessionId: session.id, directory: session.directory);
      }
    }
    return sessions;
  }

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async => _sessionService.childSessions(
    rootSessionId: sessionId,
    fallbackDirectory: directoryForSession(sessionId: sessionId),
  );
}
