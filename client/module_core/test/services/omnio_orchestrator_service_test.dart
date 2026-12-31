import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

MessageWithParts _user(String id, {required String? promptId, required String text}) => MessageWithParts(
  info: Message.user(
    id: id,
    sessionID: "orchestrator",
    agent: null,
    time: null,
    promptId: promptId,
    invocation: null,
    handoff: null,
  ),
  parts: [MessagePart.text(id: "$id-0", sessionID: "orchestrator", messageID: id, text: text)],
);

MessageWithParts _assistant(
  String id, {
  required String text,
  bool completed = true,
  MessageSender sender = MessageSender.agent,
}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "orchestrator",
    agent: null,
    modelID: null,
    providerID: null,
    sender: sender,
    time: MessageTime(created: 1, completed: completed ? 2 : null),
    notice: null,
  ),
  parts: [MessagePart.text(id: "$id-0", sessionID: "orchestrator", messageID: id, text: text)],
);

MessageWithParts _error(String id) => MessageWithParts(
  info: Message.error(
    id: id,
    sessionID: "orchestrator",
    agent: null,
    modelID: null,
    providerID: null,
    errorName: "ProviderError",
    errorMessage: "failed",
    time: null,
  ),
  parts: const [],
);

const SesoriSessionEvent _busy = SesoriSessionStatus(sessionID: "orchestrator", status: SessionStatus.busy(since: 1));

const SesoriSessionEvent _idle = SesoriSessionStatus(sessionID: "orchestrator", status: SessionStatus.idle());

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late MockSessionRepository sessions;
  late MockConnectionService connection;
  late StreamController<SesoriSessionEvent> events;
  late OmnioOrchestratorService service;
  late List<MessageWithParts> transcript;
  String? sentPromptId;

  setUp(() {
    sessions = MockSessionRepository();
    connection = MockConnectionService();
    events = StreamController<SesoriSessionEvent>.broadcast();
    transcript = [];
    sentPromptId = null;
    service = OmnioOrchestratorService(sessionRepository: sessions, connectionService: connection);
    when(() => connection.sessionEvents("orchestrator")).thenAnswer((_) => events.stream);
    when(
      () => sessions.sendMessage(
        sessionId: "orchestrator",
        promptId: any(named: "promptId"),
        text: any(named: "text"),
        attachments: any(named: "attachments"),
        agent: any(named: "agent"),
        model: any(named: "model"),
        variant: any(named: "variant"),
        fastMode: any(named: "fastMode"),
        command: any(named: "command"),
        commandSource: any(named: "commandSource"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      sentPromptId = invocation.namedArguments[#promptId] as String;
      return ApiResponse<void>.success(null);
    });
    when(
      () => sessions.getMessages(
        computer: any(named: "computer"),
        sessionId: "orchestrator",
        limit: any(named: "limit"),
        before: null,
        storedOnly: any(named: "storedOnly"),
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        MessageWithPartsResponse(
          messages: transcript,
          nextCursor: null,
          replayedPromptDefaults: null,
          userMessagesBefore: null,
          promptBefore: null,
          cannotContinueMessage: null,
        ),
      ),
    );
  });

  test("relays only the reply to its own prompt, once that turn is idle", () async {
    var done = false;
    final reply = service
        .ask(sessionId: "orchestrator", message: "Run the tests", cancel: OmnioConnectCancel())
        .whenComplete(() => done = true);
    await pumpEventQueue();
    final promptId = sentPromptId;
    expect(promptId, isNotNull);

    // An unrelated turn, such as a duty, goes idle first.
    transcript = [
      _user("u-0", promptId: "someone-else", text: "Duty"),
      _assistant("a-0", text: "Duty done."),
    ];
    events.add(_idle);
    await pumpEventQueue();
    expect(done, isFalse);

    transcript = [
      ...transcript,
      _user("u-1", promptId: promptId, text: "Run the tests"),
      _assistant("a-1", text: "Running them."),
      _assistant("a-2", text: "All 12 pass."),
    ];
    events.add(_idle);

    expect(await reply, "All 12 pass.");
  });

  test("a turn that settles with no text reply relays nothing", () async {
    final reply = service.ask(sessionId: "orchestrator", message: "Hi", cancel: OmnioConnectCancel());
    await pumpEventQueue();
    final promptId = sentPromptId;
    if (promptId == null) fail("not sent");

    transcript = [_user("u-1", promptId: promptId, text: "Hi")];
    events.add(SesoriSessionPromptSettled(sessionID: "orchestrator", promptID: promptId));

    expect(await reply, isNull);
  });

  test("a message the bridge refuses throws", () async {
    when(
      () => sessions.sendMessage(
        sessionId: "orchestrator",
        promptId: any(named: "promptId"),
        text: any(named: "text"),
        attachments: any(named: "attachments"),
        agent: any(named: "agent"),
        model: any(named: "model"),
        variant: any(named: "variant"),
        fastMode: any(named: "fastMode"),
        command: any(named: "command"),
        commandSource: any(named: "commandSource"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse<void>.error(ApiError.generic()));

    await expectLater(
      service.ask(sessionId: "orchestrator", message: "Hi", cancel: OmnioConnectCancel()),
      throwsA(isA<ApiError>()),
    );
  });

  test("an idle that comes before the reply is written keeps waiting, and Sesori's own messages are skipped", () async {
    var done = false;
    final reply = service
        .ask(sessionId: "orchestrator", message: "Run the tests", cancel: OmnioConnectCancel())
        .whenComplete(() => done = true);
    await pumpEventQueue();
    final promptId = sentPromptId;
    if (promptId == null) fail("not sent");

    // An earlier turn's idle lands right after the prompt was stored.
    transcript = [_user("u-1", promptId: promptId, text: "Run the tests")];
    events.add(_idle);
    await pumpEventQueue();
    // Then a reply still being written.
    transcript = [...transcript, _assistant("a-1", text: "Running", completed: false)];
    events.add(_idle);
    await pumpEventQueue();
    expect(done, isFalse);

    transcript = [
      _user("u-1", promptId: promptId, text: "Run the tests"),
      _assistant("a-1", text: "All 12 pass."),
      _assistant("a-2", text: "An agent asked for a review.", sender: MessageSender.sesori),
    ];
    events.add(_idle);

    expect(await reply, "All 12 pass.");
  });

  test("a prompt that settles without showing in the chat relays nothing", () async {
    final reply = service.ask(sessionId: "orchestrator", message: "Hi", cancel: OmnioConnectCancel());
    await pumpEventQueue();
    final promptId = sentPromptId;
    if (promptId == null) fail("not sent");

    events.add(SesoriSessionPromptSettled(sessionID: "orchestrator", promptID: promptId));

    expect(await reply.timeout(const Duration(seconds: 1)), isNull);
  });

  test("cancelling stops listening at once, and a later turn does nothing", () async {
    final cancel = OmnioConnectCancel();
    final reply = service.ask(sessionId: "orchestrator", message: "Run the tests", cancel: cancel);
    await pumpEventQueue();
    expect(events.hasListener, isTrue);

    cancel.cancel();

    expect(await reply.timeout(const Duration(seconds: 1)), isNull);
    expect(events.hasListener, isFalse);
    final promptId = sentPromptId;
    if (promptId == null) fail("not sent");
    transcript = [
      _user("u-1", promptId: promptId, text: "Run the tests"),
      _assistant("a-1", text: "All 12 pass."),
    ];
    events.add(_idle);
    await pumpEventQueue();
    verifyNever(
      () => sessions.getMessages(
        computer: any(named: "computer"),
        sessionId: "orchestrator",
        limit: any(named: "limit"),
        before: null,
        storedOnly: any(named: "storedOnly"),
      ),
    );
  });

  test("a cancelled ask sends nothing", () async {
    final cancel = OmnioConnectCancel()..cancel();

    expect(await service.ask(sessionId: "orchestrator", message: "Hi", cancel: cancel), isNull);
    expect(sentPromptId, isNull);
  });

  group("a finished turn", () {
    Future<String?> askUntil({
      required List<MessageWithParts> Function(String promptId) turn,
      required bool busyFirst,
    }) async {
      final reply = service.ask(sessionId: "orchestrator", message: "Run the tests", cancel: OmnioConnectCancel());
      await pumpEventQueue();
      final promptId = sentPromptId;
      if (promptId == null) fail("not sent");
      transcript = turn(promptId);
      if (busyFirst) events.add(_busy);
      events.add(_idle);
      return await reply.timeout(const Duration(seconds: 1));
    }

    test("that failed relays nothing, even after partial text", () async {
      expect(
        await askUntil(
          turn: (promptId) => [
            _user("u-1", promptId: promptId, text: "Run the tests"),
            _assistant("a-1", text: "PARTIAL", completed: false),
            _error("e-1"),
          ],
          busyFirst: false,
        ),
        isNull,
      );
    });

    test("whose last agent row has no text relays nothing, not an earlier fragment", () async {
      expect(
        await askUntil(
          turn: (promptId) => [
            _user("u-1", promptId: promptId, text: "Run the tests"),
            _assistant("a-1", text: "PARTIAL", completed: false),
            _assistant("a-2", text: "", completed: true),
          ],
          busyFirst: false,
        ),
        isNull,
      );
    });

    test("from a harness without completion times counts once the chat went busy and then idle", () async {
      expect(
        await askUntil(
          turn: (promptId) => [
            _user("u-1", promptId: promptId, text: "Run the tests"),
            _assistant("a-1", text: "All 12 pass.", completed: false),
          ],
          busyFirst: true,
        ),
        "All 12 pass.",
      );
    });
  });

  test("cancelling while the send is held returns at once and never reads the chat", () async {
    final held = Completer<ApiResponse<void>>();
    when(
      () => sessions.sendMessage(
        sessionId: "orchestrator",
        promptId: any(named: "promptId"),
        text: any(named: "text"),
        attachments: any(named: "attachments"),
        agent: any(named: "agent"),
        model: any(named: "model"),
        variant: any(named: "variant"),
        fastMode: any(named: "fastMode"),
        command: any(named: "command"),
        commandSource: any(named: "commandSource"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => held.future);
    final cancel = OmnioConnectCancel();
    final reply = service.ask(sessionId: "orchestrator", message: "Hi", cancel: cancel);
    await pumpEventQueue();

    cancel.cancel();
    expect(await reply.timeout(const Duration(seconds: 1)), isNull);
    events.add(_idle);
    held.complete(ApiResponse<void>.success(null));
    await pumpEventQueue();

    verifyNever(
      () => sessions.getMessages(
        computer: any(named: "computer"),
        sessionId: "orchestrator",
        limit: any(named: "limit"),
        before: null,
        storedOnly: any(named: "storedOnly"),
      ),
    );
  });

  test("two asks sharing one busy-to-idle interval each get their own reply", () async {
    final prompts = <String>[];
    when(
      () => sessions.sendMessage(
        sessionId: "orchestrator",
        promptId: any(named: "promptId"),
        text: any(named: "text"),
        attachments: any(named: "attachments"),
        agent: any(named: "agent"),
        model: any(named: "model"),
        variant: any(named: "variant"),
        fastMode: any(named: "fastMode"),
        command: any(named: "command"),
        commandSource: any(named: "commandSource"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      prompts.add(invocation.namedArguments[#promptId] as String);
      return ApiResponse<void>.success(null);
    });
    SesoriSessionEvent echo(MessageWithParts message) => SesoriMessageUpdated(info: message.info);

    final first = service.ask(sessionId: "orchestrator", message: "First", cancel: OmnioConnectCancel());
    await pumpEventQueue();
    events.add(_busy);
    // Claude reports busy once while turns are pending, so the second ask sees none.
    final second = service.ask(sessionId: "orchestrator", message: "Second", cancel: OmnioConnectCancel());
    await pumpEventQueue();
    final firstUser = _user("u-1", promptId: prompts[0], text: "First");
    final secondUser = _user("u-2", promptId: prompts[1], text: "Second");
    events
      ..add(echo(firstUser))
      ..add(echo(secondUser));
    transcript = [
      firstUser,
      _assistant("a-1", text: "First answer.", completed: false),
      secondUser,
      _assistant("a-2", text: "Second answer.", completed: false),
    ];
    events.add(_idle);

    expect(await first.timeout(const Duration(seconds: 1)), "First answer.");
    expect(await second.timeout(const Duration(seconds: 1)), "Second answer.");
  });

  test("an earlier turn's idle still waits even after this ask's echo, until the chat is idle again", () async {
    final reply = service.ask(sessionId: "orchestrator", message: "Hi", cancel: OmnioConnectCancel());
    await pumpEventQueue();
    final promptId = sentPromptId;
    if (promptId == null) fail("not sent");
    var done = false;
    unawaited(reply.whenComplete(() => done = true));

    // An idle before the echo: maybe an earlier turn's.
    transcript = [_user("u-1", promptId: promptId, text: "Hi")];
    events.add(_idle);
    await pumpEventQueue();
    expect(done, isFalse);

    events.add(SesoriMessageUpdated(info: transcript.single.info));
    transcript = [...transcript, _assistant("a-1", text: "Hello.", completed: false)];
    events.add(_idle);

    expect(await reply.timeout(const Duration(seconds: 1)), "Hello.");
  });
}
