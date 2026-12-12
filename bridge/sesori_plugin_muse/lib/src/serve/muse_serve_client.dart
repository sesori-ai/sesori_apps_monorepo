import "dart:math";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "models/muse_serve_events.dart";
import "models/muse_serve_protocol.dart";

/// Typed `muse serve` (MSP) requests over one JSON-RPC connection.
///
/// MSP is plain newline-delimited JSON-RPC 2.0 over stdio, so the generic
/// [AcpStdioClient] transport carries it unchanged. Every mutating request gets
/// a fresh UUIDv7 `commandId`, as MSP requires.
class MuseServeClient({required final AcpStdioClient _rpc}) {
  static const Duration defaultTimeout = Duration(seconds: 60);

  /// MSP's `clientInfo.name` must match `^[a-z0-9_]+$`.
  static const String clientName = "sesori";

  final Random _random = Random.secure();

  /// Muse's notifications, parsed. A frame that fails to parse is logged and
  /// arrives as [MuseUnknownNotification].
  Stream<MuseServeNotification> get notifications =>
      _rpc.notifications.map((notification) => _parseNotification(notification: notification));

  /// Muse's requests to the client, parsed. One that fails to parse arrives as
  /// [MuseUnsupportedServerRequest], so it is still answered.
  Stream<MuseServeServerRequest> get serverRequests =>
      _rpc.serverRequests.map((request) => _parseServerRequest(request: request));
  Future<int> get processExit => _rpc.processExit;

  Future<void> connect() => _rpc.connect();

  Future<void> dispose({Duration gracefulTimeout = const Duration(seconds: 5)}) =>
      _rpc.dispose(gracefulTimeout: gracefulTimeout);

  /// The MSP handshake. Requests the `sessionMcp` capability so sessions can
  /// carry their own MCP servers, and declares that the client shows no
  /// user-input dialogs, so Muse never waits on one.
  Future<MuseInitializeResult> initialize({required String clientVersion, required Duration timeout}) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.initialize,
      params: MuseInitializeParams(
        clientInfo: MuseClientInfo(name: clientName, version: clientVersion),
        capabilities: const MuseClientCapabilities(
          experimentalApi: true,
          userInputDialogs: false,
          requestedCapabilities: [MuseCapability.sessionMcp],
        ),
      ).toJson(),
      timeout: timeout,
    );
    final result = MuseInitializeResult.fromJson(_asJson(raw: raw));
    _rpc.notify(method: MuseServeMethods.initialized, params: null);
    return result;
  }

  /// Starts a session in [workspaceRoot]. [mcpServers] is the session's whole
  /// MCP roster: Muse admits exactly these servers and nothing from the
  /// workspace, which stays untrusted.
  Future<MuseSessionStartResult> startSession({
    required String workspaceRoot,
    required Map<String, MuseSessionMcpServer> mcpServers,
    Duration timeout = defaultTimeout,
  }) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.sessionStart,
      params: MuseSessionStartParams(
        commandId: _newCommandId(),
        workspaceRoot: workspaceRoot,
        config: _sessionConfig(mcpServers: mcpServers),
      ).toJson(),
      timeout: timeout,
    );
    return MuseSessionStartResult.fromJson(_asJson(raw: raw));
  }

  /// Attaches to [sessionId] with its history inline, re-admitting
  /// [mcpServers] as the session's roster.
  Future<MuseSessionResumeResult> resumeSession({
    required String sessionId,
    required Map<String, MuseSessionMcpServer> mcpServers,
    Duration timeout = defaultTimeout,
  }) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.sessionResume,
      params: MuseSessionResumeParams(
        commandId: _newCommandId(),
        sessionId: sessionId,
        history: MuseHistoryPreference.inline,
        config: _sessionConfig(mcpServers: mcpServers),
      ).toJson(),
      timeout: timeout,
    );
    return MuseSessionResumeResult.fromJson(_asJson(raw: raw));
  }

  /// Reads [sessionId] and its items without attaching to it.
  Future<MuseSessionReadResult> readSession({required String sessionId, Duration timeout = defaultTimeout}) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.sessionRead,
      params: MuseSessionReadParams(sessionId: sessionId, excludeItems: false).toJson(),
      timeout: timeout,
    );
    return MuseSessionReadResult.fromJson(_asJson(raw: raw));
  }

  Future<MuseSessionListResult> listSessions({
    required String? workspaceRoot,
    required String? cursor,
    Duration timeout = defaultTimeout,
  }) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.sessionList,
      params: MuseSessionListParams(workspaceRoot: workspaceRoot, cursor: cursor).toJson(),
      timeout: timeout,
    );
    return MuseSessionListResult.fromJson(_asJson(raw: raw));
  }

  /// Submits a turn. Muse acks at once; the turn ends with the
  /// `turn/completed` that names the returned `turnId`.
  Future<MuseTurnStartResult> startTurn({
    required String sessionId,
    required List<MuseTurnInputPart> input,
    Duration timeout = defaultTimeout,
  }) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.turnStart,
      params: MuseTurnStartParams(commandId: _newCommandId(), sessionId: sessionId, input: input).toJson(),
      timeout: timeout,
    );
    return MuseTurnStartResult.fromJson(_asJson(raw: raw));
  }

  Future<void> interruptTurn({
    required String sessionId,
    required String turnId,
    Duration timeout = defaultTimeout,
  }) => _rpc.request(
    method: MuseServeMethods.turnInterrupt,
    params: MuseTurnInterruptParams(commandId: _newCommandId(), sessionId: sessionId, turnId: turnId).toJson(),
    timeout: timeout,
  );

  /// Compacts the session's context, Muse's `/compact`. The ack only admits
  /// the work: unless it is a `noop`, the outcome arrives later as a
  /// `compaction` item.
  Future<MuseSessionCompactResult> compact({required String sessionId, required Duration timeout}) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.sessionCompact,
      params: MuseSessionCompactParams(commandId: _newCommandId(), sessionId: sessionId).toJson(),
      timeout: timeout,
    );
    return MuseSessionCompactResult.fromJson(_asJson(raw: raw));
  }

  /// Lists the configured models with their reasoning-effort variants. Needs
  /// no session.
  Future<MuseModelListResult> listModels({required String? sessionId, Duration timeout = defaultTimeout}) async {
    final raw = await _rpc.request(
      method: MuseServeMethods.modelList,
      params: MuseModelListParams(sessionId: sessionId).toJson(),
      timeout: timeout,
    );
    return MuseModelListResult.fromJson(_asJson(raw: raw));
  }

  Future<void> setModel({required String sessionId, required String modelId, Duration timeout = defaultTimeout}) =>
      _rpc.request(
        method: MuseServeMethods.sessionSetModel,
        params: MuseSessionSetModelParams(
          commandId: _newCommandId(),
          sessionId: sessionId,
          model: MuseModelSelection(modelId: modelId),
        ).toJson(),
        timeout: timeout,
      );

  Future<void> setReasoningEffort({
    required String sessionId,
    required MuseReasoningEffort effort,
    Duration timeout = defaultTimeout,
  }) => _rpc.request(
    method: MuseServeMethods.sessionSetReasoningEffort,
    params: MuseSessionSetReasoningEffortParams(
      commandId: _newCommandId(),
      sessionId: sessionId,
      reasoningEffort: effort,
    ).toJson(),
    timeout: timeout,
  );

  /// Answers one stage of an approval with the chosen [choiceId].
  Future<void> decideApproval({
    required MuseApprovalRequestParams request,
    required String choiceId,
    Duration timeout = defaultTimeout,
  }) => _rpc.request(
    method: MuseServeMethods.approvalDecide,
    params: MuseApprovalDecideParams(
      commandId: _newCommandId(),
      sessionId: request.sessionId,
      approvalId: request.approvalId,
      choiceId: choiceId,
      requirementId: request.currentRequirementId,
    ).toJson(),
    timeout: timeout,
  );

  /// Acknowledges a server request with MSP's empty receipt; the real answer
  /// follows as its own request (`approval/decide`).
  void acknowledgeServerRequest({required Object id}) =>
      _rpc.respondToServerRequest(id: id, result: const <String, Object?>{});

  /// Refuses a server request the plugin doesn't handle, so Muse never waits
  /// on it.
  void refuseServerRequest({required Object id, required String method}) => _rpc.respondToServerRequestWithError(
    id: id,
    code: -32601,
    message: "$method is not supported by this client",
  );

  /// A fresh UUIDv7 (RFC 9562): 48-bit millisecond time, version 7, variant
  /// `10`, the rest random.
  String _newCommandId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final ms = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 6; i++) {
      bytes[i] = (ms >> (8 * (5 - i))) & 0xff;
    }
    bytes[6] = 0x70 | (bytes[6] & 0x0f);
    bytes[8] = 0x80 | (bytes[8] & 0x3f);
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, "0")).join();
    return "${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-"
        "${hex.substring(16, 20)}-${hex.substring(20)}";
  }

  static MuseSessionConfig? _sessionConfig({required Map<String, MuseSessionMcpServer> mcpServers}) =>
      mcpServers.isEmpty ? null : MuseSessionConfig(admitSessionMcpServers: true, mcpServers: mcpServers);

  static Map<String, dynamic> _asJson({required Object? raw}) {
    if (raw is Map) return raw.cast<String, dynamic>();
    throw FormatException("muse serve answered without a result object", raw);
  }

  static MuseServeNotification _parseNotification({required AcpNotification notification}) {
    final params = notification.params;
    try {
      return switch (notification.method) {
        MuseServeMethods.itemStarted => _itemNotification(phase: MuseItemPhase.started, params: params),
        MuseServeMethods.itemUpdated => _itemNotification(phase: MuseItemPhase.updated, params: params),
        MuseServeMethods.itemCompleted => _itemNotification(phase: MuseItemPhase.completed, params: params),
        MuseServeMethods.itemDelta => _itemDelta(params: MuseItemDeltaParams.fromJson(params)),
        MuseServeMethods.turnCompleted => _turnCompleted(params: MuseTurnCompletedParams.fromJson(params)),
        MuseServeMethods.sessionNameChanged => _nameChanged(params: MuseSessionNameChangedParams.fromJson(params)),
        MuseServeMethods.approvalResolved => _approvalResolved(params: MuseApprovalResolvedParams.fromJson(params)),
        final method => _unknown(method: method, params: params),
      };
    } on Object catch (error, stack) {
      Log.w("[muse-serve] dropping malformed ${notification.method} notification", error, stack);
      return MuseUnknownNotification(sessionId: null, method: notification.method);
    }
  }

  static MuseItemNotification _itemNotification({
    required MuseItemPhase phase,
    required Map<String, dynamic> params,
  }) {
    final event = MuseItemEventParams.fromJson(params);
    return MuseItemNotification(sessionId: event.sessionId, phase: phase, item: event.item);
  }

  static MuseItemDeltaNotification _itemDelta({required MuseItemDeltaParams params}) =>
      MuseItemDeltaNotification(sessionId: params.sessionId, params: params);

  static MuseTurnCompletedNotification _turnCompleted({required MuseTurnCompletedParams params}) =>
      MuseTurnCompletedNotification(sessionId: params.sessionId, params: params);

  static MuseSessionNameChangedNotification _nameChanged({required MuseSessionNameChangedParams params}) =>
      MuseSessionNameChangedNotification(sessionId: params.sessionId, name: params.name);

  static MuseApprovalResolvedNotification _approvalResolved({required MuseApprovalResolvedParams params}) =>
      MuseApprovalResolvedNotification(sessionId: params.sessionId, approvalId: params.approvalId);

  static MuseUnknownNotification _unknown({required String method, required Map<String, dynamic> params}) =>
      MuseUnknownNotification(sessionId: MuseSessionScopedParams.fromJson(params).sessionId, method: method);

  static MuseServeServerRequest _parseServerRequest({required AcpServerRequest request}) {
    if (request.method != MuseServeMethods.approvalRequest) {
      return MuseUnsupportedServerRequest(id: request.id, method: request.method);
    }
    try {
      return MuseApprovalServerRequest(id: request.id, params: MuseApprovalRequestParams.fromJson(request.params));
    } on Object catch (error, stack) {
      Log.w("[muse-serve] refusing a malformed approval request", error, stack);
      return MuseUnsupportedServerRequest(id: request.id, method: request.method);
    }
  }
}
