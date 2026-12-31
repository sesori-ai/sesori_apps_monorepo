import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        decodedBase64Length,
        isTranscriptImageBase64LengthWithinSizeLimit,
        maxTranscriptImageBytes,
        maxTranscriptImageCandidates,
        maxTranscriptImageCollectionBytes;

import "../models/openapi/prompt_file_attachment.g.dart";
import "../models/openapi/prompt_skill_attachment.g.dart";
import "../models/openapi/session_message_agent_selected.g.dart";
import "../models/openapi/session_message_assistant.g.dart";
import "../models/openapi/session_message_assistant_content.g.dart";
import "../models/openapi/session_message_assistant_reasoning.g.dart";
import "../models/openapi/session_message_assistant_text.g.dart";
import "../models/openapi/session_message_assistant_tool.g.dart";
import "../models/openapi/session_message_compaction_completed.g.dart";
import "../models/openapi/session_message_compaction_failed.g.dart";
import "../models/openapi/session_message_compaction_running.g.dart";
import "../models/openapi/session_message_info.g.dart";
import "../models/openapi/session_message_shell.g.dart";
import "../models/openapi/session_message_synthetic.g.dart";
import "../models/openapi/session_message_tool_state.g.dart";
import "../models/openapi/session_message_tool_state_completed.g.dart";
import "../models/openapi/session_message_tool_state_error.g.dart";
import "../models/openapi/session_message_tool_state_running.g.dart";
import "../models/openapi/session_message_tool_state_streaming.g.dart";
import "../models/openapi/session_message_user.g.dart";
import "../models/openapi/tool_content.g.dart";
import "../models/openapi/tool_file_content.g.dart";
import "../models/openapi/tool_text_content.g.dart";
import "../models/v2_agent_names.dart";
import "../models/v2_decode_exception.dart";
import "../models/v2_subagent_report.dart";
import "../models/v2_tool_presentation_fields.dart";

/// Stateless transcript projection. These same part identities and tool-state
/// conversions are reusable by the live-event mapper; no transcript cache exists.
class const V2MessageMapper() {
  // OpenCode 2 ends an interrupted assistant turn, as a user Stop does, with
  // this error type (SessionRunner `STEP_INTERRUPTED`).
  static const _abortedErrorType = "aborted";
  // The error OpenCode 2.7.0 gives a tool call whose permission the user
  // declined, which ends the turn as `aborted`. No structured field tells it
  // from a call a Stop cut off.
  static const _declinedToolMessage = "The user declined this tool call";
  static const _rasterMimeTypes = {"image/bmp", "image/gif", "image/jpeg", "image/png", "image/webp"};

  // Preserve the native sortable prefix. Its generated body has no underscores,
  // so this suffix restores prompt correlation through events and history alike.
  static const _promptMarker = "_sesori_";
  static String withPromptId({required String messageId, required String promptId}) =>
      "$messageId$_promptMarker$promptId";
  static String? promptIdForMessage({required String messageId}) {
    final index = messageId.indexOf(_promptMarker);
    return index < 0 ? null : messageId.substring(index + _promptMarker.length);
  }

  static String partId({required String messageId, required int ordinal}) => "$messageId:$ordinal";

  /// An assistant text part's id; [ordinal] counts text parts only, so it
  /// never meets a reasoning part's id.
  static String textPartId({required String messageId, required int ordinal}) => "$messageId:text:$ordinal";

  /// An assistant reasoning part's id; [ordinal] counts reasoning parts only.
  static String reasoningPartId({required String messageId, required int ordinal}) => "$messageId:reasoning:$ordinal";

  static String retryPartId({required String messageId}) => "$messageId:retry";

  PluginMessageWithParts? mapMessage({
    required String sessionId,
    required SessionMessageInfo message,
    required V2AgentNames agentNames,
  }) {
    final PluginMessage info;
    final List<PluginMessagePart> parts;
    switch (message) {
      case SessionMessageUser():
        info = PluginMessage.user(
          id: message.id,
          sessionID: sessionId,
          agent: null,
          time: PluginMessageTime(created: message.time.created.toInt(), completed: null),
          promptId: promptIdForMessage(messageId: message.id),
          invocation: _skillInvocation(message: message),
        );
        parts = [
          PluginMessagePart.text(
            id: partId(messageId: message.id, ordinal: 0),
            sessionID: sessionId,
            messageID: message.id,
            text: _userText(message: message),
          ),
          for (final (index, file) in (message.files ?? const <PromptFileAttachment>[]).indexed)
            PluginMessagePart.file(
              id: partId(messageId: message.id, ordinal: index + 1),
              sessionID: sessionId,
              messageID: message.id,
              attachment: _inlineImage(mime: file.mime, data: file.data, name: file.name),
            ),
          for (final (index, agent) in (message.agents ?? const []).indexed)
            PluginMessagePart.agent(
              id: partId(messageId: message.id, ordinal: (message.files?.length ?? 0) + index + 1),
              sessionID: sessionId,
              messageID: message.id,
              agentName: agentNames.displayName(id: agent.name),
            ),
        ];
      case SessionMessageAssistant():
        final error = message.error;
        final time = PluginMessageTime(
          created: message.time.created.toInt(),
          completed: message.time.completed?.toInt(),
        );
        final agent = agentNames.displayName(id: message.agent);
        info = error == null
            ? PluginMessage.assistant(
                id: message.id,
                sessionID: sessionId,
                agent: agent,
                modelID: message.model.id,
                providerID: message.model.providerID,
                variant: message.model.variant,
                sender: PluginMessageSender.agent,
                time: time,
              )
            : PluginMessage.error(
                id: message.id,
                sessionID: sessionId,
                agent: agent,
                modelID: message.model.id,
                providerID: message.model.providerID,
                variant: message.model.variant,
                time: time,
                kind: switch (error.type) {
                  _abortedErrorType when message.content.any(_isDeclinedTool) => PluginErrorKind.permissionRefused,
                  _abortedErrorType => PluginErrorKind.stopped,
                  _ => PluginErrorKind.failure,
                },
                errorName: error.type,
                errorMessage: error.message,
              );
        parts = [
          ..._mapContent(sessionId: sessionId, messageId: message.id, content: message.content),
          if (message.retry case final retry?)
            PluginMessagePart.retry(
              id: retryPartId(messageId: message.id),
              sessionID: sessionId,
              messageID: message.id,
              attempt: retry.attempt,
              retryError: retry.error.message,
            ),
        ];
      case SessionMessageAgentSelected():
        info = _ownMessage(
          sender: .system,
          sessionId: sessionId,
          id: message.id,
          created: message.time.created,
          completed: message.time.created,
        );
        parts = [
          PluginMessagePart.agent(
            id: partId(messageId: message.id, ordinal: 0),
            sessionID: sessionId,
            messageID: message.id,
            agentName: agentNames.displayName(id: message.agent),
          ),
        ];
      case SessionMessageSynthetic():
        info = _ownMessage(
          sender: .system,
          sessionId: sessionId,
          id: message.id,
          created: message.time.created,
          completed: message.time.created,
        );
        parts = [
          switch (V2SubagentReport.fromSynthetic(message: message)) {
            final report? => _subagentReport(
              sessionId: sessionId,
              messageId: message.id,
              report: report,
              agentNames: agentNames,
            ),
            null => PluginMessagePart.text(
              id: partId(messageId: message.id, ordinal: 0),
              sessionID: sessionId,
              messageID: message.id,
              text: message.description ?? message.text,
            ),
          },
        ];
      case SessionMessageCompactionCompleted():
        info = _ownMessage(
          sender: .agent,
          sessionId: sessionId,
          id: message.id,
          created: message.time.created,
          completed: message.time.created,
        );
        parts = [
          _compaction(
            sessionId: sessionId,
            messageId: message.id,
            // `tokens` is the summary call's own usage, not the context before
            // and after, so no freed count is derivable.
            state: .completed(
              summary: message.summary,
              freedTokens: null,
              trigger: switch (message.reason) {
                SessionMessageCompactionCompletedReason.auto => PluginCompactionTrigger.auto,
                SessionMessageCompactionCompletedReason.manual => PluginCompactionTrigger.manual,
                SessionMessageCompactionCompletedReason.unknown => null,
              },
            ),
          ),
        ];
      case SessionMessageCompactionRunning():
        // The timer counts from `time.created`, stamped by the start event.
        info = _ownMessage(
          sender: .agent,
          sessionId: sessionId,
          id: message.id,
          created: message.time.created,
          completed: null,
        );
        // OpenCode keeps the stored summary empty while it streams, so the
        // words arrive only as compaction deltas.
        parts = [
          _compaction(
            sessionId: sessionId,
            messageId: message.id,
            state: .running(summary: message.summary.isEmpty ? null : message.summary),
          ),
        ];
      case SessionMessageCompactionFailed():
        // Completed at creation, so a named compaction still settles its prompt.
        info = _ownMessage(
          sender: .agent,
          sessionId: sessionId,
          id: message.id,
          created: message.time.created,
          completed: message.time.created,
        );
        // The row shows no error, so the raw one is logged on every path
        // that maps it: live, reconnect and reload.
        Log.w("OpenCode v2 compaction failed in $sessionId: ${message.error.type}: ${message.error.message}");
        parts = [
          _compaction(
            sessionId: sessionId,
            messageId: message.id,
            state: const .failed(reason: null),
          ),
        ];
      case SessionMessageShell():
        info = _ownMessage(
          sender: .system,
          sessionId: sessionId,
          id: message.id,
          created: message.time.created,
          completed: message.time.completed,
        );
        parts = [
          PluginMessagePart.tool(
            id: message.shellID,
            sessionID: sessionId,
            messageID: message.id,
            tool: "shell",
            state: PluginToolState(
              status: switch (message.status) {
                SessionMessageShellStatus.running => PluginToolStatus.running,
                SessionMessageShellStatus.exited => switch (message.exit) {
                  0 => PluginToolStatus.completed,
                  num() => PluginToolStatus.error,
                  _ => PluginToolStatus.unknown,
                },
                SessionMessageShellStatus.timeout => PluginToolStatus.error,
                SessionMessageShellStatus.killed => PluginToolStatus.cancelled,
                SessionMessageShellStatus.unknown => PluginToolStatus.unknown,
              },
              title: null,
              shellCommand: message.command,
              output: _truncate(text: message.output?.output),
              error: message.status == SessionMessageShellStatus.timeout ? "Shell command timed out" : null,
              attachments: const [],
            ),
            sesoriTool: null,
          ),
        ];
      default:
        Log.w("OpenCode v2 transcript contains an unsupported ${message.runtimeType}; omitting that message");
        return null;
    }
    return PluginMessageWithParts(
      info: info,
      parts: _boundAttachments(parts: parts),
    );
  }

  static bool _isDeclinedTool(SessionMessageAssistantContent content) => switch (content) {
    SessionMessageAssistantTool(state: SessionMessageToolStateError(:final error)) =>
      error.type == _abortedErrorType && error.message == _declinedToolMessage,
    _ => false,
  };

  /// Maps an assistant message's content in order. OpenCode numbers text and
  /// reasoning separately, in the order each started, so counting each kind
  /// gives a part the same id its live events carry.
  Iterable<PluginMessagePart> _mapContent({
    required String sessionId,
    required String messageId,
    required List<SessionMessageAssistantContent> content,
  }) sync* {
    var texts = 0;
    var reasonings = 0;
    for (final item in content) {
      switch (item) {
        case SessionMessageAssistantText():
          yield PluginMessagePart.text(
            id: textPartId(messageId: messageId, ordinal: texts++),
            sessionID: sessionId,
            messageID: messageId,
            text: item.text,
          );
        case SessionMessageAssistantReasoning():
          yield PluginMessagePart.reasoning(
            id: reasoningPartId(messageId: messageId, ordinal: reasonings++),
            sessionID: sessionId,
            messageID: messageId,
            text: item.text,
          );
        case SessionMessageAssistantTool():
          yield PluginMessagePart.tool(
            id: item.id,
            sessionID: sessionId,
            messageID: messageId,
            tool: item.name,
            state: mapToolState(toolName: item.name, state: item.state),
            sesoriTool: sesoriToolFor(toolName: item.name, state: item.state),
          );
        default:
          _unsupportedContent();
      }
    }
  }

  PluginToolState mapToolState({required String toolName, required SessionMessageToolState state}) {
    final (status, input, metadata, content, error) = switch (state) {
      SessionMessageToolStateStreaming() => (PluginToolStatus.pending, null, null, const <ToolContent>[], null),
      SessionMessageToolStateRunning() => (
        PluginToolStatus.running,
        state.input,
        state.metadata,
        const <ToolContent>[],
        null,
      ),
      SessionMessageToolStateCompleted() => (
        PluginToolStatus.completed,
        state.input,
        state.metadata,
        state.content,
        null,
      ),
      SessionMessageToolStateError() => (
        PluginToolStatus.error,
        state.input,
        state.metadata,
        state.content ?? const <ToolContent>[],
        state.error.message,
      ),
      _ => (PluginToolStatus.unknown, null, null, const <ToolContent>[], null),
    };
    final text = content.whereType<ToolTextContent>().map((part) => part.text);
    final shown = metadata == null ? null : V2ToolPresentationFields.fromJson(metadata);
    // OpenCode completes a shell call whatever its command's exit code was.
    final commandFailed = isShellTool(name: toolName) && (shown?.exit ?? 0) != 0;
    return PluginToolState(
      status: status == PluginToolStatus.completed && commandFailed ? PluginToolStatus.error : status,
      title: shown?.title,
      shellCommand: input == null || !isShellTool(name: toolName)
          ? null
          : V2ToolPresentationFields.fromJson(input).command,
      output: text.isEmpty ? null : _truncate(text: text.join("\n")),
      error: error,
      attachments: _limitAttachments(
        attachments: [for (final file in content.whereType<ToolFileContent>()) _toolAttachment(file: file)],
      ),
    );
  }

  static bool isShellTool({required String name}) => name == "bash" || name == "shell";

  /// OpenCode names an MCP tool it exposes directly `<server>_<tool>`.
  static const _sesoriToolPrefix = "${sesoriMcpServerName}_";

  /// A code-mode `execute` script calls MCP tools as `<server>.<tool>` and
  /// lists each call in its metadata's `toolCalls`.
  static const _sesoriCodeModeToolPrefix = "$sesoriMcpServerName.";

  /// The bare Sesori tool name the tool [toolName] calls, or null. OpenCode
  /// usually reaches MCP tools through its code-mode `execute` tool, which
  /// counts only when every call its script made is the same Sesori tool.
  static String? sesoriToolFor({required String toolName, required SessionMessageToolState? state}) {
    if (toolName != "execute") return sesoriToolNameAfter(prefix: _sesoriToolPrefix, qualifiedName: toolName);
    final metadata = switch (state) {
      SessionMessageToolStateRunning(:final metadata) => metadata,
      SessionMessageToolStateCompleted(:final metadata) || SessionMessageToolStateError(:final metadata) => metadata,
      _ => null,
    };
    if (metadata case {"toolCalls": final List<Object?> calls}) {
      final names = {
        for (final call in calls)
          if (call case {"tool": final String tool})
            sesoriToolNameAfter(prefix: _sesoriCodeModeToolPrefix, qualifiedName: tool)
          else
            null,
      };
      if (names.length == 1) return names.single;
    }
    return null;
  }

  /// A background sub-agent's outcome as a finished sub-agent step that opens
  /// the child session. The report carries no prompt, so its description
  /// stands in for one.
  PluginMessagePart _subagentReport({
    required String sessionId,
    required String messageId,
    required V2SubagentReport report,
    required V2AgentNames agentNames,
  }) {
    final failed = report.state == V2SubagentState.error;
    return PluginMessagePart.subtask(
      id: partId(messageId: messageId, ordinal: 0),
      sessionID: sessionId,
      messageID: messageId,
      prompt: report.description,
      description: report.description,
      agent: agentNames.displayName(id: report.agent),
      taskState: PluginToolState(
        status: switch (report.state) {
          V2SubagentState.completed => PluginToolStatus.completed,
          V2SubagentState.error => PluginToolStatus.error,
          V2SubagentState.cancelled => PluginToolStatus.cancelled,
          V2SubagentState.unknown => PluginToolStatus.unknown,
        },
        title: null,
        shellCommand: null,
        output: failed ? null : _truncate(text: report.body),
        error: failed ? _truncate(text: report.body) : null,
        attachments: const [],
      ),
      childSessionID: report.childSessionId,
    );
  }

  /// One part per compaction message, so the row keeps its ID as it settles.
  PluginMessagePart _compaction({
    required String sessionId,
    required String messageId,
    required PluginCompactionState state,
  }) => PluginMessagePart.compaction(
    id: partId(messageId: messageId, ordinal: 0),
    sessionID: sessionId,
    messageID: messageId,
    compactionState: state,
  );

  /// A message with no model of its own. [sender] is the agent for a
  /// compaction, which is the agent's own work on every harness, and the
  /// system for automation.
  PluginMessage _ownMessage({
    required PluginMessageSender sender,
    required String sessionId,
    required String id,
    required double created,
    required double? completed,
  }) => PluginMessage.assistant(
    id: id,
    sessionID: sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    variant: null,
    sender: sender,
    time: PluginMessageTime(created: created.toInt(), completed: completed?.toInt()),
  );

  PluginMessagePart? _unsupportedContent() {
    Log.w("OpenCode v2 transcript contains unsupported assistant content; omitting that content");
    return null;
  }

  PluginMessageAttachment _inlineImage({required String mime, required String data, required String? name}) {
    final filename = normalizePluginMessageAttachmentFilename(filename: name);
    if (!_rasterMimeTypes.contains(mime) || !isTranscriptImageBase64LengthWithinSizeLimit(base64Length: data.length)) {
      return PluginMessageAttachment.metadata(mime: mime, filename: filename);
    }
    try {
      final normalized = base64.normalize(data);
      if (decodedBase64Length(base64Data: normalized) <= maxTranscriptImageBytes) {
        return PluginMessageAttachment.inlineImage(mime: mime, base64: normalized, filename: filename);
      }
    } on FormatException catch (error, stack) {
      Log.w(
        "OpenCode v2 image is malformed; retaining metadata only",
        V2DecodeException(operation: "attachment", innerError: error),
        stack,
      );
    }
    return PluginMessageAttachment.metadata(mime: mime, filename: filename);
  }

  PluginMessageAttachment _toolAttachment({required ToolFileContent file}) {
    final filename = normalizePluginMessageAttachmentFilename(filename: file.name);
    if (file.uri.startsWith("data:")) {
      // Bound allocation before parsing an embedded image URI.
      if (file.uri.length <= ((maxTranscriptImageBytes + 2) ~/ 3) * 4 + 256) {
        try {
          final data = UriData.parse(file.uri);
          if (data.isBase64 && data.mimeType == file.mime) {
            return _inlineImage(mime: file.mime, data: data.contentText, name: filename);
          }
        } on FormatException catch (error, stack) {
          Log.w(
            "OpenCode v2 image URI is malformed; retaining metadata only",
            V2DecodeException(operation: "attachment URI", innerError: error),
            stack,
          );
        }
      }
    } else if (file.uri.length <= 4096) {
      final uri = Uri.tryParse(file.uri);
      if (uri != null && uri.hasAuthority && uri.userInfo.isEmpty && (uri.scheme == "https" || uri.scheme == "http")) {
        return PluginMessageAttachment.remoteUrl(mime: file.mime, url: uri, filename: filename);
      }
    }
    return PluginMessageAttachment.metadata(mime: file.mime, filename: filename);
  }

  List<PluginMessagePart> _boundAttachments({required List<PluginMessagePart> parts}) {
    final bounded = _limitAttachments(
      attachments: [
        for (final part in parts)
          ...switch (part) {
            PluginMessagePartFile(:final attachment) => [attachment],
            PluginMessagePartTool(:final state) => state.attachments,
            PluginMessagePartText() ||
            PluginMessagePartReasoning() ||
            PluginMessagePartSubtask() ||
            PluginMessagePartStepStart() ||
            PluginMessagePartStepFinish() ||
            PluginMessagePartSnapshot() ||
            PluginMessagePartPatch() ||
            PluginMessagePartAgent() ||
            PluginMessagePartRetry() ||
            PluginMessagePartCompaction() ||
            PluginMessagePartUnknown() => const <PluginMessageAttachment>[],
          },
      ],
    ).iterator;
    PluginMessageAttachment next() {
      bounded.moveNext();
      return bounded.current;
    }

    return [
      for (final part in parts)
        switch (part) {
          PluginMessagePartFile() => part.copyWith(attachment: next()),
          PluginMessagePartTool(:final state) => part.copyWith(
            state: state.copyWith(
              attachments: [for (var i = 0; i < state.attachments.length; i++) next()],
            ),
          ),
          PluginMessagePartText() ||
          PluginMessagePartReasoning() ||
          PluginMessagePartSubtask() ||
          PluginMessagePartStepStart() ||
          PluginMessagePartStepFinish() ||
          PluginMessagePartSnapshot() ||
          PluginMessagePartPatch() ||
          PluginMessagePartAgent() ||
          PluginMessagePartRetry() ||
          PluginMessagePartCompaction() ||
          PluginMessagePartUnknown() => part,
        },
    ];
  }

  List<PluginMessageAttachment> _limitAttachments({required List<PluginMessageAttachment> attachments}) {
    var remaining = maxTranscriptImageCollectionBytes;
    var candidates = 0;
    var overflowCount = 0;
    final bounded = attachments.map((attachment) {
      final bytes = switch (attachment) {
        PluginMessageAttachmentInlineImage(:final base64) => decodedBase64Length(base64Data: base64),
        PluginMessageAttachmentRemoteUrl() => 0,
        PluginMessageAttachmentMetadata() => null,
      };
      if (bytes == null) return attachment;
      if (++candidates > maxTranscriptImageCandidates || bytes > remaining) {
        overflowCount++;
        return PluginMessageAttachment.metadata(mime: attachment.mime, filename: attachment.filename);
      }
      remaining -= bytes;
      return attachment;
    }).toList();
    if (overflowCount > 0) {
      Log.w("OpenCode v2 transcript image budget reached; retaining metadata for $overflowCount attachments");
    }
    return bounded;
  }

  /// A skill run from the command picker is a prompt that carries the skill as
  /// an attachment and only the arguments as text, so the skill is shown as the
  /// `/name` the user typed. A skill mentioned inside the text already shows.
  String _userText({required SessionMessageUser message}) => [
    for (final skill in message.skills ?? const <PromptSkillAttachment>[])
      if (skill.mention == null) "/${skill.id}",
    if (message.text.isNotEmpty) message.text,
  ].join(" ");

  /// The skill run from the command picker, which OpenCode records as the
  /// message's one unmentioned skill attachment. A native command leaves no
  /// such record: its message holds only the expanded template.
  PluginCommandInvocation? _skillInvocation({required SessionMessageUser message}) =>
      switch ([...?message.skills?.where((skill) => skill.mention == null)]) {
        [final skill] => PluginCommandInvocation(
          name: skill.id,
          source: PluginCommandSource.skill,
          arguments: message.text.isEmpty ? null : message.text,
        ),
        _ => null,
      };

  String? _truncate({required String? text}) => text != null && text.length > maxToolOutputLength
      ? String.fromCharCodes(text.runes.take(maxToolOutputLength))
      : text;
}
