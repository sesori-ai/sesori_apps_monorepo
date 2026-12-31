import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "models/omp_compaction_models.dart";
import "models/omp_retry_models.dart";
import "omp_identity.dart";
import "trackers/omp_compaction_tracker.dart";

/// Oh My Pi's ACP mapping: OMP's own tool names and its automatic compaction
/// and provider-retry notifications on top of stock ACP.
///
/// A compaction outside an accepted prompt (OMP's opt-in idle compaction)
/// reads as busy only through the plugin's status query, so a history read
/// leaves its row running. It sends no live busy status: the bridge would
/// take the busy-to-idle pair for a finished turn and push a completion
/// notification for a turn the user never ran. `hasPendingTurn` is the
/// plugin's turn accounting, which counts a prompt from acceptance.
class OmpEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
  required final OmpCompactionTracker compactionTracker,
  required final bool Function({required String sessionId}) hasPendingTurn,
  required final ServerClock clock,
}) extends AcpEventMapper {
  /// Sent for automatic compaction only; a manual `/compact` sends neither.
  static const String compactionStartMethod = "_omp/compaction/start";
  static const String compactionEndMethod = "_omp/compaction/end";

  /// Sent around a provider retry (from 19.4.10).
  static const String retryStartMethod = "_omp/retry/start";
  static const String retryEndMethod = "_omp/retry/end";

  /// Sessions whose compaction is still running; the harness is working.
  List<String> get compactingSessionIds => compactionTracker.runningSessionIds;

  /// The retry status of each session whose turn is waiting on a provider
  /// retry, so a status refresh keeps showing it.
  final Map<String, PluginSessionStatus> _retryStatuses = {};

  Map<String, PluginSessionStatus> get retryStatuses => Map.unmodifiable({
    for (final MapEntry(key: sessionId, value: status) in _retryStatuses.entries)
      if (hasPendingTurn(sessionId: sessionId)) sessionId: status,
  });

  /// OMP sends its own tool name as a top-level `name` on `tool_call` (outside
  /// the ACP schema, from 18.18.8); its `kind` buckets task, wait and ask as
  /// `other`, so the name labels the card instead.
  @override
  String? toolNameForToolUpdate({required Map<String, dynamic> update}) {
    final name = update["name"];
    return name is String && name.isNotEmpty ? name : null;
  }

  /// OMP names an MCP tool `mcp__<server>_<tool>`, with one underscore
  /// before the tool.
  static const String _sesoriToolPrefix = "mcp__${sesoriMcpServerName}_";

  /// OMP can run an MCP tool by writing its arguments to this virtual file.
  static const String _sesoriToolDevicePrefix = "xd://$_sesoriToolPrefix";

  static final RegExp _whitespace = RegExp(r"\s+");

  /// OMP calls a Sesori tool directly, or since 19.1 as a command its `bash`
  /// tool runs (`<tool> <args>`), or by writing to its `xd://` file.
  /// A command asking only for the tool's `--help` calls nothing.
  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) {
    final input = update["rawInput"];
    return switch ((toolNameForToolUpdate(update: update), input)) {
      ("bash", {"command": final String command}) => switch (command.trim().split(_whitespace)) {
        [_, "--help" || "-h"] => null,
        [final word, ...] => sesoriToolNameAfter(prefix: _sesoriToolPrefix, qualifiedName: word),
        [] => null,
      },
      ("write", {"path": final String path}) => sesoriToolNameAfter(
        prefix: _sesoriToolDevicePrefix,
        qualifiedName: path,
      ),
      (final String name, _) => sesoriToolNameAfter(prefix: _sesoriToolPrefix, qualifiedName: name),
      (null, _) => null,
    };
  }

  /// OMP titles a call of its shell tool `$ <command>` and sends the whole
  /// command in `rawInput` (`acp-event-mapper.ts` `buildToolTitle`, read on
  /// 17.2.13 and 19.8.6); the title is cut after 4000 characters. Without it
  /// the bridge drops the output. A Sesori tool run through `bash` stays one.
  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) {
    if (update case {"title": final String title, "rawInput": {"command": final String command}}
        when title.startsWith(_commandEcho) && sesoriToolForToolUpdate(update: update) == null) {
      return command.trim().isEmpty ? null : command;
    }
    return null;
  }

  /// OMP finishes a prompt's compactions, and waits for a running idle one,
  /// before it answers the prompt. A compaction still recorded here lost its
  /// end, so the bridge's idle sweep settles its row.
  @override
  List<BridgeSseEvent> finalizeTurn({required String sessionId}) {
    compactionTracker.forgetSession(sessionId: sessionId);
    _retryStatuses.remove(sessionId);
    return super.finalizeTurn(sessionId: sessionId);
  }

  @override
  void forgetSession(String sessionId) {
    compactionTracker.forgetSession(sessionId: sessionId);
    _retryStatuses.remove(sessionId);
    super.forgetSession(sessionId);
  }

  /// Drops the compactions and retries that died with the OMP process and returns the
  /// idle events for those that held their session busy outside a turn.
  List<BridgeSseEvent> endCompactionsAfterExit() {
    final idle = [
      for (final sessionId in compactionTracker.runningSessionIds)
        if (!hasPendingTurn(sessionId: sessionId)) BridgeSseSessionIdle(sessionID: sessionId),
    ];
    compactionTracker.clear();
    _retryStatuses.clear();
    return idle;
  }

  /// OMP sends an aborted reply that produced nothing as one whole text chunk
  /// holding its abort reason: on history replay (`acp-agent.ts`
  /// `#replayAssistantMessage`) and, for a failed request that never streamed,
  /// live (`#flushUnreportedTurnError`). "Interrupted by user" is the reason of
  /// a stop, "Request was aborted" that of a bare abort. Shown as an error row
  /// instead of a reply bubble: a stop as a stopped row named like the live
  /// stop's row, so a reload keeps one row, and a bare abort as a failure.
  @override
  AcpHaltNotice? classifyHaltNotice({required String text}) => switch (text.trim()) {
    "Interrupted by user" => const AcpHaltNotice(
      errorName: AcpEventMapper.stoppedErrorName,
      kind: PluginErrorKind.stopped,
    ),
    "Request was aborted" || "Request was aborted." => const AcpHaltNotice(
      errorName: "omp_aborted",
      kind: PluginErrorKind.failure,
    ),
    _ => null,
  };

  /// Drops the message id from an abort-reason chunk (see
  /// [classifyHaltNotice]). The shared mapper reads only id-less chunks as
  /// halt notices, because an identified message may still grow; OMP sends the
  /// reason whole, as the message's only content.
  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) {
    final update = params["update"];
    if (update is! Map) return params;
    if (update["sessionUpdate"] == "tool_call" || update["sessionUpdate"] == "tool_call_update") {
      return _withPlainShellOutput(params: params);
    }
    if (update["sessionUpdate"] != "agent_message_chunk") return params;
    final content = update["content"];
    if (content is! Map || content["type"] != "text") return params;
    final text = content["text"];
    if (text is! String || classifyHaltNotice(text: text) == null) return params;
    return {...params, "update": Map<String, dynamic>.of(update.cast<String, dynamic>())..remove("messageId")};
  }

  /// What OMP puts before the command in a shell call's title and content.
  static const String _commandEcho = r"$ ";

  /// Shows only what a shell command printed. OMP starts the content of a shell
  /// call with the command and repeats output that trimming changes; `rawOutput`
  /// has the output once.
  static Map<String, dynamic> _withPlainShellOutput({required Map<String, dynamic> params}) {
    if (params["update"]
        case {
              "content": [
                {"type": "content", "content": {"type": "text", "text": final String echo}},
                ...final rest,
              ],
            } &&
            final Map<Object?, Object?> update
        when echo.startsWith(_commandEcho)) {
      return {
        ...params,
        "update": {
          ...update.cast<String, dynamic>(),
          "content": switch (update["rawOutput"]) {
            {"content": final List<Object?> output} => [
              for (final block in output) {"type": "content", "content": block},
            ],
            _ => rest,
          },
        },
      };
    }
    return params;
  }

  @override
  bool shouldBufferDuringPromptWrite({required AcpNotification notification}) =>
      // A compaction at the start of a prompt must not reach the client before
      // the accepted user message.
      notification.method == compactionStartMethod ||
      notification.method == compactionEndMethod ||
      notification.method == retryStartMethod ||
      notification.method == retryEndMethod ||
      super.shouldBufferDuringPromptWrite(notification: notification);

  @override
  List<BridgeSseEvent> mapExtension(AcpNotification notification) {
    try {
      return switch (notification.method) {
        compactionStartMethod => _mapCompactionStart(OmpCompactionStartDto.fromJson(notification.params)),
        compactionEndMethod => _mapCompactionEnd(OmpCompactionEndDto.fromJson(notification.params)),
        retryStartMethod => _mapRetryStart(OmpRetryStartDto.fromJson(notification.params)),
        retryEndMethod => _mapRetryEnd(OmpRetryEndDto.fromJson(notification.params)),
        _ => super.mapExtension(notification),
      };
    } on Object catch (error, stackTrace) {
      Log.w("[${OmpPluginIdentity.id}] ignored malformed ${notification.method} notification", error, stackTrace);
      return const [];
    }
  }

  /// Shows the retry wait as the session's status, as OpenCode and Pi do.
  /// Only inside a turn: a live status outside one would read as a finished
  /// turn once it went idle (see the class comment).
  List<BridgeSseEvent> _mapRetryStart(OmpRetryStartDto start) {
    final sessionId = start.sessionId;
    if (!hasPendingTurn(sessionId: sessionId) || start.attempt < 0 || start.delayMs < 0) return const [];
    final status = PluginSessionStatus.retry(
      attempt: start.attempt,
      message: start.errorMessage ?? "Oh My Pi is retrying the provider request.",
      next: clock.now().millisecondsSinceEpoch + start.delayMs,
    );
    _retryStatuses[sessionId] = status;
    return [BridgeSseSessionStatus(sessionID: sessionId, status: status)];
  }

  /// Back to plain busy. A failed retry also fails the prompt, and the shared
  /// ACP path ends the turn with that error.
  List<BridgeSseEvent> _mapRetryEnd(OmpRetryEndDto end) {
    final sessionId = end.sessionId;
    if (end.finalError case final finalError?) {
      Log.w("[${OmpPluginIdentity.id}] provider retry in $sessionId failed: $finalError");
    }
    _retryStatuses.remove(sessionId);
    if (!hasPendingTurn(sessionId: sessionId)) return const [];
    return [BridgeSseSessionStatus(sessionID: sessionId, status: const PluginSessionStatus.busy())];
  }

  List<BridgeSseEvent> _mapCompactionStart(OmpCompactionStartDto start) {
    final sessionId = start.sessionId;
    return _compactionRow(
      sessionId: sessionId,
      compaction: compactionTracker.start(sessionId: sessionId),
      state: const .running(summary: null),
    );
  }

  /// A failed method's fallback to the next preferred one arrives as a new
  /// start/end pair.
  List<BridgeSseEvent> _mapCompactionEnd(OmpCompactionEndDto end) {
    final sessionId = end.sessionId;
    if (end.errorMessage case final errorMessage?) {
      Log.w("[${OmpPluginIdentity.id}] automatic compaction in $sessionId ended with: $errorMessage");
    }
    final PluginCompactionState state;
    if (end.aborted ?? false) {
      state = const .failed(reason: .cancelled);
    } else if (end.skipped ?? false) {
      state = const .failed(reason: .nothingToCompact);
    } else if (end.errorMessage != null) {
      state = const .failed(reason: null);
    } else {
      // OMP reports no summary or freed-token count over ACP.
      state = const .completed(summary: null, freedTokens: null, trigger: .auto);
    }
    final compaction = compactionTracker.finish(sessionId: sessionId);
    return [
      if (compaction != null) ..._compactionRow(sessionId: sessionId, compaction: compaction, state: state),
      if (state is PluginCompactionStateCompleted) BridgeSseSessionCompacted(sessionID: sessionId),
      // Clears a busy status read mid-compaction. After the settled row, so
      // the idle sweep finds nothing running. With no live busy before it,
      // this idle sends no completion notification.
      if (compaction != null && !hasPendingTurn(sessionId: sessionId)) BridgeSseSessionIdle(sessionID: sessionId),
    ];
  }

  /// The live compaction row: one agent message stamped at the start, with
  /// one part that settles in place. History replay shows OMP's own stored
  /// summary instead.
  List<BridgeSseEvent> _compactionRow({
    required String sessionId,
    required OmpRunningCompaction compaction,
    required PluginCompactionState state,
  }) => [
    BridgeSseMessageUpdated(
      info: PluginMessage.assistant(
        id: compaction.messageId,
        sessionID: sessionId,
        agent: pluginId,
        modelID: null,
        providerID: null,
        variant: null,
        // The agent's own work, so the row shows as it does on every harness.
        sender: PluginMessageSender.agent,
        time: PluginMessageTime(created: compaction.startedAtMs, completed: null),
      ),
    ),
    BridgeSseMessagePartUpdated(
      part: PluginMessagePart.compaction(
        id: "${compaction.messageId}-part",
        sessionID: sessionId,
        messageID: compaction.messageId,
        compactionState: state,
      ),
    ),
  ];
}
