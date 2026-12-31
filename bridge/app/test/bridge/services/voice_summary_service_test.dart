import "dart:async";

import "package:clock/clock.dart";
import "package:http/http.dart" as http;
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:sesori_bridge/src/repositories/mappers/session_transcript_markdown_builder.dart";
import "package:sesori_bridge/src/repositories/models/history_window.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/voice_summary_repository.dart";
import "package:sesori_bridge/src/services/chat_history_service.dart";
import "package:sesori_bridge/src/services/voice_summary_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";

void main() {
  late _History history;
  late _Api api;
  late VoiceSummaryService service;

  setUp(() {
    history = _History();
    api = _Api();
    service = VoiceSummaryService(
      history: history,
      sessions: _Sessions(),
      summaries: VoiceSummaryRepository(api: api),
      markdown: const SessionTranscriptMarkdownBuilder(),
      clock: Clock.fixed(DateTime.utc(2026, 12, 20)),
    );
    history.messages["s1"] = [
      _message(id: "u1", text: "Fix the login bug", user: true),
      _message(id: "a1", text: "Fixed in auth.dart", user: false),
    ];
  });

  test("sends the whole transcript and returns the generated summary", () async {
    final summary = await service.summarize(sessionId: "s1");

    expect(summary, (summary: "Summary 1", generationMs: 900, fromCache: false));
    expect(api.requests.single.transcript, allOf(contains("Fix the login bug"), contains("Fixed in auth.dart")));
  });

  test("returns the cached summary while the newest message is unchanged", () async {
    await service.summarize(sessionId: "s1");

    final summary = await service.summarize(sessionId: "s1");

    expect(summary, (summary: "Summary 1", generationMs: 900, fromCache: true));
    expect(api.requests, hasLength(1));
  });

  test("a new message makes the next request write a new summary", () async {
    await service.summarize(sessionId: "s1");
    history.messages["s1"] = [...?history.messages["s1"], _message(id: "u2", text: "Now the logout bug", user: true)];

    final summary = await service.summarize(sessionId: "s1");

    expect(summary, (summary: "Summary 2", generationMs: 900, fromCache: false));
    expect(api.requests.last.transcript, contains("Now the logout bug"));
  });

  test("a failed summary is not cached", () async {
    api.failure = SesoriServerApiException(
      method: "POST",
      statusCode: 503,
      uri: Uri.parse("https://auth.example.test/sessions/voice-summary"),
    );
    await expectLater(service.summarize(sessionId: "s1"), throwsA(isA<SesoriServerApiException>()));
    api.failure = null;

    final summary = await service.summarize(sessionId: "s1");

    expect(summary?.fromCache, isFalse);
    expect(api.requests, hasLength(2));
  });

  test("overlapping requests share one server call and get the same summary", () async {
    final gate = Completer<void>();
    api.gates[1] = gate;

    final first = service.summarize(sessionId: "s1");
    final second = service.summarize(sessionId: "s1");
    await api.started.future;
    gate.complete();

    expect(await first, (summary: "Summary 1", generationMs: 900, fromCache: false));
    expect(await second, (summary: "Summary 1", generationMs: 900, fromCache: false));
    expect(api.requests, hasLength(1));
  });

  test("a request after a failed shared call tries again", () async {
    final gate = Completer<void>();
    api
      ..gates[1] = gate
      ..failure = SesoriServerApiException(
        method: "POST",
        statusCode: 503,
        uri: Uri.parse("https://auth.example.test/sessions/voice-summary"),
      );

    final first = service.summarize(sessionId: "s1");
    final second = service.summarize(sessionId: "s1");
    await api.started.future;
    gate.complete();
    await expectLater(first, throwsA(isA<SesoriServerApiException>()));
    await expectLater(second, throwsA(isA<SesoriServerApiException>()));
    expect(api.requests, hasLength(1));
    api.failure = null;

    final summary = await service.summarize(sessionId: "s1");

    expect(summary, (summary: "Summary 2", generationMs: 900, fromCache: false));
    expect(api.requests, hasLength(2));
  });

  test("an older summary that finishes last does not replace the current one", () async {
    final gateA = Completer<void>();
    final gateB = Completer<void>();
    api.gates
      ..[1] = gateA
      ..[2] = gateB;

    final summaryA = service.summarize(sessionId: "s1");
    await api.started.future;
    history.messages["s1"] = [...?history.messages["s1"], _message(id: "u2", text: "Now the logout bug", user: true)];
    final summaryB = service.summarize(sessionId: "s1");
    await pumpEventQueue();
    gateB.complete();
    expect(await summaryB, (summary: "Summary 2", generationMs: 900, fromCache: false));
    gateA.complete();
    expect(await summaryA, (summary: "Summary 1", generationMs: 900, fromCache: false));

    final again = await service.summarize(sessionId: "s1");

    expect(again?.fromCache, isTrue);
    expect(api.requests, hasLength(2));
  });

  test("a reply that finishes after its summary makes the next request write a new one", () async {
    history.messages["s1"] = [
      _message(id: "u1", text: "Fix the login bug", user: true),
      _assistant(id: "a1", text: "Looking", completed: null),
    ];
    await service.summarize(sessionId: "s1");
    history.messages["s1"] = [
      _message(id: "u1", text: "Fix the login bug", user: true),
      _assistant(id: "a1", text: "Fixed in auth.dart", completed: 5),
    ];

    final summary = await service.summarize(sessionId: "s1");

    expect(summary?.fromCache, isFalse);
    expect(api.requests.last.transcript, contains("Fixed in auth.dart"));
    expect((await service.summarize(sessionId: "s1"))?.fromCache, isTrue);
  });

  test("sends each tool call as one line, without output or errors", () async {
    history.messages["s1"] = [
      MessageWithParts(
        info: const Message.assistant(
          id: "a1",
          sessionID: "s1",
          agent: null,
          modelID: null,
          providerID: null,
          time: null,
          notice: null,
        ),
        parts: [
          _tool(id: "t1", tool: "bash", status: ToolStatus.running, output: "PARTIAL-OUTPUT", error: null),
          _tool(id: "t2", tool: "read", status: ToolStatus.completed, output: "FULL-OUTPUT", error: null),
          _tool(id: "t3", tool: "edit", status: ToolStatus.error, output: null, error: "TOOL-ERROR"),
        ],
      ),
    ];

    await service.summarize(sessionId: "s1");

    final transcript = api.requests.single.transcript;
    expect(transcript, allOf(contains("bash"), contains("read"), contains("edit")));
    expect(transcript, isNot(anyOf(contains("PARTIAL-OUTPUT"), contains("FULL-OUTPUT"), contains("TOOL-ERROR"))));
  });

  test("through the real history, each tool call is one line, without output, errors or attachments", () async {
    final realHistory = createTestChatHistory().service;
    final realService = VoiceSummaryService(
      history: _StoredOnlyHistory(history: realHistory),
      sessions: _Sessions(),
      summaries: VoiceSummaryRepository(api: api),
      markdown: const SessionTranscriptMarkdownBuilder(),
      clock: Clock.fixed(DateTime.utc(2026, 12, 20)),
    );
    await realHistory.captureMessage(
      sessionId: "s1",
      message: const Message.assistant(
        id: "a1",
        sessionID: "s1",
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
    );
    for (final part in [
      _attachedTool(id: "t1", tool: "bash", status: ToolStatus.running, output: "PARTIAL-OUTPUT", error: null),
      _attachedTool(id: "t2", tool: "read", status: ToolStatus.completed, output: "FULL-OUTPUT", error: null),
      _attachedTool(id: "t3", tool: "edit", status: ToolStatus.error, output: null, error: "TOOL-ERROR"),
      const MessagePart.tool(
        id: "t4",
        sessionID: "s1",
        messageID: "a1",
        tool: "grep",
        state: ToolState.summary(
          status: ToolStatus.completed,
          title: "grep title",
          shellCommand: null,
          attachments: [_toolAttachment],
        ),
        sesoriTool: null,
        sesoriDetail: null,
      ),
      const MessagePart.text(id: "a1-text", sessionID: "s1", messageID: "a1", text: "All done."),
    ]) {
      await realHistory.capturePart(sessionId: "s1", part: part);
    }

    await realService.summarize(sessionId: "s1");

    final transcript = api.requests.single.transcript;
    expect(
      transcript,
      allOf(contains("bash"), contains("read"), contains("edit"), contains("grep"), contains("All done.")),
    );
    expect(
      transcript,
      isNot(
        anyOf(
          contains("PARTIAL-OUTPUT"),
          contains("FULL-OUTPUT"),
          contains("TOOL-ERROR"),
          contains("fixture.png"),
          contains("image/png"),
        ),
      ),
    );
  });

  test("returns null for a session without messages, without asking the server", () async {
    history.messages["s1"] = [];

    expect(await service.summarize(sessionId: "s1"), isNull);
    expect(api.requests, isEmpty);
  });

  test("shutdown aborts a summary being written", () async {
    api.waitForAbort = true;

    final pending = service.summarize(sessionId: "s1");
    await api.started.future;
    service.beginShutdown();

    await expectLater(pending, throwsA(isA<http.RequestAbortedException>()));
    expect(api.abortSignals.single.isAborted, isTrue);
  });
}

MessageWithParts _message({required String id, required String text, required bool user}) => MessageWithParts(
  info: user
      ? Message.user(
          id: id,
          sessionID: "s1",
          agent: null,
          time: null,
          promptId: null,
          invocation: null,
          handoff: null,
        )
      : Message.assistant(
          id: id,
          sessionID: "s1",
          agent: null,
          modelID: null,
          providerID: null,
          time: null,
          notice: null,
        ),
  parts: [MessagePart.text(id: "$id-text", sessionID: "s1", messageID: id, text: text)],
);

MessageWithParts _assistant({required String id, required String text, required int? completed}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "s1",
    agent: null,
    modelID: null,
    providerID: null,
    time: MessageTime(created: 1, completed: completed),
    notice: null,
  ),
  parts: [MessagePart.text(id: "$id-text", sessionID: "s1", messageID: id, text: text)],
);

MessagePart _tool({
  required String id,
  required String tool,
  required ToolStatus status,
  required String? output,
  required String? error,
}) => MessagePart.tool(
  id: id,
  sessionID: "s1",
  messageID: "a1",
  tool: tool,
  state: ToolState(status: status, title: "$tool title", shellCommand: null, output: output, error: error),
  sesoriTool: null,
  sesoriDetail: null,
);

const _toolAttachment = MessageAttachment.remoteUrl(
  mime: "image/png",
  url: "https://example.test/fixture.png",
  filename: "fixture.png",
);

MessagePart _attachedTool({
  required String id,
  required String tool,
  required ToolStatus status,
  required String? output,
  required String? error,
}) => MessagePart.tool(
  id: id,
  sessionID: "s1",
  messageID: "a1",
  tool: tool,
  state: ToolState(
    status: status,
    title: "$tool title",
    shellCommand: null,
    output: output,
    error: error,
    attachments: const [_toolAttachment],
  ),
  sesoriTool: null,
  sesoriDetail: null,
);

/// The real history service and its projection, read from its store alone:
/// these tests have no harness to bring it up to date from.
final class _StoredOnlyHistory({required final ChatHistoryService _history}) implements ChatHistoryService {
  @override
  Future<SessionMessagesPage> getSessionMessages({
    required String sessionId,
    required HistoryWindow window,
    required MessageAttachmentDelivery attachmentDelivery,
    required ToolOutputDelivery toolOutputDelivery,
    required bool storedOnly,
    required bool backgroundRefresh,
  }) => _history.getSessionMessages(
    sessionId: sessionId,
    window: window,
    attachmentDelivery: attachmentDelivery,
    toolOutputDelivery: toolOutputDelivery,
    storedOnly: true,
    backgroundRefresh: backgroundRefresh,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _History() implements ChatHistoryService {
  final Map<String, List<MessageWithParts>> messages = {};

  @override
  Future<SessionMessagesPage> getSessionMessages({
    required String sessionId,
    required HistoryWindow window,
    required MessageAttachmentDelivery attachmentDelivery,
    required ToolOutputDelivery toolOutputDelivery,
    required bool storedOnly,
    required bool backgroundRefresh,
  }) async {
    final all = messages[sessionId] ?? const <MessageWithParts>[];
    final page = switch (window) {
      HistoryWindowAll() => all,
      HistoryWindowNewest(:final limit) => all.sublist(all.length - limit < 0 ? 0 : all.length - limit),
      HistoryWindowThrough() || HistoryWindowFrom() => throw UnimplementedError(),
    };
    return (
      messages: page,
      nextCursor: null,
      replayedPromptDefaults: null,
      awaitingHarnessSync: false,
      userMessagesBefore: 0,
      promptBefore: const SessionPromptBefore.none(),
      cannotContinueMessage: null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Sessions() implements SessionRepository {
  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => Session(
    id: sessionId,
    pluginId: "opencode",
    projectID: "/fixture",
    directory: "/fixture",
    parentID: null,
    title: "Login bug",
    time: const SessionTime(created: 1, updated: 2, archived: null),
    promptDefaults: null,
    branchName: null,
    lastUserActivityAt: null,
    autoContinuation: null,
    approvalOverride: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Api() implements SesoriServerApi {
  final List<GenerateVoiceSummaryRequest> requests = [];
  final List<AbortSignal> abortSignals = [];
  final Completer<void> started = Completer<void>();
  Object? failure;

  /// The gate each request waits for before it answers or fails, by its
  /// 1-based call number.
  final Map<int, Completer<void>> gates = {};

  /// Whether a request waits until it is aborted.
  bool waitForAbort = false;

  @override
  Future<GenerateVoiceSummaryResponse> generateVoiceSummary({
    required GenerateVoiceSummaryRequest request,
    required AbortSignal abortSignal,
  }) async {
    requests.add(request);
    abortSignals.add(abortSignal);
    if (!started.isCompleted) started.complete();
    final call = requests.length;
    final gate = gates[call];
    if (gate != null) await gate.future;
    final failure = this.failure;
    if (failure != null) throw failure;
    if (waitForAbort) {
      final aborted = Completer<void>();
      abortSignal.aborts.listen((_) => aborted.complete());
      await aborted.future;
      throw http.RequestAbortedException(Uri.parse("https://auth.example.test/sessions/voice-summary"));
    }
    return GenerateVoiceSummaryResponse(summary: "Summary $call", generationMs: 900);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
