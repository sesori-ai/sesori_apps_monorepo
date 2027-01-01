import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "hermes_approval_registry.dart";
import "hermes_event_mapper.dart";
import "hermes_identity.dart";
import "repositories/hermes_session_replay_collector.dart";
import "services/hermes_gateway_turn_service.dart";
import "services/hermes_sesori_tools_gate.dart";
import "services/hermes_session_options_service.dart";

/// Hermes Agent backend over ACP.
///
/// Hermes is an ACP v1 server: `hermes acp` advertises load/list/resume/
/// fork/prompt capabilities and streams turns via `session/update`
/// notifications. It uses standard ACP cancellation for stop-and-send
/// follow-ups; the remaining stock policies include per-session serialization,
/// no form elicitation or capability meta, first non-terminal authentication,
/// and fail-closed selection. Only Hermes model discovery and its unstable
/// `session/set_model` extension are layered on here, isolated in this package.
/// It has no managed runtime (Hermes installs itself; the bridge resolves it on
/// PATH).
class HermesPlugin({
  required super.launchSpec,
  required super.launchDirectory,
  required final HermesEventMapper _hermesEventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
  required final HermesSessionOptionsService _hermesSessionOptionsService,
  required final HermesSesoriToolsGate _sesoriToolsGate,
  required final HermesGatewayTurnService _gatewayTurnService,
}) extends AcpPlugin implements SesoriToolsPluginApi {
  this
    : super(
        id: HermesPluginIdentity.id,
        agentDisplayName: HermesPluginIdentity.displayName,
        eventMapper: _hermesEventMapper,
      );

  HermesApprovalRegistry? _hermesApprovalRegistry;

  @override
  AcpApprovalRegistry buildApprovalRegistry({required AcpStdioClient client}) =>
      _hermesApprovalRegistry = HermesApprovalRegistry(
        client: client,
        emit: emitActivityEvent,
        idGenerator: null,
        activeSessionResolver: () => activeTurnSessionId,
        eventMapper: _hermesEventMapper,
      );

  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) async {
    if (_hermesApprovalRegistry?.endOf(requestId: requestId) case final end?) {
      throw PluginPermissionEndedException(operation: "replyToPermission", end: end);
    }
    await super.replyToPermission(requestId: requestId, sessionId: sessionId, reply: reply);
  }

  @override
  void handleAgentNotification(AcpNotification notification) {
    super.handleAgentNotification(notification);
    _hermesApprovalRegistry?.followSessionUpdate(params: notification.params);
  }

  /// Hermes's `session/list` reads one 1000-row window of ACP sessions and
  /// filters it by `cwd` afterwards, so a per-directory call finds nothing more.
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.complete;

  /// A self-updating Hermes finishes an interrupted source update (dependency
  /// sync plus TUI, web and desktop builds) before `hermes acp` answers
  /// `initialize`, which can outlast the stock 60 s deadline. Killing it there
  /// restarts the update on the next launch, so it never finishes. A failed
  /// build ends the update and Hermes starts on its previous dependencies, so
  /// this bound only has to cover one full update run.
  @override
  Duration get initializeTimeout => const Duration(minutes: 10);

  /// Asked again at every Sesori setup, harness list and agent creation, so a
  /// server the user adds to the Hermes profile takes Hermes off the list.
  @override
  bool get carriesSesoriTools => _sesoriToolsGate.open;

  @override
  bool get offersSesoriServer => _sesoriToolsGate.open;

  @override
  void captureSessionConfig(
    AcpNewSessionResult result, {
    required String? sessionId,
    required bool fromNewSession,
  }) => _hermesSessionOptionsService.captureSessionConfig(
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
  }) async => _hermesSessionOptionsService.validateTurnSelection(operation: operation, model: model);

  /// Hermes selects models through its `session/set_model` extension, so the
  /// standard config repository is unused; the write goes through the Hermes
  /// repository over the live client.
  @override
  Future<void> applyTurnSelection({
    required AcpSessionConfigRepository configRepository,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async {
    final liveClient = client;
    if (liveClient == null) throw StateError("Hermes ACP client is not connected");
    await _hermesSessionOptionsService.applyTurnSelection(
      liveClient: liveClient,
      sessionId: sessionId,
      model: model,
    );
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => _hermesSessionOptionsService.getSessionOptions(discoveryMode: discoveryMode);

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) => _hermesSessionOptionsService.listAgents();

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) =>
      _hermesSessionOptionsService.listProviders();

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
    final session = await super.createSession(
      accountId: accountId,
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
    await _gatewayTurnService.recordStarted(sessionId: session.id);
    return session;
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    await super.deleteSession(sessionId);
    _hermesSessionOptionsService.forgetSession(sessionId: sessionId);
    unawaited(
      deletedSessionWorkEnded(
        sessionId: sessionId,
      ).whenComplete(() => _gatewayTurnService.forget(sessionId: sessionId)),
    );
  }

  /// Hermes runs every turn on its shared gateway, which outlives `hermes acp`.
  @override
  Future<Map<String, Future<void>>> turnsRunningOutsideProcess() => _gatewayTurnService.followRunningTurns();

  @override
  Future<bool> stopTurnOutsideProcess({required String sessionId}) =>
      _gatewayTurnService.stopTurn(sessionId: sessionId);

  static const int _rpcInternalError = -32603;

  /// Hermes 1.0.8 refuses to close a session it does not hold with an internal
  /// error whose details are `not_found` (verified live).
  @override
  bool isUnknownSessionRefusal({required AcpRpcException error}) =>
      super.isUnknownSessionRefusal(error: error) ||
      (error.method == AcpRpcException.responseMethod &&
          error.code == _rpcInternalError &&
          switch (error.data) {
            {"details": "not_found"} => true,
            _ => false,
          });

  /// Hermes keeps a `session/cancel` that reaches an idle session and refuses
  /// that session's next prompt with "Stopped waiting for another Hermes
  /// process on this session. Your message was not processed." (verified
  /// 0.21.5). A stop with no turn running or queued and no sub-agent work has
  /// nothing to cancel, so it doesn't reach Hermes.
  @override
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  }) async {
    if (!hasPendingTurn(sessionId: sessionId) && !childSessionTracker.hasActiveWorkForRoot(sessionId: sessionId)) {
      return const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
    }
    return await super.abortSession(
      sessionId: sessionId,
      subAgents: subAgents,
      useAtomicStop: useAtomicStop,
      knownSubAgentSessionIds: knownSubAgentSessionIds,
    );
  }

  @override
  void onConnectionReset() => _hermesSessionOptionsService.resetConnection();

  /// Hermes advertises its compaction as `/compress` (verified v0.21.5).
  @override
  String get compactionCommandName => "compress";

  /// Hermes' `cache_ttl` defaults to 5 minutes; Sesori does not read the
  /// user's Hermes config, so a longer setting still reads as the default.
  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async => const Duration(minutes: 5);

  @override
  Future<AcpSessionReplayCollector> createSessionReplayCollector({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async => HermesSessionReplayCollector(
    sessionId: sessionId,
    standardCollector: collectorFactory(toolPartSuppression: null),
  );

  @override
  Future<void> dispose() async {
    try {
      await _hermesSessionOptionsService.dispose();
    } on Object catch (error, stackTrace) {
      Log.w("[${HermesPluginIdentity.id}] failed to dispose session options service", error, stackTrace);
    }
    await super.dispose();
  }
}
