import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/plugin_to_shared_mapping.dart";

/// Maps [BridgeSseEvent]s from the plugin to [SesoriSseEvent]s for relay delivery.
///
/// Handles all event type conversions and builds the projects summary event
/// from already-fetched summary data (the orchestrator owns fetching it).
class BridgeEventMapper({
  required final FailureReporter _failureReporter,
}) {
  /// Maps a [BridgeSseEvent] to a [SesoriSseEvent], or null if unmappable.
  SesoriSseEvent? map({required BridgeSseEvent event, required String pluginId}) {
    try {
      return switch (event) {
        BridgeSseTerminalHandoff() => throw StateError("terminal handoff must be unwrapped by Orchestrator"),
        BridgeSseServerConnected() => null,
        BridgeSseServerHeartbeat() => null,
        BridgeSseServerInstanceDisposed() => null,
        BridgeSseGlobalDisposed() => null,
        // Refreshes the options cache through SessionOptionsChangedRefreshListener;
        // clients hear about it as `session.options_updated` once that commits.
        BridgeSseCommandCatalogUpdated() => null,
        BridgeSseWeeklyAllowanceChanged(:final allowance) => SesoriSseEvent.weeklyAllowanceChanged(
          allowance: allowance.toShared(pluginId: pluginId),
        ),
        // Counted by SessionEventService; clients never see it.
        BridgeSseTurnUsage() => null,
        BridgeSseSessionCreated(:final info) => _tryParseSseEvent({"type": "session.created", "info": info}),
        BridgeSseSessionUpdated(:final info) => _tryParseSseEvent({"type": "session.updated", "info": info}),
        BridgeSseSessionOptionsChanged() => null,
        BridgeSseSessionQuotaBlocked() => null,
        BridgeSseSessionSignInFailed() => null,
        BridgeSseFormDeclined() => null,
        // Published by SessionPromptService with the session's stored fast mode.
        BridgeSseSessionPromptDefaultsChanged() => null,
        BridgeSseSessionEditsAutoAcceptedChanged(:final sessionID, :final editsAutoAccepted) =>
          SesoriSseEvent.sessionEditsAutoAccepted(sessionID: sessionID, editsAutoAccepted: editsAutoAccepted),
        BridgeSseSessionDeleted(:final info) => _tryParseSseEvent({"type": "session.deleted", "info": info}),
        BridgeSseSessionError(:final sessionID) => SesoriSseEvent.sessionError(sessionID: sessionID),
        BridgeSseSessionCompacted(:final sessionID) => SesoriSseEvent.sessionCompacted(sessionID: sessionID),
        // Read by ChatHistoryListener; clients never see it.
        BridgeSseSessionHistoryIncomplete() => null,
        BridgeSsePromptSettled(:final sessionID, :final promptID) => SesoriSseEvent.sessionPromptSettled(
          sessionID: sessionID,
          promptID: promptID,
        ),
        BridgeSseSessionStatus() => throw StateError("session status is normalized before it reaches the mapper"),
        BridgeSseSessionIdle(:final sessionID) => SesoriSseEvent.sessionStatus(
          sessionID: sessionID,
          status: const SessionStatus.idle(),
        ),
        BridgeSseCommandExecuted(:final name, :final sessionID, :final arguments, :final messageID) =>
          SesoriSseEvent.commandExecuted(
            name: name,
            sessionID: sessionID,
            arguments: arguments,
            messageID: messageID,
          ),
        BridgeSseMessageUpdated() => throw StateError("message updates are normalized before they reach the mapper"),
        BridgeSseMessageRemoved(:final sessionID, :final messageID) => SesoriSseEvent.messageRemoved(
          sessionID: sessionID,
          messageID: messageID,
        ),
        // Finalized parts are stored before delivery, so the Orchestrator maps
        // them through [mapMessagePart] and [buildMessagePartEvent].
        BridgeSseMessagePartUpdated() => null,
        BridgeSseMessagePartDelta(
          :final sessionID,
          :final messageID,
          :final partID,
          :final field,
          :final delta,
        ) =>
          SesoriSseEvent.messagePartDelta(
            sessionID: sessionID,
            messageID: messageID,
            partID: partID,
            field: field,
            delta: delta,
          ),
        BridgeSseMessagePartRemoved(
          :final sessionID,
          :final messageID,
          :final partID,
        ) =>
          SesoriSseEvent.messagePartRemoved(
            sessionID: sessionID,
            messageID: messageID,
            partID: partID,
          ),
        BridgeSsePermissionAsked(
          :final requestID,
          :final sessionID,
          :final displaySessionId,
          :final tool,
          :final description,
          :final allowAlways,
        ) =>
          SesoriSseEvent.permissionAsked(
            requestID: requestID,
            sessionID: sessionID,
            displaySessionId: displaySessionId,
            tool: tool,
            description: description,
            allowAlways: allowAlways,
          ),
        BridgeSsePermissionReplied(:final requestID, :final sessionID, :final displaySessionId, :final reply) =>
          SesoriSseEvent.permissionReplied(
            requestID: requestID,
            sessionID: sessionID,
            displaySessionId: displaySessionId,
            reply: reply,
          ),
        BridgeSsePermissionUpdated() => const SesoriSseEvent.permissionUpdated(),
        BridgeSseQuestionAsked(
          :final id,
          :final sessionID,
          :final displaySessionId,
          :final questions,
          :final interactionKind,
        ) =>
          SesoriSseEvent.questionAsked(
            interactionKind: interactionKind.toShared(),
            id: id,
            sessionID: sessionID,
            displaySessionId: displaySessionId,
            questions: questions.map((q) => q.toSharedQuestionInfo()).toList(),
          ),
        BridgeSseQuestionReplied(:final requestID, :final sessionID, :final displaySessionId) =>
          SesoriSseEvent.questionReplied(
            requestID: requestID,
            sessionID: sessionID,
            displaySessionId: displaySessionId,
          ),
        BridgeSseQuestionRejected(:final requestID, :final sessionID, :final displaySessionId) =>
          SesoriSseEvent.questionRejected(
            requestID: requestID,
            sessionID: sessionID,
            displaySessionId: displaySessionId,
          ),
        BridgeSseTodoUpdated(:final sessionID) => SesoriSseEvent.todoUpdated(sessionID: sessionID),
        // Normalization delivers queued prompts with their command sources
        // through [buildQueuedPromptsEvent].
        BridgeSseQueuedPromptsUpdated() => null,
        // BridgeSseProjectUpdated triggers a full projects-summary rebuild, but
        // the summary needs repository data (the bridge's session→project
        // attribution) — the orchestrator fetches it and builds the event via
        // [buildProjectsSummaryEvent] before reaching this mapper.
        BridgeSseProjectUpdated() => null,
        BridgeSseVcsBranchUpdated() => const SesoriSseEvent.vcsBranchUpdated(),
        BridgeSseFileEdited(:final file) => SesoriSseEvent.fileEdited(file: file),
        BridgeSseInstallationUpdateAvailable(:final version) => SesoriSseEvent.installationUpdateAvailable(
          version: version,
        ),
        BridgeSseTuiToastShow(:final sessionID, :final title, :final message, :final variant) =>
          SesoriSseEvent.tuiToastShow(
            sessionID: sessionID,
            title: title,
            message: message,
            variant: variant,
          ),
      };
    } catch (e, st) {
      Log.e("[sse-mapper] error mapping event ${event.runtimeType}", e, st);
      unawaited(
        _failureReporter
            .recordFailure(
              error: e,
              stackTrace: st,
              uniqueIdentifier: "sse_event_mapping:${event.runtimeType}",
              fatal: false,
              reason: "Failed to map SSE event",
              information: [event.runtimeType.toString()],
            )
            .catchError((Object reportError, StackTrace reportStackTrace) {
              Log.w("[sse-mapper] failed to report mapping failure", reportError, reportStackTrace);
            }),
      );
      return null;
    }
  }

  /// Maps one finalized plugin part into its shared form.
  ///
  /// Exposed because the Orchestrator both stores and delivers that part, and
  /// the stored transcript must not disagree with the event a phone renders.
  MessagePart mapMessagePart({required PluginMessagePart part}) {
    final truncated = _truncateToolOutput(part);
    return truncated.toShared(sessionId: truncated.sessionID);
  }

  bool isMessagePartVisible({required PluginMessagePart part}) => part.type.isVisible;

  SesoriSseEvent buildMessagePartEvent({required MessagePart part}) {
    return SesoriSseEvent.messagePartUpdated(part: part);
  }

  /// Builds the public status event from the already-normalized shared status.
  SesoriSseEvent buildSessionStatusEvent({required String sessionId, required SessionStatus status}) {
    return SesoriSseEvent.sessionStatus(sessionID: sessionId, status: status);
  }

  /// Builds the public queue event from the already-normalized shared prompts.
  SesoriSseEvent buildQueuedPromptsEvent({required String sessionId, required List<QueuedSessionPrompt> prompts}) {
    return SesoriSseEvent.sessionQueuedPrompts(sessionID: sessionId, prompts: prompts);
  }

  /// Builds the public message event from the already-normalized shared message.
  SesoriSseEvent buildMessageUpdatedEvent({required Message message}) {
    return SesoriSseEvent.messageUpdated(info: message);
  }

  /// Builds a projects summary event from already-remapped summary data
  /// (see `SessionRepository.getProjectActivitySummaries`).
  SesoriSseEvent buildProjectsSummaryEvent({required List<ProjectActivitySummary> projects}) {
    return SesoriSseEvent.projectsSummary(projects: projects);
  }

  /// Attempts to parse a session SSE event from its JSON payload.
  ///
  /// The payload carries the session's title and directory, so only the event
  /// type is logged alongside the error.
  SesoriSseEvent? _tryParseSseEvent(Map<String, dynamic> payload) {
    try {
      return SesoriSseEvent.fromJson(payload);
    } catch (e, st) {
      Log.w("failed to parse SSE event ${payload["type"]}", e, st);
      return null;
    }
  }

  /// Returns [part] with tool output truncated to [maxToolOutputLength]
  /// runes, or the original part if no truncation is needed.
  /// Uses rune-based truncation to avoid splitting UTF-16 surrogate pairs.
  PluginMessagePart _truncateToolOutput(PluginMessagePart part) {
    if (part case PluginMessagePartTool(:final state)) {
      final output = state.output;
      if (output != null && output.length > maxToolOutputLength) {
        return part.copyWith(
          state: state.copyWith(output: String.fromCharCodes(output.runes.take(maxToolOutputLength))),
        );
      }
    }
    return part;
  }
}
