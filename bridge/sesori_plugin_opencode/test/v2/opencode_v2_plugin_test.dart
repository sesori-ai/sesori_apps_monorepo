import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:opencode_plugin/src/open_code_raw_http_client.dart";
import "package:opencode_plugin/src/v2/opencode_v2_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;
import "package:test/test.dart";

import "support/v2_fixtures.dart";

const _sessionId = "session-fixture";
const _directory = "/fixture/project";
const _form = <String, Object?>{
  "id": "form",
  "sessionID": _sessionId,
  "fields": [
    {"type": "integer", "key": "count", "minimum": 1, "maximum": 3},
  ],
};
const _permission = <String, Object?>{
  "id": "permission",
  "sessionID": _sessionId,
  "action": "shell",
  "resources": ["pwd"],
};

Future<T> _next<T extends BridgeSseEvent>({required OpenCodeV2Plugin plugin}) =>
    plugin.events.where((event) => event is T).cast<T>().first.timeout(const Duration(seconds: 5));

void main() {
  late _ServerFixture server;
  late OpenCodeV2Plugin plugin;
  late String scratchRoot;
  setUp(() async {
    final temporary = Directory.systemTemp.createTempSync("opencode-v2-plugin-");
    addTearDown(() => temporary.delete(recursive: true));
    scratchRoot = "${temporary.path}/scratch";
    server = _ServerFixture(
      server: await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
      native: jsonDecodeMap(File("test/v2/fixtures/native_2_0_16.json").readAsStringSync()),
    );
    plugin = OpenCodeV2Plugin(
      serverUrl: server.url,
      password: "fixture",
      scratchRoot: scratchRoot,
      outlivesBridge: false,
      sesoriMcp: null,
      onConnected: () {},
      onDisconnected: () {},
      pathAccess: const AllPathsReadable(),
    );
  });
  tearDown(() async {
    await plugin.dispose();
    await server.close();
  });

  test("says it can't list its commands, which is no failed read", () async {
    await expectLater(
      plugin.restartImpact(),
      throwsA(isA<PluginOperationException>().having((error) => error.isUnsupported, "isUnsupported", isTrue)),
    );
  });

  test("shares initialization and buffers the hydrated baseline for the first listener", () async {
    final snapshotGate = Completer<void>();
    server.snapshotGate = snapshotGate;
    final first = plugin.initialize();
    expect(plugin.initialize(), same(first));
    await server.snapshotEntered.future;
    expect(plugin.currentWorkState, PluginWorkState.unknown);
    expect(server.streams, isEmpty);
    // Folder-less requests name the scratch root, so it exists before them.
    expect(Directory(scratchRoot).existsSync(), isTrue);
    snapshotGate.complete();
    await first;
    await _next<BridgeSseProjectUpdated>(plugin: plugin);
    expect(server.snapshotReads, 1);
    expect(server.streams, hasLength(1));
    expect(plugin.currentWorkState, PluginWorkState.idle);
    expect(plugin.id, "opencode");
    expect((await plugin.getProjects()).single.id, _directory);
    expect((await plugin.getProject(_directory)).directory, _directory);
    expect((await plugin.getSessions(projectId: _directory)).single.id, _sessionId);
    final options = await plugin.getSessionOptions(
      projectId: _directory,
      discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
    );
    expect((options as PluginSessionOptionsDiscoveryObserved).options.agents.single.name, "Build");
    expect(options.options.completeness, PluginSessionOptionsCompleteness.complete);
    expect(options.options.commands.single.name, "compact");
    await plugin.warmUpCommandCatalog();
    expect(await plugin.getQueuedPrompts(sessionId: _sessionId), isEmpty);
    expect(await plugin.cancelQueuedPrompt(sessionId: _sessionId, promptId: "fixture"), isFalse);
  });

  test("serializes enrichment before deltas and recovers after a malformed frame", () async {
    await plugin.initialize();
    final events = <BridgeSseEvent>[];
    final subscription = plugin.events.listen(events.add);
    addTearDown(subscription.cancel);
    final agentGate = Completer<void>();
    server.agentGate = agentGate;
    final delta = _next<BridgeSseMessagePartDelta>(plugin: plugin);
    await server.emit(
      type: "session.step.started",
      data: {
        "assistantMessageID": "assistant",
        "agent": "build",
        "model": {"id": "model", "providerID": "provider"},
        "started": 1,
      },
    );
    await server.agentEntered.future;
    await server.raw(data: "{malformed fixture");
    await server.emit(
      type: "session.text.delta",
      data: {"assistantMessageID": "assistant", "ordinal": 0, "delta": "Fixture"},
    );
    expect(events.whereType<BridgeSseMessagePartDelta>(), isEmpty);
    agentGate.complete();
    expect((await delta).delta, "Fixture");
    expect(events.whereType<BridgeSseMessageUpdated>().single.info.agent, "Build");
    expect(
      events.indexWhere((event) => event is BridgeSseMessageUpdated),
      lessThan(events.indexWhere((event) => event is BridgeSseMessagePartDelta)),
    );
  });

  test("reports every step's agent and model", () async {
    await plugin.initialize();
    final events = <BridgeSseEvent>[];
    final subscription = plugin.events.listen(events.add);
    addTearDown(subscription.cancel);
    final steps = [
      ("first", "model-a", null),
      ("second", "model-a", null),
      ("third", "model-b", "high"),
    ];
    final lastStep = plugin.events
        .where((event) => event is BridgeSseMessageUpdated && event.info.id == "third")
        .first
        .timeout(const Duration(seconds: 5));
    for (final (assistantId, modelId, variant) in steps) {
      await server.emit(
        type: "session.step.started",
        data: {
          "assistantMessageID": assistantId,
          "agent": "build",
          "model": {"id": modelId, "providerID": "provider", "variant": ?variant},
          "started": 1,
        },
      );
    }
    await lastStep;
    await pumpEventQueue();
    final reported = events.whereType<BridgeSseSessionPromptDefaultsChanged>().toList();
    expect(reported.map((event) => event.sessionID), [_sessionId, _sessionId, _sessionId]);
    expect(reported.map((event) => event.agent), ["Build", "Build", "Build"]);
    expect(reported.map((event) => event.model), [
      const PluginAgentModel(providerID: "provider", modelID: "model-a", variant: null),
      const PluginAgentModel(providerID: "provider", modelID: "model-a", variant: null),
      const PluginAgentModel(providerID: "provider", modelID: "model-b", variant: "high"),
    ]);
  });

  test("reads the session's selected agent and model", () async {
    await plugin.initialize();
    server.session = {
      ...v2SessionFixture,
      "agent": "build",
      "model": {"id": "deepseek-flash", "providerID": "deepseek", "variant": "max"},
    };
    final selection = await plugin.getSessionSelection(sessionId: _sessionId);
    expect(selection?.agent, "Build");
    expect(selection?.model, const PluginAgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: "max"));
  });

  test("cold-start failure is observable and first-connect recovery restores trust", () async {
    server.failFirstSnapshot = true;
    final snapshotGate = Completer<void>();
    server.snapshotGate = snapshotGate;
    await expectLater(plugin.initialize(), throwsA(isA<PluginOperationException>()));
    await server.secondSnapshotEntered.future.timeout(const Duration(seconds: 5));
    expect(plugin.currentWorkState, PluginWorkState.unknown);
    final recovered = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
    snapshotGate.complete();
    await recovered.timeout(const Duration(seconds: 5));
    expect(server.streams, hasLength(1));
  });

  test("reconnect refresh holds new frames until the complete snapshot replaces state", () async {
    await plugin.initialize();
    final snapshotGate = Completer<void>();
    server.snapshotGate = snapshotGate;
    final events = <BridgeSseEvent>[];
    final subscription = plugin.events.listen(events.add);
    addTearDown(subscription.cancel);
    final delta = _next<BridgeSseMessagePartDelta>(plugin: plugin);
    await server.streams.single.close();
    await server.secondSnapshotEntered.future.timeout(const Duration(seconds: 5));
    expect(plugin.currentWorkState, PluginWorkState.unknown);
    await server.emit(
      type: "session.text.delta",
      data: {"assistantMessageID": "assistant", "ordinal": 0, "delta": "After refresh"},
    );
    expect(events.whereType<BridgeSseMessagePartDelta>(), isEmpty);
    snapshotGate.complete();
    expect((await delta).delta, "After refresh");
    expect(plugin.currentWorkState, PluginWorkState.idle);
  });

  test("reconnect settles a turn that ended while the stream was down", () async {
    server.active = {_sessionId};
    await plugin.initialize();
    expect(plugin.currentWorkState, PluginWorkState.busy);
    final idle = _next<BridgeSseSessionIdle>(plugin: plugin);
    server.active = {};
    await server.streams.single.close();
    expect((await idle).sessionID, _sessionId);
    expect(plugin.currentWorkState, PluginWorkState.idle);
  });

  test("disposal during enrichment drops late publication and closes the event stream", () async {
    await plugin.initialize();
    final events = <BridgeSseEvent>[];
    final closed = Completer<void>();
    plugin.events.listen(events.add, onDone: closed.complete);
    final agentGate = Completer<void>();
    server.agentGate = agentGate;
    await server.emit(
      type: "session.step.started",
      data: {
        "assistantMessageID": "assistant",
        "agent": "build",
        "model": {"id": "model", "providerID": "provider"},
        "started": 1,
      },
    );
    await server.agentEntered.future;
    server.allowClosedResponse = true;
    await plugin.dispose();
    await closed.future;
    agentGate.complete();
    await server.agentAnswered.future;
    await pumpEventQueue();
    expect(events.whereType<BridgeSseMessageUpdated>(), isEmpty);
  });

  test("correlates prompt delivery and history without resurrecting busy on a late ACK", () async {
    await plugin.initialize();
    final promptGate = Completer<void>();
    server.promptGate = promptGate;
    final sending = plugin.sendPrompt(
      accountId: null,
      origin: PluginPromptOrigin.user,
      sessionId: _sessionId,
      promptId: "fixture-prompt",
      parts: const [PluginPromptPart.text(text: "Fixture")],
      variant: null,
      fastMode: false,
      agent: null,
      model: null,
    );
    await server.promptEntered.future;
    final nativeId = (server.promptBody ?? fail("expected a prompt body"))["id"] as String;
    expect(nativeId, matches(RegExp(r"^msg_[0-9a-f]{12}[0-9A-Za-z]{14}_sesori_fixture-prompt$")));
    final busy = plugin.workState.firstWhere((state) => state == PluginWorkState.busy);
    await server.emit(type: "session.execution.started", data: {});
    await busy;
    final echo = _next<BridgeSseMessageUpdated>(plugin: plugin);
    await server.emit(type: "session.inbox.delivered", data: {"inboxID": nativeId});
    expect(((await echo).info as PluginMessageUser).promptId, "fixture-prompt");
    final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
    await server.emit(type: "session.execution.succeeded", data: {});
    await idle;
    promptGate.complete();
    await sending;
    expect(plugin.currentWorkState, PluginWorkState.idle);
    final history = await plugin.getSessionMessages(_sessionId);
    expect((history.single.info as PluginMessageUser).promptId, "fixture-prompt");
    server.failHistory = true;
    await expectLater(
      plugin.getSessionMessages(_sessionId),
      throwsA(isA<PluginOperationException>().having((e) => e.statusCode, "status", 503)),
    );
  });

  test("shows a delivered sub-agent report as the same finished sub-agent step live and in history", () async {
    await plugin.initialize();
    server.message = {
      "type": "synthetic",
      "id": "msg_report",
      "time": {"created": 3},
      "text": '<subagent sessionID="ses_child" state="completed" description="probe child">\nCHILD-DONE\n</subagent>',
      "description": "probe child",
      "metadata": {"source": "subagent", "childID": "ses_child", "agent": "General", "state": "completed"},
    };
    final live = _next<BridgeSseMessagePartUpdated>(plugin: plugin);
    await server.emit(type: "session.inbox.delivered", data: {"inboxID": "msg_report"});
    final part = (await live).part as PluginMessagePartSubtask;
    expect(part.childSessionID, "ses_child");
    expect((part.taskState ?? fail("expected a task state")).output, "CHILD-DONE");
    final history = await plugin.getSessionMessages(_sessionId);
    expect(history.single.parts.single, part);
  });

  test("compactSession compacts a quiet session natively and refuses a running one", () async {
    await plugin.initialize();
    expect(
      await plugin.compactSession(accountId: null, sessionId: _sessionId, promptId: "compact-1"),
      PluginCompactionResult.accepted,
    );
    expect(server.compactBody, isNotNull);
    server.compactBody = null;
    server.active = {_sessionId};
    expect(
      await plugin.compactSession(accountId: null, sessionId: _sessionId, promptId: "compact-busy"),
      PluginCompactionResult.sessionBusy,
    );
    expect(server.compactBody, isNull);
  });

  test("an Anthropic session caches for 5 minutes and another provider is unknown", () async {
    await plugin.initialize();
    expect(await plugin.getPromptCacheLife(sessionId: _sessionId), isNull);
    server.session = {
      ...v2SessionFixture,
      "model": {"id": "claude-sonnet-4-6", "providerID": "anthropic", "variant": "default"},
    };
    expect(await plugin.getPromptCacheLife(sessionId: _sessionId), const Duration(minutes: 5));
  });

  test("compactSession refuses a session waiting for an answer", () async {
    server.forms = [_form];
    await plugin.initialize();
    expect(
      await plugin.compactSession(accountId: null, sessionId: _sessionId, promptId: "compact-1"),
      PluginCompactionResult.sessionBusy,
    );
    expect(server.compactBody, isNull);
  });

  test("successful input replies update work state; a rejected write retains constraints", () async {
    server.forms = [_form];
    server.permissions = [_permission];
    await plugin.initialize();
    expect(plugin.currentWorkState, PluginWorkState.busy);
    expect(await plugin.getPendingQuestions(sessionId: _sessionId), hasLength(1));
    expect(await plugin.getPendingPermissions(sessionId: _sessionId), hasLength(1));
    server.failReplies = true;
    await expectLater(
      plugin.replyToQuestion(
        questionId: "form",
        sessionId: _sessionId,
        answers: [
          ["2"],
        ],
      ),
      throwsA(isA<PluginOperationException>()),
    );
    expect(await plugin.getPendingQuestions(sessionId: _sessionId), hasLength(1));
    server.failReplies = false;
    await plugin.replyToQuestion(
      questionId: "form",
      sessionId: _sessionId,
      answers: [
        ["2"],
      ],
    );
    expect(server.replyBody, {
      "answer": {"count": 2},
    });
    expect(await plugin.getPendingQuestions(sessionId: _sessionId), isEmpty);
    expect(plugin.currentWorkState, PluginWorkState.busy);
    await plugin.replyToPermission(requestId: "permission", sessionId: _sessionId, reply: PluginPermissionReply.once);
    expect(plugin.currentWorkState, PluginWorkState.idle);
  });

  test("a known folder deleted from disk keeps live events flowing for other sessions", () async {
    server.missingDirectory = "/fixture/deleted";
    server.permissions = [_permission];
    await plugin.initialize();
    expect(await plugin.getPendingPermissions(sessionId: _sessionId), hasLength(1));
    final delta = _next<BridgeSseMessagePartDelta>(plugin: plugin);
    await server.emit(
      type: "session.text.delta",
      data: {"assistantMessageID": "assistant", "ordinal": 0, "delta": "Still live"},
    );
    expect((await delta).delta, "Still live");
    expect(server.streams, hasLength(1));
  });

  test("a folder OpenCode is still loading accepts a model it offers", () async {
    server.folderLoaded = false;
    await plugin.createSession(
      accountId: null,
      origin: PluginPromptOrigin.user,
      directory: _directory,
      parentSessionId: null,
      parts: const [],
      userVisibleText: null,
      variant: null,
      fastMode: false,
      agent: null,
      model: (providerID: "opencode", modelID: "mimo-v2.6-flash-free"),
    );
    expect(server.createBody?["model"], containsPair("id", "mimo-v2.6-flash-free"));
  });

  test("options for a folder OpenCode is still loading include its providers and agents", () async {
    server.folderLoaded = false;
    final options = await plugin.getSessionOptions(
      projectId: _directory,
      discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
    );
    expect((options as PluginSessionOptionsDiscoveryObserved).options.agents.single.name, "Build");
    expect(options.options.providers.providers.single.models.single.id, "mimo-v2.6-flash-free");
  });

  test("cold start asks many loaded folders for pending input without exceeding the socket cap", () async {
    server.extraDirectories = [for (var index = 0; index < 20; index++) "/fixture/folder-$index"];
    final pendingInputGate = Completer<void>();
    server.pendingInputGate = pendingInputGate;
    final initializing = plugin.initialize();
    await server.pendingInputSaturated.future.timeout(const Duration(seconds: 5));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(server.maxPendingInputInFlight, openCodeMaxConnectionsPerHost);
    pendingInputGate.complete();
    await initializing;
    expect(plugin.currentWorkState, PluginWorkState.idle);
  });

  test("managed interruption waits for native settlement rather than the interrupt ACK", () async {
    await plugin.initialize();
    final busy = plugin.workState.firstWhere((state) => state == PluginWorkState.busy);
    await server.emit(type: "session.execution.started", data: {});
    await busy;
    var settled = false;
    final stopping = plugin.interruptActiveWork(budget: const Duration(seconds: 5)).then((ids) {
      settled = true;
      return ids;
    });
    await server.interrupted.future;
    await pumpEventQueue();
    expect(settled, isFalse);
    await server.emit(type: "session.execution.succeeded", data: {});
    expect(await stopping, {_sessionId});
  });
}

class _ServerFixture({required final HttpServer server, required final Map<String, dynamic> native}) {
  Map<String, dynamic> session = v2SessionFixture;
  late final StreamSubscription<HttpRequest> _subscription;
  final streams = <HttpResponse>[];
  final snapshotEntered = Completer<void>();
  final secondSnapshotEntered = Completer<void>();
  final agentEntered = Completer<void>();
  final agentAnswered = Completer<void>();
  final promptEntered = Completer<void>();
  final interrupted = Completer<void>();
  final pendingInputSaturated = Completer<void>();
  Completer<void>? snapshotGate;
  Completer<void>? pendingInputGate;
  int pendingInputInFlight = 0;
  int maxPendingInputInFlight = 0;
  List<String> extraDirectories = [];
  Completer<void>? agentGate;
  Completer<void>? promptGate;
  int snapshotReads = 0;
  bool failFirstSnapshot = false;
  bool failHistory = false;
  bool failReplies = false;
  bool allowClosedResponse = false;
  String? missingDirectory;
  // While OpenCode loads a folder, its provider and agent routes answer empty;
  // only the model routes wait for the load to finish.
  bool folderLoaded = true;
  List<Map<String, Object?>> forms = [];
  List<Map<String, Object?>> permissions = [];
  Set<String> active = {};
  Map<String, dynamic>? promptBody;
  Map<String, dynamic>? replyBody;
  Map<String, dynamic>? createBody;
  Map<String, dynamic>? compactBody;
  // A stored message other than the prompt echo, served by the message routes.
  Map<String, Object?>? message;

  this {
    _subscription = server.listen(_handle);
  }
  String get url => "http://127.0.0.1:${server.port}";
  Map<String, Object?> get user {
    final body = promptBody ?? fail("no prompt was sent");
    return {
      "id": body["id"],
      "type": "user",
      "text": body["text"],
      "time": {"created": 1},
    };
  }

  Future<void> raw({required String data}) async {
    streams.last.write("data: $data\n\n");
    await streams.last.flush();
  }

  Future<void> emit({required String type, required Map<String, Object?> data}) => raw(
    data: jsonEncode({
      "id": "evt_fixture",
      "created": 2,
      "type": type,
      "location": {"directory": _directory},
      "data": {"sessionID": _sessionId, ...data},
    }),
  );

  Future<void> _handle(HttpRequest request) async {
    final path = request.uri.path;
    try {
      expect(
        request.headers.value(HttpHeaders.authorizationHeader),
        "Basic ${base64Encode(utf8.encode("opencode:fixture"))}",
      );
      request.response.headers.contentType = ContentType.json;
      if (path == "/api/event") {
        request.response.headers.set(HttpHeaders.contentTypeHeader, "text/event-stream");
        request.response.bufferOutput = false;
        streams.add(request.response);
        request.response.write(": fixture\n\n");
        await request.response.flush();
        return;
      }
      if (path == "/api/session" && request.method == "GET") {
        if (++snapshotReads == 1) snapshotEntered.complete();
        if (snapshotReads == 2) secondSnapshotEntered.complete();
        if (snapshotReads == 1 && failFirstSnapshot) {
          request.response.statusCode = 503;
          await request.response.close();
          return;
        }
        await snapshotGate?.future;
      }
      if (path == "/api/agent") {
        if (!agentEntered.isCompleted) agentEntered.complete();
        await agentGate?.future;
      }
      if (path == "/api/form" || path == "/api/permission/request") {
        maxPendingInputInFlight = max(maxPendingInputInFlight, ++pendingInputInFlight);
        if (pendingInputInFlight == openCodeMaxConnectionsPerHost && !pendingInputSaturated.isCompleted) {
          pendingInputSaturated.complete();
        }
        await pendingInputGate?.future;
        pendingInputInFlight--;
      }
      if (missingDirectory != null &&
          (path == "/api/form" || path == "/api/permission/request") &&
          request.uri.queryParameters["location[directory]"] == missingDirectory) {
        request.response.statusCode = 404;
        request.response.write(jsonEncode({"_tag": "LocationNotFoundError", "message": "Location not found"}));
      } else if (path == "/api/session" && request.method == "POST") {
        createBody = jsonDecodeMap(await utf8.decoder.bind(request).join());
        request.response.write(jsonEncode({"data": v2SessionFixture}));
      } else if (path.endsWith("/prompt")) {
        final body = jsonDecodeMap(await utf8.decoder.bind(request).join());
        promptBody = body;
        promptEntered.complete();
        await promptGate?.future;
        request.response.write(
          jsonEncode({
            "data": {
              "id": body["id"],
              "sessionID": _sessionId,
              "time": {"created": 1},
              "delivery": "queue",
              "payload": {"text": body["text"]},
            },
          }),
        );
      } else if (path.endsWith("/compact")) {
        final body = jsonDecodeMap(await utf8.decoder.bind(request).join());
        compactBody = body;
        request.response.write(
          jsonEncode({
            "data": {
              "id": body["id"],
              "sessionID": _sessionId,
              "time": {"created": 1},
              "delivery": "queue",
              "payload": <String, Object?>{},
            },
          }),
        );
      } else if (path.endsWith("/reply")) {
        replyBody = jsonDecodeMap(await utf8.decoder.bind(request).join());
        request.response.statusCode = failReplies ? 409 : 204;
      } else if (path.endsWith("/interrupt")) {
        request.response.write('{"interrupted":true}');
        interrupted.complete();
      } else if (path.contains("/message") && failHistory) {
        request.response.statusCode = 503;
      } else {
        final Object body = switch (path) {
          "/api/info" => {
            "version": native["version"],
            "pid": 1,
            "urls": <String>[],
            "paths": {"tmp": "/fixture/tmp"},
          },
          "/api/project" => [native["project"]],
          "/api/location" => v2LocationFixture,
          "/api/debug/location" => [
            {"directory": _directory},
            if (missingDirectory case final directory?) {"directory": directory},
            for (final directory in extraDirectories) {"directory": directory},
          ],
          "/api/session" => {
            "data": [
              v2SessionFixture,
              if (missingDirectory case final directory?)
                {
                  ...v2SessionFixture,
                  "id": "session-deleted",
                  "location": {"directory": directory},
                },
              for (final (index, directory) in extraDirectories.indexed)
                {
                  ...v2SessionFixture,
                  "id": "session-extra-$index",
                  "location": {"directory": directory},
                },
            ],
            "cursor": {"next": null},
          },
          "/api/session/active" => {
            "data": {
              for (final id in active) id: {"type": "busy"},
            },
          },
          "/api/session/$_sessionId" => {"data": session},
          "/api/agent" => {
            "data": [if (folderLoaded) native["agent"]],
          },
          // OpenCode lists its plugins only once they all loaded, and the
          // models of a folder it is still loading in part.
          "/api/plugin" => {
            "data": [
              if (folderLoaded) {"id": "fixture.plugin"},
            ],
          },
          "/api/model" => {
            "data": [
              if (folderLoaded) native["model"] else {...native["model"] as Map<String, dynamic>, "id": "other-model"},
            ],
          },
          "/api/provider" => {
            "data": [if (folderLoaded) native["provider"]],
          },
          "/api/model/default" => {"data": native["model"]},
          "/api/form" => {"data": forms},
          "/api/permission/request" => {"data": permissions},
          "/api/session/$_sessionId/message" => {
            "data": [
              if (!request.uri.queryParameters.containsKey("type")) ...[
                if (promptBody != null) user,
                ?message,
              ],
            ],
            "cursor": {"next": null},
          },
          _ when path.startsWith("/api/session/$_sessionId/message/") => {"data": message ?? user},
          _ => {"data": <Object?>[]},
        };
        request.response.write(jsonEncode(body));
        if (path == "/api/plugin") folderLoaded = true;
      }
      await request.response.close();
    } on IOException {
      if (!allowClosedResponse) rethrow; // The disposal test deliberately closes this client's in-flight response.
    } finally {
      if (path == "/api/agent" && !agentAnswered.isCompleted) agentAnswered.complete();
    }
  }

  Future<void> close() async {
    for (final gate in [snapshotGate, agentGate, promptGate, pendingInputGate]) {
      if (gate != null && !gate.isCompleted) gate.complete();
    }
    await server.close(force: true);
    await _subscription.cancel();
  }
}
