import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "api/deepseek_acp_api.dart";
import "api/models/deepseek_protocol_dto.dart";

class DeepSeekApprovalRegistry({
  required AcpStdioClient client,
  required super.emit,
  required final DeepSeekAcpApi api,
  required super.idGenerator,
  required super.activeSessionResolver,
}) extends AcpApprovalRegistry {
  this
    : super(
        respond: (id, result) => client.respondToServerRequest(id: id, result: result),
        respondError: (id, code, message) =>
            client.respondToServerRequestWithError(id: id, code: code, message: message),
      );

  /// What each step that has not ended does, by session and step id. Null when
  /// the step doesn't say, or when two of them share an id.
  final Map<(String sessionId, String toolCallId), ({String kind, String subject})?> _steps = {};

  /// Notes the steps that approvals are about: DeepSeek's approval request
  /// carries only a step id, and always comes after the step itself.
  void followSessionUpdate({required Map<String, dynamic> params}) {
    if (params case {
      "sessionId": final String sessionId,
      "update": final Map<dynamic, dynamic> update,
    }) {
      if (update["toolCallId"] case final String toolCallId) {
        final key = (sessionId, toolCallId);
        if (update["sessionUpdate"] == "tool_call") {
          final step = _stepOf(update: update);
          _steps[key] = _steps.containsKey(key) && _steps[key] != step ? null : step;
        } else if (update["status"] case "completed" || "failed") {
          _steps.remove(key);
        }
      }
    }
  }

  /// Only these calls ask for approval. A shell call is titled with its whole
  /// command; a code program is an `execute` call too, but titled with a
  /// description. A file call is titled with its file, except a patch, which
  /// has its files in `locations`.
  static ({String kind, String subject})? _stepOf({required Map<dynamic, dynamic> update}) => switch (update) {
    {"title": final String title} when title.trim().isEmpty => null,
    {"kind": "execute", "title": final String title} when (update["rawInput"] ?? title) == title => (
      kind: "execute",
      subject: title,
    ),
    {"kind": final String kind && ("read" || "edit"), "title": final String title} => (
      kind: kind,
      subject: [
        title,
        if (update["locations"] case final List<dynamic> locations)
          for (final location in locations)
            if (location case {"path": final String path} when !title.contains(path)) path,
      ].join("\n"),
    ),
    _ => null,
  };

  /// Adds what the step does to the request.
  @override
  void handleRequest(AcpServerRequest request) {
    if (request.method == AcpMethods.sessionRequestPermission) {
      if (request.params
          case {
            "toolCall": {"toolCallId": final String toolCallId} && final Map<dynamic, dynamic> toolCall,
          }
          when toolCall["title"] == null) {
        final step = _steps[(resolveSessionId(request.params), toolCallId)];
        return super.handleRequest(
          AcpServerRequest(
            id: request.id,
            method: request.method,
            params: {
              ...request.params,
              "toolCall": {
                ...toolCall,
                "kind": ?step?.kind,
                "title": step?.subject ?? "DeepSeek didn't say what it wants to run",
              },
            },
          ),
        );
      }
    }
    super.handleRequest(request);
  }

  /// Adapter 0.3.2 says which sandbox the step asks for, and DeepSeek's reason
  /// for it. When that can't be read, the approval still shows the step.
  @override
  String permissionDescription({required String description, required Map<String, dynamic> params}) {
    final DeepSeekSandboxEscalationDto? escalation;
    try {
      escalation = api.parseSandboxEscalation(params);
    } on Object catch (error, stack) {
      Log.w("[deepseek] invalid sandbox escalation in a permission request", error, stack);
      return description;
    }
    if (escalation == null) return description;
    final String? sandbox;
    switch (escalation.mode) {
      case DeepSeekSandboxMode.dangerFullAccess:
        sandbox = "Runs outside DeepSeek's sandbox.";
      case DeepSeekSandboxMode.readOnly || DeepSeekSandboxMode.workspaceWrite:
        sandbox = null;
      case DeepSeekSandboxMode.unknown:
        Log.w("[deepseek] a permission request names a sandbox mode this bridge doesn't know");
        sandbox = null;
    }
    return [
      ?sandbox,
      description,
      if (escalation.reason case final reason? when reason.trim().isNotEmpty)
        "DeepSeek's reason: ${markdownWords(text: reason)}",
    ].join("\n\n");
  }

  @override
  bool handleExtensionRequest(AcpServerRequest request) {
    if (request.method == DeepSeekAcpApi.inputCancelMethod) {
      _handleInputCancellation(request);
      return true;
    }
    if (request.method != DeepSeekAcpApi.askUserQuestionMethod) return false;
    try {
      final parsed = api.parseQuestionRequest(request.params);
      final questions = parsed.questions.map(_mapQuestion).toList(growable: false);
      addPendingQuestion(
        acpId: request.id,
        sessionId: parsed.sessionId,
        questions: questions,
        replyBuilder: (answers) {
          if (answers.length != parsed.questions.length || answers.any((answer) => answer.isEmpty)) {
            throw const FormatException("Invalid DeepSeek question answers");
          }
          return DeepSeekAskUserQuestionResponseDto(
            answers: [
              for (var index = 0; index < parsed.questions.length; index++)
                _answer(parsed.questions[index], answers: answers[index]),
            ],
          ).toJson();
        },
        resolutionBuilder: null,
      );
    } on Object catch (error, stack) {
      Log.w("[deepseek] invalid question request", error, stack);
      respondError(acpId: request.id, code: -32602, message: "Invalid DeepSeek question request");
    }
    return true;
  }

  void _handleInputCancellation(AcpServerRequest request) {
    try {
      final parsed = api.parseInputCancelRequest(request.params);
      cancelForSession(sessionId: parsed.sessionId);
      respond(acpId: request.id, result: const DeepSeekInputCancelResponseDto().toJson());
    } on Object catch (error, stackTrace) {
      Log.w("[deepseek] invalid input cancellation request", error, stackTrace);
      respondError(acpId: request.id, code: -32602, message: "Invalid DeepSeek input cancellation request");
    }
  }

  static DeepSeekQuestionAnswerDto _answer(DeepSeekQuestionDto question, {required List<String> answers}) {
    if (answers.isEmpty || answers.any((answer) => answer.length > 2048 || answer.trim().isEmpty)) {
      throw const FormatException("DeepSeek question answers must be nonblank and at most 2048 characters");
    }
    if (answers.toSet().length != answers.length) {
      throw const FormatException("DeepSeek question answers must not contain duplicates");
    }
    final options = question.options;
    if (options == null) {
      if (answers.length != 1) throw const FormatException("DeepSeek custom answers must contain one value");
      return DeepSeekQuestionAnswerDto.custom(questionId: question.id, customAnswer: answers.single);
    }
    if (question.multiSelect != true && answers.length != 1) {
      throw const FormatException("DeepSeek single-select questions require one answer");
    }
    final selectedLabels = answers.where(options.contains).toList();
    final customAnswers = answers.where((answer) => !options.contains(answer)).toList();
    if (customAnswers.length > 1) {
      throw const FormatException("DeepSeek questions support at most one custom answer");
    }
    if (question is DeepSeekPlanReviewQuestionDto && customAnswers.isNotEmpty) {
      throw const FormatException("DeepSeek plan-review questions do not accept custom answers");
    }
    if (selectedLabels.isEmpty) {
      return DeepSeekQuestionAnswerDto.custom(questionId: question.id, customAnswer: customAnswers.single);
    }
    return DeepSeekQuestionAnswerDto.selected(
      questionId: question.id,
      selectedLabels: selectedLabels,
      customAnswer: customAnswers.isEmpty ? null : customAnswers.single,
    );
  }

  static PluginQuestionInfo _mapQuestion(DeepSeekQuestionDto question) => PluginQuestionInfo(
    question: question.options == null && question.detail != null
        ? "${question.text}\n\n${question.detail}"
        : question.text,
    header: question.header ?? "Question",
    options: [
      for (final label in question.options ?? const <String>[])
        PluginQuestionOption(label: label, description: question.detail ?? "", isDefault: false),
    ],
    multiple: question.multiSelect ?? false,
    custom: question is DeepSeekOrdinaryQuestionDto,
  );
}
