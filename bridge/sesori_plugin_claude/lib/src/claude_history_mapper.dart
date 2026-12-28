import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "models/claude_agent_selection.dart";
import "models/claude_compact_metadata.dart";
import "models/claude_message_origin_kind.dart";
import "models/claude_task_notification.dart";
import "models/claude_tool_use_result.dart";
import "repositories/claude_backend_catalog_repository.dart";
import "repositories/mappers/claude_api_error_mapper.dart";
import "repositories/mappers/claude_content_mapper.dart";
import "repositories/models/claude_transcript_record.dart";
import "repositories/trackers/claude_tool_tracker.dart";

/// Maps Claude's persisted transcript into the same neutral message shapes used
/// by live stream events.
final class const ClaudeHistoryMapper({
  required final ClaudeContentMapper _content,
}) {
  static const String _modelCommand = "model";

  /// [residentTaskToolUseIds] names the sub-agent tasks the session's current
  /// resident process is still running. It reopens a task whose transcript has
  /// an earlier terminal notification when Claude resumed the same agent. Any
  /// other replayed task that never reached a terminal record is dead —
  /// sub-agents die with their process — and renders as cancelled.
  ///
  /// [agentId] selects child mode: a sub-agent transcript's records are
  /// sidechain records stamped with the **parent's** session id, so they are
  /// attributed by agent id instead of the root's session-id cross-check.
  ///
  /// [catalogModelId] translates a transcript's API model name into the
  /// catalog's picker id; null keeps names as recorded.
  ///
  /// [commands] is the plugin's command list, which gives a replayed slash
  /// command its kind; a command missing from it is named with an unknown kind.
  List<PluginMessageWithParts> map({
    required String sessionId,
    required String? agentId,
    required List<ClaudeTranscriptRecord> records,
    required Set<String> residentTaskToolUseIds,
    required String? Function({required String apiModel})? catalogModelId,
    required List<PluginCommand> commands,
  }) {
    String? modelId(String? model) => model == null ? null : catalogModelId?.call(apiModel: model) ?? model;
    bool skip(ClaudeTranscriptAttributedRecord record) => switch (agentId) {
      null => _isForeignToRoot(record: record, sessionId: sessionId),
      final agentId => record.agentId != agentId,
    };
    final entries = <_ClaudeHistoryEntry>[];
    final assistantsByMessageId = <String, _AssistantHistoryMessage>{};
    final assistantsByToolId = <String, _AssistantHistoryMessage>{};
    final apiErrorsByMessageId = <String, _ApiErrorHistoryMessage>{};
    String? lastRealModel;
    // The last compact boundary's details, for the summary record after it.
    ClaudeCompactMetadata? compactMetadata;
    // Where the last compaction row went, so the command that caused it can
    // go before it.
    int? compactionIndex;
    // Task lifecycle replays through the same tracker the live path uses, so
    // terminal precedence has exactly one implementation.
    final tasks = ClaudeToolTracker();

    for (final record in records) {
      switch (record) {
        case ClaudeTranscriptAssistantRecord():
          if (skip(record)) continue;
          final blocks = _content.map(content: record.content);
          if (_content.containsInternalCommandOutput(blocks: blocks) ||
              _content.isNoResponseFiller(model: record.model, blocks: blocks)) {
            continue;
          }
          if (record.model case final model? when model != "<synthetic>") lastRealModel = model;
          final assistant = assistantsByMessageId.putIfAbsent(record.id, () {
            final created = _AssistantHistoryMessage(
              id: record.id,
              timestamp: record.timestamp,
              model: record.model,
              variant: record.effort?.wireValue,
            );
            entries.add(created);
            return created;
          });
          assistant.content.add(record.content);
          assistant.model ??= record.model;
          assistant.variant ??= record.effort?.wireValue;
          for (var index = 0; index < blocks.length; index++) {
            if (blocks[index] case ClaudeMappedToolUseContentBlock(:final id, :final name, :final input)) {
              assistantsByToolId[id] = assistant;
              tasks.upsertCompleteBlock(
                sessionId: sessionId,
                messageId: record.id,
                blockIndex: index,
                toolId: id,
                name: name,
                input: input,
              );
            }
          }
        case ClaudeTranscriptApiErrorRecord():
          if (skip(record)) continue;
          final apiError = apiErrorsByMessageId.putIfAbsent(record.id, () {
            final created = _ApiErrorHistoryMessage(
              id: record.id,
              timestamp: record.timestamp,
              model: lastRealModel,
              apiErrorStatus: record.apiErrorStatus,
            );
            entries.add(created);
            return created;
          });
          apiError.content.add(record.content);
          apiError.apiErrorStatus ??= record.apiErrorStatus;
        case ClaudeTranscriptCompactBoundaryRecord():
          if (skip(record)) continue;
          compactMetadata = record.metadata;
        case ClaudeTranscriptUserRecord(isCompactSummary: true):
          if (skip(record)) continue;
          compactionIndex = entries.length;
          entries.add(
            _MappedHistoryMessage(
              message: _content.compactionMessage(
                sessionId: sessionId,
                messageId: record.id,
                time: _messageTime(record.timestamp),
                content: record.content,
                metadata: compactMetadata,
              ),
            ),
          );
          compactMetadata = null;
        case ClaudeTranscriptUserRecord():
          if (skip(record) ||
              _content.hidesHarnessGeneratedUserTurn(
                isHarnessGenerated: record.isMeta,
                originKind: record.originKind,
              ) ||
              record.isVisibleInTranscriptOnly) {
            continue;
          }
          final blocks = _content.map(content: record.content);
          if (_content.commandEnvelope(blocks: blocks) case final command?) {
            // The `set_model` request that applies the picked model makes the
            // CLI record a `/model` envelope nobody typed. A `/model` the host
            // sent carries turn attribution, and one typed in the terminal UI
            // comes from another entrypoint, so both stay.
            if (command.name == _modelCommand && record.isUnattributedSdkRecord) continue;
            final turn = _MappedHistoryMessage(
              message: _commandTurn(
                sessionId: sessionId,
                messageId: record.id,
                timestamp: record.timestamp,
                command: command,
                commands: commands,
              ),
            );
            // Claude records a command after the compaction it ran into
            // (`/compact`'s own, or an automatic one before its turn). Live,
            // its row shows at dispatch, above the compaction row, and keeps
            // that place here.
            if (compactionIndex case final index? when index == entries.length - 1) {
              entries.insert(index, turn);
            } else {
              entries.add(turn);
            }
            continue;
          }
          if (_content.containsInternalCommandOutput(blocks: blocks)) continue;
          final results = [
            for (final block in blocks)
              if (block is ClaudeMappedToolResultContentBlock) block,
          ];
          if (results.isNotEmpty) {
            final typedResult = results.length == 1 ? record.toolUseResult : const ClaudeToolUseResultAbsent();
            final toolResults = <ClaudeMappedToolResultContentBlock>[];
            for (final result in results) {
              if (!tasks.isKnownTask(toolUseId: result.toolUseId)) {
                toolResults.add(result);
                continue;
              }
              tasks.complete(
                sessionId: sessionId,
                toolId: result.toolUseId,
                output: result.output,
                isError: result.isError,
                attachments: result.attachments,
                result: typedResult,
              );
            }
            final targets = {
              for (final result in toolResults) ?assistantsByToolId[result.toolUseId],
            };
            if (targets.length == 1) targets.single.content.add(record.content);
            continue;
          }
          final stopped = _content.userInterruptMessage(
            sessionId: sessionId,
            messageId: record.id,
            modelId: modelId(lastRealModel),
            time: _messageTime(record.timestamp),
            blocks: blocks,
          );
          if (stopped != null) {
            entries.add(_MappedHistoryMessage(message: stopped));
            continue;
          }
          final message = _userTurn(
            sessionId: sessionId,
            messageId: record.id,
            timestamp: record.timestamp,
            content: record.content,
            blocks: blocks,
            originKind: record.originKind,
            claims: ({required notification}) => tasks.envelopeNotified(notification: notification) != null,
          );
          if (message != null) entries.add(_MappedHistoryMessage(message: message));
        case ClaudeTranscriptQueuedCommandRecord():
          if (skip(record) ||
              _content.hidesHarnessGeneratedUserTurn(
                isHarnessGenerated: record.isMeta,
                originKind: record.originKind,
              )) {
            continue;
          }
          final blocks = _content.map(content: record.prompt);
          if (_content.containsInternalCommandOutput(blocks: blocks)) continue;
          final message = _userTurn(
            sessionId: sessionId,
            messageId: record.id,
            timestamp: record.timestamp,
            content: record.prompt,
            blocks: blocks,
            originKind: record.originKind,
            claims: ({required notification}) => tasks.envelopeNotified(notification: notification) != null,
          );
          if (message != null) entries.add(_MappedHistoryMessage(message: message));
        case ClaudeTranscriptContextRecord() ||
            ClaudeTranscriptUnreplayableMessageRecord() ||
            ClaudeTranscriptTitleRecord() ||
            ClaudeTranscriptUnknownRecord():
          continue;
      }
    }

    for (final toolUseId in residentTaskToolUseIds) {
      tasks.markTaskRunning(toolUseId: toolUseId);
    }
    for (final toolUseId in tasks.runningTaskToolUseIds(sessionId: sessionId).difference(residentTaskToolUseIds)) {
      tasks.cancelTask(toolUseId: toolUseId);
    }

    final messages = <PluginMessageWithParts>[];
    for (final entry in entries) {
      switch (entry) {
        case _MappedHistoryMessage(:final message):
          messages.add(message);
        case _ApiErrorHistoryMessage():
          messages.add(_buildApiError(entry: entry, sessionId: sessionId, modelId: modelId));
        case _AssistantHistoryMessage():
          final message = _buildAssistant(entry: entry, sessionId: sessionId, tasks: tasks, modelId: modelId);
          if (message != null) messages.add(message);
      }
    }
    return messages;
  }

  /// A slash command's user turn, shaped as the live path's dispatch row: the
  /// `/name args` text, named by its invocation. The CLI records the envelope
  /// under the uuid the command was sent with, so it replays that live row.
  PluginMessageWithParts _commandTurn({
    required String sessionId,
    required String messageId,
    required DateTime? timestamp,
    required ClaudeCommandEnvelope command,
    required List<PluginCommand> commands,
  }) {
    final ClaudeCommandEnvelope(:name, :arguments) = command;
    return PluginMessageWithParts(
      info: PluginMessage.user(
        id: messageId,
        sessionID: sessionId,
        agent: null,
        time: _messageTime(timestamp),
        promptId: null,
        invocation: PluginCommandInvocation(
          name: name,
          source: commands.where((listed) => listed.name == name).firstOrNull?.source ?? PluginCommandSource.unknown,
          arguments: arguments,
        ),
      ),
      parts: [
        PluginMessagePart.text(
          id: "$messageId-text",
          sessionID: sessionId,
          messageID: messageId,
          text: arguments == null ? "/$name" : "/$name $arguments",
        ),
      ],
    );
  }

  /// The row [map] shows for [record] when it is the turn that delivered the
  /// outcome of task [taskId], launched or resumed by [toolUseId], to the
  /// model; null for any other record, or when history shows nothing for it.
  ///
  /// The live path builds its row from this record: a task that finishes
  /// while Claude is idle starts a turn of its own, and the stream carries
  /// only the typed `task_notification` frame, never that turn's user frame.
  /// [isKnownTask] stands in for the replay's task map: an envelope naming a
  /// launch it knows is absorbed into that launch's tile, as in [map].
  PluginMessageWithParts? recordedTaskNotificationTurn({
    required String sessionId,
    required ClaudeTranscriptRecord record,
    required String taskId,
    required String? toolUseId,
    required bool Function({required String toolUseId}) isKnownTask,
  }) {
    final ({String id, DateTime? timestamp, Object? content, bool isMeta, ClaudeMessageOriginKind originKind}) turn;
    switch (record) {
      case ClaudeTranscriptUserRecord(isCompactSummary: false, isVisibleInTranscriptOnly: false)
          when !_isForeignToRoot(record: record, sessionId: sessionId):
        turn = (
          id: record.id,
          timestamp: record.timestamp,
          content: record.content,
          isMeta: record.isMeta,
          originKind: record.originKind,
        );
      case ClaudeTranscriptQueuedCommandRecord() when !_isForeignToRoot(record: record, sessionId: sessionId):
        turn = (
          id: record.id,
          timestamp: record.timestamp,
          content: record.prompt,
          isMeta: record.isMeta,
          originKind: record.originKind,
        );
      case ClaudeTranscriptAttributedRecord() || ClaudeTranscriptTitleRecord() || ClaudeTranscriptUnknownRecord():
        return null;
    }
    if (_content.hidesHarnessGeneratedUserTurn(isHarnessGenerated: turn.isMeta, originKind: turn.originKind)) {
      return null;
    }
    final blocks = _content.map(content: turn.content);
    if (_content.containsInternalCommandOutput(blocks: blocks) ||
        !_content.isTaskNotification(blocks: blocks, originKind: turn.originKind)) {
      return null;
    }
    final namesTask = blocks.any(
      (block) =>
          block is ClaudeMappedTaskNotificationContentBlock &&
          block.notification.taskId == taskId &&
          block.notification.toolUseId == toolUseId,
    );
    if (!namesTask) return null;
    return _userTurn(
      sessionId: sessionId,
      messageId: turn.id,
      timestamp: turn.timestamp,
      content: turn.content,
      blocks: blocks,
      originKind: turn.originKind,
      claims: ({required notification}) => switch (notification.toolUseId) {
        final toolUseId? => isKnownTask(toolUseId: toolUseId),
        null => false,
      },
    );
  }

  /// Whether root [sessionId]'s history leaves [record] out: a sub-agent's
  /// sidechain record, or another session's.
  static bool _isForeignToRoot({required ClaudeTranscriptAttributedRecord record, required String sessionId}) =>
      (record.isSidechain ?? false) || (record.sessionId != null && record.sessionId != sessionId);

  /// A user-role turn, mapped as the live path maps its frame. Null when
  /// nothing is shown.
  ///
  /// [claims] says whether a known task absorbs a `<task-notification>`
  /// envelope into its tile.
  PluginMessageWithParts? _userTurn({
    required String sessionId,
    required String messageId,
    required DateTime? timestamp,
    required Object? content,
    required List<ClaudeMappedContentBlock> blocks,
    required ClaudeMessageOriginKind originKind,
    required bool Function({required ClaudeTaskNotification notification}) claims,
  }) {
    // The CLI's own delivery of a task outcome to the model, never a
    // user-authored message: a known task absorbs it, anything else
    // replays as the same Automation row the live path shows.
    if (_content.isTaskNotification(blocks: blocks, originKind: originKind)) {
      final notifications = [
        for (final block in blocks)
          if (block is ClaudeMappedTaskNotificationContentBlock) block.notification,
      ];
      final unclaimed = [
        for (final notification in notifications)
          if (!claims(notification: notification)) notification,
      ];
      if (notifications.isNotEmpty && unclaimed.isEmpty) return null;
      return _content.taskNotificationMessage(
        sessionId: sessionId,
        messageId: messageId,
        time: _messageTime(timestamp),
        content: content,
        notifications: unclaimed,
      );
    }
    return _content.userMessage(
      content: content,
      sessionId: sessionId,
      messageId: messageId,
      time: _messageTime(timestamp),
      originKind: originKind,
      promptId: null,
    );
  }

  PluginMessageWithParts _buildApiError({
    required _ApiErrorHistoryMessage entry,
    required String sessionId,
    required String? Function(String? model) modelId,
  }) {
    final error = mapClaudeApiError(
      blocks: _content.map(content: entry.content),
      status: entry.apiErrorStatus,
    );
    return PluginMessageWithParts(
      info: PluginMessage.error(
        id: entry.id,
        sessionID: sessionId,
        agent: ClaudeAgentSelection.messageAgent,
        modelID: modelId(entry.model),
        providerID: ClaudeBackendCatalogRepository.providerId,
        variant: null,
        kind: PluginErrorKind.failure,
        errorName: error.name,
        errorMessage: error.message,
        time: _messageTime(entry.timestamp),
      ),
      parts: const [],
    );
  }

  PluginMessageWithParts? _buildAssistant({
    required _AssistantHistoryMessage entry,
    required String sessionId,
    required ClaudeToolTracker tasks,
    required String? Function(String? model) modelId,
  }) {
    final mapped = _content.mapParts(
      content: entry.content,
      sessionId: sessionId,
      messageId: entry.id,
    );
    final parts = <PluginMessagePart>[];
    final toolIndexById = <String, int>{};
    for (final part in mapped) {
      if (part.type != PluginMessagePartType.tool) {
        parts.add(part);
        continue;
      }
      final existingIndex = toolIndexById[part.id];
      if (existingIndex == null) {
        toolIndexById[part.id] = parts.length;
        final task = tasks.task(toolUseId: part.id);
        if (task == null) {
          parts.add(part);
        } else if (task.toPart() case final subtask?) {
          parts.add(subtask);
        }
        continue;
      }
      if (part case PluginMessagePartTool(:final state) when state.status != PluginToolStatus.pending) {
        if (parts[existingIndex] case final PluginMessagePartTool existing) {
          parts[existingIndex] = existing.copyWith(
            state: state.copyWith(title: existing.state.title, shellCommand: existing.state.shellCommand),
          );
        }
      }
    }
    if (!parts.any((part) => part.type.isVisible)) return null;
    return PluginMessageWithParts(
      info: PluginMessage.assistant(
        id: entry.id,
        sessionID: sessionId,
        agent: ClaudeAgentSelection.messageAgent,
        modelID: modelId(entry.model),
        providerID: ClaudeBackendCatalogRepository.providerId,
        variant: entry.variant,
        sender: PluginMessageSender.agent,
        time: _messageTime(entry.timestamp),
      ),
      parts: List.unmodifiable(parts),
    );
  }
}

sealed class const _ClaudeHistoryEntry();

/// A message fully mapped from one record: a user turn, a stopped turn's row or
/// a compaction row.
final class const _MappedHistoryMessage({required final PluginMessageWithParts message}) extends _ClaudeHistoryEntry;

final class _ApiErrorHistoryMessage({
  required final String id,
  required final DateTime? timestamp,
  required final String? model,
  required var int? apiErrorStatus,
}) extends _ClaudeHistoryEntry {
  final List<Object?> content = [];
}

final class _AssistantHistoryMessage({
  required final String id,
  required final DateTime? timestamp,
  required var String? model,
  required var String? variant,
}) extends _ClaudeHistoryEntry {
  final List<Object?> content = [];
}

PluginMessageTime? _messageTime(DateTime? timestamp) =>
    timestamp == null ? null : PluginMessageTime(created: timestamp.millisecondsSinceEpoch, completed: null);
