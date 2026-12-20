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
    api.gate = gate;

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
      ..gate = gate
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
    api
      ..gate = null
      ..failure = null;

    final summary = await service.summarize(sessionId: "s1");

    expect(summary, (summary: "Summary 2", generationMs: 900, fromCache: false));
    expect(api.requests, hasLength(2));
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
      HistoryWindowThrough() => throw UnimplementedError(),
    };
    return (
      messages: page,
      nextCursor: null,
      replayedPromptDefaults: null,
      awaitingHarnessSync: false,
      userMessagesBefore: 0,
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

  /// When set, a request waits for it before it answers or fails.
  Completer<void>? gate;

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
    final gate = this.gate;
    if (gate != null) await gate.future;
    final failure = this.failure;
    if (failure != null) throw failure;
    if (waitForAbort) {
      final aborted = Completer<void>();
      abortSignal.aborts.listen((_) => aborted.complete());
      await aborted.future;
      throw http.RequestAbortedException(Uri.parse("https://auth.example.test/sessions/voice-summary"));
    }
    return GenerateVoiceSummaryResponse(summary: "Summary ${requests.length}", generationMs: 900);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
