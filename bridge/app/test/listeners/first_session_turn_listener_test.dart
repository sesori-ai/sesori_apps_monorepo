import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/listeners/first_session_turn_listener.dart";
import "package:sesori_bridge/src/repositories/first_session_milestone_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/services/first_session_milestone_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/first_session_milestone_test_support.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/test_helpers.dart";

const _chatId = "ses-sesori";
const _agentId = "ses-agent";

void main() {
  late FakeFirstSessionServerApi api;
  late FirstSessionTurnListener listener;

  setUp(() {
    api = FakeFirstSessionServerApi();
    listener = FirstSessionTurnListener(
      agents: const FakeSesoriAgents(roles: {_chatId: SesoriAgentRole.orchestrator, _agentId: SesoriAgentRole.agent}),
      milestone: FirstSessionMilestoneService(
        repository: FirstSessionMilestoneRepository(storage: MemoryFirstSessionMilestoneStorage(), api: api),
        tokenRefresher: FakeTokenRefresher(token: unsignedJwt(userId: "user-1")),
        bridgeIdProvider: const FixedBridgeIdProvider("bridge-1"),
        authBackendUrl: "https://auth.example.test",
      ),
    );
  });

  void answeredTurn({required int turn, String sessionId = _chatId}) {
    listener.handleSseEvent(
      event: _userMessage(id: "msg-user-$turn", sessionId: sessionId),
    );
    listener.handleSseEvent(
      event: _textPart(id: "part-user-$turn", messageId: "msg-user-$turn", text: "Please help"),
    );
    listener.handleSseEvent(
      event: _agentMessage(id: "msg-reply-$turn", sessionId: sessionId),
    );
    listener.handleSseEvent(
      event: _textPart(id: "part-reply-$turn", messageId: "msg-reply-$turn", text: "Done"),
    );
    listener.handleSseEvent(event: _idle(sessionId: sessionId));
  }

  test("records once Sesori answers the user's prompt with text and the chat goes idle", () async {
    listener.handleSseEvent(event: _userMessage(id: "msg-user"));
    listener.handleSseEvent(event: _agentMessage(id: "msg-reply"));
    listener.handleSseEvent(
      event: _textPart(id: "part-reply", messageId: "msg-reply", text: "Done"),
    );
    await pumpEventQueue();
    expect(api.requests, isEmpty);

    listener.handleSseEvent(event: _idle());
    await pumpEventQueue();
    expect(api.requests, hasLength(1));

    answeredTurn(turn: 2);
    await pumpEventQueue();
    expect(api.requests, hasLength(1));
  });

  test("counts text that only streams in as deltas", () async {
    listener.handleSseEvent(event: _userMessage(id: "msg-user"));
    listener.handleSseEvent(event: _agentMessage(id: "msg-reply"));
    listener.handleSseEvent(
      event: _textPart(id: "part-reply", messageId: "msg-reply", text: ""),
    );
    listener.handleSseEvent(
      event: const SesoriSseEvent.messagePartDelta(
        sessionID: _chatId,
        messageID: "msg-reply",
        partID: "part-reply",
        field: "text",
        delta: "Hello",
      ),
    );
    listener.handleSseEvent(event: _idle());
    await pumpEventQueue();

    expect(api.requests, hasLength(1));
  });

  test("ignores a turn the user did not prompt, such as Sesori's reply to its brief", () async {
    listener.handleSseEvent(event: _agentMessage(id: "msg-reply"));
    listener.handleSseEvent(
      event: _textPart(id: "part-reply", messageId: "msg-reply", text: "Hi, I'm Sesori"),
    );
    listener.handleSseEvent(event: _idle());
    await pumpEventQueue();

    expect(api.requests, isEmpty);
  });

  test("ignores a turn without a text answer, Sesori's notices and a prompt's own text", () async {
    listener.handleSseEvent(event: _userMessage(id: "msg-user"));
    listener.handleSseEvent(
      event: _textPart(id: "part-user", messageId: "msg-user", text: "Please help"),
    );
    listener.handleSseEvent(
      event: const SesoriSseEvent.messageUpdated(
        info: Message.assistant(
          id: "msg-notice",
          sessionID: _chatId,
          agent: null,
          modelID: null,
          providerID: null,
          sender: MessageSender.sesori,
          time: null,
          notice: null,
        ),
      ),
    );
    listener.handleSseEvent(
      event: _textPart(id: "part-notice", messageId: "msg-notice", text: "An agent finished"),
    );
    listener.handleSseEvent(event: _agentMessage(id: "msg-reply"));
    listener.handleSseEvent(
      event: _textPart(id: "part-reply", messageId: "msg-reply", text: "   "),
    );
    listener.handleSseEvent(event: _idle());
    await pumpEventQueue();

    expect(api.requests, isEmpty);
  });

  test("ignores agents' sessions and other sessions", () async {
    answeredTurn(turn: 1, sessionId: _agentId);
    answeredTurn(turn: 2, sessionId: "ses-other");
    await pumpEventQueue();

    expect(api.requests, isEmpty);
  });

  test("asks again at a later answered turn after a failure", () async {
    api.failure = SesoriServerApiException(
      method: "POST",
      statusCode: 503,
      uri: Uri.parse("https://auth.example.test/sessions/first-session"),
    );

    answeredTurn(turn: 1);
    await pumpEventQueue();
    expect(api.requests, hasLength(1));

    api.failure = null;
    answeredTurn(turn: 2);
    await pumpEventQueue();
    expect(api.requests, hasLength(2));
  });
}

SesoriSseEvent _userMessage({required String id, String sessionId = _chatId}) => SesoriSseEvent.messageUpdated(
  info: Message.user(
    id: id,
    sessionID: sessionId,
    agent: null,
    time: null,
    promptId: "prompt-$id",
    invocation: null,
    handoff: null,
  ),
);

SesoriSseEvent _agentMessage({required String id, String sessionId = _chatId}) => SesoriSseEvent.messageUpdated(
  info: Message.assistant(
    id: id,
    sessionID: sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
);

SesoriSseEvent _textPart({required String id, required String messageId, required String text}) =>
    SesoriSseEvent.messagePartUpdated(
      part: MessagePart.text(id: id, sessionID: _chatId, messageID: messageId, text: text),
    );

SesoriSseEvent _idle({String sessionId = _chatId}) =>
    SesoriSseEvent.sessionStatus(sessionID: sessionId, status: const SessionStatus.idle());
