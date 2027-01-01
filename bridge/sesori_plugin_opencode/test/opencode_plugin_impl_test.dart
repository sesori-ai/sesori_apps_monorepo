import "dart:async";
import "dart:convert";
import "dart:io";

import "package:opencode_plugin/opencode_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// Waits until [count] events of type [T] have been delivered, or fails.
///
/// These tests drive a real loopback `HttpServer`, so SSE bytes arrive on
/// socket I/O rather than on the microtask queue. `pumpEventQueue` bounds the
/// number of event-loop turns, not delivery, so on a loaded machine it can
/// return before the bytes land — which is exactly how this suite flaked on CI.
Map<String, Object> _refusedSessionMessage({
  required String id,
  required String role,
  required List<Map<String, Object>> parts,
}) => {
  "info": {
    "role": role,
    "id": id,
    "sessionID": "ses-refused",
    "agent": "build",
    "time": {"created": 1, "completed": 2},
    if (role == "user") ...{
      "model": {"providerID": "openai", "modelID": "gpt"},
    } else ...{
      "parentID": "m-0",
      "modelID": "gpt",
      "providerID": "openai",
      "mode": "primary",
      "path": {"cwd": "/repo", "root": "/repo"},
      "cost": 0,
      "tokens": {
        "input": 1,
        "output": 1,
        "reasoning": 0,
        "cache": {"read": 0, "write": 0},
      },
    },
  },
  "parts": parts,
};

Future<void> _awaitEvents<T>(
  List<BridgeSseEvent> events, {
  required int count,
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (events.whereType<T>().length < count) {
    if (DateTime.now().isAfter(deadline)) {
      fail(
        "timed out waiting for $count $T event(s); got ${events.whereType<T>().length}",
      );
    }
    await pumpEventQueue();
  }
  // Let any trailing event settle so "exactly N" assertions stay meaningful.
  await pumpEventQueue();
}

void main() {
  group("OpenCodePlugin", () {
    late _FakeOpenCodeServer server;

    setUp(() async {
      server = _FakeOpenCodeServer();
      await server.start();
    });

    tearDown(() async {
      await server.close();
    });

    test("a restart stops OpenCode 1 unless its server runs on without the bridge", () async {
      for (final outlivesBridge in [true, false]) {
        final plugin = OpenCodePlugin(
          outlivesBridge: outlivesBridge,
          serverUrl: "http://127.0.0.1:1",
          password: null,
        );
        addTearDown(plugin.dispose);

        expect(await plugin.restartImpact(), outlivesBridge ? isA<PluginRestartGoesOn>() : isA<PluginRestartStops>());
      }
    });

    test("id returns opencode", () {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      expect(plugin.id, equals("opencode"));
    });

    test("dispose during an in-flight initialize never starts the SSE stream", () async {
      final holdProjects = Completer<void>();
      server.holdProjects = holdProjects;
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);

      // Hold the cold-start at the gated GET /project, then dispose while it
      // is still in flight — the late _sseConnection.start() must not revive
      // the transport after teardown.
      final initialize = plugin.initialize().catchError((Object _) {});
      while (!server.requestLog.contains("GET /project")) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      await plugin.dispose();
      holdProjects.complete();
      await initialize;

      // Give a revived SSE loop time to surface if the guard were missing.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(server.requestLog.where((entry) => entry.contains("/global/event")), isEmpty);
    });

    test("initialize waits until the SSE listener is connected", () async {
      final holdSseResponse = Completer<void>();
      server.holdSseResponse = holdSseResponse;
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      addTearDown(plugin.dispose);
      var completed = false;
      final initialize = plugin.initialize().whenComplete(() => completed = true);
      while (!server.requestLog.contains("GET /global/event")) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(completed, isFalse);

      holdSseResponse.complete();
      await initialize.timeout(const Duration(seconds: 1));
      expect(completed, isTrue);
    });

    test("dispose unblocks initialize while the SSE listener is connecting", () async {
      server.holdSseResponse = Completer<void>();
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      final initialize = plugin.initialize();
      while (!server.requestLog.contains("GET /global/event")) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      await plugin.dispose().timeout(const Duration(seconds: 1));
      await initialize.timeout(const Duration(seconds: 1));
    });

    test("first SSE connection retries a failed cold start", () async {
      server.projectFailuresRemaining = 1;
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      addTearDown(plugin.dispose);
      final recovered = plugin.events.firstWhere((event) => event is BridgeSseProjectUpdated);

      await expectLater(plugin.initialize(), throwsA(isA<OpenCodeApiException>()));
      await recovered.timeout(const Duration(seconds: 2));

      expect(server.requestLog.where((entry) => entry == "GET /project"), hasLength(2));
    });

    group("deleteSession with a running sub-agent", () {
      late OpenCodePlugin plugin;

      setUp(() async {
        server.extraSessions.add({
          "id": "s-sub",
          "slug": "sub-agent",
          "projectID": "p1",
          "directory": "/repo",
          "parentID": "s-root",
          "time": {"created": 1, "updated": 2},
        });
        server.sessionStatuses["s-sub"] = {"type": "busy"};
        plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
        addTearDown(plugin.dispose);
        await plugin.initialize();
      });

      void expectStoppedThenDeleted() {
        expect(server.stopsAndDeletions, hasLength(3));
        expect(server.stopsAndDeletions.take(2), unorderedEquals(["abort s-root", "abort s-sub"]));
        expect(server.stopsAndDeletions.last, "delete s-root");
      }

      test("stops the session and the sub-agent first", () async {
        await plugin.deleteSession("s-root");

        expectStoppedThenDeleted();
      });

      test("logs a failed stop and still deletes", () async {
        final logs = BufferingStdout();
        server.abortStatusCode = HttpStatus.internalServerError;

        await IOOverrides.runZoned(() => plugin.deleteSession("s-root"), stderr: () => logs);

        expectStoppedThenDeleted();
        expect(logs.text, contains("could not stop session s-root before deleting it"));
      });

      test("logs a stop that never answers and still deletes", () async {
        final logs = BufferingStdout();
        final holdAbort = Completer<void>();
        addTearDown(holdAbort.complete);
        server.holdAbort = holdAbort;

        await IOOverrides.runZoned(() => plugin.deleteSession("s-root"), stderr: () => logs);

        expectStoppedThenDeleted();
        expect(logs.text, allOf(contains("could not stop session s-root"), contains("TimeoutException")));
      });
    });

    test("getProjects maps internal projects to plugin projects", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final projects = await plugin.getProjects();

      expect(projects, hasLength(2));

      final real = projects.firstWhere((p) => p.id == "/repo");
      expect(real.id, equals("/repo"));
      expect(real.directory, equals("/repo"));
      expect(real.name, equals("Main Repo"));
      expect(real.activity, const PluginProjectActivity(createdAt: 100, updatedAt: 200));

      final virtual = projects.firstWhere((p) => p.id == "/virtual");
      expect(virtual.directory, equals("/virtual"));
      expect(virtual.name, equals("virtual"));
    });

    test("getSessions maps internal sessions to plugin sessions", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final sessions = await plugin.getSessions(projectId: "/repo");

      expect(sessions, hasLength(2));

      final root = sessions.firstWhere((session) => session.id == "s-root");
      expect(root.projectID, equals("/repo"));
      expect(root.directory, equals("/repo"));
      expect(root.parentID, isNull);
      expect(root.time?.created, equals(100));
      expect(root.time?.updated, equals(200));

      final child = sessions.firstWhere((session) => session.id == "s-child");
      expect(child.projectID, equals("/repo"));
      expect(child.directory, equals("/repo/packages/foo"));
      expect(child.parentID, isNull);
    });

    test("getProjects seeds sandbox aliases so moved-location sessions canonicalize without a lookup", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      // A restarted plugin serving a previously-moved project: the backend's
      // project list already records the live location as a sandbox, and no
      // per-directory project lookup has happened yet.
      server.addSandbox(projectKey: "p1", sandbox: "/moved/repo");
      server.extraSessions.add({
        "id": "s-moved",
        "slug": "moved-session",
        "projectID": "p1",
        "directory": "/moved/repo",
        "title": "Moved Session",
        "time": {"created": 100, "updated": 200},
      });

      await plugin.getProjects();

      final sessions = await plugin.getSessions(projectId: "/moved/repo");
      final moved = sessions.firstWhere((session) => session.id == "s-moved");
      expect(moved.projectID, equals("/repo"));
    });

    test("getProject at a moved live directory registers an alias that canonicalizes session mapping", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      // The folder moved: /repo is still the project's root worktree, and the
      // backend records the live location as a sandbox.
      server.addSandbox(projectKey: "p1", sandbox: "/moved/repo");
      server.extraSessions.add({
        "id": "s-moved",
        "slug": "moved-session",
        "projectID": "p1",
        "directory": "/moved/repo",
        "title": "Moved Session",
        "time": {"created": 100, "updated": 200},
      });

      // Prime the tracker's canonical worktrees, then look the project up by
      // its live directory — the plugin keeps reporting the stable id and
      // learns the live-directory alias as a side effect.
      await plugin.getProjects();
      final project = await plugin.getProject("/moved/repo");
      expect(project.id, equals("/repo"));
      expect(project.directory, equals("/moved/repo"));
      expect(project.activity, isNull);

      final sessions = await plugin.getSessions(projectId: "/moved/repo");
      final moved = sessions.firstWhere((session) => session.id == "s-moved");
      // Without the alias this would fall back to the requested directory.
      expect(moved.projectID, equals("/repo"));
    });

    test("getCommands delegates through service and includes the synthetic compact command", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final commands = await plugin.getCommands(projectId: "/repo");

      expect(
        commands.map((command) => command.name),
        containsAll(["/review-work", OpenCodeService.compactionCommandName]),
      );
    });

    test("getSessionOptions delegates the complete coherent aggregate", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final result = await plugin.getSessionOptions(
        projectId: "project-1",
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );

      final options = (result as PluginSessionOptionsDiscoveryObserved).options;
      expect(options.completeness, PluginSessionOptionsCompleteness.complete);
      expect(options.agents, isNotEmpty);
      expect(options.providers.providers, isNotEmpty);
      expect(server.lastAgentDirectoryHeader, "project-1");
      expect(server.lastProvidersDirectoryHeader, "project-1");
      expect(
        options.commands.map((command) => command.name),
        contains(OpenCodeService.compactionCommandName),
      );
    });

    test("createSession creates the session then sends the first prompt", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();
      server.requestLog.clear();

      final session = await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/repo",
        parentSessionId: "s-root",
        parts: const [PluginPromptPart.text(text: "Start from here")],
        userVisibleText: "Start from here",
        agent: "build",
        variant: const PluginSessionVariant(id: "low"),
        model: (providerID: "openai", modelID: "gpt-5.4"),
      );

      expect(session.id, equals("s-created"));
      expect(session.projectID, equals("/repo"));
      expect(
        server.requestLog,
        equals(["POST /session", "POST /session/s-created/prompt_async"]),
      );
      expect(server.lastCreatedSessionParentId, equals("s-root"));
      expect(server.lastPromptBody?['agent'], equals('build'));
      expect(server.lastPromptBody?['variant'], equals('low'));
      expect(server.lastPromptBody?['model'], equals({"providerID": "openai", "modelID": "gpt-5.4"}));
      expect(plugin.currentWorkState, PluginWorkState.busy);
    });

    test("sendPrompt resolves tracked directory before sending", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();
      server.requestLog.clear();

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-root",
        parts: const [PluginPromptPart.text(text: "Continue")],
        agent: null,
        variant: null,
        model: null,
      );

      // One write per prompt: reusing a reserved message rewrites its creation
      // time, which makes the OpenCode TUI render the prompt twice.
      expect(server.requestLog, equals(["POST /session/s-root/prompt_async"]));
      expect(server.lastPromptDirectoryHeader, equals("/repo"));
      expect(
        server.lastPromptBody?['parts'],
        equals([
          {"type": "text", "text": "Continue"},
        ]),
      );
      expect(server.lastPromptBody?.containsKey('variant'), isFalse);
      expect(server.lastPromptBody?['messageID'], matches(RegExp(r"^msg_[0-9a-f]{12}[0-9A-Za-z]{14}$")));
    });

    test("stamps the prompt id on the echo of the message it named", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_1",
        sessionId: "s-root",
        parts: const [PluginPromptPart.text(text: "Continue")],
        agent: null,
        variant: null,
        model: null,
      );
      final messageId = server.lastPromptBody?['messageID'] as String;

      Map<String, dynamic> userMessage({required String id}) => {
        "id": id,
        "sessionID": "s-root",
        "role": "user",
        "agent": "build",
        "time": {"created": 1},
        "model": {"providerID": "openai", "modelID": "gpt-5.4"},
      };
      Future<void> emitMessage(String id) => server.emitRawSse(
        jsonEncode({
          "directory": "/repo",
          "payload": {
            "type": "message.updated",
            "properties": {"info": userMessage(id: id)},
          },
        }),
      );
      await emitMessage(messageId);
      await emitMessage(messageId);
      await emitMessage("msg_typed_in_the_tui");
      await _awaitEvents<BridgeSseMessageUpdated>(events, count: 3);

      final stamped = events.whereType<BridgeSseMessageUpdated>().toList();
      expect(stamped, hasLength(3));
      expect((stamped[0].info as PluginMessageUser).promptId, equals("prm_1"));
      expect((stamped[1].info as PluginMessageUser).promptId, equals("prm_1"));
      expect((stamped[2].info as PluginMessageUser).promptId, isNull);
    });

    test("streams a compaction summary as a running row that settles when its message finishes", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      Future<void> emit(Map<String, Object?> payload) =>
          server.emitRawSse(jsonEncode({"directory": "/repo", "payload": payload}));
      Future<void> summaryMessage({required int? completed}) => emit({
        "type": "message.updated",
        "properties": {
          "info": {
            "id": "msg_summary",
            "sessionID": "s-root",
            "role": "assistant",
            "time": {"created": 1, "completed": ?completed},
            "parentID": "msg_marker",
            "modelID": "gpt-5.4",
            "providerID": "openai",
            "mode": "compaction",
            "agent": "compaction",
            "path": {"cwd": "/repo", "root": "/repo"},
            "summary": true,
            "cost": 0,
            "tokens": {
              "input": 0,
              "output": 0,
              "reasoning": 0,
              "cache": {"read": 0, "write": 0},
            },
          },
        },
      });
      PluginMessagePart compaction(PluginCompactionState state) => PluginMessagePart.compaction(
        id: "prt_summary",
        sessionID: "s-root",
        messageID: "msg_summary",
        compactionState: state,
      );

      await emit({
        "type": "message.part.updated",
        "properties": {
          "part": {
            "id": "prt_marker",
            "sessionID": "s-root",
            "messageID": "msg_marker",
            "type": "compaction",
            "auto": true,
          },
        },
      });
      await summaryMessage(completed: null);
      await emit({
        "type": "message.part.updated",
        "properties": {
          "part": {
            "id": "prt_summary",
            "sessionID": "s-root",
            "messageID": "msg_summary",
            "type": "text",
            "text": "## Goal",
          },
        },
      });
      await _awaitEvents<BridgeSseMessagePartUpdated>(events, count: 2);
      expect(
        events.whereType<BridgeSseMessagePartUpdated>().last.part,
        compaction(const .running(summary: "## Goal")),
      );

      await summaryMessage(completed: 2);
      await _awaitEvents<BridgeSseMessagePartUpdated>(events, count: 3);
      expect(events[events.length - 2], isA<BridgeSseMessageUpdated>());
      expect(
        events.whereType<BridgeSseMessagePartUpdated>().last.part,
        compaction(const .completed(summary: "## Goal", freedTokens: null, trigger: PluginCompactionTrigger.auto)),
      );
    });

    test("sendPrompt marks an accepted turn busy before SSE arrives", () async {
      final connected = Completer<void>();
      final plugin = OpenCodePlugin(
        outlivesBridge: false,
        serverUrl: server.baseUrl,
        password: null,
        onConnected: () {
          if (!connected.isCompleted) connected.complete();
        },
      );
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await connected.future;
      await server.waitForSseConnection();
      expect(plugin.currentWorkState, PluginWorkState.idle);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-root",
        parts: const [PluginPromptPart.text(text: "Continue")],
        agent: null,
        variant: null,
        model: null,
      );

      expect(plugin.currentWorkState, PluginWorkState.busy);
    });

    test("sendPrompt provisional busy survives an SSE disconnect", () async {
      final connected = Completer<void>();
      final disconnected = Completer<void>();
      final plugin = OpenCodePlugin(
        outlivesBridge: false,
        serverUrl: server.baseUrl,
        password: null,
        onConnected: () {
          if (!connected.isCompleted) connected.complete();
        },
        onDisconnected: disconnected.complete,
      );
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await connected.future;
      await server.waitForSseConnection();

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-root",
        parts: const [PluginPromptPart.text(text: "Continue")],
        agent: null,
        variant: null,
        model: null,
      );
      server.acceptSseConnections = false;
      await server.disconnectSseClients();
      await disconnected.future.timeout(const Duration(seconds: 1));

      expect(plugin.currentWorkState, PluginWorkState.busy);
    });

    test("SSE disconnect without an accepted turn remains unknown", () async {
      final connected = Completer<void>();
      final disconnected = Completer<void>();
      final plugin = OpenCodePlugin(
        outlivesBridge: false,
        serverUrl: server.baseUrl,
        password: null,
        onConnected: () {
          if (!connected.isCompleted) connected.complete();
        },
        onDisconnected: disconnected.complete,
      );
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await connected.future;
      expect(plugin.currentWorkState, PluginWorkState.idle);

      server.acceptSseConnections = false;
      await server.disconnectSseClients();
      await disconnected.future.timeout(const Duration(seconds: 1));

      expect(plugin.currentWorkState, PluginWorkState.unknown);
    });

    test("reconnect settles a turn that ended during the outage with idle and its reply", () async {
      server.sessionStatuses["ses-1"] = {"type": "busy"};
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      expect(plugin.currentWorkState, PluginWorkState.busy);
      final events = <BridgeSseEvent>[];
      plugin.events.listen(events.add);

      server.sessionStatuses.remove("ses-1");
      await server.disconnectSseClients();
      await _awaitEvents<BridgeSseSessionIdle>(events, count: 1);

      final settled = events
          .skipWhile((event) => event is! BridgeSseSessionIdle)
          .takeWhile((event) => event is! BridgeSseProjectUpdated)
          .toList();
      expect(settled.first, isA<BridgeSseSessionIdle>().having((event) => event.sessionID, "sessionID", "ses-1"));
      expect(settled.whereType<BridgeSseMessageUpdated>().single.info.id, "m-assistant");
      expect(
        settled.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part),
        [isA<PluginMessagePartText>().having((part) => part.text, "text", "world")],
      );
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    for (final (name, after, expected) in const [
      (
        "a refused permission that ended the turn ends its reply",
        <String>[],
        {"m-1": PluginErrorKind.permissionRefused},
      ),
      ("a refused permission the agent went on after adds nothing", ["assistant"], <String, PluginErrorKind>{}),
      ("a refusal still ends its turn below a later prompt", ["user"], {"m-1": PluginErrorKind.permissionRefused}),
    ]) {
      test(name, () async {
        final toolPart = {
          "id": "part-1",
          "sessionID": "ses-refused",
          "messageID": "m-1",
          "type": "tool",
          "tool": "bash",
          "callID": "call-1",
          "state": {
            "status": "error",
            "input": {"command": "echo fixture"},
            "error": "The user rejected permission to use this specific tool call.",
            "time": {"start": 1, "end": 2},
          },
        };
        server.refusedSessionMessages = [
          _refusedSessionMessage(id: "m-1", role: "assistant", parts: [toolPart]),
          for (final (index, role) in after.indexed)
            _refusedSessionMessage(id: "m-${index + 2}", role: role, parts: const []),
        ];
        final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
        await plugin.initialize();
        addTearDown(plugin.dispose);
        await server.waitForSseConnection();
        final events = <BridgeSseEvent>[];
        plugin.events.listen(events.add);
        for (final (type, properties) in [
          ("message.part.updated", {"part": toolPart, "sessionID": "ses-refused", "time": 3}),
          ("session.idle", {"sessionID": "ses-refused"}),
        ]) {
          await server.emitRawSse(
            jsonEncode({
              "directory": "/repo",
              "payload": {"type": type, "properties": properties},
            }),
          );
        }
        await _awaitEvents<BridgeSseMessageUpdated>(events, count: 1);

        Map<String, PluginErrorKind> refusals({required Iterable<PluginMessage> messages}) => {
          for (final message in messages)
            if (message case PluginMessageError(:final id, :final kind)) id: kind,
        };
        expect(refusals(messages: events.whereType<BridgeSseMessageUpdated>().map((event) => event.info)), expected);
        expect(
          refusals(messages: (await plugin.getSessionMessages("ses-refused")).map((message) => message.info)),
          expected,
          reason: "a reload reads the same",
        );
      });
    }

    test("a reply the bridge announced is not announced again by OpenCode's own event", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      final events = <BridgeSseEvent>[];
      plugin.events.listen(events.add);
      Future<void> emit({required String type, required Map<String, Object> properties}) => server.emitRawSse(
        jsonEncode({
          "directory": "/repo",
          "payload": {"type": type, "properties": properties},
        }),
      );
      Future<void> ask({required String id}) => emit(
        type: "permission.asked",
        properties: {
          "id": id,
          "sessionID": "s-root",
          "permission": "bash",
          "patterns": ["pwd"],
        },
      );

      await ask(id: "per-1");
      await _awaitEvents<BridgeSsePermissionAsked>(events, count: 1);
      await plugin.replyToPermission(requestId: "per-1", sessionId: "s-root", reply: PluginPermissionReply.once);
      await emit(
        type: "permission.replied",
        properties: {"requestID": "per-1", "sessionID": "s-root", "reply": "once"},
      );
      // A later event proves OpenCode's own reply event was already processed.
      await ask(id: "per-2");
      await _awaitEvents<BridgeSsePermissionAsked>(events, count: 2);

      expect(events.whereType<BridgeSsePermissionReplied>().map((event) => event.requestID), ["per-1"]);
    });

    test("sendPrompt failure does not mark the plugin busy", () async {
      final connected = Completer<void>();
      final plugin = OpenCodePlugin(
        outlivesBridge: false,
        serverUrl: server.baseUrl,
        password: null,
        onConnected: () {
          if (!connected.isCompleted) connected.complete();
        },
      );
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await connected.future;
      server.promptStatusCode = HttpStatus.internalServerError;

      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "s-root",
          parts: const [PluginPromptPart.text(text: "Continue")],
          agent: null,
          variant: null,
          model: null,
        ),
        throwsA(isA<PluginApiException>()),
      );

      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    final staleSelectionCases =
        <
          ({
            String name,
            String? agent,
            PluginSessionVariant? variant,
            ({String providerID, String modelID})? model,
            String expectedMessage,
          })
        >[
          (
            name: "model",
            agent: null,
            variant: null,
            model: (providerID: "anthropic", modelID: "removed-model"),
            expectedMessage: "OpenCode no longer offers the selected model.",
          ),
          (
            name: "variant",
            agent: null,
            variant: const PluginSessionVariant(id: "medium"),
            model: (providerID: "anthropic", modelID: "claude-3-opus"),
            expectedMessage: "OpenCode no longer offers the selected variant.",
          ),
        ];

    for (final operation in ["sendPrompt", "sendCommand"]) {
      test("$operation rejects a removed agent before dispatch", () async {
        final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
        await plugin.initialize();
        addTearDown(plugin.dispose);
        await server.waitForSseConnection();
        server.requestLog.clear();

        await expectLater(
          operation == "sendPrompt"
              ? plugin.sendPrompt(
                  accountId: null,
                  origin: PluginPromptOrigin.user,
                  fastMode: false,
                  promptId: "prompt-stale-agent",
                  sessionId: "s-root",
                  parts: const [PluginPromptPart.text(text: "Continue")],
                  agent: "removed-agent",
                  variant: null,
                  model: null,
                )
              : plugin.sendCommand(
                  accountId: null,
                  origin: PluginPromptOrigin.user,
                  fastMode: false,
                  promptId: "prompt-stale-agent",
                  sessionId: "s-root",
                  command: "/review-work",
                  arguments: "",
                  userVisibleArguments: null,
                  agent: "removed-agent",
                  variant: null,
                  model: null,
                ),
          throwsA(
            isA<PluginStaleOptionsException>()
                .having((error) => error.operation, "operation", operation)
                .having((error) => error.message, "message", "OpenCode no longer offers the selected agent."),
          ),
        );

        expect(server.requestLog, equals(["GET /agent"]));
        expect(server.lastAgentDirectoryHeader, "/repo");
      });
    }

    test("sendPrompt dispatches with an offered agent", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      server.requestLog.clear();

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-build",
        sessionId: "s-root",
        parts: const [PluginPromptPart.text(text: "Continue")],
        agent: "build",
        variant: null,
        model: null,
      );

      expect(server.requestLog, equals(["GET /agent", "POST /session/s-root/prompt_async"]));
      expect(server.lastPromptBody?["agent"], "build");
    });

    for (final testCase in staleSelectionCases) {
      test("classifies a removed ${testCase.name} after a generic command failure", () async {
        final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
        await plugin.initialize();
        addTearDown(plugin.dispose);
        await server.waitForSseConnection();
        server.commandStatusCode = HttpStatus.internalServerError;
        server.requestLog.clear();

        await expectLater(
          plugin.sendCommand(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: false,
            promptId: "prompt-stale-${testCase.name}",
            sessionId: "s-root",
            command: "/review-work",
            arguments: "",
            userVisibleArguments: null,
            agent: testCase.agent,
            variant: testCase.variant,
            model: testCase.model,
          ),
          throwsA(
            isA<PluginStaleOptionsException>()
                .having((error) => error.operation, "operation", "sendCommand")
                .having((error) => error.message, "message", testCase.expectedMessage)
                .having(
                  (error) => error.cause,
                  "cause",
                  isA<PluginApiException>().having(
                    (error) => error.statusCode,
                    "statusCode",
                    HttpStatus.internalServerError,
                  ),
                ),
          ),
        );

        expect(server.requestLog, equals(["POST /session/s-root/command", "GET /config/providers"]));
        expect(server.lastProvidersDirectoryHeader, "/repo");
      });
    }

    test("preserves a generic command failure when the selected agent remains available", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      server.commandStatusCode = HttpStatus.internalServerError;
      server.requestLog.clear();

      await expectLater(
        plugin.sendCommand(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-backend-failure",
          sessionId: "s-root",
          command: "/review-work",
          arguments: "",
          userVisibleArguments: null,
          agent: "build",
          variant: null,
          model: null,
        ),
        throwsA(
          isA<PluginApiException>().having(
            (error) => error.statusCode,
            "statusCode",
            HttpStatus.internalServerError,
          ),
        ),
      );

      expect(
        server.requestLog,
        equals([
          "GET /agent",
          "POST /session/s-root/command",
          "GET /agent",
        ]),
      );
      expect(server.lastAgentDirectoryHeader, "/repo");
    });

    test("sendCommand detaches with the tracked directory and marks the turn busy", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      server.requestLog.clear();
      final holdCommand = Completer<void>();
      server.holdCommand = holdCommand;
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-root",
        command: "/review-work",
        arguments: "recent changes",
        userVisibleArguments: "recent changes",
        agent: "build",
        variant: const PluginSessionVariant(id: "xhigh"),
        model: (providerID: "openai", modelID: "gpt-4.1"),
      );

      expect(server.requestLog, equals(["GET /agent", "POST /session/s-root/command"]));
      expect(server.lastCommandDirectoryHeader, equals("/repo"));
      final messageId = server.lastCommandBody?["messageID"] as String;
      expect(
        server.lastCommandBody,
        equals({
          "messageID": messageId,
          "command": "/review-work",
          "arguments": "recent changes",
          "agent": "build",
          "variant": "xhigh",
          "model": "openai/gpt-4.1",
        }),
      );
      expect(plugin.currentWorkState, PluginWorkState.busy);

      for (final created in [1, 2]) {
        await server.emitRawSse(
          jsonEncode({
            "directory": "/repo",
            "payload": {
              "type": "message.updated",
              "properties": {
                "info": {
                  "id": messageId,
                  "sessionID": "s-root",
                  "role": "user",
                  "agent": "reviewer",
                  "time": {"created": created},
                  "model": {"providerID": "openai", "modelID": "gpt-4.1"},
                },
              },
            },
          }),
        );
      }
      await _awaitEvents<BridgeSseMessageUpdated>(events, count: 2);

      expect(
        events.whereType<BridgeSseMessageUpdated>().map((event) => (event.info as PluginMessageUser).promptId),
        equals(["prompt-1", "prompt-1"]),
      );
      holdCommand.complete();
    });

    test("an ambiguous prompt failure still stamps a late echo", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();
      server.promptStatusCode = HttpStatus.badGateway;

      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-ambiguous",
          sessionId: "s-root",
          parts: const [PluginPromptPart.text(text: "Continue")],
          agent: null,
          variant: null,
          model: null,
        ),
        throwsA(isA<PluginApiException>().having((error) => error.statusCode, "statusCode", 502)),
      );

      final messageId = server.lastPromptBody?["messageID"] as String;

      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      await server.emitRawSse(
        jsonEncode({
          "directory": "/repo",
          "payload": {
            "type": "message.updated",
            "properties": {
              "info": {
                "id": messageId,
                "sessionID": "s-root",
                "role": "user",
                "agent": "build",
                "time": {"created": 1},
                "model": {"providerID": "openai", "modelID": "gpt-5.4"},
              },
            },
          },
        }),
      );
      await _awaitEvents<BridgeSseMessageUpdated>(events, count: 1);

      final echoed = events.whereType<BridgeSseMessageUpdated>().single;
      expect((echoed.info as PluginMessageUser).promptId, equals("prompt-ambiguous"));
    });

    test("bare compact reuses a correlated server message and native compaction part", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();
      server.requestLog.clear();
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-compact",
        sessionId: "s-root",
        command: OpenCodeService.compactionCommandName,
        arguments: "",
        userVisibleArguments: null,
        agent: "build",
        variant: null,
        model: (providerID: "openai", modelID: "gpt-5.4"),
      );

      final messageId = server.reservedMessageIds.single;
      expect(
        server.requestLog,
        equals([
          "POST /session/s-root/message",
          "PATCH /session/s-root/message/$messageId/part/prt_server_1",
          "POST /session/s-root/prompt_async",
        ]),
      );
      expect(
        server.noReplyMessageBodies.single["parts"],
        equals([
          {"type": "text", "text": ""},
        ]),
      );
      expect(
        server.lastUpdatedPart,
        equals({
          "id": "prt_server_1",
          "sessionID": "s-root",
          "messageID": messageId,
          "type": "compaction",
          "auto": false,
        }),
      );
      expect(server.lastPromptBody?["messageID"], equals(messageId));
      expect(server.lastPromptBody?["parts"], isEmpty);

      await server.emitRawSse(
        jsonEncode({
          "directory": "/repo",
          "payload": {
            "type": "message.updated",
            "properties": {
              "info": {
                "id": messageId,
                "sessionID": "s-root",
                "role": "user",
                "agent": "build",
                "time": {"created": 1},
                "model": {"providerID": "openai", "modelID": "gpt-5.4"},
              },
            },
          },
        }),
      );
      await _awaitEvents<BridgeSseMessageUpdated>(events, count: 1);

      final compactEcho = events.whereType<BridgeSseMessageUpdated>().single;
      expect((compactEcho.info as PluginMessageUser).promptId, equals("prompt-compact"));
    });

    test("compact guidance is persisted before reserving the marker", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();
      server.requestLog.clear();

      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-compact",
        sessionId: "s-root",
        command: OpenCodeService.compactionCommandName,
        arguments: "  Keep auth decisions  ",
        userVisibleArguments: "Keep auth decisions",
        agent: "build",
        variant: null,
        model: (providerID: "openai", modelID: "gpt-5.4"),
      );

      expect(server.noReplyMessageBodies, hasLength(2));
      expect(
        server.noReplyMessageBodies.first["parts"],
        equals([
          {"type": "text", "text": "Keep auth decisions", "synthetic": true},
        ]),
      );
      expect(
        server.noReplyMessageBodies.last["parts"],
        equals([
          {"type": "text", "text": ""},
          {"type": "text", "text": "Keep auth decisions"},
        ]),
      );
      expect(server.lastPromptBody?["messageID"], equals(server.reservedMessageIds.last));
    });

    test("compact removes guidance when marker reservation is rejected", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      server.failNoReplyMessageNumber = 2;

      await expectLater(
        plugin.sendCommand(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-compact",
          sessionId: "s-root",
          command: OpenCodeService.compactionCommandName,
          arguments: "Keep auth decisions",
          userVisibleArguments: "Keep auth decisions",
          agent: "build",
          variant: null,
          model: (providerID: "openai", modelID: "gpt-5.4"),
        ),
        throwsA(isA<PluginApiException>().having((error) => error.statusCode, "statusCode", 400)),
      );

      expect(server.reservedMessageIds, equals(["msg_server_1"]));
      expect(server.deletedMessageIds, equals(["msg_server_1"]));
    });

    test("compact removes guidance and marker when conversion is rejected", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      server.messagePartStatusCode = HttpStatus.badRequest;

      await expectLater(
        plugin.sendCommand(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-compact",
          sessionId: "s-root",
          command: OpenCodeService.compactionCommandName,
          arguments: "Keep auth decisions",
          userVisibleArguments: "Keep auth decisions",
          agent: "build",
          variant: null,
          model: (providerID: "openai", modelID: "gpt-5.4"),
        ),
        throwsA(isA<PluginApiException>().having((error) => error.statusCode, "statusCode", 400)),
      );

      expect(server.reservedMessageIds, equals(["msg_server_1", "msg_server_2"]));
      expect(server.deletedMessageIds, equals(["msg_server_1", "msg_server_2"]));
    });

    test("detached sendCommand failure revokes provisional plugin busy", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      final holdCommand = Completer<void>();
      server.holdCommand = holdCommand;

      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-root",
        command: "/review-work",
        arguments: "",
        userVisibleArguments: null,
        agent: null,
        variant: null,
        model: null,
      );
      expect(plugin.currentWorkState, PluginWorkState.busy);

      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      server.commandStatusCode = HttpStatus.internalServerError;
      holdCommand.complete();

      await idle.timeout(const Duration(seconds: 1));
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("getSessionMessages maps raw messages to plugin messages", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final messages = await plugin.getSessionMessages("ses-1");

      expect(messages, hasLength(2));
      final user = messages.first;
      expect(user.info, isA<PluginMessageUser>());
      expect(user.info.id, equals("m-user"));
      expect(user.info.sessionID, equals("ses-1"));

      final assistant = messages.last;
      expect(assistant.info, isA<PluginMessageAssistant>());
      expect(assistant.info.id, equals("m-assistant"));
      expect((assistant.info as PluginMessageAssistant).modelID, equals("gpt"));
      expect((assistant.info as PluginMessageAssistant).providerID, equals("openai"));
    });

    test("getSessionMessages exposes normalized file parts and filters snapshots", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final messages = await plugin.getSessionMessages("ses-filter");

      expect(messages, hasLength(2));
      final parts = messages.last.parts;
      expect(
        parts.map((part) => part.type).toList(),
        equals([
          PluginMessagePartType.text,
          PluginMessagePartType.tool,
          PluginMessagePartType.file,
          PluginMessagePartType.reasoning,
        ]),
      );
      expect(
        parts[2].attachment,
        equals(
          PluginMessageAttachment.remoteUrl(
            mime: "text/plain",
            url: Uri.parse("https://example.com/file.txt"),
            filename: "file.txt",
          ),
        ),
      );
    });

    test("getSessionMessages shows automatic compaction user messages", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final messages = await plugin.getSessionMessages("ses-new-parts-filter");

      expect(messages, hasLength(2));
      final parts = messages.last.parts;
      expect(messages.last.info, isA<PluginMessageUser>());
      expect(parts, hasLength(1));
      expect(parts.single.type, equals(PluginMessagePartType.text));
      expect(parts.single.text, equals("/compact"));
    });

    test("getSessionMessages agent part carries agentName", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final messages = await plugin.getSessionMessages("ses-agent-part");

      expect(messages, hasLength(2));
      final part = messages.last.parts.single;
      expect(part.type, equals(PluginMessagePartType.agent));
      expect(part.agentName, equals("explore"));
    });

    test("getSessionMessages retry part carries attempt and retryError", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final messages = await plugin.getSessionMessages("ses-retry-part");

      expect(messages, hasLength(2));
      final part = messages.last.parts.single;
      expect(part.type, equals(PluginMessagePartType.retry));
      expect(part.attempt, equals(2));
      expect(part.retryError, equals("Rate limited"));
    });

    test("getSessionMessages truncates tool output to 500 chars", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final messages = await plugin.getSessionMessages("ses-tool-long");

      expect(messages, hasLength(2));
      final output = messages.last.parts.single.state.output ?? fail("expected tool output");
      expect(output.length, lessThanOrEqualTo(500));
      expect(output.length, equals(500));
    });

    test("getSessionMessages keeps short tool output unchanged", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final messages = await plugin.getSessionMessages("ses-tool-short");

      expect(messages, hasLength(2));
      expect(messages.last.parts.single.state.output, equals("short"));
    });

    test("getProviders with connectedOnly false returns config providers with variants", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final result = await plugin.getProviders(projectId: "project-1");

      expect(result.providers, hasLength(2));

      final anthropic = result.providers.firstWhere((p) => p.id == "anthropic");
      expect(anthropic.id, equals("anthropic"));
      expect(anthropic.name, equals("Anthropic"));
      expect(anthropic.authType, equals(PluginProviderAuthType.apiKey));
      expect(anthropic.models, hasLength(2));
      expect(anthropic.defaultModelID, isNull);

      final opus = anthropic.models.firstWhere((m) => m.id == "claude-3-opus");
      expect(opus.name, equals("Claude 3 Opus"));
      expect(opus.family, equals("claude-3"));
      expect(opus.variants, equals(["high", "low"]));
      expect(opus.isAvailable, isTrue);
      expect(opus.releaseDate, equals(DateTime(2025, 3, 15)));

      final sonnet = anthropic.models.firstWhere((m) => m.id == "claude-3-sonnet");
      expect(sonnet.name, equals("Claude 3 Sonnet"));
      expect(sonnet.family, equals("claude-3"));
      expect(sonnet.variants, equals(["high", "low"]));
      expect(sonnet.isAvailable, isFalse);
      expect(sonnet.releaseDate, equals(DateTime(2024, 6, 1)));

      final custom = result.providers.firstWhere((p) => p.id == "my-custom");
      expect(custom.id, equals("my-custom"));
      expect(custom.name, equals("My Custom Provider"));
      expect(custom.authType, equals(PluginProviderAuthType.unknown));
    });

    test("getProviders with connectedOnly true still returns config providers", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final result = await plugin.getProviders(projectId: "project-1");

      expect(result.providers, hasLength(2));
      expect(result.providers.map((provider) => provider.id), containsAll(["anthropic", "my-custom"]));
    });

    test("getProviders maps known provider IDs to correct union variants", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      final result = await plugin.getProviders(projectId: "project-1");

      final anthropic = result.providers.firstWhere((p) => p.id == "anthropic");
      expect(anthropic.id, equals("anthropic"));

      final custom = result.providers.firstWhere((p) => p.id == "my-custom");
      expect(custom.id, equals("my-custom"));
    });

    test("events stream emits bridge events", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();

      // Wait for the actual event instead of a blind delay.
      // _initialize() emits BridgeSseProjectUpdated after coldStart().
      await expectLater(
        plugin.events,
        emitsThrough(isA<BridgeSseProjectUpdated>()),
      );
    });

    test("forced interruption includes an accepted prompt before busy SSE arrives", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      addTearDown(plugin.dispose);
      await server.waitForSseConnection();
      final initialProjectUpdated = Completer<void>();
      final idleEvent = Completer<void>();
      final subscription = plugin.events.listen((event) {
        if (event is BridgeSseProjectUpdated && !initialProjectUpdated.isCompleted) {
          initialProjectUpdated.complete();
        }
        if (event is BridgeSseSessionStatus &&
            event.sessionID == "s-root" &&
            event.status is PluginSessionStatusIdle &&
            !idleEvent.isCompleted) {
          idleEvent.complete();
        }
      });
      addTearDown(subscription.cancel);
      await initialProjectUpdated.future;
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-root",
        parts: const [PluginPromptPart.text(text: "long task")],
        agent: null,
        variant: null,
        model: null,
      );
      expect(plugin.currentWorkState, PluginWorkState.busy);

      var completed = false;
      final interruption = plugin.interruptActiveWork(budget: const Duration(seconds: 2)).then((sessionIds) {
        completed = true;
        return sessionIds;
      });
      expect(await server.waitForAbort(), "s-root");
      expect(completed, isFalse);

      await server.emitRawSse(
        jsonEncode({
          "directory": "/repo",
          "payload": {
            "type": "session.status",
            "properties": {
              "sessionID": "s-root",
              "status": {"type": "idle"},
            },
          },
        }),
      );
      await idleEvent.future.timeout(const Duration(seconds: 1));
      final interrupted = await interruption;

      expect(interrupted, {"s-root"});
      expect(server.abortedSessionIds, ["s-root"]);
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("unknown and malformed SSE frames are ignored without emitting bridge events", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();

      final events = <BridgeSseEvent>[];
      final initialProjectUpdated = Completer<void>();
      final subscription = plugin.events.listen((event) {
        events.add(event);
        if (event is BridgeSseProjectUpdated && !initialProjectUpdated.isCompleted) {
          initialProjectUpdated.complete();
        }
      });
      addTearDown(subscription.cancel);

      await initialProjectUpdated.future;
      events.clear();

      await server.emitRawSse(
        '{"directory":"/repo","payload":{"type":"unknown.event","properties":{}}}',
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(events, isEmpty);

      expect(
        formatDroppedSseFrameLog(
          category: "unknown-event-type",
          message: "Ignoring SSE frame with unknown event type.",
          directory: "/repo",
          eventType: "unknown.event",
        ),
        equals(
          "[opencode][sse][unknown-event-type] [directory=/repo, eventType=unknown.event] Ignoring SSE frame with unknown event type.",
        ),
      );

      await server.emitRawSse("{not-json");
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(events, isEmpty);
    });

    test("sync SSE frames are swallowed without emitting bridge events", () async {
      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
      await plugin.initialize();
      await server.waitForSseConnection();

      final events = <BridgeSseEvent>[];
      final initialProjectUpdated = Completer<void>();
      final subscription = plugin.events.listen((event) {
        events.add(event);
        if (event is BridgeSseProjectUpdated && !initialProjectUpdated.isCompleted) {
          initialProjectUpdated.complete();
        }
      });
      addTearDown(subscription.cancel);

      await initialProjectUpdated.future;
      events.clear();

      await server.emitRawSse(
        jsonEncode({
          "directory": "/repo",
          "payload": {
            "type": "sync",
            "name": "message.updated.1",
            "id": "evt-1",
            "seq": 7,
            "aggregateID": "sessionID",
            "data": {
              "sessionID": "s1",
            },
          },
        }),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(events, isEmpty);
    });

    test("drop log formatting includes event type when present", () {
      expect(
        formatDroppedSseFrameLog(
          category: "malformed-known-payload",
          message: "Ignoring malformed payload for known SSE event.",
          directory: "/repo",
          eventType: "session.status",
        ),
        equals(
          "[opencode][sse][malformed-known-payload] [directory=/repo, eventType=session.status] Ignoring malformed payload for known SSE event.",
        ),
      );
    });

    test("getSessionStatuses merges tracker data with API response", () async {
      // Use a configurable server: cold start sees the full status map
      // (including a busy child), but subsequent API calls return only
      // the root session — simulating OpenCode's directory-scoped response.
      final dynamicServer = _DynamicStatusServer();
      await dynamicServer.start();
      addTearDown(dynamicServer.close);

      // During cold start, the tracker ingests the busy child status.
      dynamicServer.sessionStatuses = {
        "s-root": {"type": "idle"},
        "child-1": {"type": "busy"},
      };

      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: dynamicServer.baseUrl, password: null);
      await plugin.initialize();
      await dynamicServer.waitForSseConnection();

      // Now change the API response to omit the child — as if OpenCode
      // scoped /session/status by directory on subsequent calls.
      dynamicServer.sessionStatuses = {
        "s-root": {"type": "idle"},
      };

      final statuses = await plugin.getSessionStatuses();

      // API-returned status is preserved.
      expect(statuses["s-root"], isA<PluginSessionStatusIdle>());
      // The tracker's SSE-maintained busy status fills in the gap the
      // scoped API response left — this is the fix for the cold-load bug.
      expect(statuses["child-1"], isA<PluginSessionStatusBusy>());
    });

    test("getSessionStatuses tracker overrides stale API idle", () async {
      final dynamicServer = _DynamicStatusServer();
      await dynamicServer.start();
      addTearDown(dynamicServer.close);

      // Cold start: root is busy in the tracker.
      dynamicServer.sessionStatuses = {
        "s-root": {"type": "busy"},
      };

      final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: dynamicServer.baseUrl, password: null);
      await plugin.initialize();
      await dynamicServer.waitForSseConnection();

      // API now returns idle — stale relative to the tracker.
      dynamicServer.sessionStatuses = {
        "s-root": {"type": "idle"},
      };

      final statuses = await plugin.getSessionStatuses();

      // Tracker's busy overrides the API's stale idle.
      expect(statuses["s-root"], isA<PluginSessionStatusBusy>());
    });

    group("renameSession", () {
      test("sends PATCH with title body and returns updated session", () async {
        final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
        await plugin.initialize();
        await server.waitForSseConnection();
        server.requestLog.clear();

        final session = await plugin.renameSession(sessionId: "s-root", title: "New Title");

        expect(session.id, equals("s-root"));
        expect(session.title, equals("New Title"));
        expect(server.requestLog, equals(["PATCH /session/s-root"]));
      });
    });

    group("archiveSession", () {
      test("sends PATCH with time.archived body", () async {
        final plugin = OpenCodePlugin(outlivesBridge: false, serverUrl: server.baseUrl, password: null);
        await plugin.initialize();
        await server.waitForSseConnection();
        server.requestLog.clear();

        await plugin.archiveSession(sessionId: "s-root");

        expect(server.requestLog, equals(["PATCH /session/s-root"]));

        // Verify the fake server applied the archived timestamp.
        final sessionTime = server.getSessionTime("s-root") ?? fail("expected the session time");
        expect(sessionTime["archived"], isA<int>());
      });
    });
  });
}

/// Shared complete sub-maps for the required nested fields of an OpenCode
/// `Model`, so the config-providers mock decodes through `Model.fromJson`.
const Map<String, dynamic> _modelApi = {
  "id": "model-api",
  "url": "https://example.com",
  "npm": "@example/sdk",
};

const Map<String, dynamic> _modelCapabilitiesIo = {
  "text": true,
  "audio": false,
  "image": false,
  "video": false,
  "pdf": false,
};

const Map<String, dynamic> _modelCapabilities = {
  "temperature": true,
  "reasoning": false,
  "attachment": false,
  "toolcall": true,
  "input": _modelCapabilitiesIo,
  "output": _modelCapabilitiesIo,
  "interleaved": false,
};

const Map<String, dynamic> _modelCache = {"read": 0, "write": 0};

const Map<String, dynamic> _modelCost = {
  "input": 0,
  "output": 0,
  "cache": _modelCache,
};

const Map<String, dynamic> _modelLimit = {
  "context": 0,
  "output": 0,
};

/// A lightweight fake OpenCode server whose `/session/status` response can be
/// changed between calls — used to test the merge of API data with tracker data.
class _DynamicStatusServer() {
  HttpServer? _server;
  final Completer<void> _firstSseClient = Completer<void>();

  /// The JSON map returned by `GET /session/status`. Mutable so tests can
  /// change it between the cold-start call and the explicit plugin call.
  Map<String, Map<String, dynamic>> sessionStatuses = {};

  String get baseUrl {
    final server = _server ?? fail("the fake OpenCode server has not started");
    return "http://${server.address.address}:${server.port}";
  }

  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen((request) async {
      final path = request.uri.path;

      if (request.method == "GET" && path == "/project") {
        await _json(request.response, [
          {
            "id": "p1",
            "worktree": "/repo",
            "name": "Repo",
            "time": {"created": 0, "updated": 0},
            "sandboxes": <String>[],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/session/status") {
        await _json(request.response, sessionStatuses);
        return;
      }

      if (request.method == "GET" && path == "/session") {
        await _json(request.response, [
          {
            "id": "s-root",
            "slug": "root-session",
            "projectID": "p1",
            "directory": "/repo",
            "time": {"created": 1, "updated": 2},
          },
          {
            "id": "child-1",
            "slug": "child-1-session",
            "projectID": "p1",
            "directory": "/repo",
            "parentID": "s-root",
            "time": {"created": 3, "updated": 4},
          },
          {
            "id": "s-child",
            "slug": "s-child-session",
            "projectID": "p1",
            "directory": "/repo/packages/foo",
            "time": {"created": 5, "updated": 6},
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/experimental/session") {
        await _json(request.response, <Map<String, dynamic>>[]);
        return;
      }

      if (request.method == "GET" && path == "/question") {
        await _json(request.response, <Object>[]);
        return;
      }

      if (request.method == "GET" && path == "/permission") {
        await _json(request.response, <Object>[]);
        return;
      }

      if (request.method == "GET" && path == "/global/event") {
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType("text", "event-stream");
        request.response.headers.set("cache-control", "no-cache");
        request.response.write(": connected\n\n");
        await request.response.flush();
        if (!_firstSseClient.isCompleted) _firstSseClient.complete();
        // Keep the response open (SSE stream).
        return;
      }

      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    });
  }

  Future<void> waitForSseConnection() => _firstSseClient.future;

  Future<void> close() async {
    await _server?.close(force: true);
  }

  Future<void> _json(HttpResponse response, Object body) async {
    response.statusCode = HttpStatus.ok;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(body));
    await response.close();
  }
}

class _FakeOpenCodeServer() {
  HttpServer? _server;
  final List<HttpResponse> _sseClients = [];
  final Completer<void> _firstSseClient = Completer<void>();
  final List<String> requestLog = [];

  /// When set, `GET /project` waits on this gate before responding, so a test
  /// can hold a cold-start in flight.
  Completer<void>? holdProjects;
  Completer<void>? holdSseResponse;
  int projectFailuresRemaining = 0;
  Map<String, dynamic>? lastPromptBody;
  String? lastPromptDirectoryHeader;
  final List<Map<String, dynamic>> noReplyMessageBodies = [];
  final List<String> reservedMessageIds = [];
  Map<String, dynamic>? lastUpdatedPart;
  final List<String> deletedMessageIds = [];
  Map<String, dynamic>? lastCommandBody;
  String? lastCommandDirectoryHeader;
  String? lastAgentDirectoryHeader;
  String? lastProvidersDirectoryHeader;
  String? lastCreatedSessionParentId;
  Completer<void>? holdCommand;
  int promptStatusCode = HttpStatus.ok;
  int commandStatusCode = HttpStatus.ok;
  int messagePartStatusCode = HttpStatus.ok;
  int? failNoReplyMessageNumber;
  int noReplyMessageFailureStatusCode = HttpStatus.badRequest;
  int _nextMessageNumber = 1;
  bool acceptSseConnections = true;
  final List<String> abortedSessionIds = [];
  int abortStatusCode = HttpStatus.ok;
  Completer<void>? holdAbort;

  /// Aborts and deletions in the order they arrived.
  final List<String> stopsAndDeletions = [];
  final Completer<String> _firstAbort = Completer<String>();
  final Map<String, Map<String, dynamic>> sessionStatuses = {
    "s-root": {"type": "idle"},
  };

  /// The transcript of session `ses-refused`.
  List<Map<String, Object>> refusedSessionMessages = const [];

  /// Extra sessions appended to the `GET /session` response, so tests can
  /// stage sessions in directories the fixed fixtures don't cover.
  final List<Map<String, dynamic>> extraSessions = [];

  /// Records [sandbox] as an additional directory that resolves to
  /// [projectKey]'s project — how the backend represents a moved folder's
  /// live location.
  void addSandbox({required String projectKey, required String sandbox}) {
    ((_projects[projectKey] ?? fail("unknown project $projectKey"))["sandboxes"] as List).add(sandbox);
  }

  final Map<String, Map<String, dynamic>> _sessions = {
    "s-root": {
      "id": "s-root",
      "slug": "root-session",
      "projectID": "p1",
      "directory": "/repo",
      "title": "Root Session",
      "time": <String, dynamic>{"created": 100, "updated": 200},
    },
  };

  final Map<String, Map<String, dynamic>> _projects = {
    "p1": {
      "id": "p1",
      "worktree": "/repo",
      "name": "Main Repo",
      // Reproduces OpenCode's raw project timestamp being refreshed at server
      // startup even though the latest real session activity is much older.
      "time": {"created": 0, "updated": 999999},
      "sandboxes": <String>[],
    },
  };

  String get baseUrl {
    final server = _server ?? fail("the fake OpenCode server has not started");
    return "http://${server.address.address}:${server.port}";
  }

  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen((request) async {
      final path = request.uri.path;
      requestLog.add("${request.method} $path");

      if (request.method == "GET" && path == "/project") {
        final hold = holdProjects;
        if (hold != null) {
          await hold.future;
        }
        if (projectFailuresRemaining > 0) {
          projectFailuresRemaining--;
          request.response.statusCode = HttpStatus.internalServerError;
          await request.response.close();
          return;
        }
        await _sendJson(request.response, _projects.values.toList());
        return;
      }

      if (request.method == "GET" && path == "/project/current") {
        final dir = request.headers.value("x-opencode-directory");
        // Like the real backend, a directory resolves to a project either as
        // its root worktree or as a recorded sandbox (e.g. a moved folder's
        // new location).
        final project = _projects.values
            .where((p) => p["worktree"] == dir || ((p["sandboxes"] as List?)?.contains(dir) ?? false))
            .firstOrNull;
        if (project == null) {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          return;
        }
        await _sendJson(request.response, project);
        return;
      }

      if (request.method == "GET" && path == "/session/status") {
        await _sendJson(request.response, sessionStatuses);
        return;
      }

      if (request.method == "GET" && path == "/session") {
        await _sendJson(request.response, [
          {
            "id": "s-root",
            "slug": "root-session",
            "projectID": "p1",
            "directory": "/repo",
            "title": "Root Session",
            "time": {"created": 100, "updated": 200},
          },
          {
            "id": "s-child",
            "slug": "child-session",
            "projectID": "p1",
            "directory": "/repo/packages/foo",
            "title": "Child Session",
            "time": {"created": 110, "updated": 210},
          },
          ...extraSessions,
        ]);
        return;
      }

      if (request.method == "GET" && path == "/command") {
        await _sendJson(request.response, [
          {
            "name": "/review-work",
            "template": "review {{input}}",
            "hints": ["recent changes"],
            "description": "Review current branch changes",
            "agent": "review-work",
            "model": "gpt-5.4",
            "provider": "openai",
            "source": "skill",
            "subtask": true,
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/agent") {
        lastAgentDirectoryHeader = request.headers.value("x-opencode-directory");
        await _sendJson(request.response, [
          {
            "name": "build",
            "description": "The default agent.",
            "mode": "primary",
            "permission": <dynamic>[],
            "options": <String, dynamic>{},
            "model": {"modelID": "gpt-4.1", "providerID": "openai"},
          },
        ]);
        return;
      }

      if (request.method == "POST" && path == "/session") {
        final rawBody = await utf8.decoder.bind(request).join();
        final body = rawBody.isEmpty ? <String, dynamic>{} : (jsonDecode(rawBody) as Map).cast<String, dynamic>();
        lastCreatedSessionParentId = body["parentID"] as String?;
        final directory = request.headers.value("x-opencode-directory") ?? "/repo";
        const sessionId = "s-created";
        final session = <String, dynamic>{
          "id": sessionId,
          "slug": "created-session",
          "projectID": "global",
          "directory": directory,
          "parentID": body["parentID"],
          "title": "Created Session",
          "time": <String, dynamic>{"created": 300, "updated": 300},
        };
        _sessions[sessionId] = session;
        await _sendJson(request.response, session);
        return;
      }

      final sessionMatch = RegExp(r"^/session/([^/]+)$").firstMatch(path);
      if (sessionMatch != null && request.method == "GET") {
        final sessionId = sessionMatch.group(1) ?? fail("session route without an id");
        final session = _sessions[sessionId];
        if (session == null) {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          return;
        }
        await _sendJson(request.response, session);
        return;
      }

      final promptMatch = RegExp(r"^/session/([^/]+)/prompt_async$").firstMatch(path);
      if (promptMatch != null && request.method == "POST") {
        final rawBody = await utf8.decoder.bind(request).join();
        lastPromptBody = (jsonDecode(rawBody) as Map).cast<String, dynamic>();
        lastPromptDirectoryHeader = request.headers.value("x-opencode-directory");
        if (promptStatusCode != HttpStatus.ok) {
          request.response.statusCode = promptStatusCode;
          request.response.write("prompt failed");
          await request.response.close();
          return;
        }
        await _sendJson(request.response, true);
        return;
      }

      final messageCollectionMatch = RegExp(r"^/session/([^/]+)/message$").firstMatch(path);
      if (messageCollectionMatch != null && request.method == "POST") {
        final sessionId = messageCollectionMatch.group(1) ?? fail("message route without a session id");
        final rawBody = await utf8.decoder.bind(request).join();
        final body = (jsonDecode(rawBody) as Map).cast<String, dynamic>();
        noReplyMessageBodies.add(body);
        if (noReplyMessageBodies.length == failNoReplyMessageNumber) {
          request.response.statusCode = noReplyMessageFailureStatusCode;
          request.response.write("message failed");
          await request.response.close();
          return;
        }
        final messageId = (body["messageID"] as String?) ?? "msg_server_${_nextMessageNumber++}";
        reservedMessageIds.add(messageId);
        final requestParts =
            (body["parts"] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? const <Map<String, dynamic>>[];
        final responseParts = <Map<String, dynamic>>[
          for (var index = 0; index < requestParts.length; index++)
            {
              "id": "prt_server_${index + 1}",
              "sessionID": sessionId,
              "messageID": messageId,
              ...requestParts[index],
            },
        ];
        await _sendJson(request.response, {
          "info": {
            "id": messageId,
            "sessionID": sessionId,
            "role": "user",
            "time": {"created": _nextMessageNumber},
            "agent": body["agent"] ?? "build",
            "model": body["model"] ?? {"providerID": "openai", "modelID": "gpt-5.4"},
          },
          "parts": responseParts,
        });
        return;
      }

      final messagePartMatch = RegExp(
        r"^/session/([^/]+)/message/([^/]+)/part/([^/]+)$",
      ).firstMatch(path);
      if (messagePartMatch != null && request.method == "PATCH") {
        final rawBody = await utf8.decoder.bind(request).join();
        final part = (jsonDecode(rawBody) as Map).cast<String, dynamic>();
        lastUpdatedPart = part;
        if (messagePartStatusCode != HttpStatus.ok) {
          request.response.statusCode = messagePartStatusCode;
          request.response.write("part update failed");
          await request.response.close();
          return;
        }
        await _sendJson(request.response, part);
        return;
      }

      final messageMatch = RegExp(r"^/session/([^/]+)/message/([^/]+)$").firstMatch(path);
      if (messageMatch != null && request.method == "DELETE") {
        deletedMessageIds.add(messageMatch.group(2) ?? fail("message route without a message id"));
        await _sendJson(request.response, true);
        return;
      }

      final abortMatch = RegExp(r"^/session/([^/]+)/abort$").firstMatch(path);
      if (abortMatch != null && request.method == "POST") {
        final sessionId = abortMatch.group(1) ?? fail("abort route without a session id");
        abortedSessionIds.add(sessionId);
        stopsAndDeletions.add("abort $sessionId");
        if (holdAbort case final hold?) await hold.future;
        if (abortStatusCode != HttpStatus.ok) {
          request.response.statusCode = abortStatusCode;
          await request.response.close();
          return;
        }
        sessionStatuses[sessionId] = {"type": "idle"};
        await _sendJson(request.response, true);
        if (!_firstAbort.isCompleted) {
          _firstAbort.complete(sessionId);
        }
        return;
      }

      final commandMatch = RegExp(r"^/session/([^/]+)/command$").firstMatch(path);
      if (commandMatch != null && request.method == "POST") {
        final rawBody = await utf8.decoder.bind(request).join();
        lastCommandBody = (jsonDecode(rawBody) as Map).cast<String, dynamic>();
        lastCommandDirectoryHeader = request.headers.value("x-opencode-directory");
        if (holdCommand case final hold?) {
          await hold.future;
        }
        if (commandStatusCode != HttpStatus.ok) {
          request.response.statusCode = commandStatusCode;
          request.response.write("command failed");
          await request.response.close();
          return;
        }
        await _sendJson(request.response, true);
        return;
      }

      if (sessionMatch != null && request.method == "DELETE") {
        final sessionId = sessionMatch.group(1) ?? fail("session route without an id");
        _sessions.remove(sessionId);
        stopsAndDeletions.add("delete $sessionId");
        await _sendJson(request.response, true);
        return;
      }

      if (sessionMatch != null && request.method == "PATCH") {
        final sessionId = sessionMatch.group(1) ?? fail("session route without an id");
        final session = _sessions[sessionId];
        if (session == null) {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          return;
        }

        final rawBody = await utf8.decoder.bind(request).join();
        final body = (jsonDecode(rawBody) as Map).cast<String, dynamic>();
        final title = body["title"];
        if (title is String) {
          session["title"] = title;
        }

        final timeBody = body["time"];
        if (timeBody is Map<String, dynamic>) {
          final archived = timeBody["archived"];
          final currentTime = (session["time"] as Map?) != null
              ? Map<String, dynamic>.from((session["time"] as Map).cast<String, dynamic>())
              : <String, dynamic>{"created": 100, "updated": 200};
          currentTime["archived"] = archived;
          session["time"] = currentTime;
        }

        await _sendJson(request.response, session);
        return;
      }

      if (request.method == "GET" && path == "/experimental/session") {
        await _sendJson(request.response, [
          {
            "id": "s-root",
            "slug": "root-session",
            "projectID": "p1",
            "directory": "/repo",
            "time": {"created": 100, "updated": 200},
          },
          {
            "id": "g-1",
            "slug": "virtual-session",
            "projectID": "global",
            "directory": "/virtual",
            "time": {"created": 100, "updated": 200},
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/config/providers") {
        lastProvidersDirectoryHeader = request.headers.value("x-opencode-directory");
        await _sendJson(request.response, {
          "providers": [
            {
              "id": "anthropic",
              "name": "Anthropic",
              "source": "config",
              "env": <String>[],
              "options": <String, dynamic>{},
              "models": {
                "claude-3-opus": {
                  "id": "claude-3-opus",
                  "providerID": "anthropic",
                  "name": "Claude 3 Opus",
                  "api": _modelApi,
                  "capabilities": _modelCapabilities,
                  "cost": _modelCost,
                  "limit": _modelLimit,
                  "options": <String, dynamic>{},
                  "headers": <String, dynamic>{},
                  "variants": {
                    "low": {"disabled": false},
                    "medium": {"disabled": true},
                    "high": {"disabled": false},
                  },
                  "family": "claude-3",
                  "status": "active",
                  "release_date": "2025-03-15",
                },
                "claude-3-sonnet": {
                  "id": "claude-3-sonnet",
                  "providerID": "anthropic",
                  "name": "Claude 3 Sonnet",
                  "api": _modelApi,
                  "capabilities": _modelCapabilities,
                  "cost": _modelCost,
                  "limit": _modelLimit,
                  "options": <String, dynamic>{},
                  "headers": <String, dynamic>{},
                  "variants": {
                    "low": {"disabled": false},
                    "high": {"disabled": false},
                  },
                  "family": "claude-3",
                  "status": "deprecated",
                  "release_date": "2024-06-01",
                },
              },
            },
            {
              "id": "my-custom",
              "name": "My Custom Provider",
              "source": "custom",
              "env": <String>[],
              "options": <String, dynamic>{},
              "models": <String, dynamic>{},
            },
          ],
          "default": {"anthropic": "claude-3-sonnet"},
        });
        return;
      }

      if (request.method == "GET" && path == "/session/ses-1/message") {
        await _sendJson(request.response, [
          {
            "info": {
              "role": "user",
              "id": "m-user",
              "sessionID": "ses-1",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 100},
            },
            "parts": [
              {
                "id": "part-1",
                "sessionID": "ses-1",
                "messageID": "m-user",
                "type": "text",
                "text": "hello",
                "tool": null,
                "callID": null,
                "state": null,
                "mime": null,
                "url": null,
                "filename": null,
                "cost": null,
                "reason": null,
                "prompt": null,
                "description": null,
                "agent": null,
                "snapshot": null,
                "time": null,
              },
            ],
          },
          {
            "info": {
              "role": "assistant",
              "id": "m-assistant",
              "sessionID": "ses-1",
              "parentID": "m-user",
              "modelID": "gpt",
              "providerID": "openai",
              "mode": "primary",
              "agent": "build",
              "path": {"cwd": "/repo", "root": "/repo"},
              "cost": 1.25,
              "finish": "stop",
              "tokens": {
                "input": 12,
                "output": 34,
                "reasoning": 5,
                "cache": {"read": 2, "write": 3},
              },
              "time": {"created": 123, "completed": 456},
            },
            "parts": [
              {
                "id": "part-2",
                "sessionID": "ses-1",
                "messageID": "m-assistant",
                "type": "text",
                "text": "world",
                "tool": null,
                "callID": null,
                "state": null,
                "mime": null,
                "url": null,
                "filename": null,
                "cost": null,
                "reason": null,
                "prompt": null,
                "description": null,
                "agent": null,
                "snapshot": null,
                "time": null,
              },
            ],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/session/ses-refused/message") {
        await _sendJson(request.response, refusedSessionMessages);
        return;
      }

      if (request.method == "GET" && path == "/session/ses-filter/message") {
        await _sendJson(request.response, [
          {
            "info": {
              "role": "user",
              "id": "m-filter-user",
              "sessionID": "ses-filter",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 100},
            },
            "parts": [
              {
                "id": "part-filter-user",
                "sessionID": "ses-filter",
                "messageID": "m-filter-user",
                "type": "text",
                "text": "go",
              },
            ],
          },
          {
            "info": {
              "role": "assistant",
              "id": "m-filter",
              "sessionID": "ses-filter",
              "parentID": "m-filter-user",
              "modelID": "gpt",
              "providerID": "openai",
              "mode": "primary",
              "agent": "build",
              "path": {"cwd": "/repo", "root": "/repo"},
              "cost": 0,
              "tokens": {
                "input": 0,
                "output": 0,
                "reasoning": 0,
                "cache": {"read": 0, "write": 0},
              },
              "time": {"created": 123},
            },
            "parts": [
              {
                "id": "part-text",
                "sessionID": "ses-filter",
                "messageID": "m-filter",
                "type": "text",
                "text": "hello",
              },
              {
                "id": "part-tool",
                "sessionID": "ses-filter",
                "messageID": "m-filter",
                "type": "tool",
                "callID": "call-1",
                "tool": "bash",
                "state": {
                  "status": "completed",
                  "title": "Run command",
                  "input": <String, dynamic>{},
                  "output": "done",
                  "metadata": <String, dynamic>{},
                  "time": {"start": 0, "end": 1},
                },
              },
              {
                "id": "part-file",
                "sessionID": "ses-filter",
                "messageID": "m-filter",
                "type": "file",
                "mime": "text/plain",
                "url": "https://example.com/file.txt",
              },
              {
                "id": "part-snapshot",
                "sessionID": "ses-filter",
                "messageID": "m-filter",
                "type": "snapshot",
                "snapshot": "snap-1",
              },
              {
                "id": "part-reasoning",
                "sessionID": "ses-filter",
                "messageID": "m-filter",
                "type": "reasoning",
                "text": "thinking",
                "time": {"start": 0},
              },
            ],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/session/ses-tool-long/message") {
        await _sendJson(request.response, [
          {
            "info": {
              "role": "user",
              "id": "m-tool-long-user",
              "sessionID": "ses-tool-long",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 100},
            },
            "parts": [
              {
                "id": "part-tool-long-user",
                "sessionID": "ses-tool-long",
                "messageID": "m-tool-long-user",
                "type": "text",
                "text": "run",
              },
            ],
          },
          {
            "info": {
              "role": "assistant",
              "id": "m-tool-long",
              "sessionID": "ses-tool-long",
              "parentID": "m-tool-long-user",
              "modelID": "gpt",
              "providerID": "openai",
              "mode": "primary",
              "agent": "build",
              "path": {"cwd": "/repo", "root": "/repo"},
              "cost": 0,
              "tokens": {
                "input": 0,
                "output": 0,
                "reasoning": 0,
                "cache": {"read": 0, "write": 0},
              },
              "time": {"created": 123},
            },
            "parts": [
              {
                "id": "part-tool-long",
                "sessionID": "ses-tool-long",
                "messageID": "m-tool-long",
                "type": "tool",
                "callID": "call-long",
                "tool": "bash",
                "state": {
                  "status": "completed",
                  "title": "Long output",
                  "input": <String, dynamic>{},
                  "output": "x" * 1000,
                  "metadata": <String, dynamic>{},
                  "time": {"start": 0, "end": 1},
                },
              },
            ],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/session/ses-tool-short/message") {
        await _sendJson(request.response, [
          {
            "info": {
              "role": "user",
              "id": "m-tool-short-user",
              "sessionID": "ses-tool-short",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 100},
            },
            "parts": [
              {
                "id": "part-tool-short-user",
                "sessionID": "ses-tool-short",
                "messageID": "m-tool-short-user",
                "type": "text",
                "text": "run",
              },
            ],
          },
          {
            "info": {
              "role": "assistant",
              "id": "m-tool-short",
              "sessionID": "ses-tool-short",
              "parentID": "m-tool-short-user",
              "modelID": "gpt",
              "providerID": "openai",
              "mode": "primary",
              "agent": "build",
              "path": {"cwd": "/repo", "root": "/repo"},
              "cost": 0,
              "tokens": {
                "input": 0,
                "output": 0,
                "reasoning": 0,
                "cache": {"read": 0, "write": 0},
              },
              "time": {"created": 123},
            },
            "parts": [
              {
                "id": "part-tool-short",
                "sessionID": "ses-tool-short",
                "messageID": "m-tool-short",
                "type": "tool",
                "callID": "call-short",
                "tool": "bash",
                "state": {
                  "status": "completed",
                  "title": "Short output",
                  "input": <String, dynamic>{},
                  "output": "short",
                  "metadata": <String, dynamic>{},
                  "time": {"start": 0, "end": 1},
                },
              },
            ],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/session/ses-new-parts-filter/message") {
        await _sendJson(request.response, [
          {
            "info": {
              "role": "user",
              "id": "m-npf-user",
              "sessionID": "ses-new-parts-filter",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 100},
            },
            "parts": [
              {
                "id": "p-npf-user",
                "sessionID": "ses-new-parts-filter",
                "messageID": "m-npf-user",
                "type": "text",
                "text": "go",
              },
            ],
          },
          {
            "info": {
              "role": "user",
              "id": "m-npf",
              "sessionID": "ses-new-parts-filter",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 123},
            },
            "parts": [
              {
                "id": "p-compaction",
                "sessionID": "ses-new-parts-filter",
                "messageID": "m-npf",
                "type": "compaction",
                "auto": true,
              },
            ],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/session/ses-agent-part/message") {
        await _sendJson(request.response, [
          {
            "info": {
              "role": "user",
              "id": "m-agent-user",
              "sessionID": "ses-agent-part",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 100},
            },
            "parts": [
              {
                "id": "p-agent-user",
                "sessionID": "ses-agent-part",
                "messageID": "m-agent-user",
                "type": "text",
                "text": "go",
              },
            ],
          },
          {
            "info": {
              "role": "assistant",
              "id": "m-agent",
              "sessionID": "ses-agent-part",
              "parentID": "m-agent-user",
              "modelID": "gpt",
              "providerID": "openai",
              "mode": "primary",
              "agent": "build",
              "path": {"cwd": "/repo", "root": "/repo"},
              "cost": 0,
              "tokens": {
                "input": 0,
                "output": 0,
                "reasoning": 0,
                "cache": {"read": 0, "write": 0},
              },
              "time": {"created": 123},
            },
            "parts": [
              {
                "id": "p-agent",
                "sessionID": "ses-agent-part",
                "messageID": "m-agent",
                "type": "agent",
                "name": "explore",
              },
            ],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/session/ses-retry-part/message") {
        await _sendJson(request.response, [
          {
            "info": {
              "role": "user",
              "id": "m-retry-user",
              "sessionID": "ses-retry-part",
              "agent": "build",
              "model": {"providerID": "openai", "modelID": "gpt"},
              "time": {"created": 100},
            },
            "parts": [
              {
                "id": "p-retry-user",
                "sessionID": "ses-retry-part",
                "messageID": "m-retry-user",
                "type": "text",
                "text": "go",
              },
            ],
          },
          {
            "info": {
              "role": "assistant",
              "id": "m-retry",
              "sessionID": "ses-retry-part",
              "parentID": "m-retry-user",
              "modelID": "gpt",
              "providerID": "openai",
              "mode": "primary",
              "agent": "build",
              "path": {"cwd": "/repo", "root": "/repo"},
              "cost": 0,
              "tokens": {
                "input": 0,
                "output": 0,
                "reasoning": 0,
                "cache": {"read": 0, "write": 0},
              },
              "time": {"created": 123},
            },
            "parts": [
              {
                "id": "p-retry",
                "sessionID": "ses-retry-part",
                "messageID": "m-retry",
                "type": "retry",
                "attempt": 2,
                "error": {
                  "name": "APIError",
                  "data": {"message": "Rate limited", "isRetryable": true},
                },
                "time": {"created": 1234},
              },
            ],
          },
        ]);
        return;
      }

      if (request.method == "GET" && path == "/question") {
        await _sendJson(request.response, <Object>[]);
        return;
      }

      if (request.method == "GET" && path == "/permission") {
        await _sendJson(request.response, <Object>[]);
        return;
      }

      if (request.method == "POST" && path.startsWith("/permission/") && path.endsWith("/reply")) {
        await _sendJson(request.response, true);
        return;
      }

      if (request.method == "GET" && path == "/global/event") {
        await holdSseResponse?.future;
        if (!acceptSseConnections) {
          request.response.statusCode = HttpStatus.serviceUnavailable;
          await request.response.close();
          return;
        }
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType("text", "event-stream");
        request.response.headers.set("cache-control", "no-cache");
        request.response.headers.set("connection", "keep-alive");
        request.response.bufferOutput = false;
        request.response.write(": connected\n\n");
        await request.response.flush();
        _sseClients.add(request.response);
        if (!_firstSseClient.isCompleted) {
          _firstSseClient.complete();
        }
        return;
      }

      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    });
  }

  Map<String, dynamic>? getSessionTime(String sessionId) {
    final session = _sessions[sessionId];
    if (session == null) return null;
    return (session["time"] as Map?)?.cast<String, dynamic>();
  }

  Future<void> waitForSseConnection() => _firstSseClient.future;

  Future<String> waitForAbort() => _firstAbort.future;

  Future<void> emitRawSse(String data) async {
    final futures = <Future<void>>[];
    for (final client in _sseClients) {
      client.write("data: $data\n\n");
      futures.add(client.flush());
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  Future<void> disconnectSseClients() async {
    for (final client in _sseClients) {
      await client.close();
    }
    _sseClients.clear();
  }

  Future<void> close() async {
    for (final client in _sseClients) {
      try {
        await client.close();
      } catch (_) {}
    }
    _sseClients.clear();
    await _server?.close(force: true);
  }

  Future<void> _sendJson(HttpResponse response, Object body) async {
    response.statusCode = HttpStatus.ok;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(body));
    await response.close();
  }
}
