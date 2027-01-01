import "dart:math";

import "package:drift/drift.dart" show Variable;
import "package:sesori_bridge/src/api/models/archived_session_file_dto.dart";
import "package:sesori_bridge/src/repositories/chat_history_repository.dart";
import "package:sesori_bridge/src/repositories/models/history_window.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";

const _sessionId = "ses_a";

void main() {
  // Whole answers are the measure: every page has to be a cut of them.
  for (final archived in [false, true]) {
    group(archived ? "an archived chat" : "a stored chat", () {
      late TestChatHistory history;
      late List<MessageWithParts> transcript;
      late List<SessionPromptIndexEntry> index;

      setUp(() async {
        history = createTestChatHistory(storedSessionArchivedAt: archived ? 1 : null);
        transcript = _transcript(random: Random(archived ? 1 : 2));
        await history.repository.replaceSessionMessages(
          sessionId: _sessionId,
          storageScope: testAttachmentStorageScope(sessionId: _sessionId),
          messages: transcript,
          lastImportedAt: null,
          watermark: 1,
          backendActivityAt: 1,
          syncedAt: 1,
          interruptedAfterMessageId: null,
          isTurnOver: true,
          replayRenamesMessages: false,
        );
        if (archived) await _export(repository: history.repository);
        index = await history.service.getPromptIndex(sessionId: _sessionId);
      });

      Future<SessionPromptPage> prompts({required SessionPromptPagePosition position, int limit = 7}) =>
          history.service.getPromptPage(sessionId: _sessionId, position: position, limit: limit);

      Future<ChatHistoryPage> window({required int from, required int older, required int newer}) =>
          history.service.getMessageWindow(
            sessionId: _sessionId,
            window: HistoryWindowFrom(from: from, older: older, newer: newer),
            attachmentDelivery: MessageAttachmentDelivery.storedReference,
            toolOutputDelivery: ToolOutputDelivery.onExpand,
          );

      test("paging back from the newest prompt lists every prompt once", () async {
        final seen = <SessionPromptIndexEntry>[];
        SessionPromptPagePosition? position = const SessionPromptPagePosition.newest();
        while (position != null) {
          final page = await prompts(position: position);
          expect(page.total, index.length);
          expect(page.newerCursor, seen.isEmpty ? isNull : page.entries.last.seq);
          seen.insertAll(0, page.entries);
          position = switch (page.olderCursor) {
            final seq? => SessionPromptPagePosition.before(seq: seq),
            null => null,
          };
        }
        expect(seen, index);
        expect(
          index.map((entry) => entry.messageId),
          [
            for (final message in transcript)
              if (message.info is MessageUser && message.hasRenderableUserContent) message.info.id,
          ],
        );
      });

      test("paging on from the first prompt lists every prompt once", () async {
        final seen = <SessionPromptIndexEntry>[];
        SessionPromptPagePosition? position = const SessionPromptPagePosition.after(seq: 0);
        while (position != null) {
          final page = await prompts(position: position);
          expect(page.olderCursor, seen.isEmpty ? isNull : page.entries.first.seq);
          seen.addAll(page.entries);
          position = switch (page.newerCursor) {
            final seq? => SessionPromptPagePosition.after(seq: seq),
            null => null,
          };
        }
        expect(seen, index);
      });

      test("a date opens at its first prompt, and past the last one at the newest page", () async {
        final target = index[20];
        final page = await prompts(position: SessionPromptPagePosition.date(at: target.createdAt ?? 0));
        expect(page.entries, index.sublist(20, 27));
        expect((page.olderCursor, page.newerCursor), (target.seq, index[26].seq));

        final future = await prompts(position: const SessionPromptPagePosition.date(at: 1 << 50));
        expect(future.entries, index.sublist(index.length - 7));
      });

      test("a window lies around its message and pages on to the newest one", () async {
        final ids = [for (final message in transcript) message.info.id];
        final page = await window(from: 100, older: 5, newer: 5);
        expect([for (final message in page.messages) message.info.id], ids.sublist(94, 104));
        expect((page.nextCursor, page.newerCursor), (95, 104));
        expect(page.userMessagesBefore, transcript.take(94).where((message) => message.info is MessageUser).length);
        expect(page.promptBefore, isA<SessionPromptBeforePage>());

        final start = await window(from: 2, older: 5, newer: 5);
        expect([for (final message in start.messages) message.info.id], ids.sublist(0, 6));
        expect((start.nextCursor, start.newerCursor), (null, 6));

        final end = await window(from: ids.length - 1, older: 0, newer: 5);
        expect([for (final message in end.messages) message.info.id], ids.sublist(ids.length - 2));
        expect(end.newerCursor, isNull);
      });
    });
  }

  test("an unknown chat has no prompts and an empty window", () async {
    final history = createTestChatHistory();
    final page = await history.service.getPromptPage(
      sessionId: "nobody",
      position: const SessionPromptPagePosition.newest(),
      limit: 5,
    );
    expect(page.entries, isEmpty);
    expect((page.olderCursor, page.newerCursor, page.total), (null, null, 0));
  });

  test("the prompt index joins an older file without a new schema version", () async {
    final database = createTestChatHistory().database;
    await database.customStatement("DROP INDEX IF EXISTS idx_history_messages_prompts");
    await database.chatHistoryDao.ensurePromptIndex();

    final version = await database.customSelect("PRAGMA user_version").getSingle();
    expect(version.read<int>("user_version"), 1, reason: "an older bridge refuses a file of a newer version");
    final plan = await database
        .customSelect(
          "EXPLAIN QUERY PLAN SELECT COUNT(*) FROM history_messages WHERE session_id = ? AND seq < ? "
          r"AND json_extract(info_json, '$.role') = 'user'",
          variables: [const Variable<String>(_sessionId), const Variable<int>(5)],
        )
        .getSingle();
    expect(plan.read<String>("detail"), contains("idx_history_messages_prompts"));
  });
}

Future<void> _export({required ChatHistoryRepository repository}) => repository.exportSession(
  session: const StoredSession(
    id: _sessionId,
    backendSessionId: _sessionId,
    pluginId: "opencode",
    projectId: "project-1",
    parentSessionId: null,
    directory: "/tmp/project-1",
    worktreePath: null,
    branchName: null,
    isDedicated: false,
    archivedAt: 1,
    baseBranch: null,
    baseCommit: null,
  ),
  title: null,
  createdAt: 1,
  updatedAt: 1,
  archivedAt: 1,
  completeness: ArchivedSessionCompleteness.complete,
);

/// What a user message can consist of; the transcript hides the last ones.
const _userParts = [
  MessagePart.text(id: "p", sessionID: _sessionId, messageID: "", text: "a prompt"),
  MessagePart.text(id: "p", sessionID: _sessionId, messageID: "", text: " "),
  MessagePart.file(
    id: "p",
    sessionID: _sessionId,
    messageID: "",
    attachment: MessageAttachment.metadata(mime: "image/png", filename: null),
  ),
  MessagePart.file(
    id: "p",
    sessionID: _sessionId,
    messageID: "",
    attachment: MessageAttachment.remoteUrl(mime: "image/png", url: "https://example.com/a.png", filename: "a.png"),
  ),
  MessagePart.file(
    id: "p",
    sessionID: _sessionId,
    messageID: "",
    attachment: MessageAttachment.inlineImage(mime: "image/png", base64: "aGVsbG8=", filename: "b.png"),
  ),
  MessagePart.text(id: "p", sessionID: _sessionId, messageID: "", text: ""),
  MessagePart.file(id: "p", sessionID: _sessionId, messageID: ""),
  MessagePart.reasoning(id: "p", sessionID: _sessionId, messageID: "", text: "thinking"),
  null,
];

/// 160 messages: automation before the first prompt, then prompts, follow-ups
/// and hidden user messages between answers and running tools, with one run of
/// 40 messages that no answer ends.
List<MessageWithParts> _transcript({required Random random}) => [
  for (var index = 1; index <= 160; index++)
    if (index == 1 || (index > 60 && index <= 100 && index.isEven))
      _agent(id: "m$index", at: index, answers: false)
    else if (index > 60 && index <= 100 || random.nextInt(5) < 2)
      _user(
        id: "m$index",
        at: index,
        part: _userParts[max(0, random.nextInt(_userParts.length * 2) - _userParts.length)],
      )
    else
      _agent(id: "m$index", at: index, answers: random.nextBool()),
];

MessageWithParts _user({required String id, required int at, required MessagePart? part}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    id: id,
    sessionID: _sessionId,
    agent: null,
    time: MessageTime(created: 1000 + at, completed: null),
    promptId: null,
  ),
  parts: [if (part != null) part.copyWith(messageID: id)],
);

MessageWithParts _agent({required String id, required int at, required bool answers}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: _sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.agent,
    time: MessageTime(created: 1000 + at, completed: null),
    notice: null,
  ),
  parts: [
    if (answers)
      MessagePart.text(id: "$id-p", sessionID: _sessionId, messageID: id, text: "answer $id")
    else
      MessagePart.tool(
        id: "$id-p",
        sessionID: _sessionId,
        messageID: id,
        tool: "bash",
        state: const ToolState(
          status: ToolStatus.completed,
          title: null,
          shellCommand: null,
          output: "out",
          error: null,
        ),
        sesoriTool: null,
        sesoriDetail: null,
      ),
  ],
);
