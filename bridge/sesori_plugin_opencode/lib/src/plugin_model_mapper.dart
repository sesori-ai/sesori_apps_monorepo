import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "assistant_message_mapper.dart";
import "message_part_mapper.dart";
import "models/openapi/agent.g.dart";
import "models/openapi/assistant_message.g.dart";
import "models/openapi/message.g.dart";
import "models/openapi/permission_request.g.dart";
import "models/openapi/question_request.g.dart";
import "models/openapi/session.g.dart";
import "models/openapi/session_messages_response_item.g.dart";
import "models/openapi/session_status.g.dart";
import "models/openapi/user_message.g.dart";
import "open_code_error_mapper.dart";
import "question_info_mapper.dart";

class const PluginModelMapper({
  required final MessagePartMapper _messagePartMapper,
  required final int _maxTranscriptAttachmentBytes,
  final QuestionInfoMapper _questionInfoMapper = const QuestionInfoMapper(),
  final AssistantMessageMapper _assistantMessageMapper = const AssistantMessageMapper(),
}) {
  this : assert(_maxTranscriptAttachmentBytes >= 0);

  PluginSession mapSession(Session session, {required String projectID}) {
    final time = session.time;
    return PluginSession(
      id: session.id,
      projectID: projectID,
      directory: session.directory,
      parentID: session.parentID,
      title: session.title,
      time: PluginSessionTime(
        created: time.created.toInt(),
        updated: time.updated.toInt(),
        archived: time.archived?.toInt(),
      ),
    );
  }

  PluginSession mapCatalogSession({
    required String id,
    required String projectID,
    required String directory,
    required String? parentID,
    required String? title,
    required int createdAt,
    required int updatedAt,
    required int? archivedAt,
  }) {
    return PluginSession(
      id: id,
      projectID: projectID,
      directory: directory,
      parentID: parentID,
      title: title,
      time: PluginSessionTime(created: createdAt, updated: updatedAt, archived: archivedAt),
    );
  }

  PluginProject mapProject({
    required String worktree,
    required String directory,
    required String? name,
    required PluginProjectActivity? activity,
  }) {
    return PluginProject(
      id: worktree,
      directory: directory,
      name: _effectiveProjectName(worktree: worktree, name: name),
      activity: activity,
    );
  }

  /// A catalog read treats a status kind this plugin does not know as idle: a
  /// listed session must still render with some status.
  PluginSessionStatus mapSessionStatus(SessionStatus status) {
    return knownPluginSessionStatus(status) ?? const PluginSessionStatus.idle();
  }

  PluginAgent mapAgent(Agent agent) {
    return PluginAgent(
      name: agent.name,
      description: agent.description,
      model: switch (agent.model) {
        AgentModel(:final modelID, :final providerID) => PluginAgentModel(
          modelID: modelID,
          providerID: providerID,
          variant: agent.variant,
        ),
        null => null,
      },
      mode: switch (agent.mode) {
        AgentMode.all => PluginAgentMode.all,
        AgentMode.primary => PluginAgentMode.primary,
        AgentMode.subagent => PluginAgentMode.subagent,
        AgentMode.unknown => PluginAgentMode.unknown,
      },
      hidden: agent.hidden ?? false,
    );
  }

  PluginPendingQuestion mapQuestion(QuestionRequest question, {required String? displaySessionId}) {
    return PluginPendingQuestion(
      interactionKind: PluginQuestionInteractionKind.question,
      id: question.id,
      sessionID: question.sessionID,
      displaySessionId: displaySessionId,
      questions: _questionInfoMapper.mapQuestionInfos(question.questions),
    );
  }

  PluginPendingPermission mapPermission(PermissionRequest permission, {required String? displaySessionId}) {
    // OpenCode's permission payload carries `permission` (the tool/permission
    // identifier) and the requested `patterns`; there is no separate
    // `description`, so the requested patterns stand in for the human-readable
    // detail (mirrors the SSE mapper).
    return PluginPendingPermission(
      id: permission.id,
      sessionID: permission.sessionID,
      displaySessionId: displaySessionId,
      tool: permission.permission,
      description: markdownCodeBlock(text: permission.patterns.join(", ")),
      allowAlways: true,
    );
  }

  /// [compactionAuto] is the `auto` flag of the compaction marker a summary
  /// message answers, null when it is not one or the marker is unknown.
  PluginMessageWithParts mapMessageWithParts(SessionMessagesResponseItem raw, {required bool? compactionAuto}) {
    final info = raw.info;
    final summary = info is AssistantMessage && (info.summary ?? false) ? info : null;
    final mapped = [
      for (final part in raw.parts.map(_messagePartMapper.mapPart))
        if (part.type.isVisible)
          summary == null ? part : _messagePartMapper.mapSummaryPart(part, message: summary, auto: compactionAuto),
    ];
    final pluginInfo = switch (info) {
      UserMessage(:final id, :final sessionID, :final agent, :final time) => PluginMessage.user(
        id: id,
        sessionID: sessionID,
        agent: agent,
        time: _mapUserMessageTime(time),
        promptId: null,
        invocation: null,
      ),
      AssistantMessage() => _assistantMessageMapper.map(
        info,
        keepsCompactionParts: mapped.any((part) => part is PluginMessagePartCompaction),
      ),
      MessageUnknown(:final raw) => throw FormatException("Unknown message role: $raw"),
      _ => throw FormatException("Unknown message role: $info"),
    };
    return PluginMessageWithParts(
      info: pluginInfo,
      parts: _messagePartMapper.applyAttachmentBudget(
        parts: mapped,
        maxAttachmentBytes: _maxTranscriptAttachmentBytes,
      ),
    );
  }

  /// [message], the last reply of its turn, as the row of a turn a refused
  /// permission ended when one did.
  PluginMessageWithParts withPermissionRefusal({required PluginMessageWithParts message}) {
    final info = message.info;
    final refused = message.parts.any(
      (part) => part is PluginMessagePartTool && part.state.error == openCodePermissionRefusedToolError,
    );
    if (info is! PluginMessageAssistant || !refused) return message;
    return message.copyWith(
      info: PluginMessage.error(
        id: info.id,
        sessionID: info.sessionID,
        agent: info.agent,
        modelID: info.modelID,
        providerID: info.providerID,
        variant: info.variant,
        kind: PluginErrorKind.permissionRefused,
        errorName: "PermissionRejectedError",
        errorMessage: openCodePermissionRefusedToolError,
        time: info.time,
      ),
    );
  }

  PluginMessageTime _mapUserMessageTime(UserMessageTime time) {
    return PluginMessageTime(created: time.created.toInt(), completed: null);
  }

  String? _effectiveProjectName({required String worktree, required String? name}) {
    if (name != null && name.isNotEmpty) return name;
    if (worktree.isEmpty) return null;
    final normalized = worktree.replaceAll(r"\", "/");
    final segments = normalized.split("/").where((segment) => segment.isNotEmpty);
    return segments.isEmpty ? null : segments.last;
  }
}

/// The plugin status for an OpenCode status of a known kind, or null for a kind
/// this plugin does not know. Callers decide what an unknown kind means at
/// their boundary.
PluginSessionStatus? knownPluginSessionStatus(SessionStatus status) => switch (status) {
  SessionStatusIdle() => const PluginSessionStatus.idle(),
  SessionStatusBusy() => const PluginSessionStatus.busy(),
  SessionStatusRetry(:final attempt, :final message, :final next) => PluginSessionStatus.retry(
    attempt: attempt,
    message: message,
    next: next,
  ),
  SessionStatusUnknown() => null,
  _ => null,
};
