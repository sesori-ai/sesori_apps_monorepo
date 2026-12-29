import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

import "../repositories/models/kept_notice.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/question_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "kept_notice_service.dart";
import "session_notice_service.dart";

/// Keeps Sesori's agents talking to the user only through Sesori.
class SesoriGuardService({
  required final SesoriAgentRepository _agents,
  required final QuestionRepository _questions,
  required final KeptNoticeService _notices,
}) {
  /// Refuses the question [questionId] that [ownerSessionId] asked when it
  /// surfaces under an agent's session [rootSessionId], then tells the agent,
  /// once its turn ends, to ask through Sesori. Questions in any other
  /// session are left to the user.
  Future<void> guardQuestion({
    required String questionId,
    required String ownerSessionId,
    required String rootSessionId,
  }) async {
    if (_agents.roleOfSession(sessionId: rootSessionId) != SesoriAgentRole.agent) return;
    try {
      await _questions.rejectQuestion(questionId: questionId, sessionId: ownerSessionId);
    } on Object catch (error, stackTrace) {
      // The question stays pending; the guidance below does not claim otherwise.
      Log.w("Could not refuse question $questionId of agent session $rootSessionId", error, stackTrace);
    }
    await _notices.deliver(
      sessionId: rootSessionId,
      timing: SessionNoticeTiming.afterTurn,
      kind: KeptNoticeKind.questionGuidance,
      notice: const SessionNotice(
        summary: "Agents ask the user through Sesori",
        guidance:
            "You never ask the user directly, so the user will not answer that question. Send what you need to "
            "Sesori with message_sesori, and Sesori asks the user for you.",
        reference: null,
        detail: SesoriNotice.questionGuidance(),
      ),
      secretId: null,
    );
  }
}
