import "package:sesori_bridge/src/listeners/first_session_turn_listener.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/services/first_session_milestone_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/first_session_milestone_test_support.dart";
import "../helpers/sesori_roster_test_support.dart";

const _chatId = "ses-sesori";

void main() {
  late FakeFirstSessionServerApi api;
  late FirstSessionTurnListener listener;

  setUp(() {
    api = FakeFirstSessionServerApi();
    listener = FirstSessionTurnListener(
      agents: const FakeSesoriAgents(
        roles: {_chatId: SesoriAgentRole.orchestrator, "ses-agent": SesoriAgentRole.agent},
      ),
      milestone: FirstSessionMilestoneService(
        api: api,
        tokenRefresher: SwitchableTokenRefresher(token: unsignedJwt(userId: "user-1")),
        bridgeIdProvider: const FixedBridgeIdProvider("bridge-1"),
      ),
    );
  });

  Future<int> requestsAfter(List<SesoriSseEvent> events) async {
    for (final event in events) {
      listener.handleSseEvent(event: event);
    }
    await pumpEventQueue();
    return api.requests.length;
  }

  test("records when Sesori answers the user's prompt with text", () async {
    expect(await requestsAfter([_user(), _reply(), _text(text: "Done")]), 1);
  });

  test("counts text that only streams in as deltas", () async {
    const delta = SesoriSseEvent.messagePartDelta(
      sessionID: _chatId,
      messageID: "reply",
      partID: "reply-text",
      field: "text",
      delta: "Hello",
    );
    expect(await requestsAfter([_user(), _reply(), _text(text: ""), delta]), 1);
  });

  test("ignores replies the user did not prompt, blank text and agents' sessions", () async {
    const idle = SesoriSseEvent.sessionStatus(sessionID: _chatId, status: SessionStatus.idle());
    expect(await requestsAfter([_reply(), _text(text: "Hi, I'm Sesori")]), 0);
    expect(await requestsAfter([_user(), _reply(), _text(text: "   "), idle, _reply(), _text(text: "Later")]), 0);
    expect(await requestsAfter([_user(sessionId: "ses-agent"), _reply(sessionId: "ses-agent"), _text(text: "Ok")]), 0);
  });
}

SesoriSseEvent _user({String sessionId = _chatId}) => SesoriSseEvent.messageUpdated(
  info: Message.user(
    id: "user",
    sessionID: sessionId,
    agent: null,
    time: null,
    promptId: "p",
    invocation: null,
    handoff: null,
  ),
);

SesoriSseEvent _reply({String sessionId = _chatId}) => SesoriSseEvent.messageUpdated(
  info: Message.assistant(
    id: "reply",
    sessionID: sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
);

SesoriSseEvent _text({required String text}) => SesoriSseEvent.messagePartUpdated(
  part: MessagePart.text(id: "reply-text", sessionID: _chatId, messageID: "reply", text: text),
);
