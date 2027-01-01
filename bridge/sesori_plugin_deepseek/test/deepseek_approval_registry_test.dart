import "dart:async";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:deepseek_plugin/deepseek_plugin.dart";
import "package:deepseek_plugin/deepseek_testing.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late FakeAcpProcess fake;
  late AcpStdioClient client;
  late DeepSeekApprovalRegistry registry;
  late List<BridgeSseEvent> events;
  late int nextBridgeId;
  AcpServerRequest questionRequest(int id, Map<String, dynamic> params) => AcpServerRequest(
    id: id,
    method: DeepSeekAcpApi.askUserQuestionMethod,
    params: params,
  );
  setUp(() async {
    fake = FakeAcpProcess();
    client = AcpStdioClient(
      launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "deepseek", args: ["serve"]),
      processFactory: (_) async => fake,
    );
    await client.connect();
    events = [];
    nextBridgeId = 0;
    registry = DeepSeekApprovalRegistry(
      client: client,
      emit: events.add,
      api: const DeepSeekAcpApi(pluginId: DeepSeekIdentity.id),
      idGenerator: () => "request-${++nextBridgeId}",
      activeSessionResolver: () => "active-session",
    );
  });
  tearDown(() async {
    await registry.dispose();
    await client.dispose();
    await fake.close();
  });
  test("production plugin composes the DeepSeek approval registry", () async {
    const api = DeepSeekAcpApi(pluginId: DeepSeekIdentity.id);
    final configurationTracker = AcpSessionConfigurationTracker();
    final commandTracker = AcpCommandTracker(selectionCommands: const {});
    final childSessionTracker = AcpChildSessionTracker();
    final mapper = DeepSeekEventMapper(
      launchDirectory: "/project",
      pluginId: DeepSeekIdentity.id,
      configurationTracker: configurationTracker,
      childSessions: childSessionTracker,
      api: api,
      messageTimeParser: const DeepSeekMessageTimeParser(),
      subagentMapper: const DeepSeekSubagentMapper(agentId: DeepSeekIdentity.id),
      delegationTracker: DeepSeekDelegationTracker(),
      compactionTracker: DeepSeekCompactionTracker(clock: const ServerClock()),
    );
    final plugin = DeepSeekPlugin(
      sesoriMcp: null,
      probedVersion: DeepSeekProbedVersion(),
      launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "deepseek", args: []),
      launchDirectory: "/project",
      processFactory: (_) async => fake,
      childSessionTracker: childSessionTracker,
      mapper: mapper,
      api: api,
      historyRepository: DeepSeekHistoryRepository(
        api: api,
        eventMapper: mapper,
        pluginId: DeepSeekIdentity.id,
        messageTimeParser: const DeepSeekMessageTimeParser(),
        subagentMapper: const DeepSeekSubagentMapper(agentId: DeepSeekIdentity.id),
      ),
      deepSeekSessionService: DeepSeekSessionService(
        repository: const DeepSeekSessionRepository(api: api),
        childSessions: childSessionTracker,
        minimumAdapterVersion: SemanticVersion.parse(value: DeepSeekRuntimeManifest.minimumVersion),
      ),
      deepSeekSessionOptionsService: DeepSeekSessionOptionsService(
        repository: const DeepSeekCatalogRepository(api: api, mapper: DeepSeekCatalogMapper()),
        configurationTracker: configurationTracker,
        pluginId: DeepSeekIdentity.id,
        discoveryTimeout: const Duration(seconds: 30),
      ),
      commandTracker: commandTracker,
    );
    final built = plugin.buildApprovalRegistry(client: client);
    expect(built, isA<DeepSeekApprovalRegistry>());
    await built.dispose();
    await plugin.dispose();
  });
  test("option, custom, and free-form answers preserve ordered question IDs", () async {
    registry.handleExtensionRequest(
      questionRequest(7, const {
        "sessionId": "session-1",
        "questions": [
          {
            "id": "q-option",
            "text": "Proceed?",
            "options": ["Yes", "No"],
            "multiSelect": true,
          },
          {"id": "q-free", "text": "Why?", "detail": "Explain the tradeoff."},
        ],
      }),
    );
    final questions = (events.single as BridgeSseQuestionAsked).questions;
    expect(questions.first.custom, isTrue);
    expect(questions.last.question, "Why?\n\nExplain the tradeoff.");
    expect(
      await registry.replyQuestion(
        requestId: "request-1",
        answers: const [
          ["Yes", "With safeguards"],
          ["Because"],
        ],
      ),
      isTrue,
    );
    expect(fake.written.single["id"], 7);
    expect((fake.written.single["result"] as Map)["answers"], [
      {
        "questionId": "q-option",
        "selectedLabels": ["Yes"],
        "customAnswer": "With safeguards",
      },
      {"questionId": "q-free", "selectedLabels": <String>[], "customAnswer": "Because"},
    ]);
  });
  test("standard permissions retain active-session fallback", () async {
    registry.attach(stream: client.serverRequests);
    fake.emit({
      "jsonrpc": "2.0",
      "id": 6,
      "method": AcpMethods.sessionRequestPermission,
      "params": {
        "toolCall": {"toolCallId": "call-1", "title": "Edit file", "kind": "edit"},
        "options": [
          {"optionId": "allow-once", "name": "Allow once", "kind": "allow_once"},
          {"optionId": "reject-once", "name": "Reject", "kind": "reject_once"},
        ],
      },
    });
    await Future<void>.delayed(Duration.zero);

    final asked = events.single as BridgeSsePermissionAsked;
    expect([asked.sessionID, asked.tool, asked.allowAlways], ["active-session", "edit", false]);
    expect(registry.replyPermission(requestId: asked.requestID, reply: PluginPermissionReply.once), isTrue);
    expect(fake.written.single["result"], {
      "outcome": {"outcome": "selected", "optionId": "allow-once"},
    });
  });
  group("an approval names what its own step does", () {
    // Shapes of adapter 0.3.1: the approval carries only the step's id.
    void step({required String id, required Map<String, dynamic> fields, String session = "s1"}) =>
        registry.followSessionUpdate(
          params: {
            "sessionId": session,
            "update": {"sessionUpdate": "tool_call", "toolCallId": id, ...fields},
          },
        );

    void shell({required String id, required String command, String session = "s1"}) =>
        step(id: id, session: session, fields: {"kind": "execute", "title": command});

    (String, String) ask({required String id, String session = "s1", Map<String, Object?>? escalation}) {
      registry.handleRequest(
        AcpServerRequest(
          id: 50 + events.length,
          method: AcpMethods.sessionRequestPermission,
          params: {
            "sessionId": session,
            "toolCall": {"toolCallId": id},
            if (escalation != null)
              "_meta": {
                "sesori.ai/deepseek": {"sandboxEscalation": escalation},
              },
            "options": const [
              {"optionId": "allow-once", "name": "Allow once", "kind": "allow_once"},
              {"optionId": "reject-once", "name": "Reject", "kind": "reject_once"},
            ],
          },
        ),
      );
      final asked = events.whereType<BridgeSsePermissionAsked>().last;
      expect(asked.allowAlways, isFalse);
      return (asked.tool, asked.description);
    }

    const unsure = ("tool", "    DeepSeek didn't say what it wants to run");

    test("the whole command, as a code block", () {
      shell(id: "call-1", command: "echo *a* &&\n  rm __b__");
      expect(ask(id: "call-1"), ("execute", "    echo *a* &&\n      rm __b__"));
    });

    // Shape of adapter 0.3.2.
    test("the sandbox it leaves and DeepSeek's reason, around the command", () {
      shell(id: "call-1", command: "npm publish");
      expect(
        ask(id: "call-1", escalation: {"mode": "danger-full-access", "reason": "Needs *npm*"}).$2,
        "Runs outside DeepSeek's sandbox.\n\n    npm publish\n\nDeepSeek's reason: Needs \\*npm\\*",
      );
      expect(ask(id: "call-1", escalation: {"mode": "workspace-write", "reason": " "}).$2, "    npm publish");
      expect(
        ask(id: "call-1", escalation: {"mode": "a-new-mode", "reason": "Needs it"}).$2,
        "    npm publish\n\nDeepSeek's reason: Needs it",
      );
      // The approval stays when the field can't be read.
      expect(ask(id: "call-1", escalation: {"reason": "No mode"}).$2, "    npm publish");
    });

    test("two approvals open at once, also with one id in two sessions", () {
      shell(id: "call-1", command: "echo one");
      shell(id: "call-2", command: "echo two");
      shell(id: "call-1", command: "echo other session", session: "s2");
      expect(ask(id: "call-2").$2, "    echo two");
      expect(ask(id: "call-1").$2, "    echo one");
      expect(ask(id: "call-1", session: "s2").$2, "    echo other session");
    });

    test("the file of an edit, and every file of a patch", () {
      step(id: "call-1", fields: {"kind": "edit", "title": "Edit /a/b.txt"});
      step(
        id: "call-2",
        fields: {
          "kind": "edit",
          "title": "Apply patch (2 files)",
          "locations": [
            {"path": "/a/c.txt"},
            {"path": "/a/d.txt"},
          ],
        },
      );
      expect(ask(id: "call-1"), ("edit", "    Edit /a/b.txt"));
      expect(ask(id: "call-2"), ("edit", "    Apply patch (2 files)\n    /a/c.txt\n    /a/d.txt"));
    });

    test("says so when the step is unknown, over, unclear or not alone", () {
      shell(id: "other", command: "echo other");
      shell(id: "over", command: "echo over");
      registry.followSessionUpdate(
        params: {
          "sessionId": "s1",
          "update": {"sessionUpdate": "tool_call_update", "toolCallId": "over", "status": "completed"},
        },
      );
      step(id: "program", fields: {"kind": "execute", "title": "Count files", "rawInput": "await tools.bash()"});
      step(id: "nameless", fields: {"title": "bash"});
      shell(id: "twice", command: "echo a");
      shell(id: "twice", command: "echo b");
      for (final id in ["missing", "over", "program", "nameless", "twice"]) {
        expect(ask(id: id), unsure, reason: id);
      }
    });
  });

  test("two sessions retain exact question and request correlation", () async {
    for (final entry in [(11, "session-1", "q1"), (12, "session-2", "q2")]) {
      registry.handleExtensionRequest(
        questionRequest(entry.$1, {
          "sessionId": entry.$2,
          "questions": [
            {
              "id": entry.$3,
              "text": "Proceed?",
              "options": ["Yes", "No"],
            },
          ],
        }),
      );
    }

    expect(events.whereType<BridgeSseQuestionAsked>().map((event) => event.sessionID), ["session-1", "session-2"]);
    expect(
      await registry.replyQuestion(
        requestId: "request-2",
        answers: const [
          ["No"],
        ],
      ),
      isTrue,
    );
    expect(
      await registry.replyQuestion(
        requestId: "request-1",
        answers: const [
          ["Yes"],
        ],
      ),
      isTrue,
    );
    expect(fake.written.map((frame) => frame["id"]), [12, 11]);
    expect((fake.written.first["result"] as Map)["answers"], [
      {
        "questionId": "q2",
        "selectedLabels": ["No"],
      },
    ]);
  });
  test("abort clears only its session and discards a late reply", () async {
    for (final entry in [(21, "session-1", "q1"), (22, "session-2", "q2")]) {
      registry.handleExtensionRequest(
        questionRequest(entry.$1, {
          "sessionId": entry.$2,
          "questions": [
            {
              "id": entry.$3,
              "text": "Proceed?",
              "options": ["Yes", "No"],
            },
          ],
        }),
      );
    }

    registry.cancelForSession(sessionId: "session-1");
    await Future<void>.delayed(Duration.zero);
    expect(
      await registry.replyQuestion(
        requestId: "request-1",
        answers: const [
          ["Yes"],
        ],
      ),
      isFalse,
    );
    expect(registry.pendingForSession(sessionId: "session-1"), isEmpty);
    expect(registry.pendingForSession(sessionId: "session-2"), hasLength(1));
    expect(fake.written.single["error"], {"code": -32603, "message": "aborted"});
  });
  test("ordered input cancellation removes old input but preserves a later reused question ID", () async {
    registry.attach(stream: client.serverRequests);
    <Map<String, dynamic>>[
      {
        "jsonrpc": "2.0",
        "id": 31,
        "method": DeepSeekAcpApi.askUserQuestionMethod,
        "params": {
          "sessionId": "session-1",
          "questions": [
            {"id": "reused", "text": "Old question"},
          ],
        },
      },
      {
        "jsonrpc": "2.0",
        "id": 32,
        "method": DeepSeekAcpApi.inputCancelMethod,
        "params": {"sessionId": "session-1"},
      },
      {
        "jsonrpc": "2.0",
        "id": 33,
        "method": DeepSeekAcpApi.askUserQuestionMethod,
        "params": {
          "sessionId": "session-1",
          "questions": [
            {"id": "reused", "text": "New question"},
          ],
        },
      },
    ].forEach(fake.emit);
    await Future<void>.delayed(Duration.zero);

    expect(
      await registry.replyQuestion(
        requestId: "request-1",
        answers: const [
          ["stale"],
        ],
      ),
      isFalse,
    );
    expect(registry.pendingForSession(sessionId: "session-1"), hasLength(1));
    expect(fake.written.map((frame) => frame["id"]), [31, 32]);
    expect(fake.written.first["error"], {"code": -32603, "message": "aborted"});
    expect(fake.written.last["result"], isEmpty);
    expect(
      await registry.replyQuestion(
        requestId: "request-2",
        answers: const [
          ["current"],
        ],
      ),
      isTrue,
    );
    expect(fake.written.last["id"], 33);
  });
  test("malformed input cancellation leaves pending input intact", () {
    registry.handleExtensionRequest(
      questionRequest(34, const {
        "sessionId": "session-1",
        "questions": [
          {"id": "question", "text": "Still pending"},
        ],
      }),
    );

    registry.handleExtensionRequest(
      const AcpServerRequest(
        id: 35,
        method: DeepSeekAcpApi.inputCancelMethod,
        params: {"sessionId": "  "},
      ),
    );

    expect(fake.written.single["error"], {
      "code": -32602,
      "message": "Invalid DeepSeek input cancellation request",
    });
    expect(registry.pendingForSession(sessionId: "session-1"), hasLength(1));
  });
  test("plan review exposes fixed options and rejects custom input", () async {
    registry.handleExtensionRequest(
      questionRequest(13, const {
        "sessionId": "session-1",
        "questions": [
          {
            "id": "plan",
            "text": "Review plan",
            "intent": "plan_review",
            "approveLabel": "Approve",
            "options": ["Approve", "Reject"],
          },
        ],
      }),
    );
    final question = (events.single as BridgeSseQuestionAsked).questions.single;
    expect([question.multiple, question.custom], [false, false]);

    final logs = await _captureWarnings(() async {
      expect(
        await registry.replyQuestion(
          requestId: "request-1",
          answers: const [
            ["Change it"],
          ],
        ),
        isTrue,
      );
    });
    await Future<void>.delayed(Duration.zero);
    expect(logs, contains("DeepSeek plan-review questions do not accept custom answers"));
    expect(fake.written.single["error"], {"code": -32603, "message": "invalid answer"});
    expect(
      await registry.replyQuestion(
        requestId: "request-1",
        answers: const [
          ["Approve"],
        ],
      ),
      isFalse,
    );
  });
  test("duplicate selected labels reject and settle the question", () async {
    registry.handleExtensionRequest(
      questionRequest(14, const {
        "sessionId": "session-1",
        "questions": [
          {
            "id": "q1",
            "text": "Pick",
            "options": ["A", "B"],
            "multiSelect": true,
          },
        ],
      }),
    );
    final logs = await _captureWarnings(() async {
      expect(
        await registry.replyQuestion(
          requestId: "request-1",
          answers: const [
            ["A", "A"],
          ],
        ),
        isTrue,
      );
    });
    await Future<void>.delayed(Duration.zero);
    expect(logs, contains("DeepSeek question answers must not contain duplicates"));
    expect(fake.written.single["error"], {"code": -32603, "message": "invalid answer"});
    expect(registry.hasAnyPendingInput, isFalse);
  });
  test("empty answer rejects and settles pending question", () async {
    registry.handleExtensionRequest(
      questionRequest(8, const {
        "sessionId": "session-1",
        "questions": [
          {
            "id": "q1",
            "text": "Proceed?",
            "options": ["Yes", "No"],
          },
        ],
      }),
    );
    expect(await registry.replyQuestion(requestId: "request-1", answers: const [<String>[]]), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(fake.written.single["error"], {"code": -32603, "message": "invalid answer"});
    expect(registry.hasAnyPendingInput, isFalse);
  });
  test("oversized custom answer rejects and settles pending question", () async {
    registry.handleExtensionRequest(
      questionRequest(9, const {
        "sessionId": "session-1",
        "questions": [
          {"id": "q1", "text": "Explain"},
        ],
      }),
    );
    expect(
      await registry.replyQuestion(
        requestId: "request-1",
        answers: [
          ["x".padRight(2049, "x")],
        ],
      ),
      isTrue,
    );
    await Future<void>.delayed(Duration.zero);
    expect(fake.written.single["error"], {"code": -32603, "message": "invalid answer"});
    expect(registry.hasAnyPendingInput, isFalse);
  });
  test("malformed question rejects without pending state", () {
    registry.handleExtensionRequest(questionRequest(10, const {"questions": <Object>[]}));
    expect(fake.written.single["error"], {"code": -32602, "message": "Invalid DeepSeek question request"});
    expect(registry.hasAnyPendingInput, isFalse);
  });
  test("dispose rejects pending DeepSeek questions and clears phone state", () async {
    registry.handleExtensionRequest(
      questionRequest(15, const {
        "sessionId": "session-1",
        "questions": [
          {
            "id": "q1",
            "text": "Proceed?",
            "options": ["Yes", "No"],
          },
        ],
      }),
    );
    await registry.dispose();
    await Future<void>.delayed(Duration.zero);

    expect(fake.written.single["error"], {"code": -32603, "message": "bridge dispose"});
    expect(events.last, isA<BridgeSseQuestionRejected>());
    expect(registry.hasAnyPendingInput, isFalse);
  });
}

Future<String> _captureWarnings(Future<void> Function() action) async {
  final previousLevel = Log.level;
  final stderr = _BufferingStdout();
  try {
    Log.level = LogLevel.warning;
    await IOOverrides.runZoned(action, stderr: () => stderr);
  } finally {
    Log.level = previousLevel;
  }
  return stderr.text;
}

final class _BufferingStdout() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  String get text => _buffer.toString();

  @override
  void writeln([Object? object = ""]) => _buffer.writeln(object);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
