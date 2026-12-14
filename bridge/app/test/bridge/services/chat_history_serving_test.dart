import "dart:async";

import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/session_options_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginSessionHistoryBusyException, PluginSessionUnrestorableException;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_session_options_service.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_chat_history.dart";

void main() {
  group("serving session messages", () {
    test("first read backfills from the plugin and matches it exactly", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithParts(id: "m1"),
          _messageWithParts(id: "m2"),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(served, equals(repository.transcript), reason: "store-served output must equal plugin-served output");
      expect(repository.fetchCount, 1);
    });

    test("a second read is served from the store without touching the plugin", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(repository.fetchCount, 1, reason: "a synced store must not cold-start the backend");
      expect(served.map((message) => message.info.id), const ["m1"]);
    });

    test("a first replay persists the latest prompt defaults and returns them with the stored fast mode", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..replayedPromptDefaults = const SessionPromptDefaults(
          agent: "build",
          model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: "high"),
        )
        ..storedFastMode = true;
      final history = createTestChatHistory(sessionRepository: repository);

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(
        page.replayedPromptDefaults,
        const SessionPromptDefaults(
          agent: "build",
          model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: "high"),
          fastMode: true,
        ),
        reason: "history does not record fast mode, so the stored choice must survive the replay",
      );
      expect(repository.promptDefaultsUpdates, [repository.replayedPromptDefaults]);

      final cached = await history.service.getSessionMessages(sessionId: "ses_a");
      expect(cached.replayedPromptDefaults, isNull);
      expect(repository.promptDefaultsUpdates, hasLength(1));
    });

    test("a replay omits prompt defaults when persistence fails", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..replayedPromptDefaults = const SessionPromptDefaults(
          agent: "build",
          model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: "high"),
        )
        ..promptDefaultsUpdateError = StateError("database unavailable");
      final history = createTestChatHistory(sessionRepository: repository);

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(page.replayedPromptDefaults, isNull, reason: "without the stored fast mode it would reset the client's");
      expect(page.messages, repository.transcript);
    });

    test("a reader queued behind a backfill receives its replayed prompt defaults", () async {
      final fetchGate = Completer<void>();
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..fetchGate = fetchGate.future
        ..replayedPromptDefaults = const SessionPromptDefaults(
          agent: "build",
          model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: "high"),
        );
      final history = createTestChatHistory(sessionRepository: repository);

      final first = history.service.getSessionMessages(sessionId: "ses_a");
      while (repository.fetchCount == 0) {
        await Future<void>.delayed(Duration.zero);
      }
      final queued = history.service.getSessionMessages(sessionId: "ses_a");
      fetchGate.complete();

      final pages = await Future.wait([first, queued]);
      expect(pages.map((page) => page.replayedPromptDefaults), [
        repository.replayedPromptDefaults,
        repository.replayedPromptDefaults,
      ]);
      expect(repository.fetchCount, 1);
    });

    // A send reads the source's summary this way once the summary turn ends.
    test("a backfill asked for while a read's backfill runs fetches again after it", () async {
      final fetchGate = Completer<void>();
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..fetchGate = fetchGate.future;
      final history = createTestChatHistory(sessionRepository: repository);

      final read = history.service.getSessionMessages(sessionId: "ses_a");
      while (repository.fetchCount == 0) {
        await Future<void>.delayed(Duration.zero);
      }
      // The turn ends while the read's fetch is out, and its caller asks for
      // history that holds the reply.
      repository
        ..transcript = [_messageWithParts(id: "m1"), _messageWithParts(id: "reply")]
        ..fetchGate = null;
      final backfill = history.service.backfillSession(sessionId: "ses_a");
      fetchGate.complete();
      await Future.wait([read, backfill]);

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;
      expect(served.map((message) => message.info.id), ["m1", "reply"]);
      expect(repository.fetchCount, 2);
    });

    test("observed backend activity forces one re-read, then settles", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");
      final synced = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      expect(repository.promptDefaultsUpdates, isEmpty);

      await history.service.observeBackendActivity(
        activity: [(sessionId: "ses_a", activityAt: synced.watermark + 5000)],
      );
      repository.transcript = [_messageWithParts(id: "m1"), _messageWithParts(id: "m2")];
      repository.replayedPromptDefaults = const SessionPromptDefaults(
        agent: "build",
        model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: "high"),
      );

      final refreshed = await history.service.getSessionMessages(sessionId: "ses_a");
      expect(
        refreshed.messages.map((message) => message.info.id),
        const ["m1", "m2"],
        reason: "a session advanced outside Sesori must be re-read",
      );
      expect(refreshed.replayedPromptDefaults, repository.replayedPromptDefaults);
      expect(repository.promptDefaultsUpdates, [repository.replayedPromptDefaults]);
      expect(repository.fetchCount, 2);

      await history.service.getSessionMessages(sessionId: "ses_a");
      expect(repository.fetchCount, 2, reason: "the refreshed store is current again");
    });

    test("a background re-read announces the prompt defaults a blocking read would return", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");
      final synced = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      await history.service.observeBackendActivity(
        activity: [(sessionId: "ses_a", activityAt: synced.watermark + 5000)],
      );
      repository.replayedPromptDefaults = const SessionPromptDefaults(
        agent: "build",
        model: AgentModel(providerID: "openai", modelID: "gpt-5", variant: "high"),
      );
      final refreshed = history.service.historyRefreshes.first;

      final served = await history.service.getSessionMessages(sessionId: "ses_a", backgroundRefresh: true);

      expect(served.replayedPromptDefaults, isNull, reason: "the stored page is served before the re-read");
      final refresh = await refreshed;
      expect(refresh.sessionId, "ses_a");
      expect(refresh.replayedPromptDefaults, repository.replayedPromptDefaults);
    });

    test("live capture alone keeps serving from the plugin", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);

      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "live"),
      );
      await history.service.getSessionMessages(sessionId: "ses_a");

      expect(
        repository.fetchCount,
        1,
        reason: "a capture-created row is not a complete transcript, so the first read must still backfill",
      );
    });

    test("a read reflects captures that raced the backfill fetch", () async {
      final repository = _FakeSessionRepository(
        transcript: [
          _messageWithParts(id: "m1"),
          _messageWithParts(id: "m2"),
        ],
      );
      final history = createTestChatHistory(sessionRepository: repository);
      // Several captures land while the fetch is in flight, so they queue
      // behind the backfill. Queue depth keeps the assertion about ordering
      // rather than about microtask luck.
      repository.onFetch = () {
        for (var index = 0; index < 25; index++) {
          unawaited(
            history.service.captureMessage(
              sessionId: "ses_a",
              message: _message(id: "filler-$index"),
            ),
          );
        }
        unawaited(
          history.service.captureMessageRemoved(
            sessionId: "ses_a",
            messageId: "m2",
            shouldCapture: () => true,
          ),
        );
      };

      final served = (await history.service.getSessionMessages(sessionId: "ses_a")).messages;

      expect(
        served.map((message) => message.info.id),
        isNot(contains("m2")),
        reason: "the queued removal is newer than the fetched snapshot",
      );
      expect(served.map((message) => message.info.id), contains("filler-24"));
    });

    test("a multi-session purge reserves every listed lane when submitted", () async {
      final fetchGate = Completer<void>();
      final repository = _FakeSessionRepository(transcript: const [])..fetchGate = fetchGate.future;
      final history = createTestChatHistory(sessionRepository: repository);
      final busy = history.service.backfillSession(sessionId: "ses_a");
      await Future<void>.delayed(Duration.zero);

      final purge = history.service.purgeSessionsHistory(sessionIds: ["ses_a", "ses_b"]);
      final capture = history.service.captureMessage(
        sessionId: "ses_b",
        message: _message(id: "after-purge"),
      );
      fetchGate.complete();
      await Future.wait([busy, purge, capture]);

      expect(
        (await history.repository.getSessionMessages(
          sessionId: "ses_b",
          storageScope: testAttachmentStorageScope(sessionId: "ses_b"),
        )).messages.map((message) => message.info.id),
        ["after-purge"],
      );
    });

    test("backend activity is checked only for sessions with history", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");
      final synced = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      history.repository.syncStateReads.clear();

      await history.service.observeBackendActivity(
        activity: [
          for (var index = 0; index < 100; index++) (sessionId: "ses_without_history_$index", activityAt: 1),
          (sessionId: "ses_a", activityAt: synced.watermark + 5000),
        ],
      );

      expect(history.repository.syncStateReads, ["ses_a"]);
      final state = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      expect(state.backendActivityAt, synced.watermark + 5000);
    });

    test("a staleness update enqueued during a read commits after it", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");
      final synced = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");

      // Issue the read, then enqueue the staleness update while it is still
      // running. The read must not observe a half-applied state, and the
      // update must still land.
      final reading = history.service.getSessionMessages(sessionId: "ses_a");
      final observing = history.service.observeBackendActivity(
        activity: [(sessionId: "ses_a", activityAt: synced.watermark + 5000)],
      );
      final served = (await reading).messages;
      await observing;

      expect(served.map((message) => message.info.id), const ["m1"]);
      final state = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      expect(state.backendActivityAt, greaterThan(state.watermark), reason: "the update still applied");

      repository.transcript = [_messageWithParts(id: "m1"), _messageWithParts(id: "m2")];
      expect(
        (await history.service.getSessionMessages(sessionId: "ses_a")).messages.map((message) => message.info.id),
        const ["m1", "m2"],
        reason: "the next read sees the staleness recorded during the previous one",
      );
    });

    test("an empty transcript is served without re-fetching", () async {
      final repository = _FakeSessionRepository(transcript: const []);
      final history = createTestChatHistory(sessionRepository: repository);

      expect((await history.service.getSessionMessages(sessionId: "ses_a")).messages, isEmpty);
      expect((await history.service.getSessionMessages(sessionId: "ses_a")).messages, isEmpty);
      expect(repository.fetchCount, 1, reason: "empty is a valid synced state, not a cache miss");
    });

    test("a fetch failure propagates instead of looking like an empty thread", () async {
      final repository = _FakeSessionRepository(transcript: const [], error: StateError("backend down"));
      final history = createTestChatHistory(sessionRepository: repository);

      await expectLater(history.service.getSessionMessages(sessionId: "ses_a"), throwsStateError);
    });
  });

  group("sessions the backend cannot restore", () {
    const unrestorable = PluginSessionUnrestorableException(
      operation: "session/load history replay",
      message: "This session can't be continued.",
    );

    test("serve the stored rows, flagged, with the plugin's message and without writing", () async {
      final repository = _FakeSessionRepository(transcript: const [], error: unrestorable);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "live"),
      );

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(page.messages.map((message) => message.info.id), const ["live"]);
      expect(page.awaitingHarnessSync, isTrue);
      expect(page.cannotContinueMessage, "This session can't be continued.");
      expect(
        (await history.repository.getSyncState(sessionId: "ses_a"))?.syncedAt,
        isNull,
        reason: "the store stays stale so a later open retries the backfill",
      );

      repository
        ..error = null
        ..transcript = [_messageWithParts(id: "m1")];
      final recovered = await history.service.getSessionMessages(sessionId: "ses_a");
      expect(recovered.messages.map((message) => message.info.id), contains("m1"));
      expect(recovered.cannotContinueMessage, isNull);
      expect(repository.fetchCount, 2);
    });

    test("a session with no stored rows serves an empty page with the message", () async {
      final repository = _FakeSessionRepository(transcript: const [], error: unrestorable);
      final history = createTestChatHistory(sessionRepository: repository);

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(page.messages, isEmpty);
      expect(page.awaitingHarnessSync, isTrue);
      expect(page.cannotContinueMessage, "This session can't be continued.");
    });
  });

  test("a read during a turn the harness cannot replay serves the stored rows and backfills after it", () async {
    final repository = _FakeSessionRepository(
      transcript: const [],
      error: const PluginSessionHistoryBusyException(operation: "session/load history replay", message: "turn running"),
    );
    final history = createTestChatHistory(sessionRepository: repository);
    await history.service.captureMessage(
      sessionId: "ses_a",
      message: _message(id: "live"),
    );

    final page = await history.service.getSessionMessages(sessionId: "ses_a");

    expect(page.messages.map((message) => message.info.id), const ["live"]);
    expect(page.awaitingHarnessSync, isTrue);
    expect(page.cannotContinueMessage, isNull);
    expect((await history.repository.getSyncState(sessionId: "ses_a"))?.syncedAt, isNull);

    repository
      ..error = null
      ..transcript = [_messageWithParts(id: "live")];
    final afterTurn = await history.service.getSessionMessages(sessionId: "ses_a");
    expect(afterTurn.messages.map((message) => message.info.id), const ["live"]);
    expect(afterTurn.awaitingHarnessSync, isFalse);
    expect(repository.fetchCount, 2);
  });

  group("a backend that replays a running turn under other ids", () {
    MessageWithParts replayed({required String id, required Message info, required String text}) => MessageWithParts(
      info: info,
      parts: [MessagePart.text(id: "$id-p1", sessionID: "ses_a", messageID: id, text: text)],
    );

    test("a mid-turn read keeps the live reply once and imports after the turn", () async {
      final repository =
          _FakeSessionRepository(
              transcript: [
                replayed(
                  id: "ses_a-h1-user",
                  info: _message(id: "ses_a-h1-user"),
                  text: "Say ALPHA",
                ),
                replayed(
                  id: "ses_a-h2-assistant",
                  info: _assistant(id: "ses_a-h2-assistant"),
                  text: "ALPH",
                ),
              ],
            )
            ..replaysDuringTurn = false
            ..status = const SessionStatus.busy(since: null);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "prm_n-user"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: const MessagePart.text(
          id: "prm_n-user-p1",
          sessionID: "ses_a",
          messageID: "prm_n-user",
          text: "Say ALPHA",
        ),
      );
      // The reply streams: its row is stored before its text finishes.
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _assistant(id: "live-reply"),
      );

      final midTurn = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(midTurn.messages.map((message) => message.info.id), const ["prm_n-user", "live-reply"]);
      expect(midTurn.awaitingHarnessSync, isTrue);
      expect(repository.fetchCount, 0, reason: "the replay would hold the reply under another id");

      await history.service.capturePart(
        sessionId: "ses_a",
        part: const MessagePart.text(id: "live-reply-p1", sessionID: "ses_a", messageID: "live-reply", text: "ALPHA"),
      );
      final stillRunning = await history.service.getSessionMessages(sessionId: "ses_a");
      expect(stillRunning.messages.map((message) => message.info.id), const ["prm_n-user", "live-reply"]);

      repository
        ..status = const SessionStatus.idle()
        ..transcript = [
          replayed(
            id: "ses_a-h1-user",
            info: _message(id: "ses_a-h1-user"),
            text: "Say ALPHA",
          ),
          replayed(
            id: "ses_a-h2-assistant",
            info: _assistant(id: "ses_a-h2-assistant"),
            text: "ALPHA",
          ),
        ];
      final refreshed = history.service.historyRefreshes.first;
      history.service.reimportAfterTurn(sessionId: "ses_a");

      expect((await refreshed).sessionId, "ses_a");
      expect(repository.fetchCount, 1);
      final afterTurn = await history.service.getSessionMessages(sessionId: "ses_a");
      expect(afterTurn.awaitingHarnessSync, isFalse);
      expect(afterTurn.messages.map((message) => message.info), [isA<MessageUser>(), isA<MessageAssistant>()]);
      expect(repository.fetchCount, 1);
    });

    test(
      "a read the plugin's turn end lets through, ahead of the turn's last captures, keeps the reply once",
      () async {
        final transcript = [
          replayed(
            id: "ses_a-h1-user",
            info: _message(id: "ses_a-h1-user"),
            text: "Say ALPHA",
          ),
          replayed(
            id: "ses_a-h2-assistant",
            info: _assistant(id: "ses_a-h2-assistant"),
            text: "ALPHA",
          ),
        ];
        final repository = _FakeSessionRepository(transcript: transcript)
          ..replaysDuringTurn = false
          ..status = const SessionStatus.busy(since: null);
        final history = createTestChatHistory(sessionRepository: repository);
        await history.service.captureMessage(
          sessionId: "ses_a",
          message: _message(id: "prm_n-user"),
        );
        await history.service.capturePart(
          sessionId: "ses_a",
          part: const MessagePart.text(
            id: "prm_n-user-p1",
            sessionID: "ses_a",
            messageID: "prm_n-user",
            text: "Say ALPHA",
          ),
        );
        await history.service.captureMessage(
          sessionId: "ses_a",
          message: _assistant(id: "live-reply"),
        );
        await history.service.getSessionMessages(sessionId: "ses_a");
        expect(repository.fetchCount, 0);

        // The plugin settles the turn and reports idle at once, while the
        // bridge's event pipeline still holds the reply's final text and the
        // idle event. A read in that gap imports; the pipeline catches up while
        // it fetches, so the text lands behind the import.
        final liveCaptures = <Future<void>>[];
        repository
          ..status = const SessionStatus.idle()
          ..onFetch = () {
            repository.onFetch = null;
            liveCaptures.add(
              history.service.capturePart(
                sessionId: "ses_a",
                part: const MessagePart.text(
                  id: "live-reply-p1",
                  sessionID: "ses_a",
                  messageID: "live-reply",
                  text: "ALPHA",
                ),
              ),
            );
            history.service.reimportAfterTurn(sessionId: "ses_a");
          };
        await history.service.getSessionMessages(sessionId: "ses_a");
        await Future.wait(liveCaptures);
        await history.service.drain();

        final afterTurn = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);
        expect(afterTurn.messages.map((message) => message.info), [isA<MessageUser>(), isA<MessageAssistant>()]);
        expect(afterTurn.messages.last.info.id, "ses_a-h2-assistant");
        expect(repository.fetchCount, 2, reason: "the turn's end re-reads after the import it overtook");
      },
    );

    test("an open during the turn re-reads in the background only after it", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");
      final synced = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      await history.service.observeBackendActivity(
        activity: [(sessionId: "ses_a", activityAt: synced.watermark + 5000)],
      );
      repository
        ..replaysDuringTurn = false
        ..status = const SessionStatus.busy(since: null);

      final served = await history.service.getSessionMessages(sessionId: "ses_a", backgroundRefresh: true);
      await history.service.drain();

      expect(served.awaitingHarnessSync, isTrue);
      expect(repository.fetchCount, 1, reason: "the background re-read waits for the turn");

      repository.status = const SessionStatus.idle();
      final refreshed = history.service.historyRefreshes.first;
      history.service.reimportAfterTurn(sessionId: "ses_a");
      expect((await refreshed).sessionId, "ses_a");
      expect(repository.fetchCount, 2);
    });

    test("a turn that starts during the import's fetch keeps one copy of its rows", () async {
      final firstTurn = [
        replayed(
          id: "ses_a-h1-user",
          info: _message(id: "ses_a-h1-user"),
          text: "Say ALPHA",
        ),
        replayed(
          id: "ses_a-h2-assistant",
          info: _assistant(id: "ses_a-h2-assistant"),
          text: "ALPHA",
        ),
      ];
      final prompt = replayed(
        id: "ses_a-h3-user",
        info: _message(id: "ses_a-h3-user"),
        text: "Say BETA",
      );
      final repository = _FakeSessionRepository(transcript: firstTurn)..replaysDuringTurn = false;
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");
      final synced = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      await history.service.observeBackendActivity(
        activity: [(sessionId: "ses_a", activityAt: synced.watermark + 5000)],
      );
      repository.status = const SessionStatus.busy(since: null);
      await history.service.getSessionMessages(sessionId: "ses_a");

      // The turn ends and the next prompt goes out while the re-read fetches,
      // so the snapshot holds it and its live rows queue behind the import.
      final liveCaptures = <Future<void>>[];
      repository
        ..status = const SessionStatus.idle()
        ..transcript = [...firstTurn, prompt]
        ..onFetch = () {
          repository.status = const SessionStatus.busy(since: null);
          liveCaptures.addAll([
            history.service.captureMessage(
              sessionId: "ses_a",
              message: _message(id: "prm_b-user"),
            ),
            history.service.capturePart(
              sessionId: "ses_a",
              part: const MessagePart.text(
                id: "prm_b-user-p1",
                sessionID: "ses_a",
                messageID: "prm_b-user",
                text: "Say BETA",
              ),
            ),
          ]);
        };
      history.service.reimportAfterTurn(sessionId: "ses_a");
      await history.service.drain();
      await Future.wait(liveCaptures);

      final midTurn = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);
      expect(midTurn.messages.map((message) => message.info.id), const [
        "ses_a-h1-user",
        "ses_a-h2-assistant",
        "prm_b-user",
      ]);

      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _assistant(id: "prm_b-user-assistant-a0"),
      );
      await history.service.capturePart(
        sessionId: "ses_a",
        part: const MessagePart.text(
          id: "prm_b-user-assistant-a0-p1",
          sessionID: "ses_a",
          messageID: "prm_b-user-assistant-a0",
          text: "BETA",
        ),
      );
      repository
        ..onFetch = null
        ..status = const SessionStatus.idle()
        ..transcript = [
          ...firstTurn,
          prompt,
          replayed(
            id: "ses_a-h4-assistant",
            info: _assistant(id: "ses_a-h4-assistant"),
            text: "BETA",
          ),
        ];
      final refreshed = history.service.historyRefreshes.first;
      history.service.reimportAfterTurn(sessionId: "ses_a");
      await refreshed;

      final afterTurn = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);
      expect(afterTurn.messages.map((message) => message.info.id), const [
        "ses_a-h1-user",
        "ses_a-h2-assistant",
        "ses_a-h3-user",
        "ses_a-h4-assistant",
      ]);
    });

    test("an ended turn re-reads nothing when no import waited for it", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])..replaysDuringTurn = false;
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");

      history.service.reimportAfterTurn(sessionId: "ses_a");
      await history.service.drain();

      expect(repository.fetchCount, 1);
    });
  });

  test("a backend that replays a running turn under live ids still imports during it", () async {
    final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
      ..status = const SessionStatus.busy(since: null);
    final history = createTestChatHistory(sessionRepository: repository);

    final page = await history.service.getSessionMessages(sessionId: "ses_a");

    expect(repository.fetchCount, 1);
    expect(page.awaitingHarnessSync, isFalse);
    expect(page.messages.map((message) => message.info.id), const ["m1"]);
  });

  group("store-only reads", () {
    test("a never-backfilled session serves its captured rows instead of fetching", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "live"),
      );

      final page = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);

      expect(page.messages.map((message) => message.info.id), const ["live"]);
      expect(page.awaitingHarnessSync, isTrue);
      expect(repository.fetchCount, 0, reason: "a store-only read must never reach the harness");
    });

    test("a stale store still answers, flagged, while a normal read would re-fetch", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")]);
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.getSessionMessages(sessionId: "ses_a");

      final synced = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);
      expect(synced.messages.map((message) => message.info.id), const ["m1"]);
      expect(synced.awaitingHarnessSync, isFalse, reason: "a current store owes the harness nothing");

      final state = await history.repository.getSyncState(sessionId: "ses_a") ?? fail("missing sync state");
      await history.service.observeBackendActivity(
        activity: [(sessionId: "ses_a", activityAt: state.watermark + 5000)],
      );
      repository.transcript = [_messageWithParts(id: "m1"), _messageWithParts(id: "m2")];

      final stale = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);

      expect(stale.messages.map((message) => message.info.id), const ["m1"]);
      expect(stale.awaitingHarnessSync, isTrue, reason: "the store is behind, and the caller must be told");
      expect(repository.fetchCount, 1, reason: "staleness must not trigger a backfill for a store-only read");
    });

    test("another reader's stalled, failing backfill neither delays nor fails it", () async {
      final fetchGate = Completer<void>();
      final repository = _FakeSessionRepository(transcript: const [], error: StateError("backend down"))
        ..fetchGate = fetchGate.future;
      final history = createTestChatHistory(sessionRepository: repository);
      await history.service.captureMessage(
        sessionId: "ses_a",
        message: _message(id: "live"),
      );

      // An ordinary read is mid-backfill and will fail once its fetch returns.
      final ordinary = history.service.getSessionMessages(sessionId: "ses_a");
      while (repository.fetchCount == 0) {
        await Future<void>.delayed(Duration.zero);
      }

      // Completes while that fetch is still outstanding, so it cannot be
      // waiting on the session queue the backfill holds.
      final page = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);
      expect(page.messages.map((message) => message.info.id), const ["live"]);
      expect(page.awaitingHarnessSync, isTrue);

      fetchGate.complete();
      await expectLater(ordinary, throwsStateError, reason: "the ordinary read still reports its own failure");
    });

    test("an unknown session reads as an empty transcript the harness still owes", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])..sessionKnown = false;
      final history = createTestChatHistory(sessionRepository: repository);

      final page = await history.service.getSessionMessages(sessionId: "ses_a", storedOnly: true);

      expect(page.messages, isEmpty);
      expect(page.awaitingHarnessSync, isTrue);
      expect(repository.fetchCount, 0);
    });
  });

  group("a replay naming a model the catalog doesn't offer", () {
    const stored = AgentModel(providerID: "anthropic", modelID: "sonnet", variant: "high");
    const offered = AgentModel(providerID: "anthropic", modelID: "opus", variant: null);
    const unknown = AgentModel(providerID: "anthropic", modelID: "gateway-renamed", variant: null);

    FakeSessionOptionsService catalogOffering() =>
        FakeSessionOptionsService()
          ..cacheOutcome = SessionOptionsAvailable(response: _catalogOffering(models: const [stored, offered]));

    test("keeps the session's stored model", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..storedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: stored)
        ..replayedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: unknown);
      final history = createTestChatHistory(sessionRepository: repository, sessionOptions: catalogOffering());

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(repository.promptDefaultsUpdates, [const SessionPromptDefaults(agent: "Agent", model: stored)]);
      expect(page.replayedPromptDefaults?.model, stored);
    });

    test("still takes an imported model the catalog offers", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..storedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: stored)
        ..replayedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: offered)
        ..conflatedModelIds = const {"opus", "opus[1m]"};
      final history = createTestChatHistory(sessionRepository: repository, sessionOptions: catalogOffering());

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(repository.promptDefaultsUpdates, [const SessionPromptDefaults(agent: "Agent", model: offered)]);
      expect(page.replayedPromptDefaults?.model, offered);
    });

    test("keeps an agent session's stored model even when the catalog offers the imported one", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..storedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: stored)
        ..replayedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: offered);
      final history = createTestChatHistory(
        sessionRepository: repository,
        sessionOptions: catalogOffering(),
        sesoriAgents: const FakeSesoriAgents(roles: {"ses_a": SesoriAgentRole.agent}),
      );

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(repository.promptDefaultsUpdates, [const SessionPromptDefaults(agent: "Agent", model: stored)]);
      expect(page.replayedPromptDefaults?.model, stored);
    });

    test("keeps an agent session's stored model when history names an agent but no model", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..storedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: stored)
        ..replayedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: null);
      final history = createTestChatHistory(
        sessionRepository: repository,
        sessionOptions: catalogOffering(),
        sesoriAgents: const FakeSesoriAgents(roles: {"ses_a": SesoriAgentRole.agent}),
      );

      await history.service.getSessionMessages(sessionId: "ses_a");

      expect(repository.promptDefaultsUpdates, [const SessionPromptDefaults(agent: "Agent", model: stored)]);
    });

    test("keeps a stored model history records alike with the one it names", () async {
      // Claude reports both `opus` and `opus[1m]` as `claude-opus-5-5`.
      const opus1m = AgentModel(providerID: "anthropic", modelID: "opus[1m]", variant: "high");
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..storedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: opus1m)
        ..replayedPromptDefaults = const SessionPromptDefaults(
          agent: "Agent",
          model: AgentModel(providerID: "anthropic", modelID: "opus", variant: "low"),
        )
        ..conflatedModelIds = const {"opus", "opus[1m]"};
      final options = FakeSessionOptionsService()
        ..cacheOutcome = SessionOptionsAvailable(response: _catalogOffering(models: const [stored, offered, opus1m]));
      final history = createTestChatHistory(sessionRepository: repository, sessionOptions: options);

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      // The id history can't tell apart stays; the effort it does record carries over.
      const kept = AgentModel(providerID: "anthropic", modelID: "opus[1m]", variant: "low");
      expect(repository.promptDefaultsUpdates, [const SessionPromptDefaults(agent: "Agent", model: kept)]);
      expect(page.replayedPromptDefaults?.model, kept);
    });

    test("takes the imported model when the session has none stored", () async {
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..replayedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: unknown);
      final history = createTestChatHistory(sessionRepository: repository, sessionOptions: catalogOffering());

      await history.service.getSessionMessages(sessionId: "ses_a");

      expect(repository.promptDefaultsUpdates, [const SessionPromptDefaults(agent: "Agent", model: unknown)]);
    });

    test("keeps the stored model when no catalog is cached to judge the imported one by", () async {
      // A session only Sesori prompts, such as an agent's, may never have had
      // its catalog loaded; a gateway-renamed model must not replace its own.
      final repository = _FakeSessionRepository(transcript: [_messageWithParts(id: "m1")])
        ..storedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: stored)
        ..replayedPromptDefaults = const SessionPromptDefaults(agent: "Agent", model: unknown);
      final history = createTestChatHistory(sessionRepository: repository);

      final page = await history.service.getSessionMessages(sessionId: "ses_a");

      expect(repository.promptDefaultsUpdates, [const SessionPromptDefaults(agent: "Agent", model: stored)]);
      expect(page.replayedPromptDefaults?.model, stored);
    });
  });
}

SessionOptionsResponse _catalogOffering({required List<AgentModel> models}) => SessionOptionsResponse(
  agents: const Agents(agents: []),
  providers: ProviderListResponse(
    items: [
      ProviderInfo(
        id: "anthropic",
        name: "Anthropic",
        models: {
          for (final model in models)
            model.modelID: ProviderModel(
              id: model.modelID,
              providerID: model.providerID,
              name: model.modelID,
              variants: const [],
              defaultVariant: null,
              family: null,
              fastMode: null,
              releaseDate: null,
            ),
        },
        defaultModelID: null,
      ),
    ],
    connectedOnly: true,
  ),
  commands: const CommandListResponse(items: []),
  lastUsedPromptDefaults: null,
  lastUsedAccountId: null,
);

Message _message({required String id}) => Message.user(
  invocation: null,
  handoff: null,
  promptId: null,
  id: id,
  sessionID: "ses_a",
  agent: null,
  time: const MessageTime(created: 1, completed: null),
);

Message _assistant({required String id}) => Message.assistant(
  id: id,
  sessionID: "ses_a",
  agent: null,
  modelID: null,
  providerID: null,
  sender: MessageSender.agent,
  time: null,
  notice: null,
);

MessagePart _part({required String id, required String messageId}) => MessagePart.text(
  id: id,
  sessionID: "ses_a",
  messageID: messageId,
  text: "text of $messageId",
);

MessageWithParts _messageWithParts({required String id}) => MessageWithParts(
  info: _message(id: id),
  parts: [_part(id: "$id-p1", messageId: id)],
);

class _FakeSessionRepository({required var List<MessageWithParts> transcript, var Object? error})
    implements SessionRepository {
  int fetchCount = 0;
  SessionPromptDefaults? replayedPromptDefaults;
  SessionPromptDefaults? storedPromptDefaults;
  Object? promptDefaultsUpdateError;
  bool storedFastMode = false;
  final List<SessionPromptDefaults> promptDefaultsUpdates = [];

  /// Runs while the fetch is in flight, so a test can interleave live events.
  void Function()? onFetch;
  Future<void>? fetchGate;

  /// Whether the bridge holds a binding row for the session at all.
  bool sessionKnown = true;

  /// The model ids whose turns the plugin's history records alike.
  Set<String> conflatedModelIds = const {};

  @override
  Future<bool> historyConflatesModels({
    required String pluginId,
    required String modelId,
    required String otherModelId,
  }) async => conflatedModelIds.containsAll([modelId, otherModelId]);

  @override
  Future<SessionMessagesSnapshot> getSessionMessages({required String sessionId}) async {
    fetchCount++;
    // The backend's transcript as the fetch starts; a held fetch stays stale.
    final snapshot = transcript;
    onFetch?.call();
    await fetchGate;
    await Future<void>.delayed(Duration.zero);
    final failure = error;
    if (failure != null) throw failure;
    return (messages: snapshot, promptDefaults: replayedPromptDefaults);
  }

  @override
  Future<SessionPromptDefaults?> updatePromptDefaults({
    required String sessionId,
    required String? agent,
    required AgentModel? agentModel,
  }) async {
    if (promptDefaultsUpdateError case final error?) {
      throw error;
    }
    promptDefaultsUpdates.add(SessionPromptDefaults(agent: agent, model: agentModel));
    return SessionPromptDefaults(agent: agent, model: agentModel, fastMode: storedFastMode);
  }

  /// Whether the plugin declares its history safe to import mid-turn.
  bool replaysDuringTurn = true;

  /// The session's live status, as its plugin reports it.
  SessionStatus status = const SessionStatus.idle();

  @override
  bool replaysHistoryDuringTurn({required String pluginId}) => replaysDuringTurn;

  @override
  Future<SessionStatus?> getSessionStatus({required String sessionId}) async => status;

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => Session(
    approvalOverride: null,
    id: sessionId,
    pluginId: "claude",
    projectID: "project-1",
    directory: "/tmp/project-1",
    parentID: null,
    title: null,
    branchName: null,
    time: null,
    promptDefaults: storedPromptDefaults,
    hasWorktree: false,
    unseen: false,
    lastUserActivityAt: null,
    autoContinuation: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => !sessionKnown
      ? null
      : StoredSession(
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
