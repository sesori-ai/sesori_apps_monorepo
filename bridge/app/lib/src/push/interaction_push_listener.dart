import "package:sesori_shared/sesori_shared.dart";

import "push_dispatcher.dart";
import "push_notification_content_builder.dart" show PushPermissionAsker;
import "push_session_state_tracker.dart";

/// Pushes the questions and permissions that block on the user. A finished
/// turn never pushes.
class InteractionPushListener({
  required final PushSessionStateTracker _tracker,
  required final PushDispatcher _dispatcher,
  // Sesori's agents push no question or permission: questions are refused,
  // and agents run in YOLO.
  required final bool Function({required String sessionId}) _isSesoriAgentSession,
}) {
  void handleSseEvent({required SesoriSseEvent event, required PushPermissionAsker? permissionAsker}) {
    _tracker.handleEvent(event: event);
    if (!_isAgentRequest(event: event)) {
      _dispatcher.dispatchImmediateIfApplicable(event: event, permissionAsker: permissionAsker);
    }
  }

  bool _isAgentRequest({required SesoriSseEvent event}) {
    final rootSessionId = switch (event) {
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
    return rootSessionId != null && _isSesoriAgentSession(sessionId: rootSessionId);
  }
}
