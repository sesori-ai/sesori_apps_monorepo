import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_agent.dart";
import "push_dispatcher.dart";
import "push_notification_content_builder.dart" show PushOwnChat, PushPermissionAsker;
import "push_session_state_tracker.dart";

/// Pushes the questions and permissions that block on the user. A finished
/// turn never pushes.
class InteractionPushListener({
  required final PushSessionStateTracker _tracker,
  required final PushDispatcher _dispatcher,
  // Sesori's agents push no question or permission: questions are refused,
  // and agents run in YOLO.
  required final SesoriAgentRole? Function({required String sessionId}) _roleOfSession,
  // The profile whose Sesori chat is this session; null when it is unknown.
  required final Future<String?> Function({required String sessionId}) _profileNameOfChat,
}) {
  void handleSseEvent({required SesoriSseEvent event, required PushPermissionAsker? permissionAsker}) {
    _tracker.handleEvent(event: event);
    final requestSessionId = _requestSessionId(event: event);
    if (requestSessionId != null) {
      switch (_roleOfSession(sessionId: requestSessionId)) {
        case SesoriAgentRole.agent:
          return;
        case SesoriAgentRole.orchestrator:
          unawaited(
            _pushOwnChatRequest(event: event, permissionAsker: permissionAsker, sessionId: requestSessionId),
          );
          return;
        case null:
          break;
      }
    }
    _dispatcher.dispatchImmediateIfApplicable(event: event, permissionAsker: permissionAsker, ownChat: null);
  }

  /// Pushes a request of Sesori's own chat once its profile's name is read. A
  /// failed read never costs the push.
  Future<void> _pushOwnChatRequest({
    required SesoriSseEvent event,
    required PushPermissionAsker? permissionAsker,
    required String sessionId,
  }) async {
    String? profileName;
    try {
      profileName = await _profileNameOfChat(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("Could not read the profile of a Sesori chat for its notification", error, stackTrace);
    }
    _dispatcher.dispatchImmediateIfApplicable(
      event: event,
      permissionAsker: permissionAsker,
      ownChat: (profileName: profileName),
    );
  }

  /// The session a question or permission shows on; null for any other event.
  String? _requestSessionId({required SesoriSseEvent event}) {
    return switch (event) {
      SesoriQuestionAsked(:final sessionID, :final displaySessionId) ||
      SesoriPermissionAsked(:final sessionID, :final displaySessionId) => displaySessionId ?? sessionID,
      SesoriServerConnected() ||
      SesoriServerHeartbeat() ||
      SesoriServerInstanceDisposed() ||
      SesoriGlobalDisposed() ||
      SesoriCatalogImportProgress() ||
      SesoriPluginManagementChanged() ||
      SesoriMcpInventoryChanged() ||
      SesoriMcpAuthenticationChanged() ||
      SesoriScheduledTasksChanged() ||
      SesoriPullRequestWatchesChanged() ||
      SesoriWorkListChanged() ||
      SesoriInboxCounts() ||
      SesoriProfilesChanged() ||
      SesoriDesktopUpdateChanged() ||
      SesoriDesktopUpdateRestartStarted() ||
      SesoriHostUpdateChanged() ||
      SesoriPluginInstallProgress() ||
      SesoriWeeklyAllowanceChanged() ||
      SesoriPluginAuthenticationProgress() ||
      SesoriSessionOptionsUpdated() ||
      SesoriSessionCreated() ||
      SesoriSessionUpdated() ||
      SesoriSessionDeleted() ||
      SesoriSessionError() ||
      SesoriSessionCompacted() ||
      SesoriSessionPromptSettled() ||
      SesoriSessionPromptDefaultsChanged() ||
      SesoriSessionHistoryRefreshed() ||
      SesoriSessionStatus() ||
      SesoriCommandExecuted() ||
      SesoriSessionQueuedPrompts() ||
      SesoriSessionEditsAutoAccepted() ||
      SesoriMessageUpdated() ||
      SesoriMessageRemoved() ||
      SesoriMessagePartUpdated() ||
      SesoriMessagePartDelta() ||
      SesoriMessagePartRemoved() ||
      SesoriPermissionReplied() ||
      SesoriPermissionUpdated() ||
      SesoriQuestionReplied() ||
      SesoriQuestionRejected() ||
      SesoriTodoUpdated() ||
      SesoriProjectsSummary() ||
      SesoriProjectUpdated() ||
      SesoriVcsBranchUpdated() ||
      SesoriSessionUnseenChanged() ||
      SesoriFileEdited() ||
      SesoriInstallationUpdateAvailable() ||
      SesoriTuiToastShow() => null,
    };
  }
}
