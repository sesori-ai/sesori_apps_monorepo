import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show splitSavedFileNotes;

import "foundation/antigravity_identity.dart";
import "models/antigravity_model_catalog.dart";
import "repositories/antigravity_catalog_repository.dart";
import "repositories/mappers/antigravity_protocol_mapper.dart";
import "runtime/antigravity_interaction_composer.dart";
import "runtime/antigravity_output_composer.dart";
import "services/antigravity_session_options_service.dart";

/// Persistent ACP plugin. All processes, turns and pending input stay
/// owned by the existing ACP lifecycle; the composition root injects all peers.
class AntigravityPlugin({
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
  required final AntigravitySessionOptionsService _options,
  required final AntigravityInteractionComposer _interactions,
  required final AntigravityOutputComposer _output,
}) extends AcpPlugin {
  this : super(id: AntigravityIdentity.pluginId, agentDisplayName: AntigravityIdentity.displayName);

  /// agy's `session/list` returns every directory's sessions in one unpaged,
  /// uncapped reply and ignores `cwd` (live-checked on 1.5.27 with 626 sessions
  /// across three directories).
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => AcpUnfilteredListCoverage.complete;

  /// The only usable sign-in is interactive (`acp --login`, driven by Sesori's
  /// pasted-code flow), so the handshake never calls `authenticate`; a
  /// logged-out CLI refuses `session/new` instead.
  @override
  bool get authenticatesOnConnect => false;
  @override
  AcpClientIdentity get initializeClientIdentity => AntigravityIdentity.acpClientIdentity;
  @override
  AcpResidencyPreference get residencyPreference => AcpResidencyPreference.resumeFirst;
  @override
  AcpOutputInterceptors createOutputInterceptors() => _output.compose();
  @override
  AcpPendingRegistry<Object> buildApprovalRegistry({required AcpStdioClient client}) =>
      _interactions.compose(client: client, emit: emitActivityEvent);
  @override
  void onConnectionReset() => _options.resetConnection();

  /// Antigravity loads an MCP server lazily, reading its config file first,
  /// which asks the user for one more permission. Naming Sesori's server under
  /// `_meta.antigravity.eagerMcpServers` connects it with the session instead.
  /// Naming it when the session got no Sesori server (agent tools off) is
  /// harmless: Antigravity skips an eager name that is not in `mcpServers`.
  @override
  Map<String, dynamic>? sessionActivationMeta({required SesoriSkillBundle? skills}) => const {
    "antigravity": {
      "eagerMcpServers": [sesoriMcpServerName],
    },
  };
  @override
  void captureSessionConfig(AcpNewSessionResult result, {required String? sessionId, required bool fromNewSession}) {
    _options.capture(
      result: result,
      sessionId: sessionId ?? result.sessionId,
      source: fromNewSession ? AntigravityCatalogSource.newSession : AntigravityCatalogSource.existingSession,
    );
  }

  @override
  Future<void> validateTurnSelection({
    required String operation,
    required String sessionId,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
    required String? agent,
  }) async => _options.validateSelection(
    operation: operation,
    providerId: model?.providerID,
    modelId: model?.modelID,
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
  }) => _options.applyForPrompt(
    configRepository: configRepository,
    sessionId: sessionId,
    modelId: model?.modelID,
    variant: variant,
  );

  @override
  String? replayVariantForSession({required String sessionId}) => eventMapper.variantForSession(sessionId: sessionId);

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async {
    final result = await _discover(discoveryMode: discoveryMode);
    if (result is! PluginSessionOptionsDiscoveryObserved) return result;
    return PluginSessionOptionsDiscoveryResult.observed(
      options: result.options.copyWith(commands: await getCommands(projectId: projectId)),
    );
  }

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) async {
    await _discover(discoveryMode: PluginSessionOptionsDiscoveryMode.reuse);
    return _options.getSessionOptions().agents;
  }

  static const int _sessionNotFoundCode = -32002;
  static const int _internalErrorCode = -32603;
  static const String _resumeReadFailurePrefix = "Failed to read session ";
  static const String _unrestorableMessage =
      "Couldn't load this conversation. Try again, or start a new one if it was made with an older Antigravity version.";

  /// 1.5.29 keeps conversations in a new store and cannot read those of
  /// 1.5.2, and there is no migration. Opening one fails `session/load` with
  /// -32002 "Session not found" and `session/resume` with -32603 "Failed to
  /// read session …; retry, or load it with session/load" (checked live).
  /// A missing or unreadable 1.5.29 session fails the same way, so the text
  /// stays neutral.
  @override
  String? unrestorableSessionMessage({required AcpRpcException error}) => switch (error) {
    AcpRpcException(code: _sessionNotFoundCode) => _unrestorableMessage,
    AcpRpcException(code: _internalErrorCode, :final message) when message.startsWith(_resumeReadFailurePrefix) =>
      _unrestorableMessage,
    _ => null,
  };

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) async {
    final result = await _discover(discoveryMode: PluginSessionOptionsDiscoveryMode.reuse);
    if (result case PluginSessionOptionsDiscoveryObserved(:final options)) return options.providers;
    throw const PluginOperationException(operation: "getProviders", message: "Antigravity model discovery failed");
  }

  Future<PluginSessionOptionsDiscoveryResult> _discover({
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => _options.discover(
    discoveryMode: discoveryMode,
    repositoryProvider: () async => AntigravityCatalogRepository(
      api: AcpAgentApi(client: await requireConnectedClient()),
      protocolMapper: const AntigravityProtocolMapper(),
    ),
  );

  /// Antigravity replays a prompt as one user chunk per text block and leaves
  /// its pictures out (verified 1.5.29). The bridge joins adjacent texts, so a
  /// later text block of one prompt is always its own note about a saved file.
  @override
  Future<AcpSessionReplayCollector> createSessionReplayCollector({
    required String sessionId,
    required AcpReplayCollectorFactory collectorFactory,
  }) async => AcpWholeUserChunkReplayCollector(
    standardCollector: collectorFactory(toolPartSuppression: null),
    continuesUserMessage: ({required text}) {
      final split = splitSavedFileNotes(text: text);
      return split.text.isEmpty && split.notes.isNotEmpty;
    },
  );

  @override
  Future<List<PluginSession>> listAllSessions({required Set<String> knownDirectories}) async =>
      _withoutDiscoverySessions(await super.listAllSessions(knownDirectories: knownDirectories));

  @override
  Future<List<PluginSession>> getSessions({required String projectId}) async =>
      _withoutDiscoverySessions(await super.getSessions(projectId: projectId));

  List<PluginSession> _withoutDiscoverySessions(List<PluginSession> sessions) => [
    for (final session in sessions)
      if (!_options.isDiscoverySession(sessionId: session.id, directory: session.directory)) session,
  ];
}
