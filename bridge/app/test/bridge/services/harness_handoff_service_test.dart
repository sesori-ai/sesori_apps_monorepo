import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/repositories/mappers/session_transcript_markdown_builder.dart";
import "package:sesori_bridge/src/repositories/models/history_window.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/hidden_session_tracker.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_bridge/src/services/chat_history_service.dart";
import "package:sesori_bridge/src/services/harness_handoff_service.dart";
import "package:sesori_bridge/src/services/session_cleanup_result.dart";
import "package:sesori_bridge/src/services/session_creation_service.dart";
import "package:sesori_bridge/src/services/session_deletion_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show BridgeSseSessionError, Log, LogLevel;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/log_capture.dart";

void main() {
  late _History history;
  late _Creation creation;
  late _Prompts prompts;
  late _Deletion deletion;
  late _Events events;
  late _Transcripts transcripts;
  late HiddenSessionTracker hidden;

  setUp(() {
    history = _History();
    creation = _Creation();
    prompts = _Prompts();
    deletion = _Deletion();
    events = _Events();
    transcripts = _Transcripts();
    hidden = HiddenSessionTracker();
    history.messages["old"] = [
      _message(id: "u1", sessionId: "old", text: "Fix the login bug", user: true),
      _message(id: "a1", sessionId: "old", text: "Fixed in auth.dart", user: false),
    ];
  });

  HarnessHandoffService service({Duration timeout = const Duration(seconds: 5)}) => HarnessHandoffService(
    sessions: _Sessions(),
    history: history,
    sessionCreation: creation,
    prompts: prompts,
    deletion: deletion,
    events: events,
    transcripts: transcripts,
    markdown: const SessionTranscriptMarkdownBuilder(),
    hidden: hidden,
    clock: Clock.fixed(DateTime.utc(2026, 12, 17)),
    summaryTimeout: timeout,
  );

  Future<HarnessHandoff> handOff(HarnessHandoffService service) => service.handOff(
    memberName: "Scout",
    previousSessionId: "old",
    previousHarnessName: "OpenCode",
    newSessionId: "new",
    pluginId: "claude",
    accountId: "acc-1",
    model: null,
  );

  /// The throwaway session answers [reply], hidden while it runs.
  void answer({required String reply}) => prompts.onSend = (sessionId) {
    expect(hidden.isHidden(sessionId: sessionId), isTrue);
    history.messages[sessionId] = [
      _message(id: "p", sessionId: sessionId, text: "prompt", user: true),
      _message(id: "r", sessionId: sessionId, text: reply, user: false),
    ];
    events.emit(sessionId: sessionId, error: false);
  };

  test("saves the transcript, summarises it on the new harness, and deletes the throwaway session", () async {
    final logs = captureLogOutput();
    final level = Log.level;
    Log.level = LogLevel.verbose;
    addTearDown(() => Log.level = level);
    answer(reply: "They fixed the login bug.");

    final result = await handOff(service());

    expect(
      result,
      isA<HarnessHandoffSummarized>()
          .having((r) => r.summary, "summary", "They fixed the login bug.")
          .having((r) => r.transcriptPath, "transcriptPath", "/transcripts/new/earlier-conversation.md"),
    );
    final transcript = utf8.decode(transcripts.saved["new"] ?? const []);
    expect(transcript, allOf(contains("Fix the login bug"), contains("Fixed in auth.dart")));
    expect(creation.created, [(pluginId: "claude", accountId: "acc-1")]);
    expect(prompts.prompts.single, allOf(startsWith("Scout moves"), contains("Fixed in auth.dart")));
    expect(deletion.deleted, ["throwaway-1"]);
    expect(hidden.isHidden(sessionId: "throwaway-1"), isFalse);
    expect(
      logs.text,
      allOf(
        contains("Summarised session old"),
        contains("Deleted the summary session throwaway-1"),
        isNot(contains("login bug")),
        isNot(contains("auth.dart")),
      ),
    );
  });

  test("a turn that errors is a failure that keeps the transcript, and the session is deleted", () async {
    prompts.onSend = (sessionId) => events.emit(sessionId: sessionId, error: true);

    final result = await handOff(service());

    expect(
      result,
      isA<HarnessHandoffFailed>().having(
        (r) => r.transcriptPath,
        "transcriptPath",
        "/transcripts/new/earlier-conversation.md",
      ),
    );
    expect(deletion.deleted, ["throwaway-1"]);
  });

  test("a summary past the time cap is a failure, and the session is still deleted", () async {
    final result = await handOff(service(timeout: const Duration(milliseconds: 50)));

    expect(result, isA<HarnessHandoffFailed>().having((r) => r.transcriptPath, "transcriptPath", isNotNull));
    await pumpEventQueue();
    expect(deletion.deleted, ["throwaway-1"]);
    expect(hidden.isHidden(sessionId: "throwaway-1"), isFalse);
  });

  test("a transcript that cannot be saved fails without starting a session", () async {
    transcripts.failure = StateError("disk full");

    final result = await handOff(service());

    expect(result, isA<HarnessHandoffFailed>().having((r) => r.transcriptPath, "transcriptPath", isNull));
    expect(creation.created, isEmpty);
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
    answer(reply: "Summary.");

    await handOff(service());

    expect(
      prompts.prompts.single,
      allOf(contains("the newest part of"), contains("NEWEST"), isNot(contains("OLDEST"))),
    );
    expect(utf8.decode(transcripts.saved["new"] ?? const []), contains("OLDEST"));
  });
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

final class _Creation() implements SessionCreationService {
  final List<({String pluginId, String? accountId})> created = [];

  @override
  Future<Session> createSesoriSession({
    required String pluginId,
    required String? accountId,
    required String? projectId,
    required PromptModel? model,
    required StoredSession? inFolderOf,
    required Future<void> Function({required String sessionId}) register,
  }) async {
    created.add((pluginId: pluginId, accountId: accountId));
    final id = "throwaway-${created.length}";
    await register(sessionId: id);
    return _session(id: id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Prompts() implements SessionPromptService {
  final List<String> prompts = [];
  void Function(String sessionId)? onSend;

  @override
  Future<void> sendPrompt({
    required String sessionId,
    required String? promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required String? command,
    required CommandSource? commandSource,
    required BridgePromptMark? mark,
  }) async {
    prompts.add(
      [
        for (final part in parts)
          if (part case PromptPartText(:final text)) text,
      ].join(),
    );
    onSend?.call(sessionId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Deletion() implements SessionDeletionService {
  final List<String> deleted = [];

  @override
  Future<CleanupResult> deleteSession({
    required String sessionId,
    required bool deleteWorktree,
    required bool force,
    required bool deleteSessionFolder,
  }) async {
    deleted.add(sessionId);
    return CleanupSuccess();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Events() implements SessionEventDispatcher {
  final StreamController<NormalizedSourcedBridgeEvent> _controller = StreamController.broadcast(sync: true);

  @override
  Stream<NormalizedSourcedBridgeEvent> get events => _controller.stream;

  void emit({required String sessionId, required bool error}) => _controller.add((
    pluginId: "claude",
    generation: 1,
    event: error
        ? NormalizedOtherEvent(event: BridgeSseSessionError(sessionID: sessionId))
        : NormalizedStatusEvent(sessionId: sessionId, status: const SessionStatus.idle()),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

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
