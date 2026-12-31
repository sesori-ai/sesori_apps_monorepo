import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/listeners/chat_search_listener.dart";
import "package:sesori_bridge/src/repositories/chat_history_repository.dart";
import "package:sesori_bridge/src/repositories/chat_search_repository.dart";
import "package:sesori_bridge/src/repositories/models/message_text.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/services/chat_search_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/fake.dart";
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_chat_history.dart";

const _chat = "ses_sesori";
const _otherChat = "ses_sesori_too";
const _agentChat = "ses_agent";

void main() {
  late TestChatHistory history;
  late ChatSearchService service;
  late ChatSearchListener listener;

  void start() {
    service = ChatSearchService(
      chatHistoryRepository: history.repository,
      chatSearchRepository: ChatSearchRepository(chatSearchDao: history.database.chatSearchDao),
      sesoriAgents: const _Agents(),
    );
    listener = ChatSearchListener(source: history.repository.messagesWritten, chatSearchService: service)..start();
    service.start();
  }

  Future<void> stop() async {
    await listener.dispose();
    await service.dispose();
  }

  setUp(() {
    history = createTestChatHistory();
    start();
    addTearDown(stop);
  });

  Future<void> import({required List<MessageWithParts> messages, required int syncedAt, String sessionId = _chat}) =>
      history.repository.replaceSessionMessages(
        sessionId: sessionId,
        storageScope: testAttachmentStorageScope(sessionId: sessionId),
        messages: messages,
        lastImportedAt: syncedAt == 100 ? null : syncedAt - 100,
        watermark: syncedAt,
        backendActivityAt: syncedAt,
        syncedAt: syncedAt,
        interruptedAfterMessageId: null,
        isTurnOver: true,
        replayRenamesMessages: false,
      );

  Future<ChatSearchPage> find({required String query, MessageAuthor? author, int? before, int limit = 50}) async {
    final page = await service.search(
      sessionId: _chat,
      query: query,
      author: author,
      before: before,
      limit: limit,
    );
    if (page == null) fail("the chat is not indexed");
    return page;
  }

  Future<List<String>> idsOf({required String query, MessageAuthor? author}) async => [
    for (final match in (await find(query: query, author: author)).matches) match.messageId,
  ];

  Future<int> texts() async =>
      (await history.database.customSelect("SELECT COUNT(*) AS c FROM history_search_texts").getSingle()).read<int>(
        "c",
      );

  /// The index and the texts it was built from fit together.
  Future<void> checkIndex() => history.database.customStatement(
    "INSERT INTO history_search_index(history_search_index, rank) VALUES ('integrity-check', 1)",
  );

  test("finds the user's messages and the replies, newest first, whatever their case and accents", () async {
    await import(
      messages: [
        _prompt(id: "u1", text: "Ein Käsekuchen für morgen"),
        _reply(id: "a1", text: "The KASEKUCHEN is in the oven"),
        _reply(id: "a2", text: "明日の予約は三件あります"),
        _prompt(id: "u2", text: "100% sure"),
      ],
      syncedAt: 100,
    );

    expect(await idsOf(query: "käsekuchen"), ["a1", "u1"]);
    expect(await idsOf(query: " kasekuchen "), ["a1", "u1"]);
    expect(await idsOf(query: "kasekuchen", author: MessageAuthor.user), ["u1"]);
    expect(await idsOf(query: "kasekuchen", author: MessageAuthor.agent), ["a1"]);
    expect(await idsOf(query: "予約は三"), ["a2"]);
    expect(await idsOf(query: "予約"), ["a2"]);
    expect(await idsOf(query: "KÄ"), isEmpty);
    expect(await idsOf(query: "0%"), ["u2"]);
    expect(await idsOf(query: "%s"), isEmpty);
    expect(await idsOf(query: 'oven" OR "sure'), isEmpty);
    expect(await idsOf(query: "  "), isEmpty);
    final match = (await find(query: "kasekuchen")).matches.last;
    expect(match.author, SessionSearchAuthor.user);
    expect(match.seq, 1);
    expect(match.createdAt, 1000);
    expect(match.excerpt, const SessionPromptExcerpt(before: "Ein ", match: "Käsekuchen", after: " für morgen"));
  });

  test("ignores NUL characters in the query, and finds nothing for them alone", () async {
    await import(
      messages: [_reply(id: "a1", text: "zebrafinch")],
      syncedAt: 100,
    );

    expect(await idsOf(query: "zebra\u0000finch\u0000"), ["a1"]);
    expect(await idsOf(query: "\u0000"), isEmpty);
    expect(await idsOf(query: " \u0000 "), isEmpty);
  });

  test("leaves out notices, errors, thinking and tool output", () async {
    await import(
      messages: [
        _reply(id: "notice", text: "zebrafinch", sender: MessageSender.sesori),
        _reply(id: "automation", text: "zebrafinch", sender: MessageSender.system),
        const MessageWithParts(
          info: Message.error(
            id: "error",
            sessionID: _chat,
            agent: null,
            modelID: null,
            providerID: null,
            errorName: "zebrafinch",
            errorMessage: "zebrafinch",
            time: null,
            kind: MessageErrorKind.failure,
          ),
          parts: [],
        ),
        MessageWithParts(
          info: _reply(id: "work", text: "").info,
          parts: const [
            MessagePart.reasoning(id: "work-r", sessionID: _chat, messageID: "work", text: "zebrafinch"),
            MessagePart.tool(
              id: "work-t",
              sessionID: _chat,
              messageID: "work",
              tool: "bash",
              state: ToolState(
                status: ToolStatus.completed,
                title: "zebrafinch",
                shellCommand: "zebrafinch",
                output: "zebrafinch",
                error: null,
              ),
              sesoriTool: null,
              sesoriDetail: null,
            ),
            MessagePart.text(id: "work-x", sessionID: _chat, messageID: "work", text: "all done"),
          ],
        ),
      ],
      syncedAt: 100,
    );

    expect(await idsOf(query: "zebrafinch"), isEmpty);
    expect(await idsOf(query: "all done"), ["work"]);
  });

  test("finds a prompt without text by its file's name", () async {
    await import(
      messages: [
        MessageWithParts(
          info: _prompt(id: "u1", text: "").info,
          parts: const [
            MessagePart.file(
              id: "u1-p",
              sessionID: _chat,
              messageID: "u1",
              attachment: MessageAttachment.inlineImage(mime: "image/png", base64: "aGVsbG8=", filename: "menu.png"),
            ),
          ],
        ),
      ],
      syncedAt: 100,
    );

    expect(await idsOf(query: "menu"), ["u1"]);
  });

  test("pages through the matches with their total", () async {
    await import(
      messages: [for (var index = 1; index <= 700; index++) _reply(id: "m$index", text: "bread $index")],
      syncedAt: 100,
    );

    final ids = <String>[];
    int? before;
    do {
      final page = await find(query: "bread", before: before, limit: 300);
      expect(page.total, 700);
      ids.addAll([for (final match in page.matches) match.messageId]);
      before = page.nextCursor;
    } while (before != null);
    expect(ids, [for (var index = 700; index >= 1; index--) "m$index"]);
  });

  test("follows new, edited and removed messages", () async {
    await import(
      messages: [
        _prompt(id: "u1", text: "first words"),
        _reply(id: "a1", text: "zebrafinch"),
      ],
      syncedAt: 100,
    );
    expect(await idsOf(query: "zebrafinch"), ["a1"]);

    final live = _reply(id: "a2", text: "a second zebrafinch");
    await history.repository.upsertMessage(sessionId: _chat, message: live.info, updatedAt: 150);
    await history.repository.upsertPart(
      sessionId: _chat,
      storageScope: testAttachmentStorageScope(sessionId: _chat),
      part: live.parts.single,
      updatedAt: 150,
    );
    expect(await idsOf(query: "zebrafinch"), ["a2", "a1"]);

    await import(
      messages: [
        _prompt(id: "u1", text: "first words"),
        _reply(id: "a1", text: "snowleopard"),
        live,
      ],
      syncedAt: 200,
    );
    expect(await idsOf(query: "zebrafinch"), ["a2"]);
    expect(await idsOf(query: "snowleopard"), ["a1"]);

    await history.repository.deletePart(sessionId: _chat, messageId: "a1", partId: "a1-p");
    await history.repository.deleteMessage(sessionId: _chat, messageId: "a2");
    expect(await idsOf(query: "zebrafinch"), isEmpty);
    expect(await idsOf(query: "snowleopard"), isEmpty);
    expect(await idsOf(query: "first words"), ["u1"]);
    await checkIndex();
  });

  test("a start catches up with what changed while nothing followed", () async {
    await import(
      messages: [
        _reply(id: "a1", text: "zebrafinch"),
        _reply(id: "a2", text: "zebrafinch"),
      ],
      syncedAt: 100,
    );
    expect(await idsOf(query: "zebrafinch"), hasLength(2));
    await stop();
    await import(
      messages: [
        _reply(id: "a1", text: "snowleopard"),
        _reply(id: "a3", text: "otter"),
      ],
      syncedAt: 200,
    );

    start();

    expect(await idsOf(query: "zebrafinch"), isEmpty);
    expect(await idsOf(query: "snowleopard"), ["a1"]);
    expect(await idsOf(query: "otter"), ["a3"]);
    await checkIndex();
  });

  test("nothing is compared once a stop is over, so the store can close, and the next start goes on", () async {
    await stop();
    for (final sessionId in [_chat, _otherChat]) {
      await import(
        messages: [for (var index = 1; index <= 600; index++) _reply(id: "m$index", text: "bread $index")],
        syncedAt: 100,
        sessionId: sessionId,
      );
    }

    start();
    await stop();
    final kept = await texts();
    await pumpEventQueue();

    expect(await texts(), kept);
    expect(kept, lessThan(600));

    start();
    expect((await find(query: "bread")).total, 600);
  });

  test("keeps no texts of other chats, and none of a deleted one", () async {
    await import(
      messages: [_reply(id: "a1", text: "zebrafinch")],
      syncedAt: 100,
    );
    await import(
      messages: [_reply(id: "b1", text: "zebrafinch")],
      syncedAt: 100,
      sessionId: _agentChat,
    );

    expect(await service.search(sessionId: _agentChat, query: "zebra", author: null, before: null, limit: 9), isNull);
    expect(await idsOf(query: "zebrafinch"), ["a1"]);
    expect(await texts(), 1);

    await history.repository.purgeSessions(sessionIds: [_chat], includeArchive: true);
    expect(await texts(), 0);
    await checkIndex();
  });

  group("while the texts are still being compared", () {
    late _SlowHistory slowHistory;
    late _EmptySearch slowSearch;

    ChatSearchService createSlow() => ChatSearchService(
      chatHistoryRepository: slowHistory = _SlowHistory(),
      chatSearchRepository: slowSearch = _EmptySearch(),
      sesoriAgents: const _Agents(),
    );

    test("a search waits for them, up to 25 seconds", () {
      fakeAsync((async) {
        final service = createSlow();
        final answers = <ChatSearchPage?>[];
        void search() => unawaited(
          service.search(sessionId: _chat, query: "zebra", author: null, before: null, limit: 9).then(answers.add),
        );

        search();
        async.elapse(const Duration(seconds: 24));
        expect(answers, isEmpty);
        async.elapse(const Duration(seconds: 1));
        expect(answers, [null]);

        search();
        async.elapse(const Duration(seconds: 10));
        slowHistory.compared.complete();
        async.flushMicrotasks();
        expect(answers, [null, _emptyPage]);
      });
    });

    test("a stop ends waiting and later searches after the running step, without a query", () {
      fakeAsync((async) {
        final service = createSlow()..start();
        final answers = <ChatSearchPage?>[];
        void search() => unawaited(
          service.search(sessionId: _chat, query: "zebra", author: null, before: null, limit: 9).then(answers.add),
        );

        search();
        search();
        async.flushMicrotasks();
        service.beginShutdown();
        slowHistory.compared.complete();
        search();
        async.flushMicrotasks();

        expect(answers, [null, null, null]);
        expect(slowSearch.queries, 0);
      });
    });

    test("an archived chat is answered at once", () {
      fakeAsync((async) {
        final service = createSlow()..start();
        slowHistory.isArchived = true;
        var isAnswered = false;
        unawaited(
          service.search(sessionId: _chat, query: "zebra", author: null, before: null, limit: 9).then((page) {
            expect(page, isNull);
            isAnswered = true;
          }),
        );
        async.flushMicrotasks();
        expect(isAnswered, isTrue);
      });
    });
  });
}

const ChatSearchPage _emptyPage = (matches: [], nextCursor: null, total: 0);

/// Reads no texts before [compared] completes.
class _SlowHistory() extends Fake implements ChatHistoryRepository {
  final Completer<void> compared = Completer();
  bool isArchived = false;

  @override
  Future<bool> hasArchive({required String sessionId}) async => isArchived;

  @override
  Future<({List<String> messageIds, List<MessageText> texts, int? nextCursor})> getMessageTextsBefore({
    required String sessionId,
    required int? before,
    required int limit,
  }) async {
    await compared.future;
    return (messageIds: const <String>[], texts: const <MessageText>[], nextCursor: null);
  }
}

class _EmptySearch() extends Fake implements ChatSearchRepository {
  int queries = 0;

  @override
  Future<void> keepOnly({required Set<String> sessionIds}) async {}

  @override
  Future<void> saveTexts({
    required String sessionId,
    required List<String> messageIds,
    required List<MessageText> texts,
  }) async {}

  @override
  Future<ChatSearchPage> find({
    required String sessionId,
    required String query,
    required MessageAuthor? author,
    required int? before,
    required int limit,
  }) async {
    queries++;
    return _emptyPage;
  }
}

class const _Agents() extends FakeSesoriAgents {
  @override
  Set<String> get pivotSessionIds => const {_chat, _otherChat, _agentChat};

  @override
  SesoriAgentRole? roleOfSession({required String sessionId}) => switch (sessionId) {
    _chat || _otherChat => SesoriAgentRole.orchestrator,
    _agentChat => SesoriAgentRole.agent,
    _ => null,
  };
}

MessageWithParts _prompt({required String id, required String text}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    id: id,
    sessionID: _chat,
    agent: null,
    time: const MessageTime(created: 1000, completed: null),
    promptId: null,
  ),
  parts: [MessagePart.text(id: "$id-p", sessionID: _chat, messageID: id, text: text)],
);

MessageWithParts _reply({required String id, required String text, MessageSender sender = MessageSender.agent}) =>
    MessageWithParts(
      info: Message.assistant(
        id: id,
        sessionID: _chat,
        agent: null,
        modelID: null,
        providerID: null,
        sender: sender,
        time: null,
        notice: null,
      ),
      parts: [MessagePart.text(id: "$id-p", sessionID: _chat, messageID: id, text: text)],
    );
