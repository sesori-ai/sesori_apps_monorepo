import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../../api/models/codex_command_execution_dto.dart";
import "../../api/models/codex_correlatable_item_event_dto.dart";
import "../../api/models/codex_file_change_dto.dart";
import "../../api/models/codex_image_bearing_item_dto.dart";
import "../../api/models/codex_rollout_dto.dart";
import "../models/codex_projected_tool.dart";
import "../models/codex_sub_agent_rollout_fact.dart";
import "codex_image_attachment_mapper.dart";

class const CodexRolloutToolCall({
  required final String id,
  required final String? turnId,
  required final String tool,
  required final String? title,
  required final String? shellCommand,
  required final CodexToolPresentation presentation,

  /// The bare Sesori tool name when this call is one of Sesori's own tools.
  required final String? sesoriTool,
});

sealed class const CodexRolloutToolResult({
  required final String callId,
  required final String? output,
  required final List<PluginMessageAttachment> attachments,
}) {
  PluginToolStatus get status => switch (this) {
    CodexRolloutToolRunningResult() => PluginToolStatus.running,
    CodexRolloutToolCompletedResult() => PluginToolStatus.completed,
    CodexRolloutToolErrorResult() || CodexRolloutToolErrorWithRunningCellsResult() => PluginToolStatus.error,
  };
}

final class const CodexRolloutToolRunningResult({
  required super.callId,
  required super.output,
  required super.attachments,
  required final List<String> cellIds,
}) extends CodexRolloutToolResult;

final class const CodexRolloutToolCompletedResult({
  required super.callId,
  required super.output,
  required super.attachments,
}) extends CodexRolloutToolResult;

final class const CodexRolloutToolErrorResult({
  required super.callId,
  required super.output,
  required super.attachments,
}) extends CodexRolloutToolResult;

final class const CodexRolloutToolErrorWithRunningCellsResult({
  required super.callId,
  required super.output,
  required super.attachments,
  required final List<String> cellIds,
}) extends CodexRolloutToolResult;

class const CodexRolloutWaitCall({
  required final String callId,
  required final String? turnId,
  required final String cellId,
});

class const CodexRolloutImageGeneration({
  required final String? id,
  required final PluginToolStatus status,
  required final List<PluginMessageAttachment> attachments,
});

/// Pure normalization shared by live rollout enrichment and history replay.
///
/// Codex's stable app-server items intentionally expose a smaller projection
/// than the persisted response items. Keeping the raw call/result rules here
/// prevents the live and reload paths from independently inventing titles,
/// raw result classifications, or attachment extraction.
class const CodexRolloutToolMapper({
  required final CodexImageAttachmentMapper _imageAttachmentMapper,
}) {
  /// Whether this persisted function call has a matching stable
  /// `commandExecution` item.
  bool isCommandExecutionCall({
    required CodexRolloutResponseItemDto payload,
  }) {
    return switch (payload) {
      CodexRolloutFunctionCallDto(:final name) => name.toLowerCase() == "exec_command",
      CodexRolloutMessageDto() ||
      CodexRolloutAgentMessageDto() ||
      CodexRolloutReasoningDto() ||
      CodexRolloutFunctionCallOutputDto() ||
      CodexRolloutCustomToolCallDto() ||
      CodexRolloutCustomToolCallOutputDto() ||
      CodexRolloutWebSearchCallDto() ||
      CodexRolloutImageGenerationDto() ||
      CodexRolloutUnknownResponseItemDto() => false,
    };
  }

  bool isSingleCodeModeCommandExecutionCall({
    required CodexRolloutResponseItemDto payload,
  }) {
    if (payload
        case CodexRolloutCustomToolCallDto(
          :final name,
          :final input,
        )
        when name.toLowerCase() == "exec") {
      return _hasSingleCodeModeCommandInvocation(source: input);
    }
    return false;
  }

  /// Whether the one command in the script surely runs no more than once: the
  /// script has no loop or function that could repeat it.
  bool runsSingleCommandOnce({required CodexRolloutResponseItemDto payload}) =>
      payload is CodexRolloutCustomToolCallDto &&
      isSingleCodeModeCommandExecutionCall(payload: payload) &&
      !_mayRepeatPattern.hasMatch(payload.input);

  String? codeModeFileChangePatch({
    required CodexRolloutResponseItemDto payload,
  }) {
    if (payload
        case CodexRolloutCustomToolCallDto(
          :final name,
          :final input,
        )
        when name.toLowerCase() == "exec") {
      return _codeModeFileChangePatch(input: input);
    }
    return null;
  }

  CodexRolloutImageGeneration mapImageGeneration({
    required CodexRolloutImageGenerationDto item,
  }) {
    final status = switch (item.status) {
      CodexRolloutImageGenerationStatus.inProgress => PluginToolStatus.running,
      CodexRolloutImageGenerationStatus.completed => PluginToolStatus.completed,
      CodexRolloutImageGenerationStatus.failed => PluginToolStatus.error,
      // Rollout response items are terminal history. Preserve a valid result
      // when a future Codex version adds another terminal status.
      CodexRolloutImageGenerationStatus.unknown => PluginToolStatus.completed,
    };
    return CodexRolloutImageGeneration(
      id: _usefulText(value: item.id),
      status: status,
      attachments: status == PluginToolStatus.completed
          ? _imageAttachmentMapper.map(
              candidates: [
                CodexImageAttachmentCandidate.base64(
                  data: item.result,
                  mime: "image/png",
                  filenameHint: null,
                ),
              ],
            )
          : const [],
    );
  }

  CodexRolloutImageGeneration mapImageGenerationEnd({
    required CodexRolloutImageGenerationEndEventDto event,
  }) {
    final status = switch (event.status) {
      CodexRolloutImageGenerationStatus.inProgress => PluginToolStatus.running,
      CodexRolloutImageGenerationStatus.completed => PluginToolStatus.completed,
      CodexRolloutImageGenerationStatus.failed => PluginToolStatus.error,
      CodexRolloutImageGenerationStatus.unknown => PluginToolStatus.completed,
    };
    return CodexRolloutImageGeneration(
      id: _usefulText(value: event.callId),
      status: status,
      attachments: status == PluginToolStatus.completed
          ? _imageAttachmentMapper.map(
              candidates: [
                CodexImageAttachmentCandidate.base64(
                  data: event.result,
                  mime: "image/png",
                  filenameHint: event.savedPath,
                ),
              ],
            )
          : const [],
    );
  }

  CodexRolloutImageGeneration mapAppServerImageGeneration({
    required CodexImageGenerationItemDto item,
    required bool completed,
  }) {
    final status = switch (item.status) {
      CodexImageGenerationStatus.inProgress => PluginToolStatus.running,
      CodexImageGenerationStatus.completed => PluginToolStatus.completed,
      CodexImageGenerationStatus.failed => PluginToolStatus.error,
      CodexImageGenerationStatus.unknown => completed ? PluginToolStatus.completed : PluginToolStatus.running,
    };
    return CodexRolloutImageGeneration(
      id: _usefulText(value: item.id),
      status: status,
      attachments: status == PluginToolStatus.completed
          ? _imageAttachmentMapper.map(
              candidates: [
                CodexImageAttachmentCandidate.base64(
                  data: item.result,
                  mime: "image/png",
                  filenameHint: item.savedPath,
                ),
              ],
            )
          : const [],
    );
  }

  /// Maps a typed app-server command or file-change item onto the tool status
  /// vocabulary. A non-zero exit code is authoritative over a reported
  /// `completed`; an item without a known status follows its lifecycle.
  PluginToolStatus appServerItemStatus({
    required CodexCorrelatableItemEventDto event,
  }) {
    final completed = event.lifecycle == CodexCorrelatableItemLifecycle.completed;
    return switch (event) {
      CodexCommandExecutionEventDto(exitCode: final exitCode?) when exitCode != 0 => PluginToolStatus.error,
      CodexCommandExecutionEventDto(:final status) => switch (status) {
        CodexCommandExecutionStatus.failed || CodexCommandExecutionStatus.declined => PluginToolStatus.error,
        CodexCommandExecutionStatus.completed => PluginToolStatus.completed,
        CodexCommandExecutionStatus.inProgress => PluginToolStatus.running,
        CodexCommandExecutionStatus.unknown => completed ? PluginToolStatus.completed : PluginToolStatus.running,
      },
      CodexFileChangeEventDto(:final status) => switch (status) {
        CodexFileChangeStatus.failed || CodexFileChangeStatus.declined => PluginToolStatus.error,
        CodexFileChangeStatus.completed => PluginToolStatus.completed,
        CodexFileChangeStatus.inProgress => PluginToolStatus.running,
        CodexFileChangeStatus.unknown => completed ? PluginToolStatus.completed : PluginToolStatus.running,
      },
    };
  }

  List<PluginMessageAttachment> boundAttachments({
    required Iterable<PluginMessageAttachment> attachments,
  }) => _imageAttachmentMapper.boundMappedAttachments(
    attachments: attachments,
  );

  List<PluginMessageAttachment> mapContentAttachments({
    required Iterable<CodexRolloutContentDto> content,
  }) {
    return _imageAttachmentMapper.map(
      candidates: [
        for (final item in content)
          if (item case CodexRolloutInputImageDto(:final imageUrl))
            CodexImageAttachmentCandidate.imageUrl(imageUrl: imageUrl),
      ],
    );
  }

  CodexRolloutToolCall? mapCall({required CodexRolloutResponseItemDto payload}) {
    if (isInternalToolCall(payload: payload)) return null;
    return switch (payload) {
      CodexRolloutFunctionCallDto(
        :final id,
        :final callId,
        :final name,
        :final namespace,
        :final arguments,
        :final metadata,
      ) =>
        _mapCall(
          id: id,
          callId: callId,
          turnId: metadata?.turnId,
          name: name,
          input: arguments,
          sesoriTool: sesoriToolForFunctionCall(namespace: namespace, name: name),
        ),
      CodexRolloutCustomToolCallDto(
        :final id,
        :final callId,
        :final name,
        :final input,
        :final metadata,
      ) =>
        _mapCall(
          id: id,
          callId: callId,
          turnId: metadata?.turnId,
          name: name,
          input: input,
          sesoriTool: null,
        ),
      CodexRolloutMessageDto() ||
      CodexRolloutAgentMessageDto() ||
      CodexRolloutReasoningDto() ||
      CodexRolloutFunctionCallOutputDto() ||
      CodexRolloutCustomToolCallOutputDto() ||
      CodexRolloutWebSearchCallDto() ||
      CodexRolloutImageGenerationDto() ||
      CodexRolloutUnknownResponseItemDto() => null,
    };
  }

  bool isInternalToolCall({
    required CodexRolloutResponseItemDto payload,
  }) {
    return switch (payload) {
      // Async input is an assistant question. Its immediate `accepted` tool
      // output acknowledges delivery and must not look like a user's answer.
      CodexRolloutFunctionCallDto(:final name) => switch (name.toLowerCase()) {
        "wait" || "request_user_input_async" => true,
        _ => false,
      },
      CodexRolloutCustomToolCallDto(:final name, :final input) =>
        name.toLowerCase() == "exec" && _isGeneratedImageInvocation(input: input),
      CodexRolloutMessageDto() ||
      CodexRolloutAgentMessageDto() ||
      CodexRolloutReasoningDto() ||
      CodexRolloutFunctionCallOutputDto() ||
      CodexRolloutCustomToolCallOutputDto() ||
      CodexRolloutWebSearchCallDto() ||
      CodexRolloutImageGenerationDto() ||
      CodexRolloutUnknownResponseItemDto() => false,
    };
  }

  CodexSubAgentSpawnFact? mapSubAgentSpawn({
    required CodexRolloutResponseItemDto payload,
  }) {
    if (payload case CodexRolloutFunctionCallDto(:final callId, :final name, :final arguments)
        when name == "spawn_agent") {
      final decoded = _tryDecodeToolArguments(raw: arguments);
      final usefulCallId = _usefulText(value: callId);
      final exactMessage = _exactNonBlank(value: decoded?.message);
      if (usefulCallId != null && exactMessage != null) {
        return CodexSubAgentSpawnFact(
          callId: usefulCallId,
          agent: _usefulText(value: decoded?.agentType) ?? "codex",
          message: exactMessage,
        );
      }
    }
    return null;
  }

  CodexRolloutWaitCall? mapWaitCall({
    required CodexRolloutResponseItemDto payload,
  }) {
    if (payload
        case CodexRolloutFunctionCallDto(
          :final callId,
          :final name,
          :final arguments,
          :final metadata,
        )
        when name.toLowerCase() == "wait") {
      final cellId = _tryDecodeToolArguments(raw: arguments)?.cellId;
      final usefulCallId = _usefulText(value: callId);
      final usefulCellId = _usefulText(value: cellId?.toString());
      if (usefulCallId != null && usefulCellId != null) {
        return CodexRolloutWaitCall(
          callId: usefulCallId,
          turnId: _usefulText(value: metadata?.turnId),
          cellId: usefulCellId,
        );
      }
    }
    return null;
  }

  String? internalCallId({
    required CodexRolloutResponseItemDto payload,
  }) {
    if (!isInternalToolCall(payload: payload)) return null;
    return switch (payload) {
      CodexRolloutFunctionCallDto(:final callId) ||
      CodexRolloutCustomToolCallDto(:final callId) => _usefulText(value: callId),
      CodexRolloutMessageDto() ||
      CodexRolloutAgentMessageDto() ||
      CodexRolloutReasoningDto() ||
      CodexRolloutFunctionCallOutputDto() ||
      CodexRolloutCustomToolCallOutputDto() ||
      CodexRolloutWebSearchCallDto() ||
      CodexRolloutImageGenerationDto() ||
      CodexRolloutUnknownResponseItemDto() => null,
    };
  }

  CodexRolloutToolCall? _mapCall({
    required String? id,
    required String callId,
    required String? turnId,
    required String name,
    required String input,
    required String? sesoriTool,
  }) {
    final usefulId = _usefulText(value: callId) ?? _usefulText(value: id);
    if (usefulId == null) return null;
    final usefulName = _usefulText(value: name) ?? "tool";
    if (usefulName == "wait_agent") {
      final targets = _tryDecodeToolArguments(raw: input)?.targets;
      return CodexRolloutToolCall(
        id: usefulId,
        turnId: _usefulText(value: turnId),
        tool: usefulName,
        title: null,
        shellCommand: null,
        presentation: CodexWaitAgentToolPresentation(
          agentCount: targets is List && targets.isNotEmpty ? targets.length : null,
        ),
        sesoriTool: null,
      );
    }
    final fileChangePatch = usefulName.toLowerCase() == "exec" ? _codeModeFileChangePatch(input: input) : null;
    return CodexRolloutToolCall(
      id: usefulId,
      turnId: _usefulText(value: turnId),
      tool: fileChangePatch == null ? normalizeToolName(name: usefulName) : "edit",
      title: fileChangePatch == null ? toolCallTitle(argumentsJson: input) : _fileChangeTitle(patch: fileChangePatch),
      shellCommand: switch (usefulName.toLowerCase()) {
        "exec_command" => _commandArgument(input: input),
        "exec" => _embeddedExecCommand(source: input),
        _ => null,
      },
      presentation: const CodexOrdinaryToolPresentation(),
      sesoriTool: sesoriTool,
    );
  }

  /// Codex's flat name for an MCP tool: `mcp__<server>__<tool>`.
  static const _sesoriToolPrefix = "mcp__${sesoriMcpServerName}__";

  /// The bare Sesori tool name a rollout `function_call` calls, or null.
  /// Codex stores an MCP call as [name] inside [namespace] `mcp__<server>`;
  /// older versions stored the flat name alone.
  String? sesoriToolForFunctionCall({required String? namespace, required String name}) {
    final qualifiedName = namespace == null ? name : "${namespace.replaceFirst(_trailingUnderscores, "")}__$name";
    return sesoriToolNameAfter(prefix: _sesoriToolPrefix, qualifiedName: qualifiedName);
  }

  static final _trailingUnderscores = RegExp(r"_+$");

  /// The bare Sesori tool name an app-server `mcpToolCall` item calls, or null.
  String? sesoriToolForMcpItem({required String? server, required String? tool}) =>
      server == sesoriMcpServerName && tool != null ? sesoriToolNameAfter(prefix: "", qualifiedName: tool) : null;

  /// A short title for an `mcpToolCall` item (`server/tool`).
  String? mcpToolTitle({
    required String? server,
    required String? tool,
  }) {
    if (server != null && tool != null) return "$server/$tool";
    return tool ?? server;
  }

  /// Whether a script, not the model itself, called this MCP tool.
  bool isScriptMcpCall({required CodexRolloutCompletedMcpToolCallDto item}) => item.id.startsWith("exec-");

  /// The row of an MCP tool a script called, as the app-server item shows it
  /// live, or null for any other call.
  CodexProjectedTool? mapScriptMcpCall({
    required CodexRolloutCompletedMcpToolCallDto item,
    required PluginMessageTime? time,
  }) {
    if (!isScriptMcpCall(item: item)) return null;
    final texts = [
      for (final part in item.content)
        if (part case CodexMcpTextContentDto(:final text) when text.isNotEmpty) text,
    ];
    return CodexProjectedTool(
      canonicalId: item.id,
      tool: item.tool ?? "mcp",
      presentation: const CodexOrdinaryToolPresentation(),
      title: mcpToolTitle(server: item.server, tool: item.tool),
      shellCommand: null,
      status: switch (item.status) {
        CodexToolCallStatus.failed || CodexToolCallStatus.declined => PluginToolStatus.error,
        CodexToolCallStatus.completed ||
        CodexToolCallStatus.inProgress ||
        CodexToolCallStatus.unknown => PluginToolStatus.completed,
      },
      output: clipOutput(output: item.error ?? (texts.isEmpty ? null : texts.join())),
      time: time,
      attachments: _imageAttachmentMapper.map(
        candidates: [
          for (final part in item.content)
            if (part case CodexMcpImageContentDto(:final data, :final mimeType))
              CodexImageAttachmentCandidate.base64(data: data, mime: mimeType, filenameHint: null),
        ],
      ),
      sesoriTool: sesoriToolForMcpItem(server: item.server, tool: item.tool),
    );
  }

  String? _codeModeFileChangePatch({required String input}) {
    final invocation = _codeModeFileChangeInvocationPattern.firstMatch(input);
    final patchLiteral = invocation?.group(2);
    if (invocation == null || patchLiteral == null || invocation.group(1) != invocation.group(3)) {
      return null;
    }
    try {
      final decoded = jsonDecode(patchLiteral);
      if (decoded is! String ||
          !_patchEnvelopePattern.hasMatch(decoded) ||
          !_patchFileHeaderPattern.hasMatch(decoded)) {
        return null;
      }
      return decoded;
    } on FormatException {
      return null;
    }
  }

  String? _fileChangeTitle({required String patch}) {
    final paths = _patchFileHeaderPattern
        .allMatches(patch)
        .map((match) => match.group(1))
        .whereType<String>()
        .toList(growable: false);
    if (paths.isEmpty) return null;
    final shown = paths.take(3).join(", ");
    return paths.length > 3 ? "$shown +${paths.length - 3} more" : shown;
  }

  CodexRolloutToolResult? mapResult({required CodexRolloutResponseItemDto payload}) {
    final ({String callId, List<CodexRolloutContentDto> content})? output = switch (payload) {
      CodexRolloutFunctionCallOutputDto(:final callId, :final output) ||
      CodexRolloutCustomToolCallOutputDto(:final callId, :final output) => (callId: callId, content: output),
      CodexRolloutMessageDto() ||
      CodexRolloutAgentMessageDto() ||
      CodexRolloutReasoningDto() ||
      CodexRolloutFunctionCallDto() ||
      CodexRolloutCustomToolCallDto() ||
      CodexRolloutWebSearchCallDto() ||
      CodexRolloutImageGenerationDto() ||
      CodexRolloutUnknownResponseItemDto() => null,
    };
    if (output == null) return null;
    final callId = _usefulText(value: output.callId);
    if (callId == null) return null;
    final contentText = toolOutputText(output: output.content);
    final rawOutput = contentText == null ? null : _refusalText(output: contentText) ?? contentText;
    final attachments = mapContentAttachments(
      content: output.content,
    );
    final cellIds = _runningCellIds(content: output.content);
    final failed = _toolOutputFailed(content: output.content);
    if (cellIds.isNotEmpty) {
      return failed
          ? CodexRolloutToolErrorWithRunningCellsResult(
              callId: callId,
              output: rawOutput,
              attachments: attachments,
              cellIds: cellIds,
            )
          : CodexRolloutToolRunningResult(
              callId: callId,
              output: rawOutput,
              attachments: attachments,
              cellIds: cellIds,
            );
    }
    return failed
        ? CodexRolloutToolErrorResult(
            callId: callId,
            output: rawOutput,
            attachments: attachments,
          )
        : CodexRolloutToolCompletedResult(
            callId: callId,
            output: rawOutput,
            attachments: attachments,
          );
  }

  static final _refusedCommandPattern = RegExp(
    r"^(?:Script failed\n(?:Wall time [^\n]*\n)?Output:\nScript error:\n)?"
    r'exec_command failed: CreateProcess \{ message: ("Rejected\(.*\)") \}$',
    dotAll: true,
  );

  /// The sentence Codex refused a command with, such as its approvals
  /// reviewer's reason. Codex stores it as a debug-printed string inside
  /// another one, on a single line. Null for any other output, and for text
  /// with an escape JSON does not know, which then shows as stored.
  String? _refusalText({required String output}) {
    final quoted = _refusedCommandPattern.firstMatch(output)?.group(1);
    if (quoted == null) return null;
    try {
      if (jsonDecode(quoted) case final String rejected) {
        if (jsonDecode(rejected.substring("Rejected(".length, rejected.length - 1)) case final String text) {
          return _usefulText(value: text);
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  String normalizeToolName({required String name}) {
    final normalized = name.toLowerCase();
    if (normalized.contains("stdin")) return "shell";
    if (normalized.contains("patch") || normalized.contains("edit") || normalized.contains("write")) {
      return "edit";
    }
    if (normalized.contains("exec") ||
        normalized.contains("shell") ||
        normalized.contains("bash") ||
        normalized.contains("command")) {
      return "shell";
    }
    return name;
  }

  String? toolCallTitle({required String? argumentsJson}) {
    if (argumentsJson == null || argumentsJson.isEmpty) return null;
    final arguments = _tryDecodeToolArguments(raw: argumentsJson);
    if (arguments != null) {
      for (final value in [
        arguments.cmd,
        arguments.command,
        arguments.path,
        arguments.filePath,
        arguments.query,
      ]) {
        if (value is String && value.isNotEmpty) return value;
        if (value is List && value.isNotEmpty) return value.join(" ");
      }
    }
    final embeddedCommand = _embeddedExecCommand(source: argumentsJson);
    if (embeddedCommand != null && embeddedCommand.isNotEmpty) {
      return embeddedCommand;
    }
    return argumentsJson.runes.length > 120 ? String.fromCharCodes(argumentsJson.runes.take(120)) : argumentsJson;
  }

  /// Removes the launcher added by app-server so the provisional live title
  /// matches the logical `cmd` persisted in the rollout.
  // COMPATIBILITY 2026-11-03 (v1.12.0): Codex app-server 0.144.x
  // commandExecution wraps commands as `<shell> -lc <command>`, while
  // response-item arguments retain the original command. Remove this
  // normalization when app-server's stable item title carries the original
  // command itself.
  String? logicalCommandTitle({required String? command}) {
    final value = _usefulText(value: command);
    if (value == null) return null;
    final match = RegExp(
      r"^(?:\S*/)?(?:zsh|bash|sh)\s+-lc\s+(.+)$",
    ).firstMatch(value);
    if (match == null) return value;
    final payload = match.group(1)?.trim();
    if (payload == null || payload.isEmpty) return value;
    if (payload.length >= 2) {
      final first = payload[0];
      final last = payload[payload.length - 1];
      if (first == "'" && last == "'") {
        return payload.substring(1, payload.length - 1);
      }
      if (first == '"' && last == '"') {
        try {
          final decoded = jsonDecode(payload);
          if (decoded is String && decoded.isNotEmpty) return decoded;
        } on FormatException {
          // Keep the unparsed payload below; the rollout call will shortly
          // replace it with the authoritative logical command.
        }
      }
    }
    return payload;
  }

  String? toolOutputText({required List<CodexRolloutContentDto>? output}) {
    final texts = [
      for (final item in output ?? const <CodexRolloutContentDto>[]) ?_toolContentText(content: item),
    ];
    return texts.isEmpty ? null : texts.join();
  }

  String? _toolContentText({required CodexRolloutContentDto content}) {
    return switch (content) {
      CodexRolloutInputTextDto(:final text) || CodexRolloutOutputTextDto(:final text) when text.isNotEmpty => text,
      CodexRolloutInputTextDto() ||
      CodexRolloutOutputTextDto() ||
      CodexRolloutSummaryTextDto() ||
      CodexRolloutInputImageDto() ||
      CodexRolloutUnknownContentDto() => null,
    };
  }

  /// Derives process failure from the executor envelope retained in rollout
  /// output. Merely receiving a tool-output record means the tool returned; it
  /// does not mean the process it observed exited successfully.
  // COMPATIBILITY 2026-11-03 (v1.12.0): Codex 0.144.x rollouts encode process
  // exit status in human-readable tool output instead of a structured field.
  // Replace this parser with the structured value once response-item output
  // exposes one, while continuing to read these strings for old histories.
  bool _toolOutputFailed({
    required List<CodexRolloutContentDto> content,
  }) {
    for (final item in content) {
      final output = _toolContentText(content: item);
      if (output != null && _leadingExecutorEnvelopeFailed(output: output)) {
        return true;
      }
    }
    return false;
  }

  bool _leadingExecutorEnvelopeFailed({required String output}) {
    if (RegExp(r"^aborted by user\b", caseSensitive: false).hasMatch(output)) {
      return true;
    }
    // Codex's exec_command handler answers every failure to start the command
    // (a rejected approval, a spawn error) with `exec_command failed: <error>`
    // and no executor envelope. Its `success: false` stays internal and is not
    // written to the rollout, so this leading prefix is the only signal.
    if (output.startsWith("exec_command failed: ")) return true;
    // Codex heads the result of a code-mode script that threw with this line,
    // also when the script threw because its command was refused.
    if (output.startsWith("Script failed\n")) return true;
    final lines = output.split(RegExp(r"\r?\n"));
    final outputBoundary = lines.indexWhere(
      (line) => RegExp(r"^(?:Final )?Output:\s*$", caseSensitive: false).hasMatch(line),
    );
    final exitPattern = RegExp(
      "^(?:Process exited with code|Process exited with exit code|"
      r"Script (?:completed|exited) with (?:code|exit code))\s+(-?\d+)\s*$",
      caseSensitive: false,
    );
    final metadataPattern = RegExp(
      "^(?:Chunk ID|Wall time):",
      caseSensitive: false,
    );
    final envelope = outputBoundary < 0
        ? lines.takeWhile(
            (line) => line.isEmpty || metadataPattern.hasMatch(line) || exitPattern.hasMatch(line),
          )
        : lines.take(outputBoundary);
    for (final line in envelope) {
      final exitDigits = exitPattern.firstMatch(line)?.group(1);
      final exitCode = exitDigits == null ? null : int.tryParse(exitDigits);
      if (exitCode != null && exitCode != 0) return true;
    }
    return false;
  }

  String? _runningCellId({required String? output}) {
    if (output == null) return null;
    final match = RegExp(
      r"^Script running with cell ID[ \t]+(\S+)[ \t]*(?:\r?\n|$)",
      caseSensitive: false,
    ).firstMatch(output);
    return _usefulText(value: match?.group(1));
  }

  List<String> _runningCellIds({
    required List<CodexRolloutContentDto> content,
  }) {
    final cellIds = <String>[];
    for (final item in content) {
      final cellId = _runningCellId(
        output: _toolContentText(content: item),
      );
      if (cellId != null && !cellIds.contains(cellId)) cellIds.add(cellId);
    }
    return cellIds;
  }

  String? clipOutput({required String? output}) {
    if (output == null || output.runes.length <= maxToolOutputLength) {
      return output;
    }
    return String.fromCharCodes(output.runes.take(maxToolOutputLength));
  }

  CodexToolArgumentsDto? _tryDecodeToolArguments({required String raw}) {
    try {
      return CodexToolArgumentsDto.fromJson(jsonDecodeMap(raw));
    } on Object {
      return null;
    }
  }

  String? _commandArgument({required String input}) {
    final arguments = _tryDecodeToolArguments(raw: input);
    final command = arguments?.cmd ?? arguments?.command;
    return command is String ? _usefulText(value: command) : null;
  }

  String? _embeddedExecCommand({required String source}) {
    // Reuse the correlation scanner: never extract an invocation from a string
    // or comment, or guess which command a multi-command script represents.
    if (!_hasSingleCodeModeCommandInvocation(source: source)) return null;
    final lexical = _JsLexicalState();
    for (var index = 0; index < source.length; index++) {
      final skipped = lexical.skipNonCode(
        current: source.codeUnitAt(index),
        next: index + 1 < source.length ? source.codeUnitAt(index + 1) : null,
      );
      if (skipped != null) {
        index += skipped;
        continue;
      }
      final invocation = _codeModeCommandInvocationPrefixPattern.matchAsPrefix(source, index);
      if (invocation == null) continue;
      final invocationEnd = _matchingInvocationEnd(source: source, openParenthesisIndex: invocation.end - 1);
      if (invocationEnd == null) return null;
      final jsonCommand = _commandArgument(input: source.substring(invocation.end, invocationEnd - 1));
      if (jsonCommand != null) return jsonCommand;
      // Beyond JSON objects, only a literal first cmd property is established.
      // Expressions and other JS forms rely on correlated commandExecution.
      final property = RegExp(r"""^\s*\{\s*(?:cmd|"cmd"|'cmd')\s*:\s*""").firstMatch(source.substring(invocation.end));
      if (property == null) return null;
      final start = invocation.end + property.end;
      if (start >= source.length) return null;
      final quote = source.codeUnitAt(start);
      if (quote != 0x22 && quote != 0x27) return null;
      var escaped = false;
      for (var end = start + 1; end < source.length; end++) {
        final unit = source.codeUnitAt(end);
        if (escaped) {
          escaped = false;
        } else if (unit == 0x5c) {
          escaped = true;
        } else if (unit == quote) {
          // Reject concatenation/interpolation rather than forward a partial command.
          if (!RegExp(r"^\s*[,}]").hasMatch(source.substring(end + 1))) return null;
          var literal = source.substring(start, end + 1);
          if (quote == 0x27) {
            final body = literal.substring(1, literal.length - 1).replaceAll(r"\'", "'").replaceAll('"', r'\"');
            literal = '"$body"';
          }
          try {
            final decoded = jsonDecode(literal);
            return decoded is String ? _usefulText(value: decoded) : null;
          } on FormatException {
            return null;
          }
        }
      }
      return null;
    }
    return null;
  }

  String? _usefulText({required String? value}) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  String? _exactNonBlank({required String? value}) => value == null || value.trim().isEmpty ? null : value;
}

final RegExp _generatedImageInvocationPrefixPattern = RegExp(
  r"^\s*(?:await\s+)?tools\.image_gen__[A-Za-z0-9_]+\s*\(",
);

final RegExp _codeModeFileChangeInvocationPattern = RegExp(
  r'^\s*(?:const|let|var)\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*=\s*'
  r'("(?:\\.|[^"\\])*")\s*;\s*text\s*\(\s*await\s+'
  r'tools\.apply_patch\s*\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\s*\)\s*\)\s*;?\s*$',
);

final RegExp _patchFileHeaderPattern = RegExp(
  r'^\*\*\* (?:Add|Update|Delete) File: (.+)$',
  multiLine: true,
);

final RegExp _patchEnvelopePattern = RegExp(
  r'^\*\*\* Begin Patch\r?\n.+\r?\n\*\*\* End Patch\s*$',
  dotAll: true,
);

final RegExp _generatedExecDirectivePattern = RegExp(
  r"^[ \t]*//[ \t]*@exec:[ \t]*(\{[^\r\n]*\})[ \t]*(?:\r?\n|$)",
);

final RegExp _forwardedGeneratedImageInvocationPrefixPattern = RegExp(
  r"^\s*(?:const|let|var)\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*=\s*await\s+"
  r"tools\.image_gen__[A-Za-z0-9_]+\s*\(",
);

final RegExp _contentForwardedGeneratedImageRemainderPattern = RegExp(
  r'^\s*;\s*'
  r'for\s*\(\s*const\s+([A-Za-z_$][A-Za-z0-9_$]*)\s+of\s+\(\s*'
  r'([A-Za-z_$][A-Za-z0-9_$]*)\?\.content\s*\?\?\s*\[\s*\]\s*\)\s*\)\s*\{\s*'
  r'if\s*\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\.type\s*===\s*"image"\s*\)\s*'
  r'image\s*\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\s*\)\s*;\s*'
  r'else\s+if\s*\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\.type\s*===\s*"text"\s*\)\s*'
  r'text\s*\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\.text\s*\)\s*;\s*\}\s*'
  r'if\s*\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\?\.image_url\s*\)\s*'
  r'generatedImage\s*\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\s*\)\s*;\s*'
  r'(?:text\s*\(\s*JSON\.stringify\s*\(\s*\{\s*structuredContent\s*:\s*'
  r'([A-Za-z_$][A-Za-z0-9_$]*)\?\.structuredContent\s*,\s*_meta\s*:\s*'
  r'([A-Za-z_$][A-Za-z0-9_$]*)\?\._meta\s*\}\s*\)\s*\)\s*;?\s*)?$',
);

final RegExp _nestedToolInvocationPrefixPattern = RegExp(
  r"\btools\.[A-Za-z_$][A-Za-z0-9_$.]*\s*\(",
);

final RegExp _codeModeCommandInvocationPrefixPattern = RegExp(
  r"\btools\.exec_command\s*\(",
);

final RegExp _mayRepeatPattern = RegExp(r"=>|\b(?:for|while|do|function)\b");

bool _hasSingleCodeModeCommandInvocation({required String source}) {
  var invocationCount = 0;
  final lexical = _JsLexicalState();
  for (var index = 0; index < source.length; index++) {
    final current = source.codeUnitAt(index);
    final next = index + 1 < source.length ? source.codeUnitAt(index + 1) : null;
    final skipped = lexical.skipNonCode(current: current, next: next);
    if (skipped != null) {
      index += skipped;
      continue;
    }
    final invocation = _codeModeCommandInvocationPrefixPattern.matchAsPrefix(
      source,
      index,
    );
    if (invocation == null) continue;
    final invocationEnd = _matchingInvocationEnd(
      source: source,
      openParenthesisIndex: invocation.end - 1,
    );
    if (invocationEnd == null) return false;
    invocationCount++;
    if (invocationCount > 1) return false;
    index = invocationEnd - 1;
  }
  return invocationCount == 1;
}

bool _isGeneratedImageInvocation({required String input}) {
  final directive = _generatedExecDirectivePattern.firstMatch(input);
  if (directive != null && !_isValidGeneratedExecDirective(directive: directive)) {
    return false;
  }
  final invocation = directive == null ? input : input.substring(directive.end);
  final direct = _generatedImageInvocationPrefixPattern.firstMatch(invocation);
  if (direct != null) {
    final callEnd = _matchingInvocationEnd(
      source: invocation,
      openParenthesisIndex: direct.end - 1,
    );
    return callEnd != null && RegExp(r"^\s*;?\s*$").hasMatch(invocation.substring(callEnd));
  }
  final forwarded = _forwardedGeneratedImageInvocationPrefixPattern.firstMatch(
    invocation,
  );
  if (forwarded == null) return false;
  final callEnd = _matchingInvocationEnd(
    source: invocation,
    openParenthesisIndex: forwarded.end - 1,
  );
  if (callEnd == null) return false;
  final variable = forwarded.group(1);
  if (variable == null) return false;
  final remainder = invocation.substring(callEnd);
  if (RegExp(
    "^\\s*;\\s*generatedImage\\(\\s*${RegExp.escape(variable)}\\s*\\)\\s*;?\\s*\$",
  ).hasMatch(remainder)) {
    return true;
  }
  final contentForwarded = _contentForwardedGeneratedImageRemainderPattern.firstMatch(
    remainder,
  );
  if (contentForwarded == null) return false;
  final contentVariable = contentForwarded.group(1);
  if (contentVariable == variable) return false;
  return [2, 7, 8].every(
        (group) => contentForwarded.group(group) == variable,
      ) &&
      [9, 10].every(
        (group) => contentForwarded.group(group) == null || contentForwarded.group(group) == variable,
      ) &&
      [3, 4, 5, 6].every(
        (group) => contentForwarded.group(group) == contentVariable,
      );
}

bool _isValidGeneratedExecDirective({required RegExpMatch directive}) {
  final payload = directive.group(1);
  if (payload == null) return false;
  try {
    jsonDecodeMap(payload);
    return true;
  } on FormatException {
    return false;
  }
}

int? _matchingInvocationEnd({
  required String source,
  required int openParenthesisIndex,
}) {
  if (openParenthesisIndex < 0 ||
      openParenthesisIndex >= source.length ||
      source.codeUnitAt(openParenthesisIndex) != 0x28) {
    return null;
  }

  var depth = 0;
  final lexical = _JsLexicalState();
  for (var index = openParenthesisIndex; index < source.length; index++) {
    final current = source.codeUnitAt(index);
    final next = index + 1 < source.length ? source.codeUnitAt(index + 1) : null;
    final skipped = lexical.skipNonCode(current: current, next: next);
    if (skipped != null) {
      index += skipped;
      continue;
    }
    if (index > openParenthesisIndex && _nestedToolInvocationPrefixPattern.matchAsPrefix(source, index) != null) {
      return null;
    }
    if (current == 0x28) {
      depth++;
    } else if (current == 0x29) {
      depth--;
      if (depth == 0) return index + 1;
    }
  }
  return null;
}

/// Tracks whether a JavaScript scan is inside a string or comment so callers
/// only inspect code. Shared by both rollout scanners so quoted escapes and
/// line/block comments are recognised identically.
final class _JsLexicalState() {
  int? _quote;
  var _escaped = false;
  var _inLineComment = false;
  var _inBlockComment = false;

  /// Consumes [current] (with [next] as lookahead). Returns how many extra
  /// code units the caller must skip (0 or 1) when the character is not code,
  /// or null when [current] is code the caller should inspect.
  int? skipNonCode({required int current, required int? next}) {
    if (_inLineComment) {
      if (current == 0x0A || current == 0x0D) _inLineComment = false;
      return 0;
    }
    if (_inBlockComment) {
      if (current == 0x2A && next == 0x2F) {
        _inBlockComment = false;
        return 1;
      }
      return 0;
    }
    if (_quote case final quote?) {
      if (_escaped) {
        _escaped = false;
      } else if (current == 0x5C) {
        _escaped = true;
      } else if (current == quote) {
        _quote = null;
      }
      return 0;
    }
    if (current == 0x2F && next == 0x2F) {
      _inLineComment = true;
      return 1;
    }
    if (current == 0x2F && next == 0x2A) {
      _inBlockComment = true;
      return 1;
    }
    if (current == 0x22 || current == 0x27 || current == 0x60) {
      _quote = current;
      return 0;
    }
    return null;
  }
}
