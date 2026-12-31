import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/deepseek_acp_api.dart";
import "api/models/deepseek_protocol_dto.dart";
import "deepseek_message_time_parser.dart";
import "repositories/mappers/deepseek_subagent_mapper.dart";
import "repositories/trackers/deepseek_compaction_tracker.dart";
import "repositories/trackers/deepseek_delegation_tracker.dart";

class DeepSeekEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
  required final DeepSeekAcpApi api,
  required final DeepSeekMessageTimeParser messageTimeParser,
  required final DeepSeekSubagentMapper subagentMapper,
  required final DeepSeekDelegationTracker delegationTracker,
  required final DeepSeekCompactionTracker compactionTracker,
}) extends AcpEventMapper {
  @override
  PluginMessageTime? messageTimeForNotification({required AcpNotification notification}) =>
      messageTimeParser.parse(notification.params);

  /// DeepSeek Harness names an MCP tool `mcp__<server>__<tool>`; the adapter
  /// sends that name as an MCP call's title.
  static const String _sesoriToolPrefix = "mcp__${sesoriMcpServerName}__";

  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) => switch (update["title"]) {
    final String title => sesoriToolNameAfter(prefix: _sesoriToolPrefix, qualifiedName: title),
    _ => null,
  };

  /// DeepSeek Harness titles a shell call with its whole command. The other
  /// `execute` call, a code program, has its description there and its code in
  /// `rawInput`; a background command repeats the command in `rawInput`.
  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) => switch (update) {
    {"kind": "execute", "title": final String title} when (update["rawInput"] ?? title) == title =>
      title.trim().isEmpty ? null : title,
    _ => null,
  };

  /// The Markdown fence DeepSeek Harness puts around the text of a refused,
  /// unstartable or background shell command.
  static final RegExp _consoleFence = RegExp(r"^```console\n(.*)\n```$", dotAll: true);

  /// Message-id prefix the adapter (0.2.4+) gives a turn's content-refusal
  /// explanation, live and on history replay.
  static const String _refusalMessageIdPrefix = "deepseek-refusal-";

  /// DeepSeek Harness's own wording for a turn its content safety review
  /// refused (`CONTENT_REFUSED`, dsh-llm-deepseek 0.2.2-rc.4), optionally
  /// followed by the provider's explanation.
  static const String _contentRefusalText = "DeepSeek refused to answer under its content safety review";

  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) => switch (params["update"]) {
    {"sessionUpdate": "agent_message_chunk", "messageId": final String messageId}
        when messageId.startsWith(_refusalMessageIdPrefix) =>
      _withoutMessageId(params: params),
    {
      "sessionUpdate": "tool_call_update",
      "content": [{"type": "content", "content": {"type": "text", "text": final String text}}],
    } =>
      _withoutConsoleFence(params: params, text: text),
    _ => params,
  };

  /// Drops the message id from the adapter's content-refusal explanation.
  ///
  /// The shared mapper and the history loader read only id-less assistant text
  /// as a halt notice, because an identified message may still grow. The
  /// adapter sends this explanation as one complete chunk under its own id and
  /// then ends the prompt with `refusal`, so nothing can join it.
  Map<String, dynamic> _withoutMessageId({required Map<String, dynamic> params}) {
    final update = params["update"];
    if (update is! Map) return params;
    return {...params, "update": Map<String, dynamic>.of(update.cast<String, dynamic>())..remove("messageId")};
  }

  Map<String, dynamic> _withoutConsoleFence({required Map<String, dynamic> params, required String text}) {
    final update = params["update"];
    final plain = _consoleFence.firstMatch(text)?.group(1);
    if (update is! Map || plain == null) return params;
    return {
      ...params,
      "update": {
        ...update.cast<String, dynamic>(),
        "content": [
          {
            "type": "content",
            "content": {"type": "text", "text": plain},
          },
        ],
      },
    };
  }

  /// Shows a content refusal as a failed-turn notice, live and after reload.
  @override
  AcpHaltNotice? classifyHaltNotice({required String text}) => text.startsWith(_contentRefusalText)
      ? const AcpHaltNotice(errorName: "deepseek_content_refused", kind: PluginErrorKind.failure)
      : null;

  final Map<String, Map<String, _DeferredDeepSeekDelegation>> _deferredDelegations = {};

  void resetLiveState() {
    _deferredDelegations.clear();
    delegationTracker.clear();
    compactionTracker.clear();
  }

  @override
  void beginTurn({required String sessionId, required String? messageId}) {
    _deferredDelegations.remove(sessionId);
    compactionTracker.forgetSession(sessionId: sessionId);
    super.beginTurn(sessionId: sessionId, messageId: messageId);
  }

  @override
  void forgetSession(String sessionId) {
    _deferredDelegations.remove(sessionId);
    delegationTracker.forgetSession(sessionId: sessionId);
    compactionTracker.forgetSession(sessionId: sessionId);
    super.forgetSession(sessionId);
  }

  @override
  AcpToolCallSessionLookup lookupSessionForToolCallId({required String? toolCallId}) {
    if (toolCallId == null || toolCallId.isEmpty) {
      return super.lookupSessionForToolCallId(toolCallId: toolCallId);
    }
    final sessionIds = <String>{
      for (final entry in _deferredDelegations.entries)
        if (entry.value.containsKey(toolCallId)) entry.key,
    };
    switch (delegationTracker.lookupToolCallId(toolCallId: toolCallId)) {
      case DeepSeekDelegationFound(:final sessionId):
        sessionIds.add(sessionId);
      case DeepSeekDelegationAmbiguous():
        return const AcpToolCallSessionAmbiguous();
      case DeepSeekDelegationNotFound():
        break;
    }
    switch (super.lookupSessionForToolCallId(toolCallId: toolCallId)) {
      case AcpToolCallSessionFound(:final sessionId):
        sessionIds.add(sessionId);
      case AcpToolCallSessionAmbiguous():
        return const AcpToolCallSessionAmbiguous();
      case AcpToolCallSessionNotFound():
        break;
    }
    return switch (sessionIds.toList(growable: false)) {
      [final sessionId] => AcpToolCallSessionFound(sessionId: sessionId),
      [] => const AcpToolCallSessionNotFound(),
      _ => const AcpToolCallSessionAmbiguous(),
    };
  }

  /// Protocol v2 delays exact delegation calls and identifiable reordered
  /// updates until either their correlated lifecycle start arrives (the child
  /// tile replaces them) or a standard terminal frame proves startup failed
  /// (one generic error card remains visible). This avoids both duplicate cards
  /// and invisible failures.
  @override
  List<BridgeSseEvent> map(AcpNotification notification) {
    if (notification.method != AcpMethods.sessionUpdate) {
      return super.map(notification);
    }
    final sessionId = notification.params["sessionId"];
    final update = notification.params["update"];
    if (sessionId is! String || sessionId.isEmpty || update is! Map<String, dynamic>) {
      return super.map(notification);
    }
    final toolCallId = update["toolCallId"];
    if (toolCallId is! String || toolCallId.isEmpty) return super.map(notification);
    final delegationStarted = delegationTracker.isStarted(
      parentSessionId: sessionId,
      toolCallId: toolCallId,
    );
    final title = switch (update["title"]) {
      final String value => value,
      _ => null,
    };
    final status = switch (update["status"]) {
      final String value => value,
      _ => null,
    };
    final hasDelegationTitle = title != null && _isDelegationTitle(title: title);
    switch (update["sessionUpdate"]) {
      case "tool_call" when hasDelegationTitle:
      case "tool_call_update"
          when delegationStarted ||
              hasDelegationTitle ||
              (_deferredDelegations[sessionId]?.containsKey(toolCallId) ?? false):
        if (delegationStarted) {
          if (status != null && _isTerminalToolStatus(status: status)) {
            delegationTracker.markToolTerminal(parentSessionId: sessionId, toolCallId: toolCallId);
          }
          return const [];
        }
        (_deferredDelegations[sessionId] ??= {})
            .putIfAbsent(toolCallId, _DeferredDeepSeekDelegation.new)
            .merge(notification: notification, update: update);
        if (status != null && _isTerminalToolStatus(status: status)) {
          return _flushDeferredDelegation(sessionId: sessionId, toolCallId: toolCallId);
        }
        return const [];
    }
    return super.map(notification);
  }

  @override
  bool shouldBufferDuringPromptWrite({required AcpNotification notification}) =>
      notification.method == DeepSeekAcpApi.subagentMethod ||
      // A compaction at the start of a prompt must not reach the client before
      // the accepted user message.
      notification.method == DeepSeekAcpApi.sessionStatusMethod ||
      super.shouldBufferDuringPromptWrite(notification: notification);

  @override
  List<BridgeSseEvent> mapExtension(AcpNotification notification) {
    if (notification.method == DeepSeekAcpApi.subagentMethod) {
      return _mapSubagent(notification: notification);
    }
    if (notification.method != DeepSeekAcpApi.sessionStatusMethod) {
      return super.mapExtension(notification);
    }
    try {
      final status = api.parseSessionStatus(notification.params);
      return switch (status) {
        DeepSeekCompactionStartedStatusDto(:final sessionId) => _compactionRow(
          sessionId: sessionId,
          compaction: compactionTracker.start(sessionId: sessionId),
          state: const .running(summary: null),
        ),
        // DeepSeek reports no summary, tokens or trigger. A completion with no
        // recorded start keeps only the session event.
        DeepSeekCompactionCompletedStatusDto(:final sessionId) => [
          if (compactionTracker.finish(sessionId: sessionId) case final compaction?)
            ..._compactionRow(
              sessionId: sessionId,
              compaction: compaction,
              state: const .completed(summary: null, freedTokens: null, trigger: null),
            ),
          BridgeSseSessionCompacted(sessionID: sessionId),
        ],
        DeepSeekWarningStatusDto() => _mapWarning(status),
        DeepSeekRetryStatusDto() => const [],
      };
    } on Object catch (error, stackTrace) {
      Log.w("[deepseek] ignored malformed session status notification", error, stackTrace);
      return const [];
    }
  }

  List<BridgeSseEvent> _mapSubagent({required AcpNotification notification}) {
    try {
      final subagent = api.parseSubagentNotification(notification.params);
      if (childSessions.isDeleted(sessionId: subagent.sessionId) ||
          childSessions.isDeleted(sessionId: subagent.childSessionId)) {
        return const [];
      }
      return switch (subagent) {
        DeepSeekSubagentStartedDto() => _mapSubagentStarted(notification: subagent),
        DeepSeekSubagentEndedDto() => _mapSubagentEnded(notification: subagent),
      };
    } on Object catch (error, stackTrace) {
      final recoveryEvents = _recoverMalformedSubagent(notification: notification);
      Log.w("[deepseek] ignored malformed sub-agent notification", error, stackTrace);
      return recoveryEvents;
    }
  }

  List<BridgeSseEvent> _mapSubagentStarted({required DeepSeekSubagentStartedDto notification}) {
    _removeDeferredDelegation(sessionId: notification.sessionId, toolCallId: notification.toolCallId);
    final events = mapChildSpawned(
      sessionId: notification.sessionId,
      spawn: subagentMapper.mapStarted(notification: notification),
    );
    if (!childSessions.isChild(sessionId: notification.childSessionId)) return events;
    delegationTracker.start(
      parentSessionId: notification.sessionId,
      toolCallId: notification.toolCallId,
      childSessionId: notification.childSessionId,
    );
    setChildModel(
      childSessionId: notification.childSessionId,
      modelId: modelForSession(sessionId: notification.sessionId),
    );
    return events;
  }

  List<BridgeSseEvent> _recoverMalformedSubagent({required AcpNotification notification}) {
    final params = notification.params;
    final sessionId = params["sessionId"];
    final childSessionId = params["childSessionId"];
    if (sessionId is String && childSessions.isDeleted(sessionId: sessionId) ||
        childSessionId is String && childSessions.isDeleted(sessionId: childSessionId)) {
      return const [];
    }
    if (params["kind"] == "started") {
      final toolCallId = params["toolCallId"];
      if (sessionId is String && toolCallId is String) {
        return _flushDeferredDelegation(sessionId: sessionId, toolCallId: toolCallId);
      }
      return const [];
    }
    if (params["kind"] == "ended") {
      if (childSessionId is String && childSessions.isChild(sessionId: childSessionId)) {
        delegationTracker.markChildEnded(childSessionId: childSessionId);
        return mapChildFinished(
          childSessionId: childSessionId,
          status: PluginToolStatus.error,
          output: null,
          error: "DeepSeek sub-agent returned an invalid completion",
        );
      }
    }
    return const [];
  }

  List<BridgeSseEvent> _flushDeferredDelegation({required String sessionId, required String toolCallId}) {
    final deferred = _removeDeferredDelegation(sessionId: sessionId, toolCallId: toolCallId);
    final snapshot = deferred?.snapshot;
    return snapshot == null ? const [] : super.map(snapshot);
  }

  _DeferredDeepSeekDelegation? _removeDeferredDelegation({required String sessionId, required String toolCallId}) {
    final byToolCall = _deferredDelegations[sessionId];
    final deferred = byToolCall?.remove(toolCallId);
    if (byToolCall?.isEmpty ?? false) _deferredDelegations.remove(sessionId);
    return deferred;
  }

  static bool _isDelegationTitle({required String title}) => title == "subagent" || title == "subagent_fork";

  static bool _isTerminalToolStatus({required String status}) => status == "completed" || status == "failed";

  List<BridgeSseEvent> _mapSubagentEnded({required DeepSeekSubagentEndedDto notification}) {
    delegationTracker.markChildEnded(childSessionId: notification.childSessionId);
    final state = subagentMapper.mapState(
      stopReason: notification.stopReason,
      summary: notification.summary,
    );
    return mapChildFinished(
      childSessionId: notification.childSessionId,
      status: state.status,
      output: state.output,
      error: state.error,
    );
  }

  /// The live compaction row: one agent message stamped at the start, with
  /// one part that settles in place. DeepSeek's history has no compaction
  /// record, so the row is live only.
  List<BridgeSseEvent> _compactionRow({
    required String sessionId,
    required DeepSeekRunningCompaction compaction,
    required PluginCompactionState state,
  }) => [
    BridgeSseMessageUpdated(
      info: PluginMessage.assistant(
        id: compaction.messageId,
        sessionID: sessionId,
        agent: null,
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

  List<BridgeSseEvent> _mapWarning(DeepSeekWarningStatusDto status) {
    Log.w("[deepseek] session warning for ${status.sessionId}: ${status.message}");
    return [BridgeSseSessionError(sessionID: status.sessionId)];
  }
}

final class _DeferredDeepSeekDelegation() {
  static const _retainedUpdateKeys = {
    "sessionUpdate",
    "toolCallId",
    "kind",
    "title",
    "status",
    "content",
    "rawOutput",
  };

  final Map<String, dynamic> _mergedUpdate = {};
  Map<String, dynamic>? _latestParams;

  void merge({
    required AcpNotification notification,
    required Map<String, dynamic> update,
  }) {
    if (update.containsKey("content")) {
      _mergedUpdate.remove("rawOutput");
    } else if (update.containsKey("rawOutput")) {
      _mergedUpdate.remove("content");
    }
    for (final entry in update.entries) {
      if (_retainedUpdateKeys.contains(entry.key)) _mergedUpdate[entry.key] = entry.value;
    }
    _latestParams = notification.params;
  }

  AcpNotification? get snapshot {
    final params = _latestParams;
    if (params == null) return null;
    final mergedUpdate = Map<String, dynamic>.unmodifiable(_mergedUpdate);
    return AcpNotification(
      method: AcpMethods.sessionUpdate,
      params: {...params, "update": mergedUpdate},
    );
  }
}
