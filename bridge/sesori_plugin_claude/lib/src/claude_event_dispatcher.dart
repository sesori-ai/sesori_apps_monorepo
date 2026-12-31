import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/claude_stream_client.dart";
import "api/models/claude_stream_message.dart";
import "models/claude_agent_selection.dart";
import "models/claude_compact_metadata.dart";
import "models/claude_message_origin_kind.dart";
import "models/claude_project_credential_exception.dart";
import "models/claude_task_notification.dart";
import "models/claude_task_type.dart";
import "models/claude_tool_use_result.dart";
import "repositories/claude_backend_catalog_repository.dart";
import "repositories/claude_session_process_repository.dart";
import "repositories/mappers/claude_api_error_mapper.dart";
import "repositories/mappers/claude_content_mapper.dart";
import "repositories/trackers/claude_tool_tracker.dart";

/// Dispatches Claude stream-json frames as bridge-neutral live events.
final class ClaudeEventDispatcher({
  required final ClaudeContentMapper _content,
  required final ClaudeToolTracker _tools,

  /// Translates an API model name into the catalog's picker id; null keeps the
  /// name as reported.
  required final String? Function({required String apiModel}) _catalogModelId,
}) {
  final Map<String, String> _messageIds = {};
  final Map<String, String> _announcedMessageIds = {};

  /// The model the stream last reported per session, an API name such as
  /// `claude-opus-5`. Used only when the turn declared no selection.
  final Map<String, String> _models = {};

  /// What the turn was dispatched with, per session: the picker id and effort
  /// the user chose, when known.
  final Map<String, ({String? model, String? variant})> _turnSelections = {};
  final Map<String, Set<int>> _streamedBlocks = {};
  final Map<String, Map<int, PluginMessagePart>> _completedStreamedParts = {};
  final Map<String, Set<String>> _streamedMessageIds = {};

  /// The text or thinking block each session is streaming right now.
  final Map<String, ({String messageId, int index, PluginMessagePartType type, StringBuffer text})> _openTexts = {};
  final Set<String> _mappedApiErrorSessions = {};

  /// The sessions whose chat ends with a row that Claude Code didn't start.
  /// The bridge tries what waits for Sesori again by itself, and each try
  /// would add the same row.
  final Set<String> _startFailureSessions = {};

  /// The compaction each session is running, or has just finished, this turn.
  final Map<String, _ClaudeCompaction> _compactions = {};

  /// Content blocks already carried by `assistant` frames, per message id.
  ///
  /// Claude Code emits one `assistant` frame per content block under the same
  /// `message.id`, so every frame's own content restarts at offset 0. Blocks
  /// are numbered across the whole message instead, matching the stream's
  /// block index and the transcript history; otherwise a block streamed at
  /// index >= 1 is finalized under a second part id and renders twice.
  final Map<String, int> _assistantBlockCounts = {};

  /// The root directory each session runs in, recorded at [beginTurn] so a
  /// child session can be constructed without asking the plugin.
  final Map<String, String> _directories = {};

  /// Child sessions announced with `session.created`, and the subset still
  /// running, per root. Presentation state over the tracker's task map.
  final Map<String, Set<String>> _announcedChildren = {};
  final Map<String, Set<String>> _busyChildren = {};

  /// Child session → root session. Nested sub-agents are flattened under the
  /// root, so this is one level deep by construction.
  final Map<String, String> _roots = {};

  String _rootOf(String sessionId) => _roots[sessionId] ?? sessionId;

  /// [model] and [variant] are the picker id and effort the turn runs with,
  /// null when the CLI decides; messages are stamped with them so the client
  /// matches the catalog instead of a raw API name.
  void beginTurn({
    required String sessionId,
    required String directory,
    required String? model,
    required String? variant,
  }) {
    _directories[sessionId] = directory;
    _turnSelections[sessionId] = (model: model, variant: variant);
    _startFailureSessions.remove(sessionId);
    _resetTurn(sessionId: sessionId);
  }

  /// The turn's model also goes through the resolver: a resumed session with
  /// no Sesori selection records the API name the CLI reported as its applied
  /// model, and a picker id never matches a `resolvedModel`, so the lookup is
  /// a no-op for one and the fix for the other.
  String? _modelId({required String sessionId}) {
    final model = _turnSelections[sessionId]?.model ?? _models[sessionId];
    if (model == null) return null;
    return _catalogModelId(apiModel: model) ?? model;
  }

  String? _variant({required String sessionId}) => _turnSelections[sessionId]?.variant;

  /// Clears completed-turn stream state.
  void completeTurn({required String sessionId}) => _resetTurn(sessionId: sessionId);

  void _resetTurn({required String sessionId}) {
    _messageIds.remove(sessionId);
    _announcedMessageIds.remove(sessionId);
    _mappedApiErrorSessions.remove(sessionId);
    _compactions.remove(sessionId);
    _clearStreamedMessages(sessionId: sessionId);
    _tools.beginTurn(sessionId: sessionId);
  }

  void forgetSession({required String sessionId}) {
    for (final childId in _announcedChildren.remove(sessionId) ?? const <String>{}) {
      _forgetRendered(sessionId: childId);
      _roots.remove(childId);
    }
    _forgetRendered(sessionId: sessionId);
    _directories.remove(sessionId);
    _busyChildren.remove(sessionId);
    // A deleted child must also leave its root's membership sets, or it keeps
    // reporting a status and blocks a later re-announcement.
    if (_roots.remove(sessionId) case final root?) {
      _announcedChildren[root]?.remove(sessionId);
      _busyChildren[root]?.remove(sessionId);
    }
  }

  void _forgetRendered({required String sessionId}) {
    _messageIds.remove(sessionId);
    _announcedMessageIds.remove(sessionId);
    _mappedApiErrorSessions.remove(sessionId);
    _startFailureSessions.remove(sessionId);
    _models.remove(sessionId);
    _turnSelections.remove(sessionId);
    _compactions.remove(sessionId);
    _clearStreamedMessages(sessionId: sessionId);
    _tools.forgetSession(sessionId: sessionId);
  }

  /// Cancels every running sub-agent task of root [sessionId] and its children
  /// — their process is gone — and returns the subtask part updates and child
  /// idle statuses that make that visible.
  List<BridgeSseEvent> cancelTasks({required String sessionId}) => [
    for (final owner in {sessionId, ...?_announcedChildren[sessionId]})
      for (final task in _tools.cancelAll(sessionId: owner)) ..._partEvents(tool: task),
    for (final task in _tools.cancelResumedTasks(sessionId: sessionId))
      ..._resumedTaskEvents(task: task, running: false),
  ];

  /// Statuses of the child sessions this dispatcher announced, for every root.
  Map<String, PluginSessionStatus> childSessionStatuses() => {
    for (final entry in _announcedChildren.entries)
      for (final childId in entry.value)
        childId: _busyChildren[entry.key]?.contains(childId) ?? false
            ? const PluginSessionStatus.busy()
            : const PluginSessionStatus.idle(),
  };

  /// The child sessions of [sessionId] still running.
  List<String> busyChildSessionIds({required String sessionId}) => [...?_busyChildren[sessionId]];

  /// Tool-use ids of the tasks still running inside the session's resident
  /// process; a replayed task outside this set is dead.
  Set<String> residentTaskToolUseIds({required String sessionId}) => _tools.runningTaskToolUseIds(sessionId: sessionId);

  /// Whether [toolUseId] launched a task this process tracks, whose tile
  /// absorbs a `<task-notification>` envelope naming it.
  bool isKnownTask({required String toolUseId}) => _tools.isKnownTask(toolUseId: toolUseId);

  void _clearStreamedMessages({required String sessionId}) {
    _openTexts.remove(sessionId);
    final messageIds = _streamedMessageIds.remove(sessionId);
    if (messageIds == null) return;
    for (final messageId in messageIds) {
      _streamedBlocks.remove(messageId);
      _completedStreamedParts.remove(messageId);
      _assistantBlockCounts.remove(messageId);
    }
  }

  PluginSessionStatus? retryStatus({
    required ClaudeApiRetryMessage message,
    required DateTime now,
  }) {
    final attempt = message.attempt;
    final delay = message.retryDelayMs;
    if (attempt == null || delay == null) return null;
    return PluginSessionStatus.retry(
      attempt: attempt,
      message: _retryMessage(message),
      next: now.millisecondsSinceEpoch + delay,
    );
  }

  List<BridgeSseEvent> map({required ClaudeStreamMessage message, required DateTime? now}) {
    if (message.sessionId case final sessionId? when sessionId.isNotEmpty) {
      // A forwarded sub-agent frame renders in that sub-agent's child session,
      // resolved from the launching task; before the task knows its sub-agent
      // id there is no session to render into, so the frame is dropped.
      if (message
          case ClaudeAssistantMessage(:final String parentToolUseId) ||
              ClaudeUserMessage(:final String parentToolUseId) ||
              ClaudeStreamEventMessage(:final String parentToolUseId)) {
        final childId = _tools.childSessionIdForToolUse(toolUseId: parentToolUseId);
        if (childId == null) return const [];
        _roots[childId] = _rootOf(sessionId);
        return switch (message) {
          ClaudeStreamEventMessage() => _mapStream(sessionId: childId, message: message),
          ClaudeAssistantMessage() => _mapAssistant(sessionId: childId, message: message),
          ClaudeUserMessage() => _mapUser(sessionId: childId, message: message, promptId: null),
          ClaudeApiRetryMessage() ||
          ClaudeResultMessage() ||
          ClaudeTaskStartedMessage() ||
          ClaudeTaskNotificationMessage() ||
          ClaudeStatusMessage() ||
          ClaudeCompactBoundaryMessage() ||
          ClaudeInitMessage() ||
          ClaudeControlRequestMessage() ||
          ClaudeControlCancelRequestMessage() ||
          ClaudeControlResponseMessage() ||
          ClaudeRateLimitEventMessage() ||
          ClaudeIgnoredMessage() ||
          ClaudeCommandStartedMessage() ||
          ClaudeUnknownMessage() => const [],
        };
      }
      return switch (message) {
        ClaudeStreamEventMessage() => _mapStream(sessionId: sessionId, message: message),
        ClaudeAssistantMessage() => _mapAssistant(sessionId: sessionId, message: message),
        ClaudeUserMessage() => _mapUser(sessionId: sessionId, message: message, promptId: null),
        ClaudeApiRetryMessage() => _mapRetry(sessionId: sessionId, message: message, now: now ?? DateTime.now()),
        ClaudeResultMessage() => _mapResult(sessionId: sessionId, message: message),
        ClaudeTaskStartedMessage() => _mapTaskStarted(sessionId: sessionId, message: message),
        ClaudeTaskNotificationMessage() => _mapTaskNotification(message: message),
        ClaudeStatusMessage() => _mapStatus(sessionId: sessionId, message: message, now: now ?? DateTime.now()),
        ClaudeCompactBoundaryMessage() => _mapCompactBoundary(sessionId: sessionId, message: message),
        ClaudeInitMessage() ||
        ClaudeControlRequestMessage() ||
        ClaudeControlCancelRequestMessage() ||
        ClaudeControlResponseMessage() ||
        ClaudeRateLimitEventMessage() ||
        ClaudeIgnoredMessage() ||
        ClaudeCommandStartedMessage() ||
        ClaudeUnknownMessage() => const [],
      };
    }
    return const [];
  }

  /// Maps one bridge-dispatched stdin replay with its authoritative prompt id.
  List<BridgeSseEvent> mapPromptReplay({
    required ClaudeUserMessage message,
    required String promptId,
  }) {
    final sessionId = message.sessionId;
    if (sessionId == null || sessionId.isEmpty || message.parentToolUseId != null) return const [];
    return _mapUser(sessionId: sessionId, message: message, promptId: promptId);
  }

  List<BridgeSseEvent> _mapStream({
    required String sessionId,
    required ClaudeStreamEventMessage message,
  }) => switch (message.eventType) {
    ClaudeStreamEventType.messageStart => _messageStart(sessionId: sessionId, message: message),
    ClaudeStreamEventType.contentBlockStart => _contentStart(sessionId: sessionId, message: message),
    ClaudeStreamEventType.contentBlockDelta => _contentDelta(sessionId: sessionId, message: message),
    ClaudeStreamEventType.contentBlockStop => _contentStop(sessionId: sessionId, message: message),
    ClaudeStreamEventType.other => const [],
  };

  List<BridgeSseEvent> _messageStart({
    required String sessionId,
    required ClaudeStreamEventMessage message,
  }) {
    final rawMessage = _mapOrNull(message.event["message"]);
    final messageId = _nonEmptyString(rawMessage?["id"]);
    if (messageId == null) return const [];
    final model = _realModel(model: _nonEmptyString(rawMessage?["model"]));
    _messageIds[sessionId] = messageId;
    _streamedMessageIds.putIfAbsent(sessionId, () => <String>{}).add(messageId);
    if (model != null) _models[sessionId] = model;
    return const [];
  }

  List<BridgeSseEvent> _contentStart({
    required String sessionId,
    required ClaudeStreamEventMessage message,
  }) {
    final messageId = _messageIds[sessionId];
    final index = message.blockIndex;
    if (messageId == null || index == null) return const [];
    final blocks = _content.map(content: message.contentBlock);
    if (blocks.length != 1) return const [];
    final block = blocks.single;
    _streamedBlocks.putIfAbsent(messageId, () => <int>{}).add(index);
    final openTextType = switch (block) {
      ClaudeMappedTextContentBlock() => PluginMessagePartType.text,
      ClaudeMappedThinkingContentBlock() => PluginMessagePartType.reasoning,
      ClaudeMappedToolUseContentBlock() ||
      ClaudeMappedToolResultContentBlock() ||
      ClaudeMappedTaskNotificationContentBlock() ||
      ClaudeMappedImageContentBlock() ||
      ClaudeMappedUnsupportedContentBlock() ||
      ClaudeMappedUnknownContentBlock() => null,
    };
    if (openTextType != null) {
      _openTexts[sessionId] = (messageId: messageId, index: index, type: openTextType, text: StringBuffer());
    }
    final part = switch (block) {
      ClaudeMappedTextContentBlock() => _textPart(
        sessionId: sessionId,
        messageId: messageId,
        index: index,
        type: PluginMessagePartType.text,
        text: "",
      ),
      ClaudeMappedThinkingContentBlock() => _textPart(
        sessionId: sessionId,
        messageId: messageId,
        index: index,
        type: PluginMessagePartType.reasoning,
        text: "",
      ),
      ClaudeMappedToolUseContentBlock(:final id, :final name, :final input) =>
        _tools
            .start(
              sessionId: sessionId,
              messageId: messageId,
              blockIndex: index,
              toolId: id,
              name: name,
              input: input,
            )
            .toPart(),
      ClaudeMappedToolResultContentBlock() ||
      ClaudeMappedTaskNotificationContentBlock() ||
      ClaudeMappedImageContentBlock() ||
      ClaudeMappedUnsupportedContentBlock() ||
      ClaudeMappedUnknownContentBlock() => null,
    };
    return part == null
        ? const []
        : [
            ..._announceAssistant(sessionId: sessionId, messageId: messageId),
            BridgeSseMessagePartUpdated(part: part),
          ];
  }

  List<BridgeSseEvent> _contentDelta({
    required String sessionId,
    required ClaudeStreamEventMessage message,
  }) {
    final messageId = _messageIds[sessionId];
    final index = message.blockIndex;
    if (messageId == null || index == null) return const [];
    switch (message.deltaType) {
      case ClaudeStreamDeltaType.text:
      case ClaudeStreamDeltaType.thinking:
        final delta = _nonEmptyString(
          message.delta[message.deltaType == ClaudeStreamDeltaType.text ? "text" : "thinking"],
        );
        if (delta == null) return const [];
        _openTexts[sessionId]?.text.write(delta);
        return [
          BridgeSseMessagePartDelta(
            sessionID: sessionId,
            messageID: messageId,
            partID: "$messageId-block-$index",
            field: "text",
            delta: delta,
          ),
        ];
      case ClaudeStreamDeltaType.inputJson:
        final partialJson = message.delta["partial_json"];
        if (partialJson is! String) return const [];
        return _partEvents(
          tool: _tools.appendInput(
            sessionId: sessionId,
            messageId: messageId,
            blockIndex: index,
            partialJson: partialJson,
          ),
        );
      case ClaudeStreamDeltaType.other:
        return const [];
    }
  }

  List<BridgeSseEvent> _contentStop({
    required String sessionId,
    required ClaudeStreamEventMessage message,
  }) {
    final messageId = _messageIds[sessionId];
    final index = message.blockIndex;
    if (messageId == null || index == null) return const [];
    _streamedBlocks[messageId]?.remove(index);
    _openTexts.remove(sessionId);
    final tool = _tools.stopInput(sessionId: sessionId, messageId: messageId, blockIndex: index);
    final completed = _completedStreamedParts[messageId]?.remove(index);
    return [
      ..._partEvents(tool: tool),
      if (tool == null && completed != null) BridgeSseMessagePartUpdated(part: completed),
    ];
  }

  /// Maps the frame that closes a reply a Stop cut off. Its block never gets a
  /// `content_block_stop`, so the text is sent here. Any other assistant frame
  /// of an interrupted turn, such as the CLI's filler reply, maps to nothing.
  List<BridgeSseEvent> mapStoppedReply({required String sessionId, required ClaudeAssistantMessage message}) {
    final openBlocks = _streamedBlocks[message.messageId];
    if (openBlocks == null || openBlocks.isEmpty) return const [];
    openBlocks.clear();
    return _mapAssistant(sessionId: sessionId, message: message);
  }

  /// The text [sessionId] had streamed of a reply its process ended in the
  /// middle of. Claude Code records none of it then, so this is its only copy.
  /// The message goes with it, as at a normal end: a chat opened mid-reply was
  /// imported after the message's last update, so with the part alone the next
  /// import would take the reply for a removed one.
  List<BridgeSseEvent> takeCutOffReply({required String sessionId}) {
    final open = _openTexts.remove(sessionId);
    if (open == null || open.text.isEmpty) return const [];
    return [
      BridgeSseMessageUpdated(
        info: _assistantMessage(sessionId: sessionId, messageId: open.messageId, time: null),
      ),
      BridgeSseMessagePartUpdated(
        part: _textPart(
          sessionId: sessionId,
          messageId: open.messageId,
          index: open.index,
          type: open.type,
          text: open.text.toString(),
        ),
      ),
    ];
  }

  List<BridgeSseEvent> _mapAssistant({
    required String sessionId,
    required ClaudeAssistantMessage message,
  }) {
    final messageId = _nonEmptyString(message.messageId);
    if (messageId == null) return const [];
    // A failed compaction echoes its error as a synthetic reply, which the
    // failed row already shows.
    if (_compactions[sessionId] is _FailedCompaction && _realModel(model: message.model) == null) return const [];
    _messageIds[sessionId] = messageId;
    _streamedMessageIds.putIfAbsent(sessionId, () => <String>{}).add(messageId);
    if (_realModel(model: message.model) case final model?) _models[sessionId] = model;
    final mapped = _content.map(content: message.message["content"]);
    if (message.error != ClaudeAssistantError.none) {
      _mappedApiErrorSessions.add(sessionId);
      final error = mapClaudeApiError(blocks: mapped, status: message.apiErrorStatus);
      return [
        BridgeSseMessageUpdated(
          info: PluginMessage.error(
            id: messageId,
            sessionID: sessionId,
            agent: ClaudeAgentSelection.messageAgent,
            modelID: _modelId(sessionId: sessionId),
            providerID: ClaudeBackendCatalogRepository.providerId,
            variant: _variant(sessionId: sessionId),
            kind: PluginErrorKind.failure,
            errorName: error.name,
            errorMessage: error.message,
            time: _messageTime(message.timestamp),
          ),
        ),
      ];
    }
    // Counted before any filtering so a skipped block still occupies its
    // ordinal, exactly as it does in the stream and the transcript.
    final firstBlockIndex = _assistantBlockCounts[messageId] ?? 0;
    _assistantBlockCounts[messageId] = firstBlockIndex + mapped.length;
    if (_content.containsInternalCommandOutput(blocks: mapped)) return const [];
    final parts = [
      for (var offset = 0; offset < mapped.length; offset++)
        _content.mapPart(
          block: mapped[offset],
          index: firstBlockIndex + offset,
          sessionId: sessionId,
          messageId: messageId,
        ),
    ];
    if (!parts.any((part) => part.type.isVisible)) return const [];
    _announcedMessageIds[sessionId] = messageId;
    final events = <BridgeSseEvent>[
      BridgeSseMessageUpdated(
        info: _assistantMessage(
          sessionId: sessionId,
          messageId: messageId,
          time: _messageTime(message.timestamp),
        ),
      ),
    ];
    for (var offset = 0; offset < mapped.length; offset++) {
      final index = firstBlockIndex + offset;
      final part = switch (mapped[offset]) {
        ClaudeMappedToolUseContentBlock(:final id, :final name, :final input) =>
          _tools
              .upsertCompleteBlock(
                sessionId: sessionId,
                messageId: messageId,
                blockIndex: index,
                toolId: id,
                name: name,
                input: input,
              )
              .toPart(),
        ClaudeMappedTextContentBlock() ||
        ClaudeMappedTaskNotificationContentBlock() ||
        ClaudeMappedThinkingContentBlock() ||
        ClaudeMappedToolResultContentBlock() ||
        ClaudeMappedImageContentBlock() ||
        ClaudeMappedUnsupportedContentBlock() ||
        ClaudeMappedUnknownContentBlock() => parts[offset],
      };
      if (part == null) continue;
      if (_streamedBlocks[messageId]?.contains(index) ?? false) {
        _completedStreamedParts.putIfAbsent(messageId, () => <int, PluginMessagePart>{})[index] = part;
      } else {
        events.add(BridgeSseMessagePartUpdated(part: part));
      }
    }
    return events;
  }

  /// A compaction starts with a `compacting` status, repeated while it runs,
  /// and ends with a status carrying its result.
  List<BridgeSseEvent> _mapStatus({
    required String sessionId,
    required ClaudeStatusMessage message,
    required DateTime now,
  }) {
    final compaction = _compactions[sessionId];
    if (message.isCompacting) {
      if (compaction != null) return const [];
      final messageId = _nonEmptyString(message.uuid);
      if (messageId == null) return const [];
      _compactions[sessionId] = _RunningCompaction(messageId: messageId);
      final running = _content.compactionRunningMessage(
        sessionId: sessionId,
        messageId: messageId,
        time: PluginMessageTime(created: now.millisecondsSinceEpoch, completed: null),
      );
      return [
        BridgeSseMessageUpdated(info: running.info),
        for (final part in running.parts) BridgeSseMessagePartUpdated(part: part),
      ];
    }
    if (compaction is! _RunningCompaction) return const [];
    switch (message.compactResult) {
      case ClaudeCompactResult.success:
        return [
          BridgeSseMessagePartUpdated(
            part: _content.compactionSucceededPart(sessionId: sessionId, messageId: compaction.messageId),
          ),
        ];
      case ClaudeCompactResult.failed:
        _compactions[sessionId] = const _FailedCompaction();
        Log.w("[claude] compaction failed: ${message.compactError}");
        return [
          BridgeSseMessagePartUpdated(
            part: _content.compactionFailedPart(
              sessionId: sessionId,
              messageId: compaction.messageId,
              error: message.compactError,
            ),
          ),
        ];
      case null:
        return const [];
    }
  }

  List<BridgeSseEvent> _mapCompactBoundary({
    required String sessionId,
    required ClaudeCompactBoundaryMessage message,
  }) {
    switch (_compactions[sessionId]) {
      case _RunningCompaction(:final messageId):
        _compactions[sessionId] = _CompactedCompaction(messageId: messageId, metadata: message.metadata);
      // An older CLI that reports no status frames.
      case null:
        _compactions[sessionId] = _UnstartedCompaction(metadata: message.metadata);
      case _FailedCompaction() || _CompactedCompaction() || _UnstartedCompaction():
        break;
    }
    return const [];
  }

  List<BridgeSseEvent> _mapUser({
    required String sessionId,
    required ClaudeUserMessage message,
    required String? promptId,
  }) {
    // The frame right after a compact boundary is the summary. A live row
    // keeps the id minted at its start; history keys it by the summary
    // record's id, so a re-import re-keys it once (the step-5 probe found no
    // start-time id in the transcript). A row with no seen start takes the
    // summary frame's uuid, the transcript record's id.
    if (message.originKind != ClaudeMessageOriginKind.peer) {
      final summary = switch (_compactions[sessionId]) {
        _CompactedCompaction(:final messageId, :final metadata) => (messageId: messageId, metadata: metadata),
        _UnstartedCompaction(:final metadata) => (messageId: _nonEmptyString(message.uuid), metadata: metadata),
        _RunningCompaction() || _FailedCompaction() || null => null,
      };
      if (summary != null) {
        _compactions.remove(sessionId);
        if (summary case (messageId: final messageId?, :final metadata) when message.isHarnessGenerated) {
          final compaction = _content.compactionMessage(
            sessionId: sessionId,
            messageId: messageId,
            time: _messageTime(message.timestamp),
            content: message.message["content"],
            metadata: metadata,
          );
          return [
            BridgeSseMessageUpdated(info: compaction.info),
            for (final part in compaction.parts) BridgeSseMessagePartUpdated(part: part),
          ];
        }
      }
    }
    final mapped = _content.map(content: message.message["content"]);
    if (_content.containsInternalCommandOutput(blocks: mapped)) return const [];
    final results = mapped.whereType<ClaudeMappedToolResultContentBlock>().toList();
    if (results.isNotEmpty) {
      // The frame-level typed result belongs to the frame's one tool result;
      // a frame carrying several cannot attribute it.
      final typedResult = results.length == 1 ? message.toolUseResult : const ClaudeToolUseResultAbsent();
      final events = <BridgeSseEvent>[];
      for (final result in results) {
        final tool = _tools.complete(
          sessionId: sessionId,
          toolId: result.toolUseId,
          output: result.output,
          isError: result.isError,
          attachments: result.attachments,
          result: typedResult,
        );
        if (tool == null) continue;
        events.addAll(_partEvents(tool: tool));
        if (tool.todoRefreshRequired) events.add(BridgeSseTodoUpdated(sessionID: sessionId));
      }
      return events;
    }
    final messageId = _nonEmptyString(message.uuid);
    if (_content.isTaskNotification(blocks: mapped, originKind: message.originKind)) {
      final notifications = [
        for (final block in mapped)
          if (block is ClaudeMappedTaskNotificationContentBlock) block.notification,
      ];
      final events = <BridgeSseEvent>[];
      final unclaimed = <ClaudeTaskNotification>[];
      for (final notification in notifications) {
        // A known task absorbs its envelope into its tile, hiding the text.
        final tool = _tools.envelopeNotified(notification: notification);
        if (tool == null) {
          unclaimed.add(notification);
        } else {
          events.addAll(_partEvents(tool: tool));
        }
      }
      if ((notifications.isNotEmpty && unclaimed.isEmpty) || messageId == null) return events;
      final automation = _content.taskNotificationMessage(
        sessionId: sessionId,
        messageId: messageId,
        time: _messageTime(message.timestamp),
        content: message.message["content"],
        notifications: unclaimed,
      );
      if (automation == null) return events;
      return [
        ...events,
        BridgeSseMessageUpdated(info: automation.info),
        for (final part in automation.parts) BridgeSseMessagePartUpdated(part: part),
      ];
    }

    if (messageId == null) return const [];
    // Whatever the compaction, tool-result and task-notification branches above
    // did not claim is an ordinary user message — so this is where a frame the
    // CLI wrote itself, such as an injected skill body, stops.
    if (_content.hidesHarnessGeneratedUserTurn(
      isHarnessGenerated: message.isHarnessGenerated,
      originKind: message.originKind,
    )) {
      return const [];
    }
    final stopped = _content.userInterruptMessage(
      sessionId: sessionId,
      messageId: messageId,
      modelId: _modelId(sessionId: sessionId),
      time: _messageTime(message.timestamp),
      blocks: mapped,
    );
    if (stopped != null) return [BridgeSseMessageUpdated(info: stopped.info)];
    final user = _content.userMessage(
      content: message.message["content"],
      sessionId: sessionId,
      messageId: messageId,
      time: _messageTime(message.timestamp),
      originKind: message.originKind,
      promptId: promptId,
    );
    if (user == null) return const [];
    return [
      BridgeSseMessageUpdated(info: user.info),
      for (final part in user.parts) BridgeSseMessagePartUpdated(part: part),
    ];
  }

  List<BridgeSseEvent> _mapTaskStarted({
    required String sessionId,
    required ClaudeTaskStartedMessage message,
  }) {
    final toolUseId = message.toolUseId;
    final taskId = message.taskId;
    if (toolUseId == null || taskId == null) return const [];
    if (_tools.taskStarted(toolUseId: toolUseId, taskId: taskId) case final task?) return _partEvents(tool: task);
    // A sub-agent this process never launched: the main agent resumed one
    // whose process exited. Its old tile keeps its outcome; the child runs.
    if (message.taskType != ClaudeTaskType.subAgent) return const [];
    return _resumedTaskEvents(
      task: _tools.resumedTaskStarted(sessionId: sessionId, taskId: taskId, title: message.description),
      running: true,
    );
  }

  List<BridgeSseEvent> _mapTaskNotification({
    required ClaudeTaskNotificationMessage message,
  }) {
    final toolUseId = message.toolUseId;
    final taskId = message.taskId;
    if (toolUseId == null || taskId == null) return const [];
    final task = _tools.taskNotified(
      toolUseId: toolUseId,
      taskId: taskId,
      status: message.status,
      summary: message.summary,
      result: null,
    );
    if (task != null) return _partEvents(tool: task);
    return switch (_tools.resumedTaskEnded(taskId: taskId)) {
      final resumed? => _resumedTaskEvents(task: resumed, running: false),
      null => const [],
    };
  }

  List<BridgeSseEvent> _mapRetry({
    required String sessionId,
    required ClaudeApiRetryMessage message,
    required DateTime now,
  }) => switch (retryStatus(message: message, now: now)) {
    final status? => [BridgeSseSessionStatus(sessionID: sessionId, status: status)],
    null => const [],
  };

  /// The failed row for a turn cut short because its added account was removed.
  BridgeSseEvent accountRemoved({required String sessionId, required String messageId}) => _accountFailure(
    sessionId: sessionId,
    messageId: messageId,
    errorName: "AccountRemoved",
    errorMessage: accountRemovedMessage,
  );

  /// The failed row for a turn that ended on [cause] with no result of its
  /// own, such as a CLI that never started: without it the chat shows nothing.
  /// None when the turn's API error already showed as its row, or when a turn
  /// the bridge sent ([isSynthetic]) repeats the start failure shown last.
  List<BridgeSseEvent> turnFailed({
    required String sessionId,
    required String messageId,
    required Object cause,
    required bool isSynthetic,
  }) {
    if (_mappedApiErrorSessions.remove(sessionId)) return const [];
    if (cause is! ClaudeStartFailedException) {
      _startFailureSessions.remove(sessionId);
    } else if (!_startFailureSessions.add(sessionId) && isSynthetic) {
      return const [];
    }
    final (errorName, errorMessage) = switch (cause) {
      ClaudeProjectCredentialException() => ("ProjectCredentialOverridesAccount", projectCredentialMessage),
      PluginAuthenticationRequiredException(:final actionHint?) => ("AuthenticationRequired", actionHint),
      PluginWorkingDirectoryMissingException(:final message?) => ("WorkingDirectoryMissing", message),
      ClaudeStartFailedException(:final innerError) => (_turnFailedName, startFailedMessage(cause: innerError)),
      // The control channel's text names the bridge's plumbing, not the turn's error.
      PluginAuthenticationRequiredException() ||
      PluginWorkingDirectoryMissingException() ||
      ClaudeControlException() ||
      ClaudeUnknownOptionException() ||
      TimeoutException() ||
      ClaudeTurnExited() => (_turnFailedName, turnFailedMessage),
      _ => _unknownTurnFailure(cause: cause),
    };
    return [
      _accountFailure(
        sessionId: sessionId,
        messageId: messageId,
        errorName: errorName,
        errorMessage: errorMessage,
      ),
    ];
  }

  (String, String) _unknownTurnFailure({required Object cause}) {
    Log.e("[claude] turn failed with an unknown error", cause);
    return (_turnFailedName, turnFailedMessage);
  }

  static const String _turnFailedName = "claude_error";
  static const String turnFailedMessage = "Claude Code could not complete the request.";

  /// Only reasons Sesori words itself: what the CLI or the system printed can
  /// hold a token or the environment, so it stays in the log.
  static String startFailedMessage({required Object cause}) {
    final reason = switch (cause) {
      ClaudeUnknownOptionException(:final option) => "This version doesn't know $option.",
      TimeoutException() => "It didn't answer in time.",
      _ => "The bridge log there has the details.",
    };
    return "Claude Code didn't start on this computer. $reason";
  }

  static const String projectCredentialMessage =
      "This project sets its own Claude key, so the selected account wouldn't be used. Switch to the computer's "
      "login or remove the key from the project's Claude settings.";

  BridgeSseEvent _accountFailure({
    required String sessionId,
    required String messageId,
    required String errorName,
    required String errorMessage,
  }) => BridgeSseMessageUpdated(
    info: PluginMessage.error(
      id: messageId,
      sessionID: sessionId,
      agent: ClaudeAgentSelection.messageAgent,
      modelID: _modelId(sessionId: sessionId),
      providerID: ClaudeBackendCatalogRepository.providerId,
      variant: _variant(sessionId: sessionId),
      kind: PluginErrorKind.failure,
      errorName: errorName,
      errorMessage: errorMessage,
      time: null,
    ),
  );

  static const String accountRemovedMessage =
      "This turn was stopped because its Claude Code account was removed from Sesori.";

  List<BridgeSseEvent> _mapResult({
    required String sessionId,
    required ClaudeResultMessage message,
  }) {
    // A refused tool already shows as a failed step, and the model saw that
    // failure, so a successful turn with permission denials is not an error.
    if (!message.isError && message.subtype == ClaudeResultSubtype.success) return const [];
    final mappedApiError = _mappedApiErrorSessions.remove(sessionId);
    if (mappedApiError && message.isError) return const [];
    final messageId = _nonEmptyString(message.uuid);
    if (messageId == null) return const [];
    final error = _resultError(message);
    return [
      BridgeSseMessageUpdated(
        info: PluginMessage.error(
          id: messageId,
          sessionID: sessionId,
          agent: ClaudeAgentSelection.messageAgent,
          modelID: _modelId(sessionId: sessionId),
          providerID: ClaudeBackendCatalogRepository.providerId,
          variant: _variant(sessionId: sessionId),
          kind: PluginErrorKind.failure,
          errorName: error.name,
          errorMessage: error.message,
          time: null,
        ),
      ),
    ];
  }

  PluginMessage _assistantMessage({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
  }) => PluginMessage.assistant(
    id: messageId,
    sessionID: sessionId,
    agent: ClaudeAgentSelection.messageAgent,
    modelID: _modelId(sessionId: sessionId),
    providerID: ClaudeBackendCatalogRepository.providerId,
    variant: _variant(sessionId: sessionId),
    sender: PluginMessageSender.agent,
    time: time,
  );

  List<BridgeSseEvent> _announceAssistant({required String sessionId, required String messageId}) {
    if (_announcedMessageIds[sessionId] == messageId) return const [];
    _announcedMessageIds[sessionId] = messageId;
    return [
      BridgeSseMessageUpdated(
        info: _assistantMessage(sessionId: sessionId, messageId: messageId, time: null),
      ),
    ];
  }

  /// The part update for [tool], wrapped in the child-session lifecycle a task
  /// implies: `session.created` + busy the first time its sub-agent id is
  /// known, and idle once it is terminal. Order matters — the bridge binds the
  /// child on `created` before it translates the part's `childSessionID`.
  List<BridgeSseEvent> _partEvents({required ClaudeTrackedTool? tool}) {
    final part = tool?.toPart();
    if (tool case ClaudeTrackedTask(:final childSessionId?)) {
      return _childEvents(
        ownerSessionId: tool.sessionId,
        childId: childSessionId,
        title: switch (tool.input) {
          {"description": final String description} => description,
          _ => null,
        },
        running: !tool.state.status.isTerminal,
        part: part,
      );
    }
    return part == null ? const [] : [BridgeSseMessagePartUpdated(part: part)];
  }

  /// The child-session lifecycle of a resumed run, which has no part.
  List<BridgeSseEvent> _resumedTaskEvents({required ClaudeResumedTask task, required bool running}) => _childEvents(
    ownerSessionId: task.sessionId,
    childId: task.childSessionId,
    title: task.title,
    running: running,
    part: null,
  );

  List<BridgeSseEvent> _childEvents({
    required String ownerSessionId,
    required String childId,
    required String? title,
    required bool running,
    required PluginMessagePart? part,
  }) {
    // Children of children are flattened under the root: one directory, one
    // parent, one place to look for them.
    final root = _rootOf(ownerSessionId);
    final directory = _directories[root];
    if (directory == null) return part == null ? const [] : [BridgeSseMessagePartUpdated(part: part)];
    final announced = _announcedChildren.putIfAbsent(root, () => {});
    final busy = _busyChildren.putIfAbsent(root, () => {});
    final events = <BridgeSseEvent>[];
    if (announced.add(childId)) {
      _roots[childId] = root;
      events.add(
        BridgeSseSessionCreated(
          info: PluginSession(
            id: childId,
            projectID: directory,
            directory: directory,
            parentID: root,
            title: title,
            time: null,
          ).toJson(),
        ),
      );
      if (running) busy.add(childId);
      events.add(_childStatus(childId: childId, busy: running));
    } else if (running && busy.add(childId)) {
      // Claude can resume an already-announced agent after it stopped. Restore
      // the child to busy before publishing the reopened subtask part.
      events.add(_childStatus(childId: childId, busy: true));
    }
    if (part != null) events.add(BridgeSseMessagePartUpdated(part: part));
    if (!running && busy.remove(childId)) events.add(_childStatus(childId: childId, busy: false));
    return events;
  }
}

PluginMessagePart _textPart({
  required String sessionId,
  required String messageId,
  required int index,
  required PluginMessagePartType type,
  required String text,
}) => switch (type) {
  PluginMessagePartType.text => PluginMessagePart.fromText(
    id: "$messageId-block-$index",
    sessionID: sessionId,
    messageID: messageId,
    text: text,
  ),
  PluginMessagePartType.reasoning => PluginMessagePart.fromThinking(
    id: "$messageId-block-$index",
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

BridgeSseSessionStatus _childStatus({required String childId, required bool busy}) => BridgeSseSessionStatus(
  sessionID: childId,
  status: busy ? const PluginSessionStatus.busy() : const PluginSessionStatus.idle(),
);

Map<String, Object?>? _mapOrNull(Object? value) => value is Map ? value.cast<String, Object?>() : null;

String? _nonEmptyString(Object? value) => value is String && value.isNotEmpty ? value : null;

String? _realModel({required String? model}) {
  final normalized = _nonEmptyString(model);
  return normalized == "<synthetic>" ? null : normalized;
}

/// One session's compaction within a turn.
sealed class const _ClaudeCompaction();

/// Compacting, under the row minted from the first `compacting` status.
final class const _RunningCompaction({required final String messageId}) extends _ClaudeCompaction;

/// Compacted; the next user frame is the summary for the row [messageId].
final class const _CompactedCompaction({
  required final String messageId,
  required final ClaudeCompactMetadata? metadata,
}) extends _ClaudeCompaction;

/// Compacted with no `compacting` status seen; the next user frame is the
/// summary and keys its own row.
final class const _UnstartedCompaction({required final ClaudeCompactMetadata? metadata}) extends _ClaudeCompaction;

/// Failed; the row already shows the failure, so nothing else renders for it.
final class const _FailedCompaction() extends _ClaudeCompaction;

PluginMessageTime? _messageTime(DateTime? timestamp) =>
    timestamp == null ? null : PluginMessageTime(created: timestamp.millisecondsSinceEpoch, completed: null);

String _retryMessage(ClaudeApiRetryMessage message) => message.rawError ?? "Claude Code is retrying the request.";

({String name, String message}) _resultError(ClaudeResultMessage result) {
  final fallback = _resultErrorFallback(result);
  final rawError = result.errors.isNotEmpty ? result.errors.join("\n") : result.result;
  return rawError == null ? fallback : (name: fallback.name, message: rawError);
}

({String name, String message}) _resultErrorFallback(ClaudeResultMessage result) {
  if (result.apiErrorStatus == 401 || result.apiErrorStatus == 403) {
    return (name: claudeApiErrorName(status: result.apiErrorStatus), message: "Claude Code authentication failed.");
  }
  return switch (result.terminalReason) {
    ClaudeTerminalReason.budgetExhausted => (
      name: "budget_exhausted",
      message: "Claude Code reached the configured budget.",
    ),
    ClaudeTerminalReason.maxTurns => (
      name: "max_turns",
      message: "Claude Code reached the maximum number of turns.",
    ),
    ClaudeTerminalReason.structuredOutputRetryExhausted => (
      name: "structured_output_failed",
      message: "Claude Code could not produce valid structured output.",
    ),
    ClaudeTerminalReason.apiError => (
      name: claudeApiErrorName(status: result.apiErrorStatus),
      message: result.apiErrorStatus == null
          ? "Claude Code could not complete the API request."
          : "Claude Code could not complete the API request (HTTP ${result.apiErrorStatus}).",
    ),
    ClaudeTerminalReason.promptTooLong => (
      name: "prompt_too_long",
      message: "The prompt is too long for Claude Code.",
    ),
    ClaudeTerminalReason.blockingLimit ||
    ClaudeTerminalReason.rapidRefillBreaker ||
    ClaudeTerminalReason.imageError ||
    ClaudeTerminalReason.modelError ||
    ClaudeTerminalReason.malformedToolUseExhausted ||
    ClaudeTerminalReason.abortedStreaming ||
    ClaudeTerminalReason.abortedTools ||
    ClaudeTerminalReason.stopHookPrevented ||
    ClaudeTerminalReason.hookStopped ||
    ClaudeTerminalReason.toolDeferred ||
    ClaudeTerminalReason.backgroundRequested ||
    ClaudeTerminalReason.completed ||
    ClaudeTerminalReason.toolDeferredUnavailable ||
    ClaudeTerminalReason.turnSetupFailed ||
    ClaudeTerminalReason.unknown => (
      name: ClaudeEventDispatcher._turnFailedName,
      message: ClaudeEventDispatcher.turnFailedMessage,
    ),
  };
}
