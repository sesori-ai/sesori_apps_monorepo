import "dart:convert";
import "dart:typed_data";

import "package:sesori_bridge/src/repositories/chat_history_repository.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";

void main() {
  group("open tool part finalization", () {
    test("rewrites stored pending and running tool parts to error", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t1", messageId: "m1", status: ToolStatus.running),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t2", messageId: "m1", status: ToolStatus.pending),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t3", messageId: "m1", status: ToolStatus.completed, output: "done"),
      );

      final finalized = await history.service.finalizeOpenToolParts(sessionId: "ses_a");

      expect(finalized, hasLength(2));
      final stored = await _storedParts(history: history, sessionId: "ses_a");
      final t1 = _stateOf(stored["t1"] ?? fail("missing part t1"));
      expect(t1.status, ToolStatus.error);
      expect(t1.error, "The turn ended before this tool reported a result.");
      expect(_stateOf(stored["t2"] ?? fail("missing part t2")).status, ToolStatus.error);
      final t3 = _stateOf(stored["t3"] ?? fail("missing part t3"));
      expect(t3.status, ToolStatus.completed);
      expect(t3.output, "done", reason: "terminal parts stay untouched");
    });

    test("finalizes an open subtask part to cancelled without error text", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _subtaskPart(id: "s1", messageId: "m1", status: ToolStatus.running),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _subtaskPart(id: "s2", messageId: "m1", status: ToolStatus.completed),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _subtaskPart(id: "s3", messageId: "m1", status: null),
      );

      final finalized = await history.service.finalizeOpenToolParts(sessionId: "ses_a");

      expect(finalized.map((shapes) => shapes.inlinePart.id), ["s1"]);
      final stored = await _storedParts(history: history, sessionId: "ses_a");
      final swept = stored["s1"];
      if (swept is! MessagePartSubtask) fail("expected subtask part s1, got $swept");
      expect(swept.taskState?.status, ToolStatus.cancelled);
      expect(swept.taskState, isA<ToolStateFull>().having((state) => state.error, "error", isNull));
      expect(swept.childSessionID, "child-1");
      expect(
        stored["s2"],
        isA<MessagePartSubtask>().having((part) => part.taskState?.status, "taskState.status", ToolStatus.completed),
      );
      expect(
        stored["s3"],
        isA<MessagePartSubtask>().having((part) => part.taskState, "taskState", isNull),
        reason: "OpenCode shape is untouched",
      );
    });

    test("finalizes a running compaction to failed and leaves settled ones alone", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      const completed = CompactionState.completed(summary: "## Goal", freedTokens: 142000, trigger: null);
      const failed = CompactionState.failed(reason: CompactionFailureReason.nothingToCompact);
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _compactionPart(
          id: "c1",
          messageId: "m1",
          state: const CompactionState.running(summary: "## Go"),
        ),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _compactionPart(id: "c2", messageId: "m1", state: completed),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _compactionPart(id: "c3", messageId: "m1", state: failed),
      );

      final finalized = await history.service.finalizeOpenToolParts(sessionId: "ses_a");

      expect(finalized.map((shapes) => shapes.inlinePart.id), ["c1"]);
      final stored = await _storedParts(history: history, sessionId: "ses_a");
      expect(
        stored["c1"],
        isA<MessagePartCompaction>().having(
          (part) => part.state,
          "state",
          const CompactionState.failed(reason: CompactionFailureReason.turnEnded),
        ),
      );
      expect(stored["c2"], isA<MessagePartCompaction>().having((part) => part.state, "state", completed));
      expect(stored["c3"], isA<MessagePartCompaction>().having((part) => part.state, "state", failed));
    });

    test("keeps shell command and output of a finalized part", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(
          id: "t1",
          messageId: "m1",
          status: ToolStatus.running,
          shellCommand: "git status",
          output: "partial",
        ),
      );

      await history.service.finalizeOpenToolParts(sessionId: "ses_a");

      final stored = await _storedParts(history: history, sessionId: "ses_a");
      final t1 = _stateOf(stored["t1"] ?? fail("missing part t1"));
      expect(t1.shellCommand, "git status");
      expect(t1.output, "partial");
    });

    test("keeps the stored attachments of a finalized part", () async {
      final history = createTestChatHistory();
      final imageBytes = Uint8List.fromList([1, 2, 3, 4]);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: MessagePart.tool(
          id: "t1",
          sessionID: "ses_a",
          messageID: "m1",
          tool: "Read",
          state: ToolState(
            status: ToolStatus.running,
            title: null,
            shellCommand: null,
            output: null,
            error: null,
            attachments: [
              MessageAttachment.inlineImage(mime: "image/png", base64: base64Encode(imageBytes), filename: "a.png"),
            ],
          ),
          sesoriTool: null,
          sesoriDetail: null,
        ),
      );

      await history.service.finalizeOpenToolParts(sessionId: "ses_a");

      final page = await history.repository.getSessionMessages(
        sessionId: "ses_a",
        storageScope: testAttachmentStorageScope(sessionId: "ses_a"),
        attachmentProjection: const StoredReferenceMessageAttachmentProjection(bridgeId: "br_test1234"),
      );
      final state = _stateOf(page.messages.single.parts.single);
      expect(state.status, ToolStatus.error);
      expect(
        state.attachments.single,
        isA<MessageAttachmentStoredImage>().having((image) => image.byteLength, "byteLength", imageBytes.length),
      );
    });

    test("returns both delivery shapes for each finalized part", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t1", messageId: "m1", status: ToolStatus.running),
      );

      final finalized = await history.service.finalizeOpenToolParts(sessionId: "ses_a");

      final shapes = finalized.single;
      expect(_stateOf(shapes.inlinePart).status, ToolStatus.error);
      expect(_stateOf(shapes.storedReferencePart).status, ToolStatus.error);
      expect(shapes.inlinePart.id, "t1");
    });

    test("ignores non-tool parts and sessions with nothing open", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _textPart(id: "p1", messageId: "m1", text: "running"),
      );

      expect(await history.service.finalizeOpenToolParts(sessionId: "ses_a"), isEmpty);
      final stored = await _storedParts(history: history, sessionId: "ses_a");
      expect(stored["p1"], isA<MessagePartText>().having((part) => part.text, "text", "running"));
    });

    test("does not advance the session's freshness marks", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t1", messageId: "m1", status: ToolStatus.running),
      );
      final before = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");

      await history.service.finalizeOpenToolParts(sessionId: "ses_a");

      final after = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      expect(after.watermark, before.watermark);
      expect(after.backendActivityAt, before.backendActivityAt);
      expect(after.syncedAt, before.syncedAt);
    });

    test("a backfill read finalizes imported open tool parts when the session is not busy", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          MessageWithParts(
            info: _message(id: "m1"),
            parts: [_toolPart(id: "t1", messageId: "m1", status: ToolStatus.pending)],
          ),
        ],
        status: const SessionStatus.idle(),
      );
      final history = createTestChatHistory(sessionRepository: repository);

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(_stateOf(served.single.parts.single).status, ToolStatus.error);
    });

    test("a backfill read leaves open tool parts alone while the session is busy", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          MessageWithParts(
            info: _message(id: "m1"),
            parts: [_toolPart(id: "t1", messageId: "m1", status: ToolStatus.running)],
          ),
        ],
        status: const SessionStatus.busy(since: null),
      );
      final history = createTestChatHistory(sessionRepository: repository);

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(_stateOf(served.single.parts.single).status, ToolStatus.running);
    });

    test("a fresh store still finalizes open tool parts left by an abrupt death", () async {
      // Live captures keep the store fresh, so no backfill runs. A bridge that
      // died mid-turn never saw an idle event; the stranded part must still be
      // finalized when the transcript is served from the store.
      final repository = _FakeSessionRepository(transcript: const [], status: const SessionStatus.idle());
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t1", messageId: "m1", status: ToolStatus.running),
      );

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(_stateOf(served.single.parts.single).status, ToolStatus.error);
    });

    test("a backfill read finalizes an imported running compaction when the session is not busy", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          MessageWithParts(
            info: _message(id: "m1"),
            parts: [_compactionPart(id: "c1", messageId: "m1", state: const CompactionState.running(summary: null))],
          ),
        ],
        status: const SessionStatus.idle(),
      );
      final history = createTestChatHistory(sessionRepository: repository);

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect((served.single.parts.single as MessagePartCompaction).state, isA<CompactionStateFailed>());
    });

    test("a fresh store finalizes a running compaction left by an abrupt death", () async {
      final repository = _FakeSessionRepository(transcript: const [], status: const SessionStatus.idle());
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _compactionPart(id: "c1", messageId: "m1", state: const CompactionState.running(summary: null)),
      );

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(
        (served.single.parts.single as MessagePartCompaction).state,
        const CompactionState.failed(reason: CompactionFailureReason.turnEnded),
      );
    });

    test("a fresh store with a busy session keeps its running tool", () async {
      final repository = _FakeSessionRepository(transcript: const [], status: const SessionStatus.busy(since: null));
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t1", messageId: "m1", status: ToolStatus.running),
      );

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(_stateOf(served.single.parts.single).status, ToolStatus.running);
    });

    test("a read mid-compaction keeps the running row while the plugin reports busy, then it settles once", () async {
      // A plugin whose harness compacts outside a prompt turn (Oh My Pi's idle
      // compaction) reports the session busy until the compaction ends.
      final repository = _FakeSessionRepository(transcript: const [], status: const SessionStatus.busy(since: null));
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _compactionPart(id: "c1", messageId: "m1", state: const CompactionState.running(summary: null)),
      );

      final midway = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;
      expect((midway.single.parts.single as MessagePartCompaction).state, const CompactionState.running(summary: null));

      const completed = CompactionState.completed(summary: null, freedTokens: null, trigger: CompactionTrigger.auto);
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _compactionPart(id: "c1", messageId: "m1", state: completed),
      );
      repository.status = const SessionStatus.idle();
      expect(await history.service.finalizeOpenToolParts(sessionId: "ses_a"), isEmpty);

      final settled = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;
      expect((settled.single.parts.single as MessagePartCompaction).state, completed);
    });

    test("a fresh store without open tool parts is served without a status read", () async {
      final repository = _FakeSessionRepository(transcript: const [], status: null);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _toolPart(id: "t1", messageId: "m1", status: ToolStatus.completed, output: "done"),
      );

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(_stateOf(served.single.parts.single).status, ToolStatus.completed);
      expect(repository.statusReads, isZero, reason: "a page with no open tool needs no status query");
    });

    test("an unobservable session status sweeps: a stopped backend hosts no live tool", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          MessageWithParts(
            info: _message(id: "m1"),
            parts: [_toolPart(id: "t1", messageId: "m1", status: ToolStatus.running)],
          ),
        ],
        status: null,
      );
      final history = createTestChatHistory(sessionRepository: repository);

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(_stateOf(served.single.parts.single).status, ToolStatus.error);
    });
  });
}

Future<Map<String, MessagePart>> _storedParts({
  required TestChatHistory history,
  required String sessionId,
}) async {
  final page = await history.repository.getSessionMessages(
    sessionId: sessionId,
    storageScope: testAttachmentStorageScope(sessionId: sessionId),
  );
  return {
    for (final message in page.messages)
      for (final part in message.parts) part.id: part,
  };
}

Message _message({required String id}) => Message.user(
  invocation: null,
  handoff: null,
  id: id,
  sessionID: "ses_a",
  agent: null,
  promptId: null,
  time: const MessageTime(created: 1, completed: null),
);

MessagePart _toolPart({
  required String id,
  required String messageId,
  required ToolStatus status,
  String? shellCommand,
  String? output,
}) => MessagePart.tool(
  id: id,
  sessionID: "ses_a",
  messageID: messageId,
  tool: "Edit",
  state: ToolState(status: status, title: shellCommand, shellCommand: shellCommand, output: output, error: null),
  sesoriTool: null,
  sesoriDetail: null,
);

MessagePart _subtaskPart({required String id, required String messageId, required ToolStatus? status}) =>
    MessagePart.subtask(
      id: id,
      sessionID: "ses_a",
      messageID: messageId,
      prompt: "do the thing",
      description: "Sub-agent",
      agent: "general-purpose",
      taskState: status == null
          ? null
          : ToolState(
              status: status,
              title: null,
              shellCommand: null,
              output: null,
              error: null,
              attachments: const [],
            ),
      childSessionID: "child-1",
    );

MessagePart _textPart({required String id, required String messageId, required String text}) => MessagePart.text(
  id: id,
  sessionID: "ses_a",
  messageID: messageId,
  text: text,
);

MessagePart _compactionPart({required String id, required String messageId, required CompactionState state}) =>
    MessagePart.compaction(id: id, sessionID: "ses_a", messageID: messageId, state: state);

ToolStateFull _stateOf(MessagePart part) => (part as MessagePartTool).state as ToolStateFull;

class _FakeSessionRepository({
  required final List<MessageWithParts> transcript,
  required var SessionStatus? status,
}) implements SessionRepository {
  int statusReads = 0;

  @override
  Future<SessionMessagesSnapshot> getSessionMessages({required String sessionId}) async => (
    messages: transcript,
    promptDefaults: null,
  );

  @override
  Future<SessionStatus?> getSessionStatus({required String sessionId}) async {
    statusReads++;
    return status;
  }

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => StoredSession(
    id: sessionId,
    backendSessionId: sessionId,
    pluginId: "opencode",
    projectId: "project-1",
    parentSessionId: null,
    directory: "/tmp/project-1",
    worktreePath: null,
    branchName: null,
    isDedicated: false,
    archivedAt: null,
    baseBranch: null,
    baseCommit: null,
  );

  @override
  bool replaysHistoryDuringTurn({required String pluginId}) => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
