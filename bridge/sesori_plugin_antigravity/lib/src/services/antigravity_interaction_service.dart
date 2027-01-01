import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show approvalToolCallLines;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../foundation/antigravity_identity.dart";
import "../models/antigravity_interaction.dart";
import "../repositories/antigravity_interaction_repository.dart";
import "../repositories/mappers/antigravity_protocol_mapper.dart";
import "../repositories/mappers/models/antigravity_permission_dto.dart";

class AntigravityInteractionService({
  required final AntigravityProtocolMapper _protocolMapper,
  required final AntigravityInteractionRepository _repository,
}) {
  void rejectAmbiguousServerRequest({required AcpServerRequest request}) {
    Log.w("[antigravity] ambiguous tool-call attribution for request ${request.id.toString()}; refusing");
    _repository.cancel(requestId: request.id);
  }

  AntigravityInteraction? classify({required AcpServerRequest request}) {
    final AntigravityPermissionRequestDto? input;
    try {
      input = _protocolMapper.mapPermissionRequest(request: request);
    } on Object catch (error, stackTrace) {
      _rejectMalformed(requestId: request.id, error: error, stackTrace: stackTrace);
      return null;
    }
    if (input == null) {
      _repository.unsupported(requestId: request.id);
      return null;
    }
    try {
      return _classify(requestId: request.id, input: input);
    } on FormatException catch (error, stackTrace) {
      _rejectMalformed(requestId: request.id, error: error, stackTrace: stackTrace);
      return null;
    }
  }

  AntigravityInteraction _classify({required Object requestId, required AntigravityPermissionRequestDto input}) {
    _validateText(value: input.sessionId, limit: 256);
    _validateText(value: input.toolCall.toolCallId, limit: 256);
    final title = input.toolCall.title ?? "";
    final ids = <String>{};
    for (final option in input.options) {
      _validateText(value: option.optionId, limit: 256);
      _validateText(value: option.name, limit: 512);
      if (!ids.add(option.optionId)) throw const FormatException("Duplicate permission option IDs");
    }
    final safe = input.options
        .where(
          (option) =>
              option.metadata?.hasWarning != true &&
              (option.kind == AntigravityPermissionKind.allowOnce ||
                  option.kind == AntigravityPermissionKind.rejectOnce),
        )
        .toList(growable: false);
    if (input.toolCall.toolCallId.startsWith("interaction_")) {
      _validateText(value: title, limit: 4096);
      final labels = <String, String>{};
      for (final option in safe) {
        if (labels.containsKey(option.name)) throw const FormatException("Ambiguous question labels");
        labels[option.name] = option.optionId;
      }
      if (labels.length < 2) throw const FormatException("Question has fewer than two safe choices");
      return AntigravityQuestion(
        requestId: requestId,
        sessionId: input.sessionId,
        question: PluginQuestionInfo(
          question: title,
          header: AntigravityIdentity.displayName,
          options: [
            for (final label in labels.keys) PluginQuestionOption(label: label, description: "", isDefault: false),
          ],
          multiple: false,
          custom: false,
        ),
        optionIdsByLabel: labels,
      );
    }
    final allows = safe.where((option) => option.kind == AntigravityPermissionKind.allowOnce).toList();
    final rejects = safe.where((option) => option.kind == AntigravityPermissionKind.rejectOnce).toList();
    if (allows.length != 1 || rejects.length > 1) throw const FormatException("No unambiguous once-only permission");
    final kind = input.toolCall.kind;
    return AntigravityPermission(
      requestId: requestId,
      sessionId: input.sessionId,
      toolCallId: input.toolCall.toolCallId,
      tool: switch (kind) {
        null || AntigravityPermissionToolKind.unknown => "tool",
        AntigravityPermissionToolKind.read ||
        AntigravityPermissionToolKind.edit ||
        AntigravityPermissionToolKind.delete ||
        AntigravityPermissionToolKind.move ||
        AntigravityPermissionToolKind.search ||
        AntigravityPermissionToolKind.execute ||
        AntigravityPermissionToolKind.think ||
        AntigravityPermissionToolKind.fetch ||
        AntigravityPermissionToolKind.other => kind.name,
      },
      description: _description(toolCall: input.toolCall),
      allowOptionId: allows.single.optionId,
      rejectOptionId: rejects.singleOrNull?.optionId,
    );
  }

  String _description({required AntigravityPermissionToolDto toolCall}) {
    const unsaid = "${AntigravityIdentity.displayName} didn't say what it wants to do.";
    final title = toolCall.title ?? "";
    return switch (toolCall.name) {
      AntigravityPermissionToolName.callMcpTool => markdownCodeBlock(
        text: switch (toolCall.rawInput) {
          AntigravityPermissionMcpCallDto(:final serverName?, :final toolName?, :final arguments?) =>
            approvalToolCallLines(server: serverName, tool: toolName, arguments: arguments).join("\n"),
          null || AntigravityPermissionMcpCallDto() => unsaid,
        },
      ),
      null || AntigravityPermissionToolName.unknown => acpPermissionText(
        title: title.trim().isEmpty ? unsaid : title,
        kind: toolCall.kind?.name,
        paths: [
          for (final AntigravityPermissionPathDto(:path) in [...?toolCall.locations, ...?toolCall.content])
            if (path != null && path.isNotEmpty) path,
        ],
        arguments: const {},
        changes: const [],
      ),
    };
  }

  void replyPermission({required AntigravityInteraction payload, required PluginPermissionReply reply}) {
    // ignore: no_slop_linter/avoid_as_cast, the pending registry dispatches only the registered permission variant here
    final AntigravityPermission(:requestId, :allowOptionId, :rejectOptionId) = payload as AntigravityPermission;
    final selected = switch (reply) {
      PluginPermissionReply.once => allowOptionId,
      PluginPermissionReply.reject => rejectOptionId,
      PluginPermissionReply.always => null,
    };
    if (selected == null) {
      _repository.cancel(requestId: requestId);
    } else {
      _repository.select(requestId: requestId, optionId: selected);
    }
  }

  PendingQuestionReplyOutcome replyQuestion({
    required AntigravityInteraction payload,
    required List<List<String>> answers,
  }) {
    // ignore: no_slop_linter/avoid_as_cast, the pending registry dispatches only the registered question variant here
    final AntigravityQuestion(:requestId, :optionIdsByLabel) = payload as AntigravityQuestion;
    final label = answers.length == 1 && answers.single.length == 1 ? answers.single.single : null;
    final optionId = optionIdsByLabel[label];
    if (optionId == null) {
      Log.w("[antigravity] invalid single-choice answer; cancelling question");
      _repository.cancel(requestId: requestId);
      return PendingQuestionReplyOutcome.rejected;
    }
    _repository.select(requestId: requestId, optionId: optionId);
    return PendingQuestionReplyOutcome.replied;
  }

  void rejectQuestion({required AntigravityInteraction payload}) => _repository.cancel(requestId: payload.requestId);

  void cancel({required AntigravityInteraction payload, required PendingCancellationReason reason}) =>
      _repository.cancel(requestId: payload.requestId);

  void _rejectMalformed({required Object requestId, required Object error, required StackTrace stackTrace}) {
    Log.w(
      "[antigravity] refusing malformed or unsupported permission choices for request ${requestId.toString()}",
      error is AntigravityInteractionException
          ? error
          : AntigravityInteractionException(
              message: error is FormatException ? error.message : "Request cannot be presented safely",
              cause: error,
            ),
      stackTrace,
    );
    _repository.cancel(requestId: requestId);
  }

  void _validateText({required String value, required int limit}) {
    if (value.trim().isEmpty || value.length > limit) {
      throw const FormatException("Empty or oversized permission field");
    }
  }
}
