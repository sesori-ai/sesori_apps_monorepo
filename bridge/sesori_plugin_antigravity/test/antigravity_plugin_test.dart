import "dart:async";
import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const _old = "00000000-0000-4000-8000-000000000001";

enum _Auth() {
  personal,
  enterprise,
  failure,
}

class _Input({required final void Function({required Map<String, dynamic> frame}) receive}) extends CapturingIOSink {
  @override
  void add(List<int> bytes) {
    super.add(bytes);
    receive(frame: frames.last);
  }
}

class _Process() implements AcpProcessHandle {
  final out = StreamController<List<int>>();
  final err = StreamController<List<int>>();
  final exit = Completer<int>();
  final requests = StreamController<Map<String, dynamic>>.broadcast();
  final held = <Map<String, dynamic>>[];
  final updates = <Map<String, dynamic>>[];
  final listedSessions = <Map<String, dynamic>>[];

  /// Sessions this CLI cannot read, as 1.5.29 treats a 1.5.2 conversation.
  final unreadableSessions = <String>{};
  _Auth auth = _Auth.personal;
  bool resume = true;
  bool holdPrompts = false;
  String defaultModelId = "default";
  String defaultModelName = "Default";
  String otherModelId = "other";
  String otherModelName = "Other";
  int created = 0;
  int kills = 0;
  bool outTapped = false;
  bool errTapped = false;

  @override
  late final _Input stdin = _Input(receive: _receive);
  @override
  Stream<List<int>> get stdout {
    outTapped = true;
    return out.stream;
  }

  @override
  Stream<List<int>> get stderr {
    errTapped = true;
    return err.stream;
  }

  @override
  Future<int> get exitCode => exit.future;
  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    kills++;
    if (!exit.isCompleted) exit.complete(-15);
    return true;
  }

  void emit({required Map<String, dynamic> frame}) => out.add(utf8.encode("${jsonEncode(frame)}\n"));
  void reply({required Map<String, dynamic> request, required Map<String, dynamic> result}) =>
      emit(frame: {"jsonrpc": "2.0", "id": request["id"], "result": result});

  void _fail({required Map<String, dynamic> request, required int code, required String message}) => emit(
    frame: {
      "jsonrpc": "2.0",
      "id": request["id"],
      "error": {"code": code, "message": message},
    },
  );

  void _receive({required Map<String, dynamic> frame}) {
    requests.add(frame);
    final params = frame["params"] as Map<String, dynamic>? ?? {};
    switch (frame["method"]) {
      case "initialize":
        expect(params["clientInfo"], {
          "name": "zed",
          "title": "Sesori Bridge (Zed compatibility)",
          "version": bridgeVersion,
        });
        if (auth == _Auth.failure) {
          emit(
            frame: {
              "id": frame["id"],
              "error": {"code": -32000, "message": "synthetic failure"},
            },
          );
        } else {
          reply(
            request: frame,
            result: {
              "protocolVersion": 1,
              "authMethods": [
                {"id": auth == _Auth.enterprise ? "enterprise" : "oauth-personal", "name": "Synthetic"},
              ],
              "agentCapabilities": {
                "loadSession": true,
                "sessionCapabilities": {"list": <String, dynamic>{}, if (resume) "resume": <String, dynamic>{}},
              },
            },
          );
        }
      case "authenticate":
        expect(params["methodId"], "oauth-personal");
        reply(request: frame, result: {});
      case "session/new":
        final sessionId = "new-${++created}";
        listedSessions.add({"sessionId": sessionId, "cwd": params["cwd"]});
        reply(
          request: frame,
          result: _catalog(
            session: sessionId,
            current: defaultModelId,
            defaultModelId: defaultModelId,
            defaultModelName: defaultModelName,
            otherModelId: otherModelId,
            otherModelName: otherModelName,
          ),
        );
      case "session/list":
        final cwd = params["cwd"];
        reply(
          request: frame,
          result: {
            "sessions": [
              for (final session in listedSessions)
                if (cwd == null || session["cwd"] == cwd) session,
            ],
          },
        );
      case "session/load" || "session/prompt" when unreadableSessions.contains(params["sessionId"]):
        _fail(request: frame, code: -32002, message: "Session not found: ${params["sessionId"]}");
      case "session/resume" when unreadableSessions.contains(params["sessionId"]):
        _fail(
          request: frame,
          code: -32603,
          message: "Failed to read session ${params["sessionId"]}; retry, or load it with session/load",
        );
      case "session/load":
      case "session/resume":
        for (final update in updates) {
          emit(
            frame: {
              "method": "session/update",
              "params": {"sessionId": params["sessionId"], "update": update},
            },
          );
        }
        reply(
          request: frame,
          result: _catalog(
            session: params["sessionId"] as String,
            current: otherModelId,
            defaultModelId: defaultModelId,
            defaultModelName: defaultModelName,
            otherModelId: otherModelId,
            otherModelName: otherModelName,
          ),
        );
      case "session/set_config_option":
      case "session/set_mode":
        reply(request: frame, result: {});
      case "session/prompt":
        if (holdPrompts) {
          held.add(frame);
        } else {
          reply(request: frame, result: {"stopReason": "end_turn"});
        }
      case "session/cancel":
        for (final pending in held.where((f) => (f["params"] as Map)["sessionId"] == params["sessionId"]).toList()) {
          held.remove(pending);
          reply(request: pending, result: {"stopReason": "cancelled"});
        }
    }
  }

  Future<Map<String, dynamic>> frame({required String method, int after = 0}) async {
    final found = stdin.frames.skip(after).where((f) => f["method"] == method);
    if (found.isNotEmpty) return found.last;
    return await requests.stream.firstWhere((f) => f["method"] == method).timeout(const Duration(seconds: 3));
  }

  Future<void> close() async {
    if (!outTapped) out.stream.listen(null);
    if (!errTapped) err.stream.listen(null);
    await out.close();
    await err.close();
    await requests.close();
  }
}

Map<String, dynamic> _catalog({
  required String session,
  required String current,
  required String defaultModelId,
  required String defaultModelName,
  required String otherModelId,
  required String otherModelName,
}) => {
  "sessionId": session,
  "configOptions": [
    {
      "id": "model",
      "type": "select",
      "currentValue": current,
      "options": [
        {"value": defaultModelId, "name": defaultModelName},
        {"value": otherModelId, "name": otherModelName},
      ],
    },
  ],
};

class _Harness({
  required final Directory directory,
  required final List<_Process> processes,
  required final SesoriMcpAccess? sesoriMcp,
}) {
  Completer<void>? spawnGate;
  final specs = <AcpLaunchSpec>[];
  final events = <BridgeSseEvent>[];
  late final plugin = const AntigravityPluginComposer().compose(
    sesoriMcp: sesoriMcp,
    binary: const AntigravityRuntimeBinary(
      path: "/synthetic/antigravity",
      target: PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
    ),
    profile: AntigravityPreparedProfile(
      geminiHome: directory.path,
      environment: {"GEMINI_CLI_HOME": directory.path, "AGY_CLI_FORCE_FILE_TOKEN_STORAGE": "1"},
    ),
    launchDirectory: "/launch",
    processFactory: (spec) async {
      specs.add(spec);
      await spawnGate?.future;
      return processes[specs.length - 1];
    },
  );
  StreamSubscription<BridgeSseEvent>? subscription;
  Future<void> start() async {
    subscription = plugin.events.listen(events.add);
    expect(await plugin.ensureConnected(), isTrue);
  }

  Future<PluginSession> create() => plugin.createSession(
    accountId: null,
    origin: PluginPromptOrigin.user,
    fastMode: false,
    directory: "/new-cwd",
    parentSessionId: null,
    parts: const [],
    userVisibleText: null,
    model: null,
    variant: null,
    agent: null,
  );
  Future<void> send({
    required String session,
    required ({String providerID, String modelID})? model,
    PluginSessionVariant? variant,
  }) => plugin.sendPrompt(
    accountId: null,
    origin: PluginPromptOrigin.user,
    fastMode: false,
    promptId: "prompt-$session",
    sessionId: session,
    parts: const [PluginPromptPart.text(text: "synthetic")],
    model: model,
    variant: variant,
    agent: null,
  );
  Future<void> close() async {
    await subscription?.cancel();
    await plugin.dispose();
    for (final process in processes) {
      await process.close();
    }
    await directory.delete(recursive: true);
  }
}

Future<_Harness> _harness({required List<_Process> processes, required SesoriMcpAccess? sesoriMcp}) async {
  final harness = _Harness(
    directory: await Directory.systemTemp.createTemp("antigravity-composed-"),
    processes: processes,
    sesoriMcp: sesoriMcp,
  );
  addTearDown(harness.close);
  return harness;
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void _question({required _Process process, required String session, required String id}) => process.emit(
  frame: {
    "jsonrpc": "2.0",
    "id": id,
    "method": "session/request_permission",
    "params": {
      "sessionId": session,
      "toolCall": {"toolCallId": "interaction_$id", "title": "Synthetic?", "kind": "other"},
      "options": [
        {"optionId": "yes-id", "name": "Exact label", "kind": "allow_once"},
        {"optionId": "no-id", "name": "Other label", "kind": "reject_once"},
      ],
    },
  },
);

void main() {
  group("Sesori's MCP server", () {
    Map<dynamic, dynamic> sessionNewFor({required _Process process, required String cwd}) =>
        process.stdin.frames.singleWhere(
              (frame) => frame["method"] == "session/new" && (frame["params"] as Map)["cwd"] == cwd,
            )["params"]
            as Map;

    test("a session gets the server and names it eager, so no lazy config read asks first", () async {
      final process = _Process();
      final h = await _harness(processes: [process], sesoriMcp: RecordingSesoriMcpAccess(enabled: true));
      await h.start();
      await h.create();

      final params = sessionNewFor(process: process, cwd: "/new-cwd");
      expect(params["mcpServers"], [
        {
          "type": "http",
          "name": sesoriMcpServerName,
          "url": RecordingSesoriMcpAccess.url,
          "headers": [
            {"name": "Authorization", "value": "Bearer token-1"},
          ],
        },
      ]);
      expect(params["_meta"], {
        "antigravity": {
          "eagerMcpServers": [sesoriMcpServerName],
        },
      });
    });

    test("the hidden catalog discovery session gets neither the server nor the meta", () async {
      final process = _Process();
      final h = await _harness(processes: [process], sesoriMcp: RecordingSesoriMcpAccess(enabled: true));
      await h.plugin.getProviders(projectId: "/launch");

      final params = sessionNewFor(process: process, cwd: "${h.directory.path}/discovery");
      expect(params["mcpServers"], isEmpty);
      expect(params.containsKey("_meta"), isFalse);
    });

    test("with agent tools off, a session gets no server and the eager name stays harmless", () async {
      final process = _Process();
      final h = await _harness(processes: [process], sesoriMcp: RecordingSesoriMcpAccess(enabled: false));
      await h.start();
      await h.create();

      final params = sessionNewFor(process: process, cwd: "/new-cwd");
      expect(params["mcpServers"], isEmpty);
      // Antigravity skips an eager name missing from `mcpServers` (checked live).
      expect(params["_meta"], {
        "antigravity": {
          "eagerMcpServers": [sesoriMcpServerName],
        },
      });
    });
  });

  test("cold provider discovery failures are surfaced instead of returning an empty catalog", () async {
    final process = _Process()..auth = _Auth.failure;
    final h = await _harness(processes: [process], sesoriMcp: null);
    await expectLater(
      h.plugin.getProviders(projectId: "/launch"),
      throwsA(isA<PluginOperationException>().having((error) => error.operation, "operation", "getProviders")),
    );
    expect(process.created, 0);
  });

  test("cold discovery resumes the stable reserved session reported by ACP", () async {
    final process = _Process();
    final h = await _harness(processes: [process], sesoriMcp: null);
    final reservedDirectory = "${h.directory.path}/discovery";
    process.listedSessions.addAll([
      {"sessionId": "z", "cwd": reservedDirectory},
      {"sessionId": "real", "cwd": "/real-project"},
      {"sessionId": "a", "cwd": reservedDirectory},
    ]);
    final providers = await h.plugin.getProviders(projectId: "/launch");
    expect(providers.providers.single.models, hasLength(2));
    expect(providers.providers.single.defaultModelID, isNull);
    expect(process.created, 0);
    final resumed = process.stdin.frames.singleWhere((frame) => frame["method"] == "session/resume");
    expect((resumed["params"] as Map)["sessionId"], "a");
    expect((resumed["params"] as Map)["cwd"], reservedDirectory);
    expect(process.stdin.frames.where((frame) => frame["method"] == "session/prompt"), isEmpty);
    final beforeList = process.stdin.frames.length;
    final visible = await h.plugin.listAllSessions(knownDirectories: const {"/real-project"});
    expect(visible.map((session) => session.id), ["real"]);
    final lists = process.stdin.frames.skip(beforeList).where((frame) => frame["method"] == "session/list");
    expect(
      lists.map((frame) => frame["params"]),
      [<String, dynamic>{}],
      reason: "agy's unfiltered list covers every directory, so no per-directory scan follows",
    );
  });

  test("cold options use one hidden no-prompt discovery session and refresh resumes it", () async {
    final process = _Process();
    final h = await _harness(processes: [process], sesoriMcp: null);
    final providers = await h.plugin.getProviders(projectId: "/launch");
    expect(providers.providers.single.defaultModelID, "default");
    expect((await h.plugin.getAgents(projectId: "/launch")).single.name, "antigravity");
    expect(h.specs, hasLength(1));
    expect(process.created, 1);
    final discoveryNew = process.stdin.frames.singleWhere((frame) => frame["method"] == "session/new");
    expect(
      (discoveryNew["params"] as Map)["cwd"],
      "${h.directory.path}/discovery",
    );
    expect(process.stdin.frames.where((frame) => frame["method"] == "session/prompt"), isEmpty);
    await h.start();
    final session = await h.create();
    expect(session.id, "new-2");
    expect((await h.plugin.getProviders(projectId: "/launch")).providers.single.defaultModelID, "default");
    final beforeStale = process.stdin.frames.length;
    await expectLater(
      h.send(session: session.id, model: (providerID: "antigravity", modelID: "stale")),
      throwsA(isA<PluginStaleOptionsException>().having((error) => error.operation, "operation", "sendPrompt")),
    );
    await expectLater(
      h.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "stale-command",
        sessionId: session.id,
        command: "synthetic",
        arguments: "",
        userVisibleArguments: null,
        model: (providerID: "antigravity", modelID: "stale"),
        variant: null,
        agent: null,
      ),
      throwsA(isA<PluginStaleOptionsException>().having((error) => error.operation, "operation", "sendCommand")),
    );
    expect(process.stdin.frames, hasLength(beforeStale), reason: "Stale selections never enter the ACP turn queue");
    await h.send(session: session.id, model: (providerID: "antigravity", modelID: "other"));
    await process.frame(method: "session/prompt");
    final writes = process.stdin.frames
        .where((f) => f["method"] == "session/set_config_option" || f["method"] == "session/set_mode")
        .toList();
    expect((writes.last["params"] as Map)["modeId"], "default");
    expect((writes[writes.length - 2]["params"] as Map)["value"], "other");
    process.emit(
      frame: {
        "method": "session/update",
        "params": {
          "sessionId": session.id,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "selected output"},
          },
        },
      },
    );
    await _settle();
    final assistant = h.events.whereType<BridgeSseMessageUpdated>().last.info as PluginMessageAssistant;
    expect((assistant.modelID, assistant.providerID), ("other", AntigravityIdentity.pluginId));
    expect(h.specs.single.includeParentEnvironment, isFalse);
    expect(h.specs.single.environment["GEMINI_CLI_HOME"], h.directory.path);
    final visible = await h.plugin.listAllSessions(knownDirectories: const {"/new-cwd"});
    expect(visible.map((entry) => entry.id), [session.id]);
    expect(
      await h.plugin.getSessions(projectId: "${h.directory.path}/discovery"),
      isEmpty,
    );
    expect(
      (await h.plugin.getSessions(projectId: "/new-cwd")).map((entry) => entry.id),
      [session.id],
    );
    final beforeRefresh = process.stdin.frames.length;
    expect(
      await h.plugin.getSessionOptions(
        projectId: "/launch",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      ),
      isA<PluginSessionOptionsDiscoveryObserved>(),
    );
    final refreshed = process.stdin.frames.skip(beforeRefresh).where((frame) => frame["method"] == "session/resume");
    expect((refreshed.single["params"] as Map)["sessionId"], "new-1");
    expect(process.created, 2, reason: "Refresh reuses discovery session and real session remains separate");
  });

  test("whitespace-bearing model IDs remain exact in fresh, selected, live and replay attribution", () async {
    final live = _Process()
      ..defaultModelId = " fresh default "
      ..otherModelId = " acknowledged selection ";
    final replay = _Process()
      ..defaultModelId = live.defaultModelId
      ..otherModelId = live.otherModelId;
    final h = await _harness(processes: [live, replay], sesoriMcp: null);
    await h.start();
    final session = await h.create();

    void emitLiveAssistant({required String text}) => live.emit(
      frame: {
        "method": "session/update",
        "params": {
          "sessionId": session.id,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": text},
          },
        },
      },
    );

    emitLiveAssistant(text: "fresh");
    await _settle();
    var assistant = h.events.whereType<BridgeSseMessageUpdated>().last.info as PluginMessageAssistant;
    expect(assistant.modelID, " fresh default ");

    await h.send(
      session: session.id,
      model: (providerID: AntigravityIdentity.pluginId, modelID: " acknowledged selection "),
    );
    await live.frame(method: "session/prompt");
    emitLiveAssistant(text: "selected");
    await _settle();
    assistant = h.events.whereType<BridgeSseMessageUpdated>().last.info as PluginMessageAssistant;
    expect(assistant.modelID, " acknowledged selection ");

    replay.updates.add({
      "sessionUpdate": "agent_message_chunk",
      "content": {"type": "text", "text": "replayed"},
    });
    final history = await h.plugin.getSessionMessages(session.id);
    final replayed = history.where((message) => message.info is PluginMessageAssistant).single.info;
    expect((replayed as PluginMessageAssistant).modelID, " acknowledged selection ");
    expect(replayed.providerID, AntigravityIdentity.pluginId);
  });

  test("exact native variant selection stamps normalized live and replay metadata", () async {
    final live = _Process()
      ..defaultModelId = "gemini-3.7-flash-high"
      ..defaultModelName = "Gemini 3.7 Flash (High)"
      ..otherModelId = "gemini-3.7-flash-low"
      ..otherModelName = "Gemini 3.7 Flash (Low)";
    final replay = _Process()
      ..defaultModelId = live.defaultModelId
      ..defaultModelName = live.defaultModelName
      ..otherModelId = live.otherModelId
      ..otherModelName = live.otherModelName;
    final h = await _harness(processes: [live, replay], sesoriMcp: null);
    final provider = (await h.plugin.getProviders(projectId: "/launch")).providers.single;
    expect(provider.models.single.id, "gemini-3.7-flash");
    expect(provider.models.single.variants, ["high", "low"]);
    await h.start();
    final session = await h.create();

    await h.send(
      session: session.id,
      model: (providerID: AntigravityIdentity.pluginId, modelID: "gemini-3.7-flash"),
      variant: const PluginSessionVariant(id: "low"),
    );
    final selection = await live.frame(method: "session/set_config_option");
    await live.frame(method: "session/prompt");
    expect((selection["params"] as Map)["value"], "gemini-3.7-flash-low");
    live.emit(
      frame: {
        "method": "session/update",
        "params": {
          "sessionId": session.id,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "live variant"},
          },
        },
      },
    );
    await _settle();
    final liveMessage = h.events.whereType<BridgeSseMessageUpdated>().last.info as PluginMessageAssistant;
    expect((liveMessage.modelID, liveMessage.variant), ("gemini-3.7-flash", "low"));

    replay.updates.add({
      "sessionUpdate": "agent_message_chunk",
      "content": {"type": "text", "text": "replayed variant"},
    });
    final history = await h.plugin.getSessionMessages(session.id);
    final replayed = history.where((message) => message.info is PluginMessageAssistant).single.info;
    expect(((replayed as PluginMessageAssistant).modelID, replayed.variant), ("gemini-3.7-flash", "low"));
  });

  group("history Antigravity replays", () {
    test("keeps the prompt after one killed before any output apart", () async {
      final plugin = (await _harness(processes: [_Process()], sesoriMcp: null)).plugin;
      expect(
        await _replayedPrompts(
          plugin: plugin,
          updates: [
            _chunk(role: "user", text: "Run the tests"),
            _chunk(role: "user", text: "Then commit"),
            _chunk(role: "agent", text: "done"),
          ],
        ),
        ["Run the tests", "Then commit"],
      );
    });

    test("keeps the prompt after one killed during a command apart", () async {
      final plugin = (await _harness(processes: [_Process()], sesoriMcp: null)).plugin;
      expect(
        await _replayedPrompts(
          plugin: plugin,
          updates: [
            _chunk(role: "user", text: "Run the tests"),
            _replayedCommand,
            _chunk(role: "user", text: "Then commit"),
            _chunk(role: "agent", text: "done"),
          ],
        ),
        ["Run the tests", "Then commit"],
      );
    });

    // Antigravity 1.5.29 sends one chunk per text and leaves the picture out.
    test("keeps a finished prompt with a picture and a saved file whole", () async {
      final plugin = (await _harness(processes: [_Process()], sesoriMcp: null)).plugin;
      expect(
        await _replayedPrompts(
          plugin: plugin,
          updates: [
            _chunk(role: "user", text: "Run the tests"),
            _chunk(role: "user", text: "Look"),
            _chunk(role: "user", text: 'Attached file "notes.csv": `/tmp/notes.csv`'),
            _chunk(role: "agent", text: "done"),
            _chunk(role: "user", text: "Thanks"),
            _chunk(role: "agent", text: "done"),
          ],
        ),
        ["Run the tests", 'LookAttached file "notes.csv": `/tmp/notes.csv`', "Thanks"],
      );
    });
  });

  test("two sessions and long replay share native normalization without replay events leaking live", () async {
    final live = _Process();
    final replay = _Process();
    final h = await _harness(processes: [live, replay], sesoriMcp: null);
    await h.start();
    final first = await h.create();
    final second = await h.create();
    final update = <String, dynamic>{
      "sessionUpdate": "tool_call",
      "toolCallId": "native",
      "status": "completed",
      "rawInput": {"command": "pwd"},
      "rawOutput": {"stdout": "synthetic-output", "exit_code": 2},
    };
    live.emit(
      frame: {
        "method": "session/update",
        "params": {"sessionId": first.id, "update": update},
      },
    );
    await _settle();
    final liveTool = h.events.whereType<BridgeSseMessagePartUpdated>().last.part;
    for (var turn = 0; turn < 60; turn++) {
      replay.updates.add({
        "sessionUpdate": "user_message_chunk",
        "content": {"type": "text", "text": "question-$turn"},
      });
      replay.updates.add({
        "sessionUpdate": "agent_message_chunk",
        "content": {"type": "text", "text": "answer-$turn"},
      });
    }
    replay.updates.add(update);
    final before = h.events.whereType<BridgeSseMessagePartUpdated>().length;
    final history = await h.plugin.getSessionMessages(second.id);
    expect(history.length, 121);
    final replayAssistant =
        history.where((message) => message.info is PluginMessageAssistant).first.info as PluginMessageAssistant;
    expect((replayAssistant.modelID, replayAssistant.providerID), ("other", AntigravityIdentity.pluginId));
    expect(history.last.parts.last.state, liveTool.state);
    expect(h.events.whereType<BridgeSseMessagePartUpdated>().length, before);
    expect((await h.plugin.getProviders(projectId: "/launch")).providers.single.defaultModelID, "default");
    expect(live.kills, 0);
    expect(replay.kills, 1);
  });

  test(
    "question answer uses exact advertised ID and cancellation/delete clear connection-owned pending state",
    () async {
      final process = _Process();
      final h = await _harness(processes: [process], sesoriMcp: null);
      await h.start();
      final first = await h.create();
      final second = await h.create();
      process.holdPrompts = true;
      await h.send(session: first.id, model: null);
      await process.frame(method: "session/prompt");
      final afterFirst = process.stdin.frames.length;
      await h.send(session: second.id, model: null);
      await process.frame(method: "session/prompt", after: afterFirst);
      _question(process: process, session: first.id, id: "answer");
      await _settle();
      final question = (await h.plugin.getPendingQuestions(sessionId: first.id)).single;
      await h.plugin.replyToQuestion(
        questionId: question.id,
        sessionId: first.id,
        answers: [
          ["Exact label"],
        ],
      );
      expect(process.stdin.frames.last["result"], {
        "outcome": {"outcome": "selected", "optionId": "yes-id"},
      });
      _question(process: process, session: first.id, id: "cancel");
      _question(process: process, session: second.id, id: "delete");
      await _settle();
      await h.plugin.abortSession(
        sessionId: first.id,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      expect(await h.plugin.getPendingQuestions(sessionId: first.id), isEmpty);
      expect(await h.plugin.getPendingQuestions(sessionId: second.id), hasLength(1));
      expect(process.held, hasLength(1));
      await h.plugin.deleteSession(second.id);
      expect(process.held, isEmpty);
      expect(await h.plugin.getPendingQuestions(sessionId: second.id), isEmpty);
      for (final id in ["cancel", "delete"]) {
        expect(process.stdin.frames.singleWhere((f) => f["id"] == id)["result"], {
          "outcome": {"outcome": "cancelled"},
        });
      }
    },
  );

  test("crash clears catalog/pending input; reconnect resumes and global interruption settles held turns", () async {
    final old = _Process();
    final replacement = _Process()..holdPrompts = true;
    final h = await _harness(processes: [old, replacement], sesoriMcp: null);
    await h.start();
    final first = await h.create();
    final second = await h.create();
    _question(process: old, session: first.id, id: "crash");
    await _settle();
    old.exit.complete(17);
    // Drive the existing reset explicitly; this fake does not include the host exit watch.
    await h.plugin.resetConnectionAfterExit();
    expect(await h.plugin.getPendingQuestions(sessionId: first.id), isEmpty);
    final rediscovered = await h.plugin.getProviders(projectId: "/launch");
    expect(rediscovered.providers.single.defaultModelID, "default");
    expect(replacement.stdin.frames.where((f) => f["method"] == "session/new"), hasLength(1));
    await h.send(session: first.id, model: (providerID: "antigravity", modelID: "other"));
    await replacement.frame(method: "session/prompt");
    final resumed = replacement.stdin.frames.where((f) => f["method"] == "session/resume").single;
    expect((resumed["params"] as Map)["sessionId"], first.id);
    final selection = replacement.stdin.frames.where((f) => f["method"] == "session/set_config_option").single;
    expect((selection["params"] as Map)["value"], "other");
    final after = replacement.stdin.frames.length;
    await h.send(session: second.id, model: null);
    await replacement.frame(method: "session/prompt", after: after);
    expect(replacement.held, hasLength(2));
    await h.plugin.interruptActiveWork(budget: const Duration(seconds: 2));
    expect(replacement.held, isEmpty);
    await h.plugin.dispose();
    await h.plugin.dispose();
    expect(replacement.kills, 1);
  });

  group("a conversation from Antigravity 1.5.2", () {
    const reason =
        "Couldn't load this conversation. Try again, or start a new one if it was made with an older Antigravity version.";

    test("fails its history with the reason instead of a bare replay failure", () async {
      final process = _Process()..unreadableSessions.add(_old);
      final h = await _harness(processes: [process], sesoriMcp: null);
      h.plugin.primeSessionDirectory(sessionId: _old, directory: "/known");
      await expectLater(
        h.plugin.getSessionMessages(_old),
        throwsA(isA<PluginSessionUnrestorableException>().having((e) => e.message, "message", reason)),
      );
    });

    for (final resume in [true, false]) {
      test("fails a new message with the reason when ${resume ? 'resume' : 'load'} cannot read it", () async {
        final process = _Process()
          ..resume = resume
          ..unreadableSessions.add(_old);
        final h = await _harness(processes: [process], sesoriMcp: null);
        h.plugin.primeSessionDirectory(sessionId: _old, directory: "/known");
        await h.start();
        await h.send(session: _old, model: null);
        for (var i = 0; i < 200 && h.events.whereType<BridgeSseSessionError>().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(process.stdin.frames.where((f) => f["method"] == "session/prompt"), isEmpty);
        final errors = h.events.whereType<BridgeSseMessageUpdated>().map((e) => e.info).whereType<PluginMessageError>();
        expect(errors.single.errorMessage, reason);
        expect(h.events.whereType<BridgeSseSessionError>().single.sessionID, _old);
      });
    }
  });

  test("dispose during a pending spawn fences initialization and reaps the late process", () async {
    final process = _Process();
    final h = await _harness(processes: [process], sesoriMcp: null);
    final gate = Completer<void>();
    h.spawnGate = gate;
    final connecting = h.plugin.ensureConnected();
    await _settle();
    await h.plugin.dispose();
    gate.complete();
    expect(await connecting, isFalse);
    expect(process.kills, 1);
    expect(process.stdin.frames, isEmpty);
  });

  test("ordinary replay initialize failure remains a protocol cause, not authentication", () async {
    final process = _Process()..auth = _Auth.failure;
    final h = await _harness(processes: [process], sesoriMcp: null);
    h.plugin.primeSessionDirectory(sessionId: _old, directory: "/known");
    await expectLater(
      h.plugin.getSessionMessages(_old),
      throwsA(isA<PluginOperationException>().having((e) => e.cause, "original RPC cause", isA<AcpRpcException>())),
    );
    expect(process.kills, 1);
    expect(h.plugin.authenticationFailureActionHint, isNull);
  });

  test("connect never authenticates; sign-in is a separate pasted-code login", () async {
    for (final auth in [_Auth.enterprise, _Auth.personal]) {
      final process = _Process()..auth = auth;
      final h = await _harness(processes: [process], sesoriMcp: null);
      expect(await h.plugin.ensureConnected(), isTrue);
      expect(process.stdin.frames.where((f) => f["method"] == "authenticate"), isEmpty);
    }
    const error = FormatException("synthetic ordinary failure");
    final h = await _harness(processes: [], sesoriMcp: null);
    expect(h.plugin.mapInitializationFailure(error: error), same(error));
    final stock = composeTestAcpPlugin(sesoriMcp: null, processFactory: (_) async => _Process());
    expect(stock.mapInitializationFailure(error: error), same(error));
    await stock.dispose();
  });
}

/// Runs [updates] through the collector the plugin creates and returns the
/// text of each user message.
Future<List<String>> _replayedPrompts({
  required AcpPlugin plugin,
  required List<Map<String, dynamic>> updates,
}) async {
  final collector = await plugin.createSessionReplayCollector(
    sessionId: "replayed",
    collectorFactory: ({required toolPartSuppression}) => AcpReplayCollector(
      sessionUpdateNormalizer: null,
      shellCommandResolver: null,
      toolNameResolver: null,
      sesoriToolResolver: null,
      sessionId: "replayed",
      agentId: "agent",
      initialUserMessage: null,
      messageIdOverride: null,
      messageTimeResolver: null,
      haltClassifier: null,
      toolPartReplacement: null,
      toolPartSuppression: toolPartSuppression,
    ),
  );
  for (final update in updates) {
    collector.consumeNotification(
      notification: AcpNotification(
        method: "session/update",
        params: {"sessionId": "replayed", "update": update},
      ),
    );
  }
  return [
    for (final message in collector.buildWithAssistantSelection(modelId: null, providerId: null, variant: null))
      if (message.info is PluginMessageUser)
        message.parts.whereType<PluginMessagePartText>().map((part) => part.text).join(),
  ];
}

Map<String, dynamic> _chunk({required String role, required String text}) => {
  "sessionUpdate": "${role}_message_chunk",
  "content": {"type": "text", "text": text},
};

const Map<String, dynamic> _replayedCommand = {
  "sessionUpdate": "tool_call",
  "toolCallId": "call-1",
  "title": "npm test",
  "status": "pending",
};
