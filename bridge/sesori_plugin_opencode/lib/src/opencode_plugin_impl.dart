import "dart:async";
import "dart:io" as io;

import "package:http/io_client.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show createLoopbackDirectHttpClient;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show Harness, maxTranscriptImageCollectionBytes;

import "../opencode_plugin.dart";
import "assistant_message_mapper.dart";
import "models/openapi/tool_part.g.dart";
import "models/openapi/tool_state_error.g.dart";
import "models/openapi/user_message.g.dart";
import "open_code_error_mapper.dart";
import "opencode_message_id.dart";
import "prompt_message_tracker.dart";
import "services/open_code_mcp_authentication_service.dart";
import "sse/sse_connection.dart";
import "sse_event_mapper.dart";
import "summary_message_tracker.dart";

enum _StaleSessionOption() {
  agent,
  model,
  variant,
}

String formatDroppedSseFrameLog({
  required String category,
  required String message,
  required String? directory,
  required String? eventType,
}) {
  final context = <String>[];
  if (directory != null) {
    context.add("directory=$directory");
  }
  if (eventType != null) {
    context.add("eventType=$eventType");
  }

  final suffix = context.isEmpty ? "" : " [${context.join(", ")}]";
  return "[opencode][sse][$category]$suffix $message";
}

class OpenCodePlugin._({
  required final OpenCodeService _service,
  required final OpenCodeMcpAuthenticationService _mcpAuthentication,
  required final io.HttpClient _httpClient,
  required final bool _outlivesBridge,
  required String serverUrl,
  required String? password,
  void Function()? onConnected,
  void Function()? onDisconnected,
}) implements OpenCodeManagedApi, McpManagementPluginApi, McpAuthenticationPluginApi, RestartImpactPluginApi {
  /// OpenCode 1 runs no command in the background.
  @override
  Future<PluginRestartImpact> restartImpact() async =>
      _outlivesBridge ? const PluginRestartGoesOn() : const PluginRestartStops(backgroundCommands: []);

  @override
  Future<PluginMcpAuthenticationOperation> beginMcpAuthentication({required PluginMcpServerTarget target}) =>
      _mcpAuthentication.begin(target: target);

  @override
  Future<PluginMcpActionEffectScope> forgetMcpAuthentication({required PluginMcpServerTarget target}) =>
      _mcpAuthentication.forget(target: target);
  @override
  Future<PluginMcpInventoryResult> getMcpInventory({required PluginMcpScope scope}) =>
      _service.getMcpInventory(scope: scope);

  @override
  Future<PluginMcpActionResult> executeMcpServerAction({
    required PluginMcpServerTarget target,
    required PluginMcpServerAction action,
  }) => _service.executeMcpServerAction(target: target, action: action);

  @override
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async =>
      PluginSessionReadiness.unavailable;

  /// v1 does not compact on request, so its cache life is never needed.
  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async => null;

  static const String _sendPromptOperation = "sendPrompt";
  static const String _sendCommandOperation = "sendCommand";

  final SseEventParser _parser;
  final BufferedUntilFirstListener<BridgeSseEvent> _eventBuffer;
  final PluginWorkStateController _workState = PluginWorkStateController(initial: PluginWorkState.unknown);
  // One shared error-normalization mapper drives both the live SSE path
  // ([_mapper]) and the REST load path ([_pluginModelMapper]) so an errored
  // assistant message is collapsed to a `MessageError` identically on both.
  static const AssistantMessageMapper _assistantMessageMapper = AssistantMessageMapper();
  final SseEventMapper _mapper = SseEventMapper(assistantMessageMapper: _assistantMessageMapper);

  final PromptMessageTracker _promptMessages = PromptMessageTracker();
  final SummaryMessageTracker _summaryMessages = SummaryMessageTracker();
  final PluginModelMapper _pluginModelMapper = const PluginModelMapper(
    messagePartMapper: MessagePartMapper(),
    maxTranscriptAttachmentBytes: maxTranscriptImageCollectionBytes,
    assistantMessageMapper: _assistantMessageMapper,
  );
  late final SseConnection _sseConnection;
  late final StreamSubscription<void> _summarySubscription;
  Future<void>? _initializeFuture;
  bool _disposed = false;

  /// Requests whose resolution the bridge announced before OpenCode's own event
  /// arrived; that event would announce it a second time.
  // ponytail: an id whose event is lost in a stream outage stays; one id per such reply.
  final Set<String> _announcedResolutionIds = {};

  /// Sessions whose running turn had a permission refused. Whether that ended
  /// the turn shows in its last reply once it is idle.
  final Set<String> _permissionRefusedSessions = {};

  /// Builds an OpenCode plugin against the server at [serverUrl].
  ///
  /// [onConnected]/[onDisconnected] follow the SSE transport's live state for
  /// lifecycle reporting.
  ///
  /// [outlivesBridge] tells whether the server runs on when the bridge stops.
  factory({
    required String serverUrl,
    required String? password,
    required bool outlivesBridge,
    void Function()? onConnected,
    void Function()? onDisconnected,
  }) {
    final httpClient = createLoopbackDirectHttpClient()..maxConnectionsPerHost = openCodeMaxConnectionsPerHost;
    final api = OpenCodeApi(
      client: OpenCodeRawHttpClient(
        serverURL: serverUrl,
        password: password,
        client: IOClient(httpClient),
      ),
    );
    final repository = OpenCodeRepository(api);
    final tracker = ActiveSessionTracker(repository);
    final service = OpenCodeService(repository, tracker);
    return OpenCodePlugin._(
      service: service,
      mcpAuthentication: OpenCodeMcpAuthenticationService(repository: repository),
      httpClient: httpClient,
      outlivesBridge: outlivesBridge,
      serverUrl: serverUrl,
      password: password,
      onConnected: onConnected,
      onDisconnected: onDisconnected,
    );
  }

  this : _parser = SseEventParser(), _eventBuffer = BufferedUntilFirstListener<BridgeSseEvent>() {
    _sseConnection = SseConnection(
      targetUrl: serverUrl,
      eventPath: "/global/event",
      password: password,
      onEvent: _handleRawSseEvent,
      onReconnect: _refreshAfterReconnect,
      onConnected: onConnected,
      onDisconnected: () {
        _workState.set(
          _service.tracker.hasAcceptedTurnEvidence ? PluginWorkState.busy : PluginWorkState.unknown,
        );
        onDisconnected?.call();
      },
    );
    // The service resolves missing parent IDs out-of-band (after handleSseEvent
    // has already returned); re-emit the activity summary when it does so the
    // running badge surfaces on the correct root session.
    _summarySubscription = _service.summaryInvalidations.listen((_) => _emitProjectsSummary());
  }

  /// Hydrates the session tracker and starts the SSE stream. Idempotent:
  /// repeated calls share one in-flight cold-start.
  @override
  Future<void> initialize() => _initializeFuture ??= _initialize();

  Future<void> _initialize() async {
    Object? coldStartError;
    StackTrace? coldStartStackTrace;
    try {
      await _service.coldStart();
      _emitProjectsSummary();
    } catch (error, stackTrace) {
      // Surface the failure to the caller (the descriptor maps it to a degraded
      // status) but still start the SSE stream so a later reconnect recovers.
      coldStartError = error;
      coldStartStackTrace = stackTrace;
    }
    // A dispose() can win the race against an in-flight cold-start (e.g. a
    // background initialize from a failed attach probe, or an aborted-start
    // rollback): starting the transport now would revive it after teardown.
    if (!_disposed) {
      _sseConnection.start(recoverOnFirstConnect: coldStartError != null);
      // A successful cold-start is about to expose this generation to prompt
      // operations. Wait until OpenCode has registered the event listener so
      // the prompt's first message/part frames cannot precede it.
      if (coldStartError == null) await _sseConnection.firstConnected;
    }
    if (coldStartError != null) {
      Error.throwWithStackTrace(coldStartError, coldStartStackTrace ?? StackTrace.current);
    }
  }

  Future<T> _call<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on OpenCodeApiException catch (e) {
      throw PluginApiException(endpoint: e.endpoint, statusCode: e.statusCode, message: e.responseBody);
    }
  }

  Future<T> _callAndSyncWorkState<T>(Future<T> Function() fn) async {
    final result = await _call(fn);
    _syncWorkState();
    return result;
  }

  /// Translates the generic 500 a synchronous OpenCode endpoint returns for a
  /// removed selection into the typed stale-options contract. Discovery runs
  /// only after that ambiguous failure; unrelated backend failures retain their
  /// original error and stack trace.
  Future<T> _withStaleOptionsClassification<T>({
    required String operation,
    required String sessionId,
    required String? agent,
    required PluginSessionVariant? variant,
    required ({String providerID, String modelID})? model,
    required Future<T> Function() action,
  }) async {
    try {
      return await _call(action);
    } on PluginApiException catch (error, stackTrace) {
      if (error.statusCode != io.HttpStatus.internalServerError ||
          (agent == null && variant == null && model == null)) {
        Error.throwWithStackTrace(error, stackTrace);
      }

      final _StaleSessionOption? staleOption;
      try {
        staleOption = await _findStaleSessionOption(
          sessionId: sessionId,
          agent: agent,
          variant: variant,
          model: model,
        );
      } on Object catch (validationError, validationStackTrace) {
        Log.w(
          "[opencode] failed to validate session options after reservation failure for $sessionId",
          validationError,
          validationStackTrace,
        );
        Error.throwWithStackTrace(error, stackTrace);
      }

      if (staleOption == null) Error.throwWithStackTrace(error, stackTrace);
      Error.throwWithStackTrace(
        PluginStaleOptionsException(
          operation: operation,
          message: switch (staleOption) {
            _StaleSessionOption.agent => "OpenCode no longer offers the selected agent.",
            _StaleSessionOption.model => "OpenCode no longer offers the selected model.",
            _StaleSessionOption.variant => "OpenCode no longer offers the selected variant.",
          },
          cause: error,
        ),
        stackTrace,
      );
    }
  }

  Future<_StaleSessionOption?> _findStaleSessionOption({
    required String sessionId,
    required String? agent,
    required PluginSessionVariant? variant,
    required ({String providerID, String modelID})? model,
  }) async {
    final projectId = _service.tracker.getSessionDirectory(sessionId: sessionId);
    if (projectId == null) return null;

    if (agent != null) {
      final agents = await _call(() => _service.getAgents(projectId: projectId));
      if (!agents.any((candidate) => candidate.name == agent)) return _StaleSessionOption.agent;
    }

    if (model case final requestedModel?) {
      final providers = await _call(() => _service.getProviders(projectId: projectId));
      PluginModel? offeredModel;
      for (final provider in providers.providers) {
        if (provider.id != requestedModel.providerID) continue;
        for (final candidate in provider.models) {
          if (candidate.id == requestedModel.modelID) {
            offeredModel = candidate;
            break;
          }
        }
        break;
      }
      if (offeredModel == null || !offeredModel.isAvailable) return _StaleSessionOption.model;
      if (variant != null && !offeredModel.variants.contains(variant.id)) return _StaleSessionOption.variant;
    }

    return null;
  }

  Future<void> _dispatchReservedMessage({
    required String sessionId,
    required List<String> messageIds,
    required Future<void> Function() dispatch,
  }) async {
    try {
      await _callAndSyncWorkState(dispatch);
    } on PluginApiException catch (error, stackTrace) {
      if (error.statusCode >= 400 && error.statusCode < 500) {
        for (final messageId in messageIds) {
          _promptMessages.remove(messageId: messageId);
          try {
            await _call(
              () => _service.deleteReservedMessage(
                sessionId: sessionId,
                messageId: messageId,
              ),
            );
          } on Object catch (cleanupError, cleanupStackTrace) {
            Log.w(
              "[opencode] failed to remove rejected reserved message $messageId",
              cleanupError,
              cleanupStackTrace,
            );
          }
        }
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  @override
  String get id => Harness.opencode.name;

  /// OpenCode 1 has no client-MCP socket.
  @override
  bool get carriesSesoriTools => false;

  @override
  Stream<BridgeSseEvent> get events => _eventBuffer.stream;

  @override
  Stream<PluginWorkState> get workState => _workState.stream;

  @override
  PluginWorkState get currentWorkState => _workState.current;

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) {
    return _call(
      () => _service.getProviders(projectId: projectId),
    );
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) {
    return _call(() => _service.getSessionOptions(projectId: projectId));
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      Log.v("[shutdown] OpenCodePlugin.dispose: already disposed, skipping");
      return;
    }
    _disposed = true;
    Log.v("[shutdown] OpenCodePlugin.dispose: stopping SSE connection");
    _sseConnection.stop();
    _promptMessages.clear();
    _summaryMessages.clear();
    // Each teardown step is isolated so a failure in one does not prevent the
    // remaining cleanup (http client + event buffer below) from running.
    try {
      await _summarySubscription.cancel();
    } on Object catch (e, st) {
      Log.w("[shutdown] OpenCodePlugin.dispose: failed to cancel summary subscription", e, st);
    }
    try {
      await _mcpAuthentication.dispose();
    } on Object catch (e, st) {
      Log.w("[shutdown] OpenCodePlugin.dispose: failed to retire MCP authentication", e, st);
    }
    try {
      await _service.dispose();
    } on Object catch (e, st) {
      Log.w("[shutdown] OpenCodePlugin.dispose: failed to dispose service", e, st);
    }
    Log.v("[shutdown] OpenCodePlugin.dispose: force-closing http client");
    _httpClient.close(force: true);
    final sw = Stopwatch()..start();
    (Object, StackTrace)? closeFailure;
    for (final close in <Future<void> Function()>[_eventBuffer.close, _workState.close]) {
      try {
        await close();
      } on Object catch (error, stackTrace) {
        closeFailure ??= (error, stackTrace);
      }
    }
    Log.d("[shutdown] OpenCodePlugin.dispose: event buffer closed in ${sw.elapsedMilliseconds}ms");
    if (closeFailure case (final error, final stackTrace)) Error.throwWithStackTrace(error, stackTrace);
  }

  @override
  Future<List<PluginProject>> getProjects() => _call(_service.getProjects);

  @override
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({
    required PluginCatalogCancellationSignal cancellation,
  }) => _call(() => _service.readCatalogSnapshot(cancellation: cancellation));

  @override
  Future<List<PluginSession>> getSessions({required String projectId}) async {
    final sessions = await _call(() => _service.getSessions(worktree: projectId));
    for (final session in sessions) {
      _service.tracker.registerSession(
        sessionId: session.id,
        directory: session.directory,
        parentId: session.parentID,
      );
    }
    return sessions
        .map(
          (session) => _pluginModelMapper.mapSession(
            session,
            projectID: _resolveCanonicalProjectID(session, fallbackProjectID: projectId),
          ),
        )
        .toList();
  }

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) async {
    return await _call(() => _service.getCommands(projectId: projectId));
  }

  /// Forces OpenCode to build its command catalog before anyone asks for it.
  ///
  /// `GET /command` is the one endpoint that waits on MCP server initialization:
  /// measured between one and thirty seconds on the first call per server
  /// process, then milliseconds. Paying that here means a later options
  /// discovery reads an already-indexed catalog. The result is discarded — only
  /// the indexing it forces matters. A failure propagates to the runtime, which
  /// logs it as a warning with its error and stack trace and carries on; nothing
  /// here would add to that.
  ///
  /// Warms the bridge's own directory, because a plugin starts without a project
  /// in hand. Where the slow initialization comes from a project's own MCP
  /// configuration, this does not cover that project's first request — the read
  /// timeout on `/command` is what keeps such a discovery from failing, and this
  /// only removes the wait where the server's startup cost is shared.
  @override
  Future<void> warmUpCommandCatalog() async {
    if (_disposed) return;
    await _service.getCommands(projectId: null);
  }

  @override
  Future<PluginSession> createSession({
    required String? accountId,
    required String directory,
    required String? parentSessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required String? userVisibleText,
    required String? agent,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required ({String providerID, String modelID})? model,
  }) async {
    return await _callAndSyncWorkState(
      () => _service.createSession(
        directory: directory,
        parentSessionId: parentSessionId,
        parts: parts,
        agent: agent,
        variant: variant,
        model: model,
      ),
    );
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    final directory = _service.tracker.getSessionDirectory(sessionId: sessionId);
    // OpenCode v1 deletes a session without stopping its turn or sub-agents.
    try {
      await _call(
        () => _service.abortSession(sessionId: sessionId, subAgents: PluginAbortSubAgentPolicy.stop),
      ).timeout(const Duration(seconds: 5));
    } on Object catch (error, stackTrace) {
      Log.w("[opencode] could not stop session $sessionId before deleting it", error, stackTrace);
    }
    await _call(
      () => _service.repository.api.deleteSession(
        sessionId: sessionId,
        directory: directory,
      ),
    );
  }

  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) async {
    final directory = _service.tracker.getSessionDirectory(sessionId: sessionId);
    final session = await _call(
      () => _service.repository.api.updateSession(
        sessionId: sessionId,
        directory: directory,
        body: {"title": title},
      ),
    );
    return _pluginModelMapper.mapSession(
      session,
      projectID: _resolveCanonicalProjectID(session, fallbackProjectID: session.projectID),
    );
  }

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async {
    final directory = _service.tracker.getSessionDirectory(sessionId: sessionId);
    final sessions = await _call(
      () => _service.repository.api.getChildren(
        sessionId: sessionId,
        directory: directory,
      ),
    );
    return sessions
        .map(
          (session) => _pluginModelMapper.mapSession(
            session,
            projectID: _resolveCanonicalProjectID(session, fallbackProjectID: session.projectID),
          ),
        )
        .toList();
  }

  @override
  Future<Map<String, PluginSessionStatus>> getSessionStatuses() async {
    final apiStatuses = await _call(
      () => _service.repository.api.getSessionStatuses(directory: null),
    );

    // Start with the API response as a baseline.
    final merged = apiStatuses.map((key, value) => MapEntry(key, _pluginModelMapper.mapSessionStatus(value)));

    // Overlay the tracker's real-time active statuses. The tracker is
    // maintained by SSE events and accurately reflects which sessions are
    // busy/retry. The API response may be scoped by OpenCode's directory
    // context and miss sessions from other projects.
    final activeStatuses = _service.tracker.getActiveStatuses();
    for (final entry in activeStatuses.entries) {
      merged[entry.key] = _pluginModelMapper.mapSessionStatus(entry.value);
    }

    return merged;
  }

  @override
  Future<List<PluginMessageWithParts>> getSessionMessages(String sessionId) async {
    final directory = _service.tracker.getSessionDirectory(sessionId: sessionId);
    final messages = await _call(
      () => _service.getMessages(
        sessionId: sessionId,
        directory: directory,
      ),
    );
    return messages;
  }

  @override
  Future<void> sendPrompt({
    required String? accountId,
    required String sessionId,
    required String promptId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required String? agent,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required ({String providerID, String modelID})? model,
  }) async {
    if (agent != null) {
      await _requireOfferedAgent(operation: _sendPromptOperation, sessionId: sessionId, agent: agent);
    }
    await _dispatchNewMessage(
      promptId: promptId,
      dispatch: (messageId) => _call(
        () => _service.sendPrompt(
          sessionId: sessionId,
          messageId: messageId,
          parts: parts,
          agent: agent,
          variant: variant,
          model: model,
        ),
      ),
    );
  }

  /// `prompt_async` accepts a removed agent and fails the turn later over SSE,
  /// and `/command` can outlive its fast-fail window, so check the agent before
  /// dispatch while the client can still pick a replacement.
  Future<void> _requireOfferedAgent({
    required String operation,
    required String sessionId,
    required String agent,
  }) async {
    final staleOption = await _findStaleSessionOption(sessionId: sessionId, agent: agent, variant: null, model: null);
    if (staleOption == null) return;
    throw PluginStaleOptionsException(operation: operation, message: "OpenCode no longer offers the selected agent.");
  }

  /// Names the user message on the bridge so its echoes can be stamped with
  /// [promptId]. Reusing a server-reserved id instead would rewrite that
  /// message with a new creation time, which the OpenCode TUI renders twice.
  /// A failed dispatch keeps its correlation: an ambiguous failure may still
  /// echo, and a rejected message never does.
  Future<void> _dispatchNewMessage({
    required String promptId,
    required Future<void> Function(String messageId) dispatch,
  }) async {
    final messageId = generateOpenCodeMessageId();
    _promptMessages.record(messageId: messageId, promptId: promptId);
    await dispatch(messageId);
    _syncWorkState();
  }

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
  Future<PluginSessionSelection?> getSessionSelection({required String sessionId}) async => null;

  @override
  Future<bool> historyConflatesModels({required String modelId, required String otherModelId}) async => false;

  /// OpenCode v1 takes none of Sesori's tools, so there is nothing to list
  /// again.
  @override
  Future<PluginSessionRelease> releaseSession({required String sessionId}) async => PluginSessionRelease.notHeld;

  /// The OpenCode server holds every session, so none needs a start.
  @override
  Future<void> startSessionProcess({required String? accountId, required String sessionId}) async {}

  @override
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) async => false;

  /// OpenCode v1 compaction needs the session's model, which only the client
  /// sends; v1 is being retired, so it does not compact on request.
  @override
  Future<PluginCompactionResult> compactSession({
    required String? accountId,
    required String sessionId,
    required String promptId,
  }) async => PluginCompactionResult.unsupported;

  @override
  Future<void> sendCommand({
    required String? accountId,
    required String sessionId,
    required String promptId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required String? agent,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required ({String providerID, String modelID})? model,
  }) async {
    if (command == OpenCodeService.compactionCommandName) {
      final reservation = await _withStaleOptionsClassification(
        operation: _sendCommandOperation,
        sessionId: sessionId,
        agent: agent,
        variant: variant,
        model: model,
        action: () => _service.reserveCompactionMessage(
          sessionId: sessionId,
          arguments: arguments,
          userVisibleArguments: userVisibleArguments,
          agent: agent,
          variant: variant,
          model: model,
        ),
      );
      _promptMessages.record(messageId: reservation.messageId, promptId: promptId);
      await _dispatchReservedMessage(
        sessionId: sessionId,
        messageIds: [
          ?reservation.guidanceMessageId,
          reservation.messageId,
        ],
        dispatch: () => _service.sendCompaction(
          sessionId: sessionId,
          messageId: reservation.messageId,
          partId: reservation.partId,
          agent: agent,
          variant: variant,
          model: reservation.model,
        ),
      );
      return;
    }

    if (agent != null) {
      await _requireOfferedAgent(operation: _sendCommandOperation, sessionId: sessionId, agent: agent);
    }
    await _dispatchNewMessage(
      promptId: promptId,
      dispatch: (messageId) => _withStaleOptionsClassification(
        operation: _sendCommandOperation,
        sessionId: sessionId,
        agent: agent,
        variant: variant,
        model: model,
        action: () => _service.sendCommand(
          sessionId: sessionId,
          messageId: messageId,
          command: command,
          arguments: arguments,
          agent: agent,
          variant: variant,
          model: model,
        ),
      ),
    );
  }

  @override
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  }) => _call(() => _service.abortSession(sessionId: sessionId, subAgents: subAgents));

  Future<void> _abortSession({required String sessionId}) => _call(() => _service.abortRoot(sessionId: sessionId));

  @override
  Future<Set<String>> interruptActiveWork({required Duration budget}) {
    return () async {
      final activeSessionIds = _service.tracker.interruptibleSessionIds;
      if (activeSessionIds.isEmpty) return const <String>{};

      await Future.wait([
        for (final sessionId in activeSessionIds) _abortSession(sessionId: sessionId),
      ]);
      if (currentWorkState != PluginWorkState.idle) {
        await workState.firstWhere((state) => state == PluginWorkState.idle);
      }
      return Set<String>.unmodifiable(activeSessionIds);
    }().timeout(budget);
  }

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) {
    return _call(() => _service.getAgents(projectId: projectId));
  }

  @override
  Future<List<PluginPendingQuestion>> getPendingQuestions({
    required String sessionId,
  }) async {
    final pending = await _call(
      () => _service.getPendingQuestionsForSession(sessionId: sessionId),
    );
    return pending.map((e) => _pluginModelMapper.mapQuestion(e.request, displaySessionId: e.displaySessionId)).toList();
  }

  @override
  Future<List<PluginPendingPermission>> getPendingPermissions({
    required String sessionId,
  }) async {
    final pending = await _call(
      () => _service.getPendingPermissionsForSession(sessionId: sessionId),
    );
    return pending
        .map((e) => _pluginModelMapper.mapPermission(e.request, displaySessionId: e.displaySessionId))
        .toList();
  }

  @override
  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<List<String>> answers,
  }) async {
    final result = await _call(
      () => _service.replyToQuestion(
        questionId: questionId,
        sessionId: sessionId,
        answers: answers,
      ),
    );
    if (result.found) {
      _announceResolution(
        event: BridgeSseQuestionReplied(
          requestID: questionId,
          sessionID: sessionId,
          displaySessionId: _service.resolveDisplaySessionId(sessionId),
        ),
        requestId: questionId,
      );
    }
    if (result.summaryChanged) _emitProjectsSummary();
  }

  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) async {
    final result = await _call(
      () => _service.replyToPermission(
        requestId: requestId,
        sessionId: sessionId,
        reply: reply,
      ),
    );
    if (result.found) {
      _announceResolution(
        event: BridgeSsePermissionReplied(
          requestID: requestId,
          sessionID: sessionId,
          displaySessionId: _service.resolveDisplaySessionId(sessionId),
          reply: reply.name,
        ),
        requestId: requestId,
      );
    }
    if (result.summaryChanged) _emitProjectsSummary();
  }

  @override
  Future<void> rejectQuestion({required String questionId, required String? sessionId}) async {
    final result = await _call(
      () => _service.rejectQuestion(
        questionId: questionId,
        sessionId: sessionId,
      ),
    );
    if (result.found) {
      if (result.resolvedSessionId case final sessionID?) {
        _announceResolution(
          event: BridgeSseQuestionRejected(
            requestID: questionId,
            sessionID: sessionID,
            displaySessionId: _service.resolveDisplaySessionId(sessionID),
          ),
          requestId: questionId,
        );
      }
    }
    if (result.summaryChanged) _emitProjectsSummary();
  }

  /// Announces a resolution OpenCode had not reported yet. When its own event
  /// for it still arrives, [_handleRawSseEvent] drops it.
  void _announceResolution({required BridgeSseEvent event, required String requestId}) {
    _announcedResolutionIds.add(requestId);
    _eventBuffer.add(event);
  }

  @override
  Future<PluginProject> getProject(String projectId) async {
    return await _call(() => _service.getProject(directory: projectId));
  }

  @override
  Future<void> archiveSession({required String sessionId}) async {
    final directory = _service.tracker.getSessionDirectory(sessionId: sessionId);
    await _call(
      () => _service.repository.api.updateSession(
        sessionId: sessionId,
        directory: directory,
        body: {
          "time": {"archived": DateTime.now().millisecondsSinceEpoch},
        },
      ),
    );
  }

  @override
  Future<void> deleteWorkspace({
    required String projectId,
    required String worktreePath,
  }) {
    return _call(
      () => _service.repository.api.removeWorktree(
        directory: projectId,
        worktreePath: worktreePath,
      ),
    );
  }

  void _handleRawSseEvent(String rawData) {
    try {
      final parseResult = _parser.parse(rawData);
      switch (parseResult.outcome) {
        case SseParseOutcome.validKnownEvent:
          final event = parseResult.event;
          if (event == null) {
            Log.e("[opencode] SSE parser reported validKnownEvent without an event instance.");
            return;
          }

          final changed = _service.handleSseEvent(event, directory: parseResult.directory);
          _syncWorkState();
          if (changed) {
            _emitProjectsSummary();
          }

          final canonicalEvent = _canonicalizeEvent(event);
          _summaryMessages.observe(canonicalEvent);
          if (canonicalEvent
              case SseQuestionReplied(:final requestID) ||
                  SseQuestionRejected(:final requestID) ||
                  SsePermissionReplied(:final requestID)
              when _announcedResolutionIds.remove(requestID)) {
            return;
          }
          _mapper
              .map(
                canonicalEvent,
                summary: _summaryMessages.summaryFor(canonicalEvent),
                displaySessionId: _displaySessionIdForEvent(canonicalEvent),
                promptId: _promptIdForEvent(canonicalEvent),
              )
              .forEach(_eventBuffer.add);
          if (canonicalEvent case SseMessagePartUpdated(
            part: ToolPart(:final sessionID, state: ToolStateError(error: openCodePermissionRefusedToolError)),
          )) {
            _permissionRefusedSessions.add(sessionID);
          } else if (canonicalEvent
              case SseSessionIdle(
                :final sessionID,
              )
              when _permissionRefusedSessions.remove(sessionID)) {
            unawaited(_showRefusalEnd(sessionId: sessionID));
          }
          return;
        case SseParseOutcome.ignoredKnownEvent:
          return;
        case SseParseOutcome.unknownEventType:
          _logDroppedSseFrame(
            category: "unknown-event-type",
            message: "Ignoring SSE frame with unknown event type.",
            directory: parseResult.directory,
            eventType: parseResult.eventType,
          );
          return;
        case SseParseOutcome.malformedEnvelope:
          _logDroppedSseFrame(
            category: "malformed-envelope",
            message: "Ignoring malformed SSE envelope.",
            directory: parseResult.directory,
            eventType: parseResult.eventType,
          );
          return;
        case SseParseOutcome.malformedKnownPayload:
          _logDroppedSseFrame(
            category: "malformed-known-payload",
            message: "Ignoring malformed payload for known SSE event.",
            directory: parseResult.directory,
            eventType: parseResult.eventType,
          );
          return;
      }
    } catch (e, st) {
      Log.e("[opencode] SSE event processing error", e, st);
    }
  }

  void _logDroppedSseFrame({
    required String category,
    required String message,
    required String? directory,
    required String? eventType,
  }) {
    Log.w(
      formatDroppedSseFrameLog(
        category: category,
        message: message,
        directory: directory,
        eventType: eventType,
      ),
    );
  }

  Future<void> _refreshAfterReconnect() async {
    final previous = _service.tracker.getActiveStatuses();
    _service.reset();
    _syncWorkState();
    await _service.coldStart();
    // A turn that ended during the outage settles as its terminal events would
    // have: idle, then its newest reply, whose streaming was missed.
    final settled = await Future.wait(
      _service.tracker
          .statusChangesSince(previous: previous)
          .entries
          .map(
            (change) async => switch (change.value) {
              PluginSessionStatusIdle() => [
                BridgeSseSessionIdle(sessionID: change.key),
                ...await _latestReply(sessionId: change.key),
              ],
              PluginSessionStatusBusy() || PluginSessionStatusRetry() => [
                BridgeSseSessionStatus(sessionID: change.key, status: change.value),
              ],
            },
          ),
    );
    if (_disposed) return;
    for (final events in settled) {
      events.forEach(_eventBuffer.add);
    }
    _emitProjectsSummary();
  }

  Future<void> _showRefusalEnd({required String sessionId}) async {
    final events = await _latestReply(sessionId: sessionId);
    if (!_disposed) events.forEach(_eventBuffer.add);
  }

  Future<List<BridgeSseEvent>> _latestReply({required String sessionId}) async {
    try {
      final messages = await _service.getMessages(
        sessionId: sessionId,
        directory: _service.tracker.getSessionDirectory(sessionId: sessionId),
      );
      final reply = messages.where((message) => message.info is! PluginMessageUser).lastOrNull;
      if (reply == null) return const [];
      return [
        BridgeSseMessageUpdated(info: reply.info),
        for (final part in reply.parts) BridgeSseMessagePartUpdated(part: part),
      ];
    } catch (error, stack) {
      // The baseline is already in place; a missing reply must not withhold the idle.
      Log.w("OpenCode reply snapshot failed for $sessionId", error, stack);
      return const [];
    }
  }

  void _emitProjectsSummary() {
    _syncWorkState();
    _eventBuffer.add(const BridgeSseProjectUpdated());
  }

  void _syncWorkState() {
    _workState.set(_service.tracker.workState);
  }

  Session _canonicalizeSession(Session session, {required String fallbackProjectID}) {
    return session.copyWith(projectID: _resolveCanonicalProjectID(session, fallbackProjectID: fallbackProjectID));
  }

  String _resolveCanonicalProjectID(Session session, {required String fallbackProjectID}) {
    return _service.tracker.resolveProjectWorktree(directory: session.directory) ?? fallbackProjectID;
  }

  SseEventData _canonicalizeEvent(SseEventData event) {
    return switch (event) {
      SseSessionCreated(:final info) => SseEventData.sessionCreated(
        info: _canonicalizeSession(info, fallbackProjectID: info.projectID),
      ),
      SseSessionUpdated(:final info) => SseEventData.sessionUpdated(
        info: _canonicalizeSession(info, fallbackProjectID: info.projectID),
      ),
      SseSessionDeleted(:final info) => SseEventData.sessionDeleted(
        info: _canonicalizeSession(info, fallbackProjectID: info.projectID),
      ),
      SseServerConnected() ||
      SseServerHeartbeat() ||
      SseServerInstanceDisposed() ||
      SseGlobalDisposed() ||
      SseSessionDiff() ||
      SseSessionError() ||
      SseSessionCompacted() ||
      SseSessionStatus() ||
      SseSessionIdle() ||
      SseCommandExecuted() ||
      SseMessageUpdated() ||
      SseMessageRemoved() ||
      SseMessagePartUpdated() ||
      SseMessagePartDelta() ||
      SseMessagePartRemoved() ||
      SsePtyCreated() ||
      SsePtyUpdated() ||
      SsePtyExited() ||
      SsePtyDeleted() ||
      SsePermissionAsked() ||
      SsePermissionReplied() ||
      SsePermissionUpdated() ||
      SseQuestionAsked() ||
      SseQuestionReplied() ||
      SseQuestionRejected() ||
      SseTodoUpdated() ||
      SseProjectUpdated() ||
      SseVcsBranchUpdated() ||
      SseFileEdited() ||
      SseFileWatcherUpdated() ||
      SseLspUpdated() ||
      SseLspClientDiagnostics() ||
      SseMcpToolsChanged() ||
      SseMcpBrowserOpenFailed() ||
      SseInstallationUpdated() ||
      SseInstallationUpdateAvailable() ||
      SseWorkspaceReady() ||
      SseWorkspaceFailed() ||
      SseTuiToastShow() ||
      SseWorktreeReady() ||
      SseWorktreeFailed() => event,
    };
  }

  /// Prompt id for the user message one of this plugin's own sends created, or
  /// null for any other event or a message authored outside this bridge.
  String? _promptIdForEvent(SseEventData event) {
    if (event case SseMessageUpdated(info: UserMessage(:final id))) return _promptMessages.promptIdFor(messageId: id);
    return null;
  }

  /// Resolves the root display session for the permission/question events that
  /// carry it, so a child/sub-agent request can surface on its root session.
  /// Returns null for all other event types (which are not surfaced cross-session).
  String? _displaySessionIdForEvent(SseEventData event) {
    final ownerSessionId = switch (event) {
      SsePermissionAsked(:final sessionID) => sessionID,
      SsePermissionReplied(:final sessionID) => sessionID,
      SseQuestionAsked(:final sessionID) => sessionID,
      SseQuestionReplied(:final sessionID) => sessionID,
      SseQuestionRejected(:final sessionID) => sessionID,
      SseServerConnected() ||
      SseServerHeartbeat() ||
      SseServerInstanceDisposed() ||
      SseGlobalDisposed() ||
      SseSessionCreated() ||
      SseSessionUpdated() ||
      SseSessionDeleted() ||
      SseSessionDiff() ||
      SseSessionError() ||
      SseSessionCompacted() ||
      SseSessionStatus() ||
      SseSessionIdle() ||
      SseCommandExecuted() ||
      SseMessageUpdated() ||
      SseMessageRemoved() ||
      SseMessagePartUpdated() ||
      SseMessagePartDelta() ||
      SseMessagePartRemoved() ||
      SsePtyCreated() ||
      SsePtyUpdated() ||
      SsePtyExited() ||
      SsePtyDeleted() ||
      SsePermissionUpdated() ||
      SseTodoUpdated() ||
      SseProjectUpdated() ||
      SseVcsBranchUpdated() ||
      SseFileEdited() ||
      SseFileWatcherUpdated() ||
      SseLspUpdated() ||
      SseLspClientDiagnostics() ||
      SseMcpToolsChanged() ||
      SseMcpBrowserOpenFailed() ||
      SseInstallationUpdated() ||
      SseInstallationUpdateAvailable() ||
      SseWorkspaceReady() ||
      SseWorkspaceFailed() ||
      SseTuiToastShow() ||
      SseWorktreeReady() ||
      SseWorktreeFailed() => null,
    };
    return ownerSessionId == null ? null : _service.resolveDisplaySessionId(ownerSessionId);
  }

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() {
    return _service
        .buildSummary()
        .map(
          (s) => PluginProjectActivitySummary(
            id: s.id,
            activeSessions: s.activeSessions
                .map(
                  (a) => PluginActiveSession(
                    id: a.id,
                    mainAgentRunning: a.mainAgentRunning,
                    awaitingInput: a.awaitingInput,
                    isRetrying: a.isRetrying,
                    childSessionIds: a.childSessionIds,
                  ),
                )
                .toList(),
          ),
        )
        .toList();
  }
}
