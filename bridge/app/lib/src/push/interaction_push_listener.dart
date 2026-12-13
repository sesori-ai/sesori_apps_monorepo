import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_agent.dart";
import "push_dispatcher.dart";
import "push_session_state_tracker.dart";

/// Pushes the questions and permissions that block on the user. A finished
/// turn never pushes.
class InteractionPushListener({
  required final PushSessionStateTracker _tracker,
  required final PushDispatcher _dispatcher,
  // Sesori's agents push no question or permission: questions are refused,
  // and agents run in YOLO.
  required final SesoriAgentRole? Function({required String sessionId}) _sesoriRoleOfSession,
}) {
  void handleSseEvent({required SesoriSseEvent event}) {
    _tracker.handleEvent(event: event);
    if (!_isAgentRequest(event: event)) _dispatcher.dispatchImmediateIfApplicable(event: event);
  }

  bool _isAgentRequest({required SesoriSseEvent event}) {
    final rootSessionId = switch (event) {
      SesoriQuestionAsked(:final sessionID, :final displaySessionId) ||
      SesoriPermissionAsked(:final sessionID, :final displaySessionId) => displaySessionId ?? sessionID,
      _ => null,
    };
    return rootSessionId != null && _sesoriRoleOfSession(sessionId: rootSessionId) == SesoriAgentRole.agent;
  }
}
