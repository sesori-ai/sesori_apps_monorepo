import "dart:async";
import "dart:convert";
import "dart:math";
import "dart:typed_data";

import "package:http/http.dart" as http;
import "package:sesori_bridge/src/api/database/daos/agent_pages_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/agent_pages_table.dart";
import "package:sesori_bridge/src/foundation/relay_client.dart";
import "package:sesori_bridge/src/models/bridge_config.dart";
import "package:sesori_bridge/src/orchestrator.dart";
import "package:sesori_bridge/src/repositories/sesori_mcp_grant_repository.dart";
import "package:sesori_bridge/src/routing/routed_request_dispatcher.dart";
import "package:sesori_bridge/src/runtime/bridge_runtime.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/bridge_startup_retry_service.dart";
import "package:sesori_bridge/src/services/permission_approval_retry_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/added_mcp_test_support.dart";
import "../helpers/fake_host_update_check_service.dart";
import "../helpers/fake_left_behind_processes.dart";
import "../helpers/fake_process_runner.dart";
import "../helpers/plugin_lifecycle_test_support.dart";
import "../helpers/plugin_runtime_test_support.dart";
import "../helpers/secret_test_support.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/skill_bundle_test_support.dart";
import "../helpers/sleep_prevention_test_support.dart";
import "../helpers/test_chat_history.dart";
import "../helpers/test_database.dart";
import "../helpers/test_helpers.dart";
import "routing/routing_test_helpers.dart";

const _pluginId = "one";
const _backendSessionId = "backend-ses";
const _sessionId = "ses_live";

void main() {
  test("an image part is stored before its live event and the local stream keeps the inline shape", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);
    final imageBytes = Uint8List.fromList(List<int>.generate(32, (index) => index));

    final delivered = harness.nextMessagePartUpdated();
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(
          id: "p_image",
          attachment: PluginMessageAttachment.inlineImage(
            mime: "image/png",
            base64: base64Encode(imageBytes),
            filename: "shot.png",
          ),
        ),
      ),
    );
    final event = await delivered;

    expect(
      (event.part as MessagePartFile).attachment,
      isA<MessageAttachmentInlineImage>().having((image) => image.base64, "base64", base64Encode(imageBytes)),
      reason: "the local debug stream has no capability surface, so it keeps the released shape",
    );
    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(
      rows.single.partJson,
      contains("stored_file"),
      reason: "the spill write must have landed before the event reached the wire",
    );
    expect(rows.single.partJson, isNot(contains(base64Encode(imageBytes))));
  });

  test("parts are persisted in plugin emission order even when one is awaited", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);

    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(
          id: "p_image",
          attachment: PluginMessageAttachment.inlineImage(
            mime: "image/png",
            base64: base64Encode(Uint8List.fromList([1, 2, 3])),
            filename: "shot.png",
          ),
        ),
      ),
    );
    final lastDelivered = harness.nextMessagePartUpdated(partId: "p_text");
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_text", text: "after the image"),
      ),
    );
    await lastDelivered;

    await _waitFor(
      () async =>
          (await harness.chatHistory.database.chatHistoryDao.getParts(
            sessionId: _sessionId,
            messageIds: null,
          )).length ==
          2,
      reason: "both parts stored",
    );
    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(
      (rows..sort((left, right) => left.orderIndex.compareTo(right.orderIndex))).map((row) => row.partId),
      const ["p_image", "p_text"],
    );
  });

  test("an invisible part is stored without reaching the wire", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);

    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_snapshot", type: PluginMessagePartType.snapshot),
      ),
    );
    final delivered = harness.nextMessagePartUpdated(partId: "p_text");
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_text", text: "visible"),
      ),
    );
    await delivered;

    await _waitFor(
      () async =>
          (await harness.chatHistory.database.chatHistoryDao.getParts(
            sessionId: _sessionId,
            messageIds: null,
          )).length ==
          2,
      reason: "both parts stored",
    );
    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(rows.map((row) => row.partId), containsAll(const ["p_snapshot", "p_text"]));
    expect(
      harness.deliveredPartIds,
      isNot(contains("p_snapshot")),
      reason: "invisible parts are stored for history but never rendered live",
    );
  });

  test("an unknown part is dropped without interrupting later plugin events", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);

    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_unknown", type: PluginMessagePartType.unknown),
      ),
    );
    final delivered = harness.nextMessagePartUpdated(partId: "p_text");
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_text", text: "visible"),
      ),
    );
    await delivered;

    await _waitFor(
      () async => (await harness.chatHistory.database.chatHistoryDao.getParts(
        sessionId: _sessionId,
        messageIds: null,
      )).isNotEmpty,
      reason: "the later visible part to be stored",
    );
    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(rows.map((row) => row.partId), equals(["p_text"]));
    expect(harness.deliveredPartIds, isNot(contains("p_unknown")));
  });

  test("the bridge worktree note is stripped before capture and delivery", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);
    final note = buildWorktreeSystemContext(worktreePath: "/tmp/worktrees/blue-otter", baseBranch: "main");

    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_note", text: note),
      ),
    );
    final delivered = harness.nextMessagePartUpdated(partId: "p_joined");
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_joined", text: "$note\nFix the login bug"),
      ),
    );
    final event = await delivered;

    expect((event.part as MessagePartText).text, "Fix the login bug");
    await _waitFor(
      () async => (await harness.chatHistory.database.chatHistoryDao.getParts(
        sessionId: _sessionId,
        messageIds: null,
      )).isNotEmpty,
      reason: "the joined part to be stored",
    );
    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(rows.map((row) => row.partId), equals(["p_joined"]));
    expect(rows.single.partJson, isNot(contains("SYSTEM CONTEXT")));
    expect(harness.deliveredPartIds, isNot(contains("p_note")));
  });

  test("a part removal stays ordered after an immediately preceding update", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);

    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(
          id: "p_removed",
          attachment: PluginMessageAttachment.inlineImage(
            mime: "image/png",
            base64: base64Encode(Uint8List.fromList([1, 2, 3])),
            filename: "shot.png",
          ),
        ),
      ),
    );
    harness.plugin.emitEvent(
      const BridgeSseMessagePartRemoved(
        sessionID: _backendSessionId,
        messageID: "m1",
        partID: "p_removed",
      ),
    );
    final delivered = harness.nextMessagePartUpdated(partId: "p_after");
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_after", text: "after removal"),
      ),
    );
    await delivered;

    await _waitFor(
      () async => (await harness.chatHistory.database.chatHistoryDao.getParts(
        sessionId: _sessionId,
        messageIds: null,
      )).isNotEmpty,
      reason: "the part after the removal to be stored",
    );
    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(rows.map((row) => row.partId), equals(["p_after"]));
  });

  test("a message removal stays ordered after an immediately preceding part update", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);

    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(
          id: "p_removed",
          attachment: PluginMessageAttachment.inlineImage(
            mime: "image/png",
            base64: base64Encode(Uint8List.fromList([1, 2, 3])),
            filename: "shot.png",
          ),
        ),
      ),
    );
    harness.plugin.emitEvent(
      const BridgeSseMessageRemoved(sessionID: _backendSessionId, messageID: "m1", isUnreadNotice: false),
    );
    final delivered = harness.nextMessagePartUpdated(partId: "p_after");
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_after", text: "after removal", messageId: "m2"),
      ),
    );
    await delivered;

    await _waitFor(
      () async => (await harness.chatHistory.database.chatHistoryDao.getParts(
        sessionId: _sessionId,
        messageIds: null,
      )).isNotEmpty,
      reason: "the part after the message removal to be stored",
    );
    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(rows.map((row) => row.partId), equals(["p_after"]));
  });

  test("a chat loaded while the reply is written has its text so far", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);
    final texts = <String>[];
    final wire = harness.composition.session.localWireEvents.listen((event) {
      if (event case SesoriMessagePartUpdated(part: MessagePartText(:final text))) texts.add("= $text");
      if (event case SesoriMessagePartDelta(:final delta)) texts.add("+ $delta");
    });
    addTearDown(wire.cancel);
    Future<String> loadedText() async {
      final result = harness.composition.routedRequestDispatcher.dispatch(
        request: makeRequest(
          "POST",
          "/session/messages",
          body: jsonEncode(
            const SessionMessagesRequest(sessionId: _sessionId, limit: null, before: null, storedOnly: true).toJson(),
          ),
        ),
      );
      final response = await (result as RoutedRequestAccepted).pendingRequest.completion;
      final page = MessageWithPartsResponse.fromJson(jsonDecodeMap(response.body ?? fail("missing body")));
      return (page.messages.single.parts.single as MessagePartText).text;
    }

    BridgeSseMessagePartDelta delta(String text) => BridgeSseMessagePartDelta(
      sessionID: _backendSessionId,
      messageID: "m1",
      partID: "p1",
      field: "text",
      delta: text,
    );
    harness.plugin
      ..emitEvent(
        const BridgeSseMessageUpdated(
          info: PluginMessage.assistant(
            id: "m1",
            sessionID: _backendSessionId,
            agent: null,
            modelID: null,
            providerID: null,
            variant: null,
            sender: PluginMessageSender.agent,
            time: null,
          ),
        ),
      )
      ..emitEvent(
        BridgeSseMessagePartUpdated(
          part: _pluginPart(id: "p1", text: ""),
        ),
      )
      ..emitEvent(delta("Hello "))
      ..emitEvent(delta("wor"));
    await _waitFor(() async => texts.length == 3, reason: "the deltas to be delivered");

    expect(await loadedText(), "Hello wor");

    harness.plugin
      ..emitEvent(delta("ld"))
      ..emitEvent(
        BridgeSseMessagePartUpdated(
          part: _pluginPart(id: "p1", text: "Hello world"),
        ),
      );
    await _waitFor(() async => texts.length == 6, reason: "the rest of the reply to be delivered");
    expect(texts, ["= ", "+ Hello ", "+ wor", "= Hello wor", "+ ld", "= Hello world"]);
    await _waitFor(() async => await loadedText() == "Hello world", reason: "the finished reply to be stored");
    expect(texts, hasLength(6), reason: "a finished reply is not sent again");
  });

  test("the text of a turn the shutdown interrupts is stored", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);
    final pluginRuntime = runtimeForLifecycleService(service: harness.lifecycleService) as TestPluginRuntime;
    final interrupted = Completer<void>();
    pluginRuntime.shutdownInterrupts = interrupted.future;

    unawaited(harness.composition.session.cancel());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(id: "p_cut_off", text: "The first half"),
      ),
    );
    interrupted.complete();
    await harness.stopped;

    final rows = await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null);
    expect(rows.map((row) => row.partId), ["p_cut_off"]);
    expect(rows.single.partJson, contains("The first half"));
  });

  test("a stale generation stops the part before capture and delivery", () async {
    final harness = await _LiveAttachmentHarness.create();
    addTearDown(harness.close);
    final pluginRuntime = runtimeForLifecycleService(service: harness.lifecycleService) as TestPluginRuntime;
    pluginRuntime.generationCurrent = false;

    harness.plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: _pluginPart(
          id: "p_stale",
          attachment: PluginMessageAttachment.inlineImage(
            mime: "image/png",
            base64: base64Encode(Uint8List.fromList([1, 2, 3])),
            filename: "shot.png",
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(
      await harness.chatHistory.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null),
      isEmpty,
    );
    expect(harness.deliveredPartIds, isEmpty);
  });

  group("a harness that stops right after a message and its error row", () {
    const refusal = PluginAuthenticationRequiredException(
      operation: "test",
      actionHint: "Log in.",
      recovery: PluginAuthenticationRecovery.login,
    );
    const stoppingRefusal = PluginAuthenticationRequiredException(
      operation: "test",
      actionHint: "Set the key.",
      recovery: PluginAuthenticationRecovery.externalConfiguration,
    );
    late _LiveAttachmentHarness harness;
    late PluginRuntime pluginRuntime;
    late List<SesoriSseEvent> wire;

    setUp(() async {
      harness = await _LiveAttachmentHarness.create(
        setupChecks: List.filled(4, const PluginSetupReady(), growable: true),
      );
      addTearDown(harness.close);
      pluginRuntime = runtimeForLifecycleService(service: harness.lifecycleService);
      wire = [];
      final subscription = harness.composition.session.localWireEvents.listen(wire.add);
      addTearDown(subscription.cancel);
    });

    Future<List<String>> storedRows() async => [
      for (final row in await harness.chatHistory.database.chatHistoryDao.getMessages(
        sessionId: _sessionId,
        limit: null,
        before: null,
      ))
        row.messageId,
    ];

    Future<List<String>> storedParts() async => [
      for (final row in await harness.chatHistory.database.chatHistoryDao.getParts(
        sessionId: _sessionId,
        messageIds: null,
      ))
        row.partId,
    ];

    void emitTurn({required String id}) => harness.plugin
      ..emitEvent(const BridgeSseSessionStatus(sessionID: _backendSessionId, status: PluginSessionStatus.busy()))
      ..emitEvent(BridgeSseMessageUpdated(info: _userMessage(id: id)))
      ..emitEvent(
        BridgeSseMessagePartUpdated(
          part: _pluginPart(id: "$id-text", text: "Hello", messageId: id),
        ),
      )
      ..emitEvent(BridgeSseMessageUpdated(info: _errorMessage(id: "$id-error")));

    void refuse() => harness.plugin
      ..emitEvent(const BridgeSseSessionSignInFailed(sessionID: _backendSessionId, failsHarness: true))
      ..emitError(refusal);

    Future<void> waitUntilStopped() async {
      await _waitFor(
        () async =>
            pluginRuntime.activePluginIds.isEmpty &&
            pluginRuntime.snapshot.single.transition == PluginRuntimeTransition.none,
        reason: "the harness to stop",
      );
      await pumpEventQueue();
    }

    /// A second refusal soon after a good check stops the harness at once.
    Future<void> refuseTwice() async {
      refuse();
      await _waitFor(() async => pluginRuntime.snapshot.single.signInCheckDue, reason: "the first refusal");
      await pluginRuntime.recheckSignIn(pluginId: _pluginId);
      wire.clear();
      emitTurn(id: "m1");
      refuse();
      await waitUntilStopped();
      expect(pluginRuntime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
    }

    Future<void> signInAndRunTurn({required String id}) async {
      await pluginRuntime.inspectSetup(pluginIds: const {_pluginId}, markUnselectedNotInspected: false);
      await activateTestPlugin(service: harness.lifecycleService, pluginId: _pluginId);
      emitTurn(id: id);
      await _waitFor(() async => (await storedRows()).contains("$id-error"), reason: "the next turn to be stored");
    }

    Future<List<String>> openChat() async {
      final result = harness.composition.routedRequestDispatcher.dispatch(
        request: makeRequest(
          "POST",
          "/session/messages",
          body: jsonEncode(
            const SessionMessagesRequest(sessionId: _sessionId, limit: null, before: null, storedOnly: false).toJson(),
          ),
        ),
      );
      if (result is! RoutedRequestAccepted) fail("the chat could not be opened");
      final response = await result.pendingRequest.completion;
      final page = MessageWithPartsResponse.fromJson(jsonDecodeMap(response.body ?? fail("missing body")));
      return [for (final message in page.messages) message.info.id];
    }

    test("keeps them when a refused sign-in stops it and a message or notice starts it again", () async {
      await refuseTwice();
      expect(await storedRows(), ["m1", "m1-error"]);
      expect(await storedParts(), ["m1-text"]);

      await signInAndRunTurn(id: "m2");
      expect(await storedRows(), ["m1", "m1-error", "m2", "m2-error"]);
      expect(await openChat(), ["m1", "m1-error", "m2", "m2-error"]);
    });

    test("shows them once when the chat is opened first", () async {
      harness.plugin.messagesResult = [
        PluginMessageWithParts(
          info: _userMessage(id: "m1"),
          parts: [_pluginPart(id: "m1-text", text: "Hello")],
        ),
        PluginMessageWithParts(
          info: _errorMessage(id: "m1-error"),
          parts: const [],
        ),
      ];
      await refuseTwice();
      await pluginRuntime.inspectSetup(pluginIds: const {_pluginId}, markUnselectedNotInspected: false);

      expect(await openChat(), ["m1", "m1-error"]);
      expect(await storedRows(), ["m1", "m1-error"]);
      expect(await storedParts(), ["m1-text"]);
    });

    test("lets no waiting start of a turn through", () async {
      await refuseTwice();
      expect(wire.whereType<SesoriMessageUpdated>().map((event) => event.info.id), ["m1", "m1-error"]);
      expect(wire.whereType<SesoriSessionStatus>(), isEmpty);
    });

    test("a restart continues the turns the stop cut off, not the refused one", () async {
      await _insertRootSession(
        database: harness.database,
        sessionId: "ses_neighbour",
        backendSessionId: "backend-neighbour",
      );
      final interruptions = SessionInterruptionDao(database: harness.database);
      Future<bool> isRunning({required String sessionId}) async =>
          await interruptions.readRunning(sessionId: sessionId) != null;
      for (final backendId in ["backend-neighbour", _backendSessionId]) {
        harness.plugin.emitEvent(
          BridgeSseSessionStatus(sessionID: backendId, status: const PluginSessionStatus.busy()),
        );
      }
      for (final sessionId in ["ses_neighbour", _sessionId]) {
        await _waitFor(() => isRunning(sessionId: sessionId), reason: "the turn of $sessionId to run");
      }
      harness.plugin
        ..emitEvent(const BridgeSseSessionSignInFailed(sessionID: _backendSessionId, failsHarness: true))
        ..emitError(stoppingRefusal);
      await waitUntilStopped();

      expect(await isRunning(sessionId: _sessionId), isFalse);
      expect(await isRunning(sessionId: "ses_neighbour"), isTrue);
    });

    test("still ends another chat's turn whose end was waiting", () async {
      await _insertRootSession(
        database: harness.database,
        sessionId: "ses_neighbour",
        backendSessionId: "backend-neighbour",
      );
      harness.plugin.emitEvent(
        const BridgeSseSessionStatus(sessionID: "backend-neighbour", status: PluginSessionStatus.busy()),
      );
      final interruptions = SessionInterruptionDao(database: harness.database);
      Future<bool> isRunning() async => await interruptions.readRunning(sessionId: "ses_neighbour") != null;
      await _waitFor(isRunning, reason: "the turn to run");
      harness.plugin
        ..emitEvent(const BridgeSseSessionIdle(sessionID: "backend-neighbour"))
        ..emitEvent(const BridgeSseSessionSignInFailed(sessionID: _backendSessionId, failsHarness: true))
        ..emitError(stoppingRefusal);
      await waitUntilStopped();

      final statuses = wire.whereType<SesoriSessionStatus>();
      expect(statuses.map((event) => event.sessionID), everyElement("ses_neighbour"));
      expect(statuses.map((event) => event.status), [isA<SessionStatusBusy>(), isA<SessionStatusIdle>()]);
      expect(await isRunning(), isFalse);
    });

    test("keeps them when the harness is turned off by force", () async {
      // The runtime has them, and they still wait to be stored.
      final arrived = pluginRuntime.backendEvents.firstWhere(
        (sourced) => switch (sourced.event) {
          BridgeSseMessageUpdated(:final info) => info.id == "m1-error",
          _ => false,
        },
      );
      emitTurn(id: "m1");
      await arrived;
      expect(await storedRows(), isEmpty);
      final stopped = pluginRuntime.stop(pluginId: _pluginId, intent: PluginStopIntent.force);
      expect(pluginRuntime.activePluginIds, isEmpty);
      await stopped;
      await pumpEventQueue();
      expect(await storedRows(), ["m1", "m1-error"]);

      await signInAndRunTurn(id: "m2");
      expect(await storedRows(), ["m1", "m1-error", "m2", "m2-error"]);
    });

    test("keeps them when the harness's one process crashes", () async {
      emitTurn(id: "m1");
      await harness.plugin.closeEvents();
      await waitUntilStopped();
      expect(await storedRows(), ["m1", "m1-error"]);
      expect(await storedParts(), ["m1-text"]);
    });

    group("a page the user answers", () {
      Future<void> askPage({required String id}) async {
        await AgentPagesDao(database: harness.database).insertPage(
          row: AgentPageDto(
            id: id,
            sessionId: _sessionId,
            rootSessionId: _sessionId,
            pageJson: PendingPage(
              id: id,
              sessionId: _sessionId,
              displaySessionId: null,
              title: "Page $id",
              intro: null,
              sections: const [
                PageSection(
                  heading: null,
                  body: null,
                  images: [],
                  questions: [
                    PageQuestion(
                      id: "q",
                      title: "Which one?",
                      body: null,
                      images: [],
                      kind: PageQuestionKind.text(),
                      isRequired: true,
                    ),
                  ],
                ),
              ],
            ),
            status: AgentPageStatus.pending,
            outcomeJson: null,
            createdAt: 1,
            settledAt: null,
          ),
        );
      }

      Future<RelayResponse> submitPage({required String id}) async {
        final result = harness.composition.routedRequestDispatcher.dispatch(
          request: makeRequest(
            "POST",
            "/page/submit",
            body: jsonEncode(
              SubmitPageRequest(
                requestId: id,
                sessionId: _sessionId,
                answers: [
                  PageAnswer(
                    questionId: "q",
                    value: PageAnswerValue.text(text: "answer $id"),
                    note: null,
                  ),
                ],
                note: null,
              ).toJson(),
            ),
          ),
        );
        if (result is! RoutedRequestAccepted) fail("the page could not be answered");
        return await result.pendingRequest.completion;
      }

      Future<void> answerPage({required String id}) async {
        await askPage(id: id);
        final response = await submitPage(id: id);
        expect(
          PageSubmitResult.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))),
          const PageSubmitAccepted(),
        );
      }

      /// The answer each prompt carried, in order.
      List<String?> toldAnswers() => [
        for (final parts in harness.plugin.sentPromptParts) RegExp("answer (p[0-9])").firstMatch("$parts")?[1],
      ];

      /// The stored notices, those on their way included.
      Future<List<String>> stored() async => [
        for (final group in ["kept_notices", "kept_notices_given"])
          for (final row in await SesoriToolRecordDao(
            database: harness.database,
          ).listSessionRecords(groupId: group))
            row.recordKey,
      ];

      /// Long enough for a notice to go out, and for a second one to show up.
      Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 500));

      test("is told right away while the harness runs", () async {
        await answerPage(id: "p1");
        await settle();
        expect(toldAnswers(), ["p1"]);
      });

      test("stays open when its answer can't be stored, and is told once it can", () async {
        await askPage(id: "p1");
        await harness.database.customStatement(
          "CREATE TRIGGER refuse BEFORE INSERT ON sesori_tool_session_records BEGIN SELECT RAISE(ABORT, 'full'); END",
        );
        final log = StringBuffer();
        final sink = Log.sink;
        Log.sink = log.writeln;
        addTearDown(() => Log.sink = sink);
        expect((await submitPage(id: "p1")).status, 500);
        Log.sink = sink;
        expect("$log", allOf(contains("/page/submit: handler failed"), contains("SqliteException(1811)")));
        expect("$log", allOf(contains("kept_notice_repository.dart"), isNot(contains("answer p1"))));
        final page = await AgentPagesDao(database: harness.database).getPage(id: "p1");
        expect(page?.status, AgentPageStatus.pending);
        await settle();
        expect(toldAnswers(), isEmpty);

        await harness.database.customStatement("DROP TRIGGER refuse");
        final response = await submitPage(id: "p1");
        expect(
          PageSubmitResult.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))),
          const PageSubmitAccepted(),
        );
        await settle();
        expect(toldAnswers(), ["p1"]);
      });

      Future<void> signIn() async {
        await pluginRuntime.inspectSetup(pluginIds: const {_pluginId}, markUnselectedNotInspected: false);
        await settle();
      }

      test("is told in order once the harness is signed in again", () async {
        await refuseTwice();
        await answerPage(id: "p1");
        await answerPage(id: "p2");
        await settle();
        expect(toldAnswers(), isEmpty);

        await signIn();
        expect(toldAnswers(), ["p1", "p2"]);
      });

      const idle = BridgeSseSessionIdle(sessionID: _backendSessionId);

      /// Answers page p1 in a turn that takes no notice before its end.
      Future<void> answerDuringTurn() async {
        emitTurn(id: "m1");
        await _waitFor(() async => (await storedRows()).contains("m1-error"), reason: "the turn");
        harness.plugin.sendPromptError = const PluginPromptDeferredException(operation: "send");
        await answerPage(id: "p1");
        await settle();
        expect(toldAnswers(), isEmpty, reason: "the turn still runs");
        harness.plugin.sendPromptError = null;
      }

      for (final (moment, before, after) in [
        ("just before the harness stops", true, false),
        ("while the harness stops", false, true),
        ("unreported when the harness stops", false, false),
      ]) {
        test("is told once when the turn it waits for ends $moment", () async {
          refuse();
          await _waitFor(() async => pluginRuntime.snapshot.single.signInCheckDue, reason: "the first refusal");
          await pluginRuntime.recheckSignIn(pluginId: _pluginId);
          await answerDuringTurn();

          if (before) harness.plugin.emitEvent(idle);
          refuse();
          if (after) harness.plugin.emitEvent(idle);
          await waitUntilStopped();
          await settle();
          expect(toldAnswers(), isEmpty);

          await signIn();
          expect(toldAnswers(), ["p1"]);
        });
      }

      for (final reported in [true, false]) {
        test("is told once when the harness crashes in the turn, its end ${reported ? "" : "not "}reported", () async {
          await answerDuringTurn();

          if (reported) harness.plugin.emitEvent(idle);
          await harness.plugin.closeEvents();
          await _waitFor(() async => (await stored()).isEmpty, reason: "the restarted harness to take the answer");
          await settle();
          expect(toldAnswers(), ["p1"]);
        });
      }

      test("is told again at the next sign-in when the harness failed before its agent read it", () async {
        harness.plugin.sesoriReachAfterAcceptance = PluginSesoriPromptReach.failed;
        await answerPage(id: "p1");
        await settle();
        expect(toldAnswers(), ["p1"], reason: "a harness that stays broken is not tried in a loop");
        expect(await stored(), hasLength(1));

        await refuseTwice();
        harness.plugin.sesoriReachAfterAcceptance = null;
        await signIn();
        expect(toldAnswers(), ["p1", "p1"]);
        expect(await stored(), isEmpty);
      });

      test("is not told again when nobody knows whether the harness has it", () async {
        harness.plugin.sendPromptErrorAfterTaking = const PluginOperationException(operation: "send", statusCode: 504);
        await answerPage(id: "p1");
        await settle();
        expect(toldAnswers(), ["p1"]);

        harness.plugin.sendPromptErrorAfterTaking = null;
        await refuseTwice();
        await signIn();
        expect(toldAnswers(), ["p1"]);
      });

      test("is told once the harness is turned on again", () async {
        await harness.lifecycleService.command(
          pluginId: _pluginId,
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
        );
        await waitUntilStopped();
        await answerPage(id: "p1");
        await settle();
        expect(toldAnswers(), isEmpty);

        await harness.lifecycleService.command(
          pluginId: _pluginId,
          request: const PluginLifecycleCommandRequest.enable(),
        );
        await settle();
        expect(toldAnswers(), ["p1"]);
      });
    });
  }, timeout: const Timeout(Duration(seconds: 45)));
}

PluginMessage _userMessage({required String id}) => PluginMessage.user(
  id: id,
  sessionID: _backendSessionId,
  agent: null,
  time: null,
  promptId: null,
  invocation: null,
);

PluginMessage _errorMessage({required String id}) => PluginMessage.error(
  id: id,
  sessionID: _backendSessionId,
  agent: null,
  modelID: null,
  providerID: null,
  variant: null,
  errorName: "AuthenticationError",
  errorMessage: "Not logged in",
  kind: PluginErrorKind.failure,
  time: null,
);

Future<void> _waitFor(Future<bool> Function() condition, {required String reason}) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail("Timed out waiting for $reason");
}

PluginMessagePart _pluginPart({
  required String id,
  String? text,
  String messageId = "m1",
  PluginMessagePartType type = PluginMessagePartType.text,
  PluginMessageAttachment? attachment,
}) => attachment != null
    ? PluginMessagePart.file(
        id: id,
        sessionID: _backendSessionId,
        messageID: messageId,
        attachment: attachment,
      )
    : switch (type) {
        PluginMessagePartType.text => PluginMessagePart.text(
          id: id,
          sessionID: _backendSessionId,
          messageID: messageId,
          text: text ?? fail("a text part needs text"),
        ),
        PluginMessagePartType.snapshot => PluginMessagePart.snapshot(
          id: id,
          sessionID: _backendSessionId,
          messageID: messageId,
        ),
        PluginMessagePartType.unknown => PluginMessagePart.unknown(
          id: id,
          sessionID: _backendSessionId,
          messageID: messageId,
        ),
        _ => throw StateError("Unsupported test part type: $type"),
      };

class _LiveAttachmentHarness({
  required final AppDatabase database,
  required final FakeBridgePlugin plugin,
  required final PluginLifecycleService lifecycleService,
  required final OrchestratorComposition composition,
  required final BridgeRuntime runtime,
  required final TestChatHistory chatHistory,
  required final http.Client httpClient,
  required final TestRelayServer relayServer,
  required final Future<void> stopped,
  required final StreamSubscription<SesoriSseEvent> _subscription,
  required final List<String> deliveredPartIds,
}) {
  /// With [setupChecks] the plugin runs in the production runtime, which takes
  /// one of them at each check of its setup.
  static Future<_LiveAttachmentHarness> create({List<PluginSetupStatus>? setupChecks}) async {
    final plugin = _SourcedPlugin(_pluginId);
    final PluginRuntime? pluginRuntime;
    if (setupChecks != null) {
      pluginRuntime = createUncheckedTestPluginRuntime(api: plugin, checks: setupChecks);
      await pluginRuntime.inspectSetup(pluginIds: const {_pluginId}, markUnselectedNotInspected: false);
    } else {
      pluginRuntime = null;
    }
    final lifecycleService = await createPluginLifecycleService(plugins: [plugin], pluginRuntime: pluginRuntime);
    final database = createTestDatabase();
    final chatHistory = createTestChatHistory();
    final httpClient = http.Client();
    final failureReporter = FakeFailureReporter();
    final relayServer = await TestRelayServer.start();
    final relayUrl = "ws://127.0.0.1:${relayServer.port}";
    final composition = Orchestrator(
      leftBehindProcesses: FakeLeftBehindProcesses(),
      sleepPreventionService: createTestSleepPreventionService(
        bridgeSettingsRepository: null,
        wakeLockRepository: null,
      ),
      connectionNotificationPolicies: const Stream.empty(),
      config: BridgeConfig(
        relayURL: relayUrl,
        authBackendURL: "https://api.sesori.test",
        sseReplayWindow: const Duration(minutes: 1),
        yolo: false,
        updatesItself: false,
        isOfficialInstall: false,
      ),
      client: RelayClient(
        relayURL: relayUrl,
        accessTokenProvider: FakeAccessTokenProvider(),
        bridgeIdProvider: FakeBridgeIdProvider(),
      ),
      pluginLifecycleRepository: lifecycleRepositoryForLifecycleService(service: lifecycleService),
      pluginLifecycleService: lifecycleService,
      pluginRuntime: runtimeForLifecycleService(service: lifecycleService),
      bridgeSettingsRepository: settingsRepositoryForLifecycleService(service: lifecycleService),
      clock: const ServerClock(),
      database: database,
      chatHistoryDatabase: chatHistory.database,
      attachmentSpillStorage: chatHistory.spillStorage,
      archivedSessionStorage: chatHistory.archivedStorage,
      httpClient: httpClient,
      processRunner: NoopProcessRunner(),
      prMonitorProcessRunner: NoopProcessRunner(),
      accessTokenProvider: FakeAccessTokenProvider(),
      tokenRefresher: FakeTokenRefresher(token: "token"),
      bridgeRegistrationService: createFakeBridgeRegistrationService(),
      identityKeyPair: await RelayCryptoService().generateIdentityKeyPair(),
      deviceKeyDirectory: FakeDeviceKeyDirectoryRepository(),
      failureReporter: failureReporter,
      filesystemAccessOk: true,
      bridgeKind: BridgeKind.cli,
      statusNotifier: null,
      desktopUpdateRestartService: null,
      hostUpdateService: idleHostUpdateService(),
      startupRetryService: BridgeStartupRetryService(),
      sesoriMcpRequests: const Stream.empty(),
      sesoriMcpGrants: SesoriMcpGrantRepository(random: Random()),
      skillBundles: temporarySkillBundles(),
      sesoriProfiles: await loadTestSesoriProfiles(database: database),
      sesoriAgents: await loadTestSesoriAgents(database: database),
      persistentSecrets: await loadTestPersistentSecrets(database: database),
      addedMcpServers: await loadTestAddedMcpServers(database: database),
      reconnectBackoff: ReconnectBackoffPolicy.standard,
      permissionRetryDelays: PermissionApprovalRetryService.defaultRetryDelays,
    ).create();
    final runtime = BridgeRuntime(
      database: database,
      chatHistoryDatabase: chatHistory.database,
      failureReporter: failureReporter,
      composition: composition,
    );
    await _insertRootSession(database: database, sessionId: _sessionId, backendSessionId: _backendSessionId);

    final running = await startTestOrchestratorSession(session: composition.session);
    await relayServer.nextClient();
    await activateTestPlugin(service: lifecycleService, pluginId: _pluginId);
    final deliveredPartIds = <String>[];
    // Cancelled by close(), which every test registers as its teardown.
    // ignore: cancel_subscriptions
    final subscription = composition.session.localWireEvents.listen((event) {
      if (event is SesoriMessagePartUpdated) deliveredPartIds.add(event.part.id);
    });
    final harness = _LiveAttachmentHarness(
      database: database,
      plugin: plugin,
      lifecycleService: lifecycleService,
      composition: composition,
      runtime: runtime,
      chatHistory: chatHistory,
      httpClient: httpClient,
      relayServer: relayServer,
      stopped: running.stopped,
      subscription: subscription,
      deliveredPartIds: deliveredPartIds,
    );
    await harness._awaitEventSubscription();
    return harness;
  }

  /// Emits a harmless event until it comes back, proving the plugin event
  /// subscription is live before the test emits the event it asserts on.
  Future<void> _awaitEventSubscription() async {
    final ready = Completer<void>();
    final subscription = composition.session.localWireEvents.where((event) => event is SesoriVcsBranchUpdated).listen((
      _,
    ) {
      if (!ready.isCompleted) ready.complete();
    });
    try {
      for (var attempt = 0; attempt < 200 && !ready.isCompleted; attempt++) {
        plugin.emitEvent(const BridgeSseVcsBranchUpdated());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      if (!ready.isCompleted) throw TimeoutException("Plugin event subscription did not start");
    } finally {
      await subscription.cancel();
    }
  }

  /// Deliberately has no timeout of its own. An image part's live event waits
  /// for its spill file to be flushed to disk, and a busy CI disk can stall
  /// that flush for several seconds; the test framework's timeout bounds it.
  Future<SesoriMessagePartUpdated> nextMessagePartUpdated({String? partId}) {
    return composition.session.localWireEvents
        .where((event) => event is SesoriMessagePartUpdated && (partId == null || event.part.id == partId))
        .cast<SesoriMessagePartUpdated>()
        .first;
  }

  Future<void> close() async {
    await _subscription.cancel();
    await composition.session.cancel();
    await stopped.timeout(const Duration(seconds: 5));
    await runtime.close();
    await lifecycleService.dispose();
    httpClient.close();
    await plugin.closeEvents();
    await relayServer.close();
  }
}

Future<void> _insertRootSession({
  required AppDatabase database,
  required String sessionId,
  required String backendSessionId,
}) async {
  const projectId = "project-live";
  await database.projectsDao.insertProjectsIfMissing(projectIds: [projectId]);
  await database.sessionDao.insertSession(
    fastMode: false,
    sessionId: sessionId,
    backendSessionId: backendSessionId,
    projectId: projectId,
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    lastAgent: null,
    lastAgentModel: null,
    pluginId: _pluginId,
  );
}

class _SourcedPlugin(final String pluginId) extends FakeBridgePlugin {
  @override
  String get id => pluginId;
}
