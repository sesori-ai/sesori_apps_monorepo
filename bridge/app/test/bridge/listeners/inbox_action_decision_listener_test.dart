import "dart:async";

import "package:sesori_bridge/src/listeners/inbox_action_decision_listener.dart";
import "package:sesori_bridge/src/repositories/models/question_page.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/sesori_agent_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("hands each decision to the agent service until disposed", () async {
    final decisions = StreamController<InboxActionDecision>.broadcast();
    addTearDown(decisions.close);
    final agents = _Agents();
    final listener = InboxActionDecisionListener(decisions: decisions.stream, agents: agents)..start();

    final decision = _decision();
    decisions.add(decision);
    await pumpEventQueue();
    expect(agents.decided, [decision]);

    await listener.dispose();
    decisions.add(_decision());
    await pumpEventQueue();
    expect(agents.decided, [decision]);
  });
}

InboxActionDecision _decision() => InboxActionDecision(
  page: QuestionPage(
    profileId: "profile-a",
    page: const PendingPage(
      id: "page",
      sessionId: "orchestrator-a",
      displaySessionId: null,
      title: "Move SEO to B?",
      intro: null,
      sections: [],
    ),
    priority: SesoriInboxPriority.normal,
    forAgentId: "agent-seo",
    createdAt: DateTime.utc(2026, 12, 8),
    openedAt: null,
    updatedAt: null,
    revision: 0,
    state: const QuestionPagePending(),
    action: const QuestionPageAction.moveAgent(agentId: "agent-seo", toProfileId: "profile-b"),
    lastReadAt: null,
    readAt: null,
    snoozedUntil: null,
    returnedAt: null,
    announcedAt: null,
    handedOverAt: null,
    result: null,
    opening: null,
    sentParts: const [],
    refineNote: null,
  ),
  action: const QuestionPageAction.moveAgent(agentId: "agent-seo", toProfileId: "profile-b"),
  decision: QuestionPageActionOption.approve,
);

class _Agents() implements SesoriAgentService {
  final List<InboxActionDecision> decided = [];

  @override
  Future<void> decideMove({required InboxActionDecision decision}) async => decided.add(decision);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
