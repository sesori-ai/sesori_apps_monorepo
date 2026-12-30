import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:grok_plugin/src/api/models/grok_session_notification_dto.dart";
import "package:grok_plugin/src/grok_event_mapper.dart";
import "package:grok_plugin/src/trackers/grok_compaction_tracker.dart";
import "package:grok_plugin/src/trackers/grok_turn_usage_tracker.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;
import "package:test/test.dart";

const String _root = "01a00000-0000-7000-8000-000000000001";
const String _child = "01a00000-0000-7000-8000-000000000002";
const String _toolCallId = "call-00000000-0000-4000-8000-000000000000-0";
const String _tileMessageId = "$_root-subagent-$_child";

AcpNotification _fixture(String name) {
  final decoded = jsonDecode(File("test/fixtures/protocol/v1/$name").readAsStringSync()) as Map;
  final frame = decoded.cast<String, dynamic>();
  return AcpNotification(
    method: frame["method"] as String,
    params: (frame["params"] as Map).cast<String, dynamic>(),
  );
}

PluginMessagePartSubtask _subtask(BridgeSseEvent event) =>
    (event as BridgeSseMessagePartUpdated).part as PluginMessagePartSubtask;

void main() {
  group("GrokEventMapper sub-agent lifecycle", () {
    late AcpChildSessionTracker tracker;
    late AcpSessionConfigurationTracker configuration;
    late GrokEventMapper mapper;

    setUp(() {
      tracker = AcpChildSessionTracker();
      configuration = AcpSessionConfigurationTracker()
        ..setProcessDefaults(modelId: "synthetic:default", providerId: "xai")
        ..setSessionOverride(sessionId: _root, modelId: "synthetic:root", providerId: "xai");
      mapper = GrokEventMapper(
        launchDirectory: "/launch",
        pluginId: "grok",
        configurationTracker: configuration,
        childSessions: tracker,
        compactionTracker: GrokCompactionTracker(clock: const ServerClock()),
        turnUsageTracker: GrokTurnUsageTracker(),
      )..setSessionProject(sessionId: _root, directory: "/project");
      mapper.beginTurn(sessionId: _root, messageId: null);
    });

    tearDown(() => tracker.dispose());

    test("the spawn_subagent tool call renders no card and its updates are dropped", () {
      expect(mapper.map(_fixture("subagent_tool_call.json")), isEmpty);
      expect(mapper.sessionIdForToolCallId(toolCallId: _toolCallId), _root, reason: "permission attribution");
      final completed = mapper.map(
        const AcpNotification(
          method: "session/update",
          params: {
            "sessionId": _root,
            "update": {"sessionUpdate": "tool_call_update", "toolCallId": _toolCallId, "status": "completed"},
          },
        ),
      );
      expect(completed, isEmpty);
      expect(tracker.childStatuses, isEmpty);
    });

    test("subagent_spawned creates the child under the root's project; the child's prompt opens the tile", () {
      mapper.map(_fixture("subagent_tool_call.json"));
      final spawned = mapper.map(_fixture("subagent_spawned.json"));
      expect(spawned, hasLength(2));
      final created = shared.Session.fromJson((spawned[0] as BridgeSseSessionCreated).info);
      expect(created.id, _child);
      expect(created.parentID, _root);
      expect(created.directory, "/project");
      expect(created.projectID, "/project");
      expect(created.title, "Synthetic child task");
      expect((spawned[1] as BridgeSseSessionStatus).status, const PluginSessionStatus.busy());
      expect(tracker.busyChildIds(sessionId: _root), {_child});
      expect(tracker.runningChildren(sessionId: _root).single.isBackground, isFalse);

      final prompted = mapper.map(_fixture("subagent_child_prompt.json"));
      final envelope = prompted.whereType<BridgeSseMessageUpdated>().single.info;
      expect(envelope, isA<PluginMessageAssistant>());
      expect(envelope.id, _tileMessageId);
      expect(envelope.sessionID, _root);
      final tile = _subtask(prompted.whereType<BridgeSseMessagePartUpdated>().single);
      expect(tile.sessionID, _root);
      expect(tile.messageID, _tileMessageId);
      expect(tile.prompt, "Synthetic child prompt");
      expect(tile.description, "Synthetic child task");
      expect(tile.agent, "general-purpose");
      expect(tile.childSessionID, _child);
      expect(tile.taskState?.status, PluginToolStatus.running);
    });

    test("the child's reported model stamps its own messages", () {
      mapper.map(_fixture("subagent_spawned.json"));
      expect(mapper.modelForSession(sessionId: _child), "synthetic:model-alpha");
      expect(mapper.providerForSession(sessionId: _child), "xai");
      expect(mapper.modelForSession(sessionId: _root), "synthetic:root");
    });

    test("a reordered spawn tool_call_update opens no tool card either", () {
      final events = mapper.map(
        const AcpNotification(
          method: "session/update",
          params: {
            "sessionId": _root,
            "update": {
              "sessionUpdate": "tool_call_update",
              "toolCallId": _toolCallId,
              "status": "completed",
              "_meta": {
                "x.ai/tool": {"name": "spawn_subagent", "kind": "task"},
              },
            },
          },
        ),
      );
      expect(events, isEmpty);
      expect(mapper.map(_fixture("subagent_tool_call.json")), isEmpty);
    });

    test("an unclassifiable partial update before the spawn call is retired by the call", () {
      const partial = AcpNotification(
        method: "session/update",
        params: {
          "sessionId": _root,
          "update": {"sessionUpdate": "tool_call_update", "toolCallId": _toolCallId, "status": "in_progress"},
        },
      );
      expect(mapper.map(partial).whereType<BridgeSseMessagePartUpdated>(), hasLength(1), reason: "no _meta yet");
      expect(mapper.map(_fixture("subagent_tool_call.json")), isEmpty);
      expect(mapper.map(partial), isEmpty, reason: "suppressed once the call identified the spawn");
    });

    test("a spawn with an empty child id is undeliverable and dropped", () {
      expect(
        mapper.map(
          const AcpNotification(
            method: GrokSessionProtocol.notificationMethod,
            params: {
              "sessionId": _root,
              "update": {"sessionUpdate": "subagent_spawned", "subagent_id": "", "child_session_id": ""},
            },
          ),
        ),
        isEmpty,
      );
      expect(tracker.childStatuses, isEmpty);
      expect(mapper.modelForSession(sessionId: ""), "synthetic:default");
    });

    test("a root user chunk is still dropped", () {
      expect(
        mapper.map(
          const AcpNotification(
            method: "session/update",
            params: {
              "sessionId": _root,
              "update": {
                "sessionUpdate": "user_message_chunk",
                "content": {"type": "text", "text": "echo"},
              },
            },
          ),
        ),
        isEmpty,
      );
    });

    test("subagent_progress redraws nothing", () {
      mapper
        ..map(_fixture("subagent_spawned.json"))
        ..map(_fixture("subagent_child_prompt.json"));
      expect(mapper.map(_fixture("subagent_progress.json")), isEmpty);
    });

    test("a waking child finish holds the root until its autonomous turn completes", () {
      mapper
        ..map(_fixture("subagent_spawned.json"))
        ..map(_fixture("subagent_child_prompt.json"));

      final events = mapper.map(_fixture("subagent_finished_completed.json"));
      expect(events, hasLength(2));
      final tile = _subtask(events[0]);
      expect(tile.messageID, _tileMessageId);
      expect(tile.taskState?.status, PluginToolStatus.completed);
      expect(tile.taskState?.output, "synthetic final text");
      expect((events[1] as BridgeSseSessionStatus).status, const PluginSessionStatus.idle());
      expect(tracker.childStatuses, {_child: const PluginSessionStatus.idle()});
      expect(tracker.hasRootHold(sessionId: _root), isTrue);

      expect(mapper.map(_fixture("subagent_wake_turn_completed.json")), isEmpty);
      expect(tracker.hasRootHold(sessionId: _root), isFalse);
      expect(tracker.hasActiveWork, isFalse);
    });

    test("the autonomous turn's completion finalizes the text it streamed", () {
      AcpNotification chunk(String text) => AcpNotification(
        method: "session/update",
        params: {
          "sessionId": _root,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": text},
          },
        },
      );
      mapper
        ..map(_fixture("subagent_spawned.json"))
        ..map(_fixture("subagent_child_prompt.json"))
        ..map(_fixture("subagent_finished_completed.json"))
        ..map(chunk("Child A finished."));

      final events = mapper.map(_fixture("subagent_wake_turn_completed.json"));
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part, isA<PluginMessagePartText>().having((text) => text.text, "text", "Child A finished."));

      mapper.map(chunk("Later."));
      expect(mapper.map(_fixture("subagent_wake_turn_completed.json")), isEmpty, reason: "a stale completion");
      final later = mapper.finalizeTurn(sessionId: _root).whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(later.id, isNot(part.id), reason: "the next turn must not overwrite the wake-up reply");
    });

    test("subagent_finished cancelled marks the tile cancelled", () {
      mapper
        ..map(_fixture("subagent_spawned.json"))
        ..map(_fixture("subagent_child_prompt.json"));

      final tile = _subtask(mapper.map(_fixture("subagent_finished_cancelled.json"))[0]);
      expect(tile.taskState?.status, PluginToolStatus.cancelled);
      expect(tile.taskState?.error, isNull);
      expect(tile.taskState?.output, isNull);
      expect(tracker.hasRootHold(sessionId: _root), isFalse);
    });

    test("the tracker survives the turn boundary", () {
      mapper
        ..map(_fixture("subagent_spawned.json"))
        ..map(_fixture("subagent_child_prompt.json"))
        ..beginTurn(sessionId: _root, messageId: "next-turn");

      final events = mapper.map(_fixture("subagent_finished_completed.json"));
      expect(_subtask(events[0]).messageID, _tileMessageId);
    });

    test("an unknown status parses to the unknown lifecycle state", () {
      mapper
        ..map(_fixture("subagent_spawned.json"))
        ..map(_fixture("subagent_child_prompt.json"));
      final tile = _subtask(
        mapper.map(
          const AcpNotification(
            method: GrokSessionProtocol.notificationMethod,
            params: {
              "sessionId": _root,
              "update": {
                "sessionUpdate": "subagent_finished",
                "subagent_id": _child,
                "child_session_id": _child,
                "status": "evaporated",
              },
            },
          ),
        )[0],
      );
      expect(tile.taskState?.status, PluginToolStatus.unknown);
    });

    test("other x.ai updates, malformed payloads, and foreign methods are dropped", () {
      expect(
        mapper.map(
          const AcpNotification(
            method: GrokSessionProtocol.notificationMethod,
            params: {
              "sessionId": _root,
              "update": {"sessionUpdate": "turn_completed", "stop_reason": "end_turn"},
            },
          ),
        ),
        isEmpty,
      );
      expect(
        mapper.map(
          const AcpNotification(
            method: GrokSessionProtocol.notificationMethod,
            params: {
              "sessionId": _root,
              "update": {"sessionUpdate": "subagent_spawned", "subagent_id": 7},
            },
          ),
        ),
        isEmpty,
      );
      expect(
        mapper.map(const AcpNotification(method: "_x.ai/queue/changed", params: {"sessionId": _root})),
        isEmpty,
      );
      expect(tracker.childStatuses, isEmpty);
    });

    test("an ordinary Grok tool call still renders as a tool card", () {
      final events = mapper.map(
        const AcpNotification(
          method: "session/update",
          params: {
            "sessionId": _root,
            "update": {
              "sessionUpdate": "tool_call",
              "toolCallId": "call-plain",
              "title": "run_terminal_command",
              "rawInput": {"command": "true"},
              "_meta": {
                "x.ai/tool": {"name": "run_terminal_command", "kind": "execute"},
              },
            },
          },
        ),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect(part, isA<PluginMessagePartTool>());
      expect((part as PluginMessagePartTool).sesoriTool, isNull);
    });

    test("a finished command that exited with an error shows as failed", () {
      for (final (status, metaName, exitCode, expected) in [
        ("completed", "run_terminal_command", 0, PluginToolStatus.completed),
        ("completed", "run_terminal_command", 3, PluginToolStatus.error),
        ("completed", "run_terminal_command", null, PluginToolStatus.completed),
        ("in_progress", "run_terminal_command", 3, PluginToolStatus.running),
        ("completed", "read_file", 3, PluginToolStatus.completed),
      ]) {
        final events = mapper.map(
          AcpNotification(
            method: "session/update",
            params: {
              "sessionId": _root,
              "update": {
                "sessionUpdate": "tool_call_update",
                "toolCallId": "call-$status-$metaName-$exitCode",
                "kind": "execute",
                "status": status,
                "content": const [
                  {
                    "type": "content",
                    "content": {"type": "text", "text": "Fixture output"},
                  },
                ],
                "rawOutput": {"type": "Bash", "exit_code": exitCode},
                "_meta": {
                  "x.ai/tool": {"name": metaName, "kind": "execute"},
                },
              },
            },
          ),
        );
        final state = events.whereType<BridgeSseMessagePartUpdated>().single.part.asTool.state;
        final reason = "$status $metaName $exitCode";
        expect(state.status, expected, reason: reason);
        expect(state.error ?? state.output, "Fixture output", reason: reason);
      }
    });

    test("a use_tool call to a Sesori MCP tool is marked", () {
      final events = mapper.map(
        const AcpNotification(
          method: "session/update",
          params: {
            "sessionId": _root,
            "update": {
              "sessionUpdate": "tool_call",
              "toolCallId": "call-sesori",
              "title": "use_tool",
              "rawInput": {"tool_name": "sesori_bridge__send_page", "arguments": <String, dynamic>{}},
              "_meta": {
                "x.ai/tool": {"name": "use_tool", "kind": "other"},
              },
            },
          },
        ),
      );
      final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
      expect((part as PluginMessagePartTool).sesoriTool, "send_page");
    });

    test("only a use_tool call to a Sesori MCP tool is Sesori's", () {
      for (final (toolName, metaName, expected) in [
        ("sesori_bridge__message_agent", "use_tool", "message_agent"),
        ("github__search", "use_tool", null),
        ("sesori_bridge__send_page", "run_terminal_command", null),
      ]) {
        final update = {
          "sessionUpdate": "tool_call_update",
          "toolCallId": "call",
          "rawInput": {"tool_name": toolName},
          "_meta": {
            "x.ai/tool": {"name": metaName, "kind": "other"},
          },
        };
        expect(mapper.sesoriToolForToolUpdate(update: update), expected, reason: "$metaName $toolName");
      }
    });
  });

  group("GrokEventMapper compaction row", () {
    late AcpChildSessionTracker tracker;
    late _FakeClock clock;
    late GrokEventMapper mapper;

    setUp(() {
      tracker = AcpChildSessionTracker();
      clock = _FakeClock(DateTime.fromMillisecondsSinceEpoch(5000));
      mapper = GrokEventMapper(
        launchDirectory: "/launch",
        pluginId: "grok",
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: tracker,
        compactionTracker: GrokCompactionTracker(clock: clock),
        turnUsageTracker: GrokTurnUsageTracker(),
      );
      mapper.beginTurn(sessionId: _root, messageId: null);
    });

    tearDown(() => tracker.dispose());

    ({PluginMessage message, PluginMessagePartCompaction part}) row(List<BridgeSseEvent> events) => (
      message: events.whereType<BridgeSseMessageUpdated>().single.info,
      part: events.whereType<BridgeSseMessagePartUpdated>().single.part as PluginMessagePartCompaction,
    );

    test("an automatic compaction runs from its start and settles in place with the freed tokens", () {
      final started = row(mapper.map(_fixture("compaction_auto_started.json")));
      expect(started.message, isA<PluginMessageAssistant>());
      expect(started.message.sessionID, _root);
      // The start event's id and time, which its history replay repeats.
      expect(started.message.id, GrokSessionProtocol.compactionMessageId(sessionId: _root, key: "$_root-13"));
      expect(started.message.time?.created, 1790000000000);
      expect(started.part.messageID, started.message.id);
      expect(started.part.compactionState, const PluginCompactionState.running(summary: null));

      clock.current = DateTime.fromMillisecondsSinceEpoch(20000);
      final completedEvents = mapper.map(_fixture("compaction_auto_completed.json"));
      final completed = row(completedEvents);
      expect(completed.message.id, started.message.id);
      expect(completed.message.time?.created, 1790000000000, reason: "the row keeps its place and timer start");
      expect(completed.part.id, started.part.id);
      expect(
        completed.part.compactionState,
        const PluginCompactionState.completed(summary: null, freedTokens: 21022 - 18671, trigger: .auto),
      );
      expect(completedEvents.last, isA<BridgeSseSessionCompacted>());
    });

    test("a manual /compact runs from its queue entry, once, and settles with the freed tokens", () {
      final started = row(mapper.map(_fixture("compaction_manual_running.json")));
      expect(started.part.compactionState, const PluginCompactionState.running(summary: null));
      // The `/compact` prompt's id, which its replay's turn end repeats; the
      // queue entry has no time, so the bridge stamps it.
      expect(
        started.message.id,
        GrokSessionProtocol.compactionMessageId(sessionId: _root, key: "00000000-0000-4000-8000-0000000000c1"),
      );
      expect(started.message.time?.created, 5000);
      // Every queue change while it runs repeats the running entry.
      expect(row(mapper.map(_fixture("compaction_manual_running.json"))).message.id, started.message.id);

      final completed = row(mapper.map(_fixture("compaction_manual_completed.json")));
      expect(completed.message.id, started.message.id);
      expect(
        completed.part.compactionState,
        const PluginCompactionState.completed(summary: null, freedTokens: 19992 - 19017, trigger: .manual),
      );
    });

    test("a compaction that freed nothing shows no count", () {
      mapper.map(_fixture("compaction_manual_running.json"));
      final completed = row(
        mapper.map(
          const AcpNotification(
            method: "_x.ai/session_notification",
            params: {
              "sessionId": _root,
              "update": {"sessionUpdate": "auto_compact_completed", "tokens_before": 1474, "tokens_after": 1474},
            },
          ),
        ),
      );
      expect(
        completed.part.compactionState,
        const PluginCompactionState.completed(summary: null, freedTokens: null, trigger: .manual),
      );
    });

    test("a failed automatic compaction becomes a failure note, and Grok's retry gets its own row", () {
      final started = row(mapper.map(_fixture("compaction_auto_started.json")));
      final failed = row(mapper.map(_fixture("compaction_auto_failed.json")));
      expect(failed.message.id, started.message.id);
      expect(failed.part.compactionState, const PluginCompactionState.failed(reason: null));

      final retry = _fixture("compaction_auto_started.json");
      final retried = row(
        mapper.map(
          AcpNotification(
            method: retry.method,
            params: {
              ...retry.params,
              "_meta": {"eventId": "$_root-16", "agentTimestampMs": 1790000000100},
            },
          ),
        ),
      );
      expect(retried.message.id, isNot(started.message.id));
      expect(retried.part.compactionState, const PluginCompactionState.running(summary: null));
    });

    test("a turn that ends first leaves the running row to the bridge sweep", () {
      mapper.map(_fixture("compaction_auto_started.json"));
      mapper.finalizeTurn(sessionId: _root);
      expect(mapper.map(_fixture("compaction_auto_completed.json")).single, isA<BridgeSseSessionCompacted>());
      expect(mapper.map(_fixture("compaction_auto_failed.json")), isEmpty);
    });

    test("another running prompt starts no row", () {
      expect(
        mapper.map(
          const AcpNotification(
            method: "_x.ai/queue/changed",
            params: {
              "sessionId": _root,
              "entries": <Object>[],
              "runningText": "/compactor please",
              "runningKind": "prompt",
            },
          ),
        ),
        isEmpty,
      );
    });

    test("compaction frames wait behind a prompt still being written", () {
      for (final name in ["compaction_auto_started.json", "compaction_manual_running.json"]) {
        expect(mapper.shouldBufferDuringPromptWrite(notification: _fixture(name)), isTrue, reason: name);
      }
    });
  });
}

final class _FakeClock(var DateTime current) implements ServerClock {
  @override
  DateTime now() => current;

  @override
  Future<void> delay({required Duration duration}) async {}
}
