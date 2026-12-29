import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/pi_assistant_delta.dart";
import "../api/models/pi_event.dart";
import "../api/models/pi_session_history_dto.dart";
import "../models/pi_assistant_stop_reason.dart";
import "../models/pi_compaction_reason.dart";
import "../repositories/mappers/pi_history_mapper.dart";
import "../repositories/mappers/pi_message_identity_builder.dart";
import "../repositories/mappers/pi_persisted_user_text_codec.dart";
import "../trackers/pi_message_identity_tracker.dart";
import "../trackers/pi_tool_tracker.dart";

final class PiEventDispatcher({
  required final PiHistoryMapper historyMapper,
  required final PiMessageIdentityTracker identityTracker,
  required final PiToolTracker toolTracker,
}) {
  final PiHistoryMapper _historyMapper = historyMapper;
  final PiMessageIdentityTracker _identityTracker = identityTracker;
  final PiToolTracker _tools = toolTracker;
  final Map<String, _SessionState> _sessions = {};

  void registerPrompt({
    required String sessionId,
    required String promptId,
    required String? executionText,
    required String? userVisibleText,
  }) {
    _session(sessionId).pendingPrompts.add(
      _PendingPrompt(
        promptId: promptId,
        executionText: executionText,
        userVisibleText: userVisibleText,
      ),
    );
  }

  void cancelPrompt({required String sessionId, required String promptId}) {
    _sessions[sessionId]?.pendingPrompts.removeWhere((prompt) => prompt.promptId == promptId);
  }

  /// The failed row for a turn that ended with no response of its own; see
  /// [PiHistoryMapper.mapTurnFailure].
  BridgeSseEvent turnFailed({
    required String sessionId,
    required String key,
    required ({String providerID, String modelID})? model,
    required String message,
    required DateTime now,
  }) => BridgeSseMessageUpdated(
    info: _historyMapper.mapTurnFailure(
      sessionId: sessionId,
      key: key,
      model: model,
      message: message,
      timestamp: now.millisecondsSinceEpoch,
    ),
  );

  PluginMessageWithParts? activeCompactionMessage({required String sessionId}) {
    final compaction = _sessions[sessionId]?.compaction;
    if (compaction == null) return null;
    return _historyMapper.mapRunningCompaction(
      sessionId: sessionId,
      messageId: compaction.messageId,
      startedAtMs: compaction.startedAtMs,
    );
  }

  /// Ends the live compaction after an abort or a process exit. The row keeps
  /// running under its abandoned ID, and the bridge's idle sweep ends it with
  /// the failure note.
  List<BridgeSseEvent> clearCompaction({required String sessionId}) => _abandonCompaction(
    sessionId: sessionId,
    map: ({required messageId, required startedAtMs}) =>
        _historyMapper.mapRunningCompaction(sessionId: sessionId, messageId: messageId, startedAtMs: startedAtMs),
  );

  void forgetSession({required String sessionId}) {
    _sessions.remove(sessionId);
    _identityTracker.forgetSession(sessionId: sessionId);
    _tools.forgetSession(sessionId: sessionId);
  }

  PluginSessionStatus? sessionStatusFor({required PiEvent event, required DateTime now}) => switch (event) {
    PiAgentStartEvent() ||
    PiAutoRetryEndEvent(success: true) ||
    PiSummarizationRetryAttemptStartEvent() ||
    PiCompactionStartEvent() => const PluginSessionStatus.busy(),
    PiAgentSettledEvent() => const PluginSessionStatus.idle(),
    PiAutoRetryStartEvent(:final attempt, :final delayMs, :final errorMessage) => _retryStatus(
      attempt: attempt,
      delayMs: delayMs,
      errorMessage: errorMessage,
      now: now,
    ),
    PiSummarizationRetryScheduledEvent(:final attempt, :final delayMs, :final errorMessage) => _retryStatus(
      attempt: attempt,
      delayMs: delayMs,
      errorMessage: errorMessage,
      now: now,
    ),
    PiAgentEndEvent() ||
    PiTurnStartEvent() ||
    PiTurnEndEvent() ||
    PiMessageStartEvent() ||
    PiMessageUpdateEvent() ||
    PiMessageEndEvent() ||
    PiToolExecutionStartEvent() ||
    PiToolExecutionUpdateEvent() ||
    PiToolExecutionEndEvent() ||
    PiBashExecutionUpdateEvent() ||
    PiQueueUpdateEvent() ||
    PiCompactionEndEvent() ||
    PiEntryAppendedEvent() ||
    PiSessionInfoChangedEvent() ||
    PiThinkingLevelChangedEvent() ||
    PiAutoRetryEndEvent() ||
    PiSummarizationRetryFinishedEvent() ||
    PiExtensionErrorEvent() ||
    PiUnknownEvent() => null,
  };

  List<BridgeSseEvent> map({
    required String sessionId,
    required PiEvent event,
    required DateTime now,
  }) => switch (event) {
    PiAgentStartEvent() => _status(sessionId: sessionId, event: event, now: now),
    PiAgentSettledEvent() => [
      ..._status(sessionId: sessionId, event: event, now: now),
      BridgeSseSessionIdle(sessionID: sessionId),
    ],
    PiMessageStartEvent(:final message) => _messageStart(sessionId: sessionId, message: message),
    PiMessageUpdateEvent(:final delta) => _messageUpdate(sessionId: sessionId, delta: delta),
    PiMessageEndEvent(:final message) => _messageEnd(sessionId: sessionId, message: message),
    PiToolExecutionStartEvent(:final toolCallId, :final toolName) => _toolRunning(
      sessionId: sessionId,
      toolCallId: toolCallId,
      toolName: toolName,
      result: const {},
    ),
    PiToolExecutionUpdateEvent(:final toolCallId, :final toolName, :final partialResult) => _toolRunning(
      sessionId: sessionId,
      toolCallId: toolCallId,
      toolName: toolName,
      result: partialResult,
    ),
    PiToolExecutionEndEvent(:final toolCallId, :final toolName, :final result, :final isError) => _toolEnd(
      sessionId: sessionId,
      toolCallId: toolCallId,
      toolName: toolName,
      result: result,
      isError: isError,
    ),
    PiAutoRetryStartEvent() ||
    PiSummarizationRetryScheduledEvent() => _status(sessionId: sessionId, event: event, now: now),
    PiAutoRetryEndEvent(:final success, :final attempt, :final finalError) when !success => _retryEnd(
      sessionId: sessionId,
      attempt: attempt,
      finalError: finalError,
    ),
    PiAutoRetryEndEvent() ||
    PiSummarizationRetryAttemptStartEvent() => _status(sessionId: sessionId, event: event, now: now),
    PiCompactionStartEvent() => _compactionStart(sessionId: sessionId, event: event, now: now),
    PiCompactionEndEvent(:final reason, :final aborted, :final willRetry, :final errorMessage, :final summary) =>
      _compactionEnd(
        sessionId: sessionId,
        reason: reason,
        aborted: aborted,
        willRetry: willRetry,
        errorMessage: errorMessage,
        summary: summary,
      ),
    PiExtensionErrorEvent(:final extensionPath, event: final operation, :final error) => _extensionError(
      extensionPath: extensionPath,
      operation: operation,
      error: error,
    ),
    PiEntryAppendedEvent(:final entry) => _entryAppended(sessionId: sessionId, entry: entry),
    PiTurnStartEvent() => _turnStart(sessionId: sessionId),
    PiAgentEndEvent() ||
    PiTurnEndEvent() ||
    PiBashExecutionUpdateEvent() ||
    PiQueueUpdateEvent() ||
    PiSessionInfoChangedEvent() ||
    PiThinkingLevelChangedEvent() ||
    PiSummarizationRetryFinishedEvent() ||
    PiUnknownEvent() => const [],
  };

  List<BridgeSseEvent> _messageStart({required String sessionId, required PiAgentMessageDto? message}) {
    if (message is! PiAssistantMessageDto) return const [];
    final state = _session(sessionId);
    state.clearMessage();
    state
      ..messageId = state.identities.next(role: PiMessageIdentityRole.assistant, timestamp: message.timestamp)
      ..message = message
      ..announced = false;
    return const [];
  }

  List<BridgeSseEvent> _entryAppended({required String sessionId, required PiSessionEntryDto? entry}) {
    if (entry is! PiCustomMessageEntryDto) return const [];
    final state = _session(sessionId);
    final messageId = state.identities.nextTopLevelCustomMessage();
    final mapped = _historyMapper.mapCustomMessageEntry(
      sessionId: sessionId,
      messageId: messageId,
      entry: entry,
    );
    return mapped == null
        ? const []
        : [
            BridgeSseMessageUpdated(info: mapped.info),
            for (final part in mapped.parts) BridgeSseMessagePartUpdated(part: part),
          ];
  }

  List<BridgeSseEvent> _messageUpdate({required String sessionId, required PiAssistantDelta delta}) {
    final state = _session(sessionId);
    final messageId = state.messageId;
    if (messageId == null) return const [];
    return switch (delta) {
      PiTextStartDelta(:final contentIndex) => _startTextPart(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        type: PluginMessagePartType.text,
      ),
      PiThinkingStartDelta(:final contentIndex) => _startTextPart(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        type: PluginMessagePartType.reasoning,
      ),
      PiTextDelta(:final contentIndex, :final delta) => _textDelta(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        delta: delta,
        type: PluginMessagePartType.text,
      ),
      PiThinkingDelta(:final contentIndex, :final delta) => _textDelta(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        delta: delta,
        type: PluginMessagePartType.reasoning,
      ),
      PiTextEndDelta(:final contentIndex, :final content) => _finishTextPart(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        content: content,
        type: PluginMessagePartType.text,
      ),
      PiThinkingEndDelta(:final contentIndex, :final content) => _finishTextPart(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        content: content,
        type: PluginMessagePartType.reasoning,
      ),
      PiToolCallStartDelta(:final contentIndex, :final id, :final toolName) => _toolCallStart(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        toolId: id,
        toolName: toolName,
      ),
      PiToolCallEndDelta(:final contentIndex, :final toolCall) => _toolCall(
        sessionId: sessionId,
        state: state,
        contentIndex: contentIndex,
        toolCall: toolCall,
      ),
      PiMessageStartDelta() ||
      PiToolCallDelta() ||
      PiAssistantDoneDelta() ||
      PiAssistantErrorDelta() ||
      PiUnknownDelta() => const [],
    };
  }

  List<BridgeSseEvent> _messageEnd({required String sessionId, required PiAgentMessageDto? message}) =>
      switch (message) {
        PiAssistantMessageDto() => _assistantEnd(sessionId: sessionId, message: message),
        PiUserMessageDto() => _userEnd(sessionId: sessionId, message: message),
        PiBashExecutionMessageDto() => _bashEnd(sessionId: sessionId, message: message),
        PiCustomMessageDto() => _customEnd(sessionId: sessionId, message: message),
        null => _dropMalformedAssistantEnd(sessionId: sessionId),
        PiToolResultMessageDto() ||
        PiBranchSummaryMessageDto() ||
        PiCompactionSummaryMessageDto() ||
        PiUnknownMessageDto() => const [],
      };

  List<BridgeSseEvent> _assistantEnd({required String sessionId, required PiAssistantMessageDto message}) {
    final state = _session(sessionId);
    final messageId =
        state.messageId ?? state.identities.next(role: PiMessageIdentityRole.assistant, timestamp: message.timestamp);
    final mapped = _historyMapper.mapAssistantMessage(sessionId: sessionId, messageId: messageId, message: message);
    final parts = <PluginMessagePart>[];
    for (final part in mapped.parts) {
      if (part is! PluginMessagePartTool) {
        parts.add(part);
        continue;
      }
      final tracked = _tools.pending(
        sessionId: sessionId,
        messageId: messageId,
        toolId: part.id,
        name: part.tool ?? "tool",
        title: part.state.title,
        shellCommand: part.state.shellCommand,
      );
      if (tracked == null) {
        parts.add(part);
        continue;
      }
      final terminal =
          message.stopReason == PiAssistantStopReason.error || message.stopReason == PiAssistantStopReason.aborted
          ? _tools.complete(
              sessionId: sessionId,
              toolId: tracked.id,
              name: tracked.name,
              state: const PluginToolState(
                status: PluginToolStatus.error,
                title: null,
                shellCommand: null,
                output: null,
                error: "Pi tool call did not complete.",
                attachments: [],
              ),
            )
          : null;
      parts.add(_toolPart(sessionId: sessionId, tool: terminal ?? tracked));
    }
    final removedPartIds = state.emittedPartIds.toList(growable: false);
    final announced = state.announced;
    final visible =
        parts.isNotEmpty ||
        message.stopReason == PiAssistantStopReason.error ||
        message.stopReason == PiAssistantStopReason.aborted;
    state.clearMessage();
    if (!visible) {
      return [
        if (announced) BridgeSseMessageRemoved(sessionID: sessionId, messageID: messageId, isUnreadNotice: false),
      ];
    }
    return [
      BridgeSseMessageUpdated(info: mapped.info),
      for (final partId in removedPartIds)
        BridgeSseMessagePartRemoved(sessionID: sessionId, messageID: messageId, partID: partId),
      for (final part in parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  /// Pi never interleaves message events, so an undecodable end belongs to the
  /// in-flight assistant message, if there is one.
  List<BridgeSseEvent> _dropMalformedAssistantEnd({required String sessionId}) {
    final state = _sessions[sessionId];
    final messageId = state?.messageId;
    if (state == null || messageId == null) return const [];
    final announced = state.announced;
    _tools.beginTurn(sessionId: sessionId);
    state.clearMessage();
    return announced
        ? [BridgeSseMessageRemoved(sessionID: sessionId, messageID: messageId, isUnreadNotice: false)]
        : const [];
  }

  List<BridgeSseEvent> _bashEnd({required String sessionId, required PiBashExecutionMessageDto message}) {
    final state = _session(sessionId);
    final messageId = state.identities.next(
      role: PiMessageIdentityRole.bashExecution,
      timestamp: message.timestamp,
    );
    final mapped = _historyMapper.mapBashExecution(sessionId: sessionId, messageId: messageId, message: message);
    return [
      BridgeSseMessageUpdated(info: mapped.info),
      for (final part in mapped.parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  List<BridgeSseEvent> _userEnd({required String sessionId, required PiUserMessageDto message}) {
    final state = _session(sessionId);
    final text = message.content.whereType<PiTextContentDto>().singleOrNull?.text;
    final promptText = text == null ? null : const PiPersistedUserTextCodec().stripImageHints(text: text);
    final isAttachmentOnlyMessage =
        message.content.isNotEmpty && message.content.every((content) => content is PiImageContentDto);
    var correlationIndex = state.pendingPrompts.indexWhere(
      (prompt) =>
          text == prompt.executionText ||
          promptText == prompt.executionText ||
          ((prompt.executionText?.isEmpty ?? false) && isAttachmentOnlyMessage),
    );
    // Pi expands a `/template` or `/skill:name` prompt before writing the user
    // message, so its text never equals the `/name args` that was sent. The
    // oldest pending prompt owns the next user message.
    if (correlationIndex == -1 && (state.pendingPrompts.firstOrNull?.executionText?.startsWith("/") ?? false)) {
      correlationIndex = 0;
    }
    final correlation = correlationIndex == -1 ? null : state.pendingPrompts.removeAt(correlationIndex);
    return _mapUser(
      sessionId: sessionId,
      state: state,
      message: message,
      exactText: correlation?.userVisibleText,
      promptId: correlation?.promptId,
    );
  }

  /// The user message of prompt [promptId] that Pi never echoed, built from
  /// what was sent. It takes that prompt's own entry, never an identical
  /// prompt's that Pi may still echo.
  List<BridgeSseEvent> mapUnechoedPrompt({
    required String sessionId,
    required String promptId,
    required String? userVisibleText,
    required PiUserMessageDto message,
  }) {
    final state = _session(sessionId);
    state.pendingPrompts.removeWhere((prompt) => prompt.promptId == promptId);
    return _mapUser(
      sessionId: sessionId,
      state: state,
      message: message,
      exactText: userVisibleText,
      promptId: promptId,
    );
  }

  List<BridgeSseEvent> _mapUser({
    required String sessionId,
    required _SessionState state,
    required PiUserMessageDto message,
    required String? exactText,
    required String? promptId,
  }) {
    final messageId = state.identities.next(role: PiMessageIdentityRole.user, timestamp: message.timestamp);
    final mapped = _historyMapper.mapUserMessage(
      sessionId: sessionId,
      messageId: messageId,
      message: message,
      exactText: exactText,
      promptId: promptId,
    );
    if (mapped == null) return const [];
    return [
      BridgeSseMessageUpdated(info: mapped.info),
      for (final part in mapped.parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  List<BridgeSseEvent> _customEnd({required String sessionId, required PiCustomMessageDto message}) {
    final state = _session(sessionId);
    final messageId = state.identities.next(
      role: PiMessageIdentityRole.custom,
      timestamp: message.timestamp,
    );
    final mapped = _historyMapper.mapCustomMessage(
      sessionId: sessionId,
      messageId: messageId,
      message: message,
    );
    if (mapped == null) return const [];
    return [
      BridgeSseMessageUpdated(info: mapped.info),
      for (final part in mapped.parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  List<BridgeSseEvent> _startTextPart({
    required String sessionId,
    required _SessionState state,
    required int? contentIndex,
    required PluginMessagePartType type,
  }) {
    final messageId = state.messageId;
    if (messageId == null || contentIndex == null || contentIndex < 0) return const [];
    final key = (contentIndex: contentIndex, type: type);
    if (!state.startedParts.add(key)) return const [];
    state.emittedPartIds.add(_blockId(messageId: messageId, contentIndex: contentIndex));
    return [
      ..._announce(sessionId: sessionId, state: state),
      BridgeSseMessagePartUpdated(
        part: _textPart(
          sessionId: sessionId,
          messageId: messageId,
          contentIndex: contentIndex,
          type: type,
          text: "",
        ),
      ),
    ];
  }

  List<BridgeSseEvent> _textDelta({
    required String sessionId,
    required _SessionState state,
    required int? contentIndex,
    required String? delta,
    required PluginMessagePartType type,
  }) {
    final messageId = state.messageId;
    if (messageId == null || contentIndex == null || contentIndex < 0 || delta == null || delta.isEmpty) {
      return const [];
    }
    return [
      ..._startTextPart(sessionId: sessionId, state: state, contentIndex: contentIndex, type: type),
      BridgeSseMessagePartDelta(
        sessionID: sessionId,
        messageID: messageId,
        partID: _blockId(messageId: messageId, contentIndex: contentIndex),
        field: "text",
        delta: delta,
      ),
    ];
  }

  List<BridgeSseEvent> _finishTextPart({
    required String sessionId,
    required _SessionState state,
    required int? contentIndex,
    required String? content,
    required PluginMessagePartType type,
  }) {
    final messageId = state.messageId;
    if (messageId == null || contentIndex == null || contentIndex < 0 || content == null) return const [];
    state.startedParts.add((contentIndex: contentIndex, type: type));
    state.emittedPartIds.add(_blockId(messageId: messageId, contentIndex: contentIndex));
    return [
      ..._announce(sessionId: sessionId, state: state),
      BridgeSseMessagePartUpdated(
        part: _textPart(
          sessionId: sessionId,
          messageId: messageId,
          contentIndex: contentIndex,
          type: type,
          text: content,
        ),
      ),
    ];
  }

  List<BridgeSseEvent> _toolCallStart({
    required String sessionId,
    required _SessionState state,
    required int? contentIndex,
    required String? toolId,
    required String? toolName,
  }) {
    if (contentIndex == null || contentIndex < 0) return const [];
    if (state.messageId == null) return const [];
    if (toolId == null || toolName == null || toolId.isEmpty || toolName.isEmpty) return const [];
    return _emitToolCall(
      sessionId: sessionId,
      state: state,
      contentIndex: contentIndex,
      toolId: toolId,
      toolName: toolName,
      title: null,
      shellCommand: null,
    );
  }

  List<BridgeSseEvent> _toolCall({
    required String sessionId,
    required _SessionState state,
    required int? contentIndex,
    required Map<String, Object?> toolCall,
  }) {
    if (contentIndex == null || contentIndex < 0) return const [];
    if (state.messageId == null) return const [];
    final decoded = _historyMapper.decodeToolCall(raw: toolCall);
    if (decoded == null) return const [];
    return _emitToolCall(
      sessionId: sessionId,
      state: state,
      contentIndex: contentIndex,
      toolId: decoded.id,
      toolName: decoded.name,
      title: _historyMapper.titleForToolCall(toolCall: decoded),
      shellCommand: _historyMapper.shellCommandForToolCall(toolCall: decoded),
    );
  }

  List<BridgeSseEvent> _emitToolCall({
    required String sessionId,
    required _SessionState state,
    required int contentIndex,
    required String toolId,
    required String toolName,
    required String? title,
    required String? shellCommand,
  }) {
    final messageId = state.messageId;
    if (messageId == null) return const [];
    final tool = _tools.pending(
      sessionId: sessionId,
      messageId: messageId,
      toolId: toolId,
      name: toolName,
      title: title,
      shellCommand: shellCommand,
    );
    // The content index identifies the streamed block. Prefer it over the
    // decoded ids because start metadata and the cumulative end payload must
    // not produce two visible cards if an upstream id is normalized differently.
    if (!state.emittedToolContentIndexes.add(contentIndex)) return const [];
    // The start event already announced this part; the terminal delta adds no
    // new display state. `message_end` remains authoritative and reconciles it.
    if (tool == null) {
      state.emittedToolContentIndexes.remove(contentIndex);
      return const [];
    }
    state.emittedPartIds.add(tool.id);
    return [
      ..._announce(sessionId: sessionId, state: state),
      BridgeSseMessagePartUpdated(
        part: _toolPart(sessionId: sessionId, tool: tool),
      ),
    ];
  }

  List<BridgeSseEvent> _toolRunning({
    required String sessionId,
    required String? toolCallId,
    required String? toolName,
    required Map<String, Object?> result,
  }) {
    if (toolCallId == null) return const [];
    final state = _historyMapper.mapLiveToolResult(
      toolCallId: toolCallId,
      toolName: toolName,
      result: result,
      isError: false,
      status: PluginToolStatus.running,
      title: null,
    );
    if (state == null) return const [];
    final tool = _tools.running(
      sessionId: sessionId,
      toolId: toolCallId,
      name: toolName,
      state: state,
    );
    return tool == null
        ? const []
        : [
            BridgeSseMessagePartUpdated(
              part: _toolPart(sessionId: sessionId, tool: tool),
            ),
          ];
  }

  List<BridgeSseEvent> _toolEnd({
    required String sessionId,
    required String? toolCallId,
    required String? toolName,
    required Map<String, Object?> result,
    required bool isError,
  }) {
    if (toolCallId == null) return const [];
    final state = _historyMapper.mapLiveToolResult(
      toolCallId: toolCallId,
      toolName: toolName,
      result: result,
      isError: isError,
      status: isError ? PluginToolStatus.error : PluginToolStatus.completed,
      title: null,
    );
    if (state == null) return const [];
    final tool = _tools.complete(
      sessionId: sessionId,
      toolId: toolCallId,
      name: toolName,
      state: state,
    );
    return tool == null
        ? const []
        : [
            BridgeSseMessagePartUpdated(
              part: _toolPart(sessionId: sessionId, tool: tool),
            ),
          ];
  }

  PluginSessionStatus? _retryStatus({
    required int? attempt,
    required int? delayMs,
    required String? errorMessage,
    required DateTime now,
  }) {
    if (attempt == null || delayMs == null || attempt < 0 || delayMs < 0) return null;
    return PluginSessionStatus.retry(
      attempt: attempt,
      message: errorMessage ?? "Pi is retrying the provider request.",
      next: now.millisecondsSinceEpoch + delayMs,
    );
  }

  List<BridgeSseEvent> _turnStart({required String sessionId}) {
    _tools.beginTurn(sessionId: sessionId);
    return const [];
  }

  List<BridgeSseEvent> _status({required String sessionId, required PiEvent event, required DateTime now}) {
    final status = sessionStatusFor(event: event, now: now);
    if (status == null) return const [];
    return [BridgeSseSessionStatus(sessionID: sessionId, status: status)];
  }

  List<BridgeSseEvent> _compactionStart({
    required String sessionId,
    required PiCompactionStartEvent event,
    required DateTime now,
  }) {
    final state = _session(sessionId);
    // A retried attempt keeps the first start's ID and stamp, so its timer
    // does not restart.
    final compaction = state.compaction ??= (
      messageId: state.identities.reserveCompaction(),
      startedAtMs: now.millisecondsSinceEpoch,
    );
    final mapped = _historyMapper.mapRunningCompaction(
      sessionId: sessionId,
      messageId: compaction.messageId,
      startedAtMs: compaction.startedAtMs,
    );
    return [
      ..._status(sessionId: sessionId, event: event, now: now),
      BridgeSseMessageUpdated(info: mapped.info),
      for (final part in mapped.parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  List<BridgeSseEvent> _retryEnd({
    required String sessionId,
    required int? attempt,
    required String? finalError,
  }) {
    if (finalError != null) {
      Log.w(
        "[pi] provider retry failed",
        _PiRetryFailureDiagnostic(attempt: attempt, detail: finalError),
      );
    }
    return [BridgeSseSessionError(sessionID: sessionId)];
  }

  List<BridgeSseEvent> _compactionEnd({
    required String sessionId,
    required PiCompactionReason? reason,
    required bool aborted,
    required bool willRetry,
    required String? errorMessage,
    required String? summary,
  }) {
    if (errorMessage != null) {
      Log.w(
        "[pi] compaction failed",
        _PiCompactionFailureDiagnostic(reason: reason, detail: errorMessage),
      );
    }
    if (aborted || errorMessage != null) {
      if (willRetry) return const [];
      final failureNote = _abandonCompaction(
        sessionId: sessionId,
        map: ({required messageId, required startedAtMs}) => _historyMapper.mapFailedCompaction(
          sessionId: sessionId,
          messageId: messageId,
          startedAtMs: startedAtMs,
          reason: _compactionFailureReason(aborted: aborted, errorMessage: errorMessage),
        ),
      );
      // With no live row to carry the note (its start was missed), the
      // session error keeps the failure visible.
      return failureNote.isEmpty ? [BridgeSseSessionError(sessionID: sessionId)] : failureNote;
    }
    final state = _session(sessionId);
    final messageId = state.identities.commitCompaction();
    final startedAtMs = state.compaction?.startedAtMs;
    state.compaction = null;
    final mapped = _historyMapper.mapCompaction(
      sessionId: sessionId,
      messageId: messageId,
      startedAtMs: startedAtMs,
      summary: summary,
      reason: reason,
    );
    return [
      BridgeSseSessionCompacted(sessionID: sessionId),
      BridgeSseMessageUpdated(info: mapped.info),
      for (final part in mapped.parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  /// Moves the live compaction row off its reserved ID, replacing it with the
  /// row [map] builds under the abandoned ID and the same start stamp. The
  /// bridge appends that row, so it lands where the running row was.
  List<BridgeSseEvent> _abandonCompaction({
    required String sessionId,
    required PluginMessageWithParts Function({required String messageId, required int startedAtMs}) map,
  }) {
    final state = _sessions[sessionId];
    final compaction = state?.compaction;
    if (state == null || compaction == null) return const [];
    state.compaction = null;
    final mapped = map(
      messageId: state.identities.abandonCompaction(stamp: compaction.startedAtMs),
      startedAtMs: compaction.startedAtMs,
    );
    return [
      BridgeSseMessageRemoved(sessionID: sessionId, messageID: compaction.messageId, isUnreadNotice: false),
      BridgeSseMessageUpdated(info: mapped.info),
      for (final part in mapped.parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  List<BridgeSseEvent> _extensionError({
    required String? extensionPath,
    required String? operation,
    required String? error,
  }) {
    if (error != null) {
      Log.w(
        "[pi] extension handler failed",
        _PiExtensionFailureDiagnostic(
          extensionPath: extensionPath,
          operation: operation,
          detail: error,
        ),
      );
    }
    return const [];
  }

  List<BridgeSseEvent> _announce({required String sessionId, required _SessionState state}) {
    if (state.announced) return const [];
    final messageId = state.messageId;
    final message = state.message;
    if (messageId == null || message == null) return const [];
    state.announced = true;
    final mapped = _historyMapper.mapAssistantMessage(sessionId: sessionId, messageId: messageId, message: message);
    return [BridgeSseMessageUpdated(info: mapped.info)];
  }

  _SessionState _session(String sessionId) => _sessions.putIfAbsent(
    sessionId,
    () => _SessionState(identities: _identityTracker.forSession(sessionId: sessionId)),
  );

  PluginMessagePart _toolPart({required String sessionId, required PiTrackedTool tool}) => PluginMessagePart.fromTool(
    id: tool.id,
    sessionID: sessionId,
    messageID: tool.messageId,
    tool: tool.name,
    state: tool.state,
    sesoriTool: _historyMapper.sesoriToolForToolName(name: tool.name),
  );
}

final class const _PendingPrompt({
  required final String promptId,
  required final String? executionText,
  required final String? userVisibleText,
});

final class _SessionState({required final PiMessageIdentityBuilder identities}) {
  String? messageId;
  PiAssistantMessageDto? message;
  final List<_PendingPrompt> pendingPrompts = [];
  bool announced = false;
  final Set<({int contentIndex, PluginMessagePartType type})> startedParts = {};
  final Set<String> emittedPartIds = {};
  final Set<int> emittedToolContentIndexes = {};
  ({String messageId, int startedAtMs})? compaction;

  void clearMessage() {
    messageId = null;
    message = null;
    announced = false;
    startedParts.clear();
    emittedPartIds.clear();
    emittedToolContentIndexes.clear();
  }
}

PluginMessagePart _textPart({
  required String sessionId,
  required String messageId,
  required int contentIndex,
  required PluginMessagePartType type,
  required String text,
}) => switch (type) {
  PluginMessagePartType.text => PluginMessagePart.fromText(
    id: _blockId(messageId: messageId, contentIndex: contentIndex),
    sessionID: sessionId,
    messageID: messageId,
    text: text,
  ),
  PluginMessagePartType.reasoning => PluginMessagePart.fromThinking(
    id: _blockId(messageId: messageId, contentIndex: contentIndex),
    sessionID: sessionId,
    messageID: messageId,
    text: text,
  ),
  PluginMessagePartType.tool ||
  PluginMessagePartType.subtask ||
  PluginMessagePartType.stepStart ||
  PluginMessagePartType.stepFinish ||
  PluginMessagePartType.file ||
  PluginMessagePartType.snapshot ||
  PluginMessagePartType.patch ||
  PluginMessagePartType.agent ||
  PluginMessagePartType.retry ||
  PluginMessagePartType.compaction ||
  PluginMessagePartType.unknown => throw ArgumentError.value(type, "type"),
};

String _blockId({required String messageId, required int contentIndex}) => "$messageId-block-${contentIndex + 1}";

/// The reason Pi's compaction [errorMessage] names. Pi prefixes the cause with
/// how the compaction started, such as "Compaction failed: Already compacted".
PluginCompactionFailureReason? _compactionFailureReason({required bool aborted, required String? errorMessage}) {
  if (aborted) return PluginCompactionFailureReason.cancelled;
  if (errorMessage == null) return null;
  if (errorMessage.endsWith(": Already compacted")) return PluginCompactionFailureReason.alreadyCompacted;
  if (errorMessage.endsWith(": Nothing to compact (session too small)")) {
    return PluginCompactionFailureReason.nothingToCompact;
  }
  return null;
}

final class const _PiCompactionFailureDiagnostic({
  required final Object? reason,
  required final String detail,
}) implements Exception {
  @override
  String toString() => "Pi compaction failed (reason: $reason): $detail";
}

final class const _PiRetryFailureDiagnostic({
  required final int? attempt,
  required final String detail,
}) implements Exception {
  @override
  String toString() => "Pi provider retry failed (attempt: $attempt): $detail";
}

final class const _PiExtensionFailureDiagnostic({
  required final String? extensionPath,
  required final String? operation,
  required final String detail,
}) implements Exception {
  @override
  String toString() => "Pi extension handler failed (path: $extensionPath, event: $operation): $detail";
}
