import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/models/archived_session_file_dto.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";

const _sessionId = "ses_a";

/// A bridge stop cut the session's turn off after [afterMessageId].
final class const _CutOffAfter({required final String afterMessageId}) implements SessionInterruptionRepository {
  @override
  Future<Map<String, SessionInterruptionDto>> readMany({required Set<String> sessionIds}) async => {
    _sessionId: SessionInterruptionDto(sessionId: _sessionId, afterMessageId: afterMessageId, acknowledged: false),
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Message _user({required String id, required int? created}) => Message.user(
  invocation: null,
  handoff: null,
  id: id,
  sessionID: _sessionId,
  agent: null,
  time: created == null ? null : MessageTime(created: created, completed: null),
  promptId: null,
);

Message _agent({required String id}) => Message.assistant(
  id: id,
  sessionID: _sessionId,
  agent: null,
  modelID: null,
  providerID: null,
  sender: MessageSender.agent,
  time: null,
  notice: null,
);

MessagePart _text({required String messageId, required String text}) =>
    MessagePart.text(id: "$messageId-text", sessionID: _sessionId, messageID: messageId, text: text);

/// A prompt, a follow-up sent while a tool ran, a hidden user message, an
/// answer, then a prompt holding only an image the store spills to a file.
Future<void> _captureTranscript({required TestChatHistory history}) async {
  final service = history.service;
  await service.captureMessage(
    sessionId: _sessionId,
    message: _user(id: "u1", created: 10),
  );
  await service.capturePart(
    sessionId: _sessionId,
    part: _text(messageId: "u1", text: "  Fix the build"),
  );
  await service.captureMessage(
    sessionId: _sessionId,
    message: _agent(id: "a1"),
  );
  await service.capturePart(
    sessionId: _sessionId,
    part: const MessagePart.tool(
      id: "a1-tool",
      sessionID: _sessionId,
      messageID: "a1",
      tool: "bash",
      state: ToolState(status: ToolStatus.running, title: null, shellCommand: null, output: null, error: null),
      sesoriTool: null,
      sesoriDetail: null,
    ),
  );
  await service.captureMessage(
    sessionId: _sessionId,
    message: _user(id: "u2", created: null),
  );
  await service.capturePart(
    sessionId: _sessionId,
    part: _text(messageId: "u2", text: "and the tests"),
  );
  await service.captureMessage(
    sessionId: _sessionId,
    message: _user(id: "hidden", created: 30),
  );
  await service.captureMessage(
    sessionId: _sessionId,
    message: _agent(id: "a2"),
  );
  await service.capturePart(
    sessionId: _sessionId,
    part: _text(messageId: "a2", text: "Done."),
  );
  await service.captureMessage(
    sessionId: _sessionId,
    message: _user(id: "u3", created: 50),
  );
  await service.capturePart(
    sessionId: _sessionId,
    part: MessagePart.file(
      id: "u3-image",
      sessionID: _sessionId,
      messageID: "u3",
      attachment: MessageAttachment.inlineImage(
        mime: "image/png",
        base64: base64Encode(List<int>.filled(16, 7)),
        filename: "shot.png",
      ),
    ),
  );
}

/// Deletes the session's spill files, which the image-only prompt filled, so
/// the index must list that prompt from its stored metadata alone.
void _deleteSpillFiles({required TestChatHistory history}) => Directory(
  history.spillStorage.scopeDirectoryPath(scope: testAttachmentStorageScope(sessionId: _sessionId)),
).deleteSync(recursive: true);

/// Exports the session to its audit file and purges its store rows.
Future<void> _archive({required TestChatHistory history}) async {
  await history.repository.exportSession(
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
      archivedAt: 300,
      baseBranch: null,
      baseCommit: null,
    ),
    title: null,
    createdAt: 1,
    updatedAt: 2,
    archivedAt: 300,
    completeness: ArchivedSessionCompleteness.complete,
  );
  await history.service.purgeSessionHistory(sessionId: _sessionId);
}

/// The entries without their seqs, which only need to be ascending.
List<Object> _shape({required List<SessionPromptIndexEntry> entries}) => [
  for (final entry in entries)
    switch (entry) {
      SessionPromptIndexOpener(:final messageId, :final number, :final createdAt, :final preview) => (
        "opener",
        messageId,
        number,
        createdAt,
        preview,
      ),
      SessionPromptIndexFollowUp(
        :final messageId,
        :final number,
        :final createdAt,
        :final preview,
        :final openerMessageId,
      ) =>
        ("followUp", messageId, number, createdAt, preview, openerMessageId),
    },
];

const _expected = [
  ("opener", "u1", 1, 10, "Fix the build"),
  ("followUp", "u2", 2, null, "and the tests", "u1"),
  // The hidden user message takes number 3 and gets no entry.
  ("opener", "u3", 4, 50, "shot.png"),
];

void main() {
  test("the store lists every prompt with its kind, number and preview", () async {
    final history = createTestChatHistory();
    await _captureTranscript(history: history);
    _deleteSpillFiles(history: history);

    final entries = await history.service.getPromptIndex(sessionId: _sessionId);

    expect(_shape(entries: entries), _expected);
    final seqs = [for (final entry in entries) entry.seq];
    expect(seqs, orderedEquals([...seqs]..sort()));
  });

  test("a prompt after a turn a bridge stop cut off opens a new turn, as in the transcript", () async {
    final history = createTestChatHistory(
      storedSessionArchivedAt: 300,
      interruptions: const _CutOffAfter(afterMessageId: "a1"),
    );
    await _captureTranscript(history: history);
    const expected = [
      ("opener", "u1", 1, 10, "Fix the build"),
      ("opener", "u2", 2, null, "and the tests"),
      ("opener", "u3", 4, 50, "shot.png"),
    ];

    expect(_shape(entries: await history.service.getPromptIndex(sessionId: _sessionId)), expected);
    await _archive(history: history);
    expect(_shape(entries: await history.service.getPromptIndex(sessionId: _sessionId)), expected);
  });

  test("an archived session lists its prompts from the audit file", () async {
    final history = createTestChatHistory(storedSessionArchivedAt: 300);
    await _captureTranscript(history: history);
    final stored = await history.service.getPromptIndex(sessionId: _sessionId);
    final storedMatches = await history.service.searchPrompts(sessionId: _sessionId, query: "the");
    await _archive(history: history);
    _deleteSpillFiles(history: history);

    final archived = await history.service.getPromptIndex(sessionId: _sessionId);

    expect(_shape(entries: archived), _expected);
    expect(archived, stored, reason: "the audit file keeps the store's seqs");
    expect(await history.service.searchPrompts(sessionId: _sessionId, query: "the"), storedMatches);
    expect(storedMatches, hasLength(2));
  });

  test("archived search skips an assistant part it cannot decode", () async {
    final history = createTestChatHistory(storedSessionArchivedAt: 300);
    await _captureTranscript(history: history);
    await _archive(history: history);
    final contents = await history.archivedStorage.read(sessionId: _sessionId);
    if (contents == null) fail("the session has no audit file");
    final raw = jsonDecodeMap(contents);
    for (final Object? message in raw["messages"] as List<dynamic>) {
      if (message case {"info": {"id": "a1"}, "parts": final List<dynamic> parts}) {
        parts.add({"type": "tool", "id": "a1-broken"});
      }
    }
    await history.archivedStorage.write(sessionId: _sessionId, contents: jsonEncode(raw));

    final matches = await history.service.searchPrompts(sessionId: _sessionId, query: "the");

    expect([for (final match in matches) match.messageId], ["u1", "u2"]);
  });

  test("search finds a query in every prompt's text or attachment name, and nowhere else", () async {
    final history = createTestChatHistory();
    await _captureTranscript(history: history);
    _deleteSpillFiles(history: history);
    Future<List<SessionPromptSearchMatch>> search(String query) =>
        history.service.searchPrompts(sessionId: _sessionId, query: query);

    expect(await search("THE"), const [
      SessionPromptSearchMatch(
        messageId: "u1",
        excerpt: SessionPromptExcerpt(before: "Fix ", match: "the", after: " build"),
      ),
      SessionPromptSearchMatch(
        messageId: "u2",
        excerpt: SessionPromptExcerpt(before: "and ", match: "the", after: " tests"),
      ),
    ]);
    expect([for (final match in await search("shot")) match.messageId], ["u3"]);
    expect(await search("Done"), isEmpty, reason: "answers are not prompts");
    expect(await search("  "), isEmpty);
  });

  test("a session with no stored history lists and matches no prompts", () async {
    final history = createTestChatHistory();

    expect(await history.service.getPromptIndex(sessionId: "unknown"), isEmpty);
    expect(await history.service.searchPrompts(sessionId: "unknown", query: "the"), isEmpty);
  });
}
