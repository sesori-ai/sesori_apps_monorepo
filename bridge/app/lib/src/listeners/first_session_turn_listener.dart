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
/// - The answer is an agent message of Sesori's that finished with non-empty
///   text. A partial reply that errors or is stopped does not count.
/// - The turn ends at the next user row, an error, or any assistant row not
///   from the agent, such as one of Sesori's notices, so a reply to a notice
///   does not count.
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
      case SesoriMessageUpdated(
        info: MessageAssistant(:final id, :final sessionID, sender: MessageSender.agent, :final time),
      ):
        final turn = _turns[sessionID];
        if (turn == null || time?.completed == null) return;
        turn.completedMessageIds.add(id);
        _recordIfAnswered(sessionId: sessionID, turn: turn, messageId: id);
      case SesoriMessageUpdated(info: MessageAssistant(:final sessionID) || MessageError(:final sessionID)):
        _turns.remove(sessionID);
      case SesoriMessagePartUpdated(:final part):
        final turn = _turns[part.sessionID];
        if (turn == null) return;
        if (part.messageID == turn.prompt.id) {
          turn.prompted |= MessageWithParts(info: turn.prompt, parts: [part]).hasRenderableUserContent;
        } else if (part case MessagePartText(:final id, :final messageID, :final text) when turn.prompted) {
          turn.textPartIds.add(id);
          if (text.trim().isNotEmpty) {
            turn.answeredMessageIds.add(messageID);
            _recordIfAnswered(sessionId: part.sessionID, turn: turn, messageId: messageID);
          }
        }
      case SesoriMessagePartDelta(:final sessionID, :final messageID, :final partID, :final delta):
        final turn = _turns[sessionID];
        if (turn != null && turn.textPartIds.contains(partID) && delta.trim().isNotEmpty) {
          turn.answeredMessageIds.add(messageID);
          _recordIfAnswered(sessionId: sessionID, turn: turn, messageId: messageID);
        }
      case SesoriSessionStatus(:final sessionID, status: SessionStatusIdle()):
        _turns.remove(sessionID);
      case _:
        break;
    }
  }

  /// Records once [messageId] has both completed and shown text, in either
  /// order: some harnesses complete a message before its final text arrives.
  void _recordIfAnswered({required String sessionId, required _Turn turn, required String messageId}) {
    if (!turn.completedMessageIds.contains(messageId) || !turn.answeredMessageIds.contains(messageId)) return;
    _turns.remove(sessionId);
    unawaited(_milestone.recordIfNeeded());
  }
}

class _Turn({required final MessageUser prompt}) {
  /// Whether [prompt] has shown renderable content.
  bool prompted = false;

  /// Text parts of the turn's replies, so a streamed text delta can be told
  /// from a reasoning one.
  final Set<String> textPartIds = {};

  /// The turn's replies that have non-empty text.
  final Set<String> answeredMessageIds = {};

  /// The turn's agent replies that have completed.
  final Set<String> completedMessageIds = {};
}
