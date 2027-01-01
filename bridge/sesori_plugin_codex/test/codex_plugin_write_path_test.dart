// Write-path integration tests: createSession, sendPrompt,
// abortSession round-trip against an in-memory fake WS, plus the
// notification → BridgeSseEvent pipeline.
// ignore_for_file: cast_nullable_to_non_nullable, avoid_dynamic_calls

import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:codex_plugin/codex_plugin.dart";
import "package:codex_plugin/src/repositories/codex_thread_repository.dart";
import "package:codex_plugin/src/repositories/codex_tool_outcome_repository.dart";
import "package:codex_plugin/src/repositories/models/codex_model_provider_exception.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show sesoriAgentInstructions;
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;
import "package:test/test.dart";
import "package:web_socket_channel/web_socket_channel.dart";

import "support/codex_account_server_test_support.dart";
import "support/codex_plugin_test_factory.dart";
import "support/fake_sesori_mcp_access.dart";
import "support/stub_web_socket_channel.dart";

void main() {
  group("CodexPlugin write path", () {
    late Directory codexHome;
    late _FakeAppServer fake;
    late CodexPlugin plugin;
    late CodexToolOutcomeRepository toolOutcomeRepository;
    late FakeSesoriMcpAccess sesoriMcp;

    setUp(() {
      sesoriMcp = FakeSesoriMcpAccess(enabled: true);
      codexHome = Directory.systemTemp.createTempSync("codex-home-write-");
      fake = _FakeAppServer();
      toolOutcomeRepository = createMemoryCodexToolOutcomeRepository();
      const serverUrl = "ws://127.0.0.1:0";
      plugin = createInjectedCodexPlugin(
        serverUrl: serverUrl,
        environment: {"CODEX_HOME": codexHome.path},
        projectCwd: "/work/sample",
        clientFactory: () => CodexAppServerClient(
          serverUrl: serverUrl,
          channelFactory: (_) => fake.channel,
          onDisconnected: null,
        ),
        keepaliveInterval: const Duration(seconds: 30),
        toolOutcomeRepository: toolOutcomeRepository,
        runtimeExit: runningCodexRuntime,
        sesoriMcp: sesoriMcp,
      );
    });

    tearDown(() async {
      await plugin.dispose();
      try {
        codexHome.deleteSync(recursive: true);
      } catch (_) {}
    });

    Future<void> connectWithPendingPermission({required String threadId}) async {
      fake.respondInOrder([const _Response(result: _initOk)]);
      await plugin.initialize();
      fake.pushNotification("thread/started", {
        "thread": {
          "id": threadId,
          "cwd": "/work/sample",
          "createdAt": 1700000000,
          "updatedAt": 1700000000,
        },
      });
      await Future<void>.delayed(Duration.zero);

      final asked = plugin.events
          .where((event) => event is BridgeSsePermissionAsked)
          .cast<BridgeSsePermissionAsked>()
          .first;
      fake.pushServerRequest(
        id: 99,
        method: "item/commandExecution/requestApproval",
        params: {
          "threadId": threadId,
          "turnId": "turn-1",
          "itemId": "item-1",
          "command": "ls",
        },
      );
      await asked.timeout(const Duration(seconds: 1));
      expect(plugin.currentWorkState, PluginWorkState.busy);
    }

    void writeScopedThread({required String id, required String? parentId}) {
      final rollout = File(
        p.join(
          codexHome.path,
          "sessions/2026/09/08/rollout-2026-09-08T12-00-00-$id.jsonl",
        ),
      )..createSync(recursive: true);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "type": "session_meta",
          "payload": {
            "id": id,
            "timestamp": "2026-09-08T12:00:00Z",
            "cwd": "/work/sample",
            "parent_thread_id": ?parentId,
            if (parentId != null) "thread_source": "subagent",
          },
        })}\n",
      );
    }

    Future<void> connectWithScopedTree({
      required Set<String> activeSessionIds,
      Set<String> pendingInputSessionIds = const {},
    }) async {
      writeScopedThread(id: _scopeAncestorId, parentId: null);
      writeScopedThread(id: _scopeRootId, parentId: _scopeAncestorId);
      writeScopedThread(id: _scopeChildId, parentId: _scopeRootId);
      writeScopedThread(id: _scopeGrandchildId, parentId: _scopeChildId);
      writeScopedThread(id: _scopeInactiveChildId, parentId: _scopeRootId);
      writeScopedThread(id: _scopeSiblingId, parentId: _scopeAncestorId);
      fake.respondInOrder([const _Response(result: _initOk)]);
      await plugin.initialize();
      for (final sessionId in activeSessionIds) {
        fake.pushNotification("turn/started", {
          "threadId": sessionId,
          "turn": {"id": "turn-$sessionId"},
        });
      }
      var requestId = 500;
      for (final sessionId in pendingInputSessionIds) {
        fake.pushServerRequest(
          id: requestId++,
          method: "item/commandExecution/requestApproval",
          params: {
            "threadId": sessionId,
            "turnId": "turn-$sessionId",
            "itemId": "approval-$sessionId",
            "command": "ls",
          },
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    for (final running in [true, false]) {
      test("async question answers reach the owning ${running ? 'running' : 'completed'} conversation", () async {
        fake.respondInOrder([const _Response(result: _initOk)]);
        await plugin.initialize();
        fake.pushNotification("thread/started", {
          "thread": {"id": "t-question", "cwd": "/work/sample"},
        });
        fake.pushNotification("turn/started", {
          "threadId": "t-question",
          "turn": {"id": "u-question"},
        });
        final asked = plugin.events.where((e) => e is BridgeSseQuestionAsked).cast<BridgeSseQuestionAsked>().first;
        fake.pushNotification("item/completed", {
          "threadId": "t-question",
          "turnId": "u-question",
          "item": {
            "type": "agentMessage",
            "id": "call-question",
            "delivery": "async",
            "text": "Which Hermes interface?",
            "questions": [
              {
                "title": "Which Hermes interface?",
                "options": ["Sesori", "CLI"],
              },
            ],
          },
        });
        final question = await asked.timeout(const Duration(seconds: 2));
        expect(question.questions.single.options.map((o) => o.label), ["Sesori", "CLI"]);
        expect(plugin.getActiveSessionsSummary().single.activeSessions.single.awaitingInput, isTrue);
        if (!running) {
          final idle = plugin.events.where((e) => e is BridgeSseSessionIdle).first;
          fake.pushNotification("turn/completed", {
            "threadId": "t-question",
            "turn": {"id": "u-question"},
          });
          await idle.timeout(const Duration(seconds: 3));
        }
        expect((await plugin.getPendingQuestions(sessionId: "t-question")).single.id, question.id);
        expect(await plugin.getPendingPermissions(sessionId: "t-question"), isEmpty);

        fake.respondInOrder([
          const _Response(
            result: {
              "thread": {"id": "t-question", "cwd": "/work/sample"},
            },
          ),
          _Response(
            result: {
              "turn": {"id": running ? "u-question" : "u-answer"},
            },
          ),
        ]);
        await plugin.replyToQuestion(
          questionId: question.id,
          sessionId: "t-question",
          answers: const [
            ["CLI"],
          ],
        );
        final params = fake.sentParamsFor("turn/start");
        expect(params["threadId"], "t-question");
        expect((params["input"] as List).single, {
          "type": "text",
          "text": "User answers to your questions:\n\nQuestion: Which Hermes interface?\nAnswer: CLI",
          "text_elements": <Object?>[],
        });
        expect(params.containsKey("model"), isFalse);
        expect(params.containsKey("collaborationMode"), isFalse);
        expect(await plugin.getPendingQuestions(sessionId: "t-question"), isEmpty);
        // A second client answering the retired card cannot submit again.
        await plugin.replyToQuestion(
          questionId: question.id,
          sessionId: "t-question",
          answers: const [
            ["Sesori"],
          ],
        );
        expect(fake.sentParamsForAll(method: "turn/start"), hasLength(1));
      });
    }

    test("async question submission failure leaves the card available for retry", () async {
      fake.respondInOrder([const _Response(result: _initOk)]);
      await plugin.initialize();
      final asked = plugin.events.where((e) => e is BridgeSseQuestionAsked).cast<BridgeSseQuestionAsked>().first;
      fake.pushNotification("item/completed", {
        "threadId": "t-question",
        "item": {
          "type": "agentMessage",
          "id": "call-question",
          "delivery": "async",
          "text": "Which interface?",
          "questions": [
            {"title": "Which interface?"},
          ],
        },
      });
      final question = await asked.timeout(const Duration(seconds: 2));
      fake.respondInOrder([
        const _Response(
          result: {
            "thread": {"id": "t-question", "cwd": "/work/sample"},
          },
        ),
        const _Response(error: {"code": -32603, "message": "submission failed"}),
      ]);
      await expectLater(
        plugin.replyToQuestion(
          questionId: question.id,
          sessionId: "t-question",
          answers: const [
            ["CLI"],
          ],
        ),
        throwsA(isA<CodexThreadRequestException>()),
      );
      expect((await plugin.getPendingQuestions(sessionId: "t-question")).single.id, question.id);
      fake.respondInOrder([
        const _Response(
          result: {
            "turn": {"id": "u-answer"},
          },
        ),
      ]);
      await plugin.replyToQuestion(
        questionId: question.id,
        sessionId: "t-question",
        answers: const [
          ["CLI"],
        ],
      );
      expect(await plugin.getPendingQuestions(sessionId: "t-question"), isEmpty);
    });

    test("createSession preserves a Default turn when no model resolves", () async {
      // Respond to: initialize, thread/start, turn/start.
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "t-new",
              "cwd": "/work/sample",
              "createdAt": 1700000000,
              "updatedAt": 1700000005,
              "name": null,
            },
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      final session = await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "hello codex")],
        userVisibleText: "hello codex",
        variant: null,
        agent: "Agent",
        model: null,
      );

      expect(session.id, equals("t-new"));
      expect(session.directory, equals("/work/sample"));
      expect(session.projectID, equals("/work/sample"));

      // Inspect sent frames.
      final methods = fake.sentMethods;
      expect(methods, equals(["initialize", "config/read", "thread/start", "turn/start"]));
      final turnStartParams = fake.sentParamsFor("turn/start");
      expect(turnStartParams["threadId"], equals("t-new"));
      expect((turnStartParams["input"] as List).first["text"], equals("hello codex"));
      expect(turnStartParams.containsKey("collaborationMode"), isFalse);
      expect(plugin.currentWorkState, PluginWorkState.busy);
    });

    test("createSession with fastMode sends the priority service tier on thread/start and turn/start", () async {
      // Respond to: initialize, thread/start, turn/start.
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "t-fast",
              "cwd": "/work/sample",
              "createdAt": 1700000000,
              "updatedAt": 1700000005,
              "name": null,
            },
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-fast"},
          },
        ),
      ]);

      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: true,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "hello codex")],
        userVisibleText: "hello codex",
        variant: null,
        agent: "Agent",
        model: (providerID: "alt", modelID: "gpt-5.5"),
      );

      expect(fake.sentParamsFor("thread/start")["serviceTier"], equals("priority"));
      // Codex 0.166+ rejects input on a thread whose provider differs from
      // the configured one, so the chosen provider is never sent.
      expect(fake.sentParamsFor("thread/start")["model"], equals("gpt-5.5"));
      expect(fake.sentParamsFor("thread/start").containsKey("modelProvider"), isFalse);
      expect(fake.sentParamsFor("turn/start")["serviceTier"], equals("priority"));
    });

    test("createSession without fastMode omits thread/start's service tier and clears turn/start's", () async {
      // Respond to: initialize, thread/start, turn/start.
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "t-standard",
              "cwd": "/work/sample",
              "createdAt": 1700000000,
              "updatedAt": 1700000005,
              "name": null,
            },
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-standard"},
          },
        ),
      ]);

      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "hello codex")],
        userVisibleText: "hello codex",
        variant: null,
        agent: "Agent",
        model: null,
      );

      expect(fake.sentParamsFor("thread/start").containsKey("serviceTier"), isFalse);
      expect(fake.sentParamsFor("turn/start")["serviceTier"], equals("default"));
    });

    group("Sesori developer instructions", () {
      Future<void> createSession() async {
        // Respond to: initialize, thread/start, turn/start.
        fake.respondInOrder([
          const _Response(result: _initOk),
          const _Response(
            result: {
              "thread": {"id": "t-note", "cwd": "/work/sample"},
            },
          ),
          const _Response(
            result: {
              "turn": {"id": "u-note"},
            },
          ),
        ]);
        await plugin.createSession(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          directory: "/work/sample",
          parentSessionId: null,
          parts: const [PluginPromptPart.text(text: "hello codex")],
          userVisibleText: "hello codex",
          variant: null,
          agent: "Agent",
          model: null,
        );
      }

      Future<void> resumeSession({String threadId = "t-existing"}) async {
        // Respond to: initialize, thread/resume, turn/start.
        fake.respondInOrder([
          const _Response(result: _initOk),
          _Response(
            result: {
              "thread": {"id": threadId},
            },
          ),
          const _Response(
            result: {
              "turn": {"id": "u-1"},
            },
          ),
        ]);
        await plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: threadId,
          parts: const [PluginPromptPart.text(text: "go on")],
          variant: null,
          agent: null,
          model: null,
        );
      }

      test("thread/start carries the note, reading the config of the session's directory", () async {
        await createSession();

        expect(fake.sentParamsFor("config/read"), equals({"cwd": "/work/sample"}));
        expect(fake.sentParamsFor("thread/start")["developerInstructions"], equals(sesoriAgentInstructions));
      });

      test("thread/resume carries the note again", () async {
        await resumeSession();

        expect(fake.sentParamsFor("config/read"), isEmpty);
        expect(fake.sentParamsFor("thread/resume")["developerInstructions"], equals(sesoriAgentInstructions));
      });

      test("thread/resume keeps the developer instructions of the thread's project config", () async {
        const threadId = "0199a0f0-0000-7000-8000-000000000001";
        writeScopedThread(id: threadId, parentId: null);
        fake.configuredDeveloperInstructions = "Use the project's lint rules.";

        await resumeSession(threadId: threadId);

        expect(fake.sentParamsFor("config/read"), equals({"cwd": "/work/sample"}));
        expect(
          fake.sentParamsFor("thread/resume")["developerInstructions"],
          equals("Use the project's lint rules.\n\n$sesoriAgentInstructions"),
        );
      });

      for (final (method, run) in [("thread/start", createSession), ("thread/resume", resumeSession)]) {
        test("$method keeps the user's configured developer instructions ahead of the note", () async {
          fake.configuredDeveloperInstructions = "Answer in French.";

          await run();

          expect(
            fake.sentParamsFor(method)["developerInstructions"],
            equals("Answer in French.\n\n$sesoriAgentInstructions"),
          );
        });
      }
      group("Sesori MCP server", () {
        Map<String, Object> config({required String token}) => {
          "thread_unload_delay_secs": 0,
          "mcp_servers.sesori_bridge.url": "http://127.0.0.1:4100/mcp",
          "mcp_servers.sesori_bridge.http_headers": {"Authorization": "Bearer $token"},
          "mcp_servers.sesori_bridge.default_tools_approval_mode": "approve",
        };

        test("thread/start carries it as dotted config keys and binds the new thread", () async {
          await createSession();

          expect(fake.sentParamsFor("thread/start")["config"], equals(config(token: "token-1")));
          expect(sesoriMcp.bound.single.backendSessionId, "t-note");
          expect(identical(sesoriMcp.bound.single.launch, sesoriMcp.minted.single), isTrue);
        });

        test("thread/resume carries a fresh one bound to the resumed thread", () async {
          await resumeSession();

          expect(fake.sentParamsFor("thread/resume")["config"], equals(config(token: "token-1")));
          expect(sesoriMcp.bound.single.backendSessionId, "t-existing");
        });

        test("its skills load from the app-server's extra skill roots before the thread starts", () async {
          sesoriMcp.skillBundle = const SesoriSkillBundle(pluginRoot: "/skills/plugin", skillsRoot: "/skills/plain");
          // Respond to: initialize, skills/extraRoots/set, thread/start, turn/start.
          fake.respondInOrder([
            const _Response(result: _initOk),
            const _Response(result: <String, dynamic>{}),
            const _Response(
              result: {
                "thread": {"id": "t-skills", "cwd": "/work/sample"},
              },
            ),
            const _Response(
              result: {
                "turn": {"id": "u-skills"},
              },
            ),
          ]);

          await plugin.createSession(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: false,
            directory: "/work/sample",
            parentSessionId: null,
            parts: const [PluginPromptPart.text(text: "hello codex")],
            userVisibleText: "hello codex",
            variant: null,
            agent: "Agent",
            model: null,
          );

          expect(fake.sentMethods, [
            "initialize",
            "skills/extraRoots/set",
            "config/read",
            "thread/start",
            "turn/start",
          ]);
          expect(fake.sentParamsFor("skills/extraRoots/set"), {
            "extraRoots": ["/skills/plain"],
          });
        });
      });
    });

    test("createSession forwards inline image data to Codex turn input", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "t-image",
              "cwd": "/work/sample",
              "createdAt": 1700000000,
              "updatedAt": 1700000005,
              "name": null,
            },
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-image"},
          },
        ),
      ]);

      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [
          PluginPromptPart.text(text: "describe this"),
          PluginPromptPart.fileData(
            mime: "image/png",
            base64: "AQID",
            filename: "shot.png",
          ),
        ],
        userVisibleText: "describe this",
        variant: null,
        agent: "Agent",
        model: null,
      );

      final input = fake.sentParamsFor("turn/start")["input"] as List;
      expect(input[1], {
        "type": "image",
        "url": "data:image/png;base64,AQID",
      });
    });

    test("sendPrompt rejects malformed and oversized inline image data", () async {
      fake.respondInOrder([const _Response(result: _initOk)]);
      await plugin.initialize();
      fake.respondInOrder([
        const _Response(
          result: {
            "thread": {"id": "t-invalid-image"},
          },
        ),
        for (var index = 0; index < 3; index++)
          const _Response(
            result: {
              "turn": {"id": "u-invalid-image"},
            },
          ),
      ]);

      final invalidParts = <PluginPromptPart>[
        const PluginPromptPart.fileData(
          mime: "data:image/png",
          base64: "AQID",
          filename: "bad-mime.png",
        ),
        const PluginPromptPart.fileData(
          mime: "image/png",
          base64: "not base64",
          filename: "bad-data.png",
        ),
        const PluginPromptPart.fileData(
          mime: "image/png",
          base64: "",
          filename: "empty.png",
        ),
        PluginPromptPart.fileData(
          mime: "image/png",
          base64: base64Encode(Uint8List(shared.maxInlineMessageAttachmentBytes + 1)),
          filename: "too-large.png",
        ),
      ];

      for (final part in invalidParts) {
        await expectLater(
          plugin.sendPrompt(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: false,
            promptId: "prompt-1",
            sessionId: "t-invalid-image",
            parts: [part],
            variant: null,
            agent: null,
            model: null,
          ),
          throwsA(isA<Exception>()),
        );
      }

      expect(fake.sentMethods, ["initialize", "config/read", "thread/resume"]);
    });

    test("lists skills, invokes them with dollar syntax naming the skill, and compacts natively", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "data": [
              {
                "cwd": "/work/sample",
                "skills": [
                  {
                    "name": "review",
                    "path": "/work/sample/.agents/skills/review/SKILL.md",
                    "description": "Review changes",
                    "shortDescription": null,
                    "interface": null,
                    "enabled": true,
                  },
                ],
              },
            ],
          },
        ),
        const _Response(
          result: {
            "thread": {"id": "t-existing", "cwd": "/work/sample"},
            "model": "gpt-5.4",
          },
        ),
        const _Response(
          result: {
            "data": [
              {
                "cwd": "/work/sample",
                "skills": [
                  {
                    "name": "review",
                    "path": "/work/sample/.agents/skills/review/SKILL.md",
                    "description": "Review changes",
                    "shortDescription": null,
                    "interface": null,
                    "enabled": true,
                  },
                ],
              },
            ],
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-skill"},
          },
        ),
        const _Response(result: {}),
      ]);

      final commands = await plugin.getCommands(projectId: "/work/sample");
      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-existing",
        command: "review",
        arguments: "staged changes",
        userVisibleArguments: "staged changes",
        variant: null,
        agent: "Plan",
        model: null,
      );
      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-existing",
        command: "compact",
        arguments: "",
        userVisibleArguments: null,
        variant: null,
        agent: null,
        model: null,
      );

      expect(commands.map((command) => command.name), ["review", "compact"]);
      expect(fake.sentMethods, [
        "initialize",
        "skills/list",
        "config/read",
        "thread/resume",
        "skills/list",
        "turn/start",
        "thread/compact/start",
      ]);
      expect(fake.sentParamsFor("skills/list"), {
        "cwds": ["/work/sample"],
      });
      expect(fake.sentParamsFor("turn/start")["input"], [
        {"type": "text", "text": r"$review staged changes", "text_elements": <Object?>[]},
        {"type": "skill", "name": "review", "path": "/work/sample/.agents/skills/review/SKILL.md"},
      ]);
      expect(fake.sentParamsFor("turn/start")["collaborationMode"], {
        "mode": "plan",
        "settings": {
          "model": "gpt-5.4",
          "reasoning_effort": "medium",
        },
      });
    });

    group("an effort Codex no longer lists", () {
      const models = _Response(
        result: {
          "data": [
            {
              "id": "gpt-5.5",
              "displayName": "GPT-5.5",
              "hidden": false,
              "isDefault": true,
              "supportedReasoningEfforts": [
                {"reasoningEffort": "low", "description": "Fast"},
              ],
            },
            {
              "id": "gpt-5.4",
              "displayName": "GPT-5.4",
              "hidden": false,
              "isDefault": false,
              "supportedReasoningEfforts": [
                {"reasoningEffort": "high", "description": "Deep"},
              ],
            },
          ],
        },
      );
      const turn = _Response(
        result: {
          "turn": {"id": "u-effort"},
        },
      );
      _Response resumed({required String effort}) => _Response(
        result: {
          "thread": {"id": "t-effort", "cwd": "/work/sample"},
          "model": "gpt-5.5",
          "reasoningEffort": effort,
        },
      );
      Future<void> send({required String model, required String effort, required String text}) => plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-effort",
        parts: [PluginPromptPart.text(text: text)],
        variant: PluginSessionVariant(id: effort),
        agent: null,
        model: (providerID: "openai", modelID: model),
      );
      final isRefused = throwsA(isA<PluginStaleOptionsException>());
      Matcher sentWith({required String model, required String effort}) => containsPair("collaborationMode", {
        "mode": "default",
        "settings": {"model": model, "reasoning_effort": effort},
      });

      Future<void> listModels() async {
        await plugin.initialize();
        await plugin.getProviders(projectId: "/work/sample");
      }

      test("is refused for a prompt and a command, by the efforts of the model it is sent with", () async {
        fake.respondInOrder([const _Response(result: _initOk), models, resumed(effort: "low")]);
        await listModels();

        // Only the other model lists "high".
        await expectLater(send(model: "gpt-5.5", effort: "high", text: "go on"), isRefused);
        await expectLater(
          plugin.sendCommand(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: false,
            promptId: "prompt-2",
            sessionId: "t-effort",
            command: "review",
            arguments: "",
            userVisibleArguments: null,
            variant: const PluginSessionVariant(id: "high"),
            agent: null,
            model: (providerID: "openai", modelID: "gpt-5.5"),
          ),
          isRefused,
        );
        expect(fake.sentMethods, isNot(contains("turn/start")));
      });

      test("is sent before Codex's models were read", () async {
        fake.respondInOrder([const _Response(result: _initOk), resumed(effort: "low"), turn]);

        await send(model: "gpt-5.5", effort: "high", text: "go on");

        expect(fake.sentParamsFor("turn/start"), sentWith(model: "gpt-5.5", effort: "high"));
      });

      test("is sent when it is the session's own", () async {
        fake.respondInOrder([const _Response(result: _initOk), models, resumed(effort: "high"), turn]);
        await listModels();

        await send(model: "gpt-5.5", effort: "high", text: "go on");

        expect(fake.sentParamsFor("turn/start"), sentWith(model: "gpt-5.5", effort: "high"));
      });

      test("does not refuse a model that is gone, nor typed text that looks like a command", () async {
        fake.respondInOrder([const _Response(result: _initOk), models, resumed(effort: "low"), turn, turn]);
        await listModels();

        await send(model: "gpt-gone", effort: "high", text: r"$gone and /gone are typed");

        expect(fake.sentParamsFor("turn/start"), sentWith(model: "gpt-gone", effort: "high"));
      });
    });

    test("native compaction clears pending turn evidence", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-compact", "cwd": "/work/sample"},
          },
        ),
        const _Response(result: {}),
      ]);

      final settled = plugin.events
          .where((event) => event is BridgeSsePromptSettled)
          .cast<BridgeSsePromptSettled>()
          .first;
      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-compact",
        command: "compact",
        arguments: "",
        userVisibleArguments: null,
        variant: null,
        agent: null,
        model: null,
      );
      final settlement = await settled.timeout(const Duration(seconds: 1));
      expect(settlement.sessionID, "t-compact");
      expect(settlement.promptID, "prompt-1");
      final idle = plugin.events.firstWhere(
        (event) => event is BridgeSseSessionStatus && event.status is PluginSessionStatusIdle,
      );
      fake.pushNotification("thread/status/changed", {
        "threadId": "t-compact",
        "status": {"type": "active"},
      });
      fake.pushNotification("thread/status/changed", {
        "threadId": "t-compact",
        "status": {"type": "idle"},
      });
      await idle.timeout(const Duration(seconds: 1));

      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("compactSession compacts a quiet thread natively and refuses a running one", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-compact", "cwd": "/work/sample"},
          },
        ),
        const _Response(result: {}),
      ]);

      expect(
        await plugin.compactSession(accountId: null, sessionId: "t-compact", promptId: "prompt-1"),
        PluginCompactionResult.accepted,
      );
      expect(fake.sentMethods.where((method) => method == "thread/compact/start"), hasLength(1));

      final busy = plugin.events.firstWhere(
        (event) => event is BridgeSseSessionStatus && event.status is PluginSessionStatusBusy,
      );
      fake.pushNotification("thread/status/changed", {
        "threadId": "t-compact",
        "status": {"type": "active"},
      });
      await busy.timeout(const Duration(seconds: 1));

      expect(
        await plugin.compactSession(accountId: null, sessionId: "t-compact", promptId: "prompt-2"),
        PluginCompactionResult.sessionBusy,
      );
      expect(fake.sentMethods.where((method) => method == "thread/compact/start"), hasLength(1));
    });

    test("a live event emitted during the first turn is scoped to the new session's directory", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "t-live",
              "cwd": "/other/proj",
              "createdAt": 1700000000,
              "updatedAt": 1700000000,
              "name": null,
            },
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);
      // codex can emit a cwd-less notification while turn/start is still in
      // flight and before any rollout exists on disk — the thread directory
      // must already be recorded so the event maps to the session's real
      // project instead of the launch cwd.
      fake.onRequest = (method) {
        if (method == "turn/start") {
          fake.pushNotification("thread/name/updated", {
            "threadId": "t-live",
            "threadName": "First title",
          });
        }
      };
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);

      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/other/proj",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "go")],
        userVisibleText: "go",
        variant: null,
        agent: null,
        model: null,
      );
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      final updated = events.whereType<BridgeSseSessionUpdated>().single;
      expect(updated.info["projectID"], equals("/other/proj"));
    });

    test("renameSession keeps a fresh non-launch session on its own project before the rollout is flushed", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "t-sub",
              "cwd": "/work/sample/packages/core",
              "createdAt": 1700000000,
              "updatedAt": 1700000000,
              "name": null,
            },
          },
        ),
        const _Response(result: {}),
      ]);

      final created = await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample/packages/core",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      expect(created.projectID, equals("/work/sample/packages/core"));

      // codexHome is empty — no rollout has been flushed — yet the rename
      // response must still attribute the session to its real project rather
      // than the launch cwd, proving the in-memory thread→directory map is
      // consulted before the disk rollout.
      final renamed = await plugin.renameSession(sessionId: "t-sub", title: "Renamed");
      expect(renamed.projectID, equals("/work/sample/packages/core"));
      expect(renamed.directory, equals("/work/sample/packages/core"));
    });

    test("renameSession retries beyond the initial rollout flush window", () async {
      const emptyRolloutResponse = _Response(
        error: {
          "code": -32603,
          "message":
              "failed to set thread name: Fatal error: failed to update thread metadata "
              "t-empty-rollout: thread-store internal error: failed to read session metadata "
              "/tmp/rollout-t-empty-rollout.jsonl: rollout at "
              "/tmp/rollout-t-empty-rollout.jsonl is empty",
        },
      );
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-empty-rollout"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
        emptyRolloutResponse,
        emptyRolloutResponse,
        emptyRolloutResponse,
        emptyRolloutResponse,
        emptyRolloutResponse,
        emptyRolloutResponse,
        const _Response(result: {}),
      ]);

      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "start")],
        userVisibleText: "start",
        variant: null,
        agent: null,
        model: null,
      );
      final renamed = await plugin.renameSession(
        sessionId: "t-empty-rollout",
        title: "Renamed",
      );

      expect(renamed.title, equals("Renamed"));
      expect(fake.sentMethods.where((method) => method == "thread/name/set"), hasLength(7));
    });

    test("renameSession does not retry unrelated RPC failures", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          error: {
            "code": -32603,
            "message": "failed to set thread name: state database is unavailable",
          },
        ),
        const _Response(result: {}),
      ]);

      await expectLater(
        plugin.renameSession(sessionId: "t-failed", title: "Renamed"),
        throwsA(
          isA<CodexRpcException>().having(
            (error) => error.message,
            "message",
            contains("state database is unavailable"),
          ),
        ),
      );

      expect(fake.sentMethods.where((method) => method == "thread/name/set"), hasLength(1));
    });

    test("renameSession bounds a stalled retry by the rollout deadline", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          error: {
            "code": -32603,
            "message":
                "failed to read session metadata /tmp/rollout.jsonl: "
                "rollout at /tmp/rollout.jsonl is empty",
          },
        ),
        const _Response(respond: false),
      ]);
      final stopwatch = Stopwatch()..start();

      await expectLater(
        plugin.renameSession(sessionId: "t-stalled", title: "Renamed").timeout(const Duration(seconds: 4)),
        throwsA(isA<TimeoutException>()),
      );

      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 3)));
    });

    test("archiveSession keeps Codex rollout history available", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(result: {}),
      ]);

      await plugin.archiveSession(sessionId: "t-archive");

      expect(fake.sentMethods, isEmpty);
    });

    test("sendPrompt hydrates persisted child ancestry when resuming", () async {
      // The child was never observed in this plugin instance, so resume is the
      // canonical source for both its mapper context and tracker ancestry.
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "model": "gpt-5.4-mini",
            "modelProvider": "openai",
            "thread": {
              "id": "t-existing-child",
              "parentThreadId": "t-existing-root",
              "threadSource": "subAgent",
            },
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-existing-child",
        parts: const [PluginPromptPart.text(text: "go on")],
        variant: null,
        agent: null,
        model: null,
      );

      final methods = fake.sentMethods;
      expect(methods, equals(["initialize", "config/read", "thread/resume", "turn/start"]));
      expect(fake.sentParamsFor("thread/resume")["threadId"], equals("t-existing-child"));
      expect(fake.sentParamsFor("turn/start")["threadId"], equals("t-existing-child"));
      expect(plugin.currentWorkState, PluginWorkState.busy);
      final statuses = await plugin.getSessionStatuses();
      expect(statuses["t-existing-child"], isA<PluginSessionStatusBusy>());
      expect(statuses["t-existing-root"], isA<PluginSessionStatusBusy>());
      final summary = plugin.getActiveSessionsSummary();
      expect(summary.single.activeSessions.single.id, "t-existing-root");
      expect(summary.single.activeSessions.single.childSessionIds, ["t-existing-child"]);

      final renamed = plugin.events
          .where(
            (event) => event is BridgeSseSessionUpdated && event.info["id"] == "t-existing-child",
          )
          .cast<BridgeSseSessionUpdated>()
          .first;
      fake.pushNotification("thread/name/updated", {
        "threadId": "t-existing-child",
        "threadName": "Resumed child",
      });
      expect(shared.Session.fromJson((await renamed).info).parentID, "t-existing-root");

      final permissionAsked = plugin.events
          .where(
            (event) => event is BridgeSsePermissionAsked && event.sessionID == "t-existing-child",
          )
          .cast<BridgeSsePermissionAsked>()
          .first;
      fake.pushServerRequest(
        id: 299,
        method: "item/commandExecution/requestApproval",
        params: {
          "threadId": "t-existing-child",
          "turnId": "u-1",
          "itemId": "resumed-child-permission",
          "command": "ls",
        },
      );
      final asked = await permissionAsked;
      expect(asked.displaySessionId, "t-existing-root");
      final pending = await plugin.getPendingPermissions(sessionId: "t-existing-root");
      expect(pending.single.sessionID, "t-existing-child");
      expect(pending.single.displaySessionId, "t-existing-root");
    });

    test("connection startup hydrates persisted child approval routing", () async {
      const rootId = "019a0000-1111-2222-3333-000000000001";
      const childId = "019a0000-1111-2222-3333-000000000002";
      void writeRollout({
        required String id,
        required String? parentId,
        required String? threadSource,
      }) {
        final rollout = File(
          p.join(
            codexHome.path,
            "sessions/2026/09/03/rollout-2026-09-03T12-00-00-$id.jsonl",
          ),
        )..createSync(recursive: true);
        rollout.writeAsStringSync(
          "${jsonEncode({
            "type": "session_meta",
            "payload": {
              "id": id,
              "timestamp": "2026-09-03T12:00:00Z",
              "cwd": "/work/sample",
              "parent_thread_id": ?parentId,
              "thread_source": ?threadSource,
            },
          })}\n",
        );
      }

      writeRollout(id: rootId, parentId: null, threadSource: null);
      writeRollout(id: childId, parentId: rootId, threadSource: "subagent");
      fake.respondInOrder([
        const _Response(result: _initOk),
      ]);
      await plugin.initialize();

      final permissionAsked = plugin.events
          .where(
            (event) => event is BridgeSsePermissionAsked && event.sessionID == childId,
          )
          .cast<BridgeSsePermissionAsked>()
          .first;
      fake.pushServerRequest(
        id: 300,
        method: "item/commandExecution/requestApproval",
        params: {
          "threadId": childId,
          "turnId": "persisted-child-turn",
          "itemId": "persisted-child-permission",
          "command": "ls",
        },
      );

      final asked = await permissionAsked.timeout(const Duration(seconds: 1));
      expect(asked.displaySessionId, rootId);
      final pending = await plugin.getPendingPermissions(sessionId: rootId);
      expect(pending.single.sessionID, childId);
      expect(pending.single.displaySessionId, rootId);
      final summary = plugin.getActiveSessionsSummary();
      final active = summary.single.activeSessions.single;
      expect(active.id, rootId);
      expect(active.mainAgentRunning, isFalse);
      expect(active.awaitingInput, isTrue);
    });

    test("sendPrompt treats an omitted agent as Default so it replaces Plan mode", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "model": "gpt-5.4-mini",
            "modelProvider": "openai",
            "thread": {"id": "t-default-mode"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-default"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-default-mode",
        parts: const [PluginPromptPart.text(text: "implement it")],
        variant: null,
        agent: null,
        model: null,
      );

      final params = fake.sentParamsFor("turn/start");
      expect(params.containsKey("model"), isFalse);
      expect(params.containsKey("effort"), isFalse);
      expect(params["collaborationMode"], {
        "mode": "default",
        "settings": {
          "model": "gpt-5.4-mini",
        },
      });
    });

    test("sendPrompt names the user message so codex echoes the prompt id", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "model": "gpt-5.4-mini",
            "modelProvider": "openai",
            "thread": {"id": "t-client-id"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-client-id"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_1",
        sessionId: "t-client-id",
        parts: const [PluginPromptPart.text(text: "implement it")],
        variant: null,
        agent: null,
        model: null,
      );

      expect(fake.sentParamsFor("turn/start")["clientUserMessageId"], equals("prm_1"));
    });

    test(
      "sendPrompt on an account runs the turn on its server and answers its approvals there",
      () async {
        final clients = <FakeCodexAccountClient>[];
        final accountPlugin = createInjectedCodexPlugin(
          serverUrl: "ws://127.0.0.1:0",
          environment: {"CODEX_HOME": codexHome.path},
          projectCwd: "/work/sample",
          clientFactory: () => CodexAppServerClient(
            serverUrl: "ws://127.0.0.1:0",
            channelFactory: (_) => fake.channel,
            onDisconnected: null,
          ),
          keepaliveInterval: const Duration(seconds: 30),
          toolOutcomeRepository: toolOutcomeRepository,
          runtimeExit: runningCodexRuntime,
          accountServers: fakeAccountServers(
            stateDirectory: p.join(codexHome.path, "state"),
            sharedHome: codexHome.path,
            clients: clients,
            skillRoots: const [],
            results: const {
              "thread/resume": {
                "model": "gpt-5.4-mini",
                "modelProvider": "openai",
                "thread": {"id": "t-account"},
              },
              "turn/start": {
                "turn": {"id": "u-account"},
              },
            },
          ),
        );
        addTearDown(accountPlugin.dispose);
        fake.respondInOrder([const _Response(result: _initOk)]);

        await accountPlugin.sendPrompt(
          accountId: "account-a",
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prm_1",
          sessionId: "t-account",
          parts: const [PluginPromptPart.text(text: "implement it")],
          variant: null,
          agent: null,
          model: null,
        );

        final client = clients.single;
        expect(client.requests.map((request) => request.method), containsAllInOrder(["thread/resume", "turn/start"]));
        expect(fake.sentMethods, isNot(contains("turn/start")));

        final asked = accountPlugin.events
            .where((event) => event is BridgeSsePermissionAsked)
            .cast<BridgeSsePermissionAsked>()
            .first;
        client.serverRequestController.add(
          const CodexServerRequest(
            id: 99,
            method: "item/commandExecution/requestApproval",
            params: {"threadId": "t-account", "turnId": "u-account", "itemId": "item-1", "command": "ls"},
          ),
        );
        final permission = await asked.timeout(const Duration(seconds: 1));
        expect(permission.sessionID, "t-account");
        await accountPlugin.replyToPermission(
          requestId: permission.requestID,
          sessionId: "t-account",
          reply: PluginPermissionReply.once,
        );
        await pumpEventQueue();
        expect(client.responses.single.id, 99);
      },
      skip: Platform.isWindows ? "account homes link entries" : null,
    );

    test(
      "stopping an account's processes ends its turn, withdraws its approvals and moves its session to the shared server",
      () async {
        final clients = <FakeCodexAccountClient>[];
        final accountPlugin = createInjectedCodexPlugin(
          serverUrl: "ws://127.0.0.1:0",
          environment: {"CODEX_HOME": codexHome.path},
          projectCwd: "/work/sample",
          clientFactory: () => CodexAppServerClient(
            serverUrl: "ws://127.0.0.1:0",
            channelFactory: (_) => fake.channel,
            onDisconnected: null,
          ),
          keepaliveInterval: const Duration(seconds: 30),
          toolOutcomeRepository: toolOutcomeRepository,
          runtimeExit: runningCodexRuntime,
          accountServers: fakeAccountServers(
            stateDirectory: p.join(codexHome.path, "state"),
            sharedHome: codexHome.path,
            clients: clients,
            skillRoots: const [],
            results: const {
              "thread/resume": {
                "model": "gpt-5.4-mini",
                "modelProvider": "openai",
                "thread": {"id": "t-account"},
              },
              "turn/start": {
                "turn": {"id": "u-account"},
              },
            },
          ),
        );
        addTearDown(accountPlugin.dispose);
        fake.respondInOrder([const _Response(result: _initOk)]);

        await accountPlugin.sendPrompt(
          accountId: "account-a",
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prm_1",
          sessionId: "t-account",
          parts: const [PluginPromptPart.text(text: "implement it")],
          variant: null,
          agent: null,
          model: null,
        );

        final client = clients.single;
        expect(client.requests.map((request) => request.method), containsAllInOrder(["thread/resume", "turn/start"]));
        expect(fake.sentMethods, isNot(contains("turn/start")));

        final asked = accountPlugin.events
            .where((event) => event is BridgeSsePermissionAsked)
            .cast<BridgeSsePermissionAsked>()
            .first;
        client.serverRequestController.add(
          const CodexServerRequest(
            id: 99,
            method: "item/commandExecution/requestApproval",
            params: {"threadId": "t-account", "turnId": "u-account", "itemId": "item-1", "command": "ls"},
          ),
        );
        final permission = await asked.timeout(const Duration(seconds: 1));
        expect((await accountPlugin.getSessionStatuses())["t-account"], const PluginSessionStatus.busy());
        final removedRow = accountPlugin.events
            .where((event) => event is BridgeSseMessageUpdated && event.info is PluginMessageError)
            .cast<BridgeSseMessageUpdated>()
            .first;

        await accountPlugin.stopAccountProcesses(accountId: "account-a");
        await pumpEventQueue();

        expect(client.disposed, isTrue);
        switch ((await removedRow.timeout(const Duration(seconds: 1))).info) {
          case PluginMessageError(:final sessionID, :final id, :final errorName, :final errorMessage, :final kind):
            expect(
              (sessionID, id, errorName, kind),
              ("t-account", "u-account", "AccountRemoved", PluginErrorKind.failure),
            );
            expect(errorMessage, CodexEventMapper.accountRemovedMessage);
          default:
            fail("not an error row");
        }
        expect((await accountPlugin.getSessionStatuses())["t-account"], isNot(const PluginSessionStatus.busy()));
        expect(await accountPlugin.getPendingPermissions(sessionId: "t-account"), isEmpty);
        await accountPlugin.replyToPermission(
          requestId: permission.requestID,
          sessionId: "t-account",
          reply: PluginPermissionReply.once,
        );
        await pumpEventQueue();
        expect(client.responses, isEmpty);

        // The session's binding now reads the computer's login.
        fake.respondInOrder([
          const _Response(
            result: {
              "model": "gpt-5.4-mini",
              "modelProvider": "openai",
              "thread": {"id": "t-account"},
            },
          ),
          const _Response(
            result: {
              "turn": {"id": "u-shared"},
            },
          ),
        ]);
        await accountPlugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prm_2",
          sessionId: "t-account",
          parts: const [PluginPromptPart.text(text: "go on")],
          variant: null,
          agent: null,
          model: null,
        );
        expect(fake.sentMethods, containsAllInOrder(["thread/resume", "turn/start"]));
        expect(clients, hasLength(1));
      },
      skip: Platform.isWindows ? "account homes link entries" : null,
    );

    /// A plugin running turn u-account of t-account on account-a's server.
    Future<(CodexPlugin, FakeCodexAccountClient)> turnOnAccount() async {
      final clients = <FakeCodexAccountClient>[];
      final accountPlugin = createInjectedCodexPlugin(
        serverUrl: "ws://127.0.0.1:0",
        environment: {"CODEX_HOME": codexHome.path},
        projectCwd: "/work/sample",
        clientFactory: () => CodexAppServerClient(
          serverUrl: "ws://127.0.0.1:0",
          channelFactory: (_) => fake.channel,
          onDisconnected: null,
        ),
        keepaliveInterval: const Duration(seconds: 30),
        toolOutcomeRepository: toolOutcomeRepository,
        runtimeExit: runningCodexRuntime,
        accountServers: fakeAccountServers(
          stateDirectory: p.join(codexHome.path, "state"),
          sharedHome: codexHome.path,
          clients: clients,
          skillRoots: const [],
          results: const {
            "thread/resume": {
              "model": "gpt-5.4-mini",
              "modelProvider": "openai",
              "thread": {"id": "t-account"},
            },
            "turn/start": {
              "turn": {"id": "u-account"},
            },
          },
        ),
      );
      addTearDown(accountPlugin.dispose);
      fake.respondInOrder([const _Response(result: _initOk)]);
      await accountPlugin.sendPrompt(
        accountId: "account-a",
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_1",
        sessionId: "t-account",
        parts: const [PluginPromptPart.text(text: "implement it")],
        variant: null,
        agent: null,
        model: null,
      );
      final client = clients.single;
      client.notificationController.add(
        const CodexServerNotification(
          method: "turn/started",
          params: {
            "threadId": "t-account",
            "turn": {"id": "u-account"},
          },
        ),
      );
      await pumpEventQueue();
      return (accountPlugin, client);
    }

    test("an account server's rate limits are not the computer's own allowance", () async {
      final (accountPlugin, client) = await turnOnAccount();
      final events = <BridgeSseEvent>[];
      final refused = Completer<BridgeSseSessionQuotaBlocked>();
      final subscription = accountPlugin.events.listen((event) {
        events.add(event);
        if (event is BridgeSseSessionQuotaBlocked) refused.complete(event);
      });
      final resetsAt = DateTime.now().toUtc().add(const Duration(days: 2)).millisecondsSinceEpoch ~/ 1000;
      final weekly = {"usedPercent": 100, "windowDurationMins": 10080, "resetsAt": resetsAt};
      CodexServerNotification update({required String? reachedType}) => CodexServerNotification(
        method: "account/rateLimits/updated",
        params: {
          "rateLimits": {"limitId": "codex", "primary": weekly, "rateLimitReachedType": reachedType},
        },
      );

      client.notificationController.add(update(reachedType: "rate_limit_reached"));
      await pumpEventQueue();
      expect(events.whereType<BridgeSseWeeklyAllowanceChanged>(), isEmpty);

      // The computer's own update in between changes nothing for the account's turn.
      final ownUpdate = update(reachedType: null);
      fake.pushNotification(ownUpdate.method, ownUpdate.params);
      await pumpEventQueue();
      expect(events.whereType<BridgeSseWeeklyAllowanceChanged>(), hasLength(1));

      client.notificationController.add(
        const CodexServerNotification(
          method: "turn/completed",
          params: {
            "threadId": "t-account",
            "turn": {
              "id": "u-account",
              "status": "failed",
              "error": {"message": "You’ve hit your usage limit.", "codexErrorInfo": "usageLimitExceeded"},
            },
          },
        ),
      );
      // The turn's end waits for its rollout file, which never comes here.
      final reset = (await refused.future).interruption.reset;
      await subscription.cancel();
      expect(
        reset,
        isA<PluginQuotaResetKnown>().having(
          (reset) => reset.resetAt,
          "resetAt",
          DateTime.fromMillisecondsSinceEpoch(resetsAt * 1000, isUtc: true),
        ),
      );
    });

    test("a shutdown mid-reply hands over the streamed text without a stopped row", () async {
      final (accountPlugin, client) = await turnOnAccount();
      for (final delta in ["The first ", "paragraph"]) {
        client.notificationController.add(
          CodexServerNotification(
            method: "item/agentMessage/delta",
            params: {"threadId": "t-account", "turnId": "u-account", "itemId": "i-partial", "delta": delta},
          ),
        );
      }
      await pumpEventQueue();
      final events = <BridgeSseEvent>[];
      final subscription = accountPlugin.events.listen(events.add);

      final interruption = accountPlugin.interruptActiveWork(budget: const Duration(seconds: 2));
      await pumpEventQueue();
      client.notificationController.add(
        const CodexServerNotification(
          method: "turn/completed",
          params: {
            "threadId": "t-account",
            "turn": {"id": "u-account", "status": "interrupted"},
          },
        ),
      );
      await interruption;
      await pumpEventQueue();
      await subscription.cancel();

      expect(
        events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part),
        [
          isA<PluginMessagePartText>()
              .having((part) => part.messageID, "messageID", "i-partial")
              .having((part) => part.text, "text", "The first paragraph"),
        ],
      );
      // The reply's own message only: a Stopped row belongs to a user's Stop.
      expect(events.whereType<BridgeSseMessageUpdated>().map((event) => event.info), [
        isA<PluginMessageAssistant>().having((message) => message.id, "id", "i-partial"),
      ]);
    });

    test(
      "removing an account mid-reply keeps the streamed text before the account-removed row",
      () async {
        final (accountPlugin, client) = await turnOnAccount();
        client.notificationController.add(
          const CodexServerNotification(
            method: "item/agentMessage/delta",
            params: {
              "threadId": "t-account",
              "turnId": "u-account",
              "itemId": "i-partial",
              "delta": "The first paragraph",
            },
          ),
        );
        await pumpEventQueue();
        final events = <BridgeSseEvent>[];
        final subscription = accountPlugin.events.listen(events.add);

        await accountPlugin.stopAccountProcesses(accountId: "account-a");
        await pumpEventQueue();
        await subscription.cancel();

        final snapshot = events.indexWhere(
          (event) =>
              event is BridgeSseMessagePartUpdated &&
              switch (event.part) {
                PluginMessagePartText(:final messageID, :final text) =>
                  messageID == "i-partial" && text == "The first paragraph",
                _ => false,
              },
        );
        final removed = events.indexWhere(
          (event) =>
              event is BridgeSseMessageUpdated &&
              switch (event.info) {
                PluginMessageError(:final errorName) => errorName == "AccountRemoved",
                _ => false,
              },
        );
        expect(snapshot, isNonNegative);
        expect(removed, greaterThan(snapshot));
        // The removal's own row is the turn's one row: its failed completion
        // adds no fallback row over it.
        expect(
          events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).whereType<PluginMessageError>(),
          hasLength(1),
        );
      },
      skip: Platform.isWindows ? "account homes link entries" : null,
    );

    test(
      "an account server that exits on its own ends its running turn with a failed row",
      () async {
        final (accountPlugin, client) = await turnOnAccount();
        client.notificationController.add(
          const CodexServerNotification(
            method: "item/agentMessage/delta",
            params: {
              "threadId": "t-account",
              "turnId": "u-account",
              "itemId": "i-partial",
              "delta": "The first paragraph",
            },
          ),
        );
        await pumpEventQueue();
        expect(accountPlugin.currentWorkState, PluginWorkState.busy);
        final events = <BridgeSseEvent>[];
        final subscription = accountPlugin.events.listen(events.add);
        final idle = accountPlugin.events.firstWhere((event) => event is BridgeSseSessionIdle);

        client.exit.complete(1);
        await idle.timeout(const Duration(seconds: 2));
        await subscription.cancel();

        final rows = events
            .whereType<BridgeSseMessageUpdated>()
            .map((event) => event.info)
            .whereType<PluginMessageError>();
        switch (rows.single) {
          case PluginMessageError(:final sessionID, :final id, :final errorMessage, :final kind):
            expect((sessionID, id, kind), ("t-account", "u-account", PluginErrorKind.failure));
            expect(errorMessage, CodexEventMapper.turnFailedMessage);
        }
        final snapshot = events.indexWhere(
          (event) =>
              event is BridgeSseMessagePartUpdated &&
              switch (event.part) {
                PluginMessagePartText(:final messageID) => messageID == "i-partial",
                _ => false,
              },
        );
        expect(snapshot, isNonNegative);
        expect(
          snapshot,
          lessThan(
            events.indexWhere((event) => event is BridgeSseMessageUpdated && event.info is PluginMessageError),
          ),
        );
        expect((await accountPlugin.getSessionStatuses())["t-account"], isNot(const PluginSessionStatus.busy()));
        expect(accountPlugin.currentWorkState, PluginWorkState.idle);
      },
      skip: Platform.isWindows ? "account homes link entries" : null,
    );

    for (final (:statusFirst, :spawnQueued, :serverExits) in [
      for (final serverExits in const [false, true]) ...[
        (statusFirst: false, spawnQueued: false, serverExits: serverExits),
        (statusFirst: true, spawnQueued: false, serverExits: serverExits),
        (statusFirst: false, spawnQueued: true, serverExits: serverExits),
      ],
    ]) {
      test(
        "${serverExits ? "an account server exiting on its own" : "removing an account"} idles a busy sub-agent "
        "with no turn yet (status first: $statusFirst, spawn still queued: $spawnQueued)",
        () async {
          final (accountPlugin, client) = await turnOnAccount();
          const childId = "019a0000-1111-2222-3333-aaaaaaaaaaab";
          const status = CodexServerNotification(
            method: "thread/status/changed",
            params: {
              "threadId": childId,
              "status": {"type": "active", "activeFlags": <Object?>[]},
            },
          );
          const spawn = CodexServerNotification(
            method: "item/started",
            params: {
              "threadId": "t-account",
              "turnId": "u-account",
              "item": {
                "type": "subAgentActivity",
                "id": "call_spawn",
                "kind": "started",
                "agentThreadId": childId,
                "agentPath": "/root/sleeper",
                "model": "gpt-5.6-codex-mini",
                "reasoningEffort": "low",
              },
            },
          );
          if (statusFirst) client.notificationController.add(status);
          client.notificationController.add(spawn);
          // A queued spawn registers its child only after the removal began.
          if (!spawnQueued) {
            await pumpEventQueue();
            expect(accountPlugin.currentWorkState, PluginWorkState.busy);
          }

          if (serverExits) {
            final idle = accountPlugin.workState.firstWhere((state) => state == PluginWorkState.idle);
            client.exit.complete(1);
            await idle.timeout(const Duration(seconds: 2));
          } else {
            await accountPlugin.stopAccountProcesses(accountId: "account-a");
          }
          await pumpEventQueue();

          final statuses = await accountPlugin.getSessionStatuses();
          expect(statuses[childId], isNot(const PluginSessionStatus.busy()));
          expect(statuses["t-account"], isNot(const PluginSessionStatus.busy()));
          expect(accountPlugin.currentWorkState, PluginWorkState.idle);
        },
        skip: Platform.isWindows ? "account homes link entries" : null,
      );
    }

    test("sendPrompt joins adjacent text parts a blank line apart, in order", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-joined"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-joined"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_joined",
        sessionId: "t-joined",
        parts: const [
          PluginPromptPart.text(text: "Compare these."),
          PluginPromptPart.text(text: " "),
          PluginPromptPart.text(text: 'Attached file "a.txt": `/u/a.txt`'),
          PluginPromptPart.fileData(mime: "image/png", base64: "AQID", filename: "shot.png"),
          PluginPromptPart.text(text: 'Attached file "b.txt": `/u/b.txt`'),
        ],
        variant: null,
        agent: null,
        model: null,
      );

      expect(fake.sentParamsFor("turn/start")["input"], [
        {
          "type": "text",
          "text": 'Compare these.\n\nAttached file "a.txt": `/u/a.txt`',
          "text_elements": <Object?>[],
        },
        {"type": "image", "url": "data:image/png;base64,AQID"},
        {"type": "text", "text": 'Attached file "b.txt": `/u/b.txt`', "text_elements": <Object?>[]},
      ]);
    });

    test("collaboration mode stamps live messages with its resolved rollout model", () async {
      const sessionId = "019a0000-1111-2222-3333-eeeeeeeeeeee";
      File(p.join(codexHome.path, "config.toml")).writeAsStringSync(
        'model = "gpt-global"\nmodel_provider = "openai"\n',
      );
      final rollout = File(
        p.join(
          codexHome.path,
          "sessions/2026/07/24/rollout-2026-07-24T08-00-00-$sessionId.jsonl",
        ),
      )..createSync(recursive: true);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "type": "session_meta",
          "payload": {
            "id": sessionId,
            "timestamp": "2026-07-24T08:00:00Z",
            "cwd": "/work/sample",
            "model_provider": "openai",
          },
        })}\n"
        "${jsonEncode({
          "type": "turn_context",
          "payload": {"model": "gpt-session"},
        })}\n",
      );
      final resolvedFake = _FakeAppServer();
      const serverUrl = "ws://127.0.0.1:0";
      final resolvedPlugin = createInjectedCodexPlugin(
        serverUrl: serverUrl,
        environment: {"CODEX_HOME": codexHome.path},
        projectCwd: "/work/sample",
        clientFactory: () => CodexAppServerClient(
          serverUrl: serverUrl,
          channelFactory: (_) => resolvedFake.channel,
          onDisconnected: null,
        ),
        keepaliveInterval: const Duration(seconds: 30),
        toolOutcomeRepository: createMemoryCodexToolOutcomeRepository(),
        runtimeExit: runningCodexRuntime,
      );
      addTearDown(resolvedPlugin.dispose);
      resolvedFake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": sessionId, "modelProvider": "openai"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-resolved"},
          },
        ),
      ]);
      final events = <BridgeSseEvent>[];
      final subscription = resolvedPlugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      await resolvedPlugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "plan this")],
        variant: null,
        agent: "Plan",
        model: null,
      );
      resolvedFake.pushNotification("item/completed", {
        "threadId": sessionId,
        "turnId": "u-resolved",
        "item": {
          "type": "agentMessage",
          "id": "i-resolved",
          "text": "The plan",
        },
      });
      await Future<void>.delayed(Duration.zero);

      final messageEvent = events.whereType<BridgeSseMessageUpdated>().single;
      final message = messageEvent.info as PluginMessageAssistant;
      expect(message.modelID, "gpt-session");
    });

    test("sendCommand marks an accepted turn busy before notifications arrive", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-command"},
          },
        ),
        // skills/list: no skill to name.
        const _Response(result: {"data": <Object?>[]}),
        const _Response(
          result: {
            "turn": {"id": "u-command"},
          },
        ),
      ]);

      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-command",
        command: "review",
        arguments: "recent changes",
        userVisibleArguments: null,
        variant: null,
        agent: null,
        model: null,
      );

      expect(plugin.currentWorkState, PluginWorkState.busy);
    });

    test("forced interruption includes an accepted command before turn/started arrives", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-command-force"},
          },
        ),
        // skills/list: no skill to name.
        const _Response(result: {"data": <Object?>[]}),
        const _Response(
          result: {
            "turn": {"id": "u-command-force"},
          },
        ),
        const _Response(result: null),
      ]);
      await plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-command-force",
        command: "review",
        arguments: "recent changes",
        userVisibleArguments: null,
        variant: null,
        agent: null,
        model: null,
      );
      var interruptionCompleted = false;

      final interruption = plugin
          .interruptActiveWork(budget: const Duration(seconds: 2))
          .whenComplete(() => interruptionCompleted = true);
      for (var attempt = 0; attempt < 100 && !fake.sentMethods.contains("turn/interrupt"); attempt++) {
        await Future<void>.delayed(Duration.zero);
      }

      expect(fake.sentMethods, contains("turn/interrupt"));
      expect(fake.sentParamsFor("turn/interrupt"), {
        "threadId": "t-command-force",
        "turnId": "u-command-force",
      });
      expect(interruptionCompleted, isFalse);

      fake.pushNotification("turn/completed", {
        "threadId": "t-command-force",
        "turn": {"id": "u-command-force"},
      });

      expect(await interruption, {"t-command-force"});
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("turn/start rejection does not mark the plugin busy", () async {
      fake.respondInOrder([const _Response(result: _initOk)]);
      await plugin.initialize();
      expect(plugin.currentWorkState, PluginWorkState.idle);
      fake.respondInOrder([
        const _Response(
          result: {
            "thread": {"id": "t-rejected"},
          },
        ),
        const _Response(error: {"code": -32000, "message": "turn rejected"}),
      ]);

      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "t-rejected",
          parts: const [PluginPromptPart.text(text: "go on")],
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(isA<CodexThreadRequestException>()),
      );

      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("a resume rejected for another model provider fails the send as a 409 naming both", () async {
      fake.respondInOrder([const _Response(result: _initOk)]);
      await plugin.initialize();
      // Recorded from codex-cli 0.167.1 with an isolated CODEX_HOME: a thread
      // started under provider alpha, resumed with beta configured.
      fake.respondInOrder([
        const _Response(
          error: {
            "code": -32600,
            "data": {"type": "modelProviderMismatch", "modelProvider": "alpha", "currentModelProvider": "beta"},
            "message": "This chat uses alpha, but your current provider is beta. Switch to alpha to continue.",
          },
        ),
      ]);

      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "t-other-provider",
          parts: const [PluginPromptPart.text(text: "go on")],
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(
          isA<CodexModelProviderMismatchException>()
              .having((error) => error.statusCode, "statusCode", 409)
              .having((error) => error.threadProvider, "threadProvider", "alpha")
              .having((error) => error.currentProvider, "currentProvider", "beta")
              .having((error) => error.message, "message", allOf(contains("alpha"), contains("beta")))
              .having((error) => error.cause, "cause", isA<CodexRpcException>()),
        ),
      );
      expect(fake.sentMethods, isNot(contains("turn/start")));
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("a resume refused because another Codex app holds the thread fails the send as open elsewhere", () async {
      fake.respondInOrder([const _Response(result: _initOk)]);
      await plugin.initialize();
      // Recorded from codex-cli 0.174.0 with an isolated CODEX_HOME: a second
      // app-server resuming a thread the first one still holds.
      fake.respondInOrder([
        const _Response(
          error: {"code": -32600, "message": "thread t-held already has an active writer"},
        ),
      ]);
      Future<void> send() => plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-held",
        parts: const [PluginPromptPart.text(text: "go on")],
        variant: null,
        agent: null,
        model: null,
      );

      await expectLater(
        send(),
        throwsA(
          isA<PluginSessionOpenElsewhereException>()
              .having((error) => error.statusCode, "statusCode", 409)
              .having((error) => error.userFacingReason, "userFacingReason", contains("another Codex app"))
              .having((error) => error.cause, "cause", isA<CodexRpcException>()),
        ),
      );
      expect(fake.sentMethods, isNot(contains("turn/start")));
      expect(plugin.currentWorkState, PluginWorkState.idle);

      // Once the other app lets go, a retry resumes the thread again.
      fake.respondInOrder([
        const _Response(
          result: {
            "thread": {"id": "t-held"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);
      await send();
      expect(fake.sentMethods.where((method) => method == "thread/resume"), hasLength(2));
      expect(fake.sentMethods, contains("turn/start"));
    });

    test("accepted turn remains busy through delayed start and clears on completion", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-delayed"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-delayed"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-delayed",
        parts: const [PluginPromptPart.text(text: "go on")],
        variant: null,
        agent: null,
        model: null,
      );
      expect(plugin.currentWorkState, PluginWorkState.busy);

      fake.pushNotification("turn/started", {
        "threadId": "t-delayed",
        "turn": {"id": "u-delayed"},
      });
      await Future<void>.delayed(Duration.zero);
      expect(plugin.currentWorkState, PluginWorkState.busy);

      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      fake.pushNotification("turn/completed", {"threadId": "t-delayed"});
      await idle.timeout(const Duration(seconds: 1));
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("completion received before turn/start response prevents stale provisional busy", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-early-complete"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-early-complete"},
          },
        ),
      ]);
      fake.onRequest = (method) {
        if (method == "turn/start") {
          fake.pushNotification("turn/completed", {"threadId": "t-early-complete"});
        }
      };

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-early-complete",
        parts: const [PluginPromptPart.text(text: "quick task")],
        variant: null,
        agent: null,
        model: null,
      );
      await plugin.workState.firstWhere((state) => state == PluginWorkState.idle).timeout(const Duration(seconds: 1));

      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("delete invalidates an in-flight turn response until the backend recreates the thread", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-deleted"},
          },
        ),
      ]);
      fake.holdNextResponse("turn/start");
      final turnStarted = Completer<void>();
      fake.onRequest = (method) {
        if (method == "turn/start" && !turnStarted.isCompleted) {
          turnStarted.complete();
        }
      };

      final send = plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-deleted",
        parts: const [PluginPromptPart.text(text: "quick task")],
        variant: null,
        agent: null,
        model: null,
      );
      await turnStarted.future;
      await plugin.deleteSession("t-deleted");

      fake.respondToHeld(
        "turn/start",
        const _Response(
          result: {
            "turn": {"id": "u-deleted"},
          },
        ),
      );
      await send;
      expect(plugin.currentWorkState, PluginWorkState.idle);

      fake.respondInOrder([
        const _Response(
          result: {
            "thread": {"id": "t-deleted"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-recreated"},
          },
        ),
      ]);
      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "new lifecycle")],
        userVisibleText: "new lifecycle",
        variant: null,
        agent: null,
        model: null,
      );
      expect(plugin.currentWorkState, PluginWorkState.busy);
    });

    test("a damaged request gets an error answer, and the next one still asks", () async {
      final logs = <String>[];
      final previousSink = Log.sink;
      addTearDown(() => Log.sink = previousSink);
      Log.sink = logs.add;
      await connectWithPendingPermission(threadId: "t-damaged");
      const method = "item/commandExecution/requestApproval";
      final asked = plugin.events.firstWhere(
        (event) => event is BridgeSsePermissionAsked && event.description.contains("next"),
      );

      // Not an object, so the client cannot read it.
      fake
        ..pushServerRequest(id: 100, method: method, params: ["private words"])
        // The approval registry fails on a reason that is not text.
        ..pushServerRequest(
          id: 101,
          method: method,
          params: {
            "threadId": "t-damaged",
            "reason": ["private words"],
          },
        )
        ..pushServerRequest(id: 102, method: method, params: {"threadId": "t-damaged", "command": "next"});
      await asked.timeout(const Duration(seconds: 1));

      expect(fake.serverResponseFor(100)["error"], containsPair("code", -32600));
      expect(fake.serverResponseFor(101)["error"], containsPair("code", -32602));
      expect(logs.join(), isNot(contains("private words")));
    });

    test("deleting a thread rejects its pending approval and clears work state", () async {
      await connectWithPendingPermission(threadId: "t-delete-pending");

      await plugin.deleteSession("t-delete-pending");
      await Future<void>.delayed(Duration.zero);

      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(await plugin.getPendingPermissions(sessionId: "t-delete-pending"), isEmpty);
      expect(fake.serverResponseFor(99)["result"], {"decision": "decline"});
    });

    test("archiving a thread rejects its pending approval and clears work state", () async {
      await connectWithPendingPermission(threadId: "t-archive-pending");
      final summaryInvalidated = plugin.events.where((event) => event is BridgeSseProjectUpdated).first;

      await plugin.archiveSession(sessionId: "t-archive-pending");

      await summaryInvalidated.timeout(const Duration(seconds: 1));
      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(await plugin.getPendingPermissions(sessionId: "t-archive-pending"), isEmpty);
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(fake.serverResponseFor(99)["result"], {"decision": "decline"});
    });

    test("a closed thread rejects its pending approval and clears work state", () async {
      await connectWithPendingPermission(threadId: "t-close-pending");
      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);

      fake.pushNotification("thread/closed", {"threadId": "t-close-pending"});

      await idle.timeout(const Duration(seconds: 1));
      expect(await plugin.getPendingPermissions(sessionId: "t-close-pending"), isEmpty);
      expect(fake.serverResponseFor(99)["result"], {"decision": "decline"});
    });

    test("only the error codex gives up with clears busy and emits the failure message", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-terminal"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-terminal"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-terminal",
        parts: const [PluginPromptPart.text(text: "go on")],
        variant: null,
        agent: null,
        model: null,
      );
      expect(plugin.currentWorkState, PluginWorkState.busy);

      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      final visibleError = plugin.events
          .where((event) => event is BridgeSseMessageUpdated)
          .cast<BridgeSseMessageUpdated>()
          .map((event) => event.info)
          .where((message) => message is PluginMessageError)
          .cast<PluginMessageError>()
          .first;
      final events = <BridgeSseEvent>[];
      final eventsSubscription = plugin.events.listen(events.add);
      addTearDown(eventsSubscription.cancel);
      // As codex 0.179.0 reports a dropped connection it reopens by itself.
      fake.pushNotification("error", {
        "threadId": "t-terminal",
        "turnId": "u-terminal",
        "error": {
          "message": "Reconnecting... 1/5",
          "codexErrorInfo": {
            "responseStreamDisconnected": {"httpStatusCode": null},
          },
        },
        "willRetry": true,
      });
      // Notifications are handled in order, so this one shows the error was.
      final handled = plugin.events.firstWhere((event) => event is BridgeSseCommandCatalogUpdated);
      fake.pushNotification("skills/changed", const {});
      await handled.timeout(const Duration(seconds: 1));
      expect(plugin.currentWorkState, PluginWorkState.busy);
      expect(events.whereType<BridgeSseSessionError>(), isEmpty);
      expect(events.whereType<BridgeSseSessionIdle>(), isEmpty);

      fake.pushNotification("error", {
        "threadId": "t-terminal",
        "turnId": "u-terminal",
        "error": {"message": "turn failed"},
        "willRetry": false,
      });
      fake.pushNotification("turn/completed", {
        "threadId": "t-terminal",
        "turn": {
          "id": "u-terminal",
          "status": "failed",
          "error": {"message": "turn failed"},
        },
      });

      await idle.timeout(const Duration(seconds: 1));
      final error = await visibleError.timeout(const Duration(seconds: 1));
      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(error.id, "u-terminal");
      expect(error.errorMessage, "turn failed");
    });

    test("sendPrompt does not re-resume a thread created in this run", () async {
      // createSession (no parts) loads the thread; a follow-up turn must reuse
      // it without a redundant resume round-trip.
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-fresh"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-fresh",
        parts: const [PluginPromptPart.text(text: "continue")],
        variant: null,
        agent: null,
        model: null,
      );

      expect(fake.sentMethods, equals(["initialize", "config/read", "thread/start", "turn/start"]));
      expect(fake.sentMethods, isNot(contains("thread/resume")));
    });

    test("turn/start 'thread not found' triggers a resume and one retry", () async {
      // A thread the plugin believes is loaded but the app-server has dropped:
      // the first turn/start fails, then resume + retry must recover it.
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-dropped"},
          },
        ),
        const _Response(error: {"code": -32600, "message": "thread not found"}),
        const _Response(
          result: {
            "model": "gpt-5.5",
            "modelProvider": "openai",
            "thread": {"id": "t-dropped"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-2"},
          },
        ),
      ]);

      // createSession with no parts marks t-dropped as loaded.
      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-dropped",
        parts: const [PluginPromptPart.text(text: "are you there")],
        variant: null,
        agent: null,
        model: null,
      );

      expect(
        fake.sentMethods,
        equals([
          "initialize",
          "config/read",
          "thread/start",
          "turn/start",
          "config/read",
          "thread/resume",
          "turn/start",
        ]),
      );
    });

    test("scoped confirm rejects before effects with exact descendant and named-thread state", () async {
      await connectWithScopedTree(
        activeSessionIds: {_scopeRootId, _scopeChildId, _scopeGrandchildId},
        pendingInputSessionIds: {_scopeRootId, _scopeChildId},
      );

      final runningRoot = await plugin.abortSession(
        sessionId: _scopeRootId,
        subAgents: PluginAbortSubAgentPolicy.confirm,
        useAtomicStop: true,
        knownSubAgentSessionIds: {_scopeChildId, _scopeGrandchildId, _scopeInactiveChildId},
      );

      expect(
        runningRoot,
        isA<PluginAbortRejectedSubAgentsRunning>()
            .having((result) => result.runningSubAgentCount, "runningSubAgentCount", 2)
            .having((result) => result.mainAgentRunning, "mainAgentRunning", isTrue)
            .having((result) => result.mainAgentOnlySupported, "mainAgentOnlySupported", isTrue),
      );
      expect(fake.sentMethods.where((method) => method == "turn/interrupt"), isEmpty);
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeRootId)).map((permission) => permission.sessionID).toSet(),
        {_scopeRootId, _scopeChildId},
      );

      fake.pushNotification("turn/completed", {
        "threadId": _scopeRootId,
        "turn": {"id": "turn-$_scopeRootId"},
      });
      PluginAbortResult idleRoot = runningRoot;
      for (var attempt = 0; attempt < 100; attempt++) {
        idleRoot = await plugin.abortSession(
          sessionId: _scopeRootId,
          subAgents: PluginAbortSubAgentPolicy.confirm,
          useAtomicStop: false,
          knownSubAgentSessionIds: {_scopeChildId, _scopeGrandchildId, _scopeInactiveChildId},
        );
        if (idleRoot case PluginAbortRejectedSubAgentsRunning(mainAgentRunning: false)) break;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      expect(
        idleRoot,
        isA<PluginAbortRejectedSubAgentsRunning>()
            .having((result) => result.runningSubAgentCount, "runningSubAgentCount", 2)
            .having((result) => result.mainAgentRunning, "mainAgentRunning", isTrue)
            .having((result) => result.mainAgentOnlySupported, "mainAgentOnlySupported", isTrue),
      );
      expect(fake.sentMethods.where((method) => method == "turn/interrupt"), isEmpty);
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeRootId)).map((permission) => permission.sessionID).toSet(),
        {_scopeRootId, _scopeChildId},
      );
    });

    test("scoped confirm counts pending-input-only tracked and bridge-known descendants", () async {
      await connectWithScopedTree(
        activeSessionIds: const {},
        pendingInputSessionIds: {_scopeChildId, _scopeBridgeKnownId},
      );

      final result = await plugin.abortSession(
        sessionId: _scopeRootId,
        subAgents: PluginAbortSubAgentPolicy.confirm,
        useAtomicStop: false,
        knownSubAgentSessionIds: {_scopeChildId, _scopeBridgeKnownId},
      );

      expect(
        result,
        isA<PluginAbortRejectedSubAgentsRunning>()
            .having((result) => result.runningSubAgentCount, "runningSubAgentCount", 2)
            .having((result) => result.mainAgentRunning, "mainAgentRunning", isFalse)
            .having((result) => result.mainAgentOnlySupported, "mainAgentOnlySupported", isTrue),
      );
      expect(fake.sentMethods.where((method) => method == "turn/interrupt"), isEmpty);
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeChildId)).map((permission) => permission.sessionID),
        [_scopeChildId],
      );
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeBridgeKnownId)).map((permission) => permission.sessionID),
        [_scopeBridgeKnownId],
      );
    });

    test("scoped keep interrupts the named pending permission's exact native turn", () async {
      await connectWithScopedTree(
        activeSessionIds: const {},
        pendingInputSessionIds: {_scopeRootId, _scopeChildId, _scopeBridgeKnownId},
      );
      fake.respondInOrder([const _Response(result: null)]);

      final result = await plugin.abortSession(
        sessionId: _scopeRootId,
        subAgents: PluginAbortSubAgentPolicy.keep,
        useAtomicStop: false,
        knownSubAgentSessionIds: {_scopeChildId, _scopeBridgeKnownId},
      );

      expect(result, const PluginAbortAccepted(workKept: true, subAgentsHandled: false));
      expect(fake.sentParamsForAll(method: "turn/interrupt"), [
        {"threadId": _scopeRootId, "turnId": "turn-$_scopeRootId"},
      ]);
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeRootId)).map((permission) => permission.sessionID),
        [_scopeChildId],
      );
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeBridgeKnownId)).map((permission) => permission.sessionID),
        [_scopeBridgeKnownId],
      );

      fake.pushNotification("turn/started", {
        "threadId": _scopeRootId,
        "turn": {"id": "turn-after-pending-only-stop"},
      });
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        fake.sentParamsForAll(method: "turn/interrupt"),
        [
          {"threadId": _scopeRootId, "turnId": "turn-$_scopeRootId"},
        ],
        reason: "exact pending-turn interruption must not fence a later turn start",
      );
    });

    test("scoped stop interrupts a pending user-input request's exact native turn", () async {
      await connectWithScopedTree(activeSessionIds: const {});
      final asked = plugin.events.where((event) => event is BridgeSseQuestionAsked).first;
      fake.pushServerRequest(
        id: 700,
        method: "item/tool/requestUserInput",
        params: {
          "threadId": _scopeRootId,
          "turnId": "native-question-turn",
          "itemId": "question-item",
          "questions": [
            {"id": "scope", "header": "Scope", "question": "Which scope?"},
          ],
        },
      );
      await asked.timeout(const Duration(seconds: 1));
      fake.respondInOrder([const _Response(result: null)]);

      final result = await plugin.abortSession(
        sessionId: _scopeRootId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );

      expect(result, const PluginAbortAccepted(workKept: false, subAgentsHandled: false));
      expect(fake.sentParamsForAll(method: "turn/interrupt"), [
        {"threadId": _scopeRootId, "turnId": "native-question-turn"},
      ]);
      expect(await plugin.getPendingQuestions(sessionId: _scopeRootId), isEmpty);

      fake.pushNotification("turn/started", {
        "threadId": _scopeRootId,
        "turn": {"id": "later-unrelated-turn"},
      });
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fake.sentParamsForAll(method: "turn/interrupt"), [
        {"threadId": _scopeRootId, "turnId": "native-question-turn"},
      ]);
    });

    test("scoped keep stops only a running named thread and preserves descendant work", () async {
      await connectWithScopedTree(
        activeSessionIds: {_scopeRootId, _scopeChildId, _scopeGrandchildId, _scopeSiblingId},
        pendingInputSessionIds: {_scopeRootId, _scopeChildId},
      );
      fake.respondInOrder([const _Response(result: null)]);

      final result = await plugin.abortSession(
        sessionId: _scopeRootId,
        subAgents: PluginAbortSubAgentPolicy.keep,
        useAtomicStop: true,
        knownSubAgentSessionIds: {_scopeChildId, _scopeGrandchildId, _scopeInactiveChildId},
      );

      expect(result, const PluginAbortAccepted(workKept: true, subAgentsHandled: false));
      expect(fake.sentParamsForAll(method: "turn/interrupt"), [
        {"threadId": _scopeRootId, "turnId": "turn-$_scopeRootId"},
      ]);
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeRootId)).map((permission) => permission.sessionID),
        [_scopeChildId],
      );
      final statuses = await plugin.getSessionStatuses();
      expect(statuses[_scopeChildId], isA<PluginSessionStatusBusy>());
      expect(statuses[_scopeGrandchildId], isA<PluginSessionStatusBusy>());
      expect(statuses[_scopeSiblingId], isA<PluginSessionStatusBusy>());
    });

    test("scoped stop fans out across active and pending-input descendants but excludes outside scope", () async {
      await connectWithScopedTree(
        activeSessionIds: {
          _scopeAncestorId,
          _scopeRootId,
          _scopeChildId,
          _scopeGrandchildId,
          _scopeSiblingId,
        },
        pendingInputSessionIds: {
          _scopeAncestorId,
          _scopeRootId,
          _scopeChildId,
          _scopeGrandchildId,
          _scopeInactiveChildId,
          _scopeSiblingId,
          _scopeBridgeKnownId,
        },
      );
      fake.respondInOrder(List.filled(5, const _Response(result: null)));

      final result = await plugin.abortSession(
        sessionId: _scopeRootId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: true,
        knownSubAgentSessionIds: {
          _scopeChildId,
          _scopeGrandchildId,
          _scopeInactiveChildId,
          _scopeBridgeKnownId,
        },
      );

      expect(result, const PluginAbortAccepted(workKept: false, subAgentsHandled: false));
      expect(
        fake.sentParamsForAll(method: "turn/interrupt").toSet(),
        {
          {"threadId": _scopeRootId, "turnId": "turn-$_scopeRootId"},
          {"threadId": _scopeChildId, "turnId": "turn-$_scopeChildId"},
          {"threadId": _scopeGrandchildId, "turnId": "turn-$_scopeGrandchildId"},
          {"threadId": _scopeInactiveChildId, "turnId": "turn-$_scopeInactiveChildId"},
          {"threadId": _scopeBridgeKnownId, "turnId": "turn-$_scopeBridgeKnownId"},
        },
      );
      expect(
        (await plugin.getPendingPermissions(sessionId: _scopeAncestorId))
            .map((permission) => permission.sessionID)
            .toSet(),
        {_scopeAncestorId, _scopeSiblingId},
      );
      expect(await plugin.getPendingPermissions(sessionId: _scopeInactiveChildId), isEmpty);
      expect(await plugin.getPendingPermissions(sessionId: _scopeBridgeKnownId), isEmpty);
    });

    test("named-child policy scopes confirmation and stop to its own descendants", () async {
      await connectWithScopedTree(
        activeSessionIds: {
          _scopeAncestorId,
          _scopeRootId,
          _scopeChildId,
          _scopeGrandchildId,
          _scopeSiblingId,
        },
      );

      final confirmation = await plugin.abortSession(
        sessionId: _scopeChildId,
        subAgents: PluginAbortSubAgentPolicy.confirm,
        useAtomicStop: false,
        knownSubAgentSessionIds: {_scopeGrandchildId},
      );
      expect(
        confirmation,
        isA<PluginAbortRejectedSubAgentsRunning>()
            .having((result) => result.runningSubAgentCount, "runningSubAgentCount", 1)
            .having((result) => result.mainAgentRunning, "mainAgentRunning", isTrue),
      );
      fake.respondInOrder(List.filled(2, const _Response(result: null)));

      final result = await plugin.abortSession(
        sessionId: _scopeChildId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: {_scopeGrandchildId},
      );

      expect(result, const PluginAbortAccepted(workKept: false, subAgentsHandled: false));
      expect(
        fake.sentParamsForAll(method: "turn/interrupt").map((params) => params["threadId"]).toSet(),
        {_scopeChildId, _scopeGrandchildId},
      );
    });

    test("scoped stop starts every snapshot interrupt and surfaces the original failure", () async {
      await connectWithScopedTree(
        activeSessionIds: {_scopeRootId, _scopeChildId, _scopeGrandchildId},
      );
      fake.respondInOrder([
        const _Response(error: {"code": -32603, "message": "root interrupt failed"}),
        const _Response(result: null),
        const _Response(result: null),
      ]);

      await expectLater(
        plugin.abortSession(
          sessionId: _scopeRootId,
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: true,
          knownSubAgentSessionIds: {_scopeChildId, _scopeGrandchildId},
        ),
        throwsA(
          isA<CodexRpcException>()
              .having((error) => error.code, "code", -32603)
              .having((error) => error.message, "message", "root interrupt failed"),
        ),
      );
      expect(
        fake.sentParamsForAll(method: "turn/interrupt").map((params) => params["threadId"]).toSet(),
        {_scopeRootId, _scopeChildId, _scopeGrandchildId},
      );
    });

    test("stop and headless interruption fence an in-flight root turn admission", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "root-pending-turn", "cwd": "/work/sample"},
          },
        ),
      ]);
      await plugin.initialize();
      fake.holdNextResponse("turn/start");
      final send = plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-pending-turn",
        sessionId: "root-pending-turn",
        parts: const [PluginPromptPart.text(text: "long task")],
        variant: null,
        agent: null,
        model: null,
      );
      // The send first resolves the rollout to tail, which may scan the catalog.
      for (var attempt = 0; attempt < 400 && !fake.sentMethods.contains("turn/start"); attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(
        await plugin.abortSession(
          sessionId: "root-pending-turn",
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        ),
        const PluginAbortAccepted(workKept: false, subAgentsHandled: false),
      );
      expect(fake.sentMethods, isNot(contains("turn/interrupt")));
      var headlessFinished = false;
      final headless = plugin
          .interruptActiveWork(budget: const Duration(seconds: 2))
          .whenComplete(() => headlessFinished = true);
      await Future<void>.delayed(Duration.zero);
      expect(headlessFinished, isFalse);

      fake.respondInOrder([const _Response(result: null)]);
      fake.respondToHeld(
        "turn/start",
        const _Response(
          result: {
            "turn": {"id": "pending-turn-id"},
          },
        ),
      );
      await send;
      fake.pushNotification("turn/started", {
        "threadId": "root-pending-turn",
        "turn": {"id": "pending-turn-id"},
      });
      for (var attempt = 0; attempt < 100 && !fake.sentMethods.contains("turn/interrupt"); attempt++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(fake.sentParamsFor("turn/interrupt"), {
        "threadId": "root-pending-turn",
        "turnId": "pending-turn-id",
      });
      expect(headlessFinished, isFalse);

      fake.pushNotification("turn/completed", {
        "threadId": "root-pending-turn",
        "turn": {"id": "pending-turn-id"},
      });
      expect(await headless, {"root-pending-turn"});
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("abortSession calls turn/interrupt on the active turn", () async {
      // First the connection + a sendPrompt that triggers turn/started
      // notification, so the plugin knows the turn id to abort. `t-1` is
      // unknown to this run, so the prompt resumes it before the turn.
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-1"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-active"},
          },
        ),
        const _Response(result: null),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-1",
        parts: const [PluginPromptPart.text(text: "long task")],
        variant: null,
        agent: null,
        model: null,
      );

      // Simulate codex emitting turn/started so the plugin captures the turn id.
      fake.pushNotification("turn/started", {
        "threadId": "t-1",
        "turn": {"id": "u-active"},
      });
      // Give the event subscription a microtask to process.
      await Future<void>.delayed(Duration.zero);

      await plugin.abortSession(
        sessionId: "t-1",
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );

      expect(fake.sentMethods, contains("turn/interrupt"));
      final params = fake.sentParamsFor("turn/interrupt");
      expect(params["threadId"], equals("t-1"));
      expect(params["turnId"], equals("u-active"));
    });

    for (final server in ["sesori_bridge", "other"]) {
      test("a script that only called a $server tool leaves the tool's row, live and after a reload", () async {
        const sessionId = "019a0000-1111-2222-3333-ffffffffffff";
        final rollout = File(
          p.join(codexHome.path, "sessions/2026/12/31/rollout-2026-12-31T08-00-00-$sessionId.jsonl"),
        )..createSync(recursive: true);
        void append({required String type, required Map<String, Object?> payload}) => rollout.writeAsStringSync(
          "${jsonEncode({"timestamp": "2026-12-31T08:00:00Z", "type": type, "payload": payload})}\n",
          mode: FileMode.append,
        );
        append(
          type: "session_meta",
          payload: {
            "id": sessionId,
            "timestamp": "2026-12-31T08:00:00Z",
            "cwd": "/work/sample",
            "model_provider": "openai",
            "cli_version": "0.180.0",
          },
        );
        fake.respondInOrder([
          const _Response(result: _initOk),
          const _Response(
            result: {
              "thread": {"id": sessionId, "cwd": "/work/sample"},
            },
          ),
          const _Response(
            result: {
              "turn": {"id": "u-1"},
            },
          ),
        ]);
        await plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: sessionId,
          parts: const [PluginPromptPart.text(text: "which tasks are there?")],
          variant: null,
          agent: null,
          model: null,
        );
        fake.pushNotification("turn/started", {
          "threadId": sessionId,
          "turn": {"id": "u-1"},
        });
        final toolRow = plugin.events.firstWhere(
          (event) => event is BridgeSseMessagePartUpdated && event.part.messageID == "exec-1",
        );
        final removed = plugin.events.firstWhere((event) => event is BridgeSseMessageRemoved);
        const result = {
          "content": [
            {"type": "text", "text": "No scheduled tasks."},
          ],
          "isError": false,
        };
        fake.pushNotification("item/completed", {
          "threadId": sessionId,
          "turnId": "u-1",
          "item": {
            "type": "mcpToolCall",
            "id": "exec-1",
            "server": server,
            "tool": "list_tasks",
            "status": "completed",
            "arguments": <String, Object?>{},
            "result": result,
          },
        });
        append(
          type: "response_item",
          payload: {
            "type": "custom_tool_call",
            "call_id": "call-1",
            "name": "exec",
            "input": "text(JSON.stringify(await tools.mcp__${server}__list_tasks({})));",
          },
        );
        append(
          type: "event_msg",
          payload: {
            "type": "item_completed",
            "thread_id": sessionId,
            "turn_id": "u-1",
            "item": {
              "type": "McpToolCall",
              "id": "exec-1",
              "server": server,
              "tool": "list_tasks",
              "status": "completed",
              "result": result,
            },
          },
        );
        append(
          type: "response_item",
          payload: {
            "type": "custom_tool_call_output",
            "call_id": "call-1",
            "output": [
              {"type": "input_text", "text": "Script completed\nWall time 0.1 seconds\nOutput:\n"},
              {"type": "input_text", "text": jsonEncode(result)},
            ],
          },
        );
        expect(
          await removed,
          isA<BridgeSseMessageRemoved>().having((event) => event.messageID, "messageID", "call-1"),
        );
        final replayed = (await plugin.getSessionMessages(sessionId)).expand((message) => message.parts).toList();
        expect(replayed, hasLength(1));
        expect(
          await toolRow,
          isA<BridgeSseMessagePartUpdated>().having((event) => event.part, "part", replayed.single),
        );
      });
    }

    test("a Stop ends the turn with one stopped row, live and after a reload", () async {
      const sessionId = "019a0000-1111-2222-3333-eeeeeeeeeeee";
      final rollout = File(
        p.join(codexHome.path, "sessions/2026/11/15/rollout-2026-11-15T08-00-00-$sessionId.jsonl"),
      )..createSync(recursive: true);
      void append(Map<String, Object?> line) =>
          rollout.writeAsStringSync("${jsonEncode(line)}\n", mode: FileMode.append);
      append({
        "timestamp": "2026-11-15T08:00:00Z",
        "type": "session_meta",
        "payload": {
          "id": sessionId,
          "timestamp": "2026-11-15T08:00:00Z",
          "cwd": "/work/sample",
          "model_provider": "openai",
          "cli_version": "0.169.0",
        },
      });
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": sessionId, "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-stopped"},
          },
        ),
        const _Response(result: null),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "write an essay")],
        variant: null,
        agent: null,
        model: null,
      );
      fake.pushNotification("turn/started", {
        "threadId": sessionId,
        "turn": {"id": "u-stopped"},
      });
      fake.pushNotification("item/agentMessage/delta", {
        "threadId": sessionId,
        "itemId": "i-partial",
        "delta": "The first paragraph",
      });
      await Future<void>.delayed(Duration.zero);
      final emittedEvents = <BridgeSseEvent>[];
      final eventSubscription = plugin.events.listen(emittedEvents.add);
      final idle = plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);

      await plugin.abortSession(
        sessionId: sessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      append({
        "timestamp": "2026-11-15T08:00:09Z",
        "type": "event_msg",
        "payload": {"type": "turn_aborted", "turn_id": "u-stopped", "reason": "interrupted"},
      });
      fake.pushNotification("turn/completed", {
        "threadId": sessionId,
        "turn": {"id": "u-stopped", "status": "interrupted", "startedAt": 1794729600, "completedAt": 1794729609},
      });
      await idle;

      final live = emittedEvents
          .whereType<BridgeSseMessageUpdated>()
          .map((event) => event.info)
          .whereType<PluginMessageError>()
          .single;
      expect(live.id, "u-stopped");
      expect(live.kind, PluginErrorKind.stopped);
      final stoppedIndex = emittedEvents.indexWhere(
        (event) => event is BridgeSseMessageUpdated && event.info is PluginMessageError,
      );
      expect(emittedEvents.indexWhere((event) => event is BridgeSseSessionIdle), greaterThan(stoppedIndex));
      // The streamed reply gets its final snapshot before the stopped row.
      final snapshotIndex = emittedEvents.indexWhere(
        (event) =>
            event is BridgeSseMessagePartUpdated &&
            event.part is PluginMessagePartText &&
            event.part.messageID == "i-partial",
      );
      expect(snapshotIndex, inInclusiveRange(0, stoppedIndex - 1));
      expect(
        (emittedEvents[snapshotIndex] as BridgeSseMessagePartUpdated).part,
        isA<PluginMessagePartText>().having((part) => part.text, "text", "The first paragraph"),
      );

      final replayed = (await plugin.getSessionMessages(sessionId))
          .map((message) => message.info)
          .whereType<PluginMessageError>()
          .single;
      expect(replayed.id, live.id);
      expect(replayed.kind, PluginErrorKind.stopped);
      await eventSubscription.cancel();
    });

    test("a turn Codex's approvals reviewer ended shows Codex's reason and leaves the next turn alone", () async {
      const sessionId = "019a0000-1111-2222-3333-dddddddddddd";
      const reason =
          "Automatic approval review rejected too many approval requests for this turn "
          "(3 consecutive, 3 in the last 50 reviews); interrupting the turn.";
      final rollout = File(
        p.join(codexHome.path, "sessions/2026/11/15/rollout-2026-11-15T08-00-00-$sessionId.jsonl"),
      )..createSync(recursive: true);
      void append(Map<String, Object?> line) =>
          rollout.writeAsStringSync("${jsonEncode(line)}\n", mode: FileMode.append);
      append({
        "timestamp": "2026-11-15T08:00:00Z",
        "type": "session_meta",
        "payload": {
          "id": sessionId,
          "timestamp": "2026-11-15T08:00:00Z",
          "cwd": "/work/sample",
          "model_provider": "openai",
          "cli_version": "0.179.0",
        },
      });
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": sessionId, "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-refused"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-next"},
          },
        ),
      ]);
      Future<void> prompt({required String promptId}) => plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: promptId,
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "clean up")],
        variant: null,
        agent: null,
        model: null,
      );
      await prompt(promptId: "prompt-1");
      final errorRows = <PluginMessageError>[];
      final eventSubscription = plugin.events.listen((event) {
        if (event case BridgeSseMessageUpdated(:final PluginMessageError info)) errorRows.add(info);
      });
      var idle = plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);

      for (final message in ["Automatic approval review denied (risk: high, authorization: low): No.", reason]) {
        fake.pushNotification("guardianWarning", {"threadId": sessionId, "message": message});
      }
      await Future<void>.delayed(Duration.zero);
      expect(errorRows, isEmpty);
      append({
        "timestamp": "2026-11-15T08:00:09Z",
        "type": "event_msg",
        "payload": {
          "type": "turn_aborted",
          "turn_id": "u-refused",
          "reason": "interrupted",
        },
      });
      fake.pushNotification("turn/completed", {
        "threadId": sessionId,
        "turn": {
          "id": "u-refused",
          "status": "interrupted",
          "error": null,
        },
      });
      await idle;

      idle = plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);
      await prompt(promptId: "prompt-2");
      fake.pushNotification("turn/completed", {
        "threadId": sessionId,
        "turn": {"id": "u-next", "status": "interrupted", "error": null},
      });
      await idle;

      expect(errorRows.single.id, "u-refused");
      expect(errorRows.single.kind, PluginErrorKind.failure);
      expect(errorRows.single.errorName, "CodexError");
      expect(errorRows.single.errorMessage, reason);
      // The history keeps the live row over this one, which has the same id.
      final replayed = (await plugin.getSessionMessages(sessionId))
          .map((message) => message.info)
          .whereType<PluginMessageError>()
          .single;
      expect(replayed.id, "u-refused");
      expect(replayed.kind, PluginErrorKind.stopped);
      await eventSubscription.cancel();
    });

    test("forced interruption includes an accepted turn before turn/started arrives", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-force", "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-force"},
          },
        ),
        const _Response(result: null),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-force",
        parts: const [PluginPromptPart.text(text: "long task")],
        variant: null,
        agent: null,
        model: null,
      );
      var interruptionCompleted = false;
      final emittedEvents = <BridgeSseEvent>[];
      final eventSubscription = plugin.events.listen(emittedEvents.add);

      final interruption = plugin
          .interruptActiveWork(budget: const Duration(seconds: 2))
          .whenComplete(() => interruptionCompleted = true);
      for (var attempt = 0; attempt < 100 && !fake.sentMethods.contains("turn/interrupt"); attempt++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(fake.sentMethods, contains("turn/interrupt"));
      expect(interruptionCompleted, isFalse);

      fake.pushNotification("turn/completed", {
        "threadId": "t-force",
        "turn": {"id": "u-force", "status": "interrupted"},
      });

      expect(await interruption, {"t-force"});
      expect(plugin.currentWorkState, PluginWorkState.idle);
      // A shutdown's interrupt is no user Stop, so it never says Stopped.
      expect(
        emittedEvents.whereType<BridgeSseMessageUpdated>().map((event) => event.info),
        isNot(contains(isA<PluginMessageError>())),
      );
      await eventSubscription.cancel();
    });

    test("delayed prior terminal notifications preserve a newer accepted turn", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-overlap", "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-prior"},
          },
        ),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-overlap",
        parts: const [PluginPromptPart.text(text: "first task")],
        variant: null,
        agent: null,
        model: null,
      );
      final firstIdle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      fake.pushNotification("turn/completed", {
        "threadId": "t-overlap",
        "turn": {"id": "u-prior"},
      });
      await firstIdle.timeout(const Duration(seconds: 1));

      fake.respondInOrder([
        const _Response(
          result: {
            "turn": {"id": "u-current"},
          },
        ),
        const _Response(result: null),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-overlap",
        parts: const [PluginPromptPart.text(text: "second task")],
        variant: null,
        agent: null,
        model: null,
      );
      expect(plugin.currentWorkState, PluginWorkState.busy);

      fake.pushNotification("turn/completed", {
        "threadId": "t-overlap",
        "turn": {"id": "u-prior"},
      });
      fake.pushNotification("thread/status/changed", {
        "threadId": "t-overlap",
        "status": {"type": "idle"},
      });
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(plugin.currentWorkState, PluginWorkState.busy);
      final interruption = plugin.interruptActiveWork(budget: const Duration(seconds: 2));
      for (var attempt = 0; attempt < 100 && !fake.sentMethods.contains("turn/interrupt"); attempt++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(fake.sentParamsFor("turn/interrupt"), {
        "threadId": "t-overlap",
        "turnId": "u-current",
      });

      fake.pushNotification("turn/completed", {
        "threadId": "t-overlap",
        "turn": {"id": "u-current"},
      });
      expect(await interruption, {"t-overlap"});
    });

    test("steered turn response cannot hide the active turn completion", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-steered", "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-active"},
          },
        ),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-steered",
        parts: const [PluginPromptPart.text(text: "first task")],
        variant: null,
        agent: null,
        model: null,
      );
      fake.pushNotification("turn/started", {
        "threadId": "t-steered",
        "turn": {"id": "u-active"},
      });
      await Future<void>.delayed(Duration.zero);

      fake.respondInOrder([
        const _Response(
          result: {
            // Codex <=0.147 returned the submission id even though it steered
            // this input into u-active.
            "turn": {"id": "u-submission"},
          },
        ),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: "t-steered",
        parts: const [PluginPromptPart.text(text: "follow up")],
        variant: null,
        agent: null,
        model: null,
      );

      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      fake.pushNotification("turn/completed", {
        "threadId": "t-steered",
        "turn": {"id": "u-active"},
      });
      await idle.timeout(const Duration(seconds: 1));

      expect((await plugin.getSessionStatuses())["t-steered"], isA<PluginSessionStatusIdle>());
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      await plugin.abortSession(
        sessionId: "t-steered",
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      expect(fake.sentMethods.where((method) => method == "turn/interrupt"), isEmpty);
    });

    test("authoritative turn start replaces a provisional submission id", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-provisional", "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-submission"},
          },
        ),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-provisional",
        parts: const [PluginPromptPart.text(text: "continue active work")],
        variant: null,
        agent: null,
        model: null,
      );

      fake.pushNotification("turn/started", {
        "threadId": "t-provisional",
        "turn": {"id": "u-active"},
      });
      await Future<void>.delayed(Duration.zero);
      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      fake.pushNotification("turn/completed", {
        "threadId": "t-provisional",
        "turn": {"id": "u-active"},
      });
      await idle.timeout(const Duration(seconds: 1));

      expect((await plugin.getSessionStatuses())["t-provisional"], isA<PluginSessionStatusIdle>());
      expect(plugin.getActiveSessionsSummary(), isEmpty);
    });

    test("a fresh turn start replaces a stale active turn before its response", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-stale-active", "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-stale"},
          },
        ),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-stale-active",
        parts: const [PluginPromptPart.text(text: "first task")],
        variant: null,
        agent: null,
        model: null,
      );
      fake.pushNotification("turn/started", {
        "threadId": "t-stale-active",
        "turn": {"id": "u-stale"},
      });
      await Future<void>.delayed(Duration.zero);

      fake.holdNextResponse("turn/start");
      // A fixed number of event-loop turns raced the send's I/O on slow CI;
      // waiting for the request itself guarantees the response is held.
      final freshTurnRequested = Completer<void>();
      fake.onRequest = (method) {
        if (method == "turn/start" && !freshTurnRequested.isCompleted) freshTurnRequested.complete();
      };
      final secondPrompt = plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: "t-stale-active",
        parts: const [PluginPromptPart.text(text: "fresh task")],
        variant: null,
        agent: null,
        model: null,
      );
      await freshTurnRequested.future.timeout(const Duration(seconds: 5));
      fake.pushNotification("thread/status/changed", {
        "threadId": "t-stale-active",
        "status": {"type": "active"},
      });
      fake.pushNotification("turn/started", {
        "threadId": "t-stale-active",
        "turn": {"id": "u-fresh"},
      });
      await Future<void>.delayed(Duration.zero);
      fake.respondToHeld(
        "turn/start",
        const _Response(
          result: {
            "turn": {"id": "u-fresh"},
          },
        ),
      );
      await secondPrompt;

      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      fake.pushNotification("turn/completed", {
        "threadId": "t-stale-active",
        "turn": {"id": "u-fresh"},
      });
      await idle.timeout(const Duration(seconds: 1));

      expect((await plugin.getSessionStatuses())["t-stale-active"], isA<PluginSessionStatusIdle>());
      expect(plugin.getActiveSessionsSummary(), isEmpty);
    });

    test("abort reconciles an already-idle Codex turn", () async {
      const sessionId = "019a0000-1111-2222-3333-cccccccccccc";
      final rollout = File(
        p.join(
          codexHome.path,
          "sessions/2026/07/23/"
          "rollout-2026-07-23T08-00-00-$sessionId.jsonl",
        ),
      )..createSync(recursive: true);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "timestamp": "2026-07-23T08:00:00Z",
          "type": "session_meta",
          "payload": {
            "id": sessionId,
            "timestamp": "2026-07-23T08:00:00Z",
            "cwd": "/work/sample",
            "model_provider": "openai",
            "cli_version": "0.146.0",
          },
        })}\n",
      );
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": sessionId, "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-stale"},
          },
        ),
        const _Response(error: {"code": -32600, "message": "no active turn to interrupt"}),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "task")],
        variant: null,
        agent: null,
        model: null,
      );
      fake.pushNotification("turn/started", {
        "threadId": sessionId,
        "turn": {"id": "u-stale"},
      });
      await Future<void>.delayed(Duration.zero);
      final idleEvent = plugin.events
          .where((event) => event is BridgeSseSessionIdle)
          .cast<BridgeSseSessionIdle>()
          .first;
      final terminalTool = plugin.events
          .where(
            (event) =>
                event is BridgeSseMessagePartUpdated &&
                event.part.messageID == "call-abort" &&
                event.part.state.status == PluginToolStatus.error,
          )
          .cast<BridgeSseMessagePartUpdated>()
          .first;
      final emittedEvents = <BridgeSseEvent>[];
      final eventSubscription = plugin.events.listen(emittedEvents.add);
      rollout.writeAsStringSync(
        "${jsonEncode(_toolCall(
          id: "fc-abort",
          callId: "call-abort",
          name: "exec_command",
          arguments: '{"cmd":"sleep 30"}',
          turnId: "u-stale",
        ))}\n",
        mode: FileMode.append,
      );

      await plugin.abortSession(
        sessionId: sessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );

      expect((await terminalTool.timeout(const Duration(seconds: 1))).part.state.status, PluginToolStatus.error);
      expect((await idleEvent).sessionID, sessionId);
      expect((await plugin.getSessionStatuses())[sessionId], isA<PluginSessionStatusIdle>());
      expect(plugin.currentWorkState, PluginWorkState.idle);
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(emittedEvents.whereType<BridgeSseSessionUpdated>(), hasLength(1));
      // The turn had ended on its own before the Stop, so nothing was stopped.
      expect(
        emittedEvents.whereType<BridgeSseMessageUpdated>().map((event) => event.info),
        isNot(contains(isA<PluginMessageError>())),
      );
      await eventSubscription.cancel();
    });

    test("already-idle reconciliation emits a drained rollout failure", () async {
      const sessionId = "019a0000-1111-2222-3333-dddddddddddd";
      final rollout = File(
        p.join(
          codexHome.path,
          "sessions/2026/08/20/"
          "rollout-2026-08-20T08-00-00-$sessionId.jsonl",
        ),
      )..createSync(recursive: true);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "timestamp": "2026-08-20T08:00:00Z",
          "type": "session_meta",
          "payload": {
            "id": sessionId,
            "timestamp": "2026-08-20T08:00:00Z",
            "cwd": "/work/sample",
            "model_provider": "openai",
            "cli_version": "0.146.0",
          },
        })}\n",
      );
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": sessionId, "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-failed"},
          },
        ),
        const _Response(error: {"code": -32600, "message": "no active turn to interrupt"}),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "task")],
        variant: null,
        agent: null,
        model: null,
      );
      fake.pushNotification("turn/started", {
        "threadId": sessionId,
        "turn": {"id": "u-failed"},
      });
      await Future<void>.delayed(Duration.zero);
      final emittedEvents = <BridgeSseEvent>[];
      final eventSubscription = plugin.events.listen(emittedEvents.add);
      final idle = plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "timestamp": "2026-08-20T08:00:05Z",
          "type": "event_msg",
          "payload": {
            "type": "task_complete",
            "turn_id": "u-failed",
            "error": {"message": "You've hit your usage limit."},
          },
        })}\n",
        mode: FileMode.append,
      );

      await plugin.abortSession(
        sessionId: sessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      await idle;

      final errorIndex = emittedEvents.indexWhere(
        (event) =>
            event is BridgeSseMessageUpdated &&
            switch (event.info) {
              PluginMessageError(errorMessage: "You've hit your usage limit.") => true,
              _ => false,
            },
      );
      final idleIndex = emittedEvents.indexWhere((event) => event is BridgeSseSessionIdle);
      expect(errorIndex, greaterThanOrEqualTo(0));
      expect(idleIndex, greaterThan(errorIndex));
      final error = (emittedEvents[errorIndex] as BridgeSseMessageUpdated).info;
      expect(error.id, "u-failed");
      expect(
        error.time,
        PluginMessageTime(
          created: DateTime.utc(2026, 8, 20, 8, 0, 5).millisecondsSinceEpoch,
          completed: null,
        ),
      );
      await eventSubscription.cancel();
    });

    test("stale abort reconciliation preserves a newer external turn", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-abort-race", "cwd": "/work/sample"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-old"},
          },
        ),
        const _Response(error: {"code": -32600, "message": "no active turn to interrupt"}),
      ]);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-abort-race",
        parts: const [PluginPromptPart.text(text: "old work")],
        variant: null,
        agent: null,
        model: null,
      );
      fake.pushNotification("turn/started", {
        "threadId": "t-abort-race",
        "turn": {"id": "u-old"},
      });
      await Future<void>.delayed(Duration.zero);
      final interruptRequested = Completer<void>();
      fake.onRequest = (method) {
        if (method == "turn/interrupt") interruptRequested.complete();
      };
      final emittedEvents = <BridgeSseEvent>[];
      final eventSubscription = plugin.events.listen(emittedEvents.add);

      final abort = plugin.abortSession(
        sessionId: "t-abort-race",
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      await interruptRequested.future;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      fake.pushNotification("turn/started", {
        "threadId": "t-abort-race",
        "turn": {"id": "u-new"},
      });
      await abort;

      expect((await plugin.getSessionStatuses())["t-abort-race"], isA<PluginSessionStatusBusy>());
      expect(plugin.currentWorkState, PluginWorkState.busy);
      expect(plugin.getActiveSessionsSummary().single.activeSessions.single.id, "t-abort-race");
      expect(emittedEvents.whereType<BridgeSseSessionIdle>(), isEmpty);

      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      fake.pushNotification("turn/completed", {
        "threadId": "t-abort-race",
        "turn": {"id": "u-new"},
      });
      await idle.timeout(const Duration(seconds: 1));
      await eventSubscription.cancel();
    });

    test("turn/start rejects a whitespace-only nested turn id", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-whitespace"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "   "},
          },
        ),
      ]);

      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "t-whitespace",
          parts: const [PluginPromptPart.text(text: "continue")],
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            "message",
            "turn/start response missing turn.id",
          ),
        ),
      );
    });

    test("error waits for terminal rollout history before reporting idle", () async {
      const sessionId = "019a0000-1111-2222-3333-bbbbbbbbbbbb";
      final rollout = File(
        p.join(
          codexHome.path,
          "sessions/2026/07/23/"
          "rollout-2026-07-23T08-00-00-$sessionId.jsonl",
        ),
      )..createSync(recursive: true);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "timestamp": "2026-07-23T08:00:00Z",
          "type": "session_meta",
          "payload": {
            "id": sessionId,
            "timestamp": "2026-07-23T08:00:00Z",
            "cwd": "/work/sample",
            "model_provider": "openai",
            "cli_version": "0.144.1",
          },
        })}\n",
      );
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": sessionId},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-error"},
          },
        ),
      ]);
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "run a tool")],
        variant: null,
        agent: null,
        model: null,
      );
      final record = jsonEncode(
        _toolCall(
          id: "fc-error",
          callId: "call-error",
          name: "exec_command",
          arguments: '{"cmd":"sleep 1"}',
        ),
      );
      final split = record.length ~/ 2;
      rollout.writeAsStringSync(record.substring(0, split), mode: FileMode.append);

      final idle = plugin.workState.firstWhere((state) => state == PluginWorkState.idle);
      final failedTool = plugin.events.firstWhere(
        (event) =>
            event is BridgeSseMessagePartUpdated &&
            event.part.messageID == "call-error" &&
            event.part.state.status == PluginToolStatus.error,
      );
      fake.pushNotification("error", {
        "threadId": sessionId,
        "error": {"message": "turn failed"},
      });
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(plugin.currentWorkState, PluginWorkState.busy);

      rollout.writeAsStringSync("${record.substring(split)}\n", mode: FileMode.append);
      await idle.timeout(const Duration(seconds: 1));
      await failedTool.timeout(const Duration(seconds: 1));
      expect(
        events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.messageID),
        contains("call-error"),
      );
      expect(
        events
            .whereType<BridgeSseMessagePartUpdated>()
            .lastWhere((event) => event.part.messageID == "call-error")
            .part
            .state
            .status,
        PluginToolStatus.error,
      );
    });

    test("notification stream is mapped into bridge events", () async {
      fake.respondInOrder([const _Response(result: _initOk)]);

      // Subscribe BEFORE the connection so buffered events flow.
      final events = <BridgeSseEvent>[];
      final terminalActivityUpdate = Completer<void>();
      var projectUpdates = 0;
      final subscription = plugin.events.listen((event) {
        events.add(event);
        if (event is BridgeSseProjectUpdated) {
          projectUpdates++;
          if (projectUpdates == 2) terminalActivityUpdate.complete();
        }
      });

      // Trigger _ensureConnected.
      await plugin.initialize();

      fake.pushNotification("thread/started", {
        "thread": {
          "id": "t-1",
          "cwd": "/work/sample",
          "createdAt": 1700000000,
          "updatedAt": 1700000000,
        },
      });
      fake.pushNotification("turn/started", {
        "threadId": "t-1",
        "turn": {"id": "u-1", "startedAt": 1700000005},
      });
      await Future<void>.delayed(Duration.zero);

      final running = plugin.getActiveSessionsSummary();
      expect(running, hasLength(1));
      expect(running.single.id, "/work/sample");
      expect(running.single.activeSessions.single.id, "t-1");
      expect(running.single.activeSessions.single.mainAgentRunning, isTrue);

      fake.pushNotification("item/agentMessage/delta", {
        "threadId": "t-1",
        "turnId": "u-1",
        "itemId": "i-1",
        "delta": "Hi",
      });
      fake.pushNotification("turn/completed", {
        "threadId": "t-1",
        "turn": {"id": "u-1", "completedAt": 1700000010},
      });

      // A terminal notification may briefly wait for Codex to create/finish
      // its rollout file. Await the activity invalidation emitted after idle
      // instead of assuming the ordered async event pipeline is synchronous.
      await terminalActivityUpdate.future.timeout(const Duration(seconds: 2));
      await subscription.cancel();

      expect(
        events.map((e) => e.runtimeType.toString()).toList(),
        containsAllInOrder([
          "BridgeSseSessionUpdated",
          "BridgeSseSessionStatus",
          "BridgeSseProjectUpdated",
          "BridgeSseMessagePartDelta",
          "BridgeSseSessionUpdated",
          "BridgeSseSessionIdle",
          "BridgeSseProjectUpdated",
        ]),
      );

      // Active session status is tracked from the notifications.
      final statuses = await plugin.getSessionStatuses();
      expect(statuses["t-1"], isA<PluginSessionStatusIdle>());
      expect(plugin.getActiveSessionsSummary(), isEmpty);
    });

    test("live rollout tools converge exactly with reloaded history", () async {
      const sessionId = "019a0000-1111-2222-3333-aaaaaaaaaaaa";
      final rollout = File(
        p.join(
          codexHome.path,
          "sessions/2026/07/23/"
          "rollout-2026-07-23T08-00-00-$sessionId.jsonl",
        ),
      )..createSync(recursive: true);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "timestamp": "2026-07-23T08:00:00Z",
          "type": "session_meta",
          "payload": {
            "id": sessionId,
            "timestamp": "2026-07-23T08:00:00Z",
            "cwd": "/work/sample",
            "model_provider": "openai",
            "cli_version": "0.144.1",
          },
        })}\n",
      );
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": sessionId},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-live"},
          },
        ),
      ]);
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: sessionId,
        parts: const [PluginPromptPart.text(text: "run the live event fixture")],
        variant: null,
        agent: null,
        model: null,
      );

      final records = <Map<String, Object?>>[
        _toolCall(
          id: "fc-immediate",
          callId: "call-immediate",
          name: "exec_command",
          arguments: '{"cmd":"printf \'LIVE-EVENT-TEST immediate-complete\\\\n\'"}',
          turnId: "u-live",
        ),
        _toolOutput(
          callId: "call-immediate",
          output: _processOutput(
            chunkId: "immediate",
            exitCode: 0,
            output: "LIVE-EVENT-TEST immediate-complete\n",
          ),
        ),
        _customToolCall(
          id: "ct-exec-1",
          callId: "call-exec-1",
          turnId: "u-live",
          input:
              'const r = await tools.exec_command({cmd:"sleep 5"}); '
              "text(r.output);",
        ),
        _customToolOutput(
          callId: "call-exec-1",
          output:
              "Script running with cell ID 1\n"
              "Wall time: 0.01 seconds\n"
              "Output:\n",
        ),
        _toolCall(
          id: "fc-wait-1",
          callId: "call-wait-1",
          name: "wait",
          arguments: '{"cell_id":"1","yield_time_ms":10000,"max_tokens":20000}',
          turnId: "u-live",
        ),
        _toolOutput(
          callId: "call-wait-1",
          output:
              "Script completed with exit code 0\n"
              "Final output:\n",
        ),
        _customToolCall(
          id: "ct-exec-2",
          callId: "call-exec-2",
          turnId: "u-live",
          input:
              'const r = await tools.exec_command({cmd:"sleep 2"}); '
              "text(r.output);",
        ),
        _customToolOutputWithImage(
          callId: "call-exec-2",
          output:
              "Script running with cell ID 2\n"
              "Wall time: 0.01 seconds\n"
              "Output:\n",
          imageUrl: "data:image/png;base64,AA==",
        ),
        _toolCall(
          id: "fc-wait-2",
          callId: "call-wait-2",
          name: "wait",
          arguments: '{"cell_id":"2","yield_time_ms":10000,"max_tokens":20000}',
          turnId: "u-live",
        ),
        _toolOutput(
          callId: "call-wait-2",
          output:
              "Script completed with exit code 0\n"
              "Final output:\n",
        ),
        _toolCall(
          id: "fc-failed",
          callId: "call-failed",
          name: "exec_command",
          arguments: '{"cmd":"/usr/bin/false"}',
        ),
        _toolOutput(
          callId: "call-failed",
          output: _processOutput(
            chunkId: "failed",
            exitCode: 1,
            output: "",
          ),
        ),
        _toolCall(
          id: "fc-recovery",
          callId: "call-recovery",
          name: "exec_command",
          arguments: '{"cmd":"printf \'LIVE-EVENT-TEST recovery-complete\\\\n\'"}',
        ),
        _toolOutput(
          callId: "call-recovery",
          output: _processOutput(
            chunkId: "recovery",
            exitCode: 0,
            output: "LIVE-EVENT-TEST recovery-complete\n",
          ),
        ),
        _customToolCall(
          id: "ct-image-wrapper",
          callId: "call-image-wrapper",
          turnId: "u-live",
          input: "await tools.image_gen__generate({prompt: 'private'});",
        ),
        _customToolOutput(
          callId: "call-image-wrapper",
          output: "internal image wrapper output",
        ),
        {
          "timestamp": "2026-07-23T08:00:03Z",
          "type": "response_item",
          "payload": {
            "type": "image_generation_call",
            "id": "image-before-start",
            "status": "completed",
            "revised_prompt": "private prompt",
            "result": "AA==",
          },
        },
        {
          "timestamp": "2026-07-23T08:00:03Z",
          "type": "response_item",
          "payload": {
            "type": "image_generation_call",
            "id": "image-live",
            "status": "completed",
            "revised_prompt": "private prompt",
            "result": "AA==",
          },
        },
        {
          "timestamp": "2026-07-23T08:00:04Z",
          "type": "event_msg",
          "payload": {
            "type": "image_generation_end",
            "call_id": "image-live",
            "status": "completed",
            "revised_prompt": "private prompt",
            "result": "AA==",
            "saved_path": "/private/generated/final.png",
          },
        },
      ];
      final encodedRecords = records.map(jsonEncode).toList();
      final finalRecord = encodedRecords.removeLast();
      final finalRecordSplit = finalRecord.length ~/ 2;
      rollout.writeAsStringSync(
        "${encodedRecords.join("\n")}\n"
        "${finalRecord.substring(0, finalRecordSplit)}",
        mode: FileMode.append,
      );

      fake.pushNotification("item/started", {
        "threadId": sessionId,
        "turnId": "u-live",
        "item": {
          "type": "imageGeneration",
          "id": "image-before-start",
          "status": "in_progress",
          "revisedPrompt": null,
          "result": "",
          "savedPath": null,
        },
      });
      fake
        ..pushNotification("item/started", {
          "threadId": sessionId,
          "turnId": "u-live",
          "item": {
            "type": "commandExecution",
            "id": "exec-immediate",
            "command": "/bin/zsh -lc \"printf 'LIVE-EVENT-TEST immediate-complete\\n'\"",
            "status": "inProgress",
          },
        })
        ..pushNotification("item/completed", {
          "threadId": sessionId,
          "turnId": "u-live",
          "item": {
            "type": "commandExecution",
            "id": "exec-immediate",
            "command": "/bin/zsh -lc \"printf 'LIVE-EVENT-TEST immediate-complete\\n'\"",
            "aggregatedOutput": "LIVE-EVENT-TEST immediate-complete\n",
            "exitCode": 1,
            "status": "failed",
          },
        });

      fake.pushNotification("turn/completed", {
        "threadId": sessionId,
        "turn": {"id": "u-live"},
      });
      // Complete the final output after turn/completed has observed its partial
      // suffix. The terminal drain must still deliver it before session.idle.
      await Future<void>.delayed(const Duration(milliseconds: 5));
      rollout.writeAsStringSync(
        "${finalRecord.substring(finalRecordSplit)}\n",
        mode: FileMode.append,
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final finalLiveParts = <String, PluginMessagePart>{};
      for (final event in events.whereType<BridgeSseMessagePartUpdated>()) {
        final part = event.part;
        if (part.type == PluginMessagePartType.tool) {
          finalLiveParts[part.messageID] = part;
        }
      }
      final history = await plugin.getSessionMessages(sessionId);

      expect(finalLiveParts.keys, {
        "call-immediate",
        "call-exec-1",
        "call-exec-2",
        "call-failed",
        "call-recovery",
        "image-before-start",
        "image-live",
      });
      expect(finalLiveParts, isNot(contains("exec-immediate")));
      expect(finalLiveParts, isNot(contains("call-image-wrapper")));
      expect(
        finalLiveParts["call-immediate"]?.state.status,
        PluginToolStatus.error,
      );
      expect(
        await toolOutcomeRepository.readStatuses(sessionId: sessionId),
        {"call-immediate": PluginToolStatus.error},
      );
      expect(history, hasLength(finalLiveParts.length));
      for (final message in history) {
        final historicalPart = message.parts.single;
        final livePart = finalLiveParts[message.info.id];
        expect(livePart, isNotNull, reason: message.info.id);
        expect(livePart?.id, historicalPart.id);
        expect(livePart?.tool, historicalPart.tool);
        expect(livePart?.state.title, historicalPart.state.title);
        expect(livePart?.state.status, historicalPart.state.status);
        expect(livePart?.state.output, historicalPart.state.output);
        expect(livePart?.state.error, historicalPart.state.error);
        expect(livePart?.state.attachments, historicalPart.state.attachments);
      }
      expect(finalLiveParts["call-exec-2"]?.state.attachments.single, isA<PluginMessageAttachmentInlineImage>());
      expect(finalLiveParts["image-live"]?.state.attachments.single, isA<PluginMessageAttachmentInlineImage>());
      expect(
        (finalLiveParts["image-live"]?.state.attachments.single as PluginMessageAttachmentInlineImage).filename,
        "final.png",
      );
      expect(
        finalLiveParts["call-immediate"]?.state.title,
        r"printf 'LIVE-EVENT-TEST immediate-complete\n'",
      );
      expect(finalLiveParts["call-exec-1"]?.state.title, "sleep 5");
      expect(
        finalLiveParts["call-failed"]?.state.status,
        PluginToolStatus.error,
      );
      expect(
        finalLiveParts["call-failed"]?.state.error,
        contains("Process exited with code 1"),
      );
      expect(
        events.lastIndexWhere((event) => event is BridgeSseMessagePartUpdated),
        lessThan(events.lastIndexWhere((event) => event is BridgeSseSessionIdle)),
      );

      await subscription.cancel();
    });

    test("keepalive sends local RPCs while connected, stops on dispose", () async {
      final kaFake = _FakeAppServer();
      const serverUrl = "ws://127.0.0.1:0";
      final kaPlugin = createInjectedCodexPlugin(
        serverUrl: serverUrl,
        environment: {"CODEX_HOME": codexHome.path},
        projectCwd: "/work/sample",
        clientFactory: () => CodexAppServerClient(
          serverUrl: serverUrl,
          channelFactory: (_) => kaFake.channel,
          onDisconnected: null,
        ),
        keepaliveInterval: const Duration(milliseconds: 20),
        toolOutcomeRepository: createMemoryCodexToolOutcomeRepository(),
        runtimeExit: runningCodexRuntime,
      );
      kaFake.respondInOrder([
        const _Response(result: _initOk),
        ...List<_Response>.filled(6, const _Response(result: {"data": <Object>[]})),
      ]);

      await kaPlugin.initialize(); // connect → starts keepalive
      await Future<void>.delayed(const Duration(milliseconds: 90));

      final firedWhileConnected = kaFake.sentMethods.where((m) => m == "thread/loaded/list").length;
      expect(firedWhileConnected, greaterThanOrEqualTo(2));
      expect(kaFake.sentRequestHasParams("thread/loaded/list"), isTrue);
      expect(kaFake.sentMethods, isNot(contains("model/list")));

      await kaPlugin.dispose();
      final afterDispose = kaFake.sentMethods.where((m) => m == "thread/loaded/list").length;
      await Future<void>.delayed(const Duration(milliseconds: 60));
      // No further keepalives once disposed.
      expect(
        kaFake.sentMethods.where((m) => m == "thread/loaded/list").length,
        equals(afterDispose),
      );
    });

    test("getProviders returns codex's full model/list catalog (hidden excluded)", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "data": [
              {
                "id": "gpt-5.5",
                "displayName": "GPT-5.5",
                "hidden": false,
                "isDefault": true,
                "defaultReasoningEffort": "medium",
                "supportedReasoningEfforts": [
                  {"reasoningEffort": "low", "description": "Fast"},
                  {"reasoningEffort": "medium", "description": "Balanced"},
                  {"reasoningEffort": "high", "description": "Deep"},
                  {"reasoningEffort": "xhigh", "description": "Deepest"},
                ],
              },
              {"id": "gpt-5.4-mini", "displayName": "GPT-5.4 mini", "hidden": false, "isDefault": false},
              {"id": "internal", "displayName": "Internal", "hidden": true, "isDefault": false},
            ],
          },
        ),
      ]);

      await plugin.initialize(); // connect so model/list can be called
      final result = await plugin.getProviders(projectId: "/work/sample");

      expect(result.providers, hasLength(1));
      final provider = result.providers.single;
      expect(
        provider.models.map((m) => m.id).toList(),
        equals(["gpt-5.5", "gpt-5.4-mini"]),
      );
      expect(provider.models.first.name, equals("GPT-5.5"));
      expect(provider.defaultModelID, equals("gpt-5.5"));
      // Reasoning efforts surface as variants strongest first; codex's own
      // default ("medium") is declared separately so a switch lands on it.
      expect(
        provider.models.first.variants,
        equals(["xhigh", "high", "medium", "low"]),
      );
      expect(provider.models.first.defaultVariant, equals("medium"));
      // A model without supportedReasoningEfforts exposes no variants.
      expect(provider.models[1].variants, isEmpty);
      expect(fake.sentMethods, contains("model/list"));
    });

    test("getAgents takes the agent model from the live catalog without local model metadata", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "data": [
              {
                "id": "gpt-5.5",
                "displayName": "GPT-5.5",
                "hidden": false,
                "isDefault": true,
              },
            ],
          },
        ),
      ]);

      await plugin.initialize();
      final agents = await plugin.getAgents(projectId: "/work/sample");

      expect(agents.map((agent) => agent.name), ["Agent"]);
      expect(agents.every((agent) => agent.model?.modelID == "gpt-5.5"), isTrue);
    });

    test("getSessionOptions delegates one coherent aggregate with one model/list", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "data": [
              {
                "id": "gpt-5.5",
                "displayName": "GPT-5.5",
                "hidden": false,
                "isDefault": true,
              },
            ],
          },
        ),
        const _Response(
          result: {
            "data": [
              {
                "cwd": "/work/sample",
                "skills": [
                  {
                    "name": "review",
                    "path": "/work/sample/.agents/skills/review/SKILL.md",
                    "description": "Review changes",
                    "shortDescription": null,
                    "interface": null,
                    "enabled": true,
                  },
                ],
              },
            ],
          },
        ),
      ]);

      final result = await plugin.getSessionOptions(
        projectId: "/work/sample",
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );

      final options = (result as PluginSessionOptionsDiscoveryObserved).options;
      expect(options.completeness, PluginSessionOptionsCompleteness.complete);
      expect(options.providers.providers.single.models.single.id, "gpt-5.5");
      expect(options.agents.map((agent) => agent.name), ["Agent"]);
      expect(options.commands.map((command) => command.name), ["review", "compact"]);
      expect(fake.sentMethods.where((method) => method == "model/list"), hasLength(1));
    });

    test("getProviders preselects the project's own latest rollout model over codex's live default", () async {
      // The selected project's newest rollout used gpt-5.4-mini, while codex's
      // live catalog marks gpt-5.5 as the global default — the project-scoped
      // model must win the picker preselection.
      final rollout = File(
        p.join(
          codexHome.path,
          "sessions/2026/06/01/rollout-2026-06-01T10-00-00-019a0000-1111-2222-3333-dddddddddddd.jsonl",
        ),
      )..createSync(recursive: true);
      rollout.writeAsStringSync(
        "${jsonEncode({
          "type": "session_meta",
          "payload": {
            "id": "019a0000-1111-2222-3333-dddddddddddd",
            "timestamp": "2026-06-01T10:00:00Z",
            "cwd": "/work/sample",
            "model_provider": "openai",
          },
        })}\n"
        "${jsonEncode({
          "type": "turn_context",
          "payload": {"model": "gpt-5.4-mini"},
        })}\n",
      );
      final scopedFake = _FakeAppServer();
      const serverUrl = "ws://127.0.0.1:0";
      final scopedPlugin = createInjectedCodexPlugin(
        serverUrl: serverUrl,
        environment: {"CODEX_HOME": codexHome.path},
        projectCwd: "/work/sample",
        clientFactory: () => CodexAppServerClient(
          serverUrl: serverUrl,
          channelFactory: (_) => scopedFake.channel,
          onDisconnected: null,
        ),
        keepaliveInterval: const Duration(seconds: 30),
        toolOutcomeRepository: createMemoryCodexToolOutcomeRepository(),
        runtimeExit: runningCodexRuntime,
      );
      addTearDown(scopedPlugin.dispose);
      scopedFake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "data": [
              {"id": "gpt-5.5", "displayName": "GPT-5.5", "hidden": false, "isDefault": true},
              {"id": "gpt-5.4-mini", "displayName": "GPT-5.4 mini", "hidden": false, "isDefault": false},
            ],
          },
        ),
      ]);

      await scopedPlugin.initialize(); // connect so model/list can be called
      final result = await scopedPlugin.getProviders(projectId: "/work/sample");

      expect(result.providers.single.defaultModelID, equals("gpt-5.4-mini"));
    });

    test("sendPrompt forwards the selected variant in Plan mode settings", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "model": "gpt-5.5",
            "modelProvider": "openai",
            "thread": {"id": "t-effort"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-effort",
        parts: const [PluginPromptPart.text(text: "think hard")],
        variant: const PluginSessionVariant(id: "high"),
        agent: "Plan",
        model: null,
      );

      final params = fake.sentParamsFor("turn/start");
      expect(params.containsKey("effort"), isFalse);
      expect(params["collaborationMode"], {
        "mode": "plan",
        "settings": {
          "model": "gpt-5.5",
          "reasoning_effort": "high",
        },
      });
    });

    test("live messages carry the resumed effort, then the effort a turn selects", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "model": "gpt-5.5",
            "modelProvider": "openai",
            "reasoningEffort": "medium",
            "thread": {"id": "t-effort"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-2"},
          },
        ),
      ]);
      Future<String?> liveVariant({required String itemId}) async {
        final reply = plugin.events
            .where((event) => event is BridgeSseMessageUpdated && event.info.id == itemId)
            .cast<BridgeSseMessageUpdated>()
            .first;
        fake.pushNotification("item/completed", {
          "threadId": "t-effort",
          "item": {"type": "agentMessage", "id": itemId, "text": "ok"},
        });
        return ((await reply.timeout(const Duration(seconds: 2))).info as PluginMessageAssistant).variant;
      }

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-effort",
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );
      expect(await liveVariant(itemId: "i-1"), "medium");

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: "t-effort",
        parts: const [PluginPromptPart.text(text: "think hard")],
        variant: const PluginSessionVariant(id: "high"),
        agent: null,
        model: null,
      );
      expect(await liveVariant(itemId: "i-2"), "high");
    });

    test("sendPrompt without a variant sends no effort (codex uses its default)", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-default"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-default",
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );

      expect(fake.sentParamsFor("turn/start").containsKey("effort"), isFalse);
    });

    test("sendPrompt sends the priority service tier when fastMode is on", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-fast-prompt"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: true,
        promptId: "prompt-1",
        sessionId: "t-fast-prompt",
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );

      expect(fake.sentParamsFor("turn/start")["serviceTier"], equals("priority"));
    });

    test("sendPrompt sends the default service tier when fastMode is off", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {"id": "t-standard-prompt"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "t-standard-prompt",
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );

      expect(fake.sentParamsFor("turn/start")["serviceTier"], equals("default"));
    });

    test("legacy codex agent selects Default mode on the first turn", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "model": "gpt-5.5",
            "thread": {"id": "t-new"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-1"},
          },
        ),
      ]);

      await plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/work/sample",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "start low")],
        userVisibleText: "start low",
        variant: const PluginSessionVariant(id: "low"),
        agent: "codex",
        model: null,
      );

      expect(fake.sentMethods, equals(["initialize", "config/read", "thread/start", "turn/start"]));
      expect(fake.sentParamsFor("turn/start")["collaborationMode"], {
        "mode": "default",
        "settings": {
          "model": "gpt-5.5",
          "reasoning_effort": "low",
        },
      });
    });

    test("a spawned sub-agent thread becomes a child session that keeps the root busy", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
      ]);
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      Future<T> next<T extends BridgeSseEvent>(bool Function(T event) where) => plugin.events
          .where((event) => event is T && where(event))
          .cast<T>()
          .first
          .timeout(
            const Duration(seconds: 2),
          );
      final rolloutDirectory = Directory(p.join(codexHome.path, "sessions", "2026", "09", "05"))
        ..createSync(recursive: true);
      final parentRollout = File(
        p.join(rolloutDirectory.path, "rollout-2026-09-05T12-00-00-019a0000-1111-2222-3333-aaaaaaaaaaaa.jsonl"),
      );
      parentRollout.writeAsStringSync(
        "${jsonEncode({
          "type": "session_meta",
          "payload": {"id": "019a0000-1111-2222-3333-aaaaaaaaaaaa", "cwd": "/work/other"},
        })}\n",
      );
      await plugin.initialize();

      fake.pushNotification("thread/started", {
        "thread": {
          "id": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
          "cwd": "/work/other",
          "createdAt": 1700000000,
          "updatedAt": 1700000000,
        },
      });
      fake.pushNotification("turn/started", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
        "turn": {"id": "u-root", "startedAt": 1700000005},
      });
      await Future<void>.delayed(const Duration(milliseconds: 20));
      // The child announces itself by status before the parent names it.
      fake.pushNotification("thread/status/changed", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
        "status": {"type": "idle"},
      });
      parentRollout.writeAsStringSync(
        "${jsonEncode({
          "type": "response_item",
          "payload": {
            "type": "function_call",
            "call_id": "call_spawn",
            "name": "spawn_agent",
            "arguments": jsonEncode({
              "task_name": "sleeper",
              "message": "Exact delegated task.",
              "agent_type": "worker",
            }),
          },
        })}\n",
        mode: FileMode.append,
      );
      fake.holdNextResponse("thread/read");
      final readRequested = Completer<void>();
      fake.onRequest = (method) {
        if (method == "thread/read" && !readRequested.isCompleted) readRequested.complete();
      };
      final created = next<BridgeSseSessionCreated>(
        (event) => event.info["id"] == "019a0000-1111-2222-3333-aaaaaaaaaaab",
      );
      final fallbackTile = next<BridgeSseMessagePartUpdated>((event) => event.part is PluginMessagePartSubtask);
      fake.pushNotification("item/started", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
        "turnId": "u-root",
        "item": {
          "type": "subAgentActivity",
          "id": "call_spawn",
          "kind": "started",
          "agentThreadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
          "agentPath": "/root/sleeper",
          "model": "gpt-5.6-codex-mini",
          "reasoningEffort": "low",
        },
      });
      await readRequested.future.timeout(const Duration(seconds: 1));

      // Server requests use a separate stream. Parent routing is available
      // even while thread/read is still enriching the child announcement.
      final permissionAsked = next<BridgeSsePermissionAsked>(
        (event) => event.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaab",
      );
      fake.pushServerRequest(
        id: 201,
        method: "item/commandExecution/requestApproval",
        params: {
          "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
          "turnId": "u-child",
          "itemId": "item-permission",
          "command": "ls",
        },
      );
      final permissionEvent = await permissionAsked;
      expect(permissionEvent.displaySessionId, "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      final pendingDuringRead = await plugin.getPendingPermissions(sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(pendingDuringRead.single.sessionID, "019a0000-1111-2222-3333-aaaaaaaaaaab");
      expect(pendingDuringRead.single.displaySessionId, "019a0000-1111-2222-3333-aaaaaaaaaaaa");

      fake.respondToHeld(
        "thread/read",
        const _Response(
          result: {
            "thread": {
              "id": "019a0000-1111-2222-3333-aaaaaaaaaaab",
              "parentThreadId": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
              "agentNickname": "Raman",
              "agentRole": null,
              "threadSource": null,
              "cwd": "/work/other",
              "createdAt": 1700000006,
              "updatedAt": 1700000006,
            },
          },
        ),
      );
      fake.onRequest = null;
      final childSession = shared.Session.fromJson((await created).info);
      expect(childSession.parentID, "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(childSession.title, "Raman");
      expect(childSession.projectID, "/work/other");
      expect(fake.sentParamsFor("thread/read"), {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
        "includeTurns": false,
      });
      final fallbackTask = (await fallbackTile).part as PluginMessagePartSubtask;
      expect(fallbackTask.prompt, "Exact delegated task.");

      final childRollout = File(
        p.join(rolloutDirectory.path, "rollout-2026-09-05T12-00-01-019a0000-1111-2222-3333-aaaaaaaaaaab.jsonl"),
      );
      childRollout.writeAsStringSync(
        "${jsonEncode({
          "type": "session_meta",
          "payload": {
            "id": "019a0000-1111-2222-3333-aaaaaaaaaaab",
            "cwd": "/work/other",
            "parent_thread_id": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
            "thread_source": "subagent",
          },
        })}\n"
        "${jsonEncode({
          "type": "event_msg",
          "payload": {"type": "task_started", "turn_id": "u-child"},
        })}\n",
      );
      final childUpdated = next<BridgeSseSessionUpdated>(
        (event) => event.info["id"] == "019a0000-1111-2222-3333-aaaaaaaaaaab",
      );
      fake.pushNotification("turn/started", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
        "turn": {"id": "u-child", "startedAt": 1700000007},
      });
      expect(shared.Session.fromJson((await childUpdated).info).parentID, "019a0000-1111-2222-3333-aaaaaaaaaaaa");

      // Live child messages carry the model and effort the activity resolved.
      final childReply = next<BridgeSseMessageUpdated>(
        (event) =>
            event.info is PluginMessageAssistant && event.info.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaab",
      );
      fake.pushNotification("item/completed", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
        "turnId": "u-child",
        "item": {"type": "agentMessage", "id": "child-reply", "text": "Working on it."},
      });
      final childAssistant = (await childReply).info as PluginMessageAssistant;
      expect(childAssistant.modelID, "gpt-5.6-codex-mini");
      expect(childAssistant.variant, "low");

      final tileCountBeforeEncrypted = events
          .whereType<BridgeSseMessagePartUpdated>()
          .where((event) => event.part is PluginMessagePartSubtask)
          .length;
      childRollout.writeAsStringSync(
        "${jsonEncode({
          "type": "inter_agent_communication_metadata",
          "payload": {"trigger_turn": true},
        })}\n"
        "${jsonEncode({
          "type": "response_item",
          "payload": {
            "type": "agent_message",
            "id": "amsg-encrypted",
            "author": "/root",
            "recipient": "/root/sleeper",
            "content": [
              {
                "type": "input_text",
                "text": "Message Type: NEW_TASK\nTask name: /root/sleeper\nSender: /root\nPayload:\n",
              },
              {"type": "encrypted_content", "encrypted_content": "opaque"},
            ],
            "internal_chat_message_metadata_passthrough": {"turn_id": "u-child"},
          },
        })}\n",
        mode: FileMode.append,
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final tilesAfterEncrypted = events
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .whereType<PluginMessagePartSubtask>()
          .toList();
      expect(tilesAfterEncrypted, hasLength(tileCountBeforeEncrypted));
      expect(tilesAfterEncrypted.every((tile) => !tile.prompt.contains("Message Type:")), isTrue);

      final nativeTile = next<BridgeSseMessagePartUpdated>(
        (event) =>
            event.part is PluginMessagePartSubtask &&
            (event.part as PluginMessagePartSubtask).prompt == "Native child prompt.",
      );
      childRollout.writeAsStringSync(
        "${jsonEncode({
          "type": "inter_agent_communication_metadata",
          "payload": {"trigger_turn": true},
        })}\n"
        "${jsonEncode({
          "type": "response_item",
          "payload": {
            "type": "agent_message",
            "id": "amsg-child",
            "author": "/root",
            "recipient": "/root/sleeper",
            "content": [
              {
                "type": "input_text",
                "text": "Message Type: NEW_TASK\nTask name: /root/sleeper\nSender: /root\nPayload:\nNative child prompt.",
              },
            ],
            "internal_chat_message_metadata_passthrough": {"turn_id": "u-child"},
          },
        })}\n",
        mode: FileMode.append,
      );
      final inlineTask = (await nativeTile).part as PluginMessagePartSubtask;
      expect(inlineTask.id, fallbackTask.id);
      expect(inlineTask.messageID, "call_spawn");
      expect(inlineTask.description, "Raman");
      expect(inlineTask.childSessionID, "019a0000-1111-2222-3333-aaaaaaaaaaab");
      expect(inlineTask.prompt, "Native child prompt.");
      expect(inlineTask.taskState?.status, PluginToolStatus.running);
      expect(
        events
            .whereType<BridgeSseSessionStatus>()
            .where((event) => event.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaab")
            .last
            .status,
        const PluginSessionStatus.busy(),
        reason: "the started activity supersedes Codex's pre-start idle status",
      );
      var statuses = await plugin.getSessionStatuses();
      expect(statuses["019a0000-1111-2222-3333-aaaaaaaaaaaa"], isA<PluginSessionStatusBusy>());
      expect(statuses["019a0000-1111-2222-3333-aaaaaaaaaaab"], isA<PluginSessionStatusBusy>());
      var summary = plugin.getActiveSessionsSummary();
      expect(summary.single.id, "/work/other");
      expect(summary.single.activeSessions.single.id, "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(summary.single.activeSessions.single.mainAgentRunning, isTrue);
      expect(summary.single.activeSessions.single.childSessionIds, ["019a0000-1111-2222-3333-aaaaaaaaaaab"]);

      final children = await plugin.getChildSessions("019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(children.single.id, "019a0000-1111-2222-3333-aaaaaaaaaaab");
      expect(children.single.parentID, "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(children.single.directory, "/work/other");

      // The root can complete before Codex's later active notification for the
      // child. The activity-start fact already holds the root busy.
      final rootUpdated = next<BridgeSseSessionUpdated>(
        (event) => event.info["id"] == "019a0000-1111-2222-3333-aaaaaaaaaaaa",
      );
      fake.pushNotification("turn/completed", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
        "turn": {"id": "u-root", "completedAt": 1700000010},
      });
      fake.pushNotification("thread/status/changed", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
        "status": {"type": "idle"},
      });
      await rootUpdated;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        events.whereType<BridgeSseSessionIdle>().where(
          (event) => event.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaaa",
        ),
        isEmpty,
      );
      statuses = await plugin.getSessionStatuses();
      expect(statuses["019a0000-1111-2222-3333-aaaaaaaaaaaa"], isA<PluginSessionStatusBusy>());
      summary = plugin.getActiveSessionsSummary();
      expect(summary.single.activeSessions.single.mainAgentRunning, isFalse);
      expect(summary.single.activeSessions.single.childSessionIds, ["019a0000-1111-2222-3333-aaaaaaaaaaab"]);
      expect(plugin.currentWorkState, PluginWorkState.busy);

      // A repeated activity item does not re-announce, and later child session
      // updates retain the parent required by the bridge projection.
      fake.pushNotification("item/completed", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaaa",
        "turnId": "u-root",
        "item": {
          "type": "subAgentActivity",
          "id": "call_spawn",
          "kind": "started",
          "agentThreadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
          "agentPath": "/root/sleeper",
        },
      });
      expect(
        events.whereType<BridgeSseSessionCreated>().where(
          (event) => event.info["id"] == "019a0000-1111-2222-3333-aaaaaaaaaaab",
        ),
        hasLength(1),
      );
      expect(fake.sentMethods.where((method) => method == "thread/read"), hasLength(1));

      final pendingPermissions = await plugin.getPendingPermissions(sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(pendingPermissions.single.sessionID, "019a0000-1111-2222-3333-aaaaaaaaaaab");
      expect(pendingPermissions.single.displaySessionId, "019a0000-1111-2222-3333-aaaaaaaaaaaa");

      final questionAsked = next<BridgeSseQuestionAsked>(
        (event) => event.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaab",
      );
      fake.pushServerRequest(
        id: 202,
        method: "item/tool/requestUserInput",
        params: {
          "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
          "turnId": "u-child",
          "itemId": "item-question",
          "questions": [
            {"id": "confirm", "header": "Confirm", "question": "Continue?"},
          ],
        },
      );
      final questionEvent = await questionAsked;
      expect(questionEvent.displaySessionId, "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      final pendingQuestions = await plugin.getPendingQuestions(sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(pendingQuestions.single.sessionID, "019a0000-1111-2222-3333-aaaaaaaaaaab");
      expect(pendingQuestions.single.displaySessionId, "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(plugin.getActiveSessionsSummary().single.activeSessions.single.awaitingInput, isTrue);

      await plugin.replyToPermission(
        requestId: permissionEvent.requestID,
        sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaab",
        reply: PluginPermissionReply.once,
      );
      await plugin.replyToQuestion(
        questionId: questionEvent.id,
        sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaab",
        answers: const [
          ["yes"],
        ],
      );
      expect(await plugin.getPendingPermissions(sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaaa"), isEmpty);
      expect(await plugin.getPendingQuestions(sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaaa"), isEmpty);

      final asyncQuestionAsked = next<BridgeSseQuestionAsked>(
        (event) => event.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaab",
      );
      fake.pushNotification("item/completed", {
        "threadId": "019a0000-1111-2222-3333-aaaaaaaaaaab",
        "turnId": "u-child",
        "item": {
          "type": "agentMessage",
          "id": "child-question",
          "delivery": "async",
          "text": "Which interface?",
          "questions": [
            {
              "title": "Which interface?",
              "options": ["CLI", "Desktop"],
            },
          ],
        },
      });
      final asyncQuestion = await asyncQuestionAsked;
      expect(asyncQuestion.displaySessionId, "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      expect(
        (await plugin.getPendingQuestions(sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaaa")).single.sessionID,
        "019a0000-1111-2222-3333-aaaaaaaaaaab",
      );
      fake.respondInOrder([
        const _Response(
          result: {
            "thread": {"id": "019a0000-1111-2222-3333-aaaaaaaaaaab", "cwd": "/work/other"},
          },
        ),
        const _Response(
          result: {
            "turn": {"id": "u-child"},
          },
        ),
      ]);
      await plugin.replyToQuestion(
        questionId: asyncQuestion.id,
        sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaab",
        answers: const [
          ["CLI"],
        ],
      );
      expect(fake.sentParamsForAll(method: "turn/start").last["threadId"], "019a0000-1111-2222-3333-aaaaaaaaaaab");
      expect(await plugin.getPendingQuestions(sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaaa"), isEmpty);

      // A no-active-turn interrupt reconciles the child to idle and releases
      // the root's deferred transition once.
      final rootIdle = next<BridgeSseSessionIdle>((event) => event.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaaa");
      fake.respondInOrder([
        const _Response(
          error: {"code": -32600, "message": "no active turn to interrupt"},
        ),
      ]);
      await plugin.abortSession(
        sessionId: "019a0000-1111-2222-3333-aaaaaaaaaaab",
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      await rootIdle;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        events.whereType<BridgeSseSessionIdle>().where(
          (event) => event.sessionID == "019a0000-1111-2222-3333-aaaaaaaaaaaa",
        ),
        hasLength(1),
      );
      statuses = await plugin.getSessionStatuses();
      expect(statuses["019a0000-1111-2222-3333-aaaaaaaaaaaa"], isA<PluginSessionStatusIdle>());
      expect(statuses["019a0000-1111-2222-3333-aaaaaaaaaaab"], isA<PluginSessionStatusIdle>());
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(plugin.currentWorkState, PluginWorkState.idle);
      final settledTask = events
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .whereType<PluginMessagePartSubtask>()
          .last;
      expect(settledTask.id, inlineTask.id);
      expect(settledTask.taskState?.status, PluginToolStatus.cancelled);
      final spawnUpdates = events
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .where((part) => part.id == inlineTask.id)
          .toList();
      expect(spawnUpdates.first, isA<PluginMessagePartTool>());
      expect(spawnUpdates.last, isA<PluginMessagePartSubtask>());
      expect(
        spawnUpdates.whereType<PluginMessagePartTool>(),
        hasLength(1),
        reason: "updates after exact-id replacement must not restore the generic spawn card",
      );
      await subscription.cancel();
    });

    test("a child stop while thread/read is pending interrupts when the turn id arrives", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
      ]);
      Future<T> next<T extends BridgeSseEvent>(bool Function(T event) where) => plugin.events
          .where((event) => event is T && where(event))
          .cast<T>()
          .first
          .timeout(const Duration(seconds: 2));
      await plugin.initialize();
      fake.pushNotification("thread/started", {
        "thread": {"id": "root-pending-start", "cwd": "/work/sample"},
      });
      fake.pushNotification("turn/started", {
        "threadId": "root-pending-start",
        "turn": {"id": "root-turn"},
      });
      fake.pushNotification("thread/status/changed", {
        "threadId": "child-pending-start",
        "status": {"type": "idle"},
      });
      fake.holdNextResponse("thread/read");
      final readRequested = Completer<void>();
      fake.onRequest = (method) {
        if (method == "thread/read" && !readRequested.isCompleted) readRequested.complete();
      };
      final childCreated = next<BridgeSseSessionCreated>(
        (event) => event.info["id"] == "child-pending-start",
      );
      fake.pushNotification("item/started", {
        "threadId": "root-pending-start",
        "item": {
          "type": "subAgentActivity",
          "id": "spawn-pending-start",
          "kind": "started",
          "agentThreadId": "child-pending-start",
          "agentPath": "/root/sleeper",
        },
      });
      await readRequested.future.timeout(const Duration(seconds: 1));
      expect(
        await plugin.abortSession(
          sessionId: "child-pending-start",
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        ),
        isA<PluginAbortAccepted>(),
      );
      expect(fake.sentMethods, isNot(contains("turn/interrupt")));
      fake.respondToHeld(
        "thread/read",
        const _Response(
          result: {
            "thread": {
              "id": "child-pending-start",
              "parentThreadId": "root-pending-start",
              "agentNickname": "Raman",
              "cwd": "/work/sample",
            },
          },
        ),
      );
      fake.onRequest = null;
      await childCreated;

      final rootUpdated = next<BridgeSseSessionUpdated>(
        (event) => event.info["id"] == "root-pending-start",
      );
      fake.pushNotification("turn/completed", {
        "threadId": "root-pending-start",
        "turn": {"id": "root-turn"},
      });
      fake.pushNotification("thread/status/changed", {
        "threadId": "root-pending-start",
        "status": {"type": "idle"},
      });
      await rootUpdated;

      final interrupted = Completer<void>();
      fake.onRequest = (method) {
        if (method == "turn/interrupt" && !interrupted.isCompleted) interrupted.complete();
      };
      fake.respondInOrder([
        const _Response(result: <String, Object?>{}),
      ]);
      fake.pushNotification("turn/started", {
        "threadId": "child-pending-start",
        "turn": {"id": "child-turn"},
      });
      await interrupted.future.timeout(const Duration(seconds: 1));
      expect(fake.sentParamsFor("turn/interrupt"), {
        "threadId": "child-pending-start",
        "turnId": "child-turn",
      });

      final rootIdle = next<BridgeSseSessionIdle>(
        (event) => event.sessionID == "root-pending-start",
      );
      fake.pushNotification("turn/completed", {
        "threadId": "child-pending-start",
        "turn": {"id": "child-turn"},
      });
      await rootIdle;
      final statuses = await plugin.getSessionStatuses();
      expect(statuses["root-pending-start"], isA<PluginSessionStatusIdle>());
      expect(statuses["child-pending-start"], isA<PluginSessionStatusIdle>());
    });

    test("unloading a completed child keeps the child and root idle", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "child-unloaded",
              "parentThreadId": "root-unloaded",
              "agentNickname": "Raman",
              "cwd": "/work/sample",
            },
          },
        ),
      ]);
      Future<T> next<T extends BridgeSseEvent>({required bool Function(T event) where}) => plugin.events
          .where((event) => event is T && where(event))
          .cast<T>()
          .first
          .timeout(const Duration(seconds: 2));
      await plugin.initialize();
      fake.pushNotification("thread/started", {
        "thread": {"id": "root-unloaded", "cwd": "/work/sample"},
      });
      fake.pushNotification("turn/started", {
        "threadId": "root-unloaded",
        "turn": {"id": "root-turn"},
      });
      final childCreated = next<BridgeSseSessionCreated>(
        where: (event) => event.info["id"] == "child-unloaded",
      );
      fake.pushNotification("item/started", {
        "threadId": "root-unloaded",
        "item": {
          "type": "subAgentActivity",
          "id": "spawn-unloaded",
          "kind": "started",
          "agentThreadId": "child-unloaded",
          "agentPath": "/root/reviewer",
        },
      });
      await childCreated;
      final childBusy = next<BridgeSseSessionStatus>(
        where: (event) => event.sessionID == "child-unloaded" && event.status is PluginSessionStatusBusy,
      );
      fake.pushNotification("turn/started", {
        "threadId": "child-unloaded",
        "turn": {"id": "child-turn"},
      });
      await childBusy;
      final rootUpdated = next<BridgeSseSessionUpdated>(
        where: (event) => event.info["id"] == "root-unloaded",
      );
      fake.pushNotification("turn/completed", {
        "threadId": "root-unloaded",
        "turn": {"id": "root-turn"},
      });
      await rootUpdated;
      expect((await plugin.getSessionStatuses())["root-unloaded"], isA<PluginSessionStatusBusy>());

      final rootIdle = next<BridgeSseSessionIdle>(where: (event) => event.sessionID == "root-unloaded");
      fake.pushNotification("turn/completed", {
        "threadId": "child-unloaded",
        "turn": {"id": "child-turn"},
      });
      await rootIdle;
      final unloaded = next<BridgeSseSessionStatus>(where: (event) => event.sessionID == "child-unloaded");
      fake.pushNotification("thread/status/changed", {
        "threadId": "child-unloaded",
        "status": {"type": "notLoaded"},
      });
      expect((await unloaded).status, isA<PluginSessionStatusIdle>());
      final statuses = await plugin.getSessionStatuses();
      expect(statuses["root-unloaded"], isA<PluginSessionStatusIdle>());
      expect(statuses["child-unloaded"], isA<PluginSessionStatusIdle>());
      expect(plugin.getActiveSessionsSummary(), isEmpty);
      expect(plugin.currentWorkState, PluginWorkState.idle);
    });

    test("deleting a busy root cancels and clears its live descendants", () async {
      fake.respondInOrder([
        const _Response(result: _initOk),
        const _Response(
          result: {
            "thread": {
              "id": "child-1",
              "parentThreadId": "root-1",
              "agentNickname": "Raman",
              "cwd": "/work/other",
            },
          },
        ),
      ]);
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      await plugin.initialize();
      fake.pushNotification("thread/started", {
        "thread": {"id": "root-1", "cwd": "/work/other"},
      });
      fake.pushNotification("turn/started", {
        "threadId": "root-1",
        "turn": {"id": "root-turn"},
      });
      fake.pushNotification("thread/status/changed", {
        "threadId": "child-1",
        "status": {"type": "idle"},
      });
      final childCreated = plugin.events
          .where((event) => event is BridgeSseSessionCreated && event.info["id"] == "child-1")
          .first;
      final childBusy = plugin.events
          .where(
            (event) =>
                event is BridgeSseSessionStatus &&
                event.sessionID == "child-1" &&
                event.status is PluginSessionStatusBusy,
          )
          .first;
      fake.pushNotification("item/started", {
        "threadId": "root-1",
        "item": {
          "type": "subAgentActivity",
          "id": "spawn-call",
          "kind": "started",
          "agentThreadId": "child-1",
          "agentPath": "/root/sleeper",
        },
      });
      await childCreated.timeout(const Duration(seconds: 1));
      await childBusy.timeout(const Duration(seconds: 1));

      fake.respondInOrder([
        const _Response(result: <String, Object?>{}),
        const _Response(result: <String, Object?>{}),
      ]);
      await plugin.deleteSession("root-1");

      expect(
        fake.sentParamsForAll(method: "turn/interrupt").map((params) => params["threadId"]),
        ["root-1"],
      );
      final pendingChildInterrupted = Completer<void>();
      fake.onRequest = (method) {
        if (method == "turn/interrupt" && !pendingChildInterrupted.isCompleted) {
          pendingChildInterrupted.complete();
        }
      };
      fake.pushNotification("turn/started", {
        "threadId": "child-1",
        "turn": {"id": "child-turn"},
      });
      await pendingChildInterrupted.future.timeout(const Duration(seconds: 1));
      fake.onRequest = null;
      expect(
        fake.sentParamsForAll(method: "turn/interrupt").map((params) => params["threadId"]).toSet(),
        {"root-1", "child-1"},
      );
      expect(await plugin.getSessionStatuses(), isEmpty);
      expect(await plugin.getChildSessions("root-1"), isEmpty);
      expect(plugin.currentWorkState, PluginWorkState.idle);
      final readsBeforeLateActivity = fake.sentMethods.where((method) => method == "thread/read").length;
      fake.pushNotification("item/started", {
        "threadId": "root-1",
        "item": {
          "type": "subAgentActivity",
          "id": "late-parent-call",
          "kind": "started",
          "agentThreadId": "child-2",
        },
      });
      fake.pushNotification("item/started", {
        "threadId": "other-root",
        "item": {
          "type": "subAgentActivity",
          "id": "late-child-call",
          "kind": "started",
          "agentThreadId": "child-1",
        },
      });
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fake.sentMethods.where((method) => method == "thread/read"), hasLength(readsBeforeLateActivity));
      expect(events.whereType<BridgeSseSessionCreated>().where((event) => event.info["id"] == "child-1"), hasLength(1));
      await subscription.cancel();
    });
  });
}

const String _scopeAncestorId = "019a0000-1111-2222-3333-000000000001";
const String _scopeRootId = "019a0000-1111-2222-3333-000000000002";
const String _scopeChildId = "019a0000-1111-2222-3333-000000000003";
const String _scopeGrandchildId = "019a0000-1111-2222-3333-000000000004";
const String _scopeInactiveChildId = "019a0000-1111-2222-3333-000000000005";
const String _scopeSiblingId = "019a0000-1111-2222-3333-000000000006";
const String _scopeBridgeKnownId = "019a0000-1111-2222-3333-000000000007";

const Map<String, dynamic> _initOk = {
  "userAgent": "codex-cli/0.121.0",
  "codexHome": "/Users/test/.codex",
  "platformOs": "macos",
  "platformFamily": "unix",
};

class const _Response({final Object? result, final Map<String, dynamic>? error, final bool respond = true});

Map<String, Object?> _toolCall({
  required String id,
  required String callId,
  required String name,
  required String arguments,
  String? turnId,
}) => {
  "timestamp": "2026-07-23T08:00:01Z",
  "type": "response_item",
  "payload": {
    "type": "function_call",
    "id": id,
    "call_id": callId,
    "name": name,
    "arguments": arguments,
    if (turnId != null)
      "internal_chat_message_metadata_passthrough": {
        "turn_id": turnId,
      },
  },
};

Map<String, Object?> _customToolCall({
  required String id,
  required String callId,
  required String input,
  String? turnId,
}) => {
  "timestamp": "2026-07-23T08:00:01Z",
  "type": "response_item",
  "payload": {
    "type": "custom_tool_call",
    "id": id,
    "call_id": callId,
    "name": "exec",
    "input": input,
    if (turnId != null)
      "internal_chat_message_metadata_passthrough": {
        "turn_id": turnId,
      },
  },
};

Map<String, Object?> _toolOutput({
  required String callId,
  required String output,
}) => {
  "timestamp": "2026-07-23T08:00:02Z",
  "type": "response_item",
  "payload": {
    "type": "function_call_output",
    "call_id": callId,
    "output": output,
  },
};

Map<String, Object?> _customToolOutput({
  required String callId,
  required String output,
}) => {
  "timestamp": "2026-07-23T08:00:02Z",
  "type": "response_item",
  "payload": {
    "type": "custom_tool_call_output",
    "call_id": callId,
    "output": [
      {"type": "input_text", "text": output},
    ],
  },
};

Map<String, Object?> _customToolOutputWithImage({
  required String callId,
  required String output,
  required String imageUrl,
}) => {
  "timestamp": "2026-07-23T08:00:02Z",
  "type": "response_item",
  "payload": {
    "type": "custom_tool_call_output",
    "call_id": callId,
    "output": [
      {"type": "input_text", "text": output},
      {"type": "input_image", "image_url": imageUrl},
    ],
  },
};

String _processOutput({
  required String chunkId,
  required int exitCode,
  required String output,
}) =>
    "Chunk ID: $chunkId\n"
    "Wall time: 0.01 seconds\n"
    "Process exited with code $exitCode\n"
    "Original token count: 3\n"
    "Final output:\n"
    "$output";

/// Fake app-server that records every method/params it received and
/// replies in the order [respondInOrder] queued. Lets us push
/// server-originated notifications via [pushNotification].
class _FakeAppServer() {
  this {
    _clientToServer = StreamController<Object?>.broadcast();
    _serverToClient = StreamController<Object?>.broadcast();
    channel = StubWebSocketChannel(
      stream: _serverToClient.stream,
      sink: ControllerWebSocketSink(controller: _clientToServer),
    );
    _clientToServer.stream.listen(_onClientFrame);
  }

  late final StreamController<Object?> _clientToServer;
  late final StreamController<Object?> _serverToClient;
  late final WebSocketChannel channel;

  final List<_SentFrame> _sent = [];
  final List<_Response> _pending = [];
  final Set<String> _responsesToHold = {};
  final Map<String, Object> _heldRequestIds = {};
  final Map<Object, Map<String, dynamic>> _serverResponses = {};

  /// Invoked with each request method BEFORE the canned response is sent —
  /// lets a test emit server notifications mid-request (e.g. codex pushing
  /// `thread/name/updated` while `turn/start` is still in flight).
  void Function(String method)? onRequest;

  /// The user's `developer_instructions` that `config/read` reports.
  String? configuredDeveloperInstructions;

  List<String> get sentMethods => _sent.map((f) => f.method).toList(growable: false);

  Map<String, dynamic> sentParamsFor(String method) {
    final frame = _sent.firstWhere((f) => f.method == method);
    return frame.params ?? const {};
  }

  List<Map<String, dynamic>> sentParamsForAll({required String method}) => [
    for (final frame in _sent)
      if (frame.method == method) frame.params ?? const {},
  ];

  bool sentRequestHasParams(String method) => _sent.firstWhere((frame) => frame.method == method).params != null;

  Map<String, dynamic> serverResponseFor(Object id) =>
      _serverResponses[id] ?? (throw StateError("no response for $id"));

  void respondInOrder(List<_Response> responses) {
    _pending
      ..clear()
      ..addAll(responses);
  }

  void holdNextResponse(String method) {
    _responsesToHold.add(method);
  }

  void respondToHeld(String method, _Response response) {
    final id = _heldRequestIds.remove(method);
    if (id == null) throw StateError("no held request for $method");
    _sendResponse(id, response);
  }

  void pushNotification(String method, Map<String, dynamic> params) {
    _serverToClient.add(
      jsonEncode({"jsonrpc": "2.0", "method": method, "params": params}),
    );
  }

  void pushServerRequest({required Object id, required String method, required Object params}) {
    _serverToClient.add(
      jsonEncode({"jsonrpc": "2.0", "id": id, "method": method, "params": params}),
    );
  }

  void _onClientFrame(Object? frame) {
    final raw = frame as String;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final method = decoded["method"] as String?;
    if (method == null) {
      final id = decoded["id"] as Object?;
      if (id != null) _serverResponses[id] = decoded;
      return;
    }
    _sent.add(
      _SentFrame(
        method: method,
        params: (decoded["params"] as Map?)?.cast<String, dynamic>(),
      ),
    );
    onRequest?.call(method);
    final id = decoded["id"] as Object?;
    if (id == null) return; // notification from client (none today)
    // Every thread start and resume reads the config first; answering it here
    // keeps each test's canned responses about the thread flow itself.
    if (method == "config/read") {
      _sendResponse(
        id,
        _Response(
          result: {
            "config": {"developer_instructions": ?configuredDeveloperInstructions},
          },
        ),
      );
      return;
    }
    if (_responsesToHold.remove(method)) {
      _heldRequestIds[method] = id;
      return;
    }
    if (_pending.isEmpty) {
      _serverToClient.add(
        jsonEncode({
          "jsonrpc": "2.0",
          "id": id,
          "error": {
            "code": -32603,
            "message": "no canned response for ${decoded["method"]}",
          },
        }),
      );
      return;
    }
    final response = _pending.removeAt(0);
    if (!response.respond) return;
    _sendResponse(id, response);
  }

  void _sendResponse(Object id, _Response response) {
    final envelope = <String, dynamic>{"jsonrpc": "2.0", "id": id};
    if (response.error != null) {
      envelope["error"] = response.error;
    } else {
      envelope["result"] = response.result;
    }
    _serverToClient.add(jsonEncode(envelope));
  }
}

class _SentFrame({required final String method, required final Map<String, dynamic>? params});
