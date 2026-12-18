import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/repositories/mappers/session_transcript_markdown_builder.dart";
import "package:sesori_bridge/src/repositories/models/history_window.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/transcript_summary_repository.dart";
import "package:sesori_bridge/src/services/chat_history_service.dart";
import "package:sesori_bridge/src/services/harness_handoff_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, LogLevel;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/log_capture.dart";

void main() {
  late _History history;
  late _Transcripts transcripts;
  late _Summaries summaries;

  setUp(() {
    history = _History();
    transcripts = _Transcripts();
    summaries = _Summaries();
    history.messages["old"] = [
      _message(id: "u1", sessionId: "old", text: "Fix the login bug", user: true),
      _message(id: "a1", sessionId: "old", text: "Fixed in auth.dart", user: false),
    ];
  });

  HarnessHandoffService service({Duration timeout = const Duration(seconds: 5)}) => HarnessHandoffService(
    sessions: _Sessions(),
    history: history,
    transcripts: transcripts,
    markdown: const SessionTranscriptMarkdownBuilder(),
    summaries: summaries,
    clock: Clock.fixed(DateTime.utc(2026, 12, 18)),
    summaryTimeout: timeout,
  );

  Future<HarnessHandoff> handOff(HarnessHandoffService service) => service.handOff(
    memberName: "Scout",
    previousSessionId: "old",
    previousHarnessName: "OpenCode",
    newSessionId: "new",
    pluginId: "claude",
    accountId: "work",
  );

  test("saves the transcript and has the new harness summarise it, on the new session's account", () async {
    final logs = captureLogOutput();
    final level = Log.level;
    Log.level = LogLevel.verbose;
    addTearDown(() => Log.level = level);

    final result = await handOff(service());

    expect(
      result,
      const HarnessHandoff.summarized(
        summary: "They fixed the login bug.",
        transcriptPath: "/transcripts/new/earlier-conversation.md",
      ),
    );
    expect(
      utf8.decode(transcripts.saved["new"] ?? const []),
      allOf(contains("Fix the login bug"), contains("auth.dart")),
    );
    final call = summaries.calls.single;
    expect((call.pluginId, call.accountId), ("claude", "work"));
    expect(call.prompt, allOf(startsWith("Scout moves"), contains("Fixed in auth.dart")));
    expect(call.deadline, DateTime.utc(2026, 12, 18).add(const Duration(seconds: 5)));
    expect(
      logs.text,
      allOf(contains("Summarised session old"), isNot(contains("login bug")), isNot(contains("auth.dart"))),
    );
  });

  test("another running harness summarises on its computer's login when the new one can't", () async {
    summaries.summarizer = "codex";

    expect(await handOff(service()), isA<HarnessHandoffSummarized>());
    expect((summaries.calls.single.pluginId, summaries.calls.single.accountId), ("codex", null));
  });

  test("with no harness that can summarise, the hand-off keeps the transcript path only", () async {
    summaries.summarizer = null;

    expect(
      await handOff(service()),
      const HarnessHandoff.failed(transcriptPath: "/transcripts/new/earlier-conversation.md"),
    );
    expect(summaries.calls, isEmpty);
  });

  test("a failed summary keeps the transcript path", () async {
    summaries.reply = () async => throw StateError("exit code 1");

    expect(
      await handOff(service()),
      const HarnessHandoff.failed(transcriptPath: "/transcripts/new/earlier-conversation.md"),
    );
  });

  test("a summary past the time cap is a failure", () async {
    summaries.reply = () => Completer<String>().future;

    final result = await handOff(service(timeout: const Duration(milliseconds: 50)));

    expect(result, const HarnessHandoff.failed(transcriptPath: "/transcripts/new/earlier-conversation.md"));
  });

  test("a transcript that cannot be saved fails without summarising", () async {
    transcripts.failure = StateError("disk full");

    expect(await handOff(service()), const HarnessHandoff.failed(transcriptPath: null));
    expect(summaries.calls, isEmpty);
  });

  test("a long transcript is cut to its newest part in the prompt and saved whole", () async {
    history.messages["old"] = [
      _message(
        id: "u1",
        sessionId: "old",
        text: "OLDEST ${"x" * HarnessHandoffService.maxInlineTranscriptLength}",
        user: true,
      ),
      _message(id: "a1", sessionId: "old", text: "NEWEST", user: false),
    ];

    await handOff(service());

    expect(
      summaries.calls.single.prompt,
      allOf(contains("the newest part of"), contains("NEWEST"), isNot(contains("OLDEST"))),
    );
    expect(utf8.decode(transcripts.saved["new"] ?? const []), contains("OLDEST"));
  });
}

final class _Summaries() implements TranscriptSummaryRepository {
  String? summarizer = "claude";
  Future<String> Function() reply = () async => "  They fixed the login bug.\n";
  final List<({String pluginId, String prompt, String? accountId, DateTime deadline})> calls = [];

  @override
  String? summarizerFor({required String preferredPluginId}) => summarizer;

  @override
  Future<String> summarize({
    required String pluginId,
    required String prompt,
    required String? accountId,
    required DateTime deadline,
  }) {
    calls.add((pluginId: pluginId, prompt: prompt, accountId: accountId, deadline: deadline));
    return reply();
  }
}

MessageWithParts _message({
  required String id,
  required String sessionId,
  required String text,
  required bool user,
}) => MessageWithParts(
  info: user
      ? Message.user(
          id: id,
          sessionID: sessionId,
          agent: null,
          time: null,
          promptId: null,
          invocation: null,
          handoff: null,
        )
      : Message.assistant(
          id: id,
          sessionID: sessionId,
          agent: null,
          modelID: null,
          providerID: null,
          time: null,
          notice: null,
        ),
  parts: [MessagePart.text(id: "$id-text", sessionID: sessionId, messageID: id, text: text)],
);

Session _session({required String id}) => Session(
  id: id,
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

final class _Sessions() implements SessionRepository {
  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => _session(id: sessionId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _History() implements ChatHistoryService {
  final Map<String, List<MessageWithParts>> messages = {};

  @override
  Future<void> backfillSession({required String sessionId}) async {}

  @override
  Future<SessionMessagesPage> getSessionMessages({
    required String sessionId,
    required HistoryWindow window,
    required MessageAttachmentDelivery attachmentDelivery,
    required ToolOutputDelivery toolOutputDelivery,
    required bool storedOnly,
    required bool backgroundRefresh,
  }) async => (
    messages: messages[sessionId] ?? const [],
    nextCursor: null,
    replayedPromptDefaults: null,
    awaitingHarnessSync: false,
    userMessagesBefore: 0,
    cannotContinueMessage: null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Transcripts() implements PromptUploadRepository {
  final Map<String, List<int>> saved = {};
  Object? failure;

  @override
  Future<String> save({required String sessionId, required List<int> bytes, required String filename}) async {
    if (failure case final failure?) throw failure;
    saved[sessionId] = bytes;
    return "/transcripts/$sessionId/$filename";
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
