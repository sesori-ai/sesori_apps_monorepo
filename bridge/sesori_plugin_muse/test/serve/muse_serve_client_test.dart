import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:muse_plugin/src/muse_binary.dart";
import "package:muse_plugin/src/serve/models/muse_serve_events.dart";
import "package:muse_plugin/src/serve/models/muse_serve_protocol.dart";
import "package:muse_plugin/src/serve/muse_serve_client.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:test/test.dart";

import "../fixtures/muse_serve_fixtures.dart";

final RegExp _uuidV7 = RegExp(r"^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$");

void main() {
  late FakeAcpProcess process;
  late MuseServeClient client;

  setUp(() async {
    process = FakeAcpProcess();
    client = MuseServeClient(
      rpc: AcpStdioClient(
        launchSpec: MuseBinary.serveLaunchSpec(binary: "muse", cwd: "/work/repo", environment: const {}),
        processFactory: (_) async => process,
        logTag: "muse-serve-test",
      ),
    );
    await client.connect();
  });

  tearDown(() async {
    await client.dispose(gracefulTimeout: Duration.zero);
    await process.close();
  });

  /// Sends [call], answers its request frame with [result], and returns the
  /// request frame and the call's value.
  Future<(Map<String, dynamic>, T)> roundTrip<T>({required Future<T> Function() call, required Object? result}) async {
    final pending = call();
    await pumpEventQueue();
    final request = process.written.last;
    process.emit({"jsonrpc": "2.0", "id": request["id"], "result": result});
    return (request, await pending);
  }

  test("serve launch runs `muse serve` with session MCP admission on, never workspace trust", () {
    final spec = MuseBinary.serveLaunchSpec(binary: "muse", cwd: "/work/repo", environment: const {"A": "1"});

    expect(spec.args, ["serve"]);
    expect(spec.args.where((arg) => arg.contains("trust")), isEmpty);
    expect(spec.environment, {"A": "1", "MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION": "on"});
  });

  test("initialize requests sessionMcp, refuses user-input dialogs, then sends initialized", () async {
    final (request, result) = await roundTrip(
      call: () => client.initialize(clientVersion: "1.2.3", timeout: const Duration(seconds: 5)),
      result: initializeResult(),
    );

    expect(request["method"], "initialize");
    expect(request["params"], {
      "clientInfo": {"name": "sesori", "version": "1.2.3"},
      "capabilities": {
        "experimentalApi": true,
        "userInputDialogs": false,
        "requestedCapabilities": ["sessionMcp"],
      },
    });
    expect(result.grantedCapabilities, [MuseCapability.sessionMcp, MuseCapability.unknown]);
    expect(process.written.last, {"jsonrpc": "2.0", "method": "initialized"});
  });

  test("startSession admits exactly the given roster", () async {
    final (request, result) = await roundTrip(
      call: () => client.startSession(
        workspaceRoot: "/work/repo",
        mcpServers: const {
          "sesori_bridge": MuseSessionMcpServer(
            transport: MuseMcpTransport.streamableHttp,
            url: "http://127.0.0.1:4000/mcp",
            headers: {"Authorization": "Bearer t"},
          ),
        },
      ),
      result: sessionStartResult(),
    );

    final params = request["params"] as Map<String, dynamic>;
    expect(request["method"], "session/start");
    expect(params["commandId"], matches(_uuidV7));
    expect(params["workspaceRoot"], "/work/repo");
    expect(params["config"], {
      "admitSessionMcpServers": true,
      "mcpServers": {
        "sesori_bridge": {
          "transport": "streamableHttp",
          "url": "http://127.0.0.1:4000/mcp",
          "headers": {"Authorization": "Bearer t"},
        },
      },
    });
    expect(result.session.sessionId, fixtureSessionId);
    expect(result.session.modelId, "test-oai");
    expect(result.admittedSessionMcpServers, ["sesori_bridge"]);
  });

  test("startSession without servers sends no config", () async {
    final (request, _) = await roundTrip(
      call: () => client.startSession(workspaceRoot: "/work/repo", mcpServers: const {}),
      result: sessionStartResult(),
    );

    expect((request["params"] as Map<String, dynamic>).containsKey("config"), isFalse);
  });

  test("resumeSession asks for inline history and parses the items", () async {
    final (request, result) = await roundTrip(
      call: () => client.resumeSession(sessionId: fixtureSessionId, mcpServers: const {}),
      result: sessionResumeResult(),
    );

    final params = request["params"] as Map<String, dynamic>;
    expect(request["method"], "session/resume");
    expect(params["history"], "inline");
    expect(params["sessionId"], fixtureSessionId);
    expect(result.history.mode, MuseHistoryMode.inline);
    final items = result.history.items ?? const <MuseItem>[];
    expect(items.map((item) => item.kind), [
      MuseItemKind.userMessage,
      MuseItemKind.toolCall,
      MuseItemKind.agentMessage,
      MuseItemKind.unknown,
    ]);
    final toolCall = items[1];
    expect(toolCall.tool, "mcp__sesori_bridge__list_tasks");
    expect(toolCall.args, "{}");
    expect(toolCall.visibleOutput, "TASKS: alpha-task, beta-task");
    expect(toolCall.status, MuseItemStatus.completed);
    expect(items[2].text, "Tasks: alpha-task, beta-task");
  });

  test("readSession asks for the items and parses them", () async {
    final (request, result) = await roundTrip(
      call: () => client.readSession(sessionId: fixtureSessionId),
      result: sessionReadResult(),
    );

    expect(request["method"], "session/read");
    expect(request["params"], {"sessionId": fixtureSessionId, "excludeItems": false});
    expect(result.session.name, "vivid-umbra");
    expect(result.history.items?.single.text, "/compact");
  });

  test("listSessions filters by workspace, pages, and reads each session's name", () async {
    final (request, result) = await roundTrip(
      call: () => client.listSessions(workspaceRoot: "/work/repo", cursor: "cursor-1"),
      result: sessionListResult(),
    );

    expect(request["method"], "session/list");
    expect(request["params"], {"workspaceRoot": "/work/repo", "cursor": "cursor-1"});
    expect(result.nextCursor, "cursor-2");
    final listed = result.sessions.single;
    expect(listed.sessionId, fixtureSessionId);
    expect(listed.workspaceRoot, "/work/repo");
    expect(listed.name, "vivid-umbra");
    expect(listed.updatedAt, "2026-12-12T20:46:50.465837Z");
  });

  test("startTurn sends text and image parts and returns the authoritative turn id", () async {
    final (request, result) = await roundTrip(
      call: () => client.startTurn(
        sessionId: fixtureSessionId,
        input: const [
          MuseTurnInputPart.text(text: "describe this"),
          MuseTurnInputPart.image(base64Data: "iVBORw0KGgo=", mediaType: "image/png"),
        ],
      ),
      result: turnStartResult(),
    );

    final params = request["params"] as Map<String, dynamic>;
    expect(params["input"], [
      {"type": "text", "text": "describe this"},
      {"type": "image", "base64Data": "iVBORw0KGgo=", "mediaType": "image/png"},
    ]);
    expect(result.turnId, fixtureTurnId);
  });

  test("listModels parses effort variants and maps unknown efforts", () async {
    final (request, result) = await roundTrip(
      call: () => client.listModels(sessionId: null),
      result: modelListResult(),
    );

    expect(request["method"], "model/list");
    expect(request["params"], <String, dynamic>{});
    final model = result.models.single;
    expect(model.modelId, "test-oai");
    expect(model.displayLabel, "9router test-oai");
    expect(model.isDefault, isTrue);
    expect(model.defaultReasoningEffort, MuseReasoningEffort.high);
    expect(model.variants, [
      MuseReasoningEffort.minimal,
      MuseReasoningEffort.low,
      MuseReasoningEffort.medium,
      MuseReasoningEffort.high,
      MuseReasoningEffort.xhigh,
      MuseReasoningEffort.unknown,
    ]);
  });

  test("listModels keeps a model whose effort variants are unknown", () async {
    final (_, result) = await roundTrip(
      call: () => client.listModels(sessionId: null),
      result: modelListResultWithUnknownVariants(),
    );

    expect(result.models.map((model) => model.modelId), ["test-oai", "opaque"]);
    expect(result.models.first.variants, hasLength(6));
    expect(result.models.last.variants, isEmpty);
    expect(result.models.last.isActive, isTrue);
  });

  test("model and effort changes carry fresh command ids", () async {
    final (modelRequest, _) = await roundTrip(
      call: () => client.setModel(sessionId: fixtureSessionId, modelId: "test-oai"),
      result: const <String, dynamic>{},
    );
    final (effortRequest, _) = await roundTrip(
      call: () => client.setReasoningEffort(sessionId: fixtureSessionId, effort: MuseReasoningEffort.low),
      result: const <String, dynamic>{},
    );

    final modelParams = modelRequest["params"] as Map<String, dynamic>;
    final effortParams = effortRequest["params"] as Map<String, dynamic>;
    expect(modelParams["model"], {"modelId": "test-oai"});
    expect(effortParams["reasoningEffort"], "low");
    expect(modelParams["commandId"], isNot(effortParams["commandId"]));
  });

  test("interrupt and compact name the session and turn", () async {
    final (interrupt, _) = await roundTrip(
      call: () => client.interruptTurn(sessionId: fixtureSessionId, turnId: fixtureTurnId),
      result: const <String, dynamic>{},
    );
    final (compact, ack) = await roundTrip(
      call: () => client.compact(sessionId: fixtureSessionId, timeout: const Duration(seconds: 5)),
      result: compactAcceptedResult(),
    );

    expect(interrupt["method"], "turn/interrupt");
    expect((interrupt["params"] as Map<String, dynamic>)["turnId"], fixtureTurnId);
    expect(compact["method"], "session/compact");
    expect((compact["params"] as Map<String, dynamic>)["sessionId"], fixtureSessionId);
    expect(ack.status, MuseCompactStatus.accepted);
  });

  test("a compact no-op says why at once", () async {
    final (_, ack) = await roundTrip(
      call: () => client.compact(sessionId: fixtureSessionId, timeout: const Duration(seconds: 5)),
      result: compactNoopResult(),
    );

    expect(ack.status, MuseCompactStatus.noop);
    expect(ack.reason, "no_compactable_history");
  });

  test("a steered compact ack parses as steered", () async {
    final (_, ack) = await roundTrip(
      call: () => client.compact(sessionId: fixtureSessionId, timeout: const Duration(seconds: 5)),
      result: compactSteeredResult(),
    );

    expect(ack.status, MuseCompactStatus.steered);
  });

  test("an admitted compaction that fails ends in a typed compaction item", () async {
    final received = <MuseServeNotification>[];
    final subscription = client.notifications.listen(received.add);
    process.emit({"jsonrpc": "2.0", "method": "item/completed", "params": compactionFailed()});
    await pumpEventQueue();
    await subscription.cancel();

    final item = (received.single as MuseItemNotification).item;
    expect(item.kind, MuseItemKind.compaction);
    expect(item.outcome, MuseCompactionOutcome.failed);
    expect(item.reason, "summarizer_failed");
  });

  test("an approval request parses, and the decision names its current stage", () async {
    final request = MuseApprovalRequestParams.fromJson(approvalRequest());
    expect(request.toolName, "bash");
    expect(request.subject.command, "rm -rf build");
    expect(request.availableChoices.map((choice) => choice.decision), [
      MuseApprovalDecision.approved,
      MuseApprovalDecision.approvedForSession,
      MuseApprovalDecision.denied,
    ]);

    final (decide, _) = await roundTrip(
      call: () => client.decideApproval(request: request, choiceId: "approve"),
      result: const <String, dynamic>{},
    );

    final params = decide["params"] as Map<String, dynamic>;
    expect(decide["method"], "approval/decide");
    expect(params["approvalId"], request.approvalId);
    expect(params["choiceId"], "approve");
    expect(params["requirementId"], {"approvalId": request.approvalId, "sourceIndex": 0});
  });

  test("server requests are acknowledged or refused, never left waiting", () async {
    client.acknowledgeServerRequest(id: 7);
    client.refuseServerRequest(id: 8, method: "userInput/request");
    await pumpEventQueue();

    expect(process.written[process.written.length - 2], {"jsonrpc": "2.0", "id": 7, "result": <String, dynamic>{}});
    expect(process.written.last["id"], 8);
    expect((process.written.last["error"] as Map<String, dynamic>)["code"], -32601);
  });

  test("an unknown approval decision is logged without the choice's label or id", () {
    final logged = StringBuffer();
    final sink = Log.sink;
    Log.sink = logged.write;
    addTearDown(() => Log.sink = sink);

    final choice = MuseApprovalChoice.fromJson({
      "choiceId": "private id",
      "decision": "approvedOnMoon",
      "label": "private label",
    });

    expect(choice.decision, MuseApprovalDecision.unknown);
    expect("$logged", contains("[muse] unknown approval option kind: approvedOnMoon"));
    expect("$logged", isNot(contains("private")));
  });

  test("server requests arrive typed; anything but an approval is unsupported", () async {
    final received = <MuseServeServerRequest>[];
    final subscription = client.serverRequests.listen(received.add);
    process
      ..emit({"jsonrpc": "2.0", "id": 1, "method": "approval/request", "params": approvalRequest()})
      ..emit({"jsonrpc": "2.0", "id": 2, "method": "userInput/request", "params": <String, dynamic>{}})
      ..emit({"jsonrpc": "2.0", "id": 3, "method": "approval/request", "params": <String, dynamic>{}});
    await pumpEventQueue();
    await subscription.cancel();

    expect(received, hasLength(3));
    final approval = received[0];
    expect(approval, isA<MuseApprovalServerRequest>());
    if (approval is MuseApprovalServerRequest) {
      expect(approval.id, 1);
      expect(approval.params.toolName, "bash");
      expect(approval.params.subject.command, "rm -rf build");
      expect(approval.params.availableChoices.map((choice) => choice.decision), [
        MuseApprovalDecision.approved,
        MuseApprovalDecision.approvedForSession,
        MuseApprovalDecision.denied,
      ]);
    }
    expect(received[1], isA<MuseUnsupportedServerRequest>().having((r) => r.method, "method", "userInput/request"));
    expect(received[2], isA<MuseUnsupportedServerRequest>().having((r) => r.id, "id", 3));
  });

  test("notifications arrive typed; unmapped and malformed ones are unknown", () async {
    final received = <MuseServeNotification>[];
    final subscription = client.notifications.listen(received.add);
    for (final (method, params) in [
      ("item/completed", toolCallCompleted()),
      ("item/delta", reasoningDelta()),
      ("turn/completed", turnCompletedLoggedOut()),
      ("session/nameChanged", nameChanged()),
      ("approval/resolved", {"sessionId": fixtureSessionId, "approvalId": "a1", "decision": "approved"}),
      ("session/branchChanged", {"sessionId": fixtureSessionId, "branch": "main"}),
      ("item/delta", {"sessionId": fixtureSessionId}),
      ("session/listChanged", <String, dynamic>{}),
    ]) {
      process.emit({"jsonrpc": "2.0", "method": method, "params": params});
    }
    await pumpEventQueue();
    await subscription.cancel();

    expect(received, hasLength(8));
    expect(
      received[0],
      isA<MuseItemNotification>()
          .having((n) => n.phase, "phase", MuseItemPhase.completed)
          .having((n) => n.item.kind, "kind", MuseItemKind.toolCall)
          .having((n) => n.item.visibleOutput, "output", "TASKS: alpha-task, beta-task"),
    );
    expect(
      received[1],
      isA<MuseItemDeltaNotification>()
          .having((n) => n.params.field, "field", "summary.0")
          .having((n) => n.params.delta, "delta", "**Acknowledging compact context request**"),
    );
    expect(
      received[2],
      isA<MuseTurnCompletedNotification>()
          .having((n) => n.params.turnId, "turnId", fixtureTurnId)
          .having((n) => n.params.terminal, "terminal", MuseTurnTerminal.failed)
          .having((n) => n.params.error?.kind, "error", MuseTurnErrorKind.authRequired),
    );
    expect(received[3], isA<MuseSessionNameChangedNotification>().having((n) => n.name, "name", "flax-mirfak"));
    expect(received[4], isA<MuseApprovalResolvedNotification>().having((n) => n.approvalId, "approvalId", "a1"));
    expect(
      received[5],
      isA<MuseUnknownNotification>()
          .having((n) => n.method, "method", "session/branchChanged")
          .having((n) => n.sessionId, "sessionId", fixtureSessionId),
    );
    expect(
      received[6],
      isA<MuseUnknownNotification>()
          .having((n) => n.method, "method", "item/delta")
          .having((n) => n.sessionId, "sessionId", isNull),
    );
    expect(
      received[7],
      isA<MuseUnknownNotification>()
          .having((n) => n.method, "method", "session/listChanged")
          .having((n) => n.sessionId, "sessionId", isNull),
    );
  });

  test("open enums fall back to unknown", () {
    final odd = MuseTurnCompletedParams.fromJson({
      ...turnCompletedLoggedOut(),
      "terminal": "abandoned",
      "error": {"kind": "newKind", "message": "m", "retryable": true},
    });

    expect(odd.terminal, MuseTurnTerminal.unknown);
    expect(odd.error?.kind, MuseTurnErrorKind.unknown);
  });

  test("a non-object result is a format error", () async {
    final pending = client.listModels(sessionId: null);
    unawaited(pending.then<void>((_) {}, onError: (_) {}));
    await pumpEventQueue();
    process.emit({"jsonrpc": "2.0", "id": process.written.last["id"], "result": null});

    await expectLater(pending, throwsFormatException);
  });
}
