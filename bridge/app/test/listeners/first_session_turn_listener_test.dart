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

  final prompt = [_user(), _part(messageId: "user", text: "Please help")];

  test("records Sesori's reply to the user's prompt once the chat goes idle, with no completion time", () async {
    // Claude Code's shape: no message carries a completion time.
    expect(await requestsAfter([...prompt, _reply(), _part(messageId: "reply", text: "Done")]), 0);
    expect(await requestsAfter([_idle(sessionId: _chatId)]), 1);
  });

  test("counts text that only streams in as deltas, and an attachment-only prompt", () async {
    const image = MessageAttachment.inlineImage(mime: "image/png", base64: "", filename: "shot.png");
    const delta = SesoriSseEvent.messagePartDelta(
      sessionID: _chatId,
      messageID: "reply",
      partID: "reply-text",
      field: "text",
      delta: "Hello",
    );
    final events = [
      _user(),
      const SesoriSseEvent.messagePartUpdated(
        part: MessagePart.file(id: "user-file", sessionID: _chatId, messageID: "user", attachment: image),
      ),
      _reply(),
      _part(messageId: "reply", text: ""),
      delta,
      _idle(sessionId: _chatId),
    ];
    expect(await requestsAfter(events), 1);
  });

  test("records a reply whose text arrives before its message", () async {
    expect(
      await requestsAfter([...prompt, _part(messageId: "reply", text: "Done"), _reply(), _idle(sessionId: _chatId)]),
      1,
    );
  });

  test("ignores an empty prompt row", () async {
    expect(
      await requestsAfter([_user(), _reply(), _part(messageId: "reply", text: "Hi"), _idle(sessionId: _chatId)]),
      0,
    );
  });

  test("ignores a partial reply that ends in an error", () async {
    const error = SesoriSseEvent.messageUpdated(
      info: Message.error(
        id: "reply",
        sessionID: _chatId,
        agent: null,
        modelID: null,
        providerID: null,
        errorName: "Aborted",
        errorMessage: "Stopped",
        kind: MessageErrorKind.stopped,
        time: null,
      ),
    );
    expect(
      await requestsAfter([
        ...prompt,
        _reply(),
        _part(messageId: "reply", text: "Part"),
        error,
        _idle(sessionId: _chatId),
      ]),
      0,
    );
  });

  test("ignores a partial reply whose session failed before going idle", () async {
    const failed = SesoriSseEvent.sessionError(sessionID: _chatId);
    expect(
      await requestsAfter([
        ...prompt,
        _reply(),
        _part(messageId: "reply", text: "Part"),
        failed,
        _idle(sessionId: _chatId),
      ]),
      0,
    );
  });

  test("a notice ends the prompt's turn, so the reply to the notice does not count", () async {
    final events = [
      ...prompt,
      _reply(id: "notice", sender: MessageSender.sesori),
      _part(messageId: "notice", text: "An agent finished"),
      _reply(),
      _part(messageId: "reply", text: "Noted"),
      _idle(sessionId: _chatId),
    ];
    expect(await requestsAfter(events), 0);
  });

  test("ignores unprompted replies, blank text and agents' sessions", () async {
    expect(await requestsAfter([_reply(), _part(messageId: "reply", text: "Hi"), _idle(sessionId: _chatId)]), 0);
    expect(
      await requestsAfter([...prompt, _reply(), _part(messageId: "reply", text: " "), _idle(sessionId: _chatId)]),
      0,
    );
    final agentTurn = [
      _user(sessionId: "ses-agent"),
      _part(messageId: "user", text: "Go", sessionId: "ses-agent"),
      _reply(sessionId: "ses-agent"),
      _part(messageId: "reply", text: "Ok", sessionId: "ses-agent"),
      _idle(sessionId: "ses-agent"),
    ];
    expect(await requestsAfter(agentTurn), 0);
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

SesoriSseEvent _reply({
  String id = "reply",
  String sessionId = _chatId,
  MessageSender sender = MessageSender.agent,
}) => SesoriSseEvent.messageUpdated(
  info: Message.assistant(
    id: id,
    sessionID: sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    sender: sender,
    time: const MessageTime(created: 1, completed: null),
    notice: null,
  ),
);

SesoriSseEvent _part({required String messageId, required String text, String sessionId = _chatId}) =>
    SesoriSseEvent.messagePartUpdated(
      part: MessagePart.text(id: "$messageId-text", sessionID: sessionId, messageID: messageId, text: text),
    );

SesoriSseEvent _idle({required String sessionId}) =>
    SesoriSseEvent.sessionStatus(sessionID: sessionId, status: const SessionStatus.idle());
