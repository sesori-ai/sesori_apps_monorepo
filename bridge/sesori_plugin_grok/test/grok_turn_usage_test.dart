import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:grok_plugin/grok_plugin.dart";
import "package:grok_plugin/src/api/grok_acp_api.dart";
import "package:grok_plugin/src/api/models/grok_protocol_dto.dart";
import "package:grok_plugin/src/api/models/grok_session_notification_dto.dart";
import "package:grok_plugin/src/trackers/grok_turn_usage_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const String _root = "01a00000-0000-7000-8000-000000000001";
const String _child = "01a00000-0000-7000-8000-000000000002";

typedef _Counts = ({int input, int? cacheRead, int? cacheWrite, int output});

/// A recorded turn end and what Grok said the session had used right after it.
typedef _Turn = ({Map<String, dynamic> frame, Map<String, dynamic> sessionUsage});

List<Map<String, dynamic>> _fixture({required String name}) =>
    switch (jsonDecode(File("test/fixtures/protocol/v1/$name").readAsStringSync())) {
      final List<dynamic> entries => entries.whereType<Map<String, dynamic>>().toList(growable: false),
      _ => throw FormatException("$name is not a list"),
    };

final Map<String, _Turn> _recorded = {
  for (final entry in _fixture(name: "turn_usage.json"))
    if (entry case {
      "case": final String name,
      "frame": final Map<String, dynamic> frame,
      "sessionUsage": final Map<String, dynamic> sessionUsage,
    })
      name: (frame: frame, sessionUsage: sessionUsage),
};

_Turn _turn({required String name}) => _recorded[name] ?? (throw StateError("no recorded turn '$name'"));

void main() {
  late FakeAcpProcess fake;
  late GrokPlugin plugin;
  late List<_Counts> counted;
  var answeredReads = 0;

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

  List<Map<String, dynamic>> reads() => [
    for (final frame in fake.written)
      if (frame["method"] == GrokAcpApi.sessionUsageMethod) frame,
  ];

  Future<void> answer({required String method, required Map<String, dynamic> result}) async {
    for (var attempt = 0; attempt < 400; attempt++) {
      for (final frame in fake.written) {
        if (frame["method"] != method) continue;
        fake.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    throw StateError("agent never received '$method'");
  }

  Future<void> connect() async {
    fake = FakeAcpProcess();
    answeredReads = 0;
    final connecting = plugin.ensureConnected();
    await answer(
      method: AcpMethods.initialize,
      result: {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": [
          {"id": "cached_token", "name": "Cached token"},
        ],
        "_meta": {
          "grokShell": true,
          "agentVersion": "2.0.25",
          "modelState": {
            "currentModelId": "synthetic:model",
            "availableModels": [
              {"modelId": "synthetic:model", "name": "Synthetic"},
            ],
          },
        },
      },
    );
    await answer(method: AcpMethods.authenticate, result: const {});
    expect(await connecting, isTrue);
  }

  /// Answers the next read of a session's total, which must be waiting.
  Future<void> answerRead({required Map<String, dynamic> sessionUsage}) async {
    await settle();
    fake.emit({"jsonrpc": "2.0", "id": reads()[answeredReads++]["id"], "result": sessionUsage});
    await settle();
  }

  Future<void> play({required String name}) async {
    final turn = _turn(name: name);
    fake.emit(turn.frame);
    await answerRead(sessionUsage: turn.sessionUsage);
  }

  Future<void> expectNoRead({required Map<String, dynamic> frame}) async {
    fake.emit(frame);
    await settle();
    expect(reads(), hasLength(answeredReads));
  }

  setUp(() async {
    counted = [];
    plugin = GrokPlugin(
      sesoriMcp: null,
      binaryPath: "grok",
      launchDirectory: "/repo",
      environment: const {},
      processFactory: (_) async => fake,
      clock: const ServerClock(),
    );
    final events = plugin.events.listen((event) {
      if (event case BridgeSseTurnUsage(
        usage: PluginTurnUsage(
          :final inputTokens,
          :final cacheReadTokens,
          :final cacheWriteTokens,
          :final outputTokens,
        ),
      )) {
        counted.add((
          input: inputTokens,
          cacheRead: cacheReadTokens,
          cacheWrite: cacheWriteTokens,
          output: outputTokens,
        ));
      }
    });
    addTearDown(events.cancel);
    await connect();
  });

  tearDown(() async {
    await plugin.dispose();
    await fake.close();
  });

  test("counts every recorded turn once, with its sub-agents", () async {
    await play(name: "plain");
    expect(counted, [(input: 77629, cacheRead: 378, cacheWrite: null, output: 178)]);
    await play(name: "tools");
    expect(counted.last, (input: 160253, cacheRead: 761, cacheWrite: null, output: 361));
    await play(name: "foreground sub-agent");
    expect(counted.last, (input: 250869, cacheRead: 1152, cacheWrite: null, output: 552));
    await play(name: "background sub-agent still running");
    expect(counted.last, (input: 174239, cacheRead: 775, cacheWrite: null, output: 375));

    // Grok's own turn used 91,007 input tokens and the sub-agent 89,007.
    await play(name: "turn Grok starts when the background sub-agent ends");
    expect(counted.last, (input: 180014 - 780, cacheRead: 780, cacheWrite: null, output: 380));

    await play(name: "stopped after a tool call");
    expect(counted.last, (input: 93613, cacheRead: 394, cacheWrite: null, output: 194));
    await play(name: "failed after a tool call");
    expect(counted.last, (input: 96610, cacheRead: 397, cacheWrite: null, output: 197));
    await play(name: "after a compaction");
    expect(counted.last, (input: 100606, cacheRead: 401, cacheWrite: null, output: 201));
    expect(counted, hasLength(8));
  });

  test("reports cache writes apart from input", () async {
    await play(name: "cache writes");
    expect(counted, [(input: 217014, cacheRead: 817, cacheWrite: 297, output: 417)]);
  });

  test("a turn that used nothing is not counted", () async {
    for (final (before, name) in [
      ("turn Grok starts when the background sub-agent ends", "stopped before any model call ended"),
      ("stopped after a tool call", "failed before any model call ended"),
      ("failed after a tool call", "compaction"),
    ]) {
      await play(name: before);
      counted.clear();
      await play(name: name);
      expect(counted, isEmpty, reason: name);
    }
  });

  test("a sub-agent that ended before a turn without usage counts with that turn", () async {
    await play(name: "background sub-agent still running");
    counted.clear();
    // The recorded total after the sub-agent and the turn it woke ended.
    fake.emit(_turn(name: "stopped before any model call ended").frame);
    await answerRead(sessionUsage: _turn(name: "stopped before any model call ended").sessionUsage);
    expect(counted, [(input: 180014 - 780, cacheRead: 780, cacheWrite: null, output: 380)]);
  });

  test("a turn repeated from history is not counted", () async {
    await expectNoRead(frame: _turn(name: "replayed after a restart").frame);
    // 1.0.30 repeats finished turns with their usage.
    var repeatedUsage = 0;
    for (final frame in _fixture(name: "replay_compaction_auto.json")) {
      if (frame case {
        "params": {"update": {"sessionUpdate": "turn_completed", "usage": {"totalTokens": int()}}},
      }) {
        repeatedUsage++;
      }
      await expectNoRead(frame: frame);
    }
    expect(repeatedUsage, greaterThan(0));
    expect(counted, isEmpty);
  });

  test("a sub-agent's own turn is left to its root", () async {
    fake.emit({
      "jsonrpc": "2.0",
      "method": GrokSessionProtocol.notificationMethod,
      "params": {
        "sessionId": _root,
        "update": {
          "sessionUpdate": "subagent_spawned",
          "subagent_id": _child,
          "child_session_id": _child,
          "description": "Synthetic child",
        },
      },
    });
    if (_turn(name: "plain").frame case {"method": final String method, "params": {"update": final Object update}}) {
      await expectNoRead(
        frame: {
          "jsonrpc": "2.0",
          "method": method,
          "params": {"sessionId": _child, "update": update},
        },
      );
    } else {
      fail("unexpected fixture");
    }
    expect(counted, isEmpty);
  });

  for (final (name, usage, meta) in <(String, Object, Map<String, Object>)>[
    ("a damaged count", {"totalTokens": "many"}, {}),
    ("a damaged usage", "many", {}),
    ("a damaged replay mark", {"totalTokens": 5}, {"isReplay": "no"}),
  ]) {
    test("$name still ends the turn, counted from the session's total", () async {
      void update(Map<String, Object?> update) => fake.emit({
        "jsonrpc": "2.0",
        "method": GrokSessionProtocol.notificationMethod,
        "params": {"sessionId": _root, "update": update, "_meta": meta},
      });
      update({
        "sessionUpdate": "subagent_spawned",
        "subagent_id": _child,
        "child_session_id": _child,
        "description": "Synthetic child",
      });
      update({
        "sessionUpdate": "subagent_finished",
        "subagent_id": _child,
        "child_session_id": _child,
        "status": "completed",
        "will_wake": true,
      });
      await settle();
      expect(plugin.childSessionTracker.hasRootHold(sessionId: _root), isTrue);
      update({
        "sessionUpdate": "turn_completed",
        "prompt_id": "subagent-completed-$_child",
        "usage": usage,
      });
      await settle();
      expect(plugin.childSessionTracker.hasRootHold(sessionId: _root), isFalse);
      await answerRead(sessionUsage: _turn(name: "plain").sessionUsage);
      expect(counted, [(input: 77629, cacheRead: 378, cacheWrite: null, output: 178)]);
    });
  }

  test("a new Grok process starts the count at 0", () async {
    await play(name: "after a restart");
    counted.clear();
    fake.exit(1);
    await plugin.resetConnectionAfterExit();
    await connect();
    // Its first turn brings the same total again, which is new spending.
    await play(name: "after a restart");
    expect(counted, [(input: 103603, cacheRead: 404, cacheWrite: null, output: 204)]);
  });

  test("a session closed and loaded starts the count at 0", () async {
    await play(name: "tools");
    counted.clear();
    await play(name: "after a close and load");
    expect(counted, [(input: 104602, cacheRead: 405, cacheWrite: null, output: 205)]);
  });

  test("turns that end together are read in order and counted once", () async {
    final (first, second) = (_turn(name: "plain"), _turn(name: "tools"));
    fake.emitChunk(messages: [first.frame, second.frame]);
    await settle();
    expect(reads(), hasLength(1), reason: "the second read waits for the first");
    // Grok had already added the second turn when it answered the first read.
    await answerRead(sessionUsage: second.sessionUsage);
    await answerRead(sessionUsage: second.sessionUsage);
    expect(counted, [(input: 239021 - 1139, cacheRead: 1139, cacheWrite: null, output: 539)]);
  });

  for (final (name, answer) in <(String, Map<String, Object>)>[
    (
      "a failed read",
      {
        "error": {"code": -32002, "message": "Resource not found"},
      },
    ),
    (
      "an unreadable total",
      {
        "result": {
          "usage": {"inputTokens": "many"},
        },
      },
    ),
  ]) {
    test("$name never leaves its tokens to a later turn", () async {
      fake.emit(_turn(name: "plain").frame);
      await settle();
      fake.emit({"jsonrpc": "2.0", "id": reads()[answeredReads++]["id"], ...answer});
      await settle();
      // This total still holds the lost turn, so it is only where counting starts again.
      await play(name: "tools");
      expect(counted, isEmpty);
      await play(name: "foreground sub-agent");
      expect(counted, [(input: 250869, cacheRead: 1152, cacheWrite: null, output: 552)]);
    });
  }

  test("cache counts larger than the input are not counted", () {
    final usage = GrokTurnUsageTracker().count(
      sessionId: _root,
      total: const GrokSessionUsageDto(inputTokens: 10, outputTokens: 5, cachedReadTokens: 11, cacheCreationTokens: 0),
    );
    expect(usage, isNull);
  });
}
