import "package:sesori_shared/sesori_shared.dart" show SesoriMessageDirection;

import "../repositories/models/sesori_agent.dart";
import "../repositories/question_page_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_message_repository.dart";
import "../repositories/todo_repository.dart";
import "kept_notice_service.dart";

/// Knows what already waits to go on with a stopped turn of Sesori or an
/// agent: a stored notice, the user's answer or, for an agent, a message.
/// Whoever would continue that turn asks here first, so the session doesn't
/// get both.
class WaitingAnswerService({
  required final SesoriAgentRepository _agents,
  required final KeptNoticeService _keptNotices,
  required final SesoriMessageRepository _messages,
  required final QuestionPageRepository _pages,
  required final TodoRepository _todos,
}) {
  /// Whether the bridge itself still sends something to [sessionId] that its
  /// agent goes on with. Each stays listed until its send is confirmed. False
  /// for a session that is no agent's. Throws when it can't be read.
  Future<bool> hasWaiting({required String sessionId}) async {
    final member = await _agents.agentForSession(sessionId: sessionId);
    if (member == null) return false;
    if (await _keptNotices.hasPending(sessionId: sessionId)) return true;
    final SesoriAgent(:profileId) = member;
    switch (member.role) {
      // The user's answers for an agent reach it as messages.
      case SesoriAgentRole.agent:
        const direction = SesoriMessageDirection.toAgent;
        return (await _messages.unsent(agentSessionId: sessionId, direction: direction)).isNotEmpty;
      case SesoriAgentRole.orchestrator:
        // Whoever runs an action page's action tells Sesori how it went.
        return (await _pages.unnotified(profileId: profileId)).any((page) => page.action == null) ||
            (await _todos.unnotified(profileId: profileId)).isNotEmpty ||
            (await _todos.unnotifiedQuestions(profileId: profileId)).isNotEmpty;
    }
  }
}
