import "package:acp_plugin/acp_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/models/cursor_mcp_tool_dto.dart";
import "api/models/cursor_subagent_update_dto.dart";
import "api/models/cursor_task_dto.dart";
import "repositories/cursor_generated_image_reader.dart";
import "repositories/mappers/cursor_subagent_mapper.dart";

/// Cursor's event mapper: the standard ACP `session/update` handling from
/// [AcpEventMapper], Cursor's native sub-agent child sessions, and its
/// `cursor/*` notification extensions.
///
/// A Task tool call is a sub-agent spawn: its generic card is suppressed and
/// the `subagent_spawned` notification owns the single tile, linked to the
/// child session.
///
/// cursor-agent sends some extensions (`cursor/generate_image`,
/// `cursor/update_todos`) as `extMethod` JSON-RPC *requests* even though it
/// treats them as fire-and-forget; the approval registry acks and re-injects
/// those into the notification pipeline (see
/// `CursorApprovalRegistry.handleExtensionRequest`), so this mapper is the
/// single handling site for both wire shapes.
class CursorEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
  required final CursorGeneratedImageReader _generatedImageReader,
  required final CursorSubagentMapper _subagentMapper,

  /// The plugin's active-turn resolver ([AcpPlugin.activeTurnSessionId]) — the
  /// last-resort attribution for Cursor extension payloads that omit
  /// `sessionId` (cursor-agent's extension calls carry only the originating
  /// `toolCallId`, or nothing). The same closure backs the approval registry's
  /// session fallback, so "which session does an unattributed payload belong
  /// to" has exactly one owner: the plugin, which also clears its state when a
  /// session is deleted.
  required final String? Function() _activeSessionResolver,
}) extends AcpEventMapper {
  @override
  List<BridgeSseEvent> mapExtension(AcpNotification notification) {
    switch (notification.method) {
      case "cursor/update_todos":
        final sessionId = _extensionSessionId(notification.params);
        if (sessionId == null) return const [];
        return [BridgeSseTodoUpdated(sessionID: sessionId)];
      case "cursor/generate_image":
        return _mapGenerateImage(notification: notification);
    }
    // Other extension notifications have no sesori analog.
    return super.mapExtension(notification);
  }

  /// Cursor names an MCP call's server and tool in the `rawInput` of the
  /// update that resolves it; the first update carries an empty input.
  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) {
    final json = _map(update["rawInput"]);
    if (json == null) return null;
    try {
      return CursorMcpProtocol.sesoriToolOfInput(input: CursorMcpToolInputDto.fromJson(json));
    } on Object catch (error, stack) {
      Log.w("[cursor] malformed MCP tool input; not marking it as Sesori's", error, stack);
      return null;
    }
  }

  /// Only Cursor's shell tool has a `command` in its `rawInput` (seen live on
  /// `2026.12.15`). Without it the bridge drops the output, which Cursor sends
  /// as `rawOutput`.
  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) => switch (_map(update["rawInput"])) {
    {"command": final String command} when command.trim().isNotEmpty => command,
    _ => null,
  };

  /// The shell calls that have not finished yet, by `toolCallId`.
  final Set<String> _openShellCalls = {};

  /// Cursor finishes every shell call as `completed`: a failed one with its exit
  /// code, and one that never ran to its end, such as a refused one, with no
  /// `rawOutput` at all. Both show as failed.
  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) {
    final update = _map(params["update"]);
    final toolCallId = update?["toolCallId"];
    if (update == null || toolCallId is! String) return params;
    if (shellCommandForToolUpdate(update: update) != null) _openShellCalls.add(toolCallId);
    if (update["status"] != "completed" || !_openShellCalls.remove(toolCallId)) return params;
    if (update["rawOutput"] case {"exitCode": 0}) return params;
    return {
      ...params,
      "update": {...update, "status": "failed"},
    };
  }

  @override
  bool isSubagentSpawnToolCall({required Map<String, dynamic> update}) =>
      _parseTaskInput(raw: update["rawInput"])?.toolName == CursorTaskTool.task;

  @override
  List<BridgeSseEvent> mapHarnessSessionUpdate({
    required String sessionId,
    required Map<String, dynamic> update,
  }) {
    final CursorSubagentUpdateDto dto;
    try {
      dto = CursorSubagentUpdateDto.fromJson(update);
    } on Object catch (error, stack) {
      Log.w("[cursor] malformed session/update kind ${update["sessionUpdate"]} dropped", error, stack);
      return const [];
    }
    return switch (dto) {
      CursorSubagentSpawnedDto() => _mapSpawned(sessionId: sessionId, update: dto),
      CursorSubagentStateUpdateDto() => _mapState(update: dto),
      CursorSubagentUpdateUnknownDto() => const [],
    };
  }

  List<BridgeSseEvent> _mapSpawned({required String sessionId, required CursorSubagentSpawnedDto update}) {
    final toolCallId = update.meta?.cursor?.toolCallId;
    final taskInput = toolCallId == null
        ? null
        : _parseTaskInput(
            raw: spawnToolCallInput(sessionId: sessionId, toolCallId: toolCallId),
          );
    final events = mapChildSpawned(
      sessionId: sessionId,
      spawn: _subagentMapper.mapSpawned(update: update, taskInput: taskInput),
    );
    // Only a child that was actually announced gets the reported model, so a
    // rejected spawn leaves no stray override behind.
    final model = update.meta?.cursor?.model;
    if (events.isNotEmpty && model != null) {
      setChildModel(childSessionId: update.subagentSessionId, modelId: model);
    }
    return events;
  }

  List<BridgeSseEvent> _mapState({required CursorSubagentStateUpdateDto update}) {
    final finish = _subagentMapper.mapState(state: update.state);
    if (finish == null) {
      Log.w("[cursor] unknown sub-agent state for ${update.subagentSessionId} ignored");
      return const [];
    }
    return mapChildFinished(
      childSessionId: update.subagentSessionId,
      status: finish.status,
      output: null,
      error: finish.error,
    );
  }

  CursorTaskInputDto? _parseTaskInput({required Object? raw}) {
    final json = _map(raw);
    if (json == null) return null;
    try {
      return CursorTaskInputDto.fromJson(json);
    } on Object catch (error, stack) {
      Log.w("[cursor] malformed standard Task input ignored", error, stack);
      return null;
    }
  }

  static Map<String, dynamic>? _map(Object? raw) => raw is Map ? raw.cast<String, dynamic>() : null;

  List<BridgeSseEvent> _mapGenerateImage({required AcpNotification notification}) {
    final params = notification.params;
    final sessionId = _extensionSessionId(params);
    final path = _pathFromGenerateImageParams(params: params);
    if (sessionId == null || path == null) {
      // The registry already acked the request, so this drop is the last place
      // a lost image can be observed. Local logs keep the path (sanctioned
      // diagnostic context); only the transport stays basename-only.
      Log.w(
        "[cursor] ${notification.method} dropped: "
        "${sessionId == null ? "no resolvable session" : "session $sessionId"}, "
        "${path == null ? "no source path" : "path ${path.trim()}"}",
      );
      return const [];
    }

    final blocks = _generatedImageReader.read(path: path);
    if (blocks.isEmpty) return const [];

    final rawMessageId = params["messageId"];
    return appendAssistantImageBlocks(
      sessionId: sessionId,
      messageId: rawMessageId is String && rawMessageId.isNotEmpty ? rawMessageId : null,
      blocks: blocks,
    );
  }

  /// The session an extension payload belongs to: its explicit `sessionId`
  /// (trimmed, matching [AcpApprovalRegistry.resolveSessionId]), else the
  /// session owning the originating `toolCallId`, else the plugin's active
  /// turn. Null only when none is available — the caller must drop the payload
  /// (an event stamped with "" is discarded by the client).
  String? _extensionSessionId(Map<String, dynamic> params) {
    final explicit = params["sessionId"];
    if (explicit is String) {
      final trimmed = explicit.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    final toolCallId = params["toolCallId"];
    if (toolCallId is String && toolCallId.isNotEmpty) {
      final fromTool = sessionIdForToolCallId(toolCallId: toolCallId);
      if (fromTool != null) return fromTool;
    }
    return _activeSessionResolver();
  }

  /// `filePath` is the live-verified key; `path` has provenance from the
  /// pre-PR wire tests. Only absolute paths are accepted: a relative or bare
  /// value would resolve against the bridge process CWD, not the session's
  /// project, so it must never be opened.
  static String? _pathFromGenerateImageParams({required Map<String, dynamic> params}) {
    for (final key in const ["filePath", "path"]) {
      final value = params[key];
      if (value is! String) continue;
      final trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      if (p.isAbsolute(trimmed)) return trimmed;
      Log.w("[cursor] generate_image rejected non-absolute source path: $trimmed");
    }
    return null;
  }

  @override
  AcpHaltNotice? classifyHaltNotice({required String text}) {
    if (_isGateNotice(text)) {
      // AcpEventMapper preserves cursor-agent's exact wording as the shown message.
      return const AcpHaltNotice(errorName: "cursor_gate", kind: PluginErrorKind.failure);
    }
    return null;
  }

  /// cursor-agent account/plan/settings gate notices. When the selected model
  /// or action isn't permitted on the Cursor account, cursor-agent ends the
  /// turn normally (`stopReason: end_turn`) and streams one of these as an
  /// ordinary `agent_message_chunk` — on the wire it is indistinguishable from
  /// real output, so it is recognized here by exact (normalized) text.
  ///
  /// Add a phrase only with a captured wire trace of cursor-agent emitting it;
  /// a reworded or localized gate simply falls through to plain assistant text
  /// (the pre-existing behavior — no regression).
  static const Set<String> _gateNoticePhrases = {
    "check your settings to continue",
  };

  static bool _isGateNotice(String text) => _gateNoticePhrases.contains(_normalize(text));

  /// Normalizes a notice for matching against [_gateNoticePhrases]: collapses
  /// whitespace, lowercases, and strips surrounding punctuation/emoji so the
  /// leading newlines, case, or decoration cursor-agent varies do not defeat
  /// the match — while still requiring the whole message to BE the phrase, so
  /// ordinary prose that merely mentions it is never misclassified. Letters and
  /// digits of any script are content, never strippable decoration: a message
  /// carrying words beyond the phrase must not collapse into a gate match.
  static String _normalize(String text) {
    final collapsed = text.replaceAll(RegExp(r"\s+"), " ").trim().toLowerCase();
    return collapsed.replaceAll(
      RegExp(r"^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$", unicode: true),
      "",
    );
  }
}
