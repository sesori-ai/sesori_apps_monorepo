import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/repositories/mappers/session_transcript_markdown_builder.dart";
import "package:sesori_bridge/src/repositories/models/history_window.dart";
import "package:sesori_bridge/src/repositories/models/side_question_ask_result.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/chat_history_service.dart";
import "package:sesori_bridge/src/services/harness_handoff_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Log, LogLevel, PluginSideAnswer, PluginSideAnswered, PluginSideExchange, SideQuestionPluginApi;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/log_capture.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late _History history;
  late _Transcripts transcripts;
  late _Sessions sessions;

  setUp(() {
    history = _History();
    transcripts = _Transcripts();
    sessions = _Sessions(transcripts: transcripts);
    history.messages["old"] = [
      _message(id: "u1", sessionId: "old", text: "Fix the login bug", user: true),
      _message(id: "a1", sessionId: "old", text: "Fixed in auth.dart", user: false),
    ];
  });

  HarnessHandoffService service({Duration timeout = const Duration(seconds: 5)}) => HarnessHandoffService(
    sessions: sessions,
    history: history,
    transcripts: transcripts,
    markdown: const SessionTranscriptMarkdownBuilder(),
    clock: Clock.fixed(DateTime.utc(2026, 12, 18)),
    summaryTimeout: timeout,
  );

  Future<HarnessHandoff> handOff(HarnessHandoffService service) => service.handOff(
    memberName: "Scout",
    previousSessionId: "old",
    previousHarnessName: "Claude Code",
    newSessionId: "new",
  );

  const transcriptOnly = HarnessHandoff.failed(transcriptPath: "/transcripts/new/earlier-conversation.md");

  test("saves the transcript, then asks the old session for a summary as a side question", () async {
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
    final ask = sessions.asked.single;
    expect(ask.sessionId, "old");
    expect(ask.history, isEmpty);
    expect(ask.question, allOf(startsWith("Scout moves"), contains("hand-off summary")));
    expect(sessions.savedBeforeAsk, isTrue);
    expect(
      logs.text,
      allOf(contains("summarised itself"), isNot(contains("login bug")), isNot(contains("auth.dart"))),
    );
  });

  test("an old harness that answers no side questions leaves the transcript path only", () async {
    sessions.reply = () async => const SideQuestionRefused(reason: SideQuestionRefusal.harnessUnsupported);

    expect(await handOff(service()), transcriptOnly);
  });

  test("a failed ask, as when the old harness is signed out or out of quota, keeps the transcript path", () async {
    sessions.reply = () async => throw StateError("not signed in");

    expect(await handOff(service()), transcriptOnly);
  });

  test("an empty answer keeps the transcript path", () async {
    sessions.reply = () async => const SideQuestionAnswered(text: "  \n", notice: null);

    expect(await handOff(service()), transcriptOnly);
  });

  test("an answer past the time cap keeps the transcript path", () async {
    sessions.reply = () => Completer<SideQuestionAskResult>().future;

    expect(await handOff(service(timeout: const Duration(milliseconds: 50))), transcriptOnly);
  });

  test("a transcript that cannot be saved fails without asking", () async {
    transcripts.failure = StateError("disk full");

    expect(await handOff(service()), const HarnessHandoff.failed(transcriptPath: null));
    expect(sessions.asked, isEmpty);
  });

  test("an old harness without side questions is never asked, nor its plugin started", () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final plugin = _SideQuestionPlugin();
    addTearDown(plugin.close);
    final runtime = createTestPluginRuntime(plugins: [plugin]);
    final started = runtime.useStarted = Completer<void>();
    await recordSessionBinding(
      database: db,
      sessionId: "old",
      backendSessionId: "backend-old",
      pluginId: plugin.id,
      projectId: "/repo",
      parentSessionId: null,
    );
    final handoffs = HarnessHandoffService(
      sessions: singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
        runtime: runtime,
      ),
      history: history,
      transcripts: transcripts,
      markdown: const SessionTranscriptMarkdownBuilder(),
      clock: Clock.fixed(DateTime.utc(2026, 12, 18)),
      summaryTimeout: const Duration(seconds: 5),
    );

    expect(await handOff(handoffs), transcriptOnly);
    expect(plugin.asks, isEmpty);
    expect(started.isCompleted, isFalse);
  });
}

class _SideQuestionPlugin() extends FakeBridgePlugin implements SideQuestionPluginApi {
  final List<String> asks = [];

  @override
  Future<PluginSideAnswer> askSideQuestion({
    required String? accountId,
    required String sessionId,
    required String question,
    required List<PluginSideExchange> history,
  }) async {
    asks.add(sessionId);
    return const PluginSideAnswered(text: "answer", notice: null);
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

final class _Sessions({required final _Transcripts transcripts}) implements SessionRepository {
  Future<SideQuestionAskResult> Function() reply = () async =>
      const SideQuestionAnswered(text: "  They fixed the login bug.\n", notice: null);
  final List<({String sessionId, String question, List<PluginSideExchange> history})> asked = [];

  /// Whether the transcript was saved when the old session was asked.
  bool savedBeforeAsk = false;

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => _session(id: sessionId);

  @override
  Future<SideQuestionAskResult> askSideQuestion({
    required String sessionId,
    required String question,
    required List<PluginSideExchange> history,
  }) {
    asked.add((sessionId: sessionId, question: question, history: history));
    savedBeforeAsk = transcripts.saved.containsKey("new");
    return reply();
  }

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
    promptBefore: const SessionPromptBefore.none(),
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
