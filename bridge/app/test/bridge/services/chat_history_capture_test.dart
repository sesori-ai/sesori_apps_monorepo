import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:acp_plugin/acp_plugin.dart";
import "package:claude_plugin/claude_plugin.dart"
    show
        ClaudeCompactMetadata,
        ClaudeContentMapper,
        ClaudeEventDispatcher,
        ClaudeHistoryMapper,
        ClaudeStreamMessage,
        ClaudeToolTracker,
        ClaudeTranscriptApi,
        ClaudeTranscriptCatalogRepository;
import "package:omp_plugin/src/omp_event_mapper.dart";
import "package:omp_plugin/src/omp_identity.dart";
import "package:omp_plugin/src/trackers/omp_compaction_tracker.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/history/chat_history_database.dart";
import "package:sesori_bridge/src/listeners/chat_history_listener.dart";
import "package:sesori_bridge/src/repositories/chat_history_repository.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_message_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_to_shared_mapping.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/session_running_turn_record.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/chat_history_reconcile_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";

void main() {
  group("chat history capture", () {
    test("stores a message and its parts in arrival order", () async {
      final history = createTestChatHistory();

      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p1", messageId: "m1", text: "one"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p2", messageId: "m1", text: "two"),
      );

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect(stored, hasLength(1));
      expect(stored.single.info.id, "m1");
      expect(stored.single.parts.whereType<MessagePartText>().map((part) => part.text), const ["one", "two"]);
    });

    test("a part arriving before its message is kept and joined later", () async {
      final history = createTestChatHistory();

      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p1", messageId: "m1", text: "early"),
      );
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect((stored.single.parts.single as MessagePartText).text, "early");
    });

    test("rehydrates a released flattened part from the database", () async {
      final history = createTestChatHistory();
      await history.repository.upsertMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
        updatedAt: 1,
      );
      await history.database
          .into(history.database.historyPartsTable)
          .insert(
            HistoryPartsTableCompanion.insert(
              sessionId: "ses_a",
              messageId: "m1",
              partId: "p1",
              orderIndex: 0,
              partJson: jsonEncode({
                "id": "p1",
                "sessionID": "ses_a",
                "messageID": "m1",
                "type": "subtask",
                "prompt": "delegate this",
              }),
              updatedAt: 1,
            ),
          );

      final part = (await _storedMessages(history: history, sessionId: "ses_a")).single.parts.single;

      expect(
        part,
        const MessagePart.subtask(
          id: "p1",
          sessionID: "ses_a",
          messageID: "m1",
          prompt: "delegate this",
          description: "",
          agent: "",
          taskState: null,
          childSessionID: null,
        ),
      );
    });

    test("updating a part in place keeps its position", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p1", messageId: "m1", text: "one"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p2", messageId: "m1", text: "two"),
      );

      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p1", messageId: "m1", text: "one (final)"),
      );

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect(
        stored.single.parts.whereType<MessagePartText>().map((part) => part.text),
        const ["one (final)", "two"],
      );
    });

    test("removals drop the message and its parts", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p1", messageId: "m1", text: "one"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(id: "p2", messageId: "m1", text: "two"),
      );

      await history.service.capturePartRemoved(
        sessionId: "ses_a",
        messageId: "m1",
        partId: "p1",
        shouldCapture: () => true,
      );
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).single.parts.map((part) => part.id),
        const ["p2"],
      );

      await history.service.captureMessageRemoved(
        sessionId: "ses_a",
        messageId: "m1",
        shouldCapture: () => true,
      );
      expect(await _storedMessages(history: history, sessionId: "ses_a"), isEmpty);
    });

    test("capture creates a sync row that is not marked synced", () async {
      final history = createTestChatHistory();

      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );

      final state = await _syncState(history: history, sessionId: "ses_a");
      expect(state.syncedAt, isNull, reason: "only a completed backfill may claim a complete transcript");
      expect(state.watermark, greaterThan(0));
      expect(state.backendActivityAt, greaterThan(0));
    });

    test("an event-stream gap invalidates only this plugin's stored history", () async {
      final repository = _FakeSessionRepository(
        transcript: [_messageWithParts(id: "m1")],
        pluginSessionIds: const {
          "opencode": {"ses_a"},
          "codex": {"ses_b"},
        },
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      await history.service.backfillSession(sessionId: "ses_b");
      expect((await _syncState(history: history, sessionId: "ses_a")).syncedAt, isNotNull);
      expect((await _syncState(history: history, sessionId: "ses_b")).syncedAt, isNotNull);

      await history.service.invalidatePluginHistory(pluginId: "opencode");
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m2"),
      );

      expect(
        (await _syncState(history: history, sessionId: "ses_a")).syncedAt,
        isNull,
        reason: "live captures cannot claim that events missed during the gap were recovered",
      );
      expect(
        (await _syncState(history: history, sessionId: "ses_b")).syncedAt,
        isNotNull,
        reason: "another plugin's transcript did not cross the event-stream gap",
      );
    });

    test("a server-connected event invalidates its source plugin", () async {
      final repository = _FakeSessionRepository(
        transcript: [_messageWithParts(id: "m1")],
        pluginSessionIds: const {
          "opencode": {"ses_a"},
        },
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      final source = StreamController<NormalizedSourcedBridgeEvent>();
      final listener = ChatHistoryListener(
        source: source.stream,
        chatHistoryService: history.service,
      )..start();

      source.add((
        pluginId: "opencode",
        generation: 1,
        event: const NormalizedOtherEvent(event: BridgeSseServerConnected()),
        allowDuringStop: false,
        terminalHandoffConsumed: null,
      ));
      await source.close();
      await listener.dispose();

      expect((await _syncState(history: history, sessionId: "ses_a")).syncedAt, isNull);
    });

    test("a turn another client sent is read again with its prompt and its whole answer", () async {
      final transcript = [
        _messageWithText(id: "q10", text: "question 10", createdAt: 100, promptId: null),
        _assistantMessageWithText(id: "a10", text: "answer 10", reasoning: null, createdAt: 110),
      ];
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(transcript: transcript, replaysDuringTurn: false),
      );
      await history.service.backfillSession(sessionId: "ses_a");
      transcript.addAll([
        _messageWithText(id: "q11", text: "question 11", createdAt: 200, promptId: null),
        _assistantMessageWithText(id: "a11", text: "answer 11", reasoning: null, createdAt: 210),
      ]);

      // Live, only the answer arrives, and its text stays in the deltas.
      await _captureMessageWithParts(
        history: history,
        message: _assistantMessageWithText(id: "live", text: "", reasoning: null, createdAt: 205),
      );
      final source = StreamController<NormalizedSourcedBridgeEvent>();
      final listener = ChatHistoryListener(
        source: source.stream,
        chatHistoryService: history.service,
      )..start();
      source.add((
        pluginId: "hermes",
        generation: 1,
        event: const NormalizedOtherEvent(event: BridgeSseSessionHistoryIncomplete(sessionID: "ses_a")),
        allowDuringStop: false,
        terminalHandoffConsumed: null,
      ));
      await source.close();
      await listener.dispose();
      // A later live event, such as one of Sesori's own next turn, hides nothing.
      await history.service.captureMessage(sessionId: "ses_a", message: transcript[1].info);

      final served = await history.service.getSessionMessages(sessionId: "ses_a");
      expect(
        [
          for (final message in served.messages)
            message.parts.map((part) => part is MessagePartText ? part.text : "$part").join(),
        ],
        const ["question 10", "answer 10", "question 11", "answer 11"],
      );
    });

    test("a transcript that could not be marked incomplete is read in full at the next open", () async {
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]),
      );
      await history.service.backfillSession(sessionId: "ses_a");
      expect((await _syncState(history: history, sessionId: "ses_a")).syncedAt, isNotNull);
      await history.database.customStatement(
        "CREATE TRIGGER fail_mark BEFORE UPDATE OF watermark ON history_sync_state "
        "BEGIN SELECT RAISE(ABORT, 'disk'); END",
      );

      await history.service.markIncomplete(sessionId: "ses_a");

      expect((await _syncState(history: history, sessionId: "ses_a")).syncedAt, isNull);
    });

    test("the listener no longer stores finalized parts", () async {
      final history = createTestChatHistory();
      final source = StreamController<NormalizedSourcedBridgeEvent>();
      final listener = ChatHistoryListener(
        source: source.stream,
        chatHistoryService: history.service,
      )..start();

      source.add((
        pluginId: "opencode",
        generation: 1,
        event: const NormalizedOtherEvent(
          event: BridgeSseMessagePartUpdated(
            part: PluginMessagePart.text(
              id: "p1",
              sessionID: "ses_a",
              messageID: "m1",
              text: "one",
            ),
          ),
        ),
        allowDuringStop: false,
        terminalHandoffConsumed: null,
      ));
      await source.close();
      await listener.dispose();

      expect(
        await history.database.chatHistoryDao.getParts(sessionId: "ses_a", messageIds: null),
        isEmpty,
        reason: "part capture belongs to the Orchestrator, which owns live attachment materialization",
      );
    });

    test("an invalidation failure does not fail listener teardown", () async {
      final repository = _FakeSessionRepository(
        transcript: const [],
        pluginSessionLookupError: StateError("database unavailable"),
      );
      final history = createTestChatHistory(sessionRepository: repository);
      final source = StreamController<NormalizedSourcedBridgeEvent>();
      final listener = ChatHistoryListener(
        source: source.stream,
        chatHistoryService: history.service,
      )..start();

      source.add((
        pluginId: "opencode",
        generation: 1,
        event: const NormalizedOtherEvent(event: BridgeSseServerConnected()),
        allowDuringStop: false,
        terminalHandoffConsumed: null,
      ));
      await source.close();

      await expectLater(listener.dispose(), completes);
    });

    test("inline attachment bytes are spilled to disk, never stored in the database", () async {
      final history = createTestChatHistory();
      final bytes = Uint8List.fromList(List<int>.generate(64, (index) => index));
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );

      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(
          id: "p1",
          messageId: "m1",
          text: "look",
          attachment: MessageAttachment.inlineImage(
            mime: "image/png",
            base64: base64Encode(bytes),
            filename: "shot.png",
          ),
        ),
      );

      final rows = await history.database.chatHistoryDao.getParts(sessionId: "ses_a", messageIds: null);
      expect(rows.single.partJson, isNot(contains(base64Encode(bytes))));
      expect(rows.single.partJson, contains("stored_file"));

      final served = (await _storedMessages(history: history, sessionId: "ses_a")).single.parts.single;
      expect(
        (served as MessagePartFile).attachment,
        isA<MessageAttachmentInlineImage>()
            .having((image) => image.base64, "base64", base64Encode(bytes))
            .having((image) => image.filename, "filename", "shot.png"),
      );
    });

    test("a lost spill file degrades the attachment instead of failing the read", () async {
      final history = createTestChatHistory();
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m1"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: _part(
          id: "p1",
          messageId: "m1",
          text: "look",
          attachment: MessageAttachment.inlineImage(
            mime: "image/png",
            base64: base64Encode(Uint8List.fromList([1, 2, 3])),
            filename: "shot.png",
          ),
        ),
      );

      await Directory(
        history.spillStorage.scopeDirectoryPath(
          scope: testAttachmentStorageScope(sessionId: "ses_a"),
        ),
      ).delete(recursive: true);

      final served = (await _storedMessages(history: history, sessionId: "ses_a")).single.parts.single;
      expect(
        (served as MessagePartFile).attachment,
        isA<MessageAttachmentMetadata>().having((data) => data.filename, "filename", "shot.png"),
      );
    });
  });

  group("chat history backfill", () {
    test("marks the session synced and numbers the transcript in order", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithParts(id: "m1"),
          _messageWithParts(id: "m2"),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);

      await history.service.backfillSession(sessionId: "ses_a");

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect(stored.map((message) => message.info.id), const ["m1", "m2"]);
      expect((await _syncState(history: history, sessionId: "ses_a")).syncedAt, isNotNull);
    });

    test("keeps live messages the fetched transcript does not contain", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithPartsAt(id: "m1", createdAt: 100)]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _messageAt(id: "live", createdAt: 200),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect(
        stored.map((message) => message.info.id),
        const ["m1", "live"],
        reason: "a message captured after the fetch must survive above the imported maximum",
      );
    });

    test("a first replay replaces semantically identical live rows with different identities", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(
            id: "replay",
            text: "same content",
            createdAt: 200,
            promptId: null,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(
          id: "live",
          text: "same content",
          createdAt: 200,
          promptId: "prompt-live",
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay"],
      );
    });

    test("a replay re-keys a live Claude compaction row to its transcript id, leaving one row", () async {
      const summaryAt = "2026-10-07T12:24:44.708Z";
      const summary = [
        {"type": "text", "text": "Continue the auth work."},
      ];
      const metadata = {"trigger": "manual", "pre_tokens": 24835, "post_tokens": 6505};
      const content = ClaudeContentMapper();
      final historyCompaction = content.compactionMessage(
        sessionId: "ses_a",
        messageId: "summary-record",
        time: PluginMessageTime(created: DateTime.parse(summaryAt).millisecondsSinceEpoch, completed: null),
        content: summary,
        metadata: ClaudeCompactMetadata.fromJsonOrNull(
          json: const {"trigger": "manual", "preTokens": 24835, "postTokens": 6505},
        ),
      );
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "history-prompt", text: "Keep going", createdAt: 100, promptId: null),
          MessageWithParts(
            info: historyCompaction.info.toSharedMessage(sessionId: "ses_a"),
            parts: [for (final part in historyCompaction.parts) part.toShared(sessionId: "ses_a")],
          ),
          _messageWithText(id: "notice", text: "A notice", createdAt: 200, promptId: null),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(id: "live-prompt", text: "Keep going", createdAt: 100, promptId: "prompt-1"),
      );
      final dispatcher = ClaudeEventDispatcher(
        content: content,
        tools: ClaudeToolTracker(),
        catalogModelId: ({required apiModel}) => null,
      );
      final frames = <Map<String, Object?>>[
        {"type": "system", "subtype": "status", "session_id": "ses_a", "uuid": "start", "status": "compacting"},
        {
          "type": "system",
          "subtype": "status",
          "session_id": "ses_a",
          "uuid": "end",
          "status": null,
          "compact_result": "success",
        },
        {
          "type": "system",
          "subtype": "compact_boundary",
          "session_id": "ses_a",
          "uuid": "boundary",
          "compact_metadata": metadata,
        },
        {
          "type": "user",
          "session_id": "ses_a",
          "uuid": "summary-record",
          "timestamp": summaryAt,
          "isSynthetic": true,
          "message": {"role": "user", "content": summary},
        },
      ];
      for (final (index, frame) in frames.indexed) {
        // A notice arrives while the compaction runs.
        if (index == 1) {
          await _captureMessageWithParts(
            history: history,
            message: _messageWithText(id: "notice", text: "A notice", createdAt: 150, promptId: null),
          );
        }
        await _captureAcpEvents(
          history: history,
          sessionId: "ses_a",
          events: dispatcher.map(message: ClaudeStreamMessage.parse(frame), now: DateTime.utc(2026, 10, 7, 12, 24)),
        );
      }
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["live-prompt", "start", "notice"],
      );

      await history.service.backfillSession(sessionId: "ses_a");

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect(stored.map((message) => message.info.id), const ["history-prompt", "summary-record", "notice"]);
      expect(
        stored[1].parts.single,
        isA<MessagePartCompaction>().having((part) => part.state, "state", isA<CompactionStateCompleted>()),
      );
    });

    test("a first replay keeps a live failure note beside an untimed history compaction", () async {
      MessageWithParts compaction({required String id, required int? createdAt, required CompactionState state}) =>
          MessageWithParts(
            info: Message.assistant(
              id: id,
              sessionID: "ses_a",
              agent: null,
              modelID: null,
              providerID: null,
              sender: MessageSender.agent,
              time: createdAt == null ? null : MessageTime(created: createdAt, completed: createdAt),
              notice: null,
            ),
            parts: [MessagePart.compaction(id: "$id-compaction", sessionID: "ses_a", messageID: id, state: state)],
          );
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(
          transcript: [
            _messageWithText(id: "prompt", text: "Keep going", createdAt: 100, promptId: null),
            compaction(
              id: "history-compaction",
              createdAt: null,
              state: const CompactionState.completed(summary: "Earlier work.", freedTokens: null, trigger: null),
            ),
          ],
        ),
      );
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(id: "prompt", text: "Keep going", createdAt: 100, promptId: null),
      );
      await _captureMessageWithParts(
        history: history,
        message: compaction(
          id: "live-failure",
          createdAt: 300,
          state: const CompactionState.failed(reason: null),
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["prompt", "history-compaction", "live-failure"],
      );
    });

    test("a first replay drops live rows around a live-only compaction row and keeps the row", () async {
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(
          transcript: [
            _messageWithText(id: "replay-prompt", text: "Name three colors", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "replay-response", text: "Red", reasoning: null, createdAt: null),
            _messageWithText(id: "replay-compact", text: "/compact", createdAt: null, promptId: null),
          ],
        ),
      );
      Future<void> capture(MessageWithParts message) => _captureMessageWithParts(history: history, message: message);
      MessageWithParts compaction({required String id, required int createdAt}) => MessageWithParts(
        info: Message.assistant(
          id: id,
          sessionID: "ses_a",
          agent: null,
          modelID: null,
          providerID: null,
          sender: MessageSender.agent,
          time: MessageTime(created: createdAt, completed: null),
          notice: null,
        ),
        parts: [
          MessagePart.compaction(
            id: "$id-part",
            sessionID: "ses_a",
            messageID: id,
            state: const CompactionState.completed(summary: null, freedTokens: null, trigger: null),
          ),
        ],
      );
      await capture(_messageWithText(id: "live-prompt", text: "Name three colors", createdAt: 100, promptId: "p1"));
      await capture(compaction(id: "live-auto", createdAt: 150));
      await capture(_assistantMessageWithText(id: "live-response", text: "Red", reasoning: null, createdAt: 200));
      await capture(_messageWithText(id: "live-compact", text: "/compact", createdAt: 300, promptId: "p2"));
      await capture(compaction(id: "live-manual", createdAt: 350));

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay-prompt", "live-auto", "replay-response", "replay-compact", "live-manual"],
      );
    });

    test("a replay keeps one row per Claude compaction behind its /compact run", () async {
      const claudeSessionId = "11111111-2222-4333-8444-555555555555";
      final temp = Directory.systemTemp.createTempSync("claude-compaction-replay-");
      addTearDown(() => temp.deleteSync(recursive: true));
      Map<String, Object?> record({
        required String type,
        required String uuid,
        required String timestamp,
        required Object? content,
        String? messageId,
        bool isMeta = false,
      }) => {
        "type": type,
        "sessionId": claudeSessionId,
        "uuid": uuid,
        "timestamp": timestamp,
        "isMeta": isMeta,
        "message": {"id": ?messageId, "role": type, "content": content},
      };
      // The order Claude Code writes for one `/compact`: boundary and summary
      // first, then the caveat, the `<command-name>` record and its stdout. The
      // `<command-name>` record keeps the uuid the command was sent with, and
      // history names it above the compaction row; caveat and stdout drop.
      List<Map<String, Object?>> compactRecords({required int round, required String summaryAt}) => [
        {
          "type": "system",
          "subtype": "compact_boundary",
          "sessionId": claudeSessionId,
          "uuid": "boundary-$round",
          "timestamp": summaryAt,
          "compactMetadata": {"trigger": "manual", "preTokens": 24835, "postTokens": 6505},
        },
        {
          ...record(type: "user", uuid: "summary-$round", timestamp: summaryAt, content: "Summary $round."),
          "isVisibleInTranscriptOnly": true,
          "isCompactSummary": true,
        },
        record(
          type: "user",
          uuid: "caveat-$round",
          timestamp: summaryAt,
          content: "<local-command-caveat>Caveat.</local-command-caveat>",
          isMeta: true,
        ),
        record(
          type: "user",
          uuid: "command-$round",
          timestamp: summaryAt,
          content: "<command-name>/compact</command-name>",
        ),
        record(
          type: "user",
          uuid: "stdout-$round",
          timestamp: summaryAt,
          content: "<local-command-stdout>Compacted.</local-command-stdout>",
        ),
      ];
      // Each record continues the one before it; a compaction boundary only
      // logically, as Claude Code writes it.
      List<Map<String, Object?>> chained(List<Map<String, Object?>> records) => [
        for (final (index, record) in records.indexed)
          {
            ...record,
            ...(record["subtype"] == "compact_boundary"
                ? {"parentUuid": null, "logicalParentUuid": records[index - 1]["uuid"]}
                : {"parentUuid": index == 0 ? null : records[index - 1]["uuid"]}),
          },
      ];
      const firstSummaryAt = "2026-10-07T12:24:44.708Z";
      const secondSummaryAt = "2026-10-07T12:26:10.215Z";
      Directory("${temp.path}/projects/-workspace").createSync(recursive: true);
      File("${temp.path}/projects/-workspace/$claudeSessionId.jsonl").writeAsStringSync(
        chained([
          record(
            type: "user",
            uuid: "prompt",
            timestamp: "2026-10-07T12:20:00.000Z",
            content: [
              {"type": "text", "text": "Say hi"},
            ],
          ),
          record(
            type: "assistant",
            uuid: "reply-record",
            timestamp: "2026-10-07T12:20:01.000Z",
            messageId: "msg_reply",
            content: [
              {"type": "text", "text": "Hi"},
            ],
          ),
          ...compactRecords(round: 1, summaryAt: firstSummaryAt),
          ...compactRecords(round: 2, summaryAt: secondSummaryAt),
        ]).map(jsonEncode).join("\n"),
      );
      const content = ClaudeContentMapper();
      final transcripts = ClaudeTranscriptCatalogRepository(
        transcriptApi: ClaudeTranscriptApi(environment: {"CLAUDE_CONFIG_DIR": temp.path}),
      );
      final imported = [
        for (final message in const ClaudeHistoryMapper(content: content).map(
          sessionId: claudeSessionId,
          agentId: null,
          records: await transcripts.readTranscriptRecordsInIsolate(sessionId: claudeSessionId),
          commands: const [],
          residentTaskToolUseIds: const {},
          catalogModelId: null,
        ))
          MessageWithParts(
            info: message.info.toSharedMessage(sessionId: "ses_a"),
            parts: [for (final part in message.parts) part.toShared(sessionId: "ses_a")],
          ),
      ];
      expect(imported.map((message) => message.info.id), const [
        "prompt",
        "msg_reply",
        ...["command-1", "summary-1"],
        ...["command-2", "summary-2"],
      ]);
      final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: imported));
      // Live, the prompt echo and the reply carry their transcript ids.
      for (final message in imported.take(2)) {
        await _captureMessageWithParts(history: history, message: message);
      }
      final dispatcher = ClaudeEventDispatcher(
        content: content,
        tools: ClaudeToolTracker(),
        catalogModelId: ({required apiModel}) => null,
      );
      // Round 0 fails, so its note has no transcript record; rounds 1 and 2
      // succeed back to back.
      for (final (round, at, succeeded) in [
        (0, "2026-10-07T12:22:00.000Z", false),
        (1, firstSummaryAt, true),
        (2, secondSummaryAt, true),
      ]) {
        dispatcher.beginTurn(sessionId: "ses_a", directory: "/workspace", model: null, variant: null);
        await _captureMessageWithParts(
          history: history,
          message: _messageWithText(
            id: "command-$round",
            text: "/compact",
            createdAt: DateTime.parse(at).millisecondsSinceEpoch - 7000,
            promptId: "prompt-compact-$round",
          ),
        );
        final frames = <Map<String, Object?>>[
          {
            "type": "system",
            "subtype": "status",
            "session_id": "ses_a",
            "uuid": "start-$round",
            "status": "compacting",
          },
          if (!succeeded)
            {
              "type": "system",
              "subtype": "status",
              "session_id": "ses_a",
              "uuid": "end-$round",
              "status": null,
              "compact_result": "failed",
              "compact_error": "Not enough messages to compact.",
            }
          else ...[
            {
              "type": "system",
              "subtype": "status",
              "session_id": "ses_a",
              "uuid": "end-$round",
              "status": null,
              "compact_result": "success",
            },
            {
              "type": "system",
              "subtype": "compact_boundary",
              "session_id": "ses_a",
              "uuid": "boundary-$round",
              "compact_metadata": {"trigger": "manual", "pre_tokens": 24835, "post_tokens": 6505},
            },
            {
              "type": "user",
              "session_id": "ses_a",
              "uuid": "summary-$round",
              "timestamp": at,
              "isSynthetic": true,
              "message": {"role": "user", "content": "Summary $round."},
            },
          ],
        ];
        for (final frame in frames) {
          await _captureAcpEvents(
            history: history,
            sessionId: "ses_a",
            events: dispatcher.map(
              message: ClaudeStreamMessage.parse(frame),
              now: DateTime.parse(at).subtract(const Duration(seconds: 6)),
            ),
          );
        }
      }
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const [
          "prompt",
          "msg_reply",
          ...["command-0", "start-0"],
          ...["command-1", "start-1"],
          ...["command-2", "start-2"],
        ],
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const [
          "prompt",
          "msg_reply",
          ...["command-0", "start-0"],
          ...["command-1", "summary-1"],
          ...["command-2", "summary-2"],
        ],
        reason: "each live compaction row gives way to its own history row; the failure note has none and stays",
      );
    });

    test("real ACP live and replay projections reconcile through stored history", () async {
      const sessionId = "ses_a";
      const toolCallId = "opaque tool:/?[]{}";
      final replayTranscript = <MessageWithParts>[];
      final repository = _FakeSessionRepository(transcript: replayTranscript);
      final history = createTestChatHistory(sessionRepository: repository);
      final mapper = AcpEventMapper(
        launchDirectory: "/repo",
        pluginId: "acp",
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: AcpChildSessionTracker(),
      )..beginTurn(sessionId: sessionId, messageId: null);
      final collector = AcpReplayCollector(
        sessionUpdateNormalizer: null,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: sessionId,
        agentId: "acp",
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: null,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );
      final liveUpdates = [
        {
          "sessionUpdate": "agent_thought_chunk",
          "content": {"type": "text", "text": "planning"},
        },
        {
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "starting"},
        },
        {
          "sessionUpdate": "tool_call",
          "toolCallId": toolCallId,
          "kind": "execute",
          "title": "Wait",
          "status": "completed",
          "rawOutput": {"stdout": "completed"},
        },
        {
          "sessionUpdate": "agent_thought_chunk",
          "content": {"type": "text", "text": "finishing"},
        },
        {
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "partial"},
        },
      ];
      for (final update in liveUpdates) {
        await _captureAcpEvents(
          history: history,
          sessionId: sessionId,
          events: mapper.map(
            AcpNotification(
              method: AcpMethods.sessionUpdate,
              params: {"sessionId": sessionId, "update": update},
            ),
          ),
        );
      }
      final liveStored = await _storedMessages(history: history, sessionId: sessionId);
      expect(liveStored, hasLength(3));
      expect(liveStored.last.parts.whereType<MessagePartText>().single.text, isEmpty);

      collector.consume({
        "update": {
          "sessionUpdate": "user_message_chunk",
          "content": {"type": "text", "text": "request"},
        },
      });
      for (final update in [...liveUpdates.take(4), liveUpdates.last]) {
        final replayUpdate = update == liveUpdates.last
            ? {
                "sessionUpdate": "agent_message_chunk",
                "content": {"type": "text", "text": "partial and complete"},
              }
            : update;
        collector.consume({"update": replayUpdate});
      }
      replayTranscript.addAll(collector.build().toSharedMessageWithParts(sessionId: sessionId));

      await history.service.backfillSession(sessionId: sessionId);
      final expectedIds = replayTranscript.map((message) => message.info.id).toList();
      final stored = await _storedMessages(history: history, sessionId: sessionId);
      expect(stored, hasLength(4));
      expect(stored.map((message) => message.info.id), expectedIds);
      expect(stored.map((message) => message.parts.whereType<MessagePartTool>().length), [0, 0, 1, 0]);
      expect(stored.last.parts.whereType<MessagePartText>().single.text, "partial and complete");

      await history.service.backfillSession(sessionId: sessionId);
      expect(
        (await _storedMessages(history: history, sessionId: sessionId)).map((message) => message.info.id),
        expectedIds,
      );
    });

    test("an exact tool anchor replaces one boundary-truncated live completion window", () async {
      final replayWindow = _assistantToolAssistantWindow(
        beforeId: "replay-before",
        anchorId: "tool-anchor",
        anchorPartId: "tool-anchor-call",
        afterId: "replay-after",
        finalText: "partial and complete",
        finalReasoning: "finishing",
        beforeCreatedAt: null,
        anchorCreatedAt: null,
        afterCreatedAt: null,
      );
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user", text: "request", createdAt: null, promptId: null),
          ...replayWindow,
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessages(
        history: history,
        messages: _assistantToolAssistantWindow(
          beforeId: "live-before",
          anchorId: "tool-anchor",
          anchorPartId: "tool-anchor-call",
          afterId: "live-after",
          finalText: "partial",
          finalReasoning: "finishing",
          beforeCreatedAt: null,
          anchorCreatedAt: null,
          afterCreatedAt: null,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");
      final expectedIds = ["replay-user", "replay-before", "tool-anchor", "replay-after"];
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        expectedIds,
      );

      await Future<void>.delayed(const Duration(milliseconds: 2));
      await _captureMessageWithParts(
        history: history,
        message: _assistantMessageWithText(
          id: "live-suffix",
          text: "newer",
          reasoning: null,
          createdAt: null,
        ),
      );
      await history.service.backfillSession(sessionId: "ses_a");
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        [...expectedIds, "live-suffix"],
        reason: "a repeated replay stays stable without dropping a genuinely newer live suffix",
      );
    });

    for (final testCase
        in <
          ({
            String name,
            String liveText,
            String replayText,
            String? liveReasoning,
            String? replayReasoning,
            int? liveCreatedAt,
            int? replayCreatedAt,
          })
        >[
          (
            name: "unrelated final text",
            liveText: "partial",
            replayText: "different",
            liveReasoning: "finishing",
            replayReasoning: "finishing",
            liveCreatedAt: null,
            replayCreatedAt: null,
          ),
          (
            name: "reverse final prefix",
            liveText: "partial and complete",
            replayText: "partial",
            liveReasoning: "finishing",
            replayReasoning: "finishing",
            liveCreatedAt: null,
            replayCreatedAt: null,
          ),
          (
            name: "second differing field",
            liveText: "partial",
            replayText: "partial and complete",
            liveReasoning: "live reasoning",
            replayReasoning: "replay reasoning",
            liveCreatedAt: null,
            replayCreatedAt: null,
          ),
          (
            name: "different visible part structure",
            liveText: "partial",
            replayText: "partial and complete",
            liveReasoning: "finishing",
            replayReasoning: null,
            liveCreatedAt: null,
            replayCreatedAt: null,
          ),
          (
            name: "conflicting final timestamp",
            liveText: "partial",
            replayText: "partial and complete",
            liveReasoning: "finishing",
            replayReasoning: "finishing",
            liveCreatedAt: 300,
            replayCreatedAt: 400,
          ),
        ]) {
      test("an exact tool anchor preserves a window with ${testCase.name}", () async {
        final repository = _FakeSessionRepository(
          transcript: [
            _messageWithText(id: "replay-user", text: "request", createdAt: null, promptId: null),
            ..._assistantToolAssistantWindow(
              beforeId: "replay-before",
              anchorId: "tool-anchor",
              anchorPartId: "tool-anchor-call",
              afterId: "replay-after",
              finalText: testCase.replayText,
              finalReasoning: testCase.replayReasoning,
              beforeCreatedAt: null,
              anchorCreatedAt: null,
              afterCreatedAt: testCase.replayCreatedAt,
            ),
          ],
        );
        final history = createTestChatHistory(sessionRepository: repository);
        await _captureMessages(
          history: history,
          messages: _assistantToolAssistantWindow(
            beforeId: "live-before",
            anchorId: "tool-anchor",
            anchorPartId: "tool-anchor-call",
            afterId: "live-after",
            finalText: testCase.liveText,
            finalReasoning: testCase.liveReasoning,
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: testCase.liveCreatedAt,
          ),
        );

        await history.service.backfillSession(sessionId: "ses_a");

        final ids = (await _storedMessages(
          history: history,
          sessionId: "ses_a",
        )).map((message) => message.info.id).toList();
        expect(ids, containsAll(["live-before", "live-after"]));
      });
    }

    test("a non-ACP transcript without a standalone tool anchor is unchanged", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user", text: "request", createdAt: null, promptId: null),
          _assistantMessageWithText(
            id: "replay-after",
            text: "partial and complete",
            reasoning: "finishing",
            createdAt: null,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: _assistantMessageWithText(
          id: "live-after",
          text: "partial",
          reasoning: "finishing",
          createdAt: null,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        containsAll(["replay-user", "replay-after", "live-after"]),
      );
    });

    test("different tool identities do not anchor a replacement window", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user", text: "request", createdAt: null, promptId: null),
          ..._assistantToolAssistantWindow(
            beforeId: "replay-before",
            anchorId: "replay-tool",
            anchorPartId: "replay-tool-call",
            afterId: "replay-after",
            finalText: "partial and complete",
            finalReasoning: "finishing",
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: null,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessages(
        history: history,
        messages: _assistantToolAssistantWindow(
          beforeId: "live-before",
          anchorId: "live-tool",
          anchorPartId: "live-tool-call",
          afterId: "live-after",
          finalText: "partial",
          finalReasoning: "finishing",
          beforeCreatedAt: null,
          anchorCreatedAt: null,
          afterCreatedAt: null,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        containsAll(["live-before", "live-tool", "live-after"]),
      );
    });

    test("shared imported assistant occurrence rejects both anchored windows", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user", text: "request", createdAt: null, promptId: null),
          _assistantMessageWithText(
            id: "replay-a",
            text: "first",
            reasoning: "reasoning-a",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-1", partId: "tool-1-call", tool: "wait-1", createdAt: null),
          _assistantMessageWithText(
            id: "replay-shared",
            text: "middle complete",
            reasoning: "reasoning-middle",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-2", partId: "tool-2-call", tool: "wait-2", createdAt: null),
          _assistantMessageWithText(
            id: "replay-b",
            text: "last complete",
            reasoning: "reasoning-b",
            createdAt: null,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessages(
        history: history,
        messages: [
          _assistantMessageWithText(
            id: "live-a",
            text: "first",
            reasoning: "reasoning-a",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-1", partId: "tool-1-call", tool: "wait-1", createdAt: null),
          _assistantMessageWithText(
            id: "live-middle-partial",
            text: "middle",
            reasoning: "reasoning-middle",
            createdAt: null,
          ),
          _assistantMessageWithText(
            id: "live-middle-exact",
            text: "middle complete",
            reasoning: "reasoning-middle",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-2", partId: "tool-2-call", tool: "wait-2", createdAt: null),
          _assistantMessageWithText(
            id: "live-b",
            text: "last",
            reasoning: "reasoning-b",
            createdAt: null,
          ),
        ],
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        [
          "replay-user",
          "replay-a",
          "live-a",
          "tool-1",
          // The exact copy still matches between its tool anchors: the partial
          // row the replay doesn't hold doesn't separate them.
          "live-middle-partial",
          "replay-shared",
          "tool-2",
          "replay-b",
          "live-b",
        ],
      );
    });

    test("shared stored assistant occurrence rejects both anchored windows", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user", text: "request", createdAt: null, promptId: null),
          _assistantMessageWithText(
            id: "replay-a",
            text: "first",
            reasoning: "reasoning-a",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-1", partId: "tool-1-call", tool: "wait-1", createdAt: null),
          _assistantMessageWithText(
            id: "replay-middle-complete",
            text: "middle complete",
            reasoning: "reasoning-middle",
            createdAt: null,
          ),
          _assistantMessageWithText(
            id: "replay-middle-exact",
            text: "middle",
            reasoning: "reasoning-middle",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-2", partId: "tool-2-call", tool: "wait-2", createdAt: null),
          _assistantMessageWithText(
            id: "replay-b",
            text: "last complete",
            reasoning: "reasoning-b",
            createdAt: null,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessages(
        history: history,
        messages: [
          _assistantMessageWithText(
            id: "live-a",
            text: "first",
            reasoning: "reasoning-a",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-1", partId: "tool-1-call", tool: "wait-1", createdAt: null),
          _assistantMessageWithText(
            id: "live-shared",
            text: "middle",
            reasoning: "reasoning-middle",
            createdAt: null,
          ),
          _assistantToolMessage(id: "tool-2", partId: "tool-2-call", tool: "wait-2", createdAt: null),
          _assistantMessageWithText(
            id: "live-b",
            text: "last",
            reasoning: "reasoning-b",
            createdAt: null,
          ),
        ],
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        [
          "replay-user",
          "replay-a",
          "live-a",
          "tool-1",
          "replay-middle-complete",
          "replay-middle-exact",
          "live-shared",
          "tool-2",
          "replay-b",
          "live-b",
        ],
      );
    });

    test("a duplicated imported anchor does not trigger window reconciliation", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user-1", text: "request", createdAt: null, promptId: null),
          ..._assistantToolAssistantWindow(
            beforeId: "replay-before-1",
            anchorId: "tool-anchor",
            anchorPartId: "tool-anchor-call",
            afterId: "replay-after-1",
            finalText: "partial and complete",
            finalReasoning: "finishing",
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: null,
          ),
          _messageWithText(id: "replay-user-2", text: "request", createdAt: null, promptId: null),
          ..._assistantToolAssistantWindow(
            beforeId: "replay-before-2",
            anchorId: "tool-anchor",
            anchorPartId: "tool-anchor-call",
            afterId: "replay-after-2",
            finalText: "partial and complete",
            finalReasoning: "finishing",
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: null,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessages(
        history: history,
        messages: _assistantToolAssistantWindow(
          beforeId: "live-before",
          anchorId: "tool-anchor",
          anchorPartId: "tool-anchor-call",
          afterId: "live-after",
          finalText: "partial",
          finalReasoning: "finishing",
          beforeCreatedAt: null,
          anchorCreatedAt: null,
          afterCreatedAt: null,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        containsAll(["live-before", "live-after"]),
      );
    });

    test("a reordered anchored fragment remains distinct", () async {
      final importedWindow = _assistantToolAssistantWindow(
        beforeId: "replay-before",
        anchorId: "tool-anchor",
        anchorPartId: "tool-anchor-call",
        afterId: "replay-after",
        finalText: "partial and complete",
        finalReasoning: "finishing",
        beforeCreatedAt: null,
        anchorCreatedAt: null,
        afterCreatedAt: null,
      );
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user", text: "request", createdAt: null, promptId: null),
          importedWindow[1],
          importedWindow[0],
          importedWindow[2],
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessages(
        history: history,
        messages: _assistantToolAssistantWindow(
          beforeId: "live-before",
          anchorId: "tool-anchor",
          anchorPartId: "tool-anchor-call",
          afterId: "live-after",
          finalText: "partial",
          finalReasoning: "finishing",
          beforeCreatedAt: null,
          anchorCreatedAt: null,
          afterCreatedAt: null,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        containsAll(["live-before", "live-after"]),
      );
    });

    test("identical replay turns with distinct tool anchors retain multiplicity", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-user-1", text: "request", createdAt: null, promptId: null),
          ..._assistantToolAssistantWindow(
            beforeId: "replay-before-1",
            anchorId: "tool-anchor-1",
            anchorPartId: "tool-anchor-1-call",
            afterId: "replay-after-1",
            finalText: "partial and complete",
            finalReasoning: "finishing",
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: null,
          ),
          _messageWithText(id: "replay-user-2", text: "request", createdAt: null, promptId: null),
          ..._assistantToolAssistantWindow(
            beforeId: "replay-before-2",
            anchorId: "tool-anchor-2",
            anchorPartId: "tool-anchor-2-call",
            afterId: "replay-after-2",
            finalText: "partial and complete",
            finalReasoning: "finishing",
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: null,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessages(
        history: history,
        messages: [
          ..._assistantToolAssistantWindow(
            beforeId: "live-before-1",
            anchorId: "tool-anchor-1",
            anchorPartId: "tool-anchor-1-call",
            afterId: "live-after-1",
            finalText: "partial",
            finalReasoning: "finishing",
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: null,
          ),
          ..._assistantToolAssistantWindow(
            beforeId: "live-before-2",
            anchorId: "tool-anchor-2",
            anchorPartId: "tool-anchor-2-call",
            afterId: "live-after-2",
            finalText: "partial",
            finalReasoning: "finishing",
            beforeCreatedAt: null,
            anchorCreatedAt: null,
            afterCreatedAt: null,
          ),
        ],
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(await _storedMessages(history: history, sessionId: "ses_a"), hasLength(8));
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        containsAll(["tool-anchor-1", "tool-anchor-2", "replay-after-1", "replay-after-2"]),
      );
    });

    test("semantic replay matching preserves equal content in a different ordered context", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-prompt", text: "continue", createdAt: 300, promptId: null),
          _assistantMessageWithText(
            id: "replay-response",
            text: "replayed response",
            reasoning: null,
            createdAt: 400,
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(id: "live-prompt", text: "continue", createdAt: 100, promptId: "prompt-live"),
      );
      await _captureMessageWithParts(
        history: history,
        message: _assistantMessageWithText(
          id: "live-response",
          text: "live-only response",
          reasoning: null,
          createdAt: 200,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["live-prompt", "live-response", "replay-prompt", "replay-response"],
      );
    });

    test("semantic replay matching preserves singleton content with conflicting creation times", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "anchor", text: "anchor", createdAt: 50, promptId: null),
          _messageWithText(id: "replay", text: "same content", createdAt: 200, promptId: null),
          _messageWithText(id: "end", text: "end", createdAt: 300, promptId: null),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      for (final message in [
        _messageWithText(id: "anchor", text: "anchor", createdAt: 50, promptId: "anchor-live"),
        _messageWithText(id: "live", text: "same content", createdAt: 100, promptId: "prompt-live"),
        _messageWithText(id: "end", text: "end", createdAt: 300, promptId: "end-live"),
      ]) {
        await _captureMessageWithParts(history: history, message: message);
      }

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["anchor", "live", "replay", "end"],
      );
    });

    test("exact identity anchors tolerate replayed payload updates", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "anchor", text: "final anchor", createdAt: 50, promptId: null),
          _messageWithText(id: "replay", text: "same content", createdAt: 100, promptId: null),
          _messageWithText(id: "end", text: "final end", createdAt: 150, promptId: null),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      for (final message in [
        _messageWithText(id: "anchor", text: "draft anchor", createdAt: 50, promptId: "anchor-live"),
        _messageWithText(id: "live", text: "same content", createdAt: 100, promptId: "prompt-live"),
        _messageWithText(id: "end", text: "draft end", createdAt: 150, promptId: "end-live"),
      ]) {
        await _captureMessageWithParts(history: history, message: message);
      }

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["anchor", "replay", "end"],
      );
    });

    test("semantic replay context ignores reasoning omitted by replay", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-prompt", text: "continue", createdAt: 100, promptId: null),
          _assistantMessageWithText(id: "replay-response", text: "answer", reasoning: null, createdAt: 200),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(id: "live-prompt", text: "continue", createdAt: 100, promptId: "prompt-live"),
      );
      await _captureMessageWithParts(
        history: history,
        message: _assistantMessageWithText(
          id: "live-response",
          text: "answer",
          reasoning: "live-only reasoning",
          createdAt: 200,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay-prompt", "replay-response", "live-response"],
      );
    });

    test("semantic replay matching lets imported attribution replace matching live attribution", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          MessageWithParts(
            info: const Message.assistant(
              id: "replay",
              sessionID: "ses_a",
              agent: "copilot",
              modelID: "model-2",
              providerID: "copilot",
              sender: MessageSender.agent,
              time: MessageTime(created: 200, completed: 201),
              notice: null,
            ),
            parts: [_part(id: "replay-part", messageId: "replay", text: "same response")],
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: MessageWithParts(
          info: const Message.assistant(
            id: "live",
            sessionID: "ses_a",
            agent: "copilot",
            modelID: null,
            providerID: null,
            sender: MessageSender.agent,
            time: MessageTime(created: 200, completed: 201),
            notice: null,
          ),
          parts: [_part(id: "live-part", messageId: "live", text: "same response")],
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect(stored.map((message) => message.info.id), const ["replay"]);
      expect((stored.single.info as MessageAssistant).modelID, "model-2");
    });

    group("command invocations", () {
      const review = CommandInvocation(name: "review", source: CommandSource.skill, arguments: "src");
      MessageWithParts invoked({required String id, required CommandInvocation? invocation}) {
        final message = _messageWithText(id: id, text: "src", createdAt: 100, promptId: null);
        return switch (message.info) {
          final MessageUser user => MessageWithParts(
            info: user.copyWith(invocation: invocation),
            parts: message.parts,
          ),
          _ => message,
        };
      }

      Future<List<CommandInvocation?>> storedInvocations({required TestChatHistory history}) async => [
        for (final message in await _storedMessages(history: history, sessionId: "ses_a"))
          switch (message.info) {
            MessageUser(:final invocation) => invocation,
            _ => null,
          },
      ];

      test("a later update of the user turn keeps the invocation stored live", () async {
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: const []));
        await _captureMessageWithParts(
          history: history,
          message: invoked(id: "m1", invocation: review),
        );
        await _captureMessageWithParts(
          history: history,
          message: invoked(id: "m1", invocation: null),
        );

        expect(await storedInvocations(history: history), [review]);
      });

      test("a replay of the same id keeps the stored invocation, and its own one wins", () async {
        const own = CommandInvocation(name: "plan", source: CommandSource.command, arguments: null);
        for (final (replayed, expected) in [(null, review), (own, own)]) {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [invoked(id: "m1", invocation: replayed)],
            ),
          );
          await _captureMessageWithParts(
            history: history,
            message: invoked(id: "m1", invocation: review),
          );

          await history.service.backfillSession(sessionId: "ses_a");

          expect(await storedInvocations(history: history), [expected]);
        }
      });

      test("a stamped live turn matches its replay under another id and keeps the invocation", () async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(transcript: [invoked(id: "replay", invocation: null)]),
        );
        await _captureMessageWithParts(
          history: history,
          message: invoked(id: "live", invocation: review),
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          const ["replay"],
        );
        expect(await storedInvocations(history: history), [review]);
      });

      test("adjacent cards keep their stored order when the replay records them after their reply", () async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(
            transcript: [
              _assistantMessageWithText(id: "reply", text: "Done", reasoning: null, createdAt: 110),
              invoked(id: "first", invocation: null),
              invoked(id: "second", invocation: null),
            ],
          ),
        );
        await _captureMessageWithParts(
          history: history,
          message: invoked(id: "first", invocation: review),
        );
        await _captureMessageWithParts(
          history: history,
          message: invoked(id: "second", invocation: review),
        );
        await _captureMessageWithParts(
          history: history,
          message: _assistantMessageWithText(id: "reply", text: "Done", reasoning: null, createdAt: 110),
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          const ["first", "second", "reply"],
        );
      });

      group("a replay that records only the arguments as their own turn", () {
        const plan = CommandInvocation(name: "plan", source: CommandSource.command, arguments: "Write tests");
        MessageWithParts liveCommand() {
          final message = _messageWithText(id: "live", text: "/plan Write tests", createdAt: 100, promptId: "p1");
          return switch (message.info) {
            final MessageUser user => MessageWithParts(
              info: user.copyWith(invocation: plan),
              parts: message.parts,
            ),
            _ => message,
          };
        }

        test("folds that turn into the card, and its neighbors still match their replay", () async {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _messageWithText(id: "replay-start", text: "Start", createdAt: null, promptId: null),
                _messageWithText(id: "replay", text: "Write tests", createdAt: null, promptId: null),
              ],
            ),
          );
          await _captureMessageWithParts(
            history: history,
            message: _messageWithText(id: "live-start", text: "Start", createdAt: 50, promptId: "p0"),
          );
          await _captureMessageWithParts(history: history, message: liveCommand());

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            const ["replay-start", "replay"],
          );
          expect(await storedInvocations(history: history), [null, plan]);
        });

        test("matches the run's live answer to its replay, so the turn shows once", () async {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _messageWithText(id: "replay-start", text: "Start", createdAt: null, promptId: null),
                _messageWithText(id: "replay", text: "Write tests", createdAt: null, promptId: null),
                _assistantMessageWithText(id: "replay-answer", text: "Done", reasoning: null, createdAt: null),
              ],
            ),
          );
          await _captureMessageWithParts(
            history: history,
            message: _messageWithText(id: "live-start", text: "Start", createdAt: 50, promptId: "p0"),
          );
          await _captureMessageWithParts(history: history, message: liveCommand());
          await _captureMessageWithParts(
            history: history,
            message: _assistantMessageWithText(id: "live-answer", text: "Done", reasoning: null, createdAt: 120),
          );

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            const ["replay-start", "replay", "replay-answer"],
          );
        });

        test("keeps the card above the command's reply that the replay records first", () async {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _assistantMessageWithText(id: "reply", text: "Plan mode on.", reasoning: null, createdAt: 110),
                _messageWithText(id: "replay", text: "Write tests", createdAt: 120, promptId: null),
              ],
            ),
          );
          await _captureMessageWithParts(history: history, message: liveCommand());
          await _captureMessageWithParts(
            history: history,
            message: _assistantMessageWithText(id: "reply", text: "Plan mode on.", reasoning: null, createdAt: 110),
          );

          for (var import = 0; import < 2; import++) {
            await history.service.backfillSession(sessionId: "ses_a");

            expect(
              (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
              const ["replay", "reply"],
              reason: "import ${import + 1}",
            );
            expect(await storedInvocations(history: history), [plan, null]);
          }
        });

        test("leaves a plain turn alone when the replay has the command's own row", () async {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _messageWithText(id: "replay-command", text: "/plan Write tests", createdAt: 100, promptId: null),
                _messageWithText(id: "replay-plain", text: "Write tests", createdAt: 200, promptId: null),
              ],
            ),
          );
          await _captureMessageWithParts(history: history, message: liveCommand());
          await _captureMessageWithParts(
            history: history,
            message: _messageWithText(id: "live-plain", text: "Write tests", createdAt: 200, promptId: "p2"),
          );

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            const ["replay-command", "replay-plain"],
          );
          expect(await storedInvocations(history: history), [plan, null]);
        });

        test("leaves the card alone when the text is ambiguous", () async {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _messageWithText(id: "first", text: "Write tests", createdAt: 100, promptId: null),
                _messageWithText(id: "second", text: "Write tests", createdAt: 200, promptId: null),
              ],
            ),
          );
          await _captureMessageWithParts(history: history, message: liveCommand());

          await history.service.backfillSession(sessionId: "ses_a");

          expect(await storedInvocations(history: history), containsAllInOrder([null, null]));
          expect(await storedInvocations(history: history), contains(plan));
        });
      });

      group("a replay that records a run in another shape or not at all", () {
        const greet = CommandInvocation(name: "greet", source: CommandSource.command, arguments: "Alice");
        const hello = CommandInvocation(name: "skill:hello", source: CommandSource.skill, arguments: "for Bob");
        MessageWithParts liveRun({required String id, required String text, required CommandInvocation invocation}) {
          final message = _messageWithText(id: id, text: text, createdAt: null, promptId: "$id-prompt");
          return switch (message.info) {
            final MessageUser user => MessageWithParts(
              info: user.copyWith(invocation: invocation),
              parts: message.parts,
            ),
            _ => message,
          };
        }

        // Oh My Pi: untimed rows under fresh ids on every replay, a prompt
        // template as its expanded text, and no row for its own skill run.
        List<MessageWithParts> replay({required String generation}) => [
          _messageWithText(
            id: "$generation-greet",
            text: "Say hello to Alice.",
            createdAt: null,
            promptId: null,
          ),
          _assistantMessageWithText(id: "$generation-hi-alice", text: "Hi Alice", reasoning: null, createdAt: null),
          _messageWithText(id: "$generation-plain", text: "Say P", createdAt: null, promptId: null),
          _assistantMessageWithText(id: "$generation-p", text: "P", reasoning: null, createdAt: null),
          _assistantMessageWithText(id: "$generation-hi-bob", text: "Hi Bob", reasoning: null, createdAt: null),
        ];

        Future<TestChatHistory> liveSession({required List<MessageWithParts> transcript}) async {
          final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: transcript));
          await _captureMessages(
            history: history,
            messages: [
              liveRun(id: "live-greet", text: "/greet Alice", invocation: greet),
              _assistantMessageWithText(id: "live-hi-alice", text: "Hi Alice", reasoning: null, createdAt: null),
              _messageWithText(id: "live-plain", text: "Say P", createdAt: null, promptId: "live-plain-prompt"),
              _assistantMessageWithText(id: "live-p", text: "P", reasoning: null, createdAt: null),
              liveRun(id: "live-hello", text: "/skill:hello for Bob", invocation: hello),
              _assistantMessageWithText(id: "live-hi-bob", text: "Hi Bob", reasoning: null, createdAt: null),
            ],
          );
          // An import tells its own rows from live ones by their write time.
          await Future<void>.delayed(const Duration(milliseconds: 2));
          return history;
        }

        test("names the reshaped turn and keeps the unreplayed one in place, with no duplicate rows", () async {
          final history = await liveSession(transcript: replay(generation: "r1"));

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            const ["r1-greet", "r1-hi-alice", "r1-plain", "r1-p", "live-hello", "r1-hi-bob"],
          );
          expect(await storedInvocations(history: history), [greet, null, null, null, hello, null]);
        });

        test("keeps both names through a later import", () async {
          final transcript = replay(generation: "r1");
          final history = await liveSession(transcript: transcript);
          await history.service.backfillSession(sessionId: "ses_a");
          transcript
            ..clear()
            ..addAll(replay(generation: "r2"));
          await Future<void>.delayed(const Duration(milliseconds: 2));

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            const ["r2-greet", "r2-hi-alice", "r2-plain", "r2-p", "live-hello", "r2-hi-bob"],
          );
          expect(await storedInvocations(history: history), [greet, null, null, null, hello, null]);
        });

        test("drops a replayed reply and a named turn the harness later removes", () async {
          final transcript = replay(generation: "r1");
          final history = await liveSession(transcript: transcript);
          await history.service.backfillSession(sessionId: "ses_a");
          transcript
            ..clear()
            ..add(_messageWithText(id: "edited", text: "Say Q", createdAt: null, promptId: null))
            ..addAll(replay(generation: "r2").sublist(2, 4));
          await Future<void>.delayed(const Duration(milliseconds: 2));

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            const ["edited", "r2-plain", "r2-p", "live-hello"],
          );
        });

        // Hermes runs `/compress` and `/help` itself: its replay holds neither
        // the run nor its reply, and numbers untimed rows afresh on each load.
        test("keeps a run the replay doesn't hold, reply included, with each turn around it once", () async {
          const compress = CommandInvocation(name: "compress", source: CommandSource.command, arguments: null);
          List<MessageWithParts> replay({required String generation}) => [
            _messageWithText(id: "$generation-h0", text: "Say ALPHA", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "$generation-h1", text: "ALPHA", reasoning: null, createdAt: null),
            _messageWithText(id: "$generation-h2", text: "Say BETA", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "$generation-h3", text: "BETA", reasoning: null, createdAt: null),
          ];
          final transcript = replay(generation: "r1");
          final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: transcript));
          await _captureMessages(
            history: history,
            messages: [
              _messageWithText(id: "live-alpha", text: "Say ALPHA", createdAt: 100, promptId: "p1"),
              _assistantMessageWithText(id: "live-alpha-reply", text: "ALPHA", reasoning: null, createdAt: null),
              liveRun(id: "live-compress", text: "/compress", invocation: compress),
              _assistantMessageWithText(
                id: "live-compress-reply",
                text: "Context compressed",
                reasoning: null,
                createdAt: null,
              ),
              _messageWithText(id: "live-beta", text: "Say BETA", createdAt: 300, promptId: "p3"),
              _assistantMessageWithText(id: "live-beta-reply", text: "BETA", reasoning: null, createdAt: null),
            ],
          );

          for (final generation in ["r1", "r2"]) {
            transcript
              ..clear()
              ..addAll(replay(generation: generation));
            await Future<void>.delayed(const Duration(milliseconds: 2));

            await history.service.backfillSession(sessionId: "ses_a");

            expect(
              (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
              [
                "$generation-h0",
                "$generation-h1",
                "live-compress",
                "live-compress-reply",
                "$generation-h2",
                "$generation-h3",
              ],
              reason: "import $generation",
            );
          }
        });

        test("leaves a plain turn in a reshaped turn's place alone", () async {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _messageWithText(id: "replay", text: "Something else", createdAt: null, promptId: null),
                _assistantMessageWithText(id: "replay-reply", text: "Done", reasoning: null, createdAt: null),
              ],
            ),
          );
          await _captureMessages(
            history: history,
            messages: [
              _messageWithText(id: "live", text: "Do it", createdAt: null, promptId: "p1"),
              _assistantMessageWithText(id: "live-reply", text: "Done", reasoning: null, createdAt: null),
            ],
          );

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            containsAll(["replay", "live"]),
          );
        });
      });
    });

    // Oh My Pi replays untimed rows under fresh ids on every load.
    group("a replay under fresh ids", () {
      test("matches a live turn after an earlier import once", () async {
        final transcript = [
          _messageWithText(id: "r1-alpha", text: "Say ALPHA", createdAt: null, promptId: null),
          _assistantMessageWithText(id: "r1-alpha-reply", text: "ALPHA", reasoning: null, createdAt: null),
        ];
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: transcript));
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "live-alpha", text: "Say ALPHA", createdAt: 100, promptId: "p1"),
            _assistantMessageWithText(id: "live-alpha-reply", text: "ALPHA", reasoning: null, createdAt: null),
          ],
        );
        await history.service.backfillSession(sessionId: "ses_a");
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "live-beta", text: "Say BETA", createdAt: 300, promptId: "p2"),
            _assistantMessageWithText(id: "live-beta-reply", text: "BETA", reasoning: null, createdAt: null),
          ],
        );
        transcript
          ..clear()
          ..addAll([
            _messageWithText(id: "r2-alpha", text: "Say ALPHA", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "r2-alpha-reply", text: "ALPHA", reasoning: null, createdAt: null),
            _messageWithText(id: "r2-beta", text: "Say BETA", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "r2-beta-reply", text: "BETA", reasoning: null, createdAt: null),
          ]);
        await Future<void>.delayed(const Duration(milliseconds: 2));

        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          const ["r2-alpha", "r2-alpha-reply", "r2-beta", "r2-beta-reply"],
        );
      });

      // A live turn the replay doesn't hold yet separates no neighbors, so its
      // reply sits in the same context as an imported reply of the same text.
      test("keeps a live reply that looks like a replayed one", () async {
        final transcript = [
          _messageWithText(id: "r1-q", text: "Say Q", createdAt: null, promptId: null),
          _assistantMessageWithText(id: "r1-a", text: "A", reasoning: null, createdAt: null),
        ];
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: transcript));
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "live-q", text: "Say Q", createdAt: 100, promptId: "p1"),
            _assistantMessageWithText(id: "live-a", text: "A", reasoning: null, createdAt: null),
          ],
        );
        await history.service.backfillSession(sessionId: "ses_a");
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "live-x", text: "Say X", createdAt: 300, promptId: "p2"),
            _assistantMessageWithText(id: "live-x-a", text: "A", reasoning: null, createdAt: null),
          ],
        );
        transcript
          ..clear()
          ..addAll([
            _messageWithText(id: "r2-q", text: "Say Q", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "r2-a", text: "A", reasoning: null, createdAt: null),
          ]);
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          const ["r2-q", "r2-a", "live-x", "live-x-a"],
        );
      });

      // A read while the reply streams imports a replay that already holds the
      // reply, while the store holds its row without parts yet: Grok and GitHub
      // Copilot replay from a second process mid-turn.
      test("matches the newest turn once while its reply is still streaming", () async {
        const notice = _notice;
        final turns = <String, MessageWithParts Function({required String id, required int? createdAt})>{
          "a page answer": ({required id, required createdAt}) =>
              notice(id: id, createdAt: createdAt, pageRequestId: "sesori-page-1"),
          "a task approval": ({required id, required createdAt}) =>
              notice(id: id, createdAt: createdAt, pageRequestId: null),
          "a follow-up": ({required id, required createdAt}) =>
              _messageWithText(id: id, text: "Fixture follow-up", createdAt: createdAt, promptId: null),
        };
        for (final MapEntry(key: kind, value: turn) in turns.entries) {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _messageWithText(id: "ses_a-h1-user", text: "Say ALPHA", createdAt: null, promptId: null),
                _assistantMessageWithText(id: "ses_a-h2-assistant", text: "ALPHA", reasoning: null, createdAt: null),
                turn(id: "ses_a-h3-user", createdAt: null),
                _assistantMessageWithText(id: "ses_a-h4-assistant", text: "Noted.", reasoning: null, createdAt: null),
              ],
            ),
          );
          await _captureMessages(
            history: history,
            messages: [
              _messageWithText(id: "prm_a-user", text: "Say ALPHA", createdAt: 100, promptId: "prm_a"),
              _assistantMessageWithText(id: "live-alpha", text: "ALPHA", reasoning: null, createdAt: null),
              turn(id: "prm_n-user", createdAt: 300),
              MessageWithParts(
                info: _assistantMessageWithText(id: "live-reply", text: "", reasoning: null, createdAt: null).info,
                parts: const [],
              ),
            ],
          );

          await history.service.backfillSession(sessionId: "ses_a");

          final turnIds = [
            for (final message in await _storedMessages(history: history, sessionId: "ses_a"))
              if (message.parts case [MessagePartText(text: "You answered the fixture page." || "Fixture follow-up")])
                message.info.id,
          ];
          expect(turnIds, ["ses_a-h3-user"], reason: kind);
        }
      });

      // Oh My Pi takes a notice sent while a turn runs in after the tool call
      // it was waiting on, so the replay holds it later than the bridge's row.
      test("matches a notice the harness took in later", () async {
        for (final pageRequestId in ["sesori-page-1", null]) {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [
                _messageWithText(id: "ses_a-m1-user", text: "Say ALPHA", createdAt: null, promptId: null),
                _assistantMessageWithText(id: "ses_a-m2-assistant", text: "Waiting", reasoning: null, createdAt: null),
                _assistantMessageWithText(id: "ses_a-m3-assistant", text: "Done", reasoning: null, createdAt: null),
                _notice(id: "ses_a-m4-user", createdAt: null, pageRequestId: pageRequestId),
                _assistantMessageWithText(id: "ses_a-m5-assistant", text: "Noted.", reasoning: null, createdAt: null),
              ],
            ),
          );
          await _captureMessages(
            history: history,
            messages: [
              _messageWithText(id: "prm_a-user", text: "Say ALPHA", createdAt: 100, promptId: "prm_a"),
              _assistantMessageWithText(id: "ses_a-m2-assistant", text: "Waiting", reasoning: null, createdAt: null),
              _notice(id: "prm_n-user", createdAt: 300, pageRequestId: pageRequestId),
              _assistantMessageWithText(id: "ses_a-m3-assistant", text: "Done", reasoning: null, createdAt: null),
              _assistantMessageWithText(id: "ses_a-m5-assistant", text: "Noted.", reasoning: null, createdAt: null),
            ],
          );

          await history.service.backfillSession(sessionId: "ses_a");

          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
            const ["ses_a-m1-user", "ses_a-m2-assistant", "ses_a-m3-assistant", "ses_a-m4-user", "ses_a-m5-assistant"],
            reason: "page $pageRequestId",
          );
        }
      });

      test("keeps an equal notice sent at another time", () async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(
            transcript: [
              _messageWithText(id: "ses_a-m1-user", text: "Say ALPHA", createdAt: null, promptId: null),
              _notice(id: "ses_a-m2-user", createdAt: 200, pageRequestId: null),
            ],
          ),
        );
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "prm_a-user", text: "Say ALPHA", createdAt: 100, promptId: "prm_a"),
            _notice(id: "prm_n-user", createdAt: 300, pageRequestId: null),
          ],
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          containsAll(const ["ses_a-m2-user", "prm_n-user"]),
        );
      });

      // An earlier send of the same prompt, stale after an import, may be the
      // occurrence the replay holds, so the streaming tail can't claim it.
      test("keeps a repeated prompt whose reply is still streaming", () async {
        final transcript = [_messageWithText(id: "r1-q", text: "Say Q", createdAt: null, promptId: null)];
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: transcript));
        await _captureMessages(
          history: history,
          messages: [_messageWithText(id: "live-q", text: "Say Q", createdAt: 100, promptId: "p1")],
        );
        await history.service.backfillSession(sessionId: "ses_a");
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "live-q2", text: "Say Q", createdAt: 300, promptId: "p2"),
            MessageWithParts(
              info: _assistantMessageWithText(id: "live-q2-a", text: "", reasoning: null, createdAt: null).info,
              parts: const [],
            ),
          ],
        );
        transcript
          ..clear()
          ..add(_messageWithText(id: "r2-q", text: "Say Q", createdAt: null, promptId: null));
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          const ["r2-q", "live-q2", "live-q2-a"],
        );
      });

      // Oh My Pi replays no row for a reply whose model call failed.
      test("keeps each failed reply after its own turn", () async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(
            transcript: [
              for (final word in ["ALPHA", "BETA", "GAMMA"])
                _messageWithText(id: "r1-$word", text: "Say $word", createdAt: null, promptId: null),
            ],
          ),
        );
        await _captureMessages(
          history: history,
          messages: [
            for (final (index, word) in ["ALPHA", "BETA", "GAMMA"].indexed) ...[
              _messageWithText(id: "live-$word", text: "Say $word", createdAt: index * 100, promptId: "p$index"),
              _assistantMessageWithText(id: "failed-$word", text: "400 $word", reasoning: null, createdAt: null),
            ],
          ],
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          const ["r1-ALPHA", "failed-ALPHA", "r1-BETA", "failed-BETA", "r1-GAMMA", "failed-GAMMA"],
        );
      });
    });

    // A stopped turn keeps what the replay doesn't hold of it: Codex records
    // none of the reply it was streaming, and most ACP harnesses no stop.
    group("a stopped turn's live-only rows", () {
      final live = [
        _messageWithText(id: "h1-user", text: "Write a list", createdAt: 100, promptId: "p1"),
        _assistantMessageWithText(id: "live-partial", text: "1. Apples", reasoning: null, createdAt: 200),
        _stoppedMessage(id: "turn-stopped", createdAt: 300),
      ];
      final prompt = _messageWithText(id: "h1-user", text: "Write a list", createdAt: 100, promptId: null);

      Future<List<String>> idsAfterTwoImports({required List<MessageWithParts> replay}) async {
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: replay));
        await _captureMessages(history: history, messages: live);
        for (var import = 0; import < 2; import++) {
          await Future<void>.delayed(const Duration(milliseconds: 2));
          await history.service.backfillSession(sessionId: "ses_a");
        }
        return [for (final message in await _storedMessages(history: history, sessionId: "ses_a")) message.info.id];
      }

      test("keeps the streamed reply the replay lacks before the stopped row it holds", () async {
        expect(
          await idsAfterTwoImports(
            replay: [
              prompt,
              _stoppedMessage(id: "turn-stopped", createdAt: 300),
            ],
          ),
          ["h1-user", "live-partial", "turn-stopped"],
        );
      });

      test("keeps a live-only stopped row while the replay holds its prompt", () async {
        expect(await idsAfterTwoImports(replay: [prompt]), ["h1-user", "live-partial", "turn-stopped"]);
      });

      test("keeps that a refused step ended the turn, whether or not the replay holds an error for it", () async {
        for (final replay in [
          [prompt],
          [prompt, _errorMessage(id: "h2", errorName: "failed_turn", text: "The turn failed", createdAt: null)],
        ]) {
          final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: replay));
          await _captureMessages(
            history: history,
            messages: [
              prompt,
              _stoppedMessage(id: "h1-user-halt", createdAt: 300, kind: MessageErrorKind.permissionRefused),
            ],
          );
          await history.service.backfillSession(sessionId: "ses_a");
          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).last.info,
            isA<MessageError>().having((info) => info.kind, "kind", MessageErrorKind.permissionRefused),
          );
        }
      });

      test("leaves an unstopped turn's live-only rows to the replay", () async {
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: [prompt]));
        await _captureMessages(history: history, messages: live.sublist(0, 2));
        for (var import = 0; import < 2; import++) {
          await Future<void>.delayed(const Duration(milliseconds: 2));
          await history.service.backfillSession(sessionId: "ses_a");
        }
        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          ["h1-user"],
        );
      });

      test("leaves with its prompt when the harness rolls the turn back", () async {
        final transcript = [prompt];
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: transcript));
        await _captureMessages(history: history, messages: live);
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await history.service.backfillSession(sessionId: "ses_a");

        transcript
          ..clear()
          ..add(_messageWithText(id: "h2-user", text: "Something else", createdAt: 400, promptId: null));
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          ["h2-user"],
        );
      });
    });

    group("handoff stamps", () {
      const sent = MessageHandoff.sent(targetSessionId: "target", targetTitle: "Target");
      const notSent = MessageHandoffNotSent(targetSessionId: "target", targetTitle: "Target");
      MessageWithParts stamped({required String id, required MessageHandoff? handoff}) {
        final message = _messageWithText(id: id, text: "Fixture request", createdAt: 100, promptId: null);
        return switch (message.info) {
          final MessageUser user => MessageWithParts(
            info: user.copyWith(handoff: handoff),
            parts: message.parts,
          ),
          _ => message,
        };
      }

      Future<List<MessageHandoff?>> storedHandoffs({required TestChatHistory history}) async => [
        for (final message in await _storedMessages(history: history, sessionId: "ses_a"))
          switch (message.info) {
            MessageUser(:final handoff) => handoff,
            _ => null,
          },
      ];

      test("a later update of the user turn keeps the handoff stored live", () async {
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: const []));
        await _captureMessageWithParts(
          history: history,
          message: stamped(id: "m1", handoff: sent),
        );
        await _captureMessageWithParts(
          history: history,
          message: stamped(id: "m1", handoff: null),
        );

        expect(await storedHandoffs(history: history), [sent]);
      });

      test("a later unstamped update of a notice's echo keeps its stored Sesori row", () async {
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: const []));
        final echo = stamped(id: "m1", handoff: null);
        const sesori = Message.assistant(
          id: "m1",
          sessionID: "ses_a",
          agent: null,
          modelID: null,
          providerID: null,
          sender: MessageSender.sesori,
          time: MessageTime(created: 100, completed: null),
          notice: null,
        );
        await _captureMessageWithParts(
          history: history,
          message: MessageWithParts(info: sesori, parts: echo.parts),
        );
        await _captureMessageWithParts(history: history, message: echo);

        final stored = await _storedMessages(history: history, sessionId: "ses_a");
        expect([for (final message in stored) message.info], [sesori]);
      });

      test("a replay keeps the stored handoff, under the same id or another one", () async {
        for (final replayId in ["live", "replay"]) {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(transcript: [stamped(id: replayId, handoff: null)]),
          );
          await _captureMessageWithParts(
            history: history,
            message: stamped(id: "live", handoff: sent),
          );

          await history.service.backfillSession(sessionId: "ses_a");

          final stored = await _storedMessages(history: history, sessionId: "ses_a");
          expect(stored.map((message) => message.info.id), [replayId]);
          expect(await storedHandoffs(history: history), [sent]);
        }
      });

      test("a replay keeps the stored prompt id, under the same id or another one", () async {
        for (final replayId in ["live", "replay"]) {
          final history = createTestChatHistory(
            sessionRepository: _FakeSessionRepository(
              transcript: [_messageWithText(id: replayId, text: "Fixture request", createdAt: 100, promptId: null)],
            ),
          );
          await _captureMessageWithParts(
            history: history,
            message: _messageWithText(id: "live", text: "Fixture request", createdAt: 100, promptId: "prompt-1"),
          );

          await history.service.backfillSession(sessionId: "ses_a");

          final stored = await _storedMessages(history: history, sessionId: "ses_a");
          expect(
            [
              for (final message in stored)
                if (message.info case MessageUser(:final id, :final promptId)) (id, promptId),
            ],
            [(replayId, "prompt-1")],
          );
        }
      });

      test(
        "marking a send as not sent replaces a sent stamp or stamps an unstamped request, and announces each",
        () async {
          final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: const []));
          final announced = <(String, MessageHandoff?, String)>[];
          final requests = history.service.notSentRequests.listen(
            (request) => announced.add((
              request.info.id,
              switch (request.info) {
                MessageUser(:final handoff) => handoff,
                _ => null,
              },
              request.parts.whereType<MessagePartText>().map((part) => part.text).join(),
            )),
          );
          addTearDown(requests.cancel);
          const received = MessageHandoff.received(
            sourceSessionId: "source",
            sourceTitle: null,
            summary: "Fixture summary",
            transcriptPath: "/fixture/transcript.md",
          );
          await _captureMessageWithParts(
            history: history,
            message: stamped(id: "m1", handoff: sent),
          );
          await _captureMessageWithParts(
            history: history,
            message: stamped(id: "m2", handoff: received),
          );
          await _captureMessageWithParts(
            history: history,
            message: stamped(id: "m3", handoff: null),
          );

          for (final messageId in ["m1", "m2", "m3", "missing"]) {
            await history.service.markHandoffNotSent(sessionId: "ses_a", messageId: messageId, notSent: notSent);
          }
          // Only the marked requests go out, stamped and with their text, which
          // an unechoed request has not shown yet, before the mark returns, so
          // ahead of the send's empty queue.
          expect(announced, [
            ("m1", notSent, "Fixture request"),
            ("m3", notSent, "Fixture request"),
          ]);
          // A later update of the turn keeps the replaced stamp.
          await _captureMessageWithParts(
            history: history,
            message: stamped(id: "m1", handoff: null),
          );

          // The harness stored m3 without the echo that would have stamped it.
          expect(await storedHandoffs(history: history), [notSent, received, notSent]);
        },
      );
    });

    test("semantic replay matching preserves repeated-message multiplicity", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-1", text: "repeated", createdAt: 100, promptId: null),
          _messageWithText(id: "replay-2", text: "repeated", createdAt: 200, promptId: null),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      for (final message in [
        _messageWithText(id: "live-1", text: "repeated", createdAt: 100, promptId: "prompt-1"),
        _messageWithText(id: "live-2", text: "repeated", createdAt: 200, promptId: "prompt-2"),
        _messageWithText(id: "live-only", text: "repeated", createdAt: 300, promptId: "prompt-3"),
      ]) {
        await _captureMessageWithParts(history: history, message: message);
      }

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay-1", "replay-2", "live-only"],
      );
    });

    test("partial replay matches repeated rows by creation time", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-2", text: "continue", createdAt: 200, promptId: null),
          _messageWithText(id: "replay-3", text: "continue", createdAt: 300, promptId: null),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      for (final message in [
        _messageWithText(id: "live-1", text: "continue", createdAt: 100, promptId: "prompt-1"),
        _messageWithText(id: "live-2", text: "continue", createdAt: 200, promptId: "prompt-2"),
        _messageWithText(id: "live-3", text: "continue", createdAt: 300, promptId: "prompt-3"),
      ]) {
        await _captureMessageWithParts(history: history, message: message);
      }

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["live-1", "replay-2", "replay-3"],
      );
    });

    test("equal-sized shifted replay aligns repeated rows by creation time", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-2", text: "continue", createdAt: 200, promptId: null),
          _messageWithText(id: "replay-3", text: "continue", createdAt: 300, promptId: null),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      for (final message in [
        _messageWithText(id: "live-1", text: "continue", createdAt: 100, promptId: "prompt-1"),
        _messageWithText(id: "live-2", text: "continue", createdAt: 200, promptId: "prompt-2"),
      ]) {
        await _captureMessageWithParts(history: history, message: message);
      }

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["live-1", "replay-2", "replay-3"],
      );
    });

    test("partial replay takes unanswered repeated prompts in order and keeps the rest", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithText(id: "replay-1", text: "continue", createdAt: null, promptId: null),
          _messageWithText(id: "replay-2", text: "continue", createdAt: null, promptId: null),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      for (final message in [
        _messageWithText(id: "live-1", text: "continue", createdAt: null, promptId: "prompt-1"),
        _messageWithText(id: "live-2", text: "continue", createdAt: null, promptId: "prompt-2"),
        _messageWithText(id: "live-3", text: "continue", createdAt: null, promptId: "prompt-3"),
      ]) {
        await _captureMessageWithParts(history: history, message: message);
      }

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay-1", "replay-2", "live-3"],
      );
    });

    group("a prompt whose reply a bridge stop left uncaptured", () {
      MessageWithParts prompt({required String id, required String text}) =>
          _messageWithText(id: id, text: text, createdAt: null, promptId: id.startsWith("live") ? id : null);
      MessageWithParts reply({required String id, required String text}) =>
          _assistantMessageWithText(id: id, text: text, reasoning: null, createdAt: null);
      MessageWithParts failure({required String id}) =>
          _errorMessage(id: id, errorName: "HermesTurnError", text: "Not processed", createdAt: null);

      Future<List<String>> idsAfterReplay({
        required List<MessageWithParts> live,
        required List<MessageWithParts> replay,
      }) async {
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: replay));
        await _captureMessages(history: history, messages: live);
        await history.service.backfillSession(sessionId: "ses_a");
        return [
          for (final message in await _storedMessages(history: history, sessionId: "ses_a")) message.info.id,
        ];
      }

      test("shows once after the harness finished its turn, and after a later turn", () async {
        final transcript = [
          prompt(id: "replay-1", text: "Start"),
          reply(id: "replay-2", text: "Started"),
          prompt(id: "replay-3", text: "Run it"),
          reply(id: "replay-4", text: "Ran it"),
        ];
        final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: transcript));
        Future<List<String>> storedIds() async => [
          for (final message in await _storedMessages(history: history, sessionId: "ses_a")) message.info.id,
        ];
        await _captureMessages(
          history: history,
          messages: [
            prompt(id: "live-1", text: "Start"),
            reply(id: "live-2", text: "Started"),
            prompt(id: "live-3", text: "Run it"),
          ],
        );
        await history.service.backfillSession(sessionId: "ses_a");
        expect(await storedIds(), const ["replay-1", "replay-2", "replay-3", "replay-4"]);

        await Future<void>.delayed(const Duration(milliseconds: 2));
        await _captureMessages(
          history: history,
          messages: [
            prompt(id: "live-5", text: "And now?"),
            reply(id: "live-6", text: "Done"),
          ],
        );
        transcript.addAll([prompt(id: "replay-5", text: "And now?"), reply(id: "replay-6", text: "Done")]);
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await history.service.backfillSession(sessionId: "ses_a");
        expect(await storedIds(), const ["replay-1", "replay-2", "replay-3", "replay-4", "replay-5", "replay-6"]);
      });

      test("shows once each for two prompts with a row of the harness between them", () async {
        expect(
          await idsAfterReplay(
            live: [
              prompt(id: "live-1", text: "Run it"),
              prompt(id: "live-2", text: "Then commit"),
            ],
            replay: [
              prompt(id: "replay-1", text: "Run it"),
              failure(id: "replay-2"),
              prompt(id: "replay-3", text: "Then commit"),
              reply(id: "replay-4", text: "Done"),
            ],
          ),
          const ["replay-1", "replay-2", "replay-3", "replay-4"],
        );
      });

      test("shows twice when the same text was sent twice", () async {
        expect(
          await idsAfterReplay(
            live: [
              prompt(id: "live-1", text: "continue"),
              prompt(id: "live-2", text: "continue"),
            ],
            replay: [
              prompt(id: "replay-1", text: "continue"),
              failure(id: "replay-2"),
              prompt(id: "replay-3", text: "continue"),
              reply(id: "replay-4", text: "Done"),
            ],
          ),
          const ["replay-1", "replay-2", "replay-3", "replay-4"],
        );
      });

      test("stays visible when the harness holds only one of two equal prompts", () async {
        expect(
          await idsAfterReplay(
            live: [
              prompt(id: "live-1", text: "continue"),
              prompt(id: "live-2", text: "continue"),
            ],
            replay: [
              prompt(id: "replay-1", text: "continue"),
              reply(id: "replay-2", text: "Done"),
            ],
          ),
          const ["replay-1", "replay-2", "live-2"],
        );
      });

      test("never takes one replayed row for two prompts", () async {
        expect(
          await idsAfterReplay(
            live: [
              reply(id: "shared-reply", text: "Hi"),
              prompt(id: "live-1", text: "continue"),
              prompt(id: "shared-prompt", text: "Start"),
              prompt(id: "live-2", text: "continue"),
            ],
            replay: [
              prompt(id: "shared-prompt", text: "Start"),
              reply(id: "shared-reply", text: "Hi"),
              prompt(id: "replay-1", text: "continue"),
            ],
          ),
          unorderedEquals(["shared-prompt", "shared-reply", "replay-1", "live-2"]),
        );
      });

      test("stays visible when the replay holds another text or attachment there", () async {
        MessageWithParts withPicture({required String id, required String attachment}) {
          final message = prompt(id: id, text: "Look");
          return message.copyWith(
            parts: [
              ...message.parts,
              MessagePart.file(
                id: "$id-file",
                sessionID: "ses_a",
                messageID: id,
                attachment: MessageAttachment.remoteUrl(url: attachment, mime: "image/png", filename: null),
              ),
            ],
          );
        }

        expect(
          await idsAfterReplay(
            live: [withPicture(id: "live-1", attachment: "https://example.com/a.png")],
            replay: [
              withPicture(id: "replay-1", attachment: "https://example.com/b.png"),
              reply(id: "replay-2", text: "Done"),
            ],
          ),
          unorderedEquals(["live-1", "replay-1", "replay-2"]),
        );
      });

      test("doesn't pair by order once its reply was captured", () async {
        expect(
          await idsAfterReplay(
            live: [
              prompt(id: "live-1", text: "continue"),
              reply(id: "live-2", text: "Live only"),
            ],
            replay: [
              prompt(id: "replay-1", text: "continue"),
              reply(id: "replay-2", text: "Another reply"),
            ],
          ),
          unorderedEquals(["live-1", "live-2", "replay-1", "replay-2"]),
        );
      });
    });

    group("a turn Hermes records with rows the bridge didn't capture", () {
      const saved = "Not processed: model call failed";
      MessageWithParts prompt({required String id, required String text}) =>
          _messageWithText(id: id, text: text, createdAt: null, promptId: id.startsWith("live") ? id : null);
      MessageWithParts reply({required String id, required String text}) =>
          _assistantMessageWithText(id: id, text: text, reasoning: null, createdAt: null);
      MessageWithParts failure({required String id}) =>
          _errorMessage(id: id, errorName: "hermes_failed_turn", text: saved, createdAt: null);
      MessageWithParts stop({required String id}) => _stoppedMessage(id: id, createdAt: 200);
      MessageWithParts tool({required String id}) => MessageWithParts(
        info: reply(id: id, text: "").info,
        parts: [
          MessagePart.tool(
            id: "$id-part",
            sessionID: "ses_a",
            messageID: id,
            tool: "terminal",
            state: const ToolState(
              status: ToolStatus.running,
              title: null,
              shellCommand: "sleep 9",
              output: null,
              error: null,
            ),
            sesoriTool: null,
            sesoriDetail: null,
          ),
        ],
      );

      // One line per stored row: the id, and the kind of an error row.
      Future<List<String>> rows({required TestChatHistory history}) async => [
        for (final message in await _storedMessages(history: history, sessionId: "ses_a"))
          switch (message.info) {
            MessageError(:final id, :final kind) => "$id ${kind.name}",
            MessageUser(:final id) || MessageAssistant(:final id) => id,
          },
      ];

      Future<TestChatHistory> replayed({
        required List<MessageWithParts> live,
        required List<MessageWithParts> replay,
      }) async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(transcript: replay, replaysDuringTurn: false),
        );
        await _captureMessages(history: history, messages: live);
        await history.service.backfillSession(sessionId: "ses_a");
        return history;
      }

      test("shows a stopped prompt once, as stopped, also after a later import", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "Run it"),
            stop(id: "live-1-halt"),
          ],
          replay: [
            prompt(id: "h1", text: "Run it"),
            failure(id: "h2"),
          ],
        );
        Future<void> expectOneStoppedTurn() async {
          expect(await rows(history: history), const ["h1", "h2 stopped"]);
          expect(
            (await _storedMessages(history: history, sessionId: "ses_a")).last.info,
            isA<MessageError>().having((info) => info.errorMessage, "errorMessage", "Stopped"),
          );
        }

        await expectOneStoppedTurn();
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await history.service.backfillSession(sessionId: "ses_a");
        await expectOneStoppedTurn();
      });

      test("keeps a later failure of the turn beside its stopped row", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "Run it"),
            stop(id: "live-1-halt"),
            reply(id: "live-2", text: "Went on"),
          ],
          replay: [
            prompt(id: "h1", text: "Run it"),
            reply(id: "h2", text: "Went on"),
            failure(id: "h3"),
          ],
        );
        expect(await rows(history: history), containsAll(const ["h1", "h2", "h3 failure", "live-1-halt stopped"]));
      });

      test("shows equal prompts stopped in a row once each", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "continue"),
            stop(id: "live-1-halt"),
            prompt(id: "live-2", text: "continue"),
            stop(id: "live-2-halt"),
            prompt(id: "live-3", text: "continue"),
            reply(id: "live-4", text: "Done"),
          ],
          replay: [
            prompt(id: "h1", text: "continue"),
            failure(id: "h2"),
            prompt(id: "h3", text: "continue"),
            failure(id: "h4"),
            prompt(id: "h5", text: "continue"),
            reply(id: "h6", text: "Done"),
          ],
        );
        expect(await rows(history: history), const ["h1", "h2 stopped", "h3", "h4 stopped", "h5", "h6"]);
      });

      test("keeps a stopped prompt the harness didn't record beside an equal one", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "continue"),
            stop(id: "live-1-halt"),
            prompt(id: "live-2", text: "continue"),
            reply(id: "live-3", text: "Done"),
          ],
          replay: [
            prompt(id: "h1", text: "continue"),
            reply(id: "h2", text: "Done"),
          ],
        );
        expect(await rows(history: history), const ["live-1", "live-1-halt stopped", "h1", "h2"]);
      });

      test("shows a prompt once when the bridge ended in the middle of its reply", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "Run it"),
            reply(id: "live-2", text: ""),
            prompt(id: "live-3", text: "Then commit"),
          ],
          replay: [
            prompt(id: "h1", text: "Run it"),
            reply(id: "h2", text: "Ran it"),
            prompt(id: "h3", text: "Then commit"),
            reply(id: "h4", text: "Done"),
          ],
        );
        expect(await rows(history: history), const ["h1", "h2", "h3", "h4"]);
      });

      test("pairs a cut-off turn by a tool call the replay holds, around its empty replies", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "Run it"),
            reply(id: "live-2", text: ""),
            tool(id: "tool-1"),
            reply(id: "live-3", text: ""),
          ],
          replay: [
            prompt(id: "h1", text: "Run it"),
            reply(id: "h2", text: "Let me look"),
            tool(id: "tool-1"),
            reply(id: "h3", text: "Done"),
          ],
        );
        expect(await rows(history: history), const ["h1", "h2", "tool-1", "h3"]);
      });

      test("keeps rows only the bridge has in place when an empty reply goes", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "Run it"),
            tool(id: "live-2"),
            reply(id: "live-3", text: ""),
            stop(id: "live-1-halt"),
          ],
          replay: [prompt(id: "h1", text: "Run it")],
        );
        expect(await rows(history: history), const ["h1", "live-2", "live-1-halt stopped"]);
      });

      test("keeps an empty reply while its turn may still run", () async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(
            transcript: [prompt(id: "h1", text: "Run it")],
          ),
        );
        await _captureMessages(
          history: history,
          messages: [
            prompt(id: "live-1", text: "Run it"),
            reply(id: "live-2", text: ""),
          ],
        );
        await history.service.backfillSession(sessionId: "ses_a");
        expect(await rows(history: history), const ["h1", "live-2"]);
      });

      for (final (:name, :first, :second) in const [
        (name: "different", first: "Run it", second: "Then commit"),
        (name: "equal", first: "continue", second: "continue"),
      ]) {
        test("shows two $name prompts once each when only the second was answered", () async {
          final history = await replayed(
            live: [
              prompt(id: "live-1", text: first),
              prompt(id: "live-2", text: second),
              reply(id: "live-3", text: "Done"),
            ],
            replay: [
              prompt(id: "h1", text: first),
              failure(id: "h2"),
              prompt(id: "h3", text: second),
              reply(id: "h4", text: "Done"),
            ],
          );
          expect(await rows(history: history), const ["h1", "h2 failure", "h3", "h4"]);
        });
      }

      test("keeps an answered prompt beside a replayed one of another text before the same reply", () async {
        final history = await replayed(
          live: [
            prompt(id: "live-1", text: "Then commit"),
            reply(id: "shared", text: "Done"),
          ],
          replay: [
            prompt(id: "h1", text: "Run it"),
            reply(id: "shared", text: "Done"),
          ],
        );
        expect(await rows(history: history), unorderedEquals(const ["live-1", "h1", "shared"]));
      });

      test("a chat already showing a stopped prompt twice shows it once after its next import", () async {
        final transcript = [
          prompt(id: "h1", text: "Run it"),
          failure(id: "h2"),
        ];
        // The replayed rows are taken by id, as an earlier import left them.
        final history = await replayed(
          live: [
            ...transcript,
            prompt(id: "live-1", text: "Run it"),
            stop(id: "live-1-halt"),
          ],
          replay: transcript,
        );
        expect(await rows(history: history), hasLength(4));
        await Future<void>.delayed(const Duration(milliseconds: 2));
        await history.service.backfillSession(sessionId: "ses_a");
        expect(await rows(history: history), const ["h1", "h2 failure"]);
      });
    });

    test("exact identity matches consume replay capacity before semantic matching", () async {
      final repository = _FakeSessionRepository(
        transcript: [_messageWithText(id: "replay", text: "repeated", createdAt: 100, promptId: null)],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      for (final message in [
        _messageWithText(id: "live-1", text: "repeated", createdAt: 100, promptId: "prompt-1"),
        _messageWithText(id: "live-2", text: "repeated", createdAt: 200, promptId: "prompt-2"),
      ]) {
        await _captureMessageWithParts(history: history, message: message);
      }
      await history.service.backfillSession(sessionId: "ses_a");
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay", "live-2"],
      );

      await Future<void>.delayed(const Duration(milliseconds: 2));
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(id: "live-fresh", text: "repeated", createdAt: 300, promptId: "prompt-3"),
      );
      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay", "live-fresh"],
      );
    });

    test("stale rows do not shape semantic replay context", () async {
      final transcript = [
        _messageWithText(id: "anchor", text: "anchor", createdAt: 100, promptId: null),
        _messageWithText(id: "removed", text: "removed", createdAt: 200, promptId: null),
      ];
      final repository = _FakeSessionRepository(transcript: transcript);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");

      transcript
        ..removeWhere((message) => message.info.id == "removed")
        ..add(_messageWithText(id: "replay-result", text: "same result", createdAt: 300, promptId: null));
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(id: "live-result", text: "same result", createdAt: 300, promptId: "prompt-live"),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["anchor", "replay-result"],
      );
    });

    test("semantic replay matching compares normalized stored attachments", () async {
      const attachment = MessageAttachment.inlineImage(
        mime: "image/png",
        base64: "AQID",
        filename: "fixture.png",
      );
      final repository = _FakeSessionRepository(
        transcript: [
          MessageWithParts(
            info: _messageAt(id: "replay", createdAt: 200),
            parts: [_part(id: "replay-part", messageId: "replay", text: "", attachment: attachment)],
          ),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: MessageWithParts(
          info: _messageAt(id: "live", createdAt: 200),
          parts: [_part(id: "live-part", messageId: "live", text: "", attachment: attachment)],
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay"],
      );
    });

    test("semantic replay matching ignores persisted parts hidden from transcripts", () async {
      final repository = _FakeSessionRepository(
        transcript: [_messageWithText(id: "replay", text: "visible", createdAt: 100, promptId: null)],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: MessageWithParts(
          info: _messageAt(id: "live", createdAt: 100),
          parts: [
            const MessagePart.snapshot(id: "snapshot", sessionID: "ses_a", messageID: "live"),
            _part(id: "text", messageId: "live", text: "visible"),
            const MessagePart.patch(id: "patch", sessionID: "ses_a", messageID: "live"),
            const MessagePart.compaction(id: "compaction", sessionID: "ses_a", messageID: "live"),
          ],
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay"],
      );
    });

    test("semantic reconciliation does not log malformed transcript content", () async {
      final repository = _FakeSessionRepository(
        transcript: [_messageWithText(id: "replay", text: "replayed", createdAt: 200, promptId: null)],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await _captureMessageWithParts(
        history: history,
        message: _messageWithText(id: "live", text: "live", createdAt: 100, promptId: "prompt-live"),
      );
      await history.database.customStatement(
        "UPDATE history_parts SET part_json = 'secret_payload_fragment' "
        "WHERE session_id = 'ses_a' AND message_id = 'live'",
      );

      final warning = await _captureWarningLog(() => history.service.backfillSession(sessionId: "ses_a"));

      expect(warning, contains("Unable to normalize stored history for replay comparison"));
      expect(warning, isNot(contains("secret_payload_fragment")));
    });

    test("a re-import restores retained messages to timestamp order", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithPartsAt(id: "before", createdAt: 100),
          _messageWithPartsAt(id: "after", createdAt: 300),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");
      // Write times are what separate a live capture from the import it follows,
      // and this whole setup runs inside one millisecond otherwise.
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _messageAt(id: "retained", createdAt: 200),
      );
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: const Message.error(
          id: "retained-error",
          sessionID: "ses_a",
          agent: null,
          modelID: null,
          providerID: null,
          errorName: "Error",
          errorMessage: "failed",
          time: null,
        ),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["before", "retained", "retained-error", "after"],
      );
    });

    // Hermes sends a failed turn's real reason live but saves only a fixed
    // closing row, so its replay has a notice for the turn in other words. The
    // error name says whether the replayed notice is the same kind of notice
    // (a stand-in for the live reason) or adds something of its own.
    group("a failed turn's notice", () {
      const liveReason = "custom didn't respond in time on any of 3 attempts.\n\nProvider said: Connection error.";
      const savedRow = "Your request was not processed. Send it again if you still want me to carry it out.";
      const partialRow =
          "This turn did not complete. Some actions may already have run; verify their effects before resending.";

      List<MessageWithParts> failedTurnReplay({required String text, required String errorName}) => [
        _messageWithText(id: "h1-user", text: "Hello", createdAt: null, promptId: null),
        _errorMessage(id: "h2-error", errorName: errorName, text: text, createdAt: null),
      ];

      Future<TestChatHistory> liveFailedTurn({
        required _FakeSessionRepository repository,
        required String liveText,
      }) async {
        final history = createTestChatHistory(sessionRepository: repository);
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "live-user", text: "Hello", createdAt: 100, promptId: null),
            _errorMessage(id: "live-error", errorName: "hermes_failed_turn", text: liveText, createdAt: 200),
          ],
        );
        return history;
      }

      Future<List<String>> storedNotices({required TestChatHistory history}) async => [
        for (final message in await _storedMessages(history: history, sessionId: "ses_a"))
          if (message.info case MessageError(:final errorMessage)) errorMessage,
      ];

      test("is the live reason alone after a reload when the saved row is the same kind", () async {
        final history = await liveFailedTurn(
          repository: _FakeSessionRepository(
            transcript: failedTurnReplay(text: savedRow, errorName: "hermes_failed_turn"),
          ),
          liveText: liveReason,
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(
          (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
          const ["h1-user", "h2-error"],
        );
        expect(await storedNotices(history: history), const [liveReason]);
      });

      test("adds a saved row of another kind after the live reason", () async {
        final history = await liveFailedTurn(
          repository: _FakeSessionRepository(
            transcript: failedTurnReplay(text: partialRow, errorName: "hermes_partial_turn"),
          ),
          liveText: liveReason,
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(await storedNotices(history: history), const ["$liveReason\n\n$partialRow"]);
      });

      test("keeps its wording across later re-imports", () async {
        for (final (replay, expected) in [
          (failedTurnReplay(text: savedRow, errorName: "hermes_failed_turn"), liveReason),
          (failedTurnReplay(text: partialRow, errorName: "hermes_partial_turn"), "$liveReason\n\n$partialRow"),
        ]) {
          final history = await liveFailedTurn(
            repository: _FakeSessionRepository(transcript: replay),
            liveText: liveReason,
          );
          await history.service.backfillSession(sessionId: "ses_a");
          await Future<void>.delayed(const Duration(milliseconds: 2));
          // The session moved on outside Sesori.
          replay.add(_messageWithText(id: "h3-user", text: "Try again", createdAt: null, promptId: null));

          await history.service.backfillSession(sessionId: "ses_a");
          await history.service.backfillSession(sessionId: "ses_a");

          expect(await storedNotices(history: history), [expected]);
        }
      });

      test("drops a same-kind saved row an earlier reload added", () async {
        final history = await liveFailedTurn(
          repository: _FakeSessionRepository(
            transcript: failedTurnReplay(text: savedRow, errorName: "hermes_failed_turn"),
          ),
          liveText: "$liveReason\n\n$savedRow",
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(await storedNotices(history: history), const [liveReason]);
      });

      // With part of the reply streamed, Hermes sends no reason and the live
      // notice already uses the saved row's words.
      test("stays one notice after a reload when part of the reply streamed first", () async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(
            transcript: [
              _messageWithText(id: "h1-user", text: "Hello", createdAt: null, promptId: null),
              _assistantMessageWithText(id: "h2-reply", text: "Starting on it", reasoning: null, createdAt: null),
              _errorMessage(id: "h3-error", errorName: "hermes_failed_turn", text: savedRow, createdAt: null),
            ],
          ),
        );
        await _captureMessages(
          history: history,
          messages: [
            _messageWithText(id: "live-user", text: "Hello", createdAt: 100, promptId: null),
            _assistantMessageWithText(id: "live-reply", text: "Starting on it", reasoning: null, createdAt: 150),
            _errorMessage(id: "live-error", errorName: "hermes_failed_turn", text: savedRow, createdAt: 200),
          ],
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(await storedNotices(history: history), const [savedRow]);
      });

      test("is the saved row alone for a turn that failed outside Sesori", () async {
        final history = createTestChatHistory(
          sessionRepository: _FakeSessionRepository(
            transcript: failedTurnReplay(text: savedRow, errorName: "hermes_failed_turn"),
          ),
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(await storedNotices(history: history), const [savedRow]);
      });

      test("for another turn stays its own notice", () async {
        final history = await liveFailedTurn(
          repository: _FakeSessionRepository(
            transcript: [
              _messageWithText(id: "h1-user", text: "Other prompt", createdAt: null, promptId: null),
              _errorMessage(id: "h2-error", errorName: "hermes_failed_turn", text: savedRow, createdAt: null),
            ],
          ),
          liveText: liveReason,
        );

        await history.service.backfillSession(sessionId: "ses_a");

        expect(await storedNotices(history: history), unorderedEquals(const [savedRow, liveReason]));
      });
    });

    // Codex names the reason only live; its file records a turn its own
    // reviewer ended like a user Stop, under the same turn id.
    test("a failure seen live keeps its reason when the harness saved it as a stop", () async {
      final prompt = _messageWithText(id: "prompt", text: "Clean up", createdAt: 100, promptId: null);
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(
          transcript: [
            prompt,
            _stoppedMessage(id: "turn-1", createdAt: 200),
          ],
        ),
      );
      await history.service.captureMessage(sessionId: "ses_a", message: prompt.info);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _errorMessage(id: "turn-1", errorName: "CodexError", text: "Too many refusals", createdAt: 200).info,
      );

      for (var reload = 0; reload < 2; reload++) {
        await history.service.backfillSession(sessionId: "ses_a");

        final errors = (await _storedMessages(
          history: history,
          sessionId: "ses_a",
        )).map((message) => message.info).whereType<MessageError>();
        expect(
          errors.map((error) => (error.id, error.kind, error.errorMessage)),
          [("turn-1", MessageErrorKind.failure, "Too many refusals")],
        );
      }
    });

    // OMP sends nothing live for a stop, so the shared ACP plugin adds the
    // stopped row; OMP replays the stop as its "Interrupted by user" reason.
    test("an OMP stop seen live stays one stopped row after a reload", () async {
      const sessionId = "ses_a";
      final replayTranscript = <MessageWithParts>[];
      final history = createTestChatHistory(sessionRepository: _FakeSessionRepository(transcript: replayTranscript));
      final mapper = OmpEventMapper(
        launchDirectory: "/repo",
        pluginId: OmpPluginIdentity.id,
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: AcpChildSessionTracker(),
        compactionTracker: OmpCompactionTracker(clock: const ServerClock()),
        hasPendingTurn: ({required sessionId}) => false,
        clock: const ServerClock(),
      )..beginTurn(sessionId: sessionId, messageId: "live-user");
      await _captureAcpEvents(
        history: history,
        sessionId: sessionId,
        events: [
          ...mapper.mapSentPrompt(
            sessionId: sessionId,
            messageId: "live-user",
            promptId: "prompt-1",
            parts: const [PluginPromptPart.text(text: "request")],
            createdAtMs: 100,
          ),
          ...mapper.mapUserStop(sessionId: sessionId),
        ],
      );
      final collector = AcpReplayCollector(
        sessionUpdateNormalizer: mapper.normalizeSessionUpdate,
        shellCommandResolver: null,
        toolNameResolver: null,
        sesoriToolResolver: null,
        sessionId: sessionId,
        agentId: OmpPluginIdentity.id,
        initialUserMessage: null,
        messageIdOverride: null,
        messageTimeResolver: null,
        haltClassifier: mapper.classifyHaltNotice,
        toolPartReplacement: null,
        toolPartSuppression: null,
      );
      for (final update in [
        {
          "sessionUpdate": "user_message_chunk",
          "content": {"type": "text", "text": "request"},
          "messageId": "user-1",
        },
        {
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Interrupted by user"},
          "messageId": "assistant-1",
        },
      ]) {
        collector.consume({"update": update});
      }
      replayTranscript.addAll(collector.build().toSharedMessageWithParts(sessionId: sessionId));

      for (var reload = 0; reload < 2; reload++) {
        await history.service.backfillSession(sessionId: sessionId);

        final errors = [
          for (final message in await _storedMessages(history: history, sessionId: sessionId))
            if (message.info case final MessageError error) error,
        ];
        expect(
          errors.map((error) => (error.kind, error.errorMessage)),
          [(MessageErrorKind.stopped, "Stopped")],
        );
      }
    });

    // Editing a message in the backend's own client rolls the session back and
    // deletes what followed. A bridge that was not watching never sees the
    // removal events, so the re-import's gap is the only evidence it gets.
    test("drops a message an earlier transcript contained and this one omits", () async {
      final transcript = [
        _messageWithPartsAt(id: "kept", createdAt: 100),
        _messageWithPartsAt(id: "reverted", createdAt: 200),
      ];
      final repository = _FakeSessionRepository(transcript: transcript);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");

      transcript
        ..removeWhere((message) => message.info.id == "reverted")
        ..add(_messageWithPartsAt(id: "replacement", createdAt: 300));
      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["kept", "replacement"],
      );
    });

    test("a capture during the fetch keeps its newer freshness marks", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      // Seed a row so the backfill's pre-fetch snapshot exists and is provably
      // older than the capture that lands during the fetch.
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "seed"),
      );
      final beforeFetch = await _syncState(history: history, sessionId: "ses_a");
      repository.onFetch = () => history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "during-fetch"),
      );

      await history.service.backfillSession(sessionId: "ses_a");

      final state = await _syncState(history: history, sessionId: "ses_a");
      expect(
        state.watermark,
        greaterThanOrEqualTo(beforeFetch.watermark),
        reason: "a backfill must not rewind a watermark advanced during its fetch",
      );
      expect(state.backendActivityAt, greaterThanOrEqualTo(beforeFetch.backendActivityAt));
      expect(state.syncedAt, isNotNull);
    });

    test("a removal captured before the backfill defers to the fetched transcript", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithParts(id: "m1"),
          _messageWithParts(id: "m2"),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "m2"),
      );

      await history.service.captureMessageRemoved(
        sessionId: "ses_a",
        messageId: "m2",
        shouldCapture: () => true,
      );
      await history.service.backfillSession(sessionId: "ses_a");

      // The fetch happens after the removal, so its transcript is the newer
      // observation. A message the backend still reports is not deleted yet,
      // and mirroring the backend is the point of a backfill.
      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["m1", "m2"],
      );
    });

    test("a removal captured during the fetch is not resurrected", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithParts(id: "m1"),
          _messageWithParts(id: "m2"),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      Future<void>? removal;
      repository.onFetch = () async {
        removal = history.service.captureMessageRemoved(
          sessionId: "ses_a",
          messageId: "m2",
          shouldCapture: () => true,
        );
      };

      await history.service.backfillSession(sessionId: "ses_a");
      await removal;

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["m1"],
      );
    });

    test("a part removal racing the backfill is not resurrected", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      Future<void>? removal;
      repository.onFetch = () async {
        removal = history.service.capturePartRemoved(
          sessionId: "ses_a",
          messageId: "m1",
          partId: "m1-p1",
          shouldCapture: () => true,
        );
      };

      await history.service.backfillSession(sessionId: "ses_a");
      await removal;

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      expect(stored.single.parts, isEmpty, reason: "the removal is newer than the fetched transcript");
    });

    test("a failed fetch propagates and leaves the session unsynced", () async {
      final repository = _FakeSessionRepository(transcript: const [], error: StateError("backend down"));
      final history = createTestChatHistory(sessionRepository: repository);

      await expectLater(history.service.backfillSession(sessionId: "ses_a"), throwsStateError);
      expect(await history.repository.getSyncState(sessionId: "ses_a"), isNull);
    });

    test("an empty transcript is a valid synced state", () async {
      final repository = _FakeSessionRepository(transcript: const []);
      final history = createTestChatHistory(sessionRepository: repository);

      await history.service.backfillSession(sessionId: "ses_a");

      expect(await _storedMessages(history: history, sessionId: "ses_a"), isEmpty);
      expect((await _syncState(history: history, sessionId: "ses_a")).syncedAt, isNotNull);
    });

    // A harness can record a live row under an identity its replay never
    // reports (Claude Code folds queued peer sends into one turn under another
    // id) and stream it without a creation time. When the replay doesn't hold
    // the row, the import keeps it but cannot order it by time.
    test("a retained untimed live row keeps its place instead of moving to the end", () async {
      final transcript = <MessageWithParts>[
        _messageWithText(id: "u1", text: "first prompt", createdAt: 100, promptId: null),
        _assistantMessageWithText(id: "a1", text: "first reply", reasoning: null, createdAt: 110),
      ];
      final repository = _FakeSessionRepository(
        transcript: transcript,
        pluginSessionIds: const {
          "opencode": {"ses_a"},
        },
      );
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.backfillSession(sessionId: "ses_a");

      final mergedTurn = _automationMessage(id: "auto-merged", text: "notice one\nnotice two", createdAt: 200);
      final laterTurns = [
        _assistantMessageWithText(id: "a2", text: "handled both", reasoning: null, createdAt: 210),
        _messageWithText(id: "u3", text: "next prompt", createdAt: 300, promptId: null),
        _assistantMessageWithText(id: "a3", text: "latest reply", reasoning: null, createdAt: 310),
      ];
      await _captureMessages(
        history: history,
        messages: [
          _automationMessage(id: "auto-first-send", text: "notice one", createdAt: null),
          mergedTurn,
          ...laterTurns,
        ],
      );
      // A bridge restart drops the sync marker, so the next import keeps
      // every stored row its replay doesn't hold.
      await history.service.invalidatePluginHistory(pluginId: "opencode");
      transcript.addAll([mergedTurn, ...laterTurns]);

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["u1", "a1", "auto-first-send", "auto-merged", "a2", "u3", "a3"],
      );
    });
  });

  group("chat history interruption anchor", () {
    late AppDatabase db;
    late RecordingInterruptionMutations mutations;
    final earlierRun = DateTime.utc(2026, 11, 15, 10);

    setUp(() async {
      db = createTestDatabase();
      mutations = RecordingInterruptionMutations();
      await insertTestSessionInDirectory(
        db: db,
        sessionId: "ses_a",
        pluginId: "opencode",
        projectId: "p1",
        directory: "/repo",
      );
    });

    tearDown(() => db.close());

    // The live row the bridge captured, and the replay that replaces it under
    // another id.
    final live = _messageWithText(id: "live", text: "same content", createdAt: 200, promptId: "prompt-live");
    final replay = _messageWithText(id: "replay", text: "same content", createdAt: 200, promptId: null);

    Future<SessionRunningTurnRecord> leftover({required SessionInterruptionRepository interruptions}) async {
      await interruptions.markRunning(sessionId: "ses_a", at: earlierRun);
      return (await interruptions.readLeftovers(pluginId: "opencode", startedBefore: DateTime.utc(2027))).single;
    }

    test("a re-import that replaces the anchor moves the interruption onto the replacement", () async {
      final interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(transcript: [replay]),
        interruptions: interruptions,
        mutations: mutations,
      );
      await _captureMessageWithParts(history: history, message: live);
      expect(
        await history.service.convertInterruptedTurn(leftover: await leftover(interruptions: interruptions)),
        isTrue,
      );
      expect((await interruptions.readMany(sessionIds: {"ses_a"}))["ses_a"]?.afterMessageId, "live");

      await history.service.backfillSession(sessionId: "ses_a");

      expect((await interruptions.readMany(sessionIds: {"ses_a"}))["ses_a"]?.afterMessageId, "replay");
      expect(mutations.updated, ["ses_a"]);
    });

    // The bridge stopped after storing the turn's reasoning and before the
    // tool row the replay has next.
    test("a re-import matches the live row the interrupted turn ends on once", () async {
      final interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(
          transcript: [
            _messageWithText(id: "replay-prompt", text: "Run it", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "replay-thinking", text: "Thinking", reasoning: null, createdAt: null),
            _assistantMessageWithText(id: "replay-tool", text: "Ran it", reasoning: null, createdAt: null),
          ],
        ),
        interruptions: interruptions,
        mutations: mutations,
      );
      await _captureMessages(
        history: history,
        messages: [
          _messageWithText(id: "live-prompt", text: "Run it", createdAt: 100, promptId: "p1"),
          _assistantMessageWithText(id: "live-thinking", text: "Thinking", reasoning: null, createdAt: null),
        ],
      );
      await history.service.convertInterruptedTurn(leftover: await leftover(interruptions: interruptions));

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay-prompt", "replay-thinking", "replay-tool"],
      );
      expect((await interruptions.readMany(sessionIds: {"ses_a"}))["ses_a"]?.afterMessageId, "replay-thinking");
    });

    test("the first read matches that row before the plugin resolves the running turn", () async {
      final interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(
          transcript: [
            _messageWithText(id: "replay-prompt", text: "Run it", createdAt: null, promptId: null),
            _assistantMessageWithText(id: "replay-thinking", text: "Thinking", reasoning: null, createdAt: null),
            _assistantMessageWithText(id: "replay-tool", text: "Ran it", reasoning: null, createdAt: null),
          ],
        ),
        interruptions: interruptions,
        mutations: mutations,
      );
      await _captureMessages(
        history: history,
        messages: [
          _messageWithText(id: "live-prompt", text: "Run it", createdAt: 100, promptId: "p1"),
          _assistantMessageWithText(id: "live-thinking", text: "Thinking", reasoning: null, createdAt: null),
        ],
      );
      await leftover(interruptions: interruptions);

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay-prompt", "replay-thinking", "replay-tool"],
      );
    });

    test("a re-import matches that row when the stop cut its reasoning off mid-stream", () async {
      MessageWithParts thinking({required String id, required String text}) => MessageWithParts(
        info: Message.assistant(
          id: id,
          sessionID: "ses_a",
          agent: "copilot",
          modelID: null,
          providerID: null,
          sender: MessageSender.agent,
          time: null,
          notice: null,
        ),
        parts: [MessagePart.reasoning(id: "$id-reasoning", sessionID: "ses_a", messageID: id, text: text)],
      );
      final interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(
          transcript: [
            _messageWithText(id: "replay-prompt", text: "Run it", createdAt: null, promptId: null),
            thinking(id: "replay-thinking", text: "Thinking"),
            _assistantMessageWithText(id: "replay-tool", text: "Ran it", reasoning: null, createdAt: null),
          ],
        ),
        interruptions: interruptions,
        mutations: mutations,
      );
      await _captureMessages(
        history: history,
        messages: [
          _messageWithText(id: "live-prompt", text: "Run it", createdAt: 100, promptId: "p1"),
          thinking(id: "live-thinking", text: ""),
        ],
      );
      await history.service.convertInterruptedTurn(leftover: await leftover(interruptions: interruptions));

      await history.service.backfillSession(sessionId: "ses_a");

      expect(
        (await _storedMessages(history: history, sessionId: "ses_a")).map((message) => message.info.id),
        const ["replay-prompt", "replay-thinking", "replay-tool"],
      );
      expect((await interruptions.readMany(sessionIds: {"ses_a"}))["ses_a"]?.afterMessageId, "replay-thinking");
    });

    test("a re-import queued while a conversion is between its read and its write anchors to a stored row", () async {
      final interruptions = _GatedInterruptions(dao: SessionInterruptionDao(database: db));
      final history = createTestChatHistory(
        sessionRepository: _FakeSessionRepository(transcript: [replay]),
        interruptions: interruptions,
        mutations: mutations,
      );
      await _captureMessageWithParts(history: history, message: live);
      final conversion = history.service.convertInterruptedTurn(leftover: await leftover(interruptions: interruptions));
      // The conversion has read "live" as the newest message.
      expect(await interruptions.reached.future, "live");

      final reimport = history.service.backfillSession(sessionId: "ses_a");
      await pumpEventQueue();
      interruptions.gate.complete();
      await (conversion, reimport).wait;

      final stored = await _storedMessages(history: history, sessionId: "ses_a");
      final anchor = (await interruptions.readMany(sessionIds: {"ses_a"}))["ses_a"]?.afterMessageId;
      expect(anchor, "replay");
      expect(stored.map((message) => message.info.id), contains(anchor));
    });
  });

  group("chat history reconcile", () {
    test("purges history whose session left the catalog and keeps the rest", () async {
      final repository = _FakeSessionRepository(transcript: const [], existingSessionIds: {"ses_known"});
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.captureMessage(
        sessionId: "ses_known",
        message: _message(id: "m1"),
      );
      await history.service.captureMessage(
        sessionId: "ses_orphan",
        message: _message(id: "m2"),
      );

      await ChatHistoryReconcileService(
        sessionRepository: repository,
        chatHistoryService: history.service,
      ).reconcile();

      expect(await _storedMessages(history: history, sessionId: "ses_known"), hasLength(1));
      expect(await _storedMessages(history: history, sessionId: "ses_orphan"), isEmpty);
      expect(await history.repository.getSyncState(sessionId: "ses_orphan"), isNull);
    });
  });
}

Future<void> _captureAcpEvents({
  required TestChatHistory history,
  required String sessionId,
  required List<BridgeSseEvent> events,
}) async {
  for (final event in events) {
    switch (event) {
      case BridgeSseMessageUpdated(:final info):
        await history.service.captureMessage(
          sessionId: sessionId,
          message: info.toSharedMessage(sessionId: sessionId),
        );
      case BridgeSseMessagePartUpdated(:final part):
        await history.service.capturePart(
          sessionId: sessionId,
          part: part.toShared(sessionId: sessionId),
        );
      case _:
        break;
    }
  }
}

Future<String> _captureWarningLog(Future<void> Function() action) async {
  final output = BufferingStdout();
  final previousLevel = Log.level;
  try {
    Log.level = LogLevel.warning;
    await IOOverrides.runZoned(action, stderr: () => output);
  } finally {
    Log.level = previousLevel;
  }
  return output.text;
}

Future<List<MessageWithParts>> _storedMessages({
  required TestChatHistory history,
  required String sessionId,
}) async => (await history.repository.getSessionMessages(
  sessionId: sessionId,
  storageScope: testAttachmentStorageScope(sessionId: sessionId),
)).messages;

Future<ChatHistorySyncState> _syncState({
  required TestChatHistory history,
  required String sessionId,
}) async => await history.repository.getSyncState(sessionId: sessionId) ?? fail("missing sync state for $sessionId");

Message _message({required String id}) => _messageAt(id: id, createdAt: 1);

Message _messageAt({required String id, required int createdAt}) => Message.user(
  invocation: null,
  handoff: null,
  promptId: null,
  id: id,
  sessionID: "ses_a",
  agent: null,
  time: MessageTime(created: createdAt, completed: null),
);

MessagePart _part({
  required String id,
  required String messageId,
  required String text,
  MessageAttachment? attachment,
}) => attachment == null
    ? MessagePart.text(id: id, sessionID: "ses_a", messageID: messageId, text: text)
    : MessagePart.file(id: id, sessionID: "ses_a", messageID: messageId, attachment: attachment);

MessageWithParts _messageWithParts({required String id}) => _messageWithPartsAt(id: id, createdAt: 1);

MessageWithParts _messageWithText({
  required String id,
  required String text,
  required int? createdAt,
  required String? promptId,
}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    promptId: promptId,
    id: id,
    sessionID: "ses_a",
    agent: null,
    time: createdAt == null ? null : MessageTime(created: createdAt, completed: null),
  ),
  parts: [_part(id: "$id-part", messageId: id, text: text)],
);

MessageWithParts _errorMessage({
  required String id,
  required String errorName,
  required String text,
  required int? createdAt,
}) => MessageWithParts(
  info: Message.error(
    id: id,
    sessionID: "ses_a",
    agent: "hermes",
    modelID: null,
    providerID: null,
    errorName: errorName,
    errorMessage: text,
    time: createdAt == null ? null : MessageTime(created: createdAt, completed: createdAt),
  ),
  parts: const [],
);

MessageWithParts _stoppedMessage({
  required String id,
  required int createdAt,
  MessageErrorKind kind = MessageErrorKind.stopped,
}) => MessageWithParts(
  info: Message.error(
    id: id,
    sessionID: "ses_a",
    agent: "codex",
    modelID: null,
    providerID: null,
    kind: kind,
    errorName: "CodexTurnAborted",
    errorMessage: "Stopped",
    time: MessageTime(created: createdAt, completed: createdAt),
  ),
  parts: const [],
);

MessageWithParts _assistantMessageWithText({
  required String id,
  required String text,
  required String? reasoning,
  required int? createdAt,
}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "ses_a",
    agent: "copilot",
    modelID: null,
    providerID: null,
    sender: MessageSender.agent,
    time: createdAt == null ? null : MessageTime(created: createdAt, completed: createdAt),
    notice: null,
  ),
  parts: [
    if (reasoning != null)
      MessagePart.reasoning(id: "$id-reasoning", sessionID: "ses_a", messageID: id, text: reasoning),
    _part(id: "$id-part", messageId: id, text: text),
  ],
);

MessageWithParts _automationMessage({
  required String id,
  required String text,
  required int? createdAt,
}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "ses_a",
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.system,
    time: createdAt == null ? null : MessageTime(created: createdAt, completed: null),
    notice: null,
  ),
  parts: [_part(id: "$id-part", messageId: id, text: text)],
);

MessageWithParts _assistantToolMessage({
  required String id,
  required String partId,
  required String tool,
  required int? createdAt,
}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "ses_a",
    agent: "copilot",
    modelID: null,
    providerID: null,
    sender: MessageSender.agent,
    time: createdAt == null ? null : MessageTime(created: createdAt, completed: createdAt),
    notice: null,
  ),
  parts: [
    MessagePart.tool(
      id: partId,
      sessionID: "ses_a",
      messageID: id,
      tool: tool,
      state: const ToolState(
        status: ToolStatus.completed,
        title: "Wait",
        shellCommand: "wait",
        output: "completed",
        error: null,
      ),
      sesoriTool: null,
      sesoriDetail: null,
    ),
  ],
);

List<MessageWithParts> _assistantToolAssistantWindow({
  required String beforeId,
  required String anchorId,
  required String anchorPartId,
  required String afterId,
  required String finalText,
  required String? finalReasoning,
  required int? beforeCreatedAt,
  required int? anchorCreatedAt,
  required int? afterCreatedAt,
}) => [
  _assistantMessageWithText(
    id: beforeId,
    text: "starting",
    reasoning: "planning",
    createdAt: beforeCreatedAt,
  ),
  _assistantToolMessage(
    id: anchorId,
    partId: anchorPartId,
    tool: "wait",
    createdAt: anchorCreatedAt,
  ),
  _assistantMessageWithText(
    id: afterId,
    text: finalText,
    reasoning: finalReasoning,
    createdAt: afterCreatedAt,
  ),
];

Future<void> _captureMessages({
  required TestChatHistory history,
  required List<MessageWithParts> messages,
}) async {
  for (final message in messages) {
    await _captureMessageWithParts(history: history, message: message);
  }
}

Future<void> _captureMessageWithParts({
  required TestChatHistory history,
  required MessageWithParts message,
}) async {
  await history.service.captureMessage(sessionId: "ses_a", message: message.info);
  for (final part in message.parts) {
    await history.service.capturePart(sessionId: "ses_a", part: part);
  }
}

MessageWithParts _messageWithPartsAt({required String id, required int createdAt}) => MessageWithParts(
  info: _messageAt(id: id, createdAt: createdAt),
  parts: [_part(id: "$id-p1", messageId: id, text: "text of $id")],
);

class _FakeSessionRepository({
  required final List<MessageWithParts> transcript,
  final Object? error,
  final Object? pluginSessionLookupError,
  final Set<String> existingSessionIds = const {},
  final Map<String, Set<String>> pluginSessionIds = const {},
  final bool replaysDuringTurn = true,
}) implements SessionRepository {
  int fetchCount = 0;

  /// Runs while the fetch is in flight, so a test can interleave live events.
  Future<void> Function()? onFetch;

  @override
  Future<SessionMessagesSnapshot> getSessionMessages({required String sessionId}) async {
    fetchCount++;
    // Yield so a second caller can observe the in-flight fetch.
    await Future<void>.delayed(Duration.zero);
    // Deliberately not awaited: production dispatches captures without
    // awaiting them, and awaiting one here would wait on the very queue this
    // fetch is holding.
    unawaited(Future<void>.sync(() => onFetch?.call() ?? Future<void>.value()));
    await Future<void>.delayed(Duration.zero);
    final failure = error;
    if (failure != null) throw failure;
    return (messages: transcript, promptDefaults: null);
  }

  @override
  Future<Set<String>> getExistingSessionIds({required Set<String> sessionIds}) async =>
      sessionIds.intersection(existingSessionIds);

  @override
  Future<Set<String>> getStoredSessionIdsForPlugin({required String pluginId}) async {
    final failure = pluginSessionLookupError;
    if (failure != null) throw failure;
    return pluginSessionIds[pluginId] ?? const {};
  }

  @override
  Future<Set<String>> getArchivedSessionIds({required Set<String> sessionIds}) async => const {};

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
  bool replaysHistoryDuringTurn({required String pluginId}) => replaysDuringTurn;

  @override
  Future<SessionStatus?> getSessionStatus({required String sessionId}) async => const SessionStatus.idle();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Pauses a conversion after it read its anchor and before it writes.
final class _GatedInterruptions({required super.dao}) extends SessionInterruptionRepository {
  final Completer<String?> reached = Completer();
  final Completer<void> gate = Completer();

  @override
  Future<bool> convertLeftover({required SessionRunningTurnRecord leftover, required String? afterMessageId}) async {
    reached.complete(afterMessageId);
    await gate.future;
    return await super.convertLeftover(leftover: leftover, afterMessageId: afterMessageId);
  }
}

MessageWithParts _notice({required String id, required int? createdAt, required String? pageRequestId}) =>
    MessageWithParts(
      info: sesoriNoticeRow(
        id: id,
        sessionId: "ses_a",
        time: createdAt == null ? null : MessageTime(created: createdAt, completed: null),
        notice: null,
      ),
      parts: [
        MessagePart.text(
          id: "$id-text",
          sessionID: "ses_a",
          messageID: id,
          text: "You answered the fixture page.",
          noticePageRequestId: pageRequestId,
        ),
      ],
    );
