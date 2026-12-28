import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_agent.dart";
import "../repositories/sesori_agent_repository.dart";
import "../services/first_session_milestone_service.dart";

/// Spots Sesori's text reply to a prompt the user sent, in the events the
/// bridge delivers to the app, and has [FirstSessionMilestoneService] record
/// it. It follows the app's analytics activation:
///
/// - The prompt is a user row with renderable content (text or a known
///   attachment).
/// - The answer is an agent message of Sesori's with non-empty text, counted
///   when the chat goes idle: most harnesses never mark a message completed,
///   so the session's status is what tells a finished reply. A partial reply
///   that errors or is stopped does not count.
/// - The turn ends at the next user row, an error row, a session error, or
///   any assistant row not from the agent, such as one of Sesori's notices,
///   so a reply to a notice does not count.
///
/// Every answered prompt asks again; the service skips an account it already
/// recorded.
class FirstSessionTurnListener({
  required final SesoriAgentRepository _agents,
  required final FirstSessionMilestoneService _milestone,
}) {
  /// The open turn of each of Sesori's chats, by session id.
  final Map<String, _Turn> _turns = {};

  void handleSseEvent({required SesoriSseEvent event}) {
    switch (event) {
      case SesoriMessageUpdated(info: final MessageUser prompt):
        // A repeated update of the open prompt keeps its turn; a new user row resets it.
        if (_turns[prompt.sessionID]?.prompt.id == prompt.id) return;
        _turns.remove(prompt.sessionID);
        if (_agents.roleOfSession(sessionId: prompt.sessionID) == SesoriAgentRole.orchestrator) {
          _turns[prompt.sessionID] = _Turn(prompt: prompt);
        }
      case SesoriMessageUpdated(info: MessageAssistant(:final id, :final sessionID, sender: MessageSender.agent)):
        _turns[sessionID]?.agentMessageIds.add(id);
      case SesoriMessageUpdated(info: MessageAssistant(:final sessionID) || MessageError(:final sessionID)):
        _turns.remove(sessionID);
      case SesoriMessagePartUpdated(:final part):
        final turn = _turns[part.sessionID];
        if (turn == null) return;
        if (part.messageID == turn.prompt.id) {
          turn.prompted |= MessageWithParts(info: turn.prompt, parts: [part]).hasRenderableUserContent;
        } else if (part case MessagePartText(:final id, :final messageID, :final text) when turn.prompted) {
          turn.textPartIds.add(id);
          if (text.trim().isNotEmpty) turn.answeredMessageIds.add(messageID);
        }
      case SesoriMessagePartDelta(:final sessionID, :final messageID, :final partID, :final delta):
        final turn = _turns[sessionID];
        if (turn != null && turn.textPartIds.contains(partID) && delta.trim().isNotEmpty) {
          turn.answeredMessageIds.add(messageID);
        }
      case SesoriSessionError(:final sessionID?):
        // A failed turn is no answer, whatever text it showed.
        _turns.remove(sessionID);
      case SesoriSessionStatus(:final sessionID, status: SessionStatusIdle()):
        // The turn is over: it counts when one of the agent's messages showed text.
        final turn = _turns.remove(sessionID);
        if (turn != null && turn.answeredMessageIds.any(turn.agentMessageIds.contains)) {
          unawaited(_milestone.recordIfNeeded());
        }
      case SesoriServerConnected() ||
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
          SesoriMessagePartRemoved() ||
          SesoriPermissionAsked() ||
          SesoriPermissionReplied() ||
          SesoriPermissionUpdated() ||
          SesoriQuestionAsked() ||
          SesoriQuestionReplied() ||
          SesoriQuestionRejected() ||
          SesoriTodoUpdated() ||
          SesoriProjectsSummary() ||
          SesoriProjectUpdated() ||
          SesoriVcsBranchUpdated() ||
          SesoriSessionUnseenChanged() ||
          SesoriFileEdited() ||
          SesoriInstallationUpdateAvailable() ||
          SesoriTuiToastShow():
        break;
    }
  }
}

class _Turn({required final MessageUser prompt}) {
  /// Whether [prompt] has shown renderable content.
  bool prompted = false;

  /// Text parts of the turn's replies, so a streamed text delta can be told
  /// from a reasoning one.
  final Set<String> textPartIds = {};

  /// The turn's messages that have non-empty text.
  final Set<String> answeredMessageIds = {};

  /// The turn's agent replies; text may arrive before or after its message.
  final Set<String> agentMessageIds = {};
}
