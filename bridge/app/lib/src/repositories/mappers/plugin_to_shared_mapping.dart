import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show parseSesoriToolDetail, withSesoriToolDetail;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

extension PluginQuestionInteractionKindMapping on PluginQuestionInteractionKind {
  QuestionInteractionKind toShared() => switch (this) {
    PluginQuestionInteractionKind.question => QuestionInteractionKind.question,
    PluginQuestionInteractionKind.externalAction => QuestionInteractionKind.externalAction,
    PluginQuestionInteractionKind.form => QuestionInteractionKind.form,
  };
}

/// Maps [PluginToolStatus] to the shared [ToolStatus] with compile-time
/// exhaustiveness — a new plugin status forces a compile error here rather than
/// silently leaking a wire string. Unlike [PluginMessagePartType], `unknown` is
/// a real renderable state, so it maps through instead of throwing.
extension PluginToolStatusMapping on PluginToolStatus {
  ToolStatus toShared() => switch (this) {
    PluginToolStatus.pending => ToolStatus.pending,
    PluginToolStatus.running => ToolStatus.running,
    PluginToolStatus.completed => ToolStatus.completed,
    PluginToolStatus.error => ToolStatus.error,
    PluginToolStatus.cancelled => ToolStatus.cancelled,
    PluginToolStatus.unknown => ToolStatus.unknown,
  };
}

extension PluginBusyPromptHandlingMapping on PluginBusyPromptHandling {
  BusyPromptHandling toShared() => switch (this) {
    PluginBusyPromptHandling.steer => BusyPromptHandling.steer,
    PluginBusyPromptHandling.stopTurn => BusyPromptHandling.stopTurn,
  };
}

extension PluginSessionBranchingMapping on PluginSessionBranching {
  SessionBranchingOperation toShared() => switch (this) {
    PluginSessionBranching.rewind => SessionBranchingOperation.rewind,
    PluginSessionBranching.fork => SessionBranchingOperation.fork,
  };
}

extension SessionAbortSubAgentPolicyMapping on SessionAbortSubAgentPolicy {
  PluginAbortSubAgentPolicy toPlugin() => switch (this) {
    SessionAbortSubAgentPolicy.confirm => PluginAbortSubAgentPolicy.confirm,
    SessionAbortSubAgentPolicy.keep => PluginAbortSubAgentPolicy.keep,
    SessionAbortSubAgentPolicy.stop => PluginAbortSubAgentPolicy.stop,
  };
}

extension PluginAbortRejectionMapping on PluginAbortRejectedSubAgentsRunning {
  SessionAbortRejection toShared() => SessionAbortRejection(
    runningSubAgentCount: runningSubAgentCount,
    mainAgentRunning: mainAgentRunning,
    mainAgentOnlySupported: mainAgentOnlySupported,
  );
}

extension PluginAbortRefusalMapping on PluginAbortRefusalReason {
  SessionAbortRefusalReason toShared() => switch (this) {
    PluginAbortRefusalReason.subAgentStopUnsupported => SessionAbortRefusalReason.subAgentStopUnsupported,
    PluginAbortRefusalReason.turnStopUnconfirmed => SessionAbortRefusalReason.turnStopUnconfirmed,
  };
}

/// Maps a plugin-normalized attachment into the shared wire contract.
extension PluginMessageAttachmentMapping on PluginMessageAttachment {
  MessageAttachment toShared() => switch (this) {
    PluginMessageAttachmentInlineImage(:final mime, :final base64, :final filename) => MessageAttachment.inlineImage(
      mime: mime,
      base64: base64,
      filename: normalizePluginMessageAttachmentFilename(filename: filename),
    ),
    PluginMessageAttachmentRemoteUrl(:final mime, :final url, :final filename) => _mapRemoteAttachment(
      mime: mime,
      url: url,
      filename: normalizePluginMessageAttachmentFilename(filename: filename),
    ),
    PluginMessageAttachmentMetadata(:final mime, :final filename) => MessageAttachment.metadata(
      mime: mime,
      filename: normalizePluginMessageAttachmentFilename(filename: filename),
    ),
  };

  static MessageAttachment _mapRemoteAttachment({
    required String mime,
    required Uri url,
    required String? filename,
  }) {
    final scheme = url.scheme.toLowerCase();
    if ((scheme != "http" && scheme != "https") || url.host.isEmpty || url.userInfo.isNotEmpty) {
      Log.w("Plugin returned an invalid remote attachment URL; forwarding metadata only");
      return MessageAttachment.metadata(mime: mime, filename: filename);
    }
    return MessageAttachment.remoteUrl(mime: mime, url: url.toString(), filename: filename);
  }
}

/// Maps [PluginToolState] to the shared [ToolState].
extension PluginToolStateMapping on PluginToolState {
  ToolStateFull toShared({required bool retainSummary}) {
    final boundedShellCommand = _boundedToolText(text: shellCommand);
    final isShellCommand = boundedShellCommand != null;
    final isNotRun =
        error == permissionRefusedNotRunText ||
        PluginPermissionEnd.values.any((end) => end.notRunText != null && end.notRunText == error);
    return ToolStateFull(
      status: status.toShared(),
      // Ordinary tools keep their bounded title (file path, pattern, skill) so
      // the card says what the tool touched even though its output is stripped.
      // COMPATIBILITY 2026-11-03 (v1.12.0): Apps older than v1.8.4 read a shell
      // command from the tool title, so live events repeat it there; transcript
      // pages drop it (withoutDuplicatedShellTitles). Once public apps older
      // than v1.8.4 are unsupported, send the plain title and remove
      // withoutDuplicatedShellTitles.
      title: boundedShellCommand ?? _boundedToolText(text: title),
      shellCommand: boundedShellCommand,
      output: isShellCommand || retainSummary ? _boundedToolText(text: output) : null,
      error: isShellCommand || retainSummary || isNotRun ? _boundedToolText(text: error) : null,
      attachments: attachments.map((attachment) => attachment.toShared()).toList(growable: false),
    );
  }

  static String? _boundedToolText({required String? text}) =>
      text == null ? null : String.fromCharCodes(text.runes.take(maxToolOutputLength));
}

/// Maps [PluginCompactionState] to the shared [CompactionState].
extension PluginCompactionStateMapping on PluginCompactionState {
  CompactionState toShared() => switch (this) {
    PluginCompactionStateRunning(:final summary) => CompactionState.running(summary: summary),
    PluginCompactionStateCompleted(:final summary, :final freedTokens, :final trigger) => CompactionState.completed(
      summary: summary,
      freedTokens: freedTokens,
      trigger: switch (trigger) {
        null => null,
        PluginCompactionTrigger.manual => CompactionTrigger.manual,
        PluginCompactionTrigger.auto => CompactionTrigger.auto,
      },
    ),
    PluginCompactionStateFailed(:final reason) => CompactionState.failed(
      reason: switch (reason) {
        null => null,
        PluginCompactionFailureReason.nothingToCompact => CompactionFailureReason.nothingToCompact,
        PluginCompactionFailureReason.alreadyCompacted => CompactionFailureReason.alreadyCompacted,
        PluginCompactionFailureReason.cancelled => CompactionFailureReason.cancelled,
      },
    ),
  };
}

/// Maps a plugin-interface [PluginQuestionInfo] to the shared [QuestionInfo]
/// wire model. Layer-neutral so it can be shared by the SSE path
/// ([BridgeEventMapper]) and the repository/REST path ([PluginPendingQuestion]).
extension PluginQuestionInfoMapping on PluginQuestionInfo {
  QuestionInfo toSharedQuestionInfo() => QuestionInfo(
    question: question,
    header: header,
    options: options
        .map((o) => QuestionOption(label: o.label, description: o.description, isDefault: o.isDefault))
        .toList(),
    multiple: multiple,
    custom: custom,
  );
}

/// Maps [PluginMessagePart] to the shared [MessagePart].
extension PluginMessagePartMapping on PluginMessagePart {
  MessagePart toShared({required String sessionId}) => switch (this) {
    PluginMessagePartText(:final id, :final messageID, :final text) => MessagePart.text(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
      text: text,
    ),
    PluginMessagePartReasoning(:final id, :final messageID, :final text) => MessagePart.reasoning(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
      text: text,
    ),
    PluginMessagePartTool(:final id, :final messageID, :final tool, :final state, :final sesoriTool) =>
      MessagePart.tool(
        id: id,
        sessionID: sessionId,
        messageID: messageID,
        tool: tool ?? "",
        state: state.toShared(retainSummary: false),
        sesoriTool: sesoriTool,
        sesoriDetail: _toolsWithDetail.contains(sesoriTool) ? _sesoriToolDetailOf(output: state.output) : null,
      ),
    PluginMessagePartSubtask(
      :final id,
      :final messageID,
      :final prompt,
      :final description,
      :final agent,
      :final taskState,
      :final childSessionID,
    ) =>
      MessagePart.subtask(
        id: id,
        sessionID: sessionId,
        messageID: messageID,
        prompt: String.fromCharCodes(prompt.runes.take(maxToolOutputLength)),
        // Clients can match a child by its full title when a backend supplies
        // no child session ID (OpenCode), so the description stays intact.
        description: description,
        agent: agent,
        taskState: taskState?.toShared(retainSummary: true),
        // Carried through as the plugin reported it. The live path translates
        // it in `SessionEventMapper`; the history path in `SessionRepository`.
        childSessionID: childSessionID,
      ),
    PluginMessagePartStepStart(:final id, :final messageID) => MessagePart.stepStart(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
    ),
    PluginMessagePartStepFinish(:final id, :final messageID) => MessagePart.stepFinish(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
    ),
    PluginMessagePartFile(:final id, :final messageID, :final attachment) => MessagePart.file(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
      attachment: attachment.toShared(),
    ),
    PluginMessagePartSnapshot(:final id, :final messageID) => MessagePart.snapshot(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
    ),
    PluginMessagePartPatch(:final id, :final messageID) => MessagePart.patch(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
    ),
    PluginMessagePartAgent(:final id, :final messageID, :final agentName) => MessagePart.agent(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
      agentName: agentName,
    ),
    PluginMessagePartRetry(:final id, :final messageID, :final attempt, :final retryError) => MessagePart.retry(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
      attempt: attempt,
      retryError: retryError,
    ),
    PluginMessagePartCompaction(:final id, :final messageID, :final compactionState) => MessagePart.compaction(
      id: id,
      sessionID: sessionId,
      messageID: messageID,
      state: compactionState.toShared(),
    ),
    PluginMessagePartUnknown() => throw StateError(
      "PluginMessagePartUnknown must be filtered out before mapping to shared model",
    ),
  };
}

/// Maps plugin-level queued prompts to the shared wire model.
extension PluginQueuedPromptMapping on PluginQueuedPrompt {
  QueuedSessionPrompt toSharedQueuedPrompt() => QueuedSessionPrompt(
    id: id,
    dispatchState: switch (dispatchState) {
      PluginQueuedPromptDispatchState.queued => QueuedPromptDispatchState.queued,
      PluginQueuedPromptDispatchState.dispatched => QueuedPromptDispatchState.dispatched,
    },
    text: text,
    command: command,
    // Plugins don't know where a command came from; SessionRepository
    // fills this from the sends the bridge registered.
    commandSource: null,
    handoff: null,
    attachmentCount: attachmentCount,
    createdAt: createdAt,
  );
}

extension PluginQueuedPromptsMapping on Iterable<PluginQueuedPrompt> {
  List<QueuedSessionPrompt> toSharedQueuedPrompts() =>
      map((prompt) => prompt.toSharedQueuedPrompt()).toList(growable: false);
}

/// The Sesori tools whose results start with a detail line, by the names
/// `MessageTool.messageAgent`, `LearningTool.shareSkill`,
/// `PullRequestMonitorTool.watchPr`, `InboxTool.fileQuestionPage` and
/// `DutyTool.createDuty` advertise. Other Sesori tools may return text an
/// agent wrote, such as a skill's, so their output is never read for one.
const _toolsWithDetail = {"message_agent", "share_skill", "watch_pr", "file_question_page", "create_duty"};

extension SesoriToolDetailResultMapping on SesoriToolDetail {
  /// The result [text] of a Sesori tool, led by this detail on the line
  /// [PluginMessagePartMapping.toShared] reads back into
  /// [MessagePartTool.sesoriDetail].
  String leading({required String text}) {
    final json = toJson();
    return switch (json.remove("kind")) {
      final String kind => withSesoriToolDetail(text: text, detail: (kind: kind, payload: json)),
      final kind => throw StateError("A Sesori tool detail wrote its kind as $kind"),
    };
  }
}

/// The only place a Sesori tool's detail line becomes a [SesoriToolDetail].
/// It is read from the plugin's own output, before the shared part drops it.
/// A detail this bridge cannot read shows as the tool call alone.
SesoriToolDetail? _sesoriToolDetailOf({required String? output}) {
  if (output == null) return null;
  final parsed = parseSesoriToolDetail(output: output);
  if (parsed == null) return null;
  final (:kind, :payload) = parsed.detail;
  try {
    return SesoriToolDetail.fromJson({...payload, "kind": kind});
  } on Object catch (error, stackTrace) {
    Log.w("Showing a Sesori tool call of kind $kind without its detail", error, stackTrace);
    return null;
  }
}

extension PluginWeeklyAllowanceMapper on PluginWeeklyAllowance {
  WeeklyAllowance toShared({required String pluginId}) => WeeklyAllowance(
    pluginId: pluginId,
    // The computer login: plugins read no other login's allowance yet.
    accountId: null,
    usedPercent: usedPercent,
    resetsAt: resetsAt?.millisecondsSinceEpoch,
  );
}
