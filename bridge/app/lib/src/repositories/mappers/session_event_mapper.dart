import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../models/normalized_bridge_event.dart";
import "plugin_message_mapper.dart";
import "plugin_session_status_mapper.dart";
import "plugin_to_shared_mapping.dart";

class const SessionEventMapper() {
  /// Converts an id-translated event into the value higher layers consume.
  ///
  /// The final step of normalization: payload kinds with a typed shared form
  /// are mapped here, once, so delivery and storage never re-parse them.
  NormalizedBridgeEvent normalize({required BridgeSseEvent event}) {
    if (event case BridgeSseTerminalHandoff(:final event)) {
      return NormalizedTerminalHandoff(payload: _normalizePayload(event: event));
    }
    return _normalizePayload(event: event);
  }

  NormalizedBridgePayload _normalizePayload({required BridgeSseEvent event}) => switch (event) {
    BridgeSseTerminalHandoff() => throw StateError("terminal handoff must not wrap another terminal handoff"),
    BridgeSseSessionStatus(:final sessionID, :final status) => NormalizedStatusEvent(
      sessionId: sessionID,
      status: status.toSharedSessionStatus(),
    ),
    BridgeSseMessageUpdated(:final info) => NormalizedMessageEvent(
      message: info.toSharedMessage(sessionId: info.sessionID),
    ),
    BridgeSseQueuedPromptsUpdated(:final sessionID, :final prompts) => NormalizedQueuedPromptsEvent(
      sessionId: sessionID,
      prompts: prompts.toSharedQueuedPrompts(),
    ),
    BridgeSseSessionQuotaBlocked(:final sessionID, :final interruption) => NormalizedQuotaInterruptionEvent(
      sessionId: sessionID,
      errorMessageId: interruption.errorMessageId,
      observedAt: interruption.observedAt,
      resetAt: switch (interruption.reset) {
        PluginQuotaResetKnown(:final resetAt) => resetAt,
        PluginQuotaResetUnknown() => null,
      },
      limitedModel: interruption.limitedModel,
    ),
    BridgeSseServerConnected() ||
    BridgeSseServerHeartbeat() ||
    BridgeSseServerInstanceDisposed() ||
    BridgeSseGlobalDisposed() ||
    BridgeSseWeeklyAllowanceChanged() ||
    BridgeSseTurnUsage() ||
    BridgeSseCommandCatalogUpdated() ||
    BridgeSseSessionCreated() ||
    BridgeSseSessionUpdated() ||
    BridgeSseSessionOptionsChanged() ||
    BridgeSseSessionPromptDefaultsChanged() ||
    BridgeSseSessionEditsAutoAcceptedChanged() ||
    BridgeSseSessionDeleted() ||
    BridgeSseSessionError() ||
    BridgeSseSessionSignInFailed() ||
    BridgeSseFormDeclined() ||
    BridgeSseSessionCompacted() ||
    BridgeSseSessionHistoryIncomplete() ||
    BridgeSsePromptSettled() ||
    BridgeSseSessionIdle() ||
    BridgeSseCommandExecuted() ||
    BridgeSseMessageRemoved() ||
    BridgeSseMessagePartUpdated() ||
    BridgeSseMessagePartDelta() ||
    BridgeSseMessagePartRemoved() ||
    BridgeSsePermissionAsked() ||
    BridgeSsePermissionReplied() ||
    BridgeSsePermissionUpdated() ||
    BridgeSseQuestionAsked() ||
    BridgeSseQuestionReplied() ||
    BridgeSseQuestionRejected() ||
    BridgeSseTodoUpdated() ||
    BridgeSseProjectUpdated() ||
    BridgeSseVcsBranchUpdated() ||
    BridgeSseFileEdited() ||
    BridgeSseInstallationUpdateAvailable() ||
    BridgeSseTuiToastShow() => NormalizedOtherEvent(event: event),
  };

  Session? sessionInfo({required BridgeSseEvent event}) {
    return switch (event) {
      BridgeSseTerminalHandoff(:final event) => sessionInfo(event: event),
      BridgeSseSessionCreated(:final info) ||
      BridgeSseSessionUpdated(:final info) ||
      BridgeSseSessionDeleted(:final info) => Session.fromJson(info),
      BridgeSseServerConnected() ||
      BridgeSseServerHeartbeat() ||
      BridgeSseServerInstanceDisposed() ||
      BridgeSseGlobalDisposed() ||
      BridgeSseWeeklyAllowanceChanged() ||
      BridgeSseTurnUsage() ||
      BridgeSseCommandCatalogUpdated() ||
      BridgeSseSessionOptionsChanged() ||
      BridgeSseSessionQuotaBlocked() ||
      BridgeSseSessionPromptDefaultsChanged() ||
      BridgeSseSessionEditsAutoAcceptedChanged() ||
      BridgeSseSessionError() ||
      BridgeSseSessionSignInFailed() ||
      BridgeSseFormDeclined() ||
      BridgeSseSessionCompacted() ||
      BridgeSseSessionHistoryIncomplete() ||
      BridgeSsePromptSettled() ||
      BridgeSseSessionStatus() ||
      BridgeSseSessionIdle() ||
      BridgeSseCommandExecuted() ||
      BridgeSseQueuedPromptsUpdated() ||
      BridgeSseMessageUpdated() ||
      BridgeSseMessageRemoved() ||
      BridgeSseMessagePartUpdated() ||
      BridgeSseMessagePartDelta() ||
      BridgeSseMessagePartRemoved() ||
      BridgeSsePermissionAsked() ||
      BridgeSsePermissionReplied() ||
      BridgeSsePermissionUpdated() ||
      BridgeSseQuestionAsked() ||
      BridgeSseQuestionReplied() ||
      BridgeSseQuestionRejected() ||
      BridgeSseTodoUpdated() ||
      BridgeSseProjectUpdated() ||
      BridgeSseVcsBranchUpdated() ||
      BridgeSseFileEdited() ||
      BridgeSseInstallationUpdateAvailable() ||
      BridgeSseTuiToastShow() => null,
    };
  }

  Set<String> backendSessionIds({required BridgeSseEvent event}) {
    final session = sessionInfo(event: event);
    if (session != null) {
      return {session.id, ?session.parentID};
    }
    return switch (event) {
      BridgeSseTerminalHandoff(:final event) => backendSessionIds(event: event),
      BridgeSseSessionCompacted(:final sessionID) ||
      BridgeSseSessionHistoryIncomplete(:final sessionID) ||
      BridgeSseSessionQuotaBlocked(:final sessionID) ||
      BridgeSseSessionSignInFailed(:final sessionID) ||
      BridgeSseFormDeclined(:final sessionID) ||
      BridgeSsePromptSettled(:final sessionID) ||
      BridgeSseSessionPromptDefaultsChanged(:final sessionID) ||
      BridgeSseSessionEditsAutoAcceptedChanged(:final sessionID) ||
      BridgeSseSessionStatus(:final sessionID) ||
      BridgeSseSessionIdle(:final sessionID) ||
      BridgeSseCommandExecuted(:final sessionID) ||
      BridgeSseMessageRemoved(:final sessionID) ||
      BridgeSseMessagePartDelta(:final sessionID) ||
      BridgeSseMessagePartRemoved(:final sessionID) ||
      BridgeSseQueuedPromptsUpdated(:final sessionID) ||
      BridgeSseTodoUpdated(:final sessionID) => {sessionID},
      BridgeSseSessionError(:final sessionID) || BridgeSseTuiToastShow(:final sessionID) => {?sessionID},
      BridgeSseMessageUpdated(:final info) => {info.sessionID},
      BridgeSseMessagePartUpdated(:final part) => {part.sessionID},
      BridgeSsePermissionAsked(:final sessionID, :final displaySessionId) ||
      BridgeSsePermissionReplied(:final sessionID, :final displaySessionId) ||
      BridgeSseQuestionAsked(:final sessionID, :final displaySessionId) ||
      BridgeSseQuestionReplied(:final sessionID, :final displaySessionId) ||
      BridgeSseQuestionRejected(:final sessionID, :final displaySessionId) => {
        sessionID,
        ?displaySessionId,
      },
      BridgeSseServerConnected() ||
      BridgeSseServerHeartbeat() ||
      BridgeSseServerInstanceDisposed() ||
      BridgeSseGlobalDisposed() ||
      BridgeSseWeeklyAllowanceChanged() ||
      BridgeSseTurnUsage() ||
      BridgeSseCommandCatalogUpdated() ||
      BridgeSseSessionOptionsChanged() ||
      BridgeSsePermissionUpdated() ||
      BridgeSseProjectUpdated() ||
      BridgeSseVcsBranchUpdated() ||
      BridgeSseInstallationUpdateAvailable() ||
      BridgeSseFileEdited() => const <String>{},
      BridgeSseSessionCreated() ||
      BridgeSseSessionUpdated() ||
      BridgeSseSessionDeleted() => throw StateError("session event parsing unexpectedly returned no session"),
    };
  }

  /// Backend session ids an event only refers to.
  ///
  /// Unlike [backendSessionIds] these never gate delivery: the event is
  /// translated whether or not they resolve, and an unresolved one becomes
  /// null. Keeping them out of the required set is what lets a plugin name a
  /// child session before the bridge has bound it.
  Set<String> optionalBackendSessionIds({required BridgeSseEvent event}) => switch (event) {
    BridgeSseTerminalHandoff(:final event) => optionalBackendSessionIds(event: event),
    BridgeSseMessagePartUpdated(part: PluginMessagePartSubtask(:final childSessionID)) => {?childSessionID},
    BridgeSseServerConnected() ||
    BridgeSseServerHeartbeat() ||
    BridgeSseServerInstanceDisposed() ||
    BridgeSseGlobalDisposed() ||
    BridgeSseWeeklyAllowanceChanged() ||
    BridgeSseTurnUsage() ||
    BridgeSseCommandCatalogUpdated() ||
    BridgeSseSessionCreated() ||
    BridgeSseSessionUpdated() ||
    BridgeSseSessionOptionsChanged() ||
    BridgeSseSessionQuotaBlocked() ||
    BridgeSseSessionPromptDefaultsChanged() ||
    BridgeSseSessionEditsAutoAcceptedChanged() ||
    BridgeSseSessionDeleted() ||
    BridgeSseSessionError() ||
    BridgeSseSessionSignInFailed() ||
    BridgeSseFormDeclined() ||
    BridgeSseSessionCompacted() ||
    BridgeSseSessionHistoryIncomplete() ||
    BridgeSsePromptSettled() ||
    BridgeSseSessionStatus() ||
    BridgeSseSessionIdle() ||
    BridgeSseCommandExecuted() ||
    BridgeSseQueuedPromptsUpdated() ||
    BridgeSseMessageUpdated() ||
    BridgeSseMessageRemoved() ||
    BridgeSseMessagePartUpdated() ||
    BridgeSseMessagePartDelta() ||
    BridgeSseMessagePartRemoved() ||
    BridgeSsePermissionAsked() ||
    BridgeSsePermissionReplied() ||
    BridgeSsePermissionUpdated() ||
    BridgeSseQuestionAsked() ||
    BridgeSseQuestionReplied() ||
    BridgeSseQuestionRejected() ||
    BridgeSseTodoUpdated() ||
    BridgeSseProjectUpdated() ||
    BridgeSseVcsBranchUpdated() ||
    BridgeSseFileEdited() ||
    BridgeSseInstallationUpdateAvailable() ||
    BridgeSseTuiToastShow() => const <String>{},
  };

  BridgeSseEvent? map({
    required BridgeSseEvent event,
    required Map<String, String> sessionIdsByBackendId,
  }) {
    String? mapped(String backendId) => sessionIdsByBackendId[backendId];

    String? mappedOptional(String? backendId) {
      if (backendId == null) return null;
      return mapped(backendId);
    }

    Session? mappedSession(Map<String, dynamic> info) {
      final session = Session.fromJson(info);
      final sessionId = mapped(session.id);
      if (sessionId == null) return null;
      final parentId = mappedOptional(session.parentID);
      if (session.parentID != null && parentId == null) return null;
      return session.copyWith(id: sessionId, parentID: parentId);
    }

    return switch (event) {
      BridgeSseTerminalHandoff(:final event) => switch (map(
        event: event,
        sessionIdsByBackendId: sessionIdsByBackendId,
      )) {
        final mappedEvent? => BridgeSseTerminalHandoff(event: mappedEvent),
        null => null,
      },
      BridgeSseSessionCreated(:final info) => switch (mappedSession(info)) {
        final session? => BridgeSseSessionCreated(info: session.toJson()),
        null => null,
      },
      BridgeSseSessionUpdated(:final info, :final titleChanged) => switch (mappedSession(info)) {
        final session? => BridgeSseSessionUpdated(info: session.toJson(), titleChanged: titleChanged),
        null => null,
      },
      BridgeSseSessionDeleted(:final info) => switch (mappedSession(info)) {
        final session? => BridgeSseSessionDeleted(info: session.toJson()),
        null => null,
      },
      BridgeSseSessionQuotaBlocked(:final sessionID, :final interruption) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseSessionQuotaBlocked(sessionID: sessionId, interruption: interruption),
        null => null,
      },
      BridgeSseSessionError(:final sessionID) => switch (sessionID) {
        final backendId? => switch (mapped(backendId)) {
          final sessionId? => BridgeSseSessionError(sessionID: sessionId),
          null => null,
        },
        null => const BridgeSseSessionError(sessionID: null),
      },
      BridgeSseSessionSignInFailed(:final sessionID, :final failsHarness) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseSessionSignInFailed(sessionID: sessionId, failsHarness: failsHarness),
        null => null,
      },
      BridgeSseFormDeclined(:final sessionID, :final serverName, :final reason) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseFormDeclined(sessionID: sessionId, serverName: serverName, reason: reason),
        null => null,
      },
      BridgeSseSessionCompacted(:final sessionID) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseSessionCompacted(sessionID: sessionId),
        null => null,
      },
      BridgeSseSessionHistoryIncomplete(:final sessionID) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseSessionHistoryIncomplete(sessionID: sessionId),
        null => null,
      },
      BridgeSsePromptSettled(:final sessionID, :final promptID) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSsePromptSettled(sessionID: sessionId, promptID: promptID),
        null => null,
      },
      BridgeSseSessionPromptDefaultsChanged(
        :final sessionID,
        :final agent,
        :final model,
      ) =>
        switch (mapped(sessionID)) {
          final sessionId? => BridgeSseSessionPromptDefaultsChanged(
            sessionID: sessionId,
            agent: agent,
            model: model,
          ),
          null => null,
        },
      BridgeSseSessionEditsAutoAcceptedChanged(:final sessionID, :final editsAutoAccepted) => switch (mapped(
        sessionID,
      )) {
        final sessionId? => BridgeSseSessionEditsAutoAcceptedChanged(
          sessionID: sessionId,
          editsAutoAccepted: editsAutoAccepted,
        ),
        null => null,
      },
      BridgeSseSessionStatus(:final sessionID, :final status) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseSessionStatus(sessionID: sessionId, status: status),
        null => null,
      },
      BridgeSseSessionIdle(:final sessionID) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseSessionIdle(sessionID: sessionId),
        null => null,
      },
      BridgeSseCommandExecuted(:final name, :final sessionID, :final arguments, :final messageID) => switch (mapped(
        sessionID,
      )) {
        final sessionId? => BridgeSseCommandExecuted(
          name: name,
          sessionID: sessionId,
          arguments: arguments,
          messageID: messageID,
        ),
        null => null,
      },
      BridgeSseMessageUpdated(:final info) => switch (mapped(info.sessionID)) {
        final sessionId? => BridgeSseMessageUpdated(info: info.copyWith(sessionID: sessionId)),
        null => null,
      },
      BridgeSseMessageRemoved(:final sessionID, :final messageID, :final isUnreadNotice) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseMessageRemoved(
          sessionID: sessionId,
          messageID: messageID,
          isUnreadNotice: isUnreadNotice,
        ),
        null => null,
      },
      BridgeSseQueuedPromptsUpdated(:final sessionID, :final prompts) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseQueuedPromptsUpdated(sessionID: sessionId, prompts: prompts),
        null => null,
      },
      BridgeSseMessagePartUpdated(:final part) => switch (mapped(part.sessionID)) {
        final sessionId? => BridgeSseMessagePartUpdated(
          part: switch (part) {
            // Only a subtask names a child, and that reference is optional:
            // one the bridge has not bound yet becomes null rather than
            // withholding the part.
            final PluginMessagePartSubtask subtask => subtask.copyWith(
              sessionID: sessionId,
              childSessionID: mappedOptional(subtask.childSessionID),
            ),
            PluginMessagePartText() ||
            PluginMessagePartReasoning() ||
            PluginMessagePartTool() ||
            PluginMessagePartStepStart() ||
            PluginMessagePartStepFinish() ||
            PluginMessagePartFile() ||
            PluginMessagePartSnapshot() ||
            PluginMessagePartPatch() ||
            PluginMessagePartAgent() ||
            PluginMessagePartRetry() ||
            PluginMessagePartCompaction() ||
            PluginMessagePartUnknown() => part.copyWith(sessionID: sessionId),
          },
        ),
        null => null,
      },
      BridgeSseMessagePartDelta(:final sessionID, :final messageID, :final partID, :final field, :final delta) =>
        switch (mapped(sessionID)) {
          final sessionId? => BridgeSseMessagePartDelta(
            sessionID: sessionId,
            messageID: messageID,
            partID: partID,
            field: field,
            delta: delta,
          ),
          null => null,
        },
      BridgeSseMessagePartRemoved(:final sessionID, :final messageID, :final partID) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseMessagePartRemoved(
          sessionID: sessionId,
          messageID: messageID,
          partID: partID,
        ),
        null => null,
      },
      BridgeSsePermissionAsked(
        :final requestID,
        :final sessionID,
        :final displaySessionId,
        :final tool,
        :final description,
        :final allowAlways,
      ) =>
        switch ((mapped(sessionID), mappedOptional(displaySessionId))) {
          (final sessionId?, final displayId) when displaySessionId == null || displayId != null =>
            BridgeSsePermissionAsked(
              requestID: requestID,
              sessionID: sessionId,
              displaySessionId: displayId,
              tool: tool,
              description: description,
              allowAlways: allowAlways,
            ),
          _ => null,
        },
      BridgeSsePermissionReplied(:final requestID, :final sessionID, :final displaySessionId, :final reply) => switch ((
        mapped(sessionID),
        mappedOptional(displaySessionId),
      )) {
        (final sessionId?, final displayId) when displaySessionId == null || displayId != null =>
          BridgeSsePermissionReplied(
            requestID: requestID,
            sessionID: sessionId,
            displaySessionId: displayId,
            reply: reply,
          ),
        _ => null,
      },
      BridgeSseQuestionAsked(
        :final id,
        :final sessionID,
        :final displaySessionId,
        :final questions,
        :final interactionKind,
      ) =>
        switch ((
          mapped(sessionID),
          mappedOptional(displaySessionId),
        )) {
          (final sessionId?, final displayId) when displaySessionId == null || displayId != null =>
            BridgeSseQuestionAsked(
              interactionKind: interactionKind,
              id: id,
              sessionID: sessionId,
              displaySessionId: displayId,
              questions: questions,
            ),
          _ => null,
        },
      BridgeSseQuestionReplied(:final requestID, :final sessionID, :final displaySessionId) => switch ((
        mapped(sessionID),
        mappedOptional(displaySessionId),
      )) {
        (final sessionId?, final displayId) when displaySessionId == null || displayId != null =>
          BridgeSseQuestionReplied(
            requestID: requestID,
            sessionID: sessionId,
            displaySessionId: displayId,
          ),
        _ => null,
      },
      BridgeSseQuestionRejected(:final requestID, :final sessionID, :final displaySessionId) => switch ((
        mapped(sessionID),
        mappedOptional(displaySessionId),
      )) {
        (final sessionId?, final displayId) when displaySessionId == null || displayId != null =>
          BridgeSseQuestionRejected(
            requestID: requestID,
            sessionID: sessionId,
            displaySessionId: displayId,
          ),
        _ => null,
      },
      BridgeSseTodoUpdated(:final sessionID) => switch (mapped(sessionID)) {
        final sessionId? => BridgeSseTodoUpdated(sessionID: sessionId),
        null => null,
      },
      BridgeSseTuiToastShow(:final sessionID, :final title, :final message, :final variant) => switch (sessionID) {
        final backendId? => switch (mapped(backendId)) {
          final sessionId? => BridgeSseTuiToastShow(
            sessionID: sessionId,
            title: title,
            message: message,
            variant: variant,
          ),
          null => null,
        },
        null => event,
      },
      BridgeSseServerConnected() ||
      BridgeSseServerHeartbeat() ||
      BridgeSseServerInstanceDisposed() ||
      BridgeSseGlobalDisposed() ||
      BridgeSseWeeklyAllowanceChanged() ||
      BridgeSseTurnUsage() ||
      BridgeSseCommandCatalogUpdated() ||
      BridgeSseSessionOptionsChanged() ||
      BridgeSsePermissionUpdated() ||
      BridgeSseProjectUpdated() ||
      BridgeSseVcsBranchUpdated() ||
      BridgeSseInstallationUpdateAvailable() ||
      BridgeSseFileEdited() => event,
    };
  }
}
