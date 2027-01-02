import "dart:async";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/foundation/identity/prompt_id.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";
import "../../services/session_interaction_calculator_test.dart" show managementFixture;
import "staged_send_actions.dart";

const _sessionId = "session-1";
const _connected = ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
  health: HealthResponse(healthy: true, version: "2.0.0", filesystemAccessDegraded: false),
);
const _offline = ConnectionStatus.connectionLost(
  config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
);

void main() {
  late _Persister persister;
  late _Clock clock;

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(NotificationCategory.aiInteraction);
  });

  setUp(() {
    persister = _Persister();
    clock = _Clock();
  });

  /// Opens the chat in a fresh app start over what earlier ones stored. The
  /// earlier app is gone: its cubit gets no event any more.
  Future<_App> open({
    required bool online,
    List<MessageWithParts> messages = const [],
    List<QueuedSessionPrompt>? bridgeQueue = const [],
    int? olderCursor,
    Map<int, SessionMessagePage> olderPages = const {},
    bool blocked = false,
    bool awaitingHarnessSync = false,
  }) async {
    final app = _App(online: online, messages: messages, bridgeQueue: bridgeQueue)
      ..awaitingHarnessSync = awaitingHarnessSync
      ..olderCursor = olderCursor
      ..olderPages = olderPages;
    final drafts = composerDraftRepositoryOver(persister: persister, authSession: null);
    await drafts.load();
    if (blocked) app.harness.add(_harnessBlocked);
    app.open(drafts: drafts, clock: clock);
    addTearDown(app.close);
    await pumpEventQueue();
    return app;
  }

  /// Sends each of [texts] while offline, then closes the app. Returns their
  /// prompt ids.
  Future<List<String>> sendOfflineAndClose({required List<String> texts}) async {
    final app = await open(online: true);
    app.status.add(_offline);
    await pumpEventQueue();
    for (final text in texts) {
      await app.send(text: text);
    }
    await pumpEventQueue();
    expect(app.sent, isEmpty);
    return [for (final item in app.loaded.queuedMessages) item.promptId];
  }

  /// Closes the app while [text] is on its way. Returns its prompt id.
  Future<String> closeWhileSending({required String text}) async {
    final app = await open(online: true);
    app.answer = () => Completer<ApiResponse<void>>().future;
    unawaited(app.send(text: text));
    await pumpEventQueue();
    return app.sent.single.promptId;
  }

  test("messages that never left the app show as waiting, then go out once, in order", () async {
    final promptIds = await sendOfflineAndClose(texts: ["one", "two"]);

    final app = await open(online: false);
    expect(app.waitingTexts, ["one", "two"]);

    app.goOnline();
    await pumpEventQueue();
    expect([for (final sent in app.sent) sent.text], ["one", "two"]);
    expect([for (final sent in app.sent) sent.promptId], promptIds);
    await app.showSent();

    final reopened = await open(online: true, messages: app.messages);
    expect(reopened.sent, isEmpty);
    expect(reopened.waitingTexts, isEmpty);
    expect(persister.strings, isEmpty);
  });

  test("a command keeps its name, and a message its own picks", () async {
    final app = await open(online: true);
    app.status.add(_offline);
    await pumpEventQueue();
    await app.cubit.sendMessage(
      text: "main",
      command: testCommandInfo(name: "review"),
      inputMode: ComposerInputMode.typed,
      attachments: const [],
    );
    final before = app.loaded.queuedMessages.single;
    await pumpEventQueue();

    final after = (await open(online: false)).waiting.single;
    expect(after.displayText, "/review main");
    expect(after.commandSource, before.commandSource);
    expect((after.agent, after.agentModel, after.fastMode), (before.agent, before.agentModel, before.fastMode));
  });

  group("a message on its way when the app closed", () {
    test("is dropped when the bridge queue has it", () async {
      final promptId = await closeWhileSending(text: "hello");
      final app = await open(online: true, bridgeQueue: [_queued(promptId: promptId)]);

      expect(app.loaded.localSend, const LocalSendPhase.idle());
      expect(app.waitingTexts, isEmpty);
      expect(app.sent, isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("is dropped when the chat has it", () async {
      final promptId = await closeWhileSending(text: "hello");
      final app = await open(online: true, messages: [_delivered(promptId: promptId)]);

      expect(app.loaded.localSend, const LocalSendPhase.idle());
      expect(app.sent, isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("shows Couldn't send when neither has it, and Retry sends the same prompt id", () async {
      final promptId = await closeWhileSending(text: "hello");
      final app = await open(online: true);

      expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));
      expect(app.failure?.provesNotRun, isTrue);
      expect(app.sent, isEmpty);

      app.cubit.retryShownFailedSend();
      await pumpEventQueue();
      expect(app.sent.single.promptId, promptId);
      await app.showSent();
      expect(persister.strings, isEmpty);
    });

    group("and the chat has more than the newest page since", () {
      /// The newest page: replies written after the message was sent.
      List<MessageWithParts> newest() => [_reply(at: clock.now.add(const Duration(hours: 1)))];

      SessionMessagePage page({required List<MessageWithParts> messages, required int? older}) =>
          (messages: messages, olderMessagesCursor: older, userMessagesBefore: null, promptBefore: null);

      test("is dropped when an older page has it", () async {
        final promptId = await closeWhileSending(text: "hello");
        final app = await open(
          online: true,
          messages: newest(),
          olderCursor: 90,
          olderPages: {
            90: page(messages: [_reply(at: clock.now.add(const Duration(minutes: 5)))], older: 40),
            40: page(messages: [_delivered(promptId: promptId)], older: 10),
          },
        );

        expect(app.failure, isNull);
        expect(app.waitingTexts, isEmpty);
        expect(app.sent, isEmpty);
        expect(persister.strings, isEmpty);
      });

      test("shows Couldn't send once the pages reach back before it was sent", () async {
        await closeWhileSending(text: "hello");
        final app = await open(
          online: true,
          messages: newest(),
          olderCursor: 90,
          olderPages: {
            90: page(messages: [_reply(at: clock.now.subtract(const Duration(hours: 1)))], older: 40),
          },
        );

        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));
      });

      test("stays waiting when an older page can't be loaded, also through Stop", () async {
        await closeWhileSending(text: "hello");
        final app = await open(online: true, messages: newest(), olderCursor: 90);
        await app.send(text: "next");
        expect(app.failure, isNull);
        expect(app.waitingTexts, ["hello", "next"]);

        await app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
        await pumpEventQueue();
        expect(app.waitingTexts, ["hello"]);
        expect(app.cubit.composerDraft.text, "next");
        expect(app.sent, isEmpty);
      });
    });

    test("shows as waiting while the computer is offline", () async {
      await closeWhileSending(text: "hello");
      final app = await open(online: false);
      expect(app.waitingTexts, ["hello"]);

      app.goOnline();
      await pumpEventQueue();
      expect(app.sent, isEmpty);
      expect(app.failure, isA<NotFoundPromptSend>());
    });

    test("stays waiting while the bridge queue could not be read", () async {
      await closeWhileSending(text: "hello");
      final app = await open(online: true, bridgeQueue: null);

      expect(app.waitingTexts, ["hello"]);
      expect(app.failure, isNull);
      expect(app.sent, isEmpty);
    });

    test("holds back the ones after it until it is removed", () async {
      final app = await open(online: true);
      app.answer = () => Completer<ApiResponse<void>>().future;
      unawaited(app.send(text: "one"));
      await pumpEventQueue();
      await app.send(text: "two");
      await pumpEventQueue();

      final reopened = await open(online: true);
      expect(reopened.failure, isA<NotFoundPromptSend>());
      expect(reopened.waitingTexts, ["two"]);
      expect(reopened.sent, isEmpty);

      reopened.cubit.removeShownFailedSend();
      await pumpEventQueue();
      expect(reopened.sent.single.text, "two");
      await reopened.showSent();
      expect(persister.strings, isEmpty);
    });
  });

  test("a failed message is asked about again, never sent by itself", () async {
    final app = await open(online: true);
    app.answer = () async => ApiResponse.error(ApiError.generic());
    await app.send(text: "hello");
    await pumpEventQueue();
    expect(app.loaded.localSend, isA<LocalSendFailed>());

    final reopened = await open(online: true);
    expect(reopened.failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));
    expect(reopened.sent, isEmpty);
  });

  test("messages older than a day are asked about one after the other", () async {
    await sendOfflineAndClose(texts: ["one", "two"]);
    clock.now = clock.now.add(const Duration(days: 1, minutes: 1));

    final app = await open(online: true);
    expect(app.sent, isEmpty);
    expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));
    expect(app.waitingTexts, ["two"]);

    app.cubit.retryShownFailedSend();
    await pumpEventQueue();
    expect([for (final sent in app.sent) sent.text], ["one"]);
    expect(app.failure, isA<NotFoundPromptSend>());
    expect(app.waitingTexts, isEmpty);
  });

  test("30 days after its first send a message offers no Retry", () async {
    await closeWhileSending(text: "hello");
    clock.now = clock.now.add(const Duration(days: 29, hours: 23));
    expect((await open(online: true)).failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));

    clock.now = clock.now.add(const Duration(hours: 1));
    expect(
      (await open(online: true)).failure,
      const PromptSendFailure.notFound(canRetry: false, accepted: false),
    );
  });

  test("a message that had attachments never goes out without them", () async {
    final app = await open(online: true);
    app.answer = () => Completer<ApiResponse<void>>().future;
    unawaited(app.send(text: "one"));
    await pumpEventQueue();
    await app.send(
      text: "look",
      attachments: [
        ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null),
      ],
    );
    await pumpEventQueue();

    final reopened = await open(online: true, bridgeQueue: [_queued(promptId: app.sent.single.promptId)]);
    expect(reopened.sent, isEmpty);
    expect(reopened.failure, const PromptSendFailure.notFound(canRetry: false, accepted: false));

    final offline = (await open(online: false)).waiting.last;
    expect(offline.missingAttachmentCount, 1);
  });

  test("a waiting message taken back into the composer is forgotten", () async {
    await sendOfflineAndClose(texts: ["hello"]);
    final app = await open(online: false);
    app.cubit.cancelShownMessage(index: 0);
    await pumpEventQueue();

    expect(persister.strings, isEmpty);
    expect((await open(online: true)).sent, isEmpty);
  });

  test("Stop forgets a failed message and the ones waiting behind it", () async {
    await sendOfflineAndClose(texts: ["one", "two"]);
    clock.now = clock.now.add(const Duration(days: 2));
    final app = await open(online: true);
    expect(app.failure, isA<NotFoundPromptSend>());
    expect(app.waitingTexts, ["two"]);

    await app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
    await pumpEventQueue();
    expect(app.sent, isEmpty);
    // The words are the composer's unsent text now.
    expect(persister.strings.keys, ["composer_drafts_v1"]);
  });

  for (final text in ["look", ""]) {
    test("Stop keeps a message whose files are gone, ${text.isEmpty ? "without" : "with"} text", () async {
      final before = await open(online: true);
      before.answer = () async => ApiResponse.error(ApiError.generic());
      await before.send(
        text: text,
        attachments: [
          ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null),
        ],
      );
      await pumpEventQueue();

      final app = await open(online: true);
      await app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
      await pumpEventQueue();
      expect(app.failure, const PromptSendFailure.notFound(canRetry: false, accepted: false));
      expect(app.cubit.composerDraft.text, isEmpty);

      app.cubit.removeShownFailedSend();
      await pumpEventQueue();
      expect(persister.strings, isEmpty);
    });
  }

  test("a send accepted after the chat was left is not asked about again", () async {
    final app = await open(online: true);
    final response = Completer<ApiResponse<void>>();
    app.answer = () => response.future;
    unawaited(app.send(text: "hello"));
    await pumpEventQueue();
    await app.cubit.close();
    response.complete(ApiResponse.success(null));
    await pumpEventQueue();

    final reopened = await open(online: true, messages: [_delivered(promptId: app.sent.single.promptId)]);
    expect(reopened.unsentPromptIds, isEmpty);
    expect(persister.strings, isEmpty);
  });

  group("a chat left mid-send and reopened at once", () {
    late _App left;
    late List<Completer<ApiResponse<void>>> answers;

    setUp(() async {
      answers = [];
      left = await open(online: true);
      left.answer = () {
        answers.add(Completer());
        return answers.last.future;
      };
      unawaited(left.send(text: "one"));
      await pumpEventQueue();
      await left.send(text: "two");
      await left.cubit.close();
    });

    /// Reopens the chat in the same run of the app.
    Future<_App> reopen() async {
      final app = _App(online: true, messages: const [], bridgeQueue: const []);
      app.open(drafts: left.drafts, clock: clock);
      addTearDown(app.close);
      await pumpEventQueue();
      expect(app.failure, isNull);
      expect(app.waitingTexts, ["one", "two"]);
      return app;
    }

    test("shows both as waiting and sends neither again once they are accepted", () async {
      final app = await reopen();
      app.messages = [
        for (final submission in app.waiting) _delivered(promptId: submission.promptId),
      ];
      answers.first.complete(ApiResponse.success(null));
      await pumpEventQueue();
      expect(app.failure, isNull);
      answers.last.complete(ApiResponse.success(null));
      await pumpEventQueue();

      expect([for (final sent in left.sent) sent.text], ["one", "two"]);
      expect(app.sent, isEmpty);
      expect(app.failure, isNull);
      expect(app.waitingTexts, isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("says Couldn't send only after the send was refused and looked up", () async {
      final app = await reopen();
      answers.first.complete(ApiResponse.error(ApiError.generic()));
      await pumpEventQueue();

      expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));
      expect(app.waitingTexts, ["two"]);
      expect(app.sent, isEmpty);
    });

    test("a send that failed while the chat was closed is there with Retry and Remove", () async {
      final promptId = left.sent.first.promptId;
      answers.first.complete(ApiResponse.error(ApiError.generic()));
      await pumpEventQueue();

      final app = _App(online: true, messages: const [], bridgeQueue: const []);
      app.open(drafts: left.drafts, clock: clock);
      addTearDown(app.close);
      await pumpEventQueue();
      expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));
      expect(app.sent, isEmpty);
      expect([for (final sent in left.sent) sent.text], ["one"]);

      app.cubit.retryShownFailedSend();
      await pumpEventQueue();
      expect(app.sent.first.promptId, promptId);
    });

    for (final (name, act) in [
      ("Remove", (_App app) async => app.cubit.cancelShownMessage(index: 1)),
      ("Stop", (_App app) => app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop)),
    ]) {
      test("$name also keeps the closed screen from sending the message behind it", () async {
        final app = await reopen();
        await act(app);
        answers.first.complete(ApiResponse.success(null));
        await pumpEventQueue();

        expect([for (final sent in left.sent) sent.text], ["one"]);
        expect(app.sent, isEmpty);
      });
    }

    test("a load that began before the send ended can't call it unsent", () async {
      final app = _App(online: true, messages: const [], bridgeQueue: const []);
      final firstLoad = app.loadGate = Completer<void>();
      app.open(drafts: left.drafts, clock: clock);
      addTearDown(app.close);
      await pumpEventQueue();
      answers.first.complete(ApiResponse.error(ApiError.generic()));
      await pumpEventQueue();

      final secondLoad = app.loadGate = Completer<void>();
      firstLoad.complete();
      await pumpEventQueue();
      expect(app.failure, isNull);
      expect(app.waitingTexts, ["one", "two"]);

      secondLoad.complete();
      await pumpEventQueue();
      expect(app.failure, isA<NotFoundPromptSend>());
    });
  });

  group("the device is told before the request leaves", () {
    test("so a slow write holds the request back", () async {
      final app = await open(online: true);
      final gate = persister.gate = Completer<void>();
      unawaited(app.send(text: "hello"));
      await pumpEventQueue();
      expect(app.sent, isEmpty);

      gate.complete();
      await pumpEventQueue();
      expect(app.sent.single.text, "hello");
    });

    for (final (name, stopEndsFirst) in [("before", true), ("after", false)]) {
      test("and a stop that ends $name the write keeps it from leaving", () async {
        final app = await open(online: true);
        final write = persister.gate = Completer<void>();
        unawaited(app.send(text: "hello"));
        await pumpEventQueue();
        final stop = app.stopGate = Completer<void>();
        final stopped = app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);

        for (final gate in stopEndsFirst ? [stop, write] : [write, stop]) {
          gate.complete();
          await pumpEventQueue();
        }
        await stopped;
        expect(app.sent, isEmpty);
        expect(app.waitingTexts, isEmpty);
        expect(app.loaded.localSend, const LocalSendPhase.idle());
        expect(app.cubit.composerDraft.text, "hello");
        expect(persister.strings.keys, ["composer_drafts_v1"]);
      });
    }

    test("and when that write fails it still sends, but never comes back as waiting", () async {
      await sendOfflineAndClose(texts: ["hello"]);
      final app = await open(online: false);
      app.answer = () => Completer<ApiResponse<void>>().future;
      persister.failingWrites = 1;
      app.goOnline();
      await pumpEventQueue();
      expect(app.sent.single.text, "hello");

      final reopened = await open(online: true);
      expect(reopened.sent, isEmpty);
      expect(reopened.waitingTexts, isEmpty);
    });
  });

  // A harness that loses its sign-in is shut down, and the messages it took
  // and has not shown go with it. A bridge of v2.0.0 or later hands them back
  // as rows of its queue; an older one drops them.
  group("a message the harness took before it was blocked", () {
    const dispatched = QueuedPromptDispatchState.dispatched;
    const notSent = QueuedPromptDispatchState.notSent;

    /// Sends [text], which the bridge accepts. Returns its prompt id.
    Future<String> accept(_App app, {String text = "hello", List<ComposerAttachment> attachments = const []}) async {
      await app.send(text: text, attachments: attachments);
      await pumpEventQueue();
      return app.sent.last.promptId;
    }

    /// Fails when any state [app] showed had a message twice, or when one ever
    /// reached the message box. As in the list, a message the chat shows hides
    /// the rows of its sends, which leave one emission later.
    void expectOnePlace(_App app, {String box = ""}) {
      for (final state in app.shown.whereType<SessionDetailLoaded>()) {
        final delivered = {
          for (final message in state.messages)
            if (message.info case MessageUser(:final promptId?) when message.hasRenderableUserContent) promptId,
        };
        final rows = [
          for (final prompt in state.bridgeQueuedPrompts) prompt.id,
          for (final submission in state.queuedMessages) submission.promptId,
          for (final (:submission, since: _) in state.awaitingBridgeSubmissions) submission.promptId,
          ...switch (state.localSend) {
            LocalSendFailed(:final submission) || LocalSendSending(:final submission) => [submission.promptId],
            LocalSendIdle() => const <String>[],
          },
        ]..removeWhere(delivered.contains);
        expect(rows.toSet(), hasLength(rows.length), reason: "$rows");
        expect(state.composerRestorations, 0);
      }
      expect(app.cubit.composerDraft.text, box);
    }

    for (final order in [
      ["listed", "block", "handed back"],
      ["listed", "handed back", "block"],
      ["block", "listed", "handed back"],
      ["block", "handed back"],
    ]) {
      test("is only the row the bridge hands back: ${order.join(", ")}", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        for (final step in order) {
          await switch (step) {
            "listed" => app.bridgeLists([_queued(promptId: promptId, dispatchState: dispatched)]),
            "handed back" => app.bridgeLists([_queued(promptId: promptId, dispatchState: notSent)]),
            _ => app.blockHarness(),
          };
        }
        expect(app.loaded.bridgeQueuedPrompts.single.dispatchState, notSent);
        expect(app.waitingTexts, isEmpty);
        expect(persister.strings, isEmpty);

        await app.unblockHarness();
        expect(app.loaded.bridgeQueuedPrompts.single.id, promptId);
        expect(app.sent, hasLength(1));
        expectOnePlace(app);
      });
    }

    for (final order in [
      ["listed", "block", "dropped"],
      ["block", "listed", "dropped"],
      ["listed", "block"],
      ["block"],
    ]) {
      test("is this app's own row when the bridge drops it: ${order.join(", ")}", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        for (final step in order) {
          await switch (step) {
            "listed" => app.bridgeLists([_queued(promptId: promptId, dispatchState: dispatched)]),
            "dropped" => app.bridgeLists(const []),
            _ => app.blockHarness(),
          };
        }
        expect(app.waiting.single.promptId, promptId);
        app.bridgeQueue = const [];

        await app.unblockHarness();
        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));
        expect(app.sent, hasLength(1));

        // The bridge answers the first id without running it again.
        app.cubit.retryShownFailedSend();
        await pumpEventQueue();
        expect([for (final sent in app.sent) sent.text], ["hello", "hello"]);
        expect(app.sent.last.promptId, resentPromptId(promptId: promptId));
        await app.showSent(onlyLast: true);
        expect(persister.strings, isEmpty);
        expectOnePlace(app);
      });
    }

    test("is still there after the chat was closed, on the same computer, and goes out once", () async {
      final before = await open(online: true);
      final promptId = await accept(before);
      await before.blockHarness();
      await before.cubit.close();

      final blocked = await open(online: true, blocked: true);
      expect(blocked.unsentPromptIds, [promptId]);
      expect(blocked.sent, isEmpty);

      final app = await open(online: true);
      expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));
      app.cubit.retryShownFailedSend();
      await pumpEventQueue();
      expect(app.sent.single.promptId, resentPromptId(promptId: promptId));

      final after = await open(online: true, messages: [_delivered(promptId: app.sent.single.promptId)]);
      expect(after.unsentPromptIds, isEmpty);
      expect(persister.strings, isEmpty);
    });

    test("tells the screen which rows it can't act on, also while history is unavailable", () async {
      final before = await open(online: true);
      final promptId = await accept(before);
      await before.blockHarness();
      await before.send(text: "never sent");
      expect(before.loaded.lockedPromptIds, {promptId});

      final app = await open(online: true, blocked: true, awaitingHarnessSync: true);
      expect(app.cubit.state, isA<SessionDetailHarnessUnavailable>());
      expect(app.cubit.state.lockedPromptIds, {promptId});
    });

    test("is dropped after a restart when the bridge lists it or the chat shows it", () async {
      final before = await open(online: true);
      final promptId = await accept(before);
      await before.blockHarness();
      final stored = {...persister.strings};

      final listed = await open(
        online: true,
        bridgeQueue: [_queued(promptId: promptId, dispatchState: notSent)],
      );
      expect(listed.unsentPromptIds, isEmpty);
      expect(persister.strings, isEmpty);

      persister.strings.addAll(stored);
      final delivered = await open(online: true, messages: [_delivered(promptId: promptId)]);
      expect(delivered.unsentPromptIds, isEmpty);
      expect(persister.strings, isEmpty);
      expectOnePlace(listed);
      expectOnePlace(delivered);
    });

    test("a Retry whose answer never came keeps the new id", () async {
      final before = await open(online: true);
      final promptId = await accept(before);
      await before.blockHarness();
      await before.unblockHarness();
      before.answer = () => Completer<ApiResponse<void>>().future;
      before.cubit.retryShownFailedSend();
      await pumpEventQueue();

      final app = await open(online: true);
      expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: false));
      app.cubit.retryShownFailedSend();
      await pumpEventQueue();
      expect(app.sent.single.promptId, resentPromptId(promptId: promptId));
    });

    test("holds back what was sent after it, in order", () async {
      final app = await open(online: true);
      await accept(app, text: "one");
      final answer = Completer<ApiResponse<void>>();
      app.answer = () => answer.future;
      unawaited(app.send(text: "two"));
      await pumpEventQueue();
      await app.send(text: "three");
      await app.blockHarness();
      answer.complete(ApiResponse.success(null));
      await pumpEventQueue();
      expect(app.waitingTexts, ["one", "two", "three"]);

      await app.unblockHarness();
      expect(app.failure, isA<NotFoundPromptSend>());
      expect(app.waitingTexts, ["two", "three"]);
      expect([for (final sent in app.sent) sent.text], ["one", "two"]);
      expect((await open(online: true)).waitingTexts, ["two", "three"]);
      expectOnePlace(app);
    });

    test("keeps its picture while the app runs, and says it is gone after a restart", () async {
      final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
      final app = await open(online: true);
      final promptId = await accept(app, text: "look", attachments: [image]);
      await app.bridgeLists([_queued(promptId: promptId, dispatchState: dispatched, attachmentCount: 1)]);
      await app.blockHarness();
      expect(app.waiting.single.attachments, [image]);
      expect(app.waiting.single.missingAttachmentCount, 0);

      final reopened = await open(online: true);
      expect(reopened.failure, const PromptSendFailure.notFound(canRetry: false, accepted: true));
      expect(reopened.sent, isEmpty);
    });

    test("one listed with a picture this device never had says so, also after a restart", () async {
      final app = await open(online: true);
      const promptId = "prm_elsewhere";
      await app.bridgeLists([_queued(promptId: promptId, dispatchState: dispatched, attachmentCount: 1)]);
      await app.blockHarness();
      expect(app.waiting.single.missingAttachmentCount, 1);

      final reopened = await open(online: true);
      expect(reopened.failure, const PromptSendFailure.notFound(canRetry: false, accepted: true));
    });

    test("one the chat shows is not taken back when the bridge still lists it", () async {
      final app = await open(online: true, messages: [_delivered(promptId: "prm_shown")]);
      await app.bridgeLists([_queued(promptId: "prm_shown", dispatchState: dispatched)]);
      await app.blockHarness();
      expect(app.waiting, isEmpty);
    });

    test("one another device sent keeps its command, and its words as dictated", () async {
      final app = await open(online: true);
      await app.bridgeLists([
        _queued(promptId: "prm_command", dispatchState: dispatched).copyWith(command: "review", text: "main"),
        _queued(promptId: "prm_dictated", dispatchState: dispatched).copyWith(text: wrapDictatedText(text: "fix it")),
      ]);
      await app.blockHarness();
      expect([for (final row in app.waiting) row.displayText], ["/review main", wrapDictatedText(text: "fix it")]);
      expect(app.waiting.last.text, "fix it");
    });

    test("one the bridge moved between sessions stays the bridge's", () async {
      final app = await open(online: true);
      const handoff = MessageHandoff.unknown();
      await app.bridgeLists([_queued(promptId: "prm_handoff", dispatchState: dispatched, handoff: handoff)]);
      await app.blockHarness();
      expect(app.loaded.bridgeQueuedPrompts.single.id, "prm_handoff");
      expect(app.waiting, isEmpty);
    });

    group("keeps its words until the chat shows them or the bridge lists it:", () {
      test("accepted only after the harness was blocked and back", () async {
        final app = await open(online: true);
        final answer = Completer<ApiResponse<void>>();
        app.answer = () => answer.future;
        unawaited(app.send(text: "hello"));
        await pumpEventQueue();
        await app.blockHarness();
        await app.unblockHarness();
        answer.complete(ApiResponse.success(null));
        await pumpEventQueue();
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));

        final reopened = await open(online: true);
        expect(reopened.unsentTexts, ["hello"]);
        expect(reopened.sent, isEmpty);
        expectOnePlace(app);
      });

      test("accepted, then the app closes before the bridge listed it", () async {
        final promptId = await accept(await open(online: true));
        final app = await open(online: true);
        expect(app.unsentPromptIds, [promptId]);
        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));

        final shown = await open(online: true, messages: [_delivered(promptId: promptId)]);
        expect(shown.unsentPromptIds, isEmpty);
        expect(persister.strings, isEmpty);
      });

      test("a load whose queue read failed says nothing about it", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        app.bridgeQueue = null;
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.loaded.awaitingBridgeSubmissions.single.submission.promptId, promptId);
        expect(persister.strings, isNotEmpty);
      });

      test("the chat has its id without words, on the newest or an older page", () async {
        final before = await open(online: true);
        final promptId = await accept(before);
        await before.blockHarness();
        final stored = {...persister.strings};
        final empty = _delivered(promptId: promptId).copyWith(parts: const []);

        for (final reopen in [
          () => open(online: true, messages: [empty]),
          () => open(
            online: true,
            messages: [_reply(at: clock.now.add(const Duration(hours: 1)))],
            olderCursor: 90,
            olderPages: {
              90: (messages: [empty], olderMessagesCursor: null, userMessagesBefore: null, promptBefore: null),
            },
          ),
        ]) {
          final app = await reopen();
          expect(app.unsentTexts, ["hello"]);
          expect(app.failure, isNull, reason: "the harness has it, so it offers no Retry");
          expect(persister.strings, isNotEmpty);

          await app.cubit.reload();
          await pumpEventQueue();
          expect(app.unsentTexts, ["hello"]);
          expect(app.failure, isNull);
          await app.send(text: "next");
          expect([for (final sent in app.sent) sent.text], ["next"], reason: "it holds back nothing");
          await app.showSent();

          app.messages = [...app.messages, _delivered(promptId: promptId)];
          await app.cubit.reload();
          await pumpEventQueue();
          expect(app.unsentPromptIds, isEmpty);
          expect(persister.strings, isEmpty);
          persister.strings.addAll(stored);
        }
      });

      test("the chat has it without words after another device sent it again", () async {
        final before = await open(online: true);
        final promptId = await accept(before);
        await before.blockHarness();
        await before.unblockHarness();
        expect(before.failure, isA<NotFoundPromptSend>());

        final resent = _delivered(promptId: resentPromptId(promptId: promptId));
        final app = await open(online: true, messages: [resent.copyWith(parts: const [])]);
        expect(app.unsentTexts, ["hello"]);
        expect(app.failure, isNull);

        app.messages = [resent];
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.unsentTexts, isEmpty);
        expect(persister.strings, isEmpty);
      });

      for (final live in [true, false]) {
        test("its picture arrives before its words, ${live ? "live" : "in a load"}", () async {
          final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
          final app = await open(online: true);
          final promptId = await accept(app, attachments: [image]);
          final whole = _delivered(promptId: promptId);
          final picture = MessagePart.file(
            id: "part-0",
            sessionID: _sessionId,
            messageID: whole.info.id,
            attachment: const MessageAttachment.remoteUrl(
              mime: "image/png",
              filename: null,
              url: "https://example.com/a.png",
            ),
          );
          Future<void> show(List<MessagePart> parts) async {
            app.messages = [whole.copyWith(parts: parts)];
            if (live) {
              app.events.add(SesoriMessageUpdated(info: whole.info));
              for (final part in parts) {
                app.events.add(SesoriMessagePartUpdated(part: part));
              }
            } else {
              await app.cubit.reload();
            }
            await pumpEventQueue();
          }

          await show([picture]);
          expect(app.loaded.messages.single.hasRenderableUserContent, isTrue);
          expect(persister.strings, isNotEmpty);

          await show([picture, ...whole.parts]);
          expect(app.unsentPromptIds, isEmpty);
          expect(persister.strings, isEmpty);
        });
      }

      test("a picture-only one goes once its picture shows", () async {
        final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
        final app = await open(online: true);
        final promptId = await accept(app, text: "", attachments: [image]);
        final message = _delivered(promptId: promptId);
        app.messages = [
          message.copyWith(
            parts: [
              MessagePart.file(
                id: "part-0",
                sessionID: _sessionId,
                messageID: message.info.id,
                attachment: const MessageAttachment.remoteUrl(
                  mime: "image/png",
                  filename: null,
                  url: "https://example.com/a.png",
                ),
              ),
            ],
          ),
        ];
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.unsentPromptIds, isEmpty);
        expect(persister.strings, isEmpty);
      });

      test("one accepted after signing out stays forgotten", () async {
        final app = await open(online: true);
        final answer = Completer<ApiResponse<void>>();
        app.answer = () => answer.future;
        unawaited(app.send(text: "hello"));
        await pumpEventQueue();
        await app.drafts.removeQueued(sessionId: _sessionId, promptIds: {app.sent.single.promptId});
        answer.complete(ApiResponse.success(null));
        await pumpEventQueue();
        expect(persister.strings, isEmpty);
      });

      test("a picture-only one whose picture is gone goes with any sign of its id", () async {
        final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
        final before = await open(online: true);
        final promptId = await accept(before, text: "", attachments: [image]);
        final empty = _delivered(promptId: promptId).copyWith(parts: const []);
        before.messages = [empty];
        await before.cubit.reload();
        await pumpEventQueue();
        expect(before.loaded.awaitingBridgeSubmissions.single.submission.attachments, [image]);

        final app = await open(online: true, messages: [empty]);
        expect(app.unsentPromptIds, isEmpty);
        expect(persister.strings, isEmpty);
      });
    });

    for (final place in ["a live event", "the newest page", "an older page"]) {
      test("held for the user, goes by itself once it turns up in $place", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));

        switch (place) {
          case "a live event":
            await app.showSent();
          case "the newest page":
            app.messages = [_delivered(promptId: promptId)];
            await app.cubit.reload();
          case "an older page":
            app
              ..messages = [_reply(at: clock.now.add(const Duration(hours: 1)))]
              ..olderCursor = 90
              ..olderPages = {
                90: (
                  messages: [_delivered(promptId: promptId)],
                  olderMessagesCursor: null,
                  userMessagesBefore: null,
                  promptBefore: null,
                ),
              };
            await app.cubit.reload();
        }
        await pumpEventQueue();
        expect(app.failure, isNull);
        expect(app.unsentPromptIds, isEmpty);
        expect(persister.strings, isEmpty);
        expect(app.sent, hasLength(1));
        expectOnePlace(app);
      });
    }

    test("held for the user, stops offering Retry once its empty message arrives live", () async {
      final app = await open(online: true);
      final promptId = await accept(app);
      await app.cubit.reload();
      await pumpEventQueue();
      expect(app.failure, isA<NotFoundPromptSend>());
      await app.send(text: "next");
      await pumpEventQueue();
      expect(app.sent, hasLength(1));

      final whole = _delivered(promptId: promptId);
      app.events.add(SesoriMessageUpdated(info: whole.info));
      await pumpEventQueue();
      expect(app.failure, isNull);
      app.cubit.retryFailedSend(promptId: promptId);
      await pumpEventQueue();
      expect([for (final sent in app.sent) sent.text], ["hello", "next"], reason: "the next one goes, once");
      expect(app.unsentTexts, contains("hello"));
      expect(persister.strings.toString(), contains("hello"));

      app.events.add(SesoriMessagePartUpdated(part: whole.parts.single));
      await pumpEventQueue();
      expect(app.unsentTexts, ["next"]);
      await app.showSent();
      expect(persister.strings, isEmpty);
      expectOnePlace(app);
    });

    for (final (name, lose) in <(String, Future<void> Function(_App))>[
      (
        "a block",
        (app) async {
          await app.blockHarness();
          await app.unblockHarness();
        },
      ),
      ("a load", (app) => app.cubit.reload()),
    ]) {
      test("found lost after $name, goes ahead of a later one that was refused", () async {
        final app = await open(online: true);
        await accept(app, text: "one");
        const refused = PromptSendFailure.rejected(reason: null);
        app.answer = () async => ApiResponse.error(ApiError.notAuthenticated());
        await app.send(text: "two");
        await pumpEventQueue();
        expect(app.failure, refused);

        await lose(app);
        await pumpEventQueue();
        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));
        expect(app.waitingTexts, ["two"]);

        app.answer = () async => ApiResponse.success(null);
        app.cubit.retryShownFailedSend();
        await pumpEventQueue();
        expect([for (final sent in app.sent) sent.text], ["one", "two", "one"]);
        expect(app.failure, refused, reason: "at the head again");

        app.cubit.retryShownFailedSend();
        await pumpEventQueue();
        expect([for (final sent in app.sent) sent.text], ["one", "two", "one", "two"]);
        expectOnePlace(app);
      });
    }

    test("a Stop while a refused message waits behind it keeps the refused one in the list, unsent", () async {
      final app = await open(online: true);
      await accept(app, text: "one");
      app.answer = () async => ApiResponse.error(ApiError.notAuthenticated());
      await app.send(text: "two");
      await pumpEventQueue();
      await app.blockHarness();
      await app.unblockHarness();
      expect(app.failure, isA<NotFoundPromptSend>());
      expect(app.waitingTexts, ["two"]);

      app.answer = () async => ApiResponse.success(null);
      await app.cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);
      await pumpEventQueue();
      expect(app.unsentTexts, contains("two"));
      expect(app.cubit.composerDraft.text, isNot(contains("two")));
      expect(persister.strings["queued_messages_v1"], contains("two"));
      expect([for (final sent in app.sent) sent.text], ["one", "two"], reason: "nothing went out by itself");
    });

    for (final (name, press) in [
      ("Retry", (_App app, String promptId) => app.cubit.retryFailedSend(promptId: promptId)),
      ("Remove", (_App app, String promptId) => app.cubit.removeFailedSend(promptId: promptId)),
    ]) {
      test("$name pressed on a row whose message just arrived leaves the next one alone", () async {
        final app = await open(online: true);
        final promptIds = [await accept(app, text: "one"), await accept(app, text: "two")];
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.cubit.failedPromptId, promptIds.first);

        final arrived = _delivered(promptId: promptIds.first);
        app.events
          ..add(SesoriMessageUpdated(info: arrived.info))
          ..add(SesoriMessagePartUpdated(part: arrived.parts.single));
        await pumpEventQueue();
        expect(app.cubit.failedPromptId, promptIds.last);

        press(app, promptIds.first);
        await pumpEventQueue();
        expect([for (final sent in app.sent) sent.text], ["one", "two"]);
        expect(app.cubit.failedPromptId, promptIds.last);
        expect(persister.strings["queued_messages_v1"], contains("two"));
      });
    }

    group("goes when another device sent it again,", () {
      /// Holds the lost message, with one waiting behind it.
      Future<(_App, String)> lost() async {
        final app = await open(online: true);
        final promptId = await accept(app);
        await app.blockHarness();
        await app.unblockHarness();
        expect(app.failure, isA<NotFoundPromptSend>());
        await app.send(text: "next");
        await pumpEventQueue();
        expect(app.waitingTexts, ["next"]);
        return (app, promptId);
      }

      for (final times in [1, 2]) {
        test("$times time(s), and the bridge lists that", () async {
          final (app, promptId) = await lost();
          var resent = promptId;
          for (var i = 0; i < times; i++) {
            resent = resentPromptId(promptId: resent);
          }
          await app.bridgeLists([_queued(promptId: resent)]);
          expect(app.unsentTexts, ["next"], reason: "accepted, not shown yet");
          expect([for (final sent in app.sent) sent.text], ["hello", "next"]);
        });

        test("$times time(s), and the chat shows that after a restart", () async {
          final (_, promptId) = await lost();
          var resent = promptId;
          for (var i = 0; i < times; i++) {
            resent = resentPromptId(promptId: resent);
          }
          final app = await open(online: true, messages: [_delivered(promptId: resent)]);
          expect(app.failure, isNull);
          expect(app.waitingTexts, isEmpty);
          expect([for (final sent in app.sent) sent.text], ["next"]);
        });
      }
    });

    group("is neither lost nor moved into the message box when", () {
      test("the chat is closed while the bridge's queue is still being read", () async {
        final before = await open(online: true);
        final promptId = await accept(before);
        await before.blockHarness();
        before.loadGate = Completer<void>();
        await before.unblockHarness();
        await before.cubit.close();

        final app = await open(online: true);
        expect(app.unsentPromptIds, [promptId]);
        expect(app.cubit.composerDraft.text, isEmpty);
      });

      test("the harness is back before a read that then fails", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        await app.blockHarness();
        app.bridgeQueue = null;
        await app.unblockHarness();
        expect(app.failure, isNull);
        expect(app.waiting.single.promptId, promptId);
        expect(app.sent, hasLength(1));

        app.bridgeQueue = [_queued(promptId: promptId, dispatchState: notSent)];
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.unsentPromptIds, isEmpty);
        expectOnePlace(app);
      });

      test("Cancel is pressed before a load can tell, with another accepted one behind it", () async {
        final app = await open(online: true);
        final promptIds = [await accept(app, text: "one"), await accept(app, text: "two")];
        await app.blockHarness();
        app.bridgeQueue = null;
        await app.unblockHarness();
        expect(app.loaded.interaction.canInteract, isTrue);
        expect(app.loaded.lockedPromptIds, promptIds);
        app.cubit
          ..cancelShownMessage(index: 1)
          ..cancelShownMessage(index: 0);
        await pumpEventQueue();
        expect(app.unsentPromptIds, promptIds);
        expect(persister.strings["queued_messages_v1"], allOf(contains("one"), contains("two")));

        app.bridgeQueue = const [];
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));
        expect(app.loaded.lockedPromptIds, {promptIds.last}, reason: "until the first is settled");

        app.cubit.removeShownFailedSend();
        await pumpEventQueue();
        expect(app.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));
        expect(app.unsentPromptIds, [promptIds.last]);
        expect(app.loaded.lockedPromptIds, isEmpty);
      });

      test("Cancel is pressed before a load that then finds it", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        await app.blockHarness();
        app.bridgeQueue = null;
        await app.unblockHarness();
        app.cubit.cancelShownMessage(index: 0);
        await pumpEventQueue();
        expect(app.unsentPromptIds, [promptId]);

        app
          ..bridgeQueue = const []
          ..messages = [_delivered(promptId: promptId)];
        await app.cubit.reload();
        await pumpEventQueue();
        expect(app.unsentPromptIds, isEmpty);
        expect(app.loaded.lockedPromptIds, isEmpty);
        expect(persister.strings, isEmpty);
      });

      test("an empty answer read before the block lands after the bridge listed it", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        await app.bridgeLists([_queued(promptId: promptId, dispatchState: dispatched)]);
        await app.blockHarness();
        app.bridgeQueue = const [];
        final late = app.loadGate = Completer<void>();
        await app.unblockHarness();
        await app.blockHarness();
        await app.bridgeLists([_queued(promptId: promptId, dispatchState: notSent)]);
        app.bridgeQueue = const [];
        late.complete();
        await pumpEventQueue();

        expect(app.loaded.bridgeQueuedPrompts.single.id, promptId);
        expect(app.unsentPromptIds, isEmpty);
        expectOnePlace(app);
      });

      test("an empty answer read before it was accepted lands while the next one is typed", () async {
        final app = await open(online: true);
        await accept(app, text: "one");
        await app.blockHarness();
        final late = app.loadGate = Completer<void>();
        await app.unblockHarness();
        await app.blockHarness();
        app.cubit.saveComposerDraft(draft: ComposerDraft.typed(text: "next"));
        late.complete();
        await pumpEventQueue();

        expect(app.unsentTexts, ["one"]);
        expectOnePlace(app, box: "next");
      });
    });

    for (final listedMeanwhile in [false, true]) {
      test("a queue read before the block does not bring back a row the bridge then drops, "
          "${listedMeanwhile ? "also one listed meanwhile" : "not listed yet"}", () async {
        final app = await open(online: true);
        final promptId = await accept(app);
        app.bridgeQueue = [_queued(promptId: promptId, dispatchState: dispatched)];
        final late = app.loadGate = Completer<void>();
        app.status.add(_offline);
        await pumpEventQueue();
        app.goOnline();
        await pumpEventQueue();
        if (listedMeanwhile) {
          await app.bridgeLists([_queued(promptId: promptId, dispatchState: dispatched)]);
        }
        await app.blockHarness();
        late.complete();
        await pumpEventQueue();
        expect(app.waiting.single.promptId, promptId);
        expect(app.failure, isNull, reason: "that answer can't tell what the block dropped");
        expect(app.loaded.bridgeQueuedPrompts, isEmpty);
        await app.bridgeLists(const []);
        expect(app.waiting.single.promptId, promptId);
        expectOnePlace(app);
      });
    }
  });

  group("Edit on an unsent message", () {
    /// Everything [app] shows of the composer and the rows.
    void expectMoved({required _App app, required String box}) {
      expect(app.cubit.composerDraft.text, box);
      expect(app.unsentTexts, isEmpty);
      expect(app.loaded.bridgeQueuedPrompts, isEmpty);
      expect(app.refusals, isEmpty);
    }

    Future<_App> openWithQueued({required List<String> texts}) async {
      final app = await open(online: true);
      app.status.add(_offline);
      await pumpEventQueue();
      for (final text in texts) {
        await app.send(text: text);
      }
      await pumpEventQueue();
      return app;
    }

    /// With a message on its way, so the next ones wait behind it.
    Future<_App> openBehindSend() async {
      final app = await open(online: true);
      app.answer = () => Completer<ApiResponse<void>>().future;
      unawaited(app.send(text: "first"));
      await pumpEventQueue();
      return app;
    }

    void type({required _App app, required String text}) =>
        app.cubit.saveComposerDraft(draft: ComposerDraft.typed(text: text));

    test("puts it in front of half-typed text, with the caret between them", () async {
      final app = await openWithQueued(texts: ["hello"]);
      type(app: app, text: "half ty");
      await app.cubit.editUnsentMessage(promptId: app.unsentPromptIds.single);

      expectMoved(app: app, box: "hello\n\nhalf ty");
      expect(app.cubit.restoredSelection, (base: 5, extent: 5));
      expect(app.loaded.composerRestorations, 1);
      await pumpEventQueue();
      final reopened = await open(online: true);
      expect(reopened.cubit.composerDraft.text, "hello\n\nhalf ty");
      expect(reopened.sent, isEmpty);
    });

    test("never leaves the device without a word, whenever the app is killed", () async {
      final app = await openWithQueued(texts: ["hello"]);
      type(app: app, text: "typed");
      await pumpEventQueue();
      persister.history.clear();
      final states = app.shown.length;
      await app.cubit.editUnsentMessage(promptId: app.unsentPromptIds.single);
      await pumpEventQueue();

      expect(persister.history, isNotEmpty);
      for (final stored in persister.history) {
        expect(stored["composer_drafts_v1"], allOf(contains("hello"), contains("typed")));
      }
      expect(persister.history.first, contains("queued_messages_v1"), reason: "the row goes only after the draft");
      expect(persister.history.last, isNot(contains("queued_messages_v1")));
      for (final state in app.shown.skip(states)) {
        final gone = switch (state) {
          SessionDetailLoaded(:final queuedMessages) => queuedMessages.isEmpty,
          _ => false,
        };
        expect(gone, (state as SessionDetailLoaded).composerRestorations == 1);
      }

      // Killed right after the draft was stored: shown twice, lost nowhere.
      persister.strings
        ..clear()
        ..addAll(persister.history.first);
      final reopened = await open(online: false);
      expect(reopened.cubit.composerDraft.text, "hello\n\ntyped");
      expect(reopened.waitingTexts, ["hello"]);
    });

    test("keeps what is typed while it is on its way", () async {
      final app = await open(online: true);
      await app.bridgeLists([_queued(promptId: "p")]);
      final answer = Completer<ApiResponse<void>>();
      app.cancelAnswer = () => answer.future;
      final edit = app.cubit.editUnsentMessage(promptId: "p");
      await pumpEventQueue();
      type(app: app, text: "typed meanwhile");
      await pumpEventQueue();
      expect(app.loaded.removingBridgePromptIds, {"p"});
      expect(app.cubit.composerDraft.text, "typed meanwhile");
      expect(persister.strings["composer_drafts_v1"], contains(r"hello\n\ntyped meanwhile"));

      answer.complete(ApiResponse.success(null));
      await edit;
      expectMoved(app: app, box: "hello\n\ntyped meanwhile");
      expect(app.loaded.removingBridgePromptIds, isEmpty);
    });

    for (final (name, error) in [
      ("fails", ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null)),
      ("gets no answer", ApiError.dartHttpClient(TimeoutException("no answer"))),
    ]) {
      test("changes nothing when the removal at the computer $name", () async {
        final app = await open(online: true);
        await app.bridgeLists([_queued(promptId: "p")]);
        type(app: app, text: "typed");
        app.cancelAnswer = () async => ApiResponse.error(error);
        final load = app.loadGate = Completer<void>();
        await app.cubit.editUnsentMessage(promptId: "p");
        await pumpEventQueue();
        expect(app.loaded.removingBridgePromptIds, {"p"}, reason: "until the computer says whether it has it");
        await app.cubit.cancelBridgeQueuedPrompt(promptId: "p");
        expect(app.notices.whereType<SessionDetailQueueCancellationFailed>(), isEmpty, reason: "it asked nothing");
        app.loadGate = null;
        load.complete();
        await pumpEventQueue();

        expect(app.refusals, [TakeBackRefusal.failed]);
        expect(app.cubit.composerDraft.text, "typed");
        expect(app.loaded.bridgeQueuedPrompts.single.id, "p");
        expect(app.loaded.removingBridgePromptIds, isEmpty);
        expect(app.unsentTexts, isEmpty, reason: "one row");
        expect(persister.strings["composer_drafts_v1"], isNot(contains("hello")));

        // It works the next time.
        app.cancelAnswer = () async => ApiResponse.success(null);
        await app.cubit.editUnsentMessage(promptId: "p");
        expect(app.cubit.composerDraft.text, "hello\n\ntyped");
        expect(app.loaded.bridgeQueuedPrompts, isEmpty);
        expect(app.unsentTexts, isEmpty);
      });
    }

    test("keeps the message when the computer removed it but its answer was lost", () async {
      final app = await open(online: true);
      await app.bridgeLists([_queued(promptId: "p")]);
      app.cancelAnswer = () async => ApiResponse.error(ApiError.dartHttpClient(TimeoutException("no answer")));
      await app.cubit.editUnsentMessage(promptId: "p");
      await app.bridgeLists(const []);

      expect(app.unsentTexts, ["hello"]);
      final reopened = await open(online: true);
      expect(reopened.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));
      await reopened.cubit.editUnsentMessage(promptId: "p");
      expectMoved(app: reopened, box: "hello");
    });

    test("sends it once after two lost answers and a removal that arrived", () async {
      final app = await open(online: true);
      await app.bridgeLists([_queued(promptId: "p")]);
      app.cancelAnswer = () async => ApiResponse.error(ApiError.dartHttpClient(TimeoutException("no answer")));
      final load = app.loadGate = Completer<void>();
      await app.cubit.editUnsentMessage(promptId: "p");
      await app.cubit.editUnsentMessage(promptId: "p");
      await pumpEventQueue();
      expect(app.refusals, [TakeBackRefusal.failed, TakeBackRefusal.failed]);
      app.loadGate = null;
      await app.bridgeLists(const []);
      load.complete();
      await pumpEventQueue();
      expect(app.unsentTexts, ["hello"]);

      final reopened = await open(online: true);
      expect(reopened.unsentTexts, ["hello"]);
      reopened.cubit.retryFailedSend(promptId: "p");
      await pumpEventQueue();
      expect(reopened.sent, hasLength(1));
      expect(reopened.unsentTexts, ["hello"], reason: "on its way, once");
    });

    for (final late in ["event", "read"]) {
      for (final restarts in [false, true]) {
        test(
          "keeps it when a late $late still lists it${restarts ? " and the app restarts" : ""} "
          "before the computer removes it",
          () async {
            final app = await open(online: true);
            final queued = [_queued(promptId: "p")];
            await app.bridgeLists(queued);
            app.cancelAnswer = () async => ApiResponse.error(ApiError.dartHttpClient(TimeoutException("no answer")));
            final load = app.loadGate = late == "event" ? Completer<void>() : null;
            await app.cubit.editUnsentMessage(promptId: "p");
            await pumpEventQueue();
            if (load != null) await app.bridgeLists(queued);
            expect(app.loaded.bridgeQueuedPrompts.single.id, "p");
            expect(app.loaded.removingBridgePromptIds, isEmpty);
            expect(app.unsentTexts, isEmpty, reason: "one row");

            final after = restarts ? await open(online: true, bridgeQueue: queued) : app;
            expect(after.unsentTexts, isEmpty, reason: "one row");
            await after.bridgeLists(const []);
            app.loadGate = null;
            load?.complete();
            await pumpEventQueue();
            await after.cubit.reload();
            await pumpEventQueue();
            expect(after.unsentTexts, ["hello"]);
            expect((await open(online: true)).unsentTexts, ["hello"]);
          },
        );
      }
    }

    test("drops its copy once the chat shows the message, and sends later ones meanwhile", () async {
      final app = await open(online: true);
      final queued = [_queued(promptId: "p")];
      await app.bridgeLists(queued);
      app.cancelAnswer = () async => ApiResponse.error(ApiError.dartHttpClient(TimeoutException("no answer")));
      await app.cubit.editUnsentMessage(promptId: "p");
      await pumpEventQueue();
      final reopened = await open(online: true, bridgeQueue: queued);
      await reopened.send(text: "later");
      expect([for (final sent in reopened.sent) sent.text], ["later"]);

      reopened.sent.insert(0, (promptId: "p", text: "hello"));
      reopened.bridgeQueue = const [];
      await reopened.showSent();
      expect(reopened.unsentTexts, isEmpty);
      expect(persister.strings["queued_messages_v1"] ?? "", isNot(contains("hello")));
    });

    test("does not take a list read before the lost answer for the computer's answer", () async {
      final app = await open(online: true);
      final queued = [_queued(promptId: "p")];
      await app.bridgeLists(queued);
      final load = app.loadGate = Completer<void>();
      app.status
        ..add(_offline)
        ..add(_connected);
      await pumpEventQueue();
      app.cancelAnswer = () async => ApiResponse.error(ApiError.dartHttpClient(TimeoutException("no answer")));
      await app.cubit.editUnsentMessage(promptId: "p");
      app.bridgeQueue = const [];
      app.loadGate = null;
      load.complete();
      await pumpEventQueue();
      expect(app.loaded.bridgeQueuedPrompts, isEmpty);
      expect(app.unsentTexts, ["hello"]);
    });

    for (final (name, queue) in [
      ("removed it", <QueuedSessionPrompt>[]),
      ("still has it", [_queued(promptId: "p")]),
    ]) {
      test("survives a restart when its copy could not be saved after a lost answer and the computer $name", () async {
        final app = await open(online: true);
        await app.bridgeLists([_queued(promptId: "p")]);
        type(app: app, text: "typed");
        await pumpEventQueue();
        app.cancelAnswer = () async {
          persister.failingWrites = 1;
          return ApiResponse.error(ApiError.dartHttpClient(TimeoutException("no answer")));
        };
        final load = app.loadGate = Completer<void>();
        await app.cubit.editUnsentMessage(promptId: "p");
        expect(persister.failingWrites, 0);
        expect(app.cubit.composerDraft.text, "typed");
        type(app: app, text: "typed more");
        await pumpEventQueue();
        expect(persister.strings["composer_drafts_v1"], contains(r"hello\n\ntyped more"));

        app.bridgeQueue = queue;
        app.loadGate = null;
        load.complete();
        await pumpEventQueue();
        expect(app.loaded.removingBridgePromptIds, isEmpty);
        expect(app.cubit.composerDraft.text, "typed more");
        expect(persister.strings["composer_drafts_v1"], contains("hello"));
      });
    }

    test("keeps its row when what was attached meanwhile leaves no room", () async {
      final app = await open(online: true);
      await app.bridgeLists([_queued(promptId: "p")]);
      app.cancelAnswer = () async {
        app.cubit.trackComposerAttachments(
          attachments: [
            ComposerFileAttachment(
              bytes: Uint8List(maxComposerPromptAttachmentBytes + 1),
              filename: "a",
              source: ComposerAttachmentSource.picker,
            ),
          ],
        );
        app.bridgeQueue = const [];
        return ApiResponse.success(null);
      };
      await app.cubit.editUnsentMessage(promptId: "p");
      await pumpEventQueue();
      expect(app.refusals, [TakeBackRefusal.attachmentsOverBudget]);
      expect(app.cubit.composerDraft.text, isEmpty);
      expect(app.loaded.bridgeQueuedPrompts, isEmpty);
      expect(app.unsentTexts, ["hello"]);
      expect((await open(online: true)).unsentTexts, ["hello"]);
    });

    test("moves nothing when it was sent meanwhile", () async {
      final app = await open(online: true);
      await app.bridgeLists([_queued(promptId: "p")]);
      type(app: app, text: "typed");
      app.cancelAnswer = () async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null));
      await app.cubit.editUnsentMessage(promptId: "p");
      await pumpEventQueue();
      expect(app.refusals, [TakeBackRefusal.alreadySent]);
      expect(app.cubit.composerDraft.text, "typed");
      expect(persister.strings["composer_drafts_v1"], isNot(contains("hello")));

      await app.bridgeLists([_queued(promptId: "p", dispatchState: QueuedPromptDispatchState.dispatched)]);
      await app.cubit.editUnsentMessage(promptId: "p");
      expect(app.refusals, [TakeBackRefusal.alreadySent, TakeBackRefusal.alreadySent]);
    });

    test("leaves a waiting message that starts to send while the draft is stored", () async {
      final app = await openWithQueued(texts: ["hello"]);
      app.answer = () => Completer<ApiResponse<void>>().future;
      persister.gate = Completer();
      final edit = app.cubit.editUnsentMessage(promptId: app.unsentPromptIds.single);
      app.status.add(_connected);
      await pumpEventQueue();
      persister.gate?.complete();
      persister.gate = null;
      await edit;
      await pumpEventQueue();

      expect(app.sent.single.text, "hello");
      expect(app.refusals, [TakeBackRefusal.alreadySent]);
      expect(app.cubit.composerDraft.text, isEmpty);
      expect(persister.strings, isNot(contains("composer_drafts_v1")));
    });

    test("keeps the row and the box when the device can't store the draft", () async {
      final app = await openWithQueued(texts: ["hello"]);
      persister.failingWrites = 1;
      await app.cubit.editUnsentMessage(promptId: app.unsentPromptIds.single);
      await pumpEventQueue();
      expect(app.refusals, [TakeBackRefusal.failed]);
      expect(app.waitingTexts, ["hello"]);
      expect(app.cubit.composerDraft.text, isEmpty);
    });

    test("takes the tapped one of two rows with the same text", () async {
      final app = await openWithQueued(texts: ["same", "same"]);
      final [first, second] = app.unsentPromptIds;
      final edit = app.cubit.editUnsentMessage(promptId: second);
      // A double tap moves it once.
      await app.cubit.editUnsentMessage(promptId: second);
      await edit;
      await app.cubit.editUnsentMessage(promptId: second);

      expect(app.unsentPromptIds, [first]);
      expect(app.cubit.composerDraft.text, "same");
      expect(app.refusals, isEmpty);
    });

    test("counts the files of the box and of waiting messages while the chat is open", () async {
      final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
      final app = await openBehindSend();
      await app.send(text: "kept", attachments: [image]);
      expect(app.drafts.unsentFileCount, 1);
      app.cubit.trackComposerAttachments(attachments: [image, image]);
      expect(app.drafts.unsentFileCount, 3);

      await app.cubit.close();
      expect(app.drafts.unsentFileCount, 0);
    });

    test("keeps the count right as a message moves from the box to the computer or back", () async {
      final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
      final app = await openBehindSend();
      await app.send(text: "kept", attachments: [image]);
      await app.cubit.editUnsentMessage(promptId: app.waiting.single.promptId);
      expect(app.drafts.unsentFileCount, 1, reason: "back for the box");
      app.cubit.acknowledgeRestoredAttachments();
      expect(app.drafts.unsentFileCount, 0, reason: "the box reports what it staged");
      app.cubit.trackComposerAttachments(attachments: [image]);
      expect(app.drafts.unsentFileCount, 1);

      await app.send(text: "again", attachments: [image]);
      app.cubit.trackComposerAttachments(attachments: const []);
      expect(app.drafts.unsentFileCount, 1);
      app.cubit.cancelQueuedMessage(promptId: app.waiting.single.promptId);
      expect(app.drafts.unsentFileCount, 0);
    });

    test("leaves out the files the bridge already holds", () async {
      final image = ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([1]), filename: null);
      const hostFile = ComposerHostFileAttachment(path: "/on/bridge/a.pdf", filename: "a.pdf");
      final app = await openBehindSend();
      // A waiting message whose only file the bridge already holds adds nothing.
      await app.send(text: "kept", attachments: [hostFile]);
      expect(app.drafts.unsentFileCount, 0);
      // Nor one in the composer; the image beside it still counts.
      app.cubit.trackComposerAttachments(attachments: [image, hostFile]);
      expect(app.drafts.unsentFileCount, 1);
    });

    test("brings its images behind the box's, and says how many are gone until the box is cleared", () async {
      ComposerImageAttachment image(int byte) =>
          ComposerImageAttachment(mime: "image/png", bytes: Uint8List.fromList([byte]), filename: null);
      final [mine, theirs] = [image(1), image(2)];
      final before = await openBehindSend();
      await before.send(text: "kept", attachments: [theirs]);
      before.cubit.trackComposerAttachments(attachments: [mine]);
      await before.cubit.editUnsentMessage(promptId: before.waiting.single.promptId);
      expect(before.cubit.restoredAttachments, [mine, theirs]);
      expect(before.loaded.composerLeftOutCount, 0);
      before.cubit.clearComposerDraft();
      await before.send(text: "look", attachments: [image(1)]);
      await pumpEventQueue();

      final app = await open(online: true, bridgeQueue: [_queued(promptId: before.sent.single.promptId)]);
      expect(app.failure, const PromptSendFailure.notFound(canRetry: false, accepted: false));
      await app.cubit.editUnsentMessage(promptId: app.cubit.failedPromptId);
      expect(app.loaded.composerLeftOutCount, 1);
      expect(app.cubit.composerDraft.text, "look");
      type(app: app, text: "loo");
      expect(app.loaded.composerLeftOutCount, 1);
      type(app: app, text: "");
      expect(app.loaded.composerLeftOutCount, 0);
    });

    test("counts the images of a message from another device as gone", () async {
      final app = await open(online: true);
      await app.bridgeLists([_queued(promptId: "p", attachmentCount: 2)]);
      await app.cubit.editUnsentMessage(promptId: "p");
      expect(app.loaded.composerLeftOutCount, 2);
      app.cubit.clearComposerDraft();
      expect(app.loaded.composerLeftOutCount, 0);
    });

    test("answers a tap it can't follow, and changes nothing", () async {
      final app = await open(online: true);
      await app.bridgeLists([_queued(promptId: "p")]);
      app.cubit.trackComposerAttachments(
        attachments: [
          ComposerFileAttachment(
            bytes: Uint8List(maxComposerPromptAttachmentBytes + 1),
            filename: "a",
            source: ComposerAttachmentSource.picker,
          ),
        ],
      );
      await app.cubit.editUnsentMessage(promptId: "p");
      expect(app.refusals.last, TakeBackRefusal.attachmentsOverBudget);
      app.cubit.trackComposerAttachments(attachments: const []);

      await app.cubit.editUnsentMessage(promptId: "unknown");
      expect(app.refusals.last, TakeBackRefusal.alreadySent);

      expect(app.refusals, hasLength(2));
      expect(app.cubit.composerDraft.text, isEmpty);

      final blocked = await openBehindSend();
      await blocked.send(text: "waiting");
      await blocked.blockHarness();
      await blocked.cubit.editUnsentMessage(promptId: blocked.waiting.single.promptId);
      await pumpEventQueue();
      expect(blocked.refusals, [TakeBackRefusal.failed]);
      expect(blocked.waitingTexts, ["waiting"]);

      await sendOfflineAndClose(texts: ["later"]);
      final offline = await open(online: false);
      await offline.cubit.editUnsentMessage(promptId: offline.waiting.last.promptId);
      expect(offline.refusals, [TakeBackRefusal.failed], reason: "no composer before the chat loads");
    });

    test("never takes a handoff's words", () async {
      final app = await open(online: true);
      await app.bridgeLists([
        _queued(
          promptId: "p",
          handoff: const MessageHandoff.sent(targetSessionId: "other", targetTitle: null),
        ),
      ]);
      await app.cubit.editUnsentMessage(promptId: "p");
      expect(app.cubit.composerDraft.text, isEmpty);
    });

    test("an edited lost message is a new one, and the original still shows when it turns up", () async {
      await sendOfflineAndClose(texts: ["unused"]);
      persister.strings.clear();
      final app = await open(online: true);
      await app.send(text: "hello");
      await pumpEventQueue();
      final original = app.sent.single.promptId;
      final reopened = await open(online: true);
      expect(reopened.failure, const PromptSendFailure.notFound(canRetry: true, accepted: true));
      await reopened.cubit.editUnsentMessage(promptId: original);
      expectMoved(app: reopened, box: "hello");

      await reopened.send(text: "hello again");
      await pumpEventQueue();
      expect(reopened.sent.single.promptId, isNot(original));
      reopened.sent.add((promptId: original, text: "hello"));
      await reopened.showSent();
      expect(reopened.loaded.messages, hasLength(2));
    });
  });

  group("a message whose connection dropped while it waited for the answer", () {
    test("stays queued without Cancel or Edit until it is sent again", () async {
      final app = await open(online: true);
      final answer = Completer<ApiResponse<void>>();
      app.answer = () => answer.future;
      unawaited(app.send(text: "hello"));
      await pumpEventQueue();
      app.status.add(_offline);
      answer.complete(ApiResponse.error(ApiError.dartHttpClient(TimeoutException("lost"))));
      await pumpEventQueue();
      await app.send(text: "never sent");

      final [lost, unsent] = [for (final item in app.waiting) item.promptId];
      expect(app.loaded.lockedPromptIds, {lost});
      app.cubit.cancelQueuedMessage(promptId: lost);
      await app.cubit.editUnsentMessage(promptId: lost);
      expect(app.waitingTexts, ["hello", "never sent"]);
      expect(app.cubit.composerDraft.text, isEmpty);
      app.cubit.cancelQueuedMessage(promptId: unsent);
      expect(app.waitingTexts, ["hello"]);

      final restarted = await open(online: false);
      expect(restarted.cubit.state.lockedPromptIds, {lost}, reason: "still so after a restart");

      app.answer = () async => ApiResponse.success(null);
      app.status.add(_connected);
      await pumpEventQueue();
      expect([for (final sent in app.sent) sent.promptId], [lost, lost]);
      expect(app.loaded.lockedPromptIds, isEmpty);
    });
  });

  test("two devices that resend the same lost message use the same new id", () {
    const promptId = "prm_00000000000000000000000000000fff";
    expect(resentPromptId(promptId: promptId), "prm_00000000000000000000000000001000");
    expect(
      resentPromptId(promptId: "prm_ffffffffffffffffffffffffffffffff"),
      "prm_00000000000000000000000000000000",
    );
  });
}

/// One run of the app with the chat open.
class _App({
  required bool online,
  required var List<MessageWithParts> messages,
  required var List<QueuedSessionPrompt>? bridgeQueue,
}) {
  final MockSessionRepository _repository = MockSessionRepository();
  final BehaviorSubject<ConnectionStatus> status = BehaviorSubject.seeded(online ? _connected : _offline);
  final StreamController<SesoriSessionEvent> events = StreamController.broadcast();
  final BehaviorSubject<PluginManagementLoadResult> harness = BehaviorSubject.seeded(_harnessReady);
  final List<SessionDetailState> shown = [];
  final List<({String promptId, String text})> sent = [];
  Future<ApiResponse<void>> Function() answer = () async => ApiResponse.success(null);

  /// What the bridge answers when asked to drop a prompt from its queue.
  Future<ApiResponse<void>> Function() cancelAnswer = () async => ApiResponse.success(null);
  final List<SessionDetailNotice> notices = [];

  /// Why Edit left messages where they were, in order.
  List<TakeBackRefusal> get refusals => [
    for (final notice in notices)
      if (notice case SessionDetailTakeBackRefused(:final refusal)) refusal,
  ];
  bool isOnline = online;

  /// The start of the newest page, and the pages before it by the cursor they
  /// are asked for with. One that is missing can't be loaded.
  int? olderCursor;
  Map<int, SessionMessagePage> olderPages = const {};

  /// Whether the bridge's stored history is behind the harness.
  bool awaitingHarnessSync = false;

  /// Holds each stop that starts while it is set.
  Completer<void>? stopGate;

  /// Holds each load that starts while it is set.
  Completer<void>? loadGate;
  late final SessionDetailCubit cubit;
  late final ComposerDraftRepository drafts;

  void goOnline() {
    isOnline = true;
    status.add(_connected);
  }

  SessionDetailLoaded get loaded => switch (cubit.state) {
    final SessionDetailLoaded loaded => loaded,
    final other => fail("expected a loaded chat, got $other"),
  };

  List<QueuedSessionSubmission> get waiting => switch (cubit.state) {
    SessionDetailLoaded(:final queuedMessages) ||
    SessionDetailLoading(:final queuedMessages) ||
    SessionDetailFailed(:final queuedMessages) ||
    SessionDetailHarnessUnavailable(:final queuedMessages) => queuedMessages,
  };

  List<String> get waitingTexts => [for (final submission in waiting) submission.text];

  /// The app's own copies, whether accepted, waiting or held for the user.
  List<QueuedSessionSubmission> get _unsent => [
    for (final (:submission, since: _) in loaded.awaitingBridgeSubmissions) submission,
    if (loaded.localSend case LocalSendFailed(:final submission)) submission,
    ...waiting,
  ];
  List<String> get unsentPromptIds => [for (final submission in _unsent) submission.promptId];
  List<String> get unsentTexts => [for (final submission in _unsent) submission.text];

  PromptSendFailure? get failure => switch (loaded.localSend) {
    LocalSendFailed(:final failure) => failure,
    LocalSendIdle() || LocalSendSending() => null,
  };

  Future<void> send({required String text, List<ComposerAttachment> attachments = const []}) => cubit.sendMessage(
    text: text,
    command: null,
    inputMode: ComposerInputMode.typed,
    attachments: attachments,
  );

  Future<void> close() async {
    await cubit.close();
    await status.close();
    await events.close();
    await harness.close();
  }

  Future<void> blockHarness() async {
    harness.add(_harnessBlocked);
    await pumpEventQueue();
  }

  Future<void> unblockHarness() async {
    harness.add(_harnessReady);
    await pumpEventQueue();
  }

  /// The chat shows every message sent so far, or only the last one.
  Future<void> showSent({bool onlyLast = false}) async {
    messages = [
      for (final (:promptId, text: _) in onlyLast ? [sent.last] : sent) _delivered(promptId: promptId),
    ];
    for (final message in messages) {
      events.add(SesoriMessageUpdated(info: message.info));
      for (final part in message.parts) {
        events.add(SesoriMessagePartUpdated(part: part));
      }
    }
    await pumpEventQueue();
  }

  /// The bridge's queue changes and it says so.
  Future<void> bridgeLists(List<QueuedSessionPrompt> prompts) async {
    bridgeQueue = prompts;
    if (SesoriSseEvent.sessionQueuedPrompts(sessionID: _sessionId, prompts: prompts)
        case final SesoriSessionEvent event) {
      events.add(event);
    }
    await pumpEventQueue();
  }

  void open({required ComposerDraftRepository drafts, required ClockProvider clock}) {
    this.drafts = drafts;
    when(
      () => _repository.sendMessage(
        sessionId: any(named: "sessionId"),
        promptId: any(named: "promptId"),
        text: any(named: "text"),
        attachments: any(named: "attachments"),
        agent: any(named: "agent"),
        model: any(named: "model"),
        variant: any(named: "variant"),
        fastMode: any(named: "fastMode"),
        command: any(named: "command"),
        commandSource: any(named: "commandSource"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) {
      sent.add((
        promptId: invocation.namedArguments[#promptId] as String,
        text: invocation.namedArguments[#text] as String,
      ));
      return answer();
    });
    when(
      () => _repository.abortSession(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
        subAgents: any(named: "subAgents"),
      ),
    ).thenAnswer((_) async {
      await stopGate?.future;
      return ApiResponse.success(true);
    });
    when(
      () => _repository.cancelQueuedPrompt(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
        promptId: any(named: "promptId"),
      ),
    ).thenAnswer((_) => cancelAnswer());
    final connection = MockConnectionService();
    when(() => connection.sessionEvents(_sessionId)).thenAnswer((_) => events.stream);
    when(() => connection.events).thenAnswer((_) => const Stream.empty());
    when(() => connection.status).thenAnswer((_) => status);
    when(() => connection.currentStatus).thenAnswer((_) => status.value);
    final plugins = stubbedPluginManagementService();
    when(() => plugins.snapshots).thenAnswer((_) => harness);
    final loadService = MockSessionDetailLoadService();
    when(
      () => loadService.loadMetadata(sessionId: any(named: "sessionId")),
    ).thenAnswer(
      (_) async => isOnline
          ? SessionDetailMetadataLoadResult.found(session: testSession(id: _sessionId))
          : const SessionDetailMetadataLoadResult.waitingForConnection(),
    );
    Future<SessionDetailLoadResult> load(Invocation _) async {
      await loadGate?.future;
      return isOnline
          ? SessionDetailLoadResult.loaded(
              snapshot: _snapshot(
                messages: messages,
                bridgeQueue: bridgeQueue,
                olderCursor: olderCursor,
                awaitingHarnessSync: awaitingHarnessSync,
              ),
            )
          : const SessionDetailLoadResult.waitingForConnection();
    }

    when(
      () => loadService.load(
        session: any(named: "session"),
        projectId: any(named: "projectId"),
      ),
    ).thenAnswer(load);
    when(
      () => loadService.reload(
        session: any(named: "session"),
        projectId: any(named: "projectId"),
      ),
    ).thenAnswer(load);
    when(
      () => loadService.loadWithoutHarness(
        session: any(named: "session"),
        projectId: any(named: "projectId"),
      ),
    ).thenAnswer(load);
    when(
      () => loadService.loadOlderMessages(
        sessionId: any(named: "sessionId"),
        before: any(named: "before"),
        storedOnly: any(named: "storedOnly"),
      ),
    ).thenAnswer((invocation) async => olderPages[invocation.namedArguments[#before]]);
    when(
      () => loadService.loadPromptIndex(sessionId: any(named: "sessionId")),
    ).thenAnswer((_) async => const SessionPromptIndexUnsupported());
    cubit = SessionDetailCubit(
      connection,
      pluginManagementService: plugins,
      interactionCalculator: const SessionInteractionCalculator(),
      loadService: loadService,
      sessionAbortService: SessionAbortService(repository: _repository),
      takeBackService: QueuedPromptTakeBackService(
        sessionRepository: _repository,
        composerDraftRepository: drafts,
      ),
      autoContinuationService: SessionAutoContinuationService(repository: _repository),
      approvalService: SessionApprovalService(repository: _repository),
      promptDispatcher: _repository,
      permissionRepository: MockPermissionRepository(),
      sessionViewingService: stubbedSessionViewingService(),
      lifecycleSource: FakeLifecycleSource(),
      composerDraftRepository: drafts,
      productAnalyticsService: stubbedProductAnalyticsService(),
      feedbackPromptService: FakeFeedbackPromptService(),
      sessionId: _sessionId,
      projectId: "project-1",
      notificationCanceller: MockNotificationCanceller(),
      failureReporter: MockFailureReporter(),
      bridgeSettingsService: stubbedBridgeSettingsService(),
      sseEventTracker: MockSseEventTracker(),
      fileReferenceOpenService: MockFileReferenceOpenService(),
      composerRestore: MockMessageComposerRestoreService(),
      agentsService: stubbedSesoriAgentsService(),
      sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
      clock: clock,
    );
    cubit.stream.listen(shown.add);
    cubit.noticeStream.listen(notices.add);
  }
}

final _harnessReady = managementFixture(
  pluginId: "plugin-1",
  setup: PluginSetupState.ready,
  runtime: PluginRuntimeState.active,
);
final _harnessBlocked = managementFixture(
  pluginId: "plugin-1",
  setup: PluginSetupState.authenticationRequired,
  runtime: PluginRuntimeState.stopping,
);

SessionDetailSnapshot _snapshot({
  required List<MessageWithParts> messages,
  required List<QueuedSessionPrompt>? bridgeQueue,
  required int? olderCursor,
  required bool awaitingHarnessSync,
}) => SessionDetailSnapshot(
  areOptionsStale: false,
  pluginId: "claude",
  supportsPromptAttachments: true,
  supportsFileUploads: false,
  offersSessionMcp: true,
  sideQuestions: SideQuestionAvailability.unresolved,
  messages: messages,
  olderMessagesCursor: olderCursor,
  userMessagesBefore: null,
  promptBefore: null,
  awaitingHarnessSync: awaitingHarnessSync,
  pendingQuestions: const [],
  pendingPermissions: const [],
  editsAutoAccepted: false,
  bridgeQueuedPrompts: bridgeQueue,
  childSessions: const [],
  statuses: const {},
  agents: const [
    AgentInfo(
      name: "Agent",
      description: "Agent",
      model: AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
      mode: AgentMode.primary,
    ),
  ],
  providerData: null,
  commands: const [],
  canonicalSessionTitle: null,
  promptDefaults: null,
  isRootSession: true,
  isArchived: false,
  cannotContinueMessage: null,
  namesCommandInvocations: false,
  supportsRewind: false,
);

QueuedSessionPrompt _queued({
  required String promptId,
  QueuedPromptDispatchState dispatchState = QueuedPromptDispatchState.queued,
  int attachmentCount = 0,
  MessageHandoff? handoff,
  String text = "hello",
}) => QueuedSessionPrompt(
  dispatchState: dispatchState,
  commandSource: null,
  handoff: handoff,
  id: promptId,
  text: text,
  command: null,
  attachmentCount: attachmentCount,
  createdAt: 100,
);

MessageWithParts _delivered({required String promptId}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    id: "message-$promptId",
    sessionID: _sessionId,
    agent: null,
    time: const MessageTime(created: 200, completed: null),
    promptId: promptId,
  ),
  parts: [
    MessagePart.text(id: "part-$promptId", sessionID: _sessionId, messageID: "message-$promptId", text: "hello"),
  ],
);

MessageWithParts _reply({required DateTime at}) => MessageWithParts(
  info: Message.assistant(
    id: "reply-${at.millisecondsSinceEpoch}",
    sessionID: _sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    time: MessageTime(created: at.millisecondsSinceEpoch, completed: null),
    notice: null,
  ),
  parts: const [],
);

class _Clock() extends ClockProvider {
  DateTime now = DateTime(2026, 12, 28);

  @override
  DateTime call() => now;
}

/// Holds writes behind [gate] and fails the next [failingWrites] of them.
class _Persister() extends InMemoryStringPersister {
  Completer<void>? gate;
  int failingWrites = 0;

  /// What the device held after each change, so what a kill at any point leaves.
  final List<Map<String, String>> history = [];

  @override
  Future<void> deleteString({required StringPersistenceKey key}) async {
    await super.deleteString(key: key);
    history.add({...strings});
  }

  @override
  Future<void> writeString({required StringPersistenceKey key, required String value}) async {
    await gate?.future;
    if (failingWrites > 0) {
      failingWrites--;
      throw StateError("SqliteException(13): database or disk is full");
    }
    await super.writeString(key: key, value: value);
    history.add({...strings});
  }
}
