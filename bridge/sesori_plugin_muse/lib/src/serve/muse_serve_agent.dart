import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../models/muse_session_options.dart";
import "../muse_binary.dart";
import "models/muse_acp_frames.dart";
import "models/muse_serve_events.dart";
import "models/muse_serve_protocol.dart";
import "muse_acp_update_mapper.dart";
import "muse_serve_client.dart";

/// An ACP agent in process, backed by `muse serve`: it reads the ACP frames
/// `AcpPlugin` writes to its stdin, drives Muse over MSP, and writes ACP
/// answers and `session/update`s to its stdout. Behind the plugin's
/// [AcpProcessFactory] seam, so every shared ACP behaviour (queueing, stop,
/// replay, approvals) stays the plugin's.
///
/// A [readOnly] agent serves the plugin's short-lived history process: its
/// `session/load` reads the session (`session/read`) and never resumes it, so
/// reading history never takes a session from the live process.
class MuseServeAgent._({required final MuseServeClient _muse, required final bool _readOnly})
    implements AcpProcessHandle {
  /// Wraps [spawn], which starts the real `muse serve` child, into a factory
  /// of ACP agents.
  static AcpProcessFactory processFactory({required AcpProcessFactory spawn, required bool readOnly}) => (spec) async {
    final muse = MuseServeClient(
      rpc: AcpStdioClient(launchSpec: spec, processFactory: spawn, logTag: "muse-serve"),
    );
    await muse.connect();
    return MuseServeAgent._(muse: muse, readOnly: readOnly).._start();
  };

  static const String _compactCommand = "compact";
  static const String _compactPrompt = "/$_compactCommand";
  static const Duration _shutdownTimeout = Duration(seconds: 5);

  final StreamController<List<int>> _stdout = StreamController<List<int>>();
  final StreamController<List<int>> _stdin = StreamController<List<int>>();
  late final io.IOSink _stdinSink = io.IOSink(_stdin);
  late final Future<int> _exit = _muse.processExit;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  /// The MCP roster each session was started or resumed with here.
  final Map<String, String> _attached = {};
  final Map<String, ({String sessionId, bool stopping, Completer<MuseTurnCompletedParams> completion})> _turns = {};

  /// Sessions with a `turn/start` sent and not yet acknowledged, and what
  /// arrived for them meanwhile: a Stop, or the turn's own completion.
  final Set<String> _awaitingAck = {};
  final Set<String> _cancelOnAck = {};
  final Map<String, MuseTurnCompletedParams> _earlyCompletions = {};

  /// Running `/compact`s; completed with `null` when the user stops one.
  final Map<String, Completer<MuseItem?>> _compactions = {};
  final Set<String> _streamedItems = {};
  final Map<String, String> _models = {};
  final Map<String, MuseReasoningEffort> _efforts = {};

  /// Approval id to the `session/request_permission` asking it.
  final Map<String, int> _approvals = {};
  final Map<int, Completer<Object?>> _pending = {};
  int _nextRequestId = 1;
  int _nextNoticeId = 1;

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  /// Muse's stderr is logged by the inner client.
  @override
  Stream<List<int>> get stderr => const Stream<List<int>>.empty();

  @override
  io.IOSink get stdin => _stdinSink;

  @override
  Future<int> get exitCode => _exit;

  @override
  bool kill([io.ProcessSignal signal = io.ProcessSignal.sigterm]) {
    unawaited(_muse.dispose(gracefulTimeout: signal == io.ProcessSignal.sigkill ? Duration.zero : _shutdownTimeout));
    return true;
  }

  void _start() {
    _subscriptions
      ..add(_stdin.stream.transform(utf8.decoder).transform(const LineSplitter()).listen(_onLine, onDone: _shutdown))
      ..add(_muse.notifications.listen(_onMuseNotification))
      ..add(_muse.serverRequests.listen(_onMuseRequest));
    unawaited(_exit.whenComplete(_close));
  }

  void _shutdown() => unawaited(_muse.dispose(gracefulTimeout: _shutdownTimeout));

  Future<void> _close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    for (final pending in _pending.values) {
      pending.completeError(StateError("muse serve exited"));
    }
    _pending.clear();
    await _stdout.close();
  }

  // --- ACP in ---

  void _onLine(String line) {
    if (line.trim().isEmpty) return;
    final MuseAcpInboundFrame frame;
    try {
      frame = MuseAcpInboundFrame.fromJson(switch (jsonDecode(line)) {
        final Map<String, dynamic> json => json,
        final other => throw FormatException("ACP frame is not an object: ${other.runtimeType}"),
      });
    } on Object catch (error, stack) {
      Log.w("[muse-serve] dropping a malformed ACP frame", error, stack);
      return;
    }
    switch (frame) {
      case MuseAcpInboundRequest(:final id, :final method, :final params):
        unawaited(_onRequest(id: id, method: method, params: params ?? const {}));
      case MuseAcpInboundNotification(method: AcpMethods.sessionCancel, :final params?):
        unawaited(_cancel(sessionId: MuseAcpSessionRef.fromJson(params).sessionId));
      case MuseAcpInboundNotification(:final method):
        Log.d("[muse-serve] ignoring ACP notification $method");
      case MuseAcpInboundError(:final id, :final error):
        _pending
            .remove(id)
            ?.completeError(AcpRpcException(method: "<response>", code: error.code, message: error.message));
      case MuseAcpInboundResult(:final id, :final result):
        _pending.remove(id)?.complete(result);
    }
  }

  Future<void> _onRequest({required Object id, required String method, required Map<String, dynamic> params}) async {
    try {
      switch (method) {
        case AcpMethods.initialize:
          _respond(
            id: id,
            result: (await _initialize(params: MuseAcpInitializeParams.fromJson(params))).toJson(),
          );
        case AcpMethods.sessionNew:
          final (result, session) = await _newSession(params: MuseAcpSessionParams.fromJson(params));
          _respond(id: id, result: result.toJson());
          _announce(session: session);
        case AcpMethods.sessionLoad:
          final (result, session) = await _loadSession(params: MuseAcpSessionParams.fromJson(params));
          _respond(id: id, result: result.toJson());
          _announce(session: session);
        case AcpMethods.sessionList:
          _respond(
            id: id,
            result: (await _listSessions(params: MuseAcpListParams.fromJson(params))).toJson(),
          );
        case AcpMethods.sessionPrompt:
          _respond(
            id: id,
            result: (await _prompt(params: MuseAcpPromptParams.fromJson(params))).toJson(),
          );
        case AcpMethods.sessionSetConfigOption:
          final set = MuseAcpSetConfigOptionParams.fromJson(params);
          _respond(
            id: id,
            result: (await _setConfigOption(params: set)).toJson(),
          );
        default:
          _fail(id: id, code: _methodNotFound, message: "$method is not supported by Muse Code");
      }
    } on _AcpError catch (error) {
      _fail(id: id, code: error.code, message: error.message);
    } on AcpRpcException catch (error, stack) {
      Log.w("[muse-serve] $method failed in muse serve", error, stack);
      // A Muse refusal keeps its code; a lost process is an internal error,
      // never ACP `auth_required`, which shares -32000.
      final keepsCode = error.method == "<response>" && error.code != AcpRpcException.authRequiredCode;
      _fail(id: id, code: keepsCode ? error.code : _internalError, message: error.message);
    } on Object catch (error, stack) {
      Log.w("[muse-serve] $method failed", error, stack);
      _fail(id: id, code: _internalError, message: error.toString());
    }
  }

  Future<MuseAcpInitializeResult> _initialize({required MuseAcpInitializeParams params}) async {
    final result = await _muse.initialize(
      clientVersion: params.clientInfo?.version ?? "0",
      timeout: MuseServeClient.defaultTimeout,
    );
    if (!result.grantedCapabilities.contains(MuseCapability.sessionMcp)) {
      Log.w("[muse-serve] muse serve did not grant sessionMcp; sessions get no Sesori tools");
    }
    return const MuseAcpInitializeResult(
      protocolVersion: acpProtocolVersion,
      agentCapabilities: MuseAcpAgentCapabilities(
        loadSession: true,
        promptCapabilities: MuseAcpPromptCapabilities(image: true, embeddedContext: false),
        sessionCapabilities: MuseAcpSessionCapabilities(list: {}),
      ),
    );
  }

  Future<(MuseAcpSessionResult, MuseSession)> _newSession({required MuseAcpSessionParams params}) async {
    final roster = _roster(servers: params.mcpServers);
    final started = await _muse.startSession(workspaceRoot: params.cwd, mcpServers: roster);
    final sessionId = started.session.sessionId;
    _attach(sessionId: sessionId, roster: roster, admitted: started.admittedSessionMcpServers);
    return (
      MuseAcpSessionResult(
        sessionId: sessionId,
        configOptions: await _configOptions(sessionId: sessionId),
      ),
      started.session,
    );
  }

  /// `session/read` when this process may not take the session, or already
  /// holds it with the same servers; otherwise `session/resume`, which also
  /// hands it the (refreshed) servers. Either way the history is replayed
  /// before the answer, as ACP `session/load` does.
  Future<(MuseAcpSessionResult, MuseSession)> _loadSession({required MuseAcpSessionParams params}) async {
    final sessionId = params.sessionId;
    if (sessionId == null) throw const _AcpError(code: _invalidParams, message: "session/load needs a sessionId");
    final roster = _roster(servers: params.mcpServers);
    final MuseSession session;
    final MuseSessionHistory history;
    if (_readOnly || _attached[sessionId] == _rosterKey(roster: roster)) {
      final read = await _muse.readSession(sessionId: sessionId);
      (session, history) = (read.session, read.history);
    } else {
      final resumed = await _muse.resumeSession(sessionId: sessionId, mcpServers: roster);
      _attach(sessionId: sessionId, roster: roster, admitted: resumed.admittedSessionMcpServers);
      (session, history) = (resumed.session, resumed.history);
    }
    // An unavailable or snapshot-only transcript fails the load, so the
    // plugin's replay failure path can offer a retry.
    final items = history.items;
    if (history.mode != MuseHistoryMode.inline || items == null) {
      throw _AcpError(code: _internalError, message: "Muse returned no history for $sessionId (${history.mode.name})");
    }
    for (final item in items) {
      _replay(sessionId: sessionId, item: item);
    }
    return (
      MuseAcpSessionResult(
        sessionId: null,
        configOptions: _readOnly ? const [] : await _configOptions(sessionId: sessionId),
      ),
      session,
    );
  }

  Future<AcpSessionListResult> _listSessions({required MuseAcpListParams params}) async {
    final page = await _muse.listSessions(workspaceRoot: params.cwd, cursor: params.cursor);
    return AcpSessionListResult(
      sessions: [
        for (final session in page.sessions)
          AcpSessionInfo(
            sessionId: session.sessionId,
            cwd: session.workspaceRoot,
            title: session.name,
            metadata: null,
            updatedAtMs: const AcpTimestampMsConverter().fromJson(session.updatedAt),
          ),
      ],
      nextCursor: page.nextCursor,
    );
  }

  Future<MuseAcpPromptResult> _prompt({required MuseAcpPromptParams params}) async {
    final sessionId = params.sessionId;
    final input = [for (final block in params.prompt) ?MuseAcpUpdateMapper.inputPart(block: block)];
    if (input case [MuseTextInputPart(:final text)] when text.trim().split(" ").first == _compactPrompt) {
      return await _compact(sessionId: sessionId);
    }
    _awaitingAck.add(sessionId);
    final MuseTurnStartResult ack;
    final bool stopped;
    try {
      ack = await _muse.startTurn(sessionId: sessionId, input: input);
    } finally {
      _awaitingAck.remove(sessionId);
      // A Stop sent before the ack belongs to this start only, even if it failed.
      stopped = _cancelOnAck.remove(sessionId);
    }
    final completion = Completer<MuseTurnCompletedParams>();
    if (_earlyCompletions.remove(ack.turnId) case final done?) {
      completion.complete(done);
    } else {
      _turns[ack.turnId] = (sessionId: sessionId, stopping: stopped, completion: completion);
    }
    _earlyCompletions.removeWhere((_, done) => done.sessionId == sessionId);
    if (stopped) unawaited(_interrupt(sessionId: sessionId, turnId: ack.turnId));
    final done = await completion.future;
    return switch (done.terminal) {
      MuseTurnTerminal.completed => const MuseAcpPromptResult(stopReason: MuseAcpStopReason.endTurn),
      MuseTurnTerminal.cancelled => const MuseAcpPromptResult(stopReason: MuseAcpStopReason.cancelled),
      MuseTurnTerminal.failed || MuseTurnTerminal.unknown => throw _AcpError.turnFailed(error: done.error),
    };
  }

  /// `/compact` runs as `session/compact`: sent as a turn, Muse would hand
  /// it to the model as plain text.
  Future<MuseAcpPromptResult> _compact({required String sessionId}) async {
    final outcome = Completer<MuseItem?>();
    _compactions[sessionId] = outcome;
    try {
      final ack = await _muse.compact(sessionId: sessionId, timeout: MuseServeClient.defaultTimeout);
      switch (ack.status) {
        case MuseCompactStatus.noop:
          _notice(sessionId: sessionId, text: "Nothing to compact (${ack.reason ?? "no compactable history"}).");
          return const MuseAcpPromptResult(stopReason: MuseAcpStopReason.endTurn);
        // Queued and steered compactions run later in the active run; each
        // still ends in its compaction item.
        case MuseCompactStatus.accepted || MuseCompactStatus.queued || MuseCompactStatus.steered:
          break;
        case MuseCompactStatus.unknown:
          Log.e("[muse-serve] unknown compact status for $sessionId; waiting for its compaction item");
      }
      final item = await outcome.future;
      if (item == null) return const MuseAcpPromptResult(stopReason: MuseAcpStopReason.cancelled);
      return switch (item.outcome) {
        MuseCompactionOutcome.compacted ||
        MuseCompactionOutcome.noop => const MuseAcpPromptResult(stopReason: MuseAcpStopReason.endTurn),
        MuseCompactionOutcome.cancelled => const MuseAcpPromptResult(stopReason: MuseAcpStopReason.cancelled),
        null || MuseCompactionOutcome.failed || MuseCompactionOutcome.unknown => throw _AcpError(
          code: _internalError,
          message: "Compaction failed: ${item.reason ?? "unknown reason"}",
        ),
      };
    } finally {
      _compactions.remove(sessionId);
    }
  }

  Future<void> _cancel({required String sessionId}) async {
    // MSP has no compaction cancel: Stop frees the prompt, and Muse may
    // still finish compacting.
    if (_compactions[sessionId] case final compaction? when !compaction.isCompleted) {
      Log.i("[muse-serve] stopped waiting for $sessionId's compaction; Muse may still finish it");
      compaction.complete(null);
    }
    final turns = [
      for (final MapEntry(key: turnId, value: turn) in _turns.entries)
        if (turn.sessionId == sessionId) (turnId: turnId, completion: turn.completion),
    ];
    if (turns.isEmpty && _awaitingAck.contains(sessionId)) _cancelOnAck.add(sessionId);
    for (final (:turnId, :completion) in turns) {
      _turns[turnId] = (sessionId: sessionId, stopping: true, completion: completion);
    }
    for (final (:turnId, completion: _) in turns) {
      await _interrupt(sessionId: sessionId, turnId: turnId);
    }
  }

  Future<void> _interrupt({required String sessionId, required String turnId}) async {
    try {
      await _muse.interruptTurn(sessionId: sessionId, turnId: turnId);
    } on Object catch (error, stack) {
      Log.w("[muse-serve] could not interrupt $turnId", error, stack);
    }
  }

  Future<MuseAcpSessionResult> _setConfigOption({required MuseAcpSetConfigOptionParams params}) async {
    final sessionId = params.sessionId;
    switch (MuseConfigOptionKind.values.where((kind) => kind.category == params.configId).firstOrNull) {
      case MuseConfigOptionKind.model:
        await _muse.setModel(sessionId: sessionId, modelId: params.value);
        _models[sessionId] = params.value;
      case MuseConfigOptionKind.thoughtLevel:
        final effort = MuseReasoningEffort.values.asNameMap()[params.value];
        if (effort == null || effort == MuseReasoningEffort.unknown) {
          throw _AcpError(code: _invalidParams, message: "unknown reasoning effort ${params.value}");
        }
        await _muse.setReasoningEffort(sessionId: sessionId, effort: effort);
        _efforts[sessionId] = effort;
      case null:
        throw _AcpError(code: _invalidParams, message: "unknown config option ${params.configId}");
    }
    return MuseAcpSessionResult(sessionId: null, configOptions: await _configOptions(sessionId: sessionId));
  }

  /// The model picker, and the reasoning efforts the current model accepts.
  /// Muse reports the active model but not the session's effort, so the
  /// effort this endpoint set wins, then the model's default.
  Future<List<MuseAcpConfigOption>> _configOptions({required String sessionId}) async {
    final models = (await _muse.listModels(sessionId: sessionId)).models;
    final currentId =
        _models[sessionId] ??
        models.where((model) => model.isActive).firstOrNull?.modelId ??
        models.where((model) => model.isDefault).firstOrNull?.modelId;
    final current = models.where((model) => model.modelId == currentId).firstOrNull;
    final efforts = [
      for (final effort in current?.variants ?? const <MuseReasoningEffort>[])
        if (effort != MuseReasoningEffort.unknown) effort,
    ];
    final chosenEffort = _efforts[sessionId];
    final effort = chosenEffort != null && efforts.contains(chosenEffort)
        ? chosenEffort
        : current?.defaultReasoningEffort;
    return [
      MuseAcpConfigOption(
        id: MuseConfigOptionKind.model.category,
        name: "Model",
        category: MuseConfigOptionKind.model.category,
        type: MuseAcpConfigOptionType.select,
        currentValue: currentId,
        options: [
          for (final model in models)
            MuseAcpConfigValue(value: model.modelId, name: model.displayLabel ?? model.modelId),
        ],
      ),
      if (efforts.isNotEmpty)
        MuseAcpConfigOption(
          id: MuseConfigOptionKind.thoughtLevel.category,
          name: "Reasoning effort",
          category: MuseConfigOptionKind.thoughtLevel.category,
          type: MuseAcpConfigOptionType.select,
          currentValue: effort?.name,
          options: [for (final option in efforts) MuseAcpConfigValue(value: option.name, name: option.name)],
        ),
    ];
  }

  // --- Muse in ---

  void _onMuseNotification(MuseServeNotification notification) {
    switch (notification) {
      case MuseItemNotification(:final sessionId, :final phase, :final item):
        _onItem(sessionId: sessionId, phase: phase, item: item);
      case MuseItemDeltaNotification(:final sessionId, :final params):
        _onDelta(sessionId: sessionId, params: params);
      case MuseTurnCompletedNotification(:final params):
        final turn = _turns.remove(params.turnId);
        if (turn != null) {
          turn.completion.complete(params);
        } else if (_awaitingAck.contains(params.sessionId)) {
          _earlyCompletions[params.turnId] = params;
        }
      case MuseSessionNameChangedNotification(:final sessionId, :final name):
        _update(
          sessionId: sessionId,
          update: MuseAcpUpdate.sessionInfoUpdate(title: name),
        );
      case MuseApprovalResolvedNotification(:final approvalId):
        _withdrawApproval(approvalId: approvalId);
      case MuseUnknownNotification():
        break;
    }
  }

  void _onItem({required String sessionId, required MuseItemPhase phase, required MuseItem item}) {
    final finished = phase == MuseItemPhase.completed;
    switch (item.kind) {
      case MuseItemKind.agentMessage || MuseItemKind.reasoning when finished:
        // Text streams as deltas; an item that never streamed arrives whole.
        if (!_streamedItems.remove(item.itemId)) _replay(sessionId: sessionId, item: item);
      case MuseItemKind.toolCall when phase == MuseItemPhase.started:
        _update(
          sessionId: sessionId,
          update: MuseAcpUpdateMapper.toolCall(item: item),
        );
      case MuseItemKind.toolCall:
        _update(
          sessionId: sessionId,
          update: MuseAcpUpdateMapper.toolCallUpdate(item: item),
        );
      case MuseItemKind.compaction when finished && item.outcome != null:
        if (_compactions[sessionId] case final compaction? when !compaction.isCompleted) compaction.complete(item);
      // The plugin shows its own copy of the user's prompt while live.
      case MuseItemKind.agentMessage ||
          MuseItemKind.reasoning ||
          MuseItemKind.compaction ||
          MuseItemKind.userMessage ||
          MuseItemKind.unknown:
        break;
    }
  }

  void _onDelta({required String sessionId, required MuseItemDeltaParams params}) {
    final update = MuseAcpUpdateMapper.delta(params: params);
    if (update == null) return;
    _streamedItems.add(params.itemId);
    _update(sessionId: sessionId, update: update);
  }

  void _replay({required String sessionId, required MuseItem item}) {
    if (MuseAcpUpdateMapper.replay(item: item) case final update?) _update(sessionId: sessionId, update: update);
  }

  Future<void> _onMuseRequest(MuseServeServerRequest request) async {
    switch (request) {
      case MuseApprovalServerRequest(:final id, :final params):
        _muse.acknowledgeServerRequest(id: id);
        await _askApproval(params: params);
      case MuseUnsupportedServerRequest(:final id, :final method):
        _muse.refuseServerRequest(id: id, method: method);
    }
  }

  /// Asks the plugin through `session/request_permission`, then answers Muse
  /// with `approval/decide`. A dismissed question picks Muse's refusal, which is
  /// `abort` where Muse offers no `denied` choice, as for shell commands.
  Future<void> _askApproval({required MuseApprovalRequestParams params}) async {
    final choices = params.availableChoices;
    final refusal =
        choices.where((c) => c.decision == MuseApprovalDecision.denied).firstOrNull ??
        choices.where((c) => c.decision == MuseApprovalDecision.abort).firstOrNull;
    final options = [
      for (final choice in choices)
        if (choice.choiceId == refusal?.choiceId)
          MuseAcpPermissionOption(
            optionId: choice.choiceId,
            name: choice.label,
            kind: MuseAcpPermissionOptionKind.rejectOnce,
          )
        else if (_allowKind(decision: choice.decision) case final kind?)
          MuseAcpPermissionOption(optionId: choice.choiceId, name: choice.label, kind: kind),
    ];
    final subject = params.subject;
    final requestId = _nextRequestId++;
    _approvals[params.approvalId] = requestId;
    try {
      final raw = await _request(
        id: requestId,
        method: AcpMethods.sessionRequestPermission,
        params: MuseAcpPermissionRequest(
          sessionId: params.sessionId,
          toolCall: MuseAcpPermissionToolCall(
            toolCallId: params.toolCallId,
            title: subject.command ?? subject.path ?? subject.target ?? params.toolName,
            kind: _approvalLabel(params: params),
          ),
          options: options,
        ).toJson(),
      );
      final outcome = MuseAcpPermissionResult.fromJson(switch (raw) {
        final Map<String, dynamic> json => json,
        _ => throw FormatException("request_permission answer is not an object", raw),
      }).outcome;
      final choiceId = outcome.outcome == MuseAcpPermissionOutcomeKind.selected ? outcome.optionId : refusal?.choiceId;
      if (choiceId == null) {
        Log.w("[muse-serve] approval ${params.approvalId} offers no way to refuse it");
        await _failTurn(
          sessionId: params.sessionId,
          turnId: params.turnId,
          message: "Muse didn't offer a way to refuse this, so the turn was stopped.",
        );
        return;
      }
      await _muse.decideApproval(request: params, choiceId: choiceId);
    } on TimeoutException catch (error, stack) {
      // A slow reply doesn't mean the answer got lost, so the turn goes on.
      Log.w("[muse-serve] Muse did not confirm the answer to approval ${params.approvalId}", error, stack);
    } on Object catch (error, stack) {
      Log.w("[muse-serve] approval ${params.approvalId} was not answered", error, stack);
      // Muse already settled a withdrawn approval, so its turn goes on.
      if (_approvals[params.approvalId] == requestId) {
        await _failTurn(
          sessionId: params.sessionId,
          turnId: params.turnId,
          message: "Your answer didn't reach Muse, so the turn was stopped.",
        );
      }
    } finally {
      if (_approvals[params.approvalId] == requestId) _approvals.remove(params.approvalId);
    }
  }

  /// The tool, and for a chained command which part of it is asked about, since
  /// Muse sends the whole command with each part.
  static String _approvalLabel({required MuseApprovalRequestParams params}) {
    final current = params.currentRequirementId.sourceIndex;
    final part = params.subject.stages?.where((s) => s.requirementId.sourceIndex == current).firstOrNull;
    if (part case MuseApprovalStage(:final position?, :final totalStages?) when totalStages > 1) {
      return "${params.toolName} · part $position of $totalStages";
    }
    return params.toolName;
  }

  /// Stops a turn that waits on an approval nobody can answer, and fails its
  /// prompt with [message]. A turn the user is already stopping just ends.
  Future<void> _failTurn({required String sessionId, required String turnId, required String message}) async {
    if (_turns[turnId]?.stopping ?? false) return;
    final turn = _turns.remove(turnId);
    await _interrupt(sessionId: sessionId, turnId: turnId);
    turn?.completion.completeError(_AcpError(code: _internalError, message: message));
  }

  static MuseAcpPermissionOptionKind? _allowKind({required MuseApprovalDecision decision}) => switch (decision) {
    MuseApprovalDecision.approved => MuseAcpPermissionOptionKind.allowOnce,
    MuseApprovalDecision.approvedForSession => MuseAcpPermissionOptionKind.allowAlways,
    MuseApprovalDecision.approvedPolicyAmendment ||
    MuseApprovalDecision.denied ||
    MuseApprovalDecision.deniedPolicyAmendment ||
    MuseApprovalDecision.timedOut ||
    MuseApprovalDecision.abort ||
    MuseApprovalDecision.unknown => null,
  };

  /// Muse settled the approval itself (another client, a timeout), so the
  /// plugin's open question is withdrawn.
  void _withdrawApproval({required String approvalId}) {
    final requestId = _approvals.remove(approvalId);
    if (requestId == null) return;
    _notify(
      method: AcpMethods.cancelRequest,
      params: MuseAcpCancelRequest(requestId: requestId).toJson(),
    );
    _pending.remove(requestId)?.completeError(StateError("approval $approvalId resolved in Muse"));
  }

  // --- ACP out ---

  void _attach({
    required String sessionId,
    required Map<String, MuseSessionMcpServer> roster,
    required List<String> admitted,
  }) {
    _attached[sessionId] = _rosterKey(roster: roster);
    final withheld = roster.keys.where((name) => !admitted.contains(name));
    if (withheld.isNotEmpty) Log.w("[muse-serve] $sessionId was not given MCP servers ${withheld.join(", ")}");
  }

  /// Commands, then the session's name, after a `session/new` or `session/load`
  /// answer, as ACP agents send them.
  void _announce({required MuseSession session}) {
    _update(
      sessionId: session.sessionId,
      update: const MuseAcpUpdate.availableCommandsUpdate(
        availableCommands: [MuseAcpCommand(name: _compactCommand, description: "Compact the conversation context")],
      ),
    );
    if (session.name case final name?) {
      _update(
        sessionId: session.sessionId,
        update: MuseAcpUpdate.sessionInfoUpdate(title: name),
      );
    }
  }

  void _notice({required String sessionId, required String text}) => _update(
    sessionId: sessionId,
    update: MuseAcpUpdate.agentMessageChunk(
      content: MuseAcpContent.text(text: text),
      messageId: "muse-serve-notice-${_nextNoticeId++}",
    ),
  );

  void _update({required String sessionId, required MuseAcpUpdate update}) => _notify(
    method: AcpMethods.sessionUpdate,
    params: MuseAcpSessionNotification(sessionId: sessionId, update: update).toJson(),
  );

  Future<Object?> _request({required int id, required String method, required Map<String, dynamic> params}) {
    final completer = Completer<Object?>();
    _pending[id] = completer;
    _write(frame: {"id": id, "method": method, "params": params});
    return completer.future;
  }

  void _respond({required Object id, required Map<String, dynamic> result}) =>
      _write(frame: {"id": id, "result": result});

  void _fail({required Object id, required int code, required String message}) => _write(
    frame: {
      "id": id,
      "error": MuseAcpRpcError(code: code, message: message).toJson(),
    },
  );

  void _notify({required String method, required Map<String, dynamic> params}) =>
      _write(frame: {"method": method, "params": params});

  /// JSON-RPC envelope around an already typed payload.
  void _write({required Map<String, Object?> frame}) {
    if (_stdout.isClosed) return;
    _stdout.add(utf8.encode("${jsonEncode({"jsonrpc": "2.0", ...frame})}\n"));
  }

  static Map<String, MuseSessionMcpServer> _roster({required List<MuseAcpMcpServer> servers}) => {
    for (final server in servers)
      server.name: MuseSessionMcpServer(
        transport: MuseMcpTransport.streamableHttp,
        url: server.url,
        headers: {for (final header in server.headers) header.name: header.value},
      ),
  };

  static String _rosterKey({required Map<String, MuseSessionMcpServer> roster}) =>
      jsonEncode({for (final MapEntry(:key, :value) in roster.entries) key: value.toJson()});

  static const int _methodNotFound = -32601;
  static const int _invalidParams = -32602;
  static const int _internalError = -32603;
}

class const _AcpError({required final int code, required final String message}) implements Exception {
  /// A failed turn. A logged-out Muse fails the turn, not the session, so
  /// that failure carries the login hint and ACP `auth_required`.
  factory turnFailed({required MuseTurnError? error}) => error?.kind == MuseTurnErrorKind.authRequired
      ? const _AcpError(
          code: AcpRpcException.authRequiredCode,
          message: "Muse Code is not logged in. ${MuseBinary.loginActionHint}",
        )
      : _AcpError(code: MuseServeAgent._internalError, message: error?.message ?? "The Muse turn failed");
}
