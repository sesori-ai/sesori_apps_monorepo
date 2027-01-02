import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/models/cursor_mcp_tool_dto.dart";

/// Adds Cursor's question extensions on top of the standard ACP permission
/// handling: `cursor/ask_question` (multiple-choice) and `cursor/create_plan`
/// (accept/reject), both blocking requests that the bridge surfaces as
/// questions.
///
/// Cursor's non-blocking extension *requests* (`cursor/generate_image`,
/// `cursor/update_todos`) are acknowledged and re-injected into its
/// notification pipeline. `cursor/task` is only acknowledged: the native
/// `subagent_spawned` / `subagent_state_update` notifications own sub-agents.
///
/// NOTE: Cursor's exact reply payload shapes are not formally documented; the
/// builders below are best-effort and should be confirmed against a real
/// `cursor-agent acp` trace during end-to-end verification.
///
/// Cursor asks its own permission before every MCP tool. For Sesori's tools the
/// bridge already asks before any change, so this registry allows those calls
/// once without asking again.
///
/// Cursor's request carries no structured server field: the match is on its
/// generated title `<server>-<tool>: <tool>`, re-checked on each runtime bump.
/// The plugin gives Sesori's server a random name per session
/// (`CursorMcpProtocol.launchServerName`), so only a call to the session's
/// own server can carry it; a `sesori_bridge` server from a user or project
/// `mcp.json` never matches. Cursor must also have completed its connection
/// with the current launch (`AcpPlugin.connectedSesoriServerName`): it keeps a
/// configured server of the same name when that connection fails, so until
/// then the user is asked.
class CursorApprovalRegistry({
  required AcpStdioClient client,
  required super.emit,
  required final void Function(AcpNotification notification) _onFireAndForgetNotification,
  required super.idGenerator,
  required super.activeSessionResolver,
  required final String? Function({required String sessionId}) _sesoriServerNameOf,
}) extends AcpApprovalRegistry {
  this
    : super(
        respond: (id, result) => client.respondToServerRequest(id: id, result: result),
        respondError: (id, code, message) =>
            client.respondToServerRequestWithError(id: id, code: code, message: message),
      );

  @override
  bool preAllowsPermission({required String sessionId, required Map<String, dynamic> params}) {
    final String? title;
    try {
      title = CursorPermissionRequestDto.fromJson(params).toolCall?.title;
    } on Object catch (error, stackTrace) {
      Log.w("[cursor] permission request could not be parsed; asking the user", error, stackTrace);
      return false;
    }
    final serverName = _sesoriServerNameOf(sessionId: sessionId);
    return title != null &&
        serverName != null &&
        CursorMcpProtocol.sesoriToolOfPermissionTitle(title: title, serverName: serverName) != null;
  }

  /// Cursor puts a command between backticks.
  @override
  String permissionSubject({required String title, required String? kind}) =>
      kind == "execute" && title.length > 2 && title.startsWith("`") && title.endsWith("`")
      ? title.substring(1, title.length - 1)
      : title;

  @override
  bool handleExtensionRequest(AcpServerRequest request) {
    switch (request.method) {
      case "cursor/task":
        respond(acpId: request.id, result: const <String, Object?>{});
        return true;
      case "cursor/generate_image" || "cursor/update_todos":
        respond(acpId: request.id, result: const <String, Object?>{});
        try {
          _onFireAndForgetNotification(AcpNotification(method: request.method, params: request.params));
        } on Object catch (error, stack) {
          Log.w("[cursor] ${request.method} notification forward failed", error, stack);
        }
        return true;
      case "cursor/ask_question":
        _handleAskQuestion(request);
        return true;
      case "cursor/create_plan":
        _handleCreatePlan(request);
        return true;
    }
    return super.handleExtensionRequest(request);
  }

  void _handleAskQuestion(AcpServerRequest request) {
    final params = request.params;
    // Cursor's question requests may omit `sessionId`; fall back to the active
    // turn's session so the request still surfaces in the conversation.
    final sessionId = resolveSessionId(params);
    if (sessionId == null) {
      // A question with no session never reaches a conversation, so it would
      // register an invisible pending question that blocks the turn forever.
      // Reject so the agent can proceed instead of hanging.
      Log.w("[cursor] cursor/ask_question with no resolvable session; rejecting");
      respondError(acpId: request.id, code: -32602, message: "cursor/ask_question: no resolvable session");
      return;
    }
    final title = _str(params["title"]) ?? "Question";
    final rawQ = params["questions"];
    final rawQuestions = rawQ is List ? rawQ : const <Object?>[];

    final pluginQuestions = <PluginQuestionInfo>[];
    final metas = <_QuestionMeta>[];

    for (final raw in rawQuestions.whereType<Map<dynamic, dynamic>>()) {
      final q = raw.cast<String, dynamic>();
      // Parse defensively: Cursor's payload shapes are not formally documented,
      // so a field arriving with an unexpected type (e.g. allowMultiple as a
      // string) must not crash the whole request handler.
      final prompt = _str(q["prompt"]) ?? _str(q["question"]);
      if (prompt == null || prompt.isEmpty) continue; // skip a question with no text
      final multiple = q["allowMultiple"] == true;
      final rawOptions = q["options"];
      final options = (rawOptions is List ? rawOptions : const <Object?>[])
          .whereType<Map<dynamic, dynamic>>()
          .map((o) => o.cast<String, dynamic>())
          .toList(growable: false);

      final labelToId = <String, String>{};
      final pluginOptions = <PluginQuestionOption>[];
      for (final option in options) {
        // An option without an id cannot be selected in the reply.
        final id = _str(option["id"]) ?? _str(option["value"]);
        if (id == null || id.isEmpty) continue;
        var label = _str(option["label"]) ?? id;
        // The bridge round-trips the *label* the user picked, so duplicate
        // labels would collapse to one id and reply with the wrong option.
        // Disambiguate so each displayed label maps to exactly one id.
        if (labelToId.containsKey(label)) {
          var n = 2;
          while (labelToId.containsKey("$label ($n)")) {
            n++;
          }
          label = "$label ($n)";
        }
        labelToId[label] = id;
        pluginOptions.add(PluginQuestionOption(label: label, description: "", isDefault: false));
      }
      // Nothing could be picked, so the question could never be answered.
      if (pluginOptions.isEmpty) continue;

      pluginQuestions.add(
        PluginQuestionInfo(
          question: prompt,
          header: title,
          options: pluginOptions,
          multiple: multiple,
          custom: false,
        ),
      );
      metas.add(_QuestionMeta(id: _str(q["id"]), labelToId: labelToId));
    }

    // A malformed/empty question list must not register a pending question: it
    // would block the session awaiting input that can never be answered. Reject
    // the request so the agent can proceed instead of hanging.
    if (pluginQuestions.isEmpty) {
      Log.w("[cursor] cursor/ask_question had no valid questions; rejecting");
      respondError(acpId: request.id, code: -32602, message: "cursor/ask_question: no valid questions");
      return;
    }

    addPendingQuestion(
      acpId: request.id,
      sessionId: sessionId,
      questions: pluginQuestions,
      replyBuilder: (answers) => _buildAskReply(metas: metas, answers: answers),
      resolutionBuilder: null,
    );
  }

  /// A field as a non-empty String, or null if absent/another type. Cursor's
  /// reply shapes are not formally documented, so casts here are fail-soft.
  static String? _str(Object? value) => value is String ? value : null;

  Object _buildAskReply({required List<_QuestionMeta> metas, required List<List<String>> answers}) {
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < metas.length; i++) {
      final selectedLabels = i < answers.length ? answers[i] : const <String>[];
      final ids = selectedLabels.map((label) => metas[i].labelToId[label] ?? label).toList(growable: false);
      out.add({"id": metas[i].id, "selectedOptionIds": ids});
    }
    return {"questions": out};
  }

  void _handleCreatePlan(AcpServerRequest request) {
    final params = request.params;
    // `cursor/create_plan` carries no `sessionId` (only a `toolCallId`), so
    // resolve it from the active turn — otherwise the plan-approval question
    // has no conversation to appear in.
    final sessionId = resolveSessionId(params);
    if (sessionId == null) {
      // No active turn to attribute the plan to, so the plan-approval question
      // would block forever. Reject so the agent proceeds instead of hanging.
      Log.w("[cursor] cursor/create_plan with no resolvable session; rejecting");
      respondError(acpId: request.id, code: -32602, message: "cursor/create_plan: no resolvable session");
      return;
    }
    final name = _str(params["name"]) ?? "Plan";
    final overview = _str(params["overview"]) ?? _str(params["plan"]) ?? "Review the proposed plan.";

    final questions = [
      PluginQuestionInfo(
        question: overview,
        header: name,
        options: const [
          PluginQuestionOption(label: "Accept", description: "", isDefault: false),
          PluginQuestionOption(label: "Reject", description: "", isDefault: false),
        ],
        multiple: false,
        custom: false,
      ),
    ];

    addPendingQuestion(
      acpId: request.id,
      sessionId: sessionId,
      questions: questions,
      replyBuilder: (answers) {
        final accepted = answers.isNotEmpty && answers.first.any((a) => a.toLowerCase() == "accept");
        return {"accepted": accepted};
      },
      resolutionBuilder: null,
    );
  }
}

class _QuestionMeta({required final String? id, required final Map<String, String> labelToId});
