import "dart:async";
import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show approvalToolCallLines;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart" show dropOnError;

import "api/models/codex_correlatable_item_event_dto.dart";
import "api/models/codex_file_change_dto.dart";
import "api/models/codex_mcp_elicitation_dto.dart";
import "api/models/codex_pending_input.dart";
import "api/models/codex_server_request_resolved_dto.dart";
import "api/models/codex_user_input_dto.dart";
import "api/parsers/codex_question_parser.dart";
import "codex_app_server_client.dart";
import "repositories/mappers/codex_form_schema.dart";
import "repositories/mappers/codex_question_mapper.dart";

/// Codex methods that always surface as permission asks.
///
/// These are the JSON-RPC method names codex `app-server` (0.142.0) sends as
/// server-originated requests when it needs the user to allow / deny a
/// destructive action. The bridge drives turns exclusively via the **v2**
/// `turn/start` API, so codex only ever emits the slash-delimited
/// `item/.../requestApproval` names. The deprecated `applyPatchApproval` /
/// `execCommandApproval` requests (emitted only on the legacy
/// `sendUserTurn`/`sendUserMessage` path we never call) are intentionally not
/// handled — an unexpected one returns a soft -32601 rather than routing.
/// Tagged MCP tool-call elicitations are classified from their payload in
/// `_isMcpToolApproval` because that wire method also carries genuine forms.
const Set<String> _permissionMethods = {
  "item/commandExecution/requestApproval",
  _fileChangeMethod,
  "item/permissions/requestApproval",
};

/// Codex methods that we surface as questions (free-form user input or
/// MCP-driven elicitations). These get rendered by mobile as a question
/// prompt rather than the binary allow/deny UI unless an elicitation is
/// explicitly tagged as an MCP tool-call approval.
const Set<String> _questionMethods = {
  // v2 wire names.
  "item/tool/requestUserInput",
  "mcpServer/elicitation/request",
};

/// Asks for a file change that its `item/started` already announced.
const String _fileChangeMethod = "item/fileChange/requestApproval";

/// The subset of [_permissionMethods] a reject carries out as a declined
/// command or file-change item, which the tool tracker can later relabel as
/// the user's choice. The permissions-escalation method is an allow/deny over
/// a profile, not a step, so it is left out.
const Set<String> _refusableCommandMethods = {
  "item/commandExecution/requestApproval",
  _fileChangeMethod,
};

/// The v2 permissions-escalation method. Its response is **not** a decision —
/// it is `{permissions: GrantedPermissionProfile, scope: turn|session}`.
const String _permissionsRequestMethod = "item/permissions/requestApproval";

/// The v2 MCP elicitation method. Its response is `{action: accept|decline|
/// cancel, content?}` rather than an answers map.
const String _elicitationMethod = "mcpServer/elicitation/request";

/// The v2 user-input method. Its response is
/// `{answers: {<questionId>: {answers: [..]}}}`.
const String _userInputMethod = "item/tool/requestUserInput";

const String _elicitationApprovalKindKey = "codex_approval_kind";

enum _ElicitationApprovalKind() {
  mcpToolCall,
  toolSuggestion,
}

sealed class _PendingCodexInput();

sealed class _PendingMcpRequest({
  required final Object codexId,
  required final String sessionId,
  required final String title,
  required final String message,
  required final ApprovalResponder respond,
}) extends _PendingCodexInput;

final class _PendingMcpForm({
  required super.codexId,
  required super.sessionId,
  required super.title,
  required super.message,
  required super.respond,
  required final CodexFormSchema schema,
}) extends _PendingMcpRequest;

final class _PendingMcpExternalAction({
  required super.codexId,
  required super.sessionId,
  required super.title,
  required super.message,
  required super.respond,
  required final String authorizationUrl,
}) extends _PendingMcpRequest;

// COMPATIBILITY 2026-10-15 (v1.9.2): v1.9.1 clients need cancel-only notices.
// Remove when supported production clients all consume typed forms/external actions.
const _mcpNotice = PluginQuestionInfo(
  header: "MCP request",
  question: "Open this native request in an updated Sesori client, or cancel it.",
  options: [PluginQuestionOption(label: "Cancel", description: "Cancel this native request.", isDefault: false)],
  multiple: false,
  custom: false,
);

final class _PendingApproval({
  required final Object codexId,
  required final String method,
  required final Map<String, dynamic> params,
  required final ApprovalResponder respond,
  required final ApprovalErrorResponder respondError,
}) extends _PendingCodexInput;

final class _PendingAsyncQuestion({
  required final String sessionId,
  required final List<PluginQuestionInfo> questions,
  required final AsyncQuestionResponder respond,
  required final CodexQuestionMapper mapper,
}) extends _PendingCodexInput {
  Future<void> answer({required List<List<String>> answers}) => respond(
    sessionId: sessionId,
    text: mapper.asyncAnswerText(questions: questions, answers: answers),
  );
}

final class _PendingUserInput({
  required final Object codexId,
  required final CodexUserInputParamsDto input,
  required final ApprovalResponder respond,
  required final ApprovalErrorResponder respondError,
}) extends _PendingCodexInput;

/// Per-request reply functions injected at construction time so the
/// registry stays decoupled from [CodexAppServerClient].
typedef ApprovalResponder = void Function(Object id, Object? result);
typedef ApprovalErrorResponder = void Function(Object id, int code, String message);
typedef AsyncQuestionResponder = Future<void> Function({required String sessionId, required String text});
typedef PendingInputScopeResolver = ({String displaySessionId, List<String> sourceSessionIds}) Function({
  required String sessionId,
});

void _resolveCodexPermission({required _PendingCodexInput payload, required PluginPermissionReply reply}) {
  if (payload is! _PendingApproval) throw StateError("Only an approval payload takes a permission reply");
  payload.respond(payload.codexId, ApprovalRegistry._permissionResponse(entry: payload, reply: reply));
}

FutureOr<PendingQuestionReplyOutcome> _resolveCodexQuestion({
  required _PendingCodexInput payload,
  required List<List<String>> answers,
}) {
  switch (payload) {
    case _PendingMcpRequest():
      payload.respond(payload.codexId, const {"action": "cancel"});
      return PendingQuestionReplyOutcome.rejected;
    case _PendingApproval():
      throw StateError("Permission payload cannot be a question");
    case _PendingAsyncQuestion():
      return payload.answer(answers: answers).then((_) => PendingQuestionReplyOutcome.replied);
    case _PendingUserInput():
      final questions = payload.input.questions;
      payload.respond(payload.codexId, {
        "answers": {
          for (var i = 0; i < questions.length; i++)
            questions[i].id: {"answers": i < answers.length ? answers[i] : const <String>[]},
        },
      });
      return PendingQuestionReplyOutcome.replied;
  }
}

FutureOr<void> _rejectCodexQuestion({
  required _PendingCodexInput payload,
}) {
  switch (payload) {
    case _PendingMcpRequest():
      payload.respond(payload.codexId, const {"action": "cancel"});
    case _PendingAsyncQuestion():
      return payload.answer(answers: const []);
    case _PendingUserInput():
      payload.respondError(payload.codexId, -32603, "user rejected");
    case _PendingApproval():
      if (payload.method == _elicitationMethod) {
        payload.respond(payload.codexId, const {"action": "decline"});
      } else {
        payload.respondError(payload.codexId, -32603, "user rejected");
      }
  }
}

void _cancelCodexPending({required _PendingCodexInput payload, required PendingCancellationReason reason}) {
  switch (payload) {
    case _PendingAsyncQuestion():
      // Async questions have no suspended server request. Teardown only retires
      // their local card; it must not start a new turn to send a cancellation.
      return;
    case _PendingMcpRequest():
      payload.respond(payload.codexId, const {"action": "cancel"});
    case _PendingUserInput():
      payload.respondError(payload.codexId, -32000, _cancellationMessage(reason: reason));
    case _PendingApproval():
      if (_permissionMethods.contains(payload.method) ||
          payload.method == _elicitationMethod && ApprovalRegistry._isMcpToolApproval(params: payload.params)) {
        payload.respond(
          payload.codexId,
          ApprovalRegistry._permissionResponse(entry: payload, reply: PluginPermissionReply.reject),
        );
      } else if (payload.method == _elicitationMethod) {
        payload.respond(payload.codexId, const {"action": "cancel"});
      } else {
        payload.respondError(payload.codexId, -32000, _cancellationMessage(reason: reason));
      }
  }
}

String _cancellationMessage({required PendingCancellationReason reason}) => switch (reason) {
  PendingCancellationReason.sessionCancelled => "thread closed",
  PendingCancellationReason.disposed => "bridge dispose",
};

/// Routes codex server-originated approval requests to the bridge SSE
/// stream and answers them when the bridge consumer replies.
///
/// Subscribe with [attach]. Detach + free pending state with [dispose].
class ApprovalRegistry({
  required super.emit,
  required final ApprovalResponder _respond,
  required final ApprovalErrorResponder _respondError,
  required final PendingInputScopeResolver _resolvePendingInputScope,
  required final AsyncQuestionResponder _sendAsyncAnswer,
  required final CodexQuestionParser _questionParser,
  required final CodexQuestionMapper _questionMapper,
  required super.idGenerator,
}) extends PendingPermissionRegistry<CodexPendingInput, _PendingCodexInput> {
  final Map<String, String> _nativeTurnIdByPendingId = {};

  /// The file changes that have not ended, by thread and item id: an approval
  /// request carries only the ids.
  final Map<(String threadId, String itemId), List<CodexFileChangeEntryDto>> _fileChanges = {};

  this
    : super(
        logContext: "[codex]",
        resolvePermission: _resolveCodexPermission,
        resolveQuestion: _resolveCodexQuestion,
        rejectQuestion: _rejectCodexQuestion,
        cancelPending: _cancelCodexPending,
      );

  @override
  void handleRequest(CodexPendingInput input) {
    switch (input) {
      case CodexPendingRequest(:final request):
        dropOnError(
          operation: "reading a Codex request",
          handle: () => _handleServerRequest(request: request),
          answerDropped: () => _respondError(request.id, -32602, "The bridge could not read this request."),
        );
      case CodexPendingNotification(:final notification):
        _handleNotification(notification: notification);
    }
  }

  void _handleServerRequest({required CodexServerRequest request}) {
    final method = request.method;
    final isMcpToolApproval = method == _elicitationMethod && _isMcpToolApproval(params: request.params);
    if (method == _elicitationMethod && !isMcpToolApproval) {
      _handleMcpRequest(request: request);
      return;
    }
    final isPermission = _permissionMethods.contains(method) || isMcpToolApproval;
    final isQuestion = _questionMethods.contains(method) && !isMcpToolApproval;
    if (!isPermission && !isQuestion) {
      // Don't recognise — return a soft error so codex doesn't hang.
      _respondError(request.id, -32601, "method not handled by bridge: $method");
      return;
    }

    final sessionId = _extractSessionId(params: request.params);
    if (sessionId == null) {
      // Every v2 approval and input request names its thread; one without a
      // thread has no session to surface in.
      _respondError(request.id, -32602, "$method carries no threadId");
      return;
    }
    final entry = _PendingApproval(
      codexId: request.id,
      method: method,
      params: request.params,
      respond: _respond,
      respondError: _respondError,
    );
    final displaySessionId = _resolvePendingInputScope(sessionId: sessionId).displaySessionId;

    final nativeTurnId = _extractNativeTurnId(params: request.params);
    final String pendingId;
    if (isPermission) {
      final allowAlways = _allowsAlways(entry: entry);
      pendingId = registerPendingPermission(
        payload: entry,
        sessionId: sessionId,
        displaySessionId: displaySessionId,
        tool: _toolHintFor(method: method, params: entry.params),
        description: _permissionDescriptionFor(entry: entry),
        allowAlways: allowAlways,
      );
    } else if (method == _userInputMethod) {
      final input = _questionParser.parseUserInput(params: request.params);
      if (input.questions.any((question) => question.isSecret)) {
        _respondError(request.id, -32602, "Secret question input is not supported by Sesori.");
        emitEvent(
          event: BridgeSseFormDeclined(
            sessionID: displaySessionId,
            serverName: null,
            reason: PluginFormDeclineReason.secret,
          ),
        );
        return;
      }
      pendingId = registerPendingQuestion(
        interactionKind: PluginQuestionInteractionKind.question,
        payload: _PendingUserInput(codexId: request.id, input: input, respond: _respond, respondError: _respondError),
        sessionId: sessionId,
        displaySessionId: displaySessionId,
        questions: _questionMapper.mapUserInput(request: input),
      );
    } else {
      throw StateError("Unclassified native input method: $method");
    }
    if (nativeTurnId != null) {
      _nativeTurnIdByPendingId[pendingId] = nativeTurnId;
    }
  }

  void _handleMcpRequest({required CodexServerRequest request}) {
    try {
      final input = _questionParser.parseMcpElicitation(params: request.params);
      final message = input.message;
      if (input.threadId.isEmpty || input.serverName.isEmpty || message == null) {
        throw const FormatException("Missing MCP request identity or message");
      }
      final _PendingMcpRequest payload;
      final PluginQuestionInteractionKind kind;
      switch (input.mode) {
        case CodexMcpElicitationMode.form:
          final schema = CodexFormSchema.parse(schema: input.requestedSchema);
          if (schema == null) throw const FormatException("Unsupported MCP form schema");
          payload = _PendingMcpForm(
            codexId: request.id,
            sessionId: input.threadId,
            title: input.serverName,
            message: message,
            respond: _respond,
            schema: schema,
          );
          kind = PluginQuestionInteractionKind.form;
        case CodexMcpElicitationMode.url:
          final url = input.url;
          final elicitationId = input.elicitationId;
          if (url == null || url.isEmpty || elicitationId == null || elicitationId.isEmpty) {
            throw const FormatException("Missing MCP external action");
          }
          payload = _PendingMcpExternalAction(
            codexId: request.id,
            sessionId: input.threadId,
            title: input.serverName,
            message: message,
            respond: _respond,
            authorizationUrl: url,
          );
          kind = PluginQuestionInteractionKind.externalAction;
        case CodexMcpElicitationMode.unknown:
          throw const FormatException("Unsupported MCP request mode");
      }
      final id = registerPendingQuestion(
        interactionKind: kind,
        payload: payload,
        sessionId: input.threadId,
        displaySessionId: _resolvePendingInputScope(sessionId: input.threadId).displaySessionId,
        questions: const [_mcpNotice],
      );
      final turnId = _extractNativeTurnId(params: request.params);
      if (turnId != null) _nativeTurnIdByPendingId[id] = turnId;
    } on Object {
      final reason = PluginFormDeclineReason.ofSchema(schema: request.params["requestedSchema"]);
      // The error can quote the form.
      Log.w("[codex] declined MCP request ${request.id}: ${reason.name}");
      _respond(request.id, const {"action": "decline"});
      final sessionId = _extractSessionId(params: request.params);
      if (sessionId == null) return;
      emitEvent(
        event: BridgeSseFormDeclined(
          sessionID: _resolvePendingInputScope(sessionId: sessionId).displaySessionId,
          serverName: switch (request.params["serverName"]) {
            final String name when name.isNotEmpty => name,
            _ => null,
          },
          reason: reason,
        ),
      );
    }
  }

  List<PluginPendingForm> pendingFormsForSession({required String sessionId}) => [
    for (final source in _resolvePendingInputScope(sessionId: sessionId).sourceSessionIds)
      for (final snapshot in pendingForSession(sessionId: source))
        if (pendingQuestionPayload(requestId: snapshot.id) case final _PendingMcpForm form)
          PluginPendingForm(
            id: snapshot.id,
            sessionID: source,
            displaySessionId: _resolvePendingInputScope(sessionId: sessionId).displaySessionId,
            title: form.title,
            message: form.message,
            fields: form.schema.fields,
          ),
  ];

  List<PluginPendingExternalAction> pendingExternalActionsForSession({required String sessionId}) => [
    for (final source in _resolvePendingInputScope(sessionId: sessionId).sourceSessionIds)
      for (final snapshot in pendingForSession(sessionId: source))
        if (pendingQuestionPayload(requestId: snapshot.id) case final _PendingMcpExternalAction action)
          PluginPendingExternalAction(
            id: snapshot.id,
            sessionID: source,
            displaySessionId: _resolvePendingInputScope(sessionId: sessionId).displaySessionId,
            title: action.title,
            message: action.message,
            authorizationUrl: action.authorizationUrl,
            purpose: PluginExternalActionPurpose.authorization,
            choices: PluginExternalActionChoice.values,
          ),
  ];

  PluginFormSubmissionResult replyForm({
    required String requestId,
    required String sessionId,
    required Map<String, PluginFormValue> values,
  }) {
    final payload = pendingQuestionPayload(requestId: requestId);
    if (payload is! _PendingMcpForm || payload.sessionId != sessionId) return const PluginFormAlreadySettled();
    final errors = payload.schema.validate(values: values);
    if (errors.isNotEmpty) return PluginFormValidationFailed(fieldErrors: errors);
    payload.respond(payload.codexId, {"action": "accept", "content": payload.schema.encode(values: values)});
    _settleMcp(requestId: requestId, outcome: PendingQuestionReplyOutcome.replied);
    return const PluginFormAccepted();
  }

  PluginFormDismissalResult declineForm({
    required String requestId,
    required String sessionId,
    required PluginFormDismissalChoice choice,
  }) {
    final payload = pendingQuestionPayload(requestId: requestId);
    if (payload is! _PendingMcpForm || payload.sessionId != sessionId) return PluginFormDismissalResult.alreadySettled;
    payload.respond(payload.codexId, {"action": choice.name});
    _settleMcp(requestId: requestId, outcome: PendingQuestionReplyOutcome.rejected);
    return PluginFormDismissalResult.accepted;
  }

  PluginExternalActionReply replyExternalAction({
    required String requestId,
    required String sessionId,
    required PluginExternalActionChoice choice,
  }) {
    final payload = pendingQuestionPayload(requestId: requestId);
    if (payload is! _PendingMcpExternalAction || payload.sessionId != sessionId) {
      return PluginExternalActionReply.alreadySettled;
    }
    payload.respond(payload.codexId, {"action": choice.name});
    _settleMcp(
      requestId: requestId,
      outcome: choice == PluginExternalActionChoice.accept
          ? PendingQuestionReplyOutcome.replied
          : PendingQuestionReplyOutcome.rejected,
    );
    return PluginExternalActionReply.accepted;
  }

  void _settleMcp({required String requestId, required PendingQuestionReplyOutcome outcome}) {
    settlePendingQuestion(requestId: requestId, outcome: outcome);
    _nativeTurnIdByPendingId.remove(requestId);
  }

  bool isTypedMcpRequest({required String requestId}) =>
      pendingQuestionPayload(requestId: requestId) is _PendingMcpRequest;

  bool cancelLegacyMcpRequest({required String requestId, required String? sessionId}) {
    final payload = pendingQuestionPayload(requestId: requestId);
    if (payload is! _PendingMcpRequest || payload.sessionId != sessionId) return false;
    payload.respond(payload.codexId, const {"action": "cancel"});
    _settleMcp(requestId: requestId, outcome: PendingQuestionReplyOutcome.rejected);
    return true;
  }

  /// Exact native turn carried by current server-request input for [sessionId].
  /// Returns null when metadata is absent or current inputs disagree.
  String? pendingNativeTurnIdForSession({required String sessionId}) {
    final turnIds = {
      for (final pendingId in _pendingIdsForSession(sessionId: sessionId)) ?_nativeTurnIdByPendingId[pendingId],
    };
    return turnIds.length == 1 ? turnIds.single : null;
  }

  @override
  void cancelForSession({required String sessionId}) {
    final pendingIds = _pendingIdsForSession(sessionId: sessionId);
    super.cancelForSession(sessionId: sessionId);
    _nativeTurnIdByPendingId.removeWhere((pendingId, _) => pendingIds.contains(pendingId));
  }

  @override
  bool replyPermission({required String requestId, required PluginPermissionReply reply}) {
    final replied = super.replyPermission(requestId: requestId, reply: reply);
    if (replied) _nativeTurnIdByPendingId.remove(requestId);
    return replied;
  }

  /// The command or file-change item the user refused by rejecting its
  /// approval card, so the tracker can show the step was the user's choice
  /// rather than Codex's own failure. Null for anything but a reject of a
  /// command or file-change approval that names its item. Read this BEFORE
  /// [replyPermission] settles and forgets the pending entry.
  ({String threadId, String itemId})? refusedCommandItem({
    required String requestId,
    required PluginPermissionReply reply,
  }) {
    if (reply != PluginPermissionReply.reject) return null;
    final payload = pendingPermissionPayload(requestId: requestId);
    if (payload is! _PendingApproval) return null;
    if (!_refusableCommandMethods.contains(payload.method)) return null;
    final threadId = _extractSessionId(params: payload.params);
    final itemId = payload.params["itemId"];
    if (threadId == null || itemId is! String || itemId.isEmpty) return null;
    return (threadId: threadId, itemId: itemId);
  }

  @override
  Future<bool> replyQuestion({required String requestId, required List<List<String>> answers}) async {
    final replied = await super.replyQuestion(requestId: requestId, answers: answers);
    if (replied) _nativeTurnIdByPendingId.remove(requestId);
    return replied;
  }

  @override
  Future<bool> rejectQuestion({required String requestId}) async {
    final rejected = await super.rejectQuestion(requestId: requestId);
    if (rejected) _nativeTurnIdByPendingId.remove(requestId);
    return rejected;
  }

  @override
  Future<void> dispose() async {
    await super.dispose();
    _nativeTurnIdByPendingId.clear();
    _fileChanges.clear();
  }

  /// Notes the files of [change] for the approval request that may follow it.
  void followFileChange({required CodexFileChangeEventDto change}) {
    final key = (change.threadId, change.itemId);
    switch (change.lifecycle) {
      case CodexCorrelatableItemLifecycle.started:
        _fileChanges[key] = change.changes;
        for (final entry in change.changes) {
          if (entry.kind case CodexFileChangeUnknown(:final type)) Log.w("[codex] unknown file change kind: $type");
        }
      case CodexCorrelatableItemLifecycle.completed:
        _fileChanges.remove(key);
    }
  }

  Set<String> _pendingIdsForSession({required String sessionId}) => {
    ...pendingPermissionsForSession(sessionId: sessionId).map((pending) => pending.id),
    ...pendingForSession(sessionId: sessionId).map((pending) => pending.id),
  };

  /// `request_user_input_async` is delivered as an assistant message, not a
  /// server request. Both forms share the existing pending-question surface.
  void _handleNotification({required CodexServerNotification notification}) {
    if (notification.method == "serverRequest/resolved") {
      final CodexServerRequestResolvedDto resolved;
      try {
        resolved = CodexServerRequestResolvedDto.fromJson(notification.params);
      } on Object catch (error, stackTrace) {
        // The card stays until stop, close, delete or archive, as before.
        Log.w("[codex] failed to decode serverRequest/resolved", error, stackTrace);
        return;
      }
      _withdrawResolvedRequest(requestId: resolved.requestId);
      return;
    }
    final request = _questionParser.parseAsyncQuestion(notification: notification);
    if (request != null) {
      final questions = _questionMapper.mapAsyncQuestions(questions: request.questions);
      registerPendingQuestion(
        interactionKind: PluginQuestionInteractionKind.question,
        payload: _PendingAsyncQuestion(
          sessionId: request.threadId,
          questions: questions,
          respond: _sendAsyncAnswer,
          mapper: _questionMapper,
        ),
        sessionId: request.threadId,
        displaySessionId: _resolvePendingInputScope(sessionId: request.threadId).displaySessionId,
        questions: questions,
      );
    }
  }

  /// Codex announces every settled server request, including one answered in
  /// another client or abandoned by an interrupted turn. A request the bridge
  /// answered itself is already gone, so only a withdrawn one still matches.
  /// The id is a JSON-RPC id (int or string) and is compared exactly.
  void _withdrawResolvedRequest({required Object requestId}) {
    final withdrawn = withdrawWhere(
      matches: (payload) => switch (payload) {
        _PendingApproval(:final codexId) ||
        _PendingUserInput(:final codexId) ||
        _PendingMcpRequest(:final codexId) => codexId == requestId,
        _PendingAsyncQuestion() => false,
      },
    );
    withdrawn.forEach(_nativeTurnIdByPendingId.remove);
  }

  List<PluginPendingQuestion> pendingQuestionsForSessionTree({required String sessionId}) {
    final scope = _resolvePendingInputScope(sessionId: sessionId);
    return [
      for (final sourceSessionId in scope.sourceSessionIds)
        for (final question in pendingForSession(sessionId: sourceSessionId))
          question.copyWith(displaySessionId: scope.displaySessionId),
    ];
  }

  List<PluginPendingPermission> pendingPermissionsForSessionTree({required String sessionId}) {
    final scope = _resolvePendingInputScope(sessionId: sessionId);
    return [
      for (final sourceSessionId in scope.sourceSessionIds)
        for (final permission in pendingPermissionsForSession(sessionId: sourceSessionId))
          permission.copyWith(displaySessionId: scope.displaySessionId),
    ];
  }

  bool _allowsAlways({required _PendingApproval entry}) {
    if (entry.method != _elicitationMethod) return true;
    final persist = _asMap(value: entry.params["_meta"])?["persist"];
    return persist is List && persist.contains("always");
  }

  /// Human-readable description for a permission ask, shared by the
  /// `PermissionAsked` event and the pending-permission snapshot so the two
  /// never drift.
  ///
  /// A command approval always shows the exact command (and its working
  /// directory and extra access when codex sends them) ahead of codex's reason: the user must
  /// see what they are approving. The command goes in an indented Markdown
  /// code block so the client renders it verbatim, line breaks included, and
  /// its first line still summarises the request in single-line surfaces. A file
  /// change shows its files the same way, a request for more access what it asks
  /// for, and an added server's tool its arguments.
  String _permissionDescriptionFor({required _PendingApproval entry}) {
    final reason = switch (entry.params["reason"]) {
      null => null,
      final String reason => reason,
      _ => throw const FormatException("Codex approval reason is not a string"),
    };
    if (entry.method == _fileChangeMethod) {
      return [
        _changedFiles(params: entry.params),
        if (reason != null && reason.trim().isNotEmpty) "Codex's reason: ${markdownWords(text: reason)}",
      ].join("\n\n");
    }
    if (entry.method == _permissionsRequestMethod) {
      final access = _requestedAccess(requested: entry.params["permissions"]);
      return [
        access ?? "Codex didn't say which access it wants",
        if (reason != null && reason.trim().isNotEmpty) "Codex's reason: ${markdownWords(text: reason)}",
        if (access != null) _accessLasts,
      ].join("\n\n");
    }
    if (_serverToolLines(params: entry.params) case final lines?) {
      final message = entry.params["message"];
      return [
        if (message is String && message.trim().isNotEmpty) markdownWords(text: message),
        // Ahead of the arguments, which can be long enough to scroll.
        if (_allowsAlways(entry: entry) && _isAddedServer(name: entry.params["serverName"])) _alwaysLasts,
        markdownCodeBlock(text: lines.join("\n")),
      ].join("\n\n");
    }
    final command = entry.params["command"];
    if (command is! String || command.trim().isEmpty) {
      return markdownCodeBlock(
        text: reason ?? _descriptionFallback(method: entry.method, params: entry.params),
      );
    }
    final cwd = entry.params["cwd"];
    final access = _requestedAccess(requested: entry.params["additionalPermissions"]);
    return [
      markdownCodeBlock(text: command),
      if (cwd is String && cwd.isNotEmpty) "Working directory: ${_markdownCodeSpan(text: _oneLine(text: cwd))}",
      // Given to this command only, so it needs no word on how long it lasts.
      ?access,
      if (reason != null && reason.trim().isNotEmpty) "Codex's reason: ${markdownWords(text: reason)}",
    ].join("\n\n");
  }

  /// [text] with its line breaks and tabs written out too: a blank line would
  /// end the code span.
  static String _oneLine({required String text}) =>
      visibleText(text: text).replaceAll("\n", "⟨U+000A⟩").replaceAll("\t", "⟨U+0009⟩");

  /// Every file the change of [params] touches and what happens to it, one per
  /// line. A kind this bridge doesn't know leaves only the path. Says so when
  /// Codex didn't name them all.
  String _changedFiles({required Map<String, dynamic> params}) {
    final changes = switch (params) {
      {"threadId": final String threadId, "itemId": final String itemId} => _fileChanges[(threadId, itemId)],
      _ => null,
    };
    final files = [
      for (final CodexFileChangeEntryDto(:path, :kind, :diff) in changes ?? const <CodexFileChangeEntryDto>[])
        if (path != null && path.isNotEmpty)
          switch (kind) {
            CodexFileChangeAdd() => "Create: ${_oneLine(text: path)}",
            CodexFileChangeDelete() => "Delete: ${_oneLine(text: path)}",
            CodexFileChangeUpdate(movePath: null) => "Edit: ${_oneLine(text: path)}",
            CodexFileChangeUpdate(:final String movePath) =>
              "${_isOnlyMove(diff: diff, movePath: movePath) ? "Move" : "Move and edit"}: ${_oneLine(text: path)} → ${_oneLine(text: movePath)}",
            CodexFileChangeUnknown() => _oneLine(text: path),
          },
    ];
    final named = markdownCodeBlock(text: files.join("\n"));
    if (files.isNotEmpty && files.length == changes?.length) return named;
    const unknown = "Codex didn't say which files it wants to change";
    return files.isEmpty ? unknown : "$unknown\n\nFiles it named:\n\n$named";
  }

  /// Whether [diff] changes no content. Codex adds the target to the diff of
  /// every move.
  static bool _isOnlyMove({required String? diff, required String movePath}) =>
      diff == null || diff.replaceFirst("Moved to: $movePath", "").trim().isEmpty;

  /// Matches the scopes that [_permissionResponse] answers with. Codex keeps the
  /// longer one in memory, and the bridge releases a chat that is idle.
  static const String _accessLasts =
      "This lasts until Codex finishes its answer. "
      "Always approve keeps it until this chat has been idle for a while or Codex restarts.";

  /// What an access request asks for: a sentence, then every folder and file as
  /// a code block. An entry without a wording is shown as Codex sent it. Null when it
  /// asks for nothing.
  static String? _requestedAccess({required Object? requested}) {
    final (:network, :fileSystem) = switch (requested) {
      final Map<String, dynamic> profile => (network: profile["network"], fileSystem: profile["fileSystem"]),
      _ => (network: null, fileSystem: null),
    };
    final internet = network is Map<String, dynamic> && network["enabled"] == true;
    final read = <String>[];
    final write = <String>[];
    final other = <String>[];
    if (fileSystem is Map<String, dynamic>) {
      // `read` and `write` repeat the plain paths of `entries`.
      final entries = switch (fileSystem["entries"]) {
        final List<dynamic> entries => entries,
        _ => [
          for (final access in const ["read", "write"])
            if (fileSystem[access] case final List<dynamic> paths)
              for (final path in paths)
                {
                  "path": {"type": "path", "path": path},
                  "access": access,
                },
        ],
      };
      for (final entry in entries) {
        switch (entry) {
          case {"access": "read", "path": {"type": "path", "path": final String path}}:
            read.add(path);
          case {"access": "write", "path": {"type": "path", "path": final String path}}:
            write.add(path);
          default:
            other.add(jsonEncode(entry));
        }
      }
    }
    String places({required List<String> paths}) =>
        paths.length == 1 ? _markdownCodeSpan(text: _oneLine(text: paths.single)) : "${paths.length} places";
    final wishes = [
      if (internet) "access to the internet",
      if (read.isNotEmpty) "to read ${places(paths: read)}",
      if (write.isNotEmpty) "to write in ${places(paths: write)}",
      if (other.isNotEmpty) "more access",
    ];
    if (wishes.isEmpty) return null;
    final last = wishes.removeLast();
    return [
      "Codex wants ${wishes.isEmpty ? last : "${wishes.join(", ")} and $last"}",
      if (read.isNotEmpty || write.isNotEmpty || other.isNotEmpty)
        markdownCodeBlock(
          text: [
            if (internet) "Internet",
            for (final path in read) "Read: ${_oneLine(text: path)}",
            // Codex lets what it may write be read too.
            for (final path in write) "Read and write: ${_oneLine(text: path)}",
            ...other,
          ].join("\n"),
        ),
    ].join("\n\n");
  }

  /// Wraps [text] in a Markdown code span whose backtick fence is longer than
  /// any backtick run inside it, so the text renders literally.
  static String _markdownCodeSpan({required String text}) {
    final longestRun = RegExp("`+").allMatches(text).fold(0, (longest, match) {
      final run = match.end - match.start;
      return run > longest ? run : longest;
    });
    final fence = "`" * (longestRun + 1);
    return longestRun == 0 ? "$fence$text$fence" : "$fence $text $fence";
  }

  /// Builds the JSON-RPC result payload for a permission reply, keyed by the
  /// request's wire method:
  ///   - command/file change   → `{decision: accept|acceptForSession|decline}`
  ///   - permissions request    → `{permissions: GrantedPermissionProfile, scope}`
  ///   - MCP tool approval      → `{action, content, _meta}`
  static Map<String, dynamic> _permissionResponse({
    required _PendingApproval entry,
    required PluginPermissionReply reply,
  }) {
    if (entry.method == _elicitationMethod) {
      return switch (reply) {
        PluginPermissionReply.once => const {
          "action": "accept",
          "content": null,
          "_meta": null,
        },
        PluginPermissionReply.always => const {
          "action": "accept",
          "content": null,
          "_meta": {"persist": "always"},
        },
        PluginPermissionReply.reject => const {
          "action": "decline",
          "content": null,
          "_meta": null,
        },
      };
    }

    if (entry.method == _permissionsRequestMethod) {
      // Grant the requested profile on approve (turn- or session-scoped);
      // grant nothing on reject. RequestPermissionProfile and
      // GrantedPermissionProfile share the `{fileSystem?, network?}` shape, so
      // echoing the requested profile back is a faithful "grant exactly what
      // was asked".
      final requested = entry.params["permissions"];
      return switch (reply) {
        PluginPermissionReply.once => {
          "permissions": requested ?? const <String, dynamic>{},
          "scope": "turn",
        },
        PluginPermissionReply.always => {
          "permissions": requested ?? const <String, dynamic>{},
          "scope": "session",
        },
        PluginPermissionReply.reject => const {
          "permissions": <String, dynamic>{},
          "scope": "turn",
        },
      };
    }

    // Every remaining permission method is a v2 command/file-change approval
    // (CommandExecutionApprovalDecision / FileChangeApprovalDecision).
    final decision = switch (reply) {
      PluginPermissionReply.once => "accept",
      PluginPermissionReply.always => "acceptForSession",
      // `decline` lets the agent continue the turn; `cancel` would also
      // interrupt the whole turn, which is more than a single deny implies.
      PluginPermissionReply.reject => "decline",
    };
    return {"decision": decision};
  }

  String _toolHintFor({required String method, required Map<String, dynamic> params}) {
    return switch (method) {
      _fileChangeMethod => "patch",
      "item/commandExecution/requestApproval" => "exec",
      "item/permissions/requestApproval" => "permissions",
      _ => switch (_serverToolLines(params: params)) {
        [final name, ...] => _oneLine(text: name),
        _ => method,
      },
    };
  }

  /// What Codex does with the "always" that [_allowsAlways] looks for.
  static const String _alwaysLasts =
      "Always approve lets Codex use this tool in every chat without asking, "
      "until you remove it in Codex's settings (config.toml).";

  /// Whether [name] is a server the user added, not Codex's own for its apps.
  static bool _isAddedServer({required Object? name}) => name is String && name.isNotEmpty && name != "codex_apps";

  /// An added server's tool, then its arguments, or null when [params] name no
  /// such tool.
  static List<String>? _serverToolLines({required Map<String, dynamic> params}) {
    final meta = _asMap(value: params["_meta"]);
    if (meta?["tool_name"] case final String tool when tool.isNotEmpty) {
      final server = params["serverName"];
      return approvalToolCallLines(
        server: server is String && server.isNotEmpty ? server : null,
        tool: tool,
        arguments: _asMap(value: meta?["tool_params"]) ?? const {},
      );
    }
    return null;
  }

  String _descriptionFallback({required String method, required Map<String, dynamic> params}) {
    // Reached only without a command or reason.
    final message = params["message"];
    if (message is String && message.isNotEmpty) return message;
    return method;
  }

  static bool _isMcpToolApproval({required Map<String, dynamic> params}) {
    if (params["mode"] != "form") return false;
    final meta = _asMap(value: params["_meta"]);
    if (_parseElicitationApprovalKind(
          raw: meta?[_elicitationApprovalKindKey],
        ) !=
        _ElicitationApprovalKind.mcpToolCall) {
      return false;
    }
    if (!params.containsKey("requestedSchema")) return false;
    final rawSchema = params["requestedSchema"];
    if (rawSchema == null) return true;
    final schema = _asMap(value: rawSchema);
    if (schema?["type"] != "object") return false;
    final properties = _asMap(value: schema?["properties"]);
    return properties != null && properties.isEmpty;
  }

  static _ElicitationApprovalKind? _parseElicitationApprovalKind({required Object? raw}) {
    return switch (raw) {
      "mcp_tool_call" => _ElicitationApprovalKind.mcpToolCall,
      "tool_suggestion" => _ElicitationApprovalKind.toolSuggestion,
      _ => null,
    };
  }

  String? _extractSessionId({required Map<String, dynamic> params}) {
    // v2 approvals carry the owning thread as `threadId`.
    final thread = params["threadId"];
    if (thread is String && thread.isNotEmpty) return thread;
    return null;
  }

  String? _extractNativeTurnId({required Map<String, dynamic> params}) {
    final turnId = params["turnId"];
    if (turnId is! String) return null;
    final trimmed = turnId.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static Map<String, dynamic>? _asMap({required Object? value}) {
    if (value is Map) return value.cast<String, dynamic>();
    return null;
  }
}
