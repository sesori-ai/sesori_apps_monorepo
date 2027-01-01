import "dart:convert";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "hermes_turn_failure_copy.dart";
import "models/hermes_session_update_dto.dart";

/// Hermes's event mapper: the standard ACP mapping from [AcpEventMapper], plus
/// Hermes's notices for a failed turn, without its live-only queue
/// acknowledgement and with its `/compress` reply and a session split as
/// compaction rows (see [map]).
///
/// Live, Hermes sends a failure's explanation as its ordinary final response,
/// so on the wire the notice looks like a reply, and then fails
/// `session/prompt` with `admitted_turn_failed`
/// (`acp_adapter/gateway_server.py`). Its own history saves a fixed closing
/// row instead, which replays as a reply too. Both are recognized by their
/// text and shown as error notices; the shared plugin adds no second notice
/// for the failed prompt, and the bridge's history store keeps one notice per
/// failed turn.
class HermesEventMapper({
  required super.launchDirectory,
  required super.pluginId,
  required super.configurationTracker,
  required super.childSessions,
  required final ServerClock clock,
}) extends AcpEventMapper {
  /// Drops the message id from a live failure-notice chunk.
  ///
  /// The shared mapper reads only id-less chunks as halt notices, because an
  /// identified message may still grow. Hermes sends this notice as its whole,
  /// unstreamed final response under a fresh message id and closes that id
  /// straight away (`acp_adapter/server.py::_finish_turn`), so nothing can
  /// join it and the id carries no grouping.
  ///
  /// Hermes closes the reason with its generic saved row as a last paragraph
  /// (`gateway/run_turn_persistence.py::_hmwa_add_failed_turn_notice`). The
  /// history store drops that same-kind row from the notice on reload, so it
  /// is dropped live too and the notice reads the same before and after.
  ///
  /// Live and on replay, the notice's inline code spans are unwrapped, because
  /// an error notice shows as plain text (see [withoutInlineCodeMarkers]).
  @override
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) {
    final update = params["update"];
    if (update is! Map) return params;
    if (update["sessionUpdate"] == "tool_call_update") return _withPlainShellOutput(params: params);
    if (update["sessionUpdate"] != "agent_message_chunk") return params;
    final content = update["content"];
    if (content is! Map || content["type"] != "text") return params;
    final text = content["text"];
    if (text is! String || classifyHaltNotice(text: text) == null) return params;
    final live = update.containsKey("messageId");
    final notice = live ? withoutTrailingFailedTurnRow(text: text) : text;
    return {
      ...params,
      "update": Map<String, dynamic>.of(update.cast<String, dynamic>())
        ..remove("messageId")
        ..["content"] = {...content, "text": withoutInlineCodeMarkers(notice: notice)},
    };
  }

  /// How Hermes frames a finished `terminal` call
  /// (`acp_adapter/tools.py::_format_generic_structured_result`, read on
  /// `1.0.8` and `1.1.2`): the output, when there is any, then the exit code
  /// and single-line notes.
  static final RegExp _shellResult = RegExp(
    r"^terminal result(?:\n- \*\*output:\*\* ([\s\S]*))?\n- \*\*exit_code:\*\* -?\d+(?:\n- \*\*[a-z_]+:\*\* .*)*$",
  );

  /// How Hermes fails a command whose approval nobody answered in time
  /// (`approval/gate.py`, `1.0.8` and `1.1.2`). What a command prints never
  /// comes framed as `terminal failed`.
  static final RegExp _unansweredApproval = RegExp(
    r"^terminal failed: BLOCKED: Command timed out without user response\."
    r" The user has NOT consented to this action\. ",
  );

  /// How Hermes fails a command the user refused (`approval/gate.py`, `1.0.8`
  /// and `1.1.2`). The rest of the text tells the model what not to do.
  static final RegExp _refusedCommand = RegExp(
    r"^terminal failed: BLOCKED: Command denied by user\. The user has NOT consented to this action\. ",
  );

  /// How Hermes fails a file edit whose approval was refused or not answered
  /// in time (`acp_adapter/edit_approval.py`, `1.0.8` and `1.1.2`). The check
  /// runs before the file tool, so the edit was not made.
  static final RegExp _refusedOrUnansweredEdit = RegExp(
    r"^(?:write_file|patch) failed for [\s\S]*:"
    r" Edit approval denied by ACP client; file was not modified\.$",
  );

  /// How the approval of the step that [update] fails ended, or null when
  /// that is not why it failed.
  static PluginPermissionEnd? permissionEndOf({required Map<Object?, Object?> update}) => switch (update) {
    {
      "sessionUpdate": "tool_call_update",
      "status": "failed",
      "content": [{"type": "content", "content": {"type": "text", "text": final String text}}],
    } =>
      _unansweredApproval.hasMatch(text)
          ? PluginPermissionEnd.unanswered
          : _refusedOrUnansweredEdit.hasMatch(text)
          ? PluginPermissionEnd.refusedOrUnanswered
          : null,
    _ => null,
  };

  /// Steps the user refused in Sesori, by session and step. Hermes does not
  /// keep who ended a file edit's approval; after a restart the bridge's stored
  /// chat still has it.
  final Set<(String sessionId, String toolCallId)> _refusedInSesori = {};

  @override
  void recordPermissionReply({
    required String sessionId,
    required String? toolCallId,
    required PluginPermissionReply reply,
  }) {
    super.recordPermissionReply(sessionId: sessionId, toolCallId: toolCallId, reply: reply);
    if (toolCallId != null && reply == PluginPermissionReply.reject) _refusedInSesori.add((sessionId, toolCallId));
  }

  /// Shows what a shell command printed, without Hermes's frame. A failed
  /// command that printed nothing keeps the frame, for its exit code, and a
  /// frame this doesn't know stays as it came.
  Map<String, dynamic> _withPlainShellOutput({required Map<String, dynamic> params}) {
    if (params["update"]
        case {
              "content": [{"type": "content", "content": {"type": "text", "text": final String text}}],
            } &&
            final Map<Object?, Object?> update) {
      final String? output;
      if (permissionEndOf(update: update) case final end?) {
        final refusedHere =
            end == PluginPermissionEnd.refusedOrUnanswered &&
            _refusedInSesori.any((step) => step.$1 == params["sessionId"] && step.$2 == update["toolCallId"]);
        output = (refusedHere ? PluginPermissionEnd.refusedInSesori : end).notRunText;
      } else if (update["status"] == "failed" && _refusedCommand.hasMatch(text)) {
        output = PluginPermissionEnd.refusedInSesori.notRunText;
      } else {
        final match = _shellResult.firstMatch(text);
        if (match == null) return params;
        output = match.group(1);
      }
      if (output == null && update["status"] != "completed") return params;
      return {
        ...params,
        "update": {
          ...update.cast<String, dynamic>(),
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": output ?? ""},
            },
          ],
        },
      };
    }
    return params;
  }

  /// Hermes's shell tool names itself in the title and puts the whole command
  /// after `$ ` in the content (`acp_adapter/tools.py`, `1.0.8` and `1.1.2`);
  /// the title shortens a chained one. Without it the bridge drops the output.
  @override
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) {
    if (update
        case {
          "title": final String title,
          "content": [{"type": "content", "content": {"type": "text", "text": final String text}}],
        }
        when title.startsWith("terminal: ") && text.startsWith(r"$ ")) {
      final command = text.substring(2).trim();
      return command.isEmpty ? null : command;
    }
    return null;
  }

  /// Drops Hermes's "Queued for the next turn. (N queued)" acknowledgement.
  ///
  /// Hermes sends it, live only, for `/queue <text>` and for a prompt it
  /// queues behind a running turn (`acp_adapter/commands.py::_cmd_queue`,
  /// `acp_adapter/server.py::_claim_turn_or_queue`), then runs the text as a
  /// turn of its own. Its history records neither the acknowledgement nor the
  /// `/queue` line, so after a reload the row stayed beside the replay and,
  /// standing between the run's card and its answer, kept the live answer
  /// from matching its replayed copy. The card already shows the run.
  ///
  /// Hermes sends command responses without a `messageId` and every model
  /// reply with one, so a reply with the same words stays.
  ///
  /// Shows Hermes's `/compress` reply as the compaction row
  /// (`acp_adapter/commands.py::_cmd_compress`, verified v0.21.5). Hermes's
  /// history keeps no record of a `/compress`, so the row is live only.
  ///
  /// With `compression.in_place: false`, an automatic compaction moves the
  /// session onto a new internal session, and Hermes reports that move once,
  /// after the turn's reply, as a `session_info_update` whose provenance has
  /// `reason: "compression"` (`acp_adapter/server.py`, verified v0.21.5). One
  /// report covers every compaction of the turn, so it shows one completed
  /// row. The replay keeps the turns from before the move and no summary, so
  /// the row is live only.
  ///
  /// Drops the leading whitespace of each reply, as Hermes's replay does (see
  /// [_replyStart]).
  ///
  /// Drops the close of an approval, which would show a nameless tool row
  /// beside the command it was about.
  @override
  List<BridgeSseEvent> map(AcpNotification notification) {
    // Hermes closes each approval as a tool call of its own that never started.
    if (notification.params
        case {
          "update": {"sessionUpdate": "tool_call_update", "toolCallId": final String id},
        }
        when id.startsWith("perm-check-") || id.startsWith("edit-approval-")) {
      return const [];
    }
    if (_splitCompactionSessionId(notification: notification) case final String sessionId) {
      return [
        ...super.map(notification),
        ..._compactionRow(
          sessionId: sessionId,
          state: const .completed(summary: null, freedTokens: null, trigger: .auto),
        ),
      ];
    }
    if (notification.params
        case {
          "sessionId": final String sessionId,
          "update":
              {
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": final String text},
              } &&
              final Map<Object?, Object?> update,
        }
        when notification.method == AcpMethods.sessionUpdate && !update.containsKey("messageId")) {
      if (_queuedAcknowledgement.hasMatch(text)) return const [];
      if (_compressionState(text: text) case final PluginCompactionState state) {
        return _compactionRow(sessionId: sessionId, state: state);
      }
    }
    if (notification.params
        case {
          "sessionId": final String sessionId,
          "update":
              {
                "sessionUpdate": "agent_message_chunk",
                "messageId": final String messageId,
                "content": {"type": "text", "text": final String text} && final Map<Object?, Object?> content,
              } &&
              final Map<Object?, Object?> update,
        }
        when notification.method == AcpMethods.sessionUpdate && _startedReplies[sessionId] != messageId) {
      return _replyStart(
        notification: notification,
        sessionId: sessionId,
        messageId: messageId,
        update: update,
        content: content,
        text: text,
      );
    }
    return super.map(notification);
  }

  /// The message id of each session's reply whose text has begun.
  final Map<String, String> _startedReplies = {};

  @override
  void forgetSession(String sessionId) {
    _startedReplies.remove(sessionId);
    _refusedInSesori.removeWhere((step) => step.$1 == sessionId);
    super.forgetSession(sessionId);
  }

  /// Maps a reply's first text without its leading whitespace.
  ///
  /// Before the first text after a tool round, Hermes adds a paragraph break
  /// that it does not save (`agent/stream_delivery.py::_fire_stream_delta`),
  /// and it replays every row stripped
  /// (`acp_adapter/server.py::_flatten_history_text`, verified v0.21.5). The
  /// bridge pairs a live reply with its replayed copy by content, so with the
  /// break the reply showed twice after a reload. Each reply opens a new
  /// message id, so only a reply's first text can carry the break.
  List<BridgeSseEvent> _replyStart({
    required AcpNotification notification,
    required String sessionId,
    required String messageId,
    required Map<Object?, Object?> update,
    required Map<Object?, Object?> content,
    required String text,
  }) {
    final reply = text.trimLeft();
    // Whitespace alone leaves the reply unstarted.
    if (reply.isEmpty) return const [];
    _startedReplies[sessionId] = messageId;
    if (reply == text) return super.map(notification);
    return super.map(
      AcpNotification(
        method: notification.method,
        params: {
          ...notification.params,
          "update": {
            ...update.cast<String, dynamic>(),
            "content": {...content.cast<String, dynamic>(), "text": reply},
          },
        },
      ),
    );
  }

  static String? _splitCompactionSessionId({required AcpNotification notification}) {
    final params = notification.params;
    final update = params["update"];
    final sessionId = params["sessionId"];
    if (notification.method != AcpMethods.sessionUpdate ||
        sessionId is! String ||
        update is! Map<String, dynamic> ||
        update["sessionUpdate"] != "session_info_update") {
      return null;
    }
    final HermesSessionUpdateDto dto;
    try {
      dto = HermesSessionUpdateDto.fromJson(update);
    } on Object catch (error, stackTrace) {
      Log.w("[hermes] read a session info update without its provenance", error, stackTrace);
      return null;
    }
    return dto.meta?.hermes?.sessionProvenance?.reason == "compression" ? sessionId : null;
  }

  static final RegExp _queuedAcknowledgement = RegExp(r"^Queued for the next turn\. \(\d+ queued\)$");
  static final RegExp _compressed = RegExp(r"^Context compressed: \d+ -> \d+ messages\n~([\d,]+) -> ~([\d,]+) tokens$");

  static PluginCompactionState? _compressionState({required String text}) {
    if (text == "Nothing to compress yet." || text == "Nothing to compress — conversation is empty.") {
      return const .failed(reason: .nothingToCompact);
    }
    final match = _compressed.firstMatch(text);
    if (match?.groups([1, 2]) case [final String before, final String after]) {
      int tokens({required String digits}) => int.parse(digits.replaceAll(",", ""));
      final freed = tokens(digits: before) - tokens(digits: after);
      // Hermes estimates both sizes, and its estimate can rise.
      return .completed(summary: null, freedTokens: freed > 0 ? freed : null, trigger: .manual);
    }
    return null;
  }

  /// One agent message stamped when the reply arrived, holding one part.
  List<BridgeSseEvent> _compactionRow({required String sessionId, required PluginCompactionState state}) {
    final createdAtMs = clock.now().millisecondsSinceEpoch;
    final messageId = "$sessionId-compaction-live-$createdAtMs";
    return [
      BridgeSseMessageUpdated(
        info: PluginMessage.assistant(
          id: messageId,
          sessionID: sessionId,
          agent: pluginId,
          modelID: null,
          providerID: null,
          variant: null,
          sender: PluginMessageSender.agent,
          time: PluginMessageTime(created: createdAtMs, completed: null),
        ),
      ),
      BridgeSseMessagePartUpdated(
        part: PluginMessagePart.compaction(
          id: "$messageId-part",
          sessionID: sessionId,
          messageID: messageId,
          compactionState: state,
        ),
      ),
    ];
  }

  // The shared mapper keeps Hermes's exact wording as the shown message. The
  // error name is the notice's kind: the bridge keeps one notice per failed
  // turn and adds a replayed wording to the live one only when the kinds
  // differ. Hermes's generic saved row stands in for the live reason, so it
  // shares the live notices' kind, and so does the content-refused row, which
  // stands in for the live content-policy reason. The partial-turn row warns
  // that actions may already have run, which the live reason does not say.
  /// The registry name Hermes gives a tool of Sesori's server, which the
  /// bridge hands each session as an editor MCP server: `editor_`, the
  /// server's name, and an 8-hex per-session tag
  /// (`gateway/session_local_mcp.py::_server_names`), then `__` and the tool.
  static final RegExp _sesoriToolName = RegExp("^mcp__editor_${sesoriMcpServerName}_[0-9a-f]{8}__([a-z_]+)\$");

  /// Marks a call of one of [sesoriToolNames], made directly or through
  /// Hermes's `tool_call` bridge when it calls exactly one tool. A batch of
  /// several calls is not marked, even when all are Sesori's. The mark only
  /// changes how a client shows the call: approvals go by session, never by
  /// it.
  @override
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) {
    final HermesToolUpdateDto tool;
    try {
      tool = HermesToolUpdateDto.fromJson(update);
    } on Object catch (error, stackTrace) {
      // A cast error names types only, never the update's values.
      Log.w("[hermes] read a tool update without its tool name", error, stackTrace);
      return null;
    }
    final toolName = tool.title?.split(": ").first;
    final calledName = switch ((toolName, tool.rawInput)) {
      ("tool_call", final Map<String, dynamic> input) => _bridgedToolName(input: input),
      ("tool_call", null) => null,
      _ => toolName,
    };
    if (calledName == null) return null;
    final sesoriTool = _sesoriToolName.firstMatch(calledName)?.group(1);
    return sesoriToolNames.contains(sesoriTool) ? sesoriTool : null;
  }

  /// The one tool a `tool_call` input calls, or null for a batch of several
  /// or an input Hermes would reject.
  static String? _bridgedToolName({required Map<String, dynamic> input}) {
    final HermesToolCallInputDto call;
    try {
      call = HermesToolCallInputDto.fromJson(input);
    } on Object catch (error, stackTrace) {
      // A cast error names types only, never the call's arguments.
      Log.w("[hermes] read a tool_call input without its tool name", error, stackTrace);
      return null;
    }
    final (name, arguments) = switch (call.calls) {
      [final entry] => (entry.name, entry.arguments),
      null => (call.name, call.arguments),
      _ => (null, null),
    };
    return _argumentsAccepted(arguments: arguments) ? name?.trim() : null;
  }

  /// Whether Hermes would take [arguments] for a `tool_call` entry: nothing,
  /// a blank string, an object, or a JSON string of one
  /// (`tools/deferral.py::normalize_tool_call_entries`).
  static bool _argumentsAccepted({required Object? arguments}) {
    switch (arguments) {
      case null || Map():
        return true;
      case final String text when text.trim().isEmpty:
        return true;
      case final String text:
        try {
          return jsonDecode(text) is Map;
        } on FormatException {
          Log.d("[hermes] a tool_call entry's arguments are not JSON, so Hermes rejects it");
          return false;
        }
      default:
        return false;
    }
  }

  @override
  AcpHaltNotice? classifyHaltNotice({required String text}) {
    if (isHermesPartialTurnRow(text: text)) {
      return const AcpHaltNotice(errorName: "hermes_partial_turn", kind: PluginErrorKind.failure);
    }
    if (isHermesFailedTurnRow(text: text) ||
        isHermesContentRefusedRow(text: text) ||
        isHermesTurnFailureNotice(text: text)) {
      return const AcpHaltNotice(errorName: _failedTurnKind, kind: PluginErrorKind.failure);
    }
    return null;
  }

  /// Hermes sends no explanation when the model had already streamed part of
  /// its reply, so the failed prompt is the only sign. It is shown in the words
  /// of the row Hermes saves for the turn, as the same kind of notice, so a
  /// reload keeps one notice.
  @override
  BridgeSseMessageUpdated mapPromptError({required String sessionId, required String message}) {
    if (message != "admitted_turn_failed") return super.mapPromptError(sessionId: sessionId, message: message);
    return promptErrorEvent(sessionId: sessionId, errorName: _failedTurnKind, message: hermesFailedTurnRow);
  }

  static const String _failedTurnKind = "hermes_failed_turn";
}
