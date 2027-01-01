import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        decodedBase64Length,
        isTranscriptImageBase64LengthWithinSizeLimit,
        maxTranscriptImageBytes,
        maxTranscriptImageCandidates,
        maxTranscriptImageCollectionBytes;

import "../../api/models/claude_content_block_dto.dart";
import "../../claude_refused_step.dart";
import "../../models/claude_agent_selection.dart";
import "../../models/claude_compact_metadata.dart";
import "../../models/claude_message_origin_kind.dart";
import "../../models/claude_task_notification.dart";
import "../claude_backend_catalog_repository.dart";
import "claude_sesori_tool_mapper.dart";
import "claude_shell_command_mapper.dart";
import "claude_task_status_mapping.dart";
import "claude_tool_title_mapper.dart";

sealed class const ClaudeMappedContentBlock();

/// A slash command as the CLI's `<command-name>` envelope records it: the bare
/// [name] without `/`, and the [arguments] typed after it.
final class const ClaudeCommandEnvelope({required final String name, required final String? arguments});

final class const ClaudeMappedTextContentBlock({required final String text}) extends ClaudeMappedContentBlock;

/// A text block that is a complete `<task-notification>` envelope.
///
/// Consumers finalize the named task and hide the block only when its tool-use
/// id is a task they know; otherwise it renders as an Automation step. A prompt
/// that merely discusses the protocol is not a whole envelope, so it can
/// neither vanish nor finalize a subtask.
final class const ClaudeMappedTaskNotificationContentBlock({
  required final ClaudeTaskNotification notification,
  required final String text,
}) extends ClaudeMappedContentBlock;

final class const ClaudeMappedThinkingContentBlock({required final String thinking}) extends ClaudeMappedContentBlock;

final class const ClaudeMappedToolUseContentBlock({
  required final String id,
  required final String name,
  required final Object? input,
}) extends ClaudeMappedContentBlock;

final class const ClaudeMappedToolResultContentBlock({
  required final String toolUseId,
  required final String? output,
  required final bool isError,
  required final List<PluginMessageAttachment> attachments,
}) extends ClaudeMappedContentBlock;

final class const ClaudeMappedImageContentBlock({required final PluginMessageAttachment attachment})
    extends ClaudeMappedContentBlock;

final class const ClaudeMappedUnsupportedContentBlock() extends ClaudeMappedContentBlock;

final class const ClaudeMappedUnknownContentBlock() extends ClaudeMappedContentBlock;

/// Maps Claude's standard Anthropic content blocks into backend-neutral parts.
///
/// This class is stateless. `ClaudeToolTracker` owns tool-use correlation and
/// lifecycle; the mapped variants retain the identities and input it needs.
final class const ClaudeContentMapper() {
  static const int _maxMimeCharacters = 255;
  static const Set<String> _supportedImageMimes = {
    "image/gif",
    "image/jpeg",
    "image/png",
    "image/webp",
  };

  List<ClaudeMappedContentBlock> map({required Object? content}) {
    final state = _ClaudeContentMappingState();
    return _mapValue(content: content, state: state).toList(growable: false);
  }

  static const List<String> _internalCommandMarkers = [
    "<local-command-stdout>",
    "<local-command-caveat>",
    "<command-name>",
    "<command-message>",
  ];

  /// Whether [blocks] carry the CLI's internal slash-command envelope or local
  /// command output, which is never rendered as a user message.
  ///
  /// The envelope always leads with its tag, so only a block that *starts*
  /// with a marker is internal. A prompt that merely mentions a marker mid-text
  /// stays visible — with replay as the only echo source, a substring match
  /// would silently hide that prompt everywhere.
  bool containsInternalCommandOutput({required List<ClaudeMappedContentBlock> blocks}) => blocks.any(
    (block) =>
        block is ClaudeMappedTextContentBlock &&
        _internalCommandMarkers.any((marker) => block.text.trimLeft().startsWith(marker)),
  );

  static final RegExp _commandNameTag = RegExp(r"<command-name>\s*/?([^<]*?)\s*</command-name>");
  static final RegExp _commandArgsTag = RegExp(r"<command-args>([\s\S]*?)</command-args>");

  /// The slash command a user turn ran, read from the `<command-name>` and
  /// `<command-args>` envelope the CLI records in its place. Null for any other
  /// turn, including local command output.
  ///
  /// [ClaudeCommandEnvelope.arguments] is null when the command ran without
  /// any, never empty.
  ClaudeCommandEnvelope? commandEnvelope({required List<ClaudeMappedContentBlock> blocks}) {
    if (blocks case [ClaudeMappedTextContentBlock(:final text)]) {
      final envelope = text.trimLeft();
      if (!envelope.startsWith("<command-name>") && !envelope.startsWith("<command-message>")) return null;
      final name = _commandNameTag.firstMatch(envelope)?.group(1);
      if (name == null || name.isEmpty) return null;
      final arguments = _commandArgsTag.firstMatch(envelope)?.group(1)?.trim();
      return ClaudeCommandEnvelope(name: name, arguments: arguments == null || arguments.isEmpty ? null : arguments);
    }
    return null;
  }

  /// Whether a `user` frame or record the CLI generated itself must not render
  /// as a user turn: an injected skill body, an image caption, a continuation
  /// nudge or sub-agent plumbing is the harness talking to the model, not the
  /// user typing.
  ///
  /// Sesori's own peer injections carry the same flag and are real content, so
  /// peer provenance keeps them visible. The live dispatcher and the history
  /// mapper both ask here; they diverged while each tested its own copy of this
  /// rule.
  bool hidesHarnessGeneratedUserTurn({
    required bool isHarnessGenerated,
    required ClaudeMessageOriginKind originKind,
  }) => isHarnessGenerated && originKind != ClaudeMessageOriginKind.peer && originKind != ClaudeMessageOriginKind.host;

  /// The user records the CLI writes when a user interrupt ends a turn, the
  /// second when the stop cut a tool off (observed on 2.1.325).
  static const Set<String> _userInterruptTexts = {
    "[Request interrupted by user]",
    "[Request interrupted by user for tool use]",
  };

  /// The stopped row for the CLI's user-interrupt record, or null for any other
  /// user turn. The live stream echoes the record, under the uuid the
  /// transcript keeps, just before the interrupted turn's result, so the live
  /// row and its replay share one id and a reload folds them.
  PluginMessageWithParts? userInterruptMessage({
    required String sessionId,
    required String messageId,
    required String? modelId,
    required PluginMessageTime? time,
    required List<ClaudeMappedContentBlock> blocks,
  }) {
    if (blocks case [ClaudeMappedTextContentBlock(:final text)] when _userInterruptTexts.contains(text)) {
      return PluginMessageWithParts(
        info: PluginMessage.error(
          id: messageId,
          sessionID: sessionId,
          agent: ClaudeAgentSelection.messageAgent,
          modelID: modelId,
          providerID: ClaudeBackendCatalogRepository.providerId,
          variant: null,
          kind: PluginErrorKind.stopped,
          errorName: "ClaudeUserInterrupt",
          errorMessage: text,
          time: time,
        ),
        parts: const [],
      );
    }
    return null;
  }

  /// Whether an assistant record is the stand-in reply the CLI writes, under
  /// its `<synthetic>` model, when a session resumes after an interrupt. The
  /// stopped row already ends that turn, so the reply is no answer to show.
  bool isNoResponseFiller({required String? model, required List<ClaudeMappedContentBlock> blocks}) =>
      model == "<synthetic>" &&
      switch (blocks) {
        [ClaudeMappedTextContentBlock(text: "No response requested.")] => true,
        _ => false,
      };

  /// Projects visible user-role content consistently for live and stored rows.
  /// Explicit peer provenance identifies automation regardless of prompt hints;
  /// only ordinary stdin replays can replace a queued human prompt.
  PluginMessageWithParts? userMessage({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
    required Object? content,
    required ClaudeMessageOriginKind originKind,
    required String? promptId,
  }) {
    final isPeer = originKind == ClaudeMessageOriginKind.peer;
    final parts = mapParts(content: content, sessionId: sessionId, messageId: messageId);
    if (!_hasVisibleContent(parts: parts)) return null;
    return PluginMessageWithParts(
      info: isPeer
          ? _automationInfo(sessionId: sessionId, messageId: messageId, time: time)
          : PluginMessage.user(
              id: messageId,
              sessionID: sessionId,
              agent: null,
              time: time,
              promptId: promptId,
              invocation: null,
            ),
      parts: parts,
    );
  }

  /// Whether a user turn is the CLI's delivery of a background-task outcome:
  /// its provenance says so or, on CLIs that record no origin, one of its
  /// [blocks] is a whole `<task-notification>` envelope.
  bool isTaskNotification({
    required List<ClaudeMappedContentBlock> blocks,
    required ClaudeMessageOriginKind originKind,
  }) =>
      originKind == ClaudeMessageOriginKind.taskNotification ||
      blocks.any(
        (block) => switch (block) {
          ClaudeMappedTaskNotificationContentBlock() => true,
          ClaudeMappedTextContentBlock(:final text) => ClaudeTaskNotification.isEnvelope(text),
          ClaudeMappedThinkingContentBlock() ||
          ClaudeMappedToolUseContentBlock() ||
          ClaudeMappedToolResultContentBlock() ||
          ClaudeMappedImageContentBlock() ||
          ClaudeMappedUnsupportedContentBlock() ||
          ClaudeMappedUnknownContentBlock() => false,
        },
      );

  /// The Automation row for a task-notification turn, never a user bubble.
  ///
  /// [notifications] are the parsed envelopes no known task absorbed; each
  /// becomes one finished step labelled by its summary. With none, the turn's
  /// raw text is shown as-is. Null when nothing is visible.
  PluginMessageWithParts? taskNotificationMessage({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
    required Object? content,
    required List<ClaudeTaskNotification> notifications,
  }) {
    final parts = notifications.isEmpty
        ? mapParts(content: content, sessionId: sessionId, messageId: messageId)
        : [
            for (final (index, notification) in notifications.indexed)
              _taskNotificationPart(
                notification: notification,
                id: "$messageId-task-$index",
                sessionId: sessionId,
                messageId: messageId,
              ),
          ];
    if (!_hasVisibleContent(parts: parts)) return null;
    return PluginMessageWithParts(
      info: _automationInfo(sessionId: sessionId, messageId: messageId, time: time),
      parts: parts,
    );
  }

  PluginMessagePart _taskNotificationPart({
    required ClaudeTaskNotification notification,
    required String id,
    required String sessionId,
    required String messageId,
  }) {
    final status = notification.status.toPluginToolStatus();
    return PluginMessagePart.tool(
      id: id,
      sessionID: sessionId,
      messageID: messageId,
      tool: notification.summary,
      state: PluginToolState(
        status: status,
        title: null,
        shellCommand: null,
        output: _boundedToolOutput(notification.result ?? ""),
        error: status == PluginToolStatus.error ? notification.summary : null,
        attachments: const [],
      ),
      sesoriTool: null,
    );
  }

  bool _hasVisibleContent({required List<PluginMessagePart> parts}) =>
      parts.any((part) => part.type.isVisible && (part is! PluginMessagePartText || part.text.isNotEmpty));

  PluginMessage _automationInfo({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
  }) => PluginMessage.assistant(
    id: messageId,
    sessionID: sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    variant: null,
    sender: PluginMessageSender.system,
    time: time,
  );

  /// The compaction row while the CLI compacts.
  PluginMessageWithParts compactionRunningMessage({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
  }) => PluginMessageWithParts(
    info: _compactionInfo(sessionId: sessionId, messageId: messageId, time: time),
    parts: [
      _compactionPart(sessionId: sessionId, messageId: messageId, state: const .running(summary: null)),
    ],
  );

  /// Settles a running compaction row the moment the CLI reports success,
  /// before the summary and its details arrive.
  PluginMessagePart compactionSucceededPart({required String sessionId, required String messageId}) => _compactionPart(
    sessionId: sessionId,
    messageId: messageId,
    state: const .completed(summary: null, freedTokens: null, trigger: null),
  );

  /// Settles a running compaction row as failed, with the reason the CLI's
  /// [error] names. The CLI words it either as a sentence or as a reason code.
  PluginMessagePart compactionFailedPart({
    required String sessionId,
    required String messageId,
    required String? error,
  }) => _compactionPart(
    sessionId: sessionId,
    messageId: messageId,
    state: .failed(
      reason: switch (error) {
        "too_few_groups" || "Not enough messages to compact." => PluginCompactionFailureReason.nothingToCompact,
        "aborted" ||
        "Compaction canceled." ||
        "API Error: Request was aborted." => PluginCompactionFailureReason.cancelled,
        _ => null,
      },
    ),
  );

  /// The compaction row for the continuation summary [content] the CLI
  /// injects as a user turn right after compacting, with the [metadata] of the
  /// compact boundary before it.
  PluginMessageWithParts compactionMessage({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
    required Object? content,
    required ClaudeCompactMetadata? metadata,
  }) {
    final summary = [
      for (final block in map(content: content))
        if (block case ClaudeMappedTextContentBlock(:final text)) text,
    ].join("\n\n").trim();
    final freedTokens = switch (metadata) {
      ClaudeCompactMetadata(preTokens: final pre?, postTokens: final post?) when pre > post => pre - post,
      ClaudeCompactMetadata() || null => null,
    };
    return PluginMessageWithParts(
      info: _compactionInfo(sessionId: sessionId, messageId: messageId, time: time),
      parts: [
        _compactionPart(
          sessionId: sessionId,
          messageId: messageId,
          state: .completed(
            summary: summary.isEmpty ? null : summary,
            freedTokens: freedTokens,
            trigger: switch (metadata?.trigger) {
              ClaudeCompactTrigger.manual => PluginCompactionTrigger.manual,
              ClaudeCompactTrigger.auto => PluginCompactionTrigger.auto,
              null => null,
            },
          ),
        ),
      ],
    );
  }

  PluginMessage _compactionInfo({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
  }) => PluginMessage.assistant(
    id: messageId,
    sessionID: sessionId,
    agent: "claude",
    modelID: null,
    providerID: ClaudeBackendCatalogRepository.providerId,
    variant: null,
    sender: PluginMessageSender.agent,
    time: time,
  );

  PluginMessagePart _compactionPart({
    required String sessionId,
    required String messageId,
    required PluginCompactionState state,
  }) => PluginMessagePart.compaction(
    id: "$messageId-compaction",
    sessionID: sessionId,
    messageID: messageId,
    compactionState: state,
  );

  List<PluginMessagePart> mapParts({
    required Object? content,
    required String sessionId,
    required String messageId,
  }) {
    final blocks = map(content: content);
    return [
      for (var index = 0; index < blocks.length; index++)
        mapPart(block: blocks[index], index: index, sessionId: sessionId, messageId: messageId),
    ];
  }

  Iterable<ClaudeMappedContentBlock> _mapValue({
    required Object? content,
    required _ClaudeContentMappingState state,
  }) sync* {
    if (content == null) return;
    if (content is String) {
      yield _textBlock(content);
      return;
    }
    if (content is List) {
      for (final entry in content) {
        yield* _mapValue(content: entry, state: state);
      }
      return;
    }
    if (content is! Map) {
      yield const ClaudeMappedUnknownContentBlock();
      return;
    }

    switch (_decode(block: content)) {
      case null:
        yield const ClaudeMappedUnknownContentBlock();
      case ClaudeTextContentBlockDto(:final text):
        yield text == null ? const ClaudeMappedUnknownContentBlock() : _textBlock(text);
      case ClaudeThinkingContentBlockDto(:final thinking):
        yield thinking == null
            ? const ClaudeMappedUnknownContentBlock()
            : ClaudeMappedThinkingContentBlock(thinking: thinking);
      case final ClaudeToolUseContentBlockDto dto:
        yield _toolUse(dto: dto) ?? const ClaudeMappedUnknownContentBlock();
      case ClaudeToolResultContentBlockDto(:final toolUseId, :final content, :final isError):
        if (toolUseId == null || toolUseId.isEmpty) {
          yield const ClaudeMappedUnknownContentBlock();
        } else {
          yield _mapToolResult(toolUseId: toolUseId, content: content, isError: isError ?? false, state: state);
        }
      case ClaudeImageContentBlockDto(:final source):
        yield state.takeCandidate()
            ? ClaudeMappedImageContentBlock(
                attachment: _mapImage(source: source, state: state),
              )
            : const ClaudeMappedUnsupportedContentBlock();
      case ClaudeRedactedThinkingContentBlockDto():
        yield const ClaudeMappedUnsupportedContentBlock();
      case ClaudeUnknownContentBlockDto():
        yield const ClaudeMappedUnknownContentBlock();
    }
  }

  /// The well-formed tool calls among [content]'s blocks, without the text,
  /// image and tool-result mapping [map] does for rendering.
  List<ClaudeMappedToolUseContentBlock> toolUses({required Object? content}) {
    if (content is! List) return const [];
    return [
      for (final block in content)
        if (block is Map) ?_toolUse(dto: _decode(block: block)),
    ];
  }

  ClaudeMappedToolUseContentBlock? _toolUse({required ClaudeContentBlockDto? dto}) {
    if (dto case ClaudeToolUseContentBlockDto(:final id?, :final name?, :final input)
        when id.isNotEmpty && name.isNotEmpty) {
      return ClaudeMappedToolUseContentBlock(id: id, name: name, input: input);
    }
    return null;
  }

  ClaudeContentBlockDto? _decode({required Map<Object?, Object?> block}) {
    try {
      return ClaudeContentBlockDto.fromJson(block.cast<String, dynamic>());
    } on Object catch (error, stackTrace) {
      Log.w(
        "[claude] content block decode failed "
        "(fields: ${block.length}, discriminator type: ${block["type"].runtimeType})",
        error.runtimeType,
        stackTrace,
      );
      return null;
    }
  }

  ClaudeMappedContentBlock _textBlock(String text) {
    final notification = ClaudeTaskNotification.tryParse(text);
    return notification == null
        ? ClaudeMappedTextContentBlock(text: text)
        : ClaudeMappedTaskNotificationContentBlock(notification: notification, text: text);
  }

  ClaudeMappedToolResultContentBlock _mapToolResult({
    required String toolUseId,
    required Object? content,
    required bool isError,
    required _ClaudeContentMappingState state,
  }) {
    final outputBuffer = StringBuffer();
    final attachments = <PluginMessageAttachment>[];
    for (final block in _mapValue(content: content, state: state)) {
      switch (block) {
        case ClaudeMappedTextContentBlock(text: final value) ||
            ClaudeMappedTaskNotificationContentBlock(text: final value):
          outputBuffer.write(value);
        case ClaudeMappedImageContentBlock(:final attachment):
          attachments.add(attachment);
        case ClaudeMappedThinkingContentBlock() ||
            ClaudeMappedToolUseContentBlock() ||
            ClaudeMappedToolResultContentBlock() ||
            ClaudeMappedUnsupportedContentBlock() ||
            ClaudeMappedUnknownContentBlock():
          continue;
      }
    }
    final output = _boundedToolOutput(outputBuffer.toString());
    return ClaudeMappedToolResultContentBlock(
      toolUseId: toolUseId,
      output: output,
      isError: isError,
      attachments: List.unmodifiable(attachments),
    );
  }

  PluginMessageAttachment _mapImage({
    required ClaudeImageSourceDto? source,
    required _ClaudeContentMappingState state,
  }) {
    final mime = _normalizedMime(source?.mediaType);
    final data = source?.data;
    if (source?.type != "base64" || !_supportedImageMimes.contains(mime) || data == null || data.isEmpty) {
      return PluginMessageAttachment.metadata(mime: mime, filename: null);
    }
    if (!isTranscriptImageBase64LengthWithinSizeLimit(base64Length: data.length)) {
      return PluginMessageAttachment.metadata(mime: mime, filename: null);
    }

    final String normalized;
    try {
      normalized = base64.normalize(data);
    } on FormatException {
      return PluginMessageAttachment.metadata(mime: mime, filename: null);
    }
    if (!isTranscriptImageBase64LengthWithinSizeLimit(base64Length: normalized.length)) {
      return PluginMessageAttachment.metadata(mime: mime, filename: null);
    }
    final decodedBytes = decodedBase64Length(base64Data: normalized);
    if (decodedBytes > maxTranscriptImageBytes) {
      return PluginMessageAttachment.metadata(mime: mime, filename: null);
    }
    if (decodedBytes > state.remainingImageBytes) {
      return PluginMessageAttachment.metadata(mime: mime, filename: null);
    }
    state.remainingImageBytes -= decodedBytes;
    return PluginMessageAttachment.inlineImage(mime: mime, base64: normalized, filename: null);
  }

  /// Maps one block that sits at message-level ordinal [index], which names
  /// parts without a backend identity of their own (text, thinking, images).
  PluginMessagePart mapPart({
    required ClaudeMappedContentBlock block,
    required int index,
    required String sessionId,
    required String messageId,
  }) {
    final fallbackId = "$messageId-block-$index";
    return switch (block) {
      ClaudeMappedTextContentBlock(:final text) ||
      ClaudeMappedTaskNotificationContentBlock(:final text) => PluginMessagePart.text(
        id: fallbackId,
        sessionID: sessionId,
        messageID: messageId,
        text: text,
      ),
      ClaudeMappedThinkingContentBlock(:final thinking) => PluginMessagePart.reasoning(
        id: fallbackId,
        sessionID: sessionId,
        messageID: messageId,
        text: thinking,
      ),
      ClaudeMappedToolUseContentBlock(:final id, :final name, :final input) => PluginMessagePart.tool(
        id: id,
        sessionID: sessionId,
        messageID: messageId,
        tool: name,
        state: PluginToolState(
          status: PluginToolStatus.pending,
          title: ClaudeToolTitleMapper.map(input: input),
          shellCommand: ClaudeShellCommandMapper.map(name: name, input: input),
          output: null,
          error: null,
          attachments: const [],
        ),
        sesoriTool: ClaudeSesoriToolMapper.map(name: name),
      ),
      ClaudeMappedToolResultContentBlock(:final toolUseId, :final output, :final isError, :final attachments) =>
        PluginMessagePart.tool(
          id: toolUseId,
          sessionID: sessionId,
          messageID: messageId,
          tool: null,
          state: PluginToolState(
            status: isError ? PluginToolStatus.error : PluginToolStatus.completed,
            title: null,
            shellCommand: null,
            output: isError ? null : output,
            error: claudeToolErrorText(isError: isError, output: output),
            attachments: attachments,
          ),
          sesoriTool: null,
        ),
      ClaudeMappedImageContentBlock(:final attachment) => PluginMessagePart.file(
        id: fallbackId,
        sessionID: sessionId,
        messageID: messageId,
        attachment: attachment,
      ),
      ClaudeMappedUnsupportedContentBlock() || ClaudeMappedUnknownContentBlock() => PluginMessagePart.unknown(
        id: fallbackId,
        sessionID: sessionId,
        messageID: messageId,
      ),
    };
  }

  String? _boundedToolOutput(String value) {
    if (value.isEmpty) return null;
    return String.fromCharCodes(value.runes.take(maxToolOutputLength));
  }

  String _normalizedMime(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return "application/octet-stream";
    return String.fromCharCodes(normalized.runes.take(_maxMimeCharacters));
  }
}

final class _ClaudeContentMappingState() {
  int remainingImageBytes = maxTranscriptImageCollectionBytes;
  int _imageCandidates = 0;

  bool takeCandidate() {
    _imageCandidates++;
    return _imageCandidates <= maxTranscriptImageCandidates;
  }
}
