import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:copilot_plugin/copilot_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const Map<String, dynamic> _copilotInitializeResult = {
  "protocolVersion": 1,
  "agentCapabilities": {
    "loadSession": true,
    "mcpCapabilities": {"http": true, "sse": true},
    "promptCapabilities": {"image": true, "audio": false, "embeddedContext": true},
    "sessionCapabilities": {
      "close": <String, dynamic>{},
      "list": <String, dynamic>{},
    },
  },
  "authMethods": [
    {
      "id": "copilot-login",
      "name": "Log in with Copilot CLI",
      "description": "Run `copilot login` in the terminal",
      "_meta": {
        "terminal-auth": {
          "command": "/opt/copilot",
          "args": ["login"],
          "label": "Copilot Login",
        },
      },
    },
  ],
  "agentInfo": {"name": "Copilot", "title": "Copilot", "version": "1.0.80"},
};

void main() {
  group("CopilotPlugin", () {
    late FakeAcpProcess fake;
    late List<FakeAcpProcess> catalogFakes;
    late CopilotPlugin plugin;
    late List<Map<String, String>> launchEnvironments;
    late Set<Map<String, dynamic>> handledFrames;

    setUp(() {
      fake = FakeAcpProcess();
      catalogFakes = [FakeAcpProcess(), FakeAcpProcess()];
      handledFrames = {};
      launchEnvironments = [];
      var spawnCount = 0;
      plugin = CopilotPlugin(
        sesoriMcp: null,
        binaryPath: "/opt/copilot",
        launchDirectory: "/repo",
        environment: const {"COPILOT_HOME": "/state/copilot"},
        processFactory: (spec) async {
          launchEnvironments.add(spec.environment);
          final index = spawnCount++;
          return index == 0 ? fake : catalogFakes[index - 1];
        },
      );
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
      await Future.wait(catalogFakes.map((catalogFake) => catalogFake.close()));
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    group("history Copilot replays", () {
      test("keeps the prompt after one killed before any output apart", () async {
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

      // Copilot 1.0.129 joins the texts into one chunk and leaves the picture out.
      test("keeps a finished prompt with a picture and a saved file whole", () async {
        expect(
          await _replayedPrompts(
            plugin: plugin,
            updates: [
              _chunk(role: "user", text: "Run the tests"),
              _chunk(role: "user", text: 'Look\nAttached file "notes.csv": `/tmp/notes.csv`'),
              _chunk(role: "agent", text: "done"),
              _chunk(role: "user", text: "Thanks"),
              _chunk(role: "agent", text: "done"),
            ],
          ),
          ["Run the tests", 'Look\nAttached file "notes.csv": `/tmp/notes.csv`', "Thanks"],
        );
      });
    });

    Map<String, dynamic> catalogResult({
      required String model,
      required List<String> reasoningLevels,
      String? selectedLevel,
    }) => {
      "sessionId": "catalog-session",
      "configOptions": [
        {
          "id": "model",
          "category": "model",
          "currentValue": model,
          "options": [
            {"value": "gpt-5.4"},
            {"value": "claude-sonnet-4.5"},
            {"value": "gemini-3-pro"},
          ],
        },
        {
          "id": "reasoning_effort",
          "category": "thought_level",
          "currentValue": selectedLevel ?? reasoningLevels.first,
          "options": [
            for (final level in reasoningLevels) {"value": level},
          ],
        },
      ],
    };

    Future<Map<String, dynamic>> waitForFrame({
      required FakeAcpProcess process,
      required String method,
    }) async {
      for (var i = 0; i < 50; i++) {
        final matches = process.written.where(
          (frame) => frame["method"] == method && !handledFrames.contains(frame),
        );
        if (matches.isNotEmpty) {
          final frame = matches.first;
          handledFrames.add(frame);
          return frame;
        }
        await pump();
      }
      throw StateError("agent never wrote a '$method' frame");
    }

    Future<void> completeHandshake({
      required FakeAcpProcess process,
      bool rejectAuthentication = false,
    }) async {
      final initialize = await waitForFrame(process: process, method: "initialize");
      process.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": _copilotInitializeResult});
      final authenticate = await waitForFrame(process: process, method: "authenticate");
      process.emit({
        "jsonrpc": "2.0",
        "id": authenticate["id"],
        if (rejectAuthentication)
          "error": {"code": -32000, "message": "authentication required"}
        else
          "result": <String, dynamic>{},
      });
    }

    test("owns the stable Copilot identity and launch arguments", () {
      expect(CopilotPluginIdentity.id, "copilot");
      expect(CopilotPluginIdentity.displayName, "GitHub Copilot");
      expect(plugin.id, CopilotPluginIdentity.id);
      expect(plugin.launchSpec.command, "/opt/copilot");
      expect(plugin.launchSpec.args, ["--no-auto-update", "--acp"]);
      expect(plugin.launchSpec.cwd, "/repo");
      expect(plugin.launchSpec.environment, const {"COPILOT_HOME": "/state/copilot"});
    });

    test("a spawn loads Sesori's skills while they are on", () async {
      final access = RecordingSesoriMcpAccess(enabled: true);
      final spawned = <List<String>>[];
      final process = FakeAcpProcess();
      final skilled = CopilotPlugin(
        sesoriMcp: access,
        binaryPath: "/opt/copilot",
        launchDirectory: "/repo",
        environment: const {},
        processFactory: (spec) async {
          spawned.add(spec.args);
          return process;
        },
      );
      addTearDown(() async {
        await skilled.dispose();
        await process.close();
      });

      skilled.ensureConnected().ignore();
      await Future<void>.delayed(Duration.zero);

      expect(spawned, [
        ["--no-auto-update", "--acp", "--plugin-dir", RecordingSesoriMcpAccess.skills.pluginRoot],
      ]);
    });

    Future<void> completeCatalogDiscovery({required FakeAcpProcess process}) async {
      await completeHandshake(process: process);
      final newSession = await waitForFrame(process: process, method: "session/new");
      process.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "catalog-session",
          "update": {
            "sessionUpdate": "available_commands_update",
            "availableCommands": <Map<String, dynamic>>[],
          },
        },
      });
      process.emit({
        "jsonrpc": "2.0",
        "id": newSession["id"],
        "result": {
          "sessionId": "catalog-session",
          "configOptions": [
            {
              "id": "mode",
              "category": "mode",
              "currentValue": "agent",
              "options": [
                {"value": "agent", "name": "Agent"},
                {"value": "plan", "name": "Plan"},
              ],
            },
          ],
        },
      });
      final closeSession = await waitForFrame(process: process, method: "session/close");
      process.emit({"jsonrpc": "2.0", "id": closeSession["id"], "result": <String, dynamic>{}});
    }

    Future<void> completeReasoningDiscovery({
      required FakeAcpProcess process,
      required String selectedModel,
      required List<String> reasoningLevels,
    }) async {
      await completeHandshake(process: process);
      final newSession = await waitForFrame(process: process, method: "session/new");
      process.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "catalog-session",
          "update": {"sessionUpdate": "available_commands_update", "availableCommands": <Object>[]},
        },
      });
      process.emit({
        "jsonrpc": "2.0",
        "id": newSession["id"],
        "result": catalogResult(model: "gpt-5.4", reasoningLevels: const ["low", "high"]),
      });
      final selectModel = await waitForFrame(process: process, method: "session/set_config_option");
      expect((selectModel["params"] as Map)["value"], selectedModel);
      process.emit({
        "jsonrpc": "2.0",
        "id": selectModel["id"],
        "result": catalogResult(model: selectedModel, reasoningLevels: reasoningLevels),
      });
      final closeSession = await waitForFrame(process: process, method: "session/close");
      process.emit({"jsonrpc": "2.0", "id": closeSession["id"], "result": <String, dynamic>{}});
    }

    test("completes Copilot's standard ACP handshake", () async {
      final connecting = plugin.ensureConnected();
      final initialize = await waitForFrame(process: fake, method: "initialize");
      final initializeParams = (initialize["params"] as Map).cast<String, dynamic>();
      final clientCapabilities = (initializeParams["clientCapabilities"] as Map).cast<String, dynamic>();
      expect(clientCapabilities["elicitation"], {"form": <String, dynamic>{}});
      expect(clientCapabilities["_meta"], {
        "github.com/copilot": {"approveReadOnlyShellCommands": true},
      });
      fake.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": _copilotInitializeResult});

      final authenticate = await waitForFrame(process: fake, method: "authenticate");
      expect(
        (authenticate["params"] as Map).cast<String, dynamic>()["methodId"],
        CopilotBinary.acpAuthMethodId,
      );
      fake.emit({"jsonrpc": "2.0", "id": authenticate["id"], "result": <String, dynamic>{}});

      expect(await connecting, isTrue);

      final discovering = plugin.getAgents(projectId: "/repo");
      await completeCatalogDiscovery(process: catalogFakes.first);

      expect((await discovering).map((agent) => agent.name), ["Agent"]);
      expect(launchEnvironments.last["COPILOT_HOME"], "/state/copilot");
      expect(fake.written.where((frame) => frame["method"] == "session/new"), isEmpty);
      plugin.onConnectionReset();
      final refreshing = plugin.validateTurnSelection(
        operation: "sendPrompt",
        sessionId: "session",
        model: null,
        variant: null,
        agent: "Plan",
      );
      await completeCatalogDiscovery(process: catalogFakes.last);
      await refreshing;
      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          sessionId: "session",
          promptId: "stale-selection",
          parts: const [PluginPromptPart.text(text: "hello")],
          variant: null,
          agent: "Removed mode",
          model: null,
        ),
        throwsA(isA<PluginStaleOptionsException>()),
      );
    });

    test("lists every directory with the unfiltered pages alone", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake);
      expect(await connecting, isTrue);

      final listing = plugin.listAllSessions(knownDirectories: const {"/work/a", "/work/b"});
      final firstPage = await waitForFrame(process: fake, method: "session/list");
      expect(firstPage["params"], isEmpty);
      fake.emit({
        "jsonrpc": "2.0",
        "id": firstPage["id"],
        "result": {
          "sessions": [
            {"sessionId": "a", "cwd": "/work/a"},
          ],
          "nextCursor": "page-2",
        },
      });
      final secondPage = await waitForFrame(process: fake, method: "session/list");
      expect(secondPage["params"], {"cursor": "page-2"});
      fake.emit({
        "jsonrpc": "2.0",
        "id": secondPage["id"],
        "result": {
          "sessions": [
            {"sessionId": "b", "cwd": "/work/b"},
          ],
        },
      });

      expect((await listing).map((session) => session.id), ["a", "b"]);
      expect(
        fake.written.where((frame) => frame["method"] == "session/list"),
        hasLength(2),
        reason: "Copilot's unfiltered pages cover every directory",
      );
    });

    // Request shapes Copilot 1.0.129 sent live, with fixture paths.
    test("an approval names the files and folders it is for", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake);
      expect(await connecting, isTrue);
      final asks = <({Map<String, dynamic> toolCall, String description})>[
        (
          toolCall: {
            "title": "Access paths outside trusted directories",
            "kind": "read",
            "locations": [
              {"path": "/work/reports"},
              {"path": "/work/odd\nname"},
            ],
          },
          description: "    Access paths outside trusted directories\n    /work/reports\n    /work/odd\n      name",
        ),
        (
          toolCall: {
            "title": "Create file",
            "kind": "edit",
            "locations": [
              {"path": "/work/__notes__.txt"},
            ],
          },
          description: "    Create file\n    /work/__notes__.txt",
        ),
        (toolCall: {"title": "npm test", "kind": "execute"}, description: "    npm test"),
        (
          toolCall: {
            "title": "Create file",
            "kind": "edit",
            "rawInput": {
              "fileName": "/work/a.txt",
              "diff":
                  "\ndiff --git a/work/a.txt b/work/a.txt\ncreate file mode 100644\nindex 0000000..0000000\n"
                  "--- a/dev/null\n+++ b/work/a.txt\n@@ -1,0 +1,1 @@\n+hi *a*\n",
            },
            "locations": [
              {"path": "/work/a.txt"},
            ],
          },
          description: "    Create file\n    /work/a.txt",
        ),
        (
          toolCall: {
            "title": "Edit file",
            "kind": "edit",
            "rawInput": {
              "fileName": "/work/a.txt",
              "diff":
                  "\ndiff --git a/work/a.txt b/work/a.txt\nindex 0000000..0000000 100644\n"
                  "--- a/work/a.txt\n+++ b/work/a.txt\n@@ -1,3 +1,3 @@\n one\n-hi *a*\n+ho *a*\n \n"
                  "@@ -20,2 +20,3 @@ last\n x\n+-- y\n \n",
            },
            "locations": [
              {"path": "/work/a.txt"},
            ],
          },
          description: "    Edit file\n    /work/a.txt\n      one\n    - hi *a*\n    + ho *a*\n      \n    @@\n      x\n    + -- y\n      ",
        ),
        (
          toolCall: {
            "title": "delete_note",
            "kind": "other",
            "rawInput": {"id": "n_1", "api_token": "made-up"},
          },
          description: "    notes: delete_note\n    id: n_1\n    api_token: [REDACTED]",
        ),
      ];
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "session-1",
          "update": {
            "sessionUpdate": "tool_call",
            "toolCallId": "call-5",
            "title": "notes-delete_note",
            "kind": "delete",
            "status": "pending",
          },
        },
      });
      for (final (id, (:toolCall, description: _)) in asks.indexed) {
        fake.emit({
          "jsonrpc": "2.0",
          "id": id,
          "method": "session/request_permission",
          "params": {
            "sessionId": "session-1",
            "toolCall": {"toolCallId": "call-$id", "status": "pending", ...toolCall},
            "options": [
              {"optionId": "allow_once", "name": "Allow once", "kind": "allow_once"},
              {"optionId": "reject_once", "name": "Deny", "kind": "reject_once"},
            ],
          },
        });
      }
      await pump();

      final pending = await plugin.getPendingPermissions(sessionId: "session-1");
      expect([for (final ask in pending) ask.description], [for (final ask in asks) ask.description]);
    });

    group("ask_user form elicitation", () {
      // Request shapes Copilot 1.0.115 sent live, with fixture ids.
      Future<PluginPendingQuestion> ask({required Map<String, dynamic> properties}) async {
        final connecting = plugin.ensureConnected();
        await completeHandshake(process: fake);
        expect(await connecting, isTrue);
        fake.emit({
          "jsonrpc": "2.0",
          "id": 0,
          "method": "elicitation/create",
          "params": {
            "sessionId": "session-1",
            "mode": "form",
            "message": "Choose the framework and optional project settings.",
            "requestedSchema": {"type": "object", "properties": properties},
            "toolCallId": "call-1",
          },
        });
        await pump();
        return (await plugin.getPendingQuestions(sessionId: "session-1")).single;
      }

      Future<Object?> reply({required PluginPendingQuestion pending, required List<List<String>> answers}) async {
        await plugin.replyToQuestion(questionId: pending.id, sessionId: "session-1", answers: answers);
        expect(await plugin.getPendingQuestions(sessionId: "session-1"), isEmpty);
        return fake.written.where((frame) => frame["id"] == 0 && frame.containsKey("result")).single["result"];
      }

      test("maps titled choices, a multi-select, and free text to one form reply", () async {
        final pending = await ask(
          properties: {
            "framework": {
              "type": "string",
              "title": "Framework",
              "description": "Required project framework.",
              "oneOf": [
                {"const": "react", "title": "React"},
                {"const": "vue", "title": "Vue"},
                {"const": "svelte", "title": "Svelte"},
              ],
              "default": "react",
            },
            "features": {
              "type": "array",
              "title": "Features",
              "description": "Optional project features.",
              "default": <String>[],
              "items": {
                "anyOf": [
                  {"const": "tests", "title": "Tests"},
                  {"const": "lint", "title": "Lint"},
                  {"const": "ci", "title": "CI"},
                ],
              },
            },
            "name": {"type": "string", "title": "Name", "description": "Optional project name."},
          },
        );
        final [framework, features, name] = pending.questions;
        expect(framework.options.map((option) => option.label), ["React", "Vue", "Svelte"]);
        expect(framework.options.first.isDefault, isTrue);
        expect((framework.multiple, framework.custom), (false, true));
        expect((features.multiple, features.custom), (true, true));
        expect(name.options, isEmpty);
        expect(name.custom, isTrue);

        final result = await reply(
          pending: pending,
          answers: const [
            ["Vue"],
            ["Tests", "CI"],
            ["demo"],
          ],
        );

        expect(result, {
          "action": "accept",
          "content": {
            "framework": "vue",
            "features": ["tests", "ci"],
            "name": "demo",
          },
        });
      });

      test("sends free text outside plain enum choices as the field's own value", () async {
        final pending = await ask(
          properties: {
            "color": {
              "type": "string",
              "title": "Color",
              "enum": ["red", "green", "blue"],
            },
            "platforms": {
              "type": "array",
              "title": "Platforms",
              "items": {
                "type": "string",
                "enum": ["ios", "android", "web"],
              },
            },
          },
        );
        final [color, platforms] = pending.questions;
        expect(color.options.map((option) => option.label), ["red", "green", "blue"]);
        expect(platforms.options.map((option) => option.label), ["ios", "android", "web"]);
        expect((platforms.multiple, platforms.custom), (true, true));

        final result = await reply(
          pending: pending,
          answers: const [
            ["purple"],
            ["ios", "watchOS"],
          ],
        );

        expect(result, {
          "action": "accept",
          "content": {
            "color": "purple",
            "platforms": ["ios", "watchOS"],
          },
        });
      });
    });

    test("serializes reasoning refreshes for different selected models", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake);
      await connecting;
      final claude = plugin.validateTurnSelection(
        operation: "sendPrompt",
        sessionId: "session",
        model: (providerID: "copilot", modelID: "claude-sonnet-4.5"),
        variant: const PluginSessionVariant(id: "high"),
        agent: null,
      );
      final gemini = plugin.validateTurnSelection(
        operation: "sendPrompt",
        sessionId: "session",
        model: (providerID: "copilot", modelID: "gemini-3-pro"),
        variant: const PluginSessionVariant(id: "high"),
        agent: null,
      );
      await completeReasoningDiscovery(
        process: catalogFakes.first,
        selectedModel: "claude-sonnet-4.5",
        reasoningLevels: const ["low", "high"],
      );
      await claude;
      await completeReasoningDiscovery(
        process: catalogFakes.last,
        selectedModel: "gemini-3-pro",
        reasoningLevels: const ["low"],
      );
      await expectLater(gemini, throwsA(isA<PluginStaleOptionsException>()));
    });

    test("advertises the reasoning level the probe session selected as the default", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake);
      await connecting;
      final providers = plugin.getProviders(projectId: "/repo");
      final catalog = catalogFakes.first;
      await completeHandshake(process: catalog);
      final newSession = await waitForFrame(process: catalog, method: "session/new");
      catalog.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "catalog-session",
          "update": {"sessionUpdate": "available_commands_update", "availableCommands": <Object>[]},
        },
      });
      catalog.emit({
        "jsonrpc": "2.0",
        "id": newSession["id"],
        "result": catalogResult(
          model: "gpt-5.4",
          reasoningLevels: const ["low", "medium", "high"],
          selectedLevel: "medium",
        ),
      });
      final closeSession = await waitForFrame(process: catalog, method: "session/close");
      catalog.emit({"jsonrpc": "2.0", "id": closeSession["id"], "result": <String, dynamic>{}});

      final model = (await providers).providers.single.models.singleWhere((model) => model.id == "gpt-5.4");
      expect(model.defaultVariant, "medium");
    });

    test("a live turn's reasoning override does not move the advertised default", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake);
      await connecting;
      Map<String, dynamic> state({required String selected}) => catalogResult(
        model: "gpt-5.4",
        reasoningLevels: const ["low", "medium", "high"],
        selectedLevel: selected,
      );
      final discovering = plugin.getProviders(projectId: "/repo");
      final catalog = catalogFakes.first;
      await completeHandshake(process: catalog);
      final probe = await waitForFrame(process: catalog, method: "session/new");
      catalog.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "catalog-session",
          "update": {"sessionUpdate": "available_commands_update", "availableCommands": <Object>[]},
        },
      });
      catalog.emit({"jsonrpc": "2.0", "id": probe["id"], "result": state(selected: "medium")});
      final closeSession = await waitForFrame(process: catalog, method: "session/close");
      catalog.emit({"jsonrpc": "2.0", "id": closeSession["id"], "result": <String, dynamic>{}});
      await discovering;

      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/repo",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final newSession = await waitForFrame(process: fake, method: "session/new");
      fake.emit({
        "jsonrpc": "2.0",
        "id": newSession["id"],
        "result": {...state(selected: "medium"), "sessionId": "session-a"},
      });
      await creating;

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: "session-a",
        promptId: "prompt-1",
        parts: const [PluginPromptPart.text(text: "hello")],
        variant: const PluginSessionVariant(id: "high"),
        agent: null,
        model: (providerID: "copilot", modelID: "gpt-5.4"),
      );
      final selectModel = await waitForFrame(process: fake, method: "session/set_config_option");
      fake.emit({"jsonrpc": "2.0", "id": selectModel["id"], "result": state(selected: "medium")});
      final selectEffort = await waitForFrame(process: fake, method: "session/set_config_option");
      expect((selectEffort["params"] as Map)["value"], "high");
      fake.emit({"jsonrpc": "2.0", "id": selectEffort["id"], "result": state(selected: "high")});
      await waitForFrame(process: fake, method: "session/prompt");

      final providers = await plugin.getProviders(projectId: "/repo");
      final model = providers.providers.single.models.singleWhere((model) => model.id == "gpt-5.4");
      expect(model.defaultVariant, "medium");
    });

    test("retains local Copilot login guidance after authentication failure", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake, rejectAuthentication: true);

      expect(await connecting, isFalse);
      expect(plugin.authenticationFailureActionHint, contains("copilot login"));
    });

    test("catalog authentication failures remain typed", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake);
      await connecting;
      final agents = plugin.getAgents(projectId: "/repo");
      await completeHandshake(process: catalogFakes.first, rejectAuthentication: true);
      await expectLater(
        agents,
        throwsA(
          isA<PluginAuthenticationRequiredException>().having(
            (error) => error.actionHint,
            "action hint",
            contains("copilot login"),
          ),
        ),
      );
    });

    test("a busy follow-up cancels before replacement prompt dispatch", () async {
      final connecting = plugin.ensureConnected();
      await completeHandshake(process: fake);
      expect(await connecting, isTrue);

      final creating = plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/repo",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final sessionNew = await waitForFrame(process: fake, method: "session/new");
      fake.emit({
        "jsonrpc": "2.0",
        "id": sessionNew["id"],
        "result": {"sessionId": "session-1"},
      });
      await creating;

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: "session-1",
        promptId: "prompt-1",
        parts: const [PluginPromptPart.text(text: "first")],
        variant: null,
        agent: null,
        model: null,
      );
      final first = await waitForFrame(process: fake, method: "session/prompt");
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: "session-1",
        promptId: "prompt-2",
        parts: const [PluginPromptPart.text(text: "replacement")],
        variant: null,
        agent: null,
        model: null,
      );
      final cancel = await waitForFrame(process: fake, method: "session/cancel");
      expect(cancel["params"], {"sessionId": "session-1"});
      expect(fake.written.where((frame) => frame["method"] == "session/prompt"), hasLength(1));

      fake.emit({
        "jsonrpc": "2.0",
        "id": first["id"],
        "result": {"stopReason": "cancelled"},
      });
      final replacement = await waitForFrame(process: fake, method: "session/prompt");
      expect(((replacement["params"] as Map)["prompt"] as List).single, {
        "type": "text",
        "text": "replacement",
      });
      fake.emit({
        "jsonrpc": "2.0",
        "id": replacement["id"],
        "result": {"stopReason": "end_turn"},
      });
    });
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
