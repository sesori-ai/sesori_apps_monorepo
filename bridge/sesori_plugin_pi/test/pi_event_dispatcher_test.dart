import "package:pi_plugin/src/api/models/pi_event.dart";
import "package:pi_plugin/src/api/models/pi_session_history_dto.dart";
import "package:pi_plugin/src/repositories/mappers/pi_history_mapper.dart";
import "package:pi_plugin/src/repositories/mappers/pi_message_identity_builder.dart";
import "package:pi_plugin/src/services/pi_event_dispatcher.dart";
import "package:pi_plugin/src/trackers/pi_message_identity_tracker.dart";
import "package:pi_plugin/src/trackers/pi_tool_tracker.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  const sessionId = "session";
  final now = DateTime.utc(2026);
  late PiHistoryMapper history;
  late PiEventDispatcher dispatcher;
  late PiMessageIdentityTracker identities;

  setUp(() {
    identities = PiMessageIdentityTracker(pluginId: "pi");
    history = PiHistoryMapper(pluginId: "pi");
    dispatcher = PiEventDispatcher(
      historyMapper: history,
      identityTracker: identities,
      toolTracker: PiToolTracker(),
    );
  });

  test("streaming indices and authoritative final equal cold replay", () {
    final start = _assistant(content: const [], timestamp: 100);
    final finalMessage = _assistant(
      content: [
        {"type": "thinking", "thinking": "Reason"},
        {"type": "text", "text": "Answer"},
        {"type": "toolCall", "id": "call-1", "name": "read", "arguments": <String, Object?>{}},
      ],
      timestamp: 100,
      stopReason: "toolUse",
    );

    dispatcher.map(sessionId: sessionId, event: _event("message_start", {"message": start}), now: now);
    final streamed = <BridgeSseEvent>[
      ...dispatcher.map(
        sessionId: sessionId,
        event: _event("message_update", {
          "assistantMessageEvent": {"type": "text_delta", "contentIndex": 1, "delta": "Ans"},
        }),
        now: now,
      ),
      ...dispatcher.map(
        sessionId: sessionId,
        event: _event("message_update", {
          "assistantMessageEvent": {"type": "thinking_delta", "contentIndex": 0, "delta": "Rea"},
        }),
        now: now,
      ),
      ...dispatcher.map(
        sessionId: sessionId,
        event: _event("message_update", {
          "assistantMessageEvent": {
            "type": "toolcall_end",
            "contentIndex": 2,
            "toolCall": {"id": "call-1", "name": "read", "arguments": <String, Object?>{}},
          },
        }),
        now: now,
      ),
    ];
    final finalEvents = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {"message": finalMessage}),
      now: now,
    );

    expect(streamed.whereType<BridgeSseMessageUpdated>(), hasLength(1));
    expect(
      streamed.whereType<BridgeSseMessagePartDelta>().map((event) => event.partID),
      ["pi:session:assistant:100:1-block-2", "pi:session:assistant:100:1-block-1"],
    );
    final replay = history
        .map(
          sessionId: sessionId,
          entries: [
            PiSessionEntryDto.message(
              id: "entry",
              parentId: null,
              timestamp: DateTime.utc(2026),
              message: PiAgentMessageDto.fromJson(finalMessage),
            ),
          ],
          leafId: "entry",
          identities: PiMessageIdentityBuilder(pluginId: "pi", sessionId: sessionId),
        )
        .single;
    expect((finalEvents.first as BridgeSseMessageUpdated).info, replay.info);
    expect(finalEvents.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part), replay.parts);
  });

  test("announces a pending tool at toolcall_start and avoids a duplicate at toolcall_end", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 101)}),
      now: now,
    );

    final started = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_start",
          "contentIndex": 0,
          "id": "call-start",
          "toolName": "bash",
        },
      }),
      now: now,
    );
    final part = started.whereType<BridgeSseMessagePartUpdated>().single.part;
    expect(started.whereType<BridgeSseMessageUpdated>(), hasLength(1));
    expect(part.id, "call-start");
    expect(part.tool, "bash");
    expect(part.state.status, PluginToolStatus.pending);

    final ended = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_end",
          "contentIndex": 0,
          "toolCall": {
            "id": "call-start",
            "name": "bash",
            "arguments": {"command": "pwd"},
          },
        },
      }),
      now: now,
    );
    expect(ended, isEmpty);

    final completed = dispatcher.map(
      sessionId: sessionId,
      event: _event("tool_execution_end", {
        "toolCallId": "call-start",
        "toolName": "bash",
        "result": {
          "content": [
            {"type": "text", "text": "/project"},
          ],
        },
      }),
      now: now,
    );
    final completedState = completed.whereType<BridgeSseMessagePartUpdated>().single.part.state;
    expect(completedState.shellCommand, "pwd");
    expect(completedState.output, "/project");
  });

  test("correlates early and terminal tool visibility by content index", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 103)}),
      now: now,
    );

    final started = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_start",
          "contentIndex": 0,
          "id": "normalized-at-start",
          "toolName": "write",
        },
      }),
      now: now,
    );
    expect(started.whereType<BridgeSseMessagePartUpdated>().single.part.id, "normalized-at-start");

    final ended = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_end",
          "contentIndex": 0,
          "toolCall": {"id": "normalized-at-end", "name": "write", "arguments": <String, Object?>{}},
        },
      }),
      now: now,
    );
    expect(ended, isEmpty);
  });

  test("toolcall_start without metadata waits for toolcall_end metadata", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 102)}),
      now: now,
    );

    expect(
      dispatcher.map(
        sessionId: sessionId,
        event: _event("message_update", {
          "assistantMessageEvent": {"type": "toolcall_start", "contentIndex": 0},
        }),
        now: now,
      ),
      isEmpty,
    );

    final ended = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_end",
          "contentIndex": 0,
          "toolCall": {"id": "call-late", "name": "write", "arguments": <String, Object?>{}},
        },
      }),
      now: now,
    );
    expect(ended.whereType<BridgeSseMessagePartUpdated>().single.part.tool, "write");
  });

  test("registering a steering prompt preserves the active assistant stream and prompt order", () {
    dispatcher.registerPrompt(
      sessionId: sessionId,
      promptId: "prompt-1",
      executionText: "private first",
      userVisibleText: "first",
    );
    final firstUser = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "private first"},
          ],
          "timestamp": 90,
        },
      }),
      now: now,
    );
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 100)}),
      now: now,
    );
    final beforeSteer = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {"type": "text_delta", "contentIndex": 0, "delta": "before "},
      }),
      now: now,
    );

    dispatcher.registerPrompt(
      sessionId: sessionId,
      promptId: "prompt-2",
      executionText: "private second",
      userVisibleText: "second",
    );
    final afterSteer = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {"type": "text_delta", "contentIndex": 0, "delta": "after"},
      }),
      now: now,
    );
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": _assistant(
          content: [
            {"type": "text", "text": "before after"},
          ],
          timestamp: 100,
          stopReason: "stop",
        ),
      }),
      now: now,
    );
    final steeringUser = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "private second"},
          ],
          "timestamp": 110,
        },
      }),
      now: now,
    );

    expect(((firstUser.first as BridgeSseMessageUpdated).info as PluginMessageUser).promptId, "prompt-1");
    expect(firstUser.whereType<BridgeSseMessagePartUpdated>().single.part.text, "first");
    expect(beforeSteer.whereType<BridgeSseMessagePartDelta>().single.messageID, "pi:session:assistant:100:1");
    expect(afterSteer.whereType<BridgeSseMessagePartDelta>().single.messageID, "pi:session:assistant:100:1");
    expect(((steeringUser.first as BridgeSseMessageUpdated).info as PluginMessageUser).promptId, "prompt-2");
    expect(steeringUser.whereType<BridgeSseMessagePartUpdated>().single.part.text, "second");
  });

  test("correlates a user prompt whose text Pi extended with image resize notes", () {
    dispatcher.registerPrompt(
      sessionId: sessionId,
      promptId: "prompt-1",
      executionText: "fix the margin",
      userVisibleText: null,
    );
    final user = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": {
          "role": "user",
          "content": [
            {
              "type": "text",
              "text":
                  "fix the margin\n\n[Image converted from image/webp to image/png.]\n"
                  "[Image: original 2202x490, displayed at 2000x445. Multiply coordinates by 1.10 to map to original image.]",
            },
          ],
          "timestamp": 90,
        },
      }),
      now: now,
    );

    expect(((user.first as BridgeSseMessageUpdated).info as PluginMessageUser).promptId, "prompt-1");
    expect(user.whereType<BridgeSseMessagePartUpdated>().single.part.text, "fix the margin");
  });

  test("user message finals equal cold replay", () {
    final raw = {
      "role": "user",
      "content": [
        {"type": "text", "text": "Hello from another surface"},
      ],
      "timestamp": 99,
    };

    final live = dispatcher.map(sessionId: sessionId, event: _event("message_end", {"message": raw}), now: now);
    final replay = history
        .map(
          sessionId: sessionId,
          entries: [
            PiSessionEntryDto.message(
              id: "user",
              parentId: null,
              timestamp: DateTime.utc(2026),
              message: PiAgentMessageDto.fromJson(raw),
            ),
          ],
          leafId: "user",
          identities: PiMessageIdentityBuilder(pluginId: "pi", sessionId: sessionId),
        )
        .single;

    expect((live.first as BridgeSseMessageUpdated).info, replay.info);
    expect(live.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part), replay.parts);
  });

  test("top-level custom entries preserve hidden ordinals and visible replay parity", () {
    final hidden = {
      "type": "custom_message",
      "id": "hidden",
      "parentId": null,
      "timestamp": "2026-01-01T00:00:00.000Z",
      "content": [
        {"type": "text", "text": "hidden"},
      ],
      "display": false,
    };
    final visible = {
      "type": "custom_message",
      "id": "visible",
      "parentId": "hidden",
      "timestamp": "2026-01-01T00:00:01.000Z",
      "content": [
        {"type": "text", "text": "visible"},
      ],
      "display": true,
    };

    expect(dispatcher.map(sessionId: sessionId, event: _event("entry_appended", {"entry": hidden}), now: now), isEmpty);
    final live = dispatcher.map(sessionId: sessionId, event: _event("entry_appended", {"entry": visible}), now: now);
    final replay = history
        .map(
          sessionId: sessionId,
          entries: [
            PiSessionEntryDto.fromJson(hidden),
            PiSessionEntryDto.fromJson(visible),
          ],
          leafId: "visible",
          identities: PiMessageIdentityBuilder(pluginId: "pi", sessionId: sessionId),
        )
        .single;

    expect((live.first as BridgeSseMessageUpdated).info, replay.info);
    expect(live.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part), replay.parts);
  });

  test("authoritative final removes streamed parts before restoring final order", () {
    final start = _assistant(content: const [], timestamp: 101);
    dispatcher.map(sessionId: sessionId, event: _event("message_start", {"message": start}), now: now);
    for (final update in [
      {"type": "text_end", "contentIndex": 1, "content": "second"},
      {"type": "thinking_end", "contentIndex": 0, "content": "first"},
    ]) {
      dispatcher.map(
        sessionId: sessionId,
        event: _event("message_update", {"assistantMessageEvent": update}),
        now: now,
      );
    }

    final events = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": _assistant(
          content: [
            {"type": "thinking", "thinking": "first"},
            {"type": "text", "text": "second"},
          ],
          timestamp: 101,
        ),
      }),
      now: now,
    );

    expect(
      events.whereType<BridgeSseMessagePartRemoved>().map((event) => event.partID),
      ["pi:session:assistant:101:1-block-2", "pi:session:assistant:101:1-block-1"],
    );
    expect(
      events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.id),
      ["pi:session:assistant:101:1-block-1", "pi:session:assistant:101:1-block-2"],
    );
  });

  test("empty successful final removes its provisional message", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 102)}),
      now: now,
    );
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {"type": "text_end", "contentIndex": 0, "content": "discard"},
      }),
      now: now,
    );

    final events = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {"message": _assistant(content: const [], timestamp: 102)}),
      now: now,
    );

    expect(events.whereType<BridgeSseMessageUpdated>(), isEmpty);
    expect(events.whereType<BridgeSseMessageRemoved>().single.messageID, "pi:session:assistant:102:1");
  });

  test("malformed assistant final removes its provisional message", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 103)}),
      now: now,
    );
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_end",
          "contentIndex": 0,
          "toolCall": {"id": "orphan", "name": "read", "arguments": <String, Object?>{}},
        },
      }),
      now: now,
    );

    final events = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": {"role": "assistant", "content": 123, "timestamp": 103},
      }),
      now: now,
    );

    expect(events.whereType<BridgeSseMessageRemoved>().single.messageID, "pi:session:assistant:103:1");
    expect(
      dispatcher.map(
        sessionId: sessionId,
        event: _event("tool_execution_start", {"toolCallId": "orphan", "toolName": "read"}),
        now: now,
      ),
      isEmpty,
    );
  });

  test("tool updates replace cumulative output and duplicate terminal is ignored", () {
    final message = _assistant(
      content: [
        {"type": "toolCall", "id": "call-1", "name": "edit", "arguments": <String, Object?>{}},
      ],
      timestamp: 1,
      stopReason: "toolUse",
    );
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: [], timestamp: 1)}),
      now: now,
    );
    dispatcher.map(sessionId: sessionId, event: _event("message_end", {"message": message}), now: now);

    final first = dispatcher.map(
      sessionId: sessionId,
      event: _event("tool_execution_update", {
        "toolCallId": "call-1",
        "toolName": "edit",
        "partialResult": {
          "content": [
            {"type": "text", "text": "a"},
          ],
        },
      }),
      now: now,
    );
    final second = dispatcher.map(
      sessionId: sessionId,
      event: _event("tool_execution_update", {
        "toolCallId": "call-1",
        "toolName": "edit",
        "partialResult": {
          "content": [
            {"type": "text", "text": "abc"},
          ],
        },
      }),
      now: now,
    );
    final completed = dispatcher.map(
      sessionId: sessionId,
      event: _event("tool_execution_end", {
        "toolCallId": "call-1",
        "toolName": "edit",
        "result": {
          "content": [
            {"type": "text", "text": "done"},
          ],
        },
      }),
      now: now,
    );
    final duplicate = dispatcher.map(
      sessionId: sessionId,
      event: _event("tool_execution_end", {
        "toolCallId": "call-1",
        "toolName": "edit",
        "result": {
          "content": [
            {"type": "text", "text": "other"},
          ],
        },
      }),
      now: now,
    );

    expect((first.single as BridgeSseMessagePartUpdated).part.state.output, "a");
    expect((second.single as BridgeSseMessagePartUpdated).part.state.output, "abc");
    expect(completed.whereType<BridgeSseMessagePartUpdated>().single.part.state.output, "done");
    expect(completed.whereType<BridgeSseSessionDiff>(), hasLength(1));
    expect(duplicate, isEmpty);
  });

  test("shell tool results retain the tracked command", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": _assistant(
          content: [
            {
              "type": "toolCall",
              "id": "call-1",
              "name": "bash",
              "arguments": {"command": "git status --short"},
            },
          ],
          timestamp: 1,
          stopReason: "toolUse",
        ),
      }),
      now: now,
    );

    final completed = dispatcher.map(
      sessionId: sessionId,
      event: _event("tool_execution_end", {
        "toolCallId": "call-1",
        "toolName": "bash",
        "result": {
          "content": [
            {"type": "text", "text": " M file.dart"},
          ],
        },
      }),
      now: now,
    );

    final state = completed.whereType<BridgeSseMessagePartUpdated>().single.part.state;
    expect(state.shellCommand, "git status --short");
    expect(state.output, " M file.dart");
  });

  test("streamed read carries its path as the title once arguments arrive", () {
    const path = ".agents/skills/plan-worker/SKILL.md";
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 101)}),
      now: now,
    );
    final started = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {"type": "toolcall_start", "contentIndex": 0, "id": "call-1", "toolName": "read"},
      }),
      now: now,
    );
    expect(started.whereType<BridgeSseMessagePartUpdated>().single.part.state.title, isNull);

    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_end",
          "contentIndex": 0,
          "toolCall": {
            "id": "call-1",
            "name": "read",
            "arguments": {"path": path},
          },
        },
      }),
      now: now,
    );
    final running = dispatcher.map(
      sessionId: sessionId,
      event: _event("tool_execution_start", {"toolCallId": "call-1", "toolName": "read"}),
      now: now,
    );
    final runningState = running.whereType<BridgeSseMessagePartUpdated>().single.part.state;
    expect(runningState.status, PluginToolStatus.running);
    expect(runningState.title, path);
    expect(runningState.shellCommand, isNull);
  });

  test("a streamed call to a Sesori MCP tool is marked", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 101)}),
      now: now,
    );
    final started = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_start",
          "contentIndex": 0,
          "id": "call-1",
          "toolName": "mcp__sesori_bridge__message_agent",
        },
      }),
      now: now,
    );

    expect(started.whereType<BridgeSseMessagePartUpdated>().single.part.sesoriTool, "message_agent");
  });

  test("malformed tool results are omitted without ending the turn", () {
    final message = _assistant(
      content: [
        {"type": "toolCall", "id": "call-1", "name": "read"},
      ],
      timestamp: 1,
      stopReason: "toolUse",
    );
    dispatcher.map(sessionId: sessionId, event: _event("message_end", {"message": message}), now: now);

    expect(
      dispatcher.map(
        sessionId: sessionId,
        event: _event("tool_execution_update", {
          "toolCallId": "call-1",
          "toolName": "read",
          "partialResult": {"content": 7},
        }),
        now: now,
      ),
      isEmpty,
    );
    expect(
      dispatcher
          .map(
            sessionId: sessionId,
            event: _event("agent_settled"),
            now: now,
          )
          .whereType<BridgeSseSessionIdle>(),
      hasLength(1),
    );
  });

  test("provider error and abort finals preserve replay parity", () {
    for (final reason in ["error", "aborted"]) {
      final message = _assistant(
        content: const [],
        timestamp: reason == "error" ? 1 : 2,
        stopReason: reason,
        errorMessage: reason == "error" ? "private provider detail" : null,
      );
      final live = dispatcher.map(
        sessionId: sessionId,
        event: _event("message_end", {"message": message}),
        now: now,
      );
      final replay = history
          .map(
            sessionId: sessionId,
            entries: [
              PiSessionEntryDto.message(
                id: reason,
                parentId: null,
                timestamp: DateTime.utc(2026),
                message: PiAgentMessageDto.fromJson(message),
              ),
            ],
            leafId: reason,
            identities: PiMessageIdentityBuilder(pluginId: "pi", sessionId: sessionId),
          )
          .single;

      expect((live.single as BridgeSseMessageUpdated).info, replay.info);
      expect(
        ((live.single as BridgeSseMessageUpdated).info as PluginMessageError).kind,
        reason == "error" ? PluginErrorKind.failure : PluginErrorKind.stopped,
      );
      if (reason == "error") {
        expect(
          ((live.single as BridgeSseMessageUpdated).info as PluginMessageError).errorMessage,
          "private provider detail",
        );
      }
    }
  });

  test("late tool args are repaired and unfinished failed tools terminalize", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: [], timestamp: 3)}),
      now: now,
    );
    final pending = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_end",
          "contentIndex": 0,
          "toolCall": {
            "id": "call-late",
            "name": "write",
            "arguments": {"path": "late.dart"},
          },
        },
      }),
      now: now,
    );
    final failed = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": _assistant(
          content: [
            {
              "type": "toolCall",
              "id": "call-late",
              "name": "write",
              "arguments": {"path": "late.dart"},
            },
          ],
          timestamp: 3,
          stopReason: "error",
          errorMessage: "provider failed",
        ),
      }),
      now: now,
    );

    expect(pending.whereType<BridgeSseMessagePartUpdated>().single.part.state.status, PluginToolStatus.pending);
    expect(failed.whereType<BridgeSseMessagePartUpdated>().single.part.state.status, PluginToolStatus.error);
    expect(failed.whereType<BridgeSseMessagePartUpdated>().single.part.state.error, "Pi tool call did not complete.");
    expect(failed.whereType<BridgeSseSessionDiff>(), hasLength(1));
  });

  test("tool-call discriminator is enforced below the dispatcher", () {
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": _assistant(content: const [], timestamp: 4)}),
      now: now,
    );
    final events = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {
          "type": "toolcall_end",
          "contentIndex": 0,
          "toolCall": {"type": "text", "id": "call", "name": "read"},
        },
      }),
      now: now,
    );

    expect(events.whereType<BridgeSseMessagePartUpdated>().single.part.tool, "read");
  });

  test("direct bash final maps to the replay-equivalent tool card", () {
    final events = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": {
          "role": "bashExecution",
          "command": "pwd",
          "output": "/project\n",
          "exitCode": 0,
          "cancelled": false,
          "truncated": false,
          "timestamp": 5,
        },
      }),
      now: now,
    );

    expect(events.whereType<BridgeSseMessageUpdated>().single.info.id, contains(":bashExecution:5:1"));
    final part = events.whereType<BridgeSseMessagePartUpdated>().single.part;
    expect(part.tool, "bash");
    expect(part.state.title, "pwd");
    expect(part.state.output, "/project\n");
  });

  test("visible custom final maps to the replay-equivalent text message", () {
    expect(
      dispatcher.map(
        sessionId: sessionId,
        event: _event("message_end", {
          "message": {
            "role": "custom",
            "content": [
              {"type": "text", "text": "hidden"},
            ],
            "display": false,
            "timestamp": 6,
          },
        }),
        now: now,
      ),
      isEmpty,
    );
    final events = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {
        "message": {
          "role": "custom",
          "content": [
            {"type": "text", "text": "Extension result"},
          ],
          "display": true,
          "timestamp": 6,
        },
      }),
      now: now,
    );

    expect(events.whereType<BridgeSseMessageUpdated>().single.info.id, "pi:session:custom:6:2");
    expect(events.whereType<BridgeSseMessagePartUpdated>().single.part.text, "Extension result");
  });

  test("retry and compaction map lifecycle while only agent_settled emits idle", () {
    final retry = dispatcher.map(
      sessionId: sessionId,
      event: _event("auto_retry_start", {
        "attempt": 2,
        "delayMs": 500,
        "errorMessage": "provider overloaded",
      }),
      now: DateTime.fromMillisecondsSinceEpoch(1000),
    );
    final autoRetryResumed = dispatcher.map(
      sessionId: sessionId,
      event: _event("auto_retry_end", {"success": true, "attempt": 2}),
      now: now,
    );
    final summarizationResumed = dispatcher.map(
      sessionId: sessionId,
      event: _event("summarization_retry_attempt_start", {"source": "branchSummary"}),
      now: now,
    );
    final agentEnd = dispatcher.map(
      sessionId: sessionId,
      event: _event("agent_end", {"willRetry": false}),
      now: now,
    );
    final compacting = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_start", {"reason": "threshold"}),
      now: DateTime.fromMillisecondsSinceEpoch(5000),
    );
    final compacted = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_end", {
        "reason": "threshold",
        "aborted": false,
        "willRetry": false,
        "result": {"summary": "Continue the auth work.", "firstKeptEntryId": "e1", "tokensBefore": 100},
      }),
      now: DateTime.fromMillisecondsSinceEpoch(9000),
    );
    final settled = dispatcher.map(sessionId: sessionId, event: _event("agent_settled"), now: now);

    expect(
      (retry.single as BridgeSseSessionStatus).status,
      const PluginSessionStatus.retry(attempt: 2, message: "provider overloaded", next: 1500),
    );
    expect(agentEnd, isEmpty);
    expect((autoRetryResumed.single as BridgeSseSessionStatus).status, const PluginSessionStatus.busy());
    expect((summarizationResumed.single as BridgeSseSessionStatus).status, const PluginSessionStatus.busy());
    expect(compacting.whereType<BridgeSseSessionStatus>().single.status, const PluginSessionStatus.busy());
    final runningMessage = compacting.whereType<BridgeSseMessageUpdated>().single;
    expect(runningMessage.info.id, "pi:session:compaction:compaction:1");
    expect(runningMessage.info.time, const PluginMessageTime(created: 5000, completed: null));
    final runningPart = compacting.whereType<BridgeSseMessagePartUpdated>().single.part;
    expect(runningPart, _compactionPart(const PluginCompactionState.running(summary: null)));
    expect(compacted.whereType<BridgeSseSessionCompacted>(), hasLength(1));
    final completedMessage = compacted.whereType<BridgeSseMessageUpdated>().single.info;
    expect(completedMessage.id, runningMessage.info.id);
    expect(completedMessage.time, runningMessage.info.time);
    final completedPart = compacted.whereType<BridgeSseMessagePartUpdated>().single.part;
    expect(completedPart.id, runningPart.id);
    expect(
      completedPart,
      _compactionPart(
        const PluginCompactionState.completed(
          summary: "Continue the auth work.",
          freedTokens: null,
          trigger: PluginCompactionTrigger.auto,
        ),
      ),
    );
    expect(settled.whereType<BridgeSseSessionIdle>(), hasLength(1));
  });

  test("recovering compaction failures keep the running row and its stamp while Pi retries", () {
    final compacting = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_start", {"reason": "overflow"}),
      now: DateTime.fromMillisecondsSinceEpoch(5000),
    );
    final events = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_end", {
        "reason": "overflow",
        "errorMessage": "provider detail",
        "aborted": false,
        "willRetry": true,
      }),
      now: now,
    );
    final retried = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_start", {"reason": "overflow"}),
      now: DateTime.fromMillisecondsSinceEpoch(8000),
    );

    expect(events, isEmpty);
    expect(
      retried.whereType<BridgeSseMessageUpdated>().single.info,
      compacting.whereType<BridgeSseMessageUpdated>().single.info,
    );
    expect(dispatcher.activeCompactionMessage(sessionId: sessionId)?.info.time?.created, 5000);
  });

  test("successful overflow compaction completes before Pi retries the agent", () {
    final compacting = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_start", {"reason": "overflow"}),
      now: now,
    );
    final compacted = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_end", {
        "reason": "overflow",
        "aborted": false,
        "willRetry": true,
      }),
      now: now,
    );

    expect(compacted.whereType<BridgeSseSessionCompacted>(), hasLength(1));
    expect(
      compacted.whereType<BridgeSseMessageUpdated>().single.info.id,
      compacting.whereType<BridgeSseMessageUpdated>().single.info.id,
    );
    expect(
      compacted.whereType<BridgeSseMessagePartUpdated>().single.part,
      _compactionPart(
        const PluginCompactionState.completed(summary: null, freedTokens: null, trigger: PluginCompactionTrigger.auto),
      ),
    );
  });

  test("a manual compaction settles with the manual trigger", () {
    dispatcher.map(sessionId: sessionId, event: _event("compaction_start", {"reason": "manual"}), now: now);
    final compacted = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_end", {"reason": "manual", "aborted": false, "willRetry": false}),
      now: now,
    );

    expect(
      compacted.whereType<BridgeSseMessagePartUpdated>().single.part,
      _compactionPart(
        const PluginCompactionState.completed(
          summary: null,
          freedTokens: null,
          trigger: PluginCompactionTrigger.manual,
        ),
      ),
    );
  });

  for (final (name, end, note) in [
    (
      "a terminal failure",
      {"reason": "threshold", "errorMessage": "provider detail", "aborted": false, "willRetry": false},
      const PluginCompactionState.failed(reason: null),
    ),
    (
      "a compaction right after another",
      {
        "reason": "manual",
        "errorMessage": "Compaction failed: Already compacted",
        "aborted": false,
        "willRetry": false,
      },
      const PluginCompactionState.failed(reason: PluginCompactionFailureReason.alreadyCompacted),
    ),
    (
      "an abort",
      {"reason": "manual", "aborted": true, "willRetry": false},
      const PluginCompactionState.failed(reason: PluginCompactionFailureReason.cancelled),
    ),
  ]) {
    test("$name moves the row off the reserved id as a failure note, with no session error", () {
      final compacting = dispatcher.map(
        sessionId: sessionId,
        event: _event("compaction_start", {"reason": end["reason"]}),
        now: DateTime.fromMillisecondsSinceEpoch(5000),
      );
      final running = compacting.whereType<BridgeSseMessageUpdated>().single.info;

      final failed = dispatcher.map(sessionId: sessionId, event: _event("compaction_end", end), now: now);
      final restarted = dispatcher.map(
        sessionId: sessionId,
        event: _event("compaction_start", {"reason": "threshold"}),
        now: now,
      );

      expect(failed.whereType<BridgeSseSessionError>(), isEmpty);
      expect(failed.first, isA<BridgeSseMessageRemoved>().having((event) => event.messageID, "messageID", running.id));
      final noteMessage = failed.whereType<BridgeSseMessageUpdated>().single.info;
      expect(noteMessage.id, "${running.id}-failed-5000");
      expect(noteMessage.time, running.time);
      expect(failed.whereType<BridgeSseMessagePartUpdated>().single.part, _compactionPart(note));
      expect(restarted.whereType<BridgeSseMessageUpdated>().single.info.id, running.id);
    });
  }

  test("a failure with no recorded start reports the session error", () {
    final failed = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_end", {"errorMessage": "provider detail", "aborted": false, "willRetry": false}),
      now: now,
    );

    expect(failed, [isA<BridgeSseSessionError>()]);
  });

  test("clearing a live compaction moves the running row off the reserved id for the idle sweep", () {
    final compacting = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_start", {"reason": "threshold"}),
      now: DateTime.fromMillisecondsSinceEpoch(5000),
    );
    final running = compacting.whereType<BridgeSseMessageUpdated>().single.info;

    final cleared = dispatcher.clearCompaction(sessionId: sessionId);

    expect(cleared.first, isA<BridgeSseMessageRemoved>().having((event) => event.messageID, "messageID", running.id));
    final moved = cleared.whereType<BridgeSseMessageUpdated>().single.info;
    expect(moved.id, "${running.id}-failed-5000");
    expect(moved.time, running.time);
    expect(
      cleared.whereType<BridgeSseMessagePartUpdated>().single.part,
      _compactionPart(const PluginCompactionState.running(summary: null)),
    );
    expect(dispatcher.activeCompactionMessage(sessionId: sessionId), isNull);
    expect(dispatcher.clearCompaction(sessionId: sessionId), isEmpty);
  });

  test("running compaction identity survives history hydration before completion", () {
    final compacting = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_start", {"reason": "threshold"}),
      now: now,
    );
    final messageId = compacting.whereType<BridgeSseMessageUpdated>().single.info.id;
    identities.hydrate<void>(sessionId: sessionId, map: (_) {});

    final compacted = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_end", {"aborted": false, "willRetry": false}),
      now: now,
    );
    final next = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_start", {"reason": "threshold"}),
      now: now,
    );

    expect(compacted.whereType<BridgeSseMessageUpdated>().single.info.id, messageId);
    expect(next.whereType<BridgeSseMessageUpdated>().single.info.id, "pi:session:compaction:compaction:2");
  });

  test("interleaved sessions and unknown variants keep state isolated", () {
    dispatcher.map(
      sessionId: "one",
      event: _event("message_start", {"message": _assistant(content: [], timestamp: 1)}),
      now: now,
    );
    dispatcher.map(
      sessionId: "two",
      event: _event("message_start", {"message": _assistant(content: [], timestamp: 2)}),
      now: now,
    );
    final one = dispatcher.map(
      sessionId: "one",
      event: _event("message_update", {
        "assistantMessageEvent": {"type": "text_delta", "contentIndex": 0, "delta": "one"},
      }),
      now: now,
    );
    final two = dispatcher.map(
      sessionId: "two",
      event: _event("message_update", {
        "assistantMessageEvent": {"type": "text_delta", "contentIndex": 0, "delta": "two"},
      }),
      now: now,
    );

    expect(one.whereType<BridgeSseMessagePartDelta>().single.messageID, "pi:one:assistant:1:1");
    expect(two.whereType<BridgeSseMessagePartDelta>().single.messageID, "pi:two:assistant:2:1");
    expect(dispatcher.map(sessionId: sessionId, event: _event("future_event"), now: now), isEmpty);
  });

  test("history hydration advances live identities and reconciles provisional parts", () {
    final hydrated = _assistant(
      content: [
        {"type": "text", "text": "final"},
      ],
      timestamp: 10,
    );
    identities.hydrate(
      sessionId: sessionId,
      map: (identityBuilder) => history.map(
        sessionId: sessionId,
        entries: [
          PiSessionEntryDto.message(
            id: "prior",
            parentId: null,
            timestamp: DateTime.utc(2026),
            message: PiAgentMessageDto.fromJson(hydrated),
          ),
          PiSessionEntryDto.compaction(
            id: "compact",
            parentId: "prior",
            timestamp: DateTime.utc(2026),
            summary: null,
          ),
        ],
        leafId: "compact",
        identities: identityBuilder,
      ),
    );
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_start", {"message": hydrated}),
      now: now,
    );
    dispatcher.map(
      sessionId: sessionId,
      event: _event("message_update", {
        "assistantMessageEvent": {"type": "thinking_delta", "contentIndex": 0, "delta": "discard"},
      }),
      now: now,
    );
    final finalized = dispatcher.map(
      sessionId: sessionId,
      event: _event("message_end", {"message": hydrated}),
      now: now,
    );
    final compacted = dispatcher.map(
      sessionId: sessionId,
      event: _event("compaction_end", {"aborted": false, "willRetry": false}),
      now: now,
    );

    expect(finalized.whereType<BridgeSseMessageUpdated>().single.info.id, "pi:session:assistant:10:2");
    expect(finalized.whereType<BridgeSseMessagePartRemoved>().single.partID, "pi:session:assistant:10:2-block-1");
    expect(
      compacted.whereType<BridgeSseMessageUpdated>().single.info.id,
      "pi:session:compaction:compaction:2",
    );
  });

  test("failed identity hydration preserves the live ordinal cursor", () {
    final builder = identities.forSession(sessionId: sessionId);
    expect(builder.next(role: PiMessageIdentityRole.assistant, timestamp: 7), "pi:session:assistant:7:1");

    expect(
      () => identities.hydrate<void>(
        sessionId: sessionId,
        map: (candidate) {
          candidate.next(role: PiMessageIdentityRole.assistant, timestamp: 7);
          throw StateError("mapping failed");
        },
      ),
      throwsStateError,
    );
    expect(builder.next(role: PiMessageIdentityRole.assistant, timestamp: 7), "pi:session:assistant:7:2");
  });

  test("identity hydration merges allocations made after the read begins", () {
    final builder = identities.forSession(sessionId: sessionId);
    expect(builder.next(role: PiMessageIdentityRole.assistant, timestamp: 8), "pi:session:assistant:8:1");
    identities.hydrate<void>(
      sessionId: sessionId,
      map: (candidate) {
        expect(builder.next(role: PiMessageIdentityRole.assistant, timestamp: 8), "pi:session:assistant:8:2");
        expect(candidate.next(role: PiMessageIdentityRole.assistant, timestamp: 8), "pi:session:assistant:8:1");
      },
    );

    expect(builder.next(role: PiMessageIdentityRole.assistant, timestamp: 8), "pi:session:assistant:8:3");
  });

  test("identity hydration drops ordinals from an abandoned active branch", () {
    final builder = identities.forSession(sessionId: sessionId);
    identities.hydrate<void>(
      sessionId: sessionId,
      map: (candidate) {
        candidate
          ..nextCompaction()
          ..nextCompaction();
      },
    );
    expect(builder.nextCompaction(), "pi:session:compaction:compaction:3");

    identities.hydrate<void>(
      sessionId: sessionId,
      map: (candidate) {
        candidate.nextCompaction();
      },
    );

    expect(builder.nextCompaction(), "pi:session:compaction:compaction:2");
  });

  test("older overlapping hydration cannot inflate or replace a newer result", () {
    final builder = identities.forSession(sessionId: sessionId);
    final older = identities.beginHydration(sessionId: sessionId);
    final newer = identities.beginHydration(sessionId: sessionId);
    newer.complete<void>(map: (candidate) => candidate.nextCompaction());
    older.complete<void>(
      map: (candidate) {
        candidate
          ..nextCompaction()
          ..nextCompaction();
      },
    );

    expect(builder.nextCompaction(), "pi:session:compaction:compaction:2");
  });

  test("hydration does not recount a live allocation already in replay", () {
    final builder = identities.forSession(sessionId: sessionId);
    builder.nextCompaction();
    final hydration = identities.beginHydration(sessionId: sessionId);
    builder.nextCompaction();
    hydration.complete<void>(
      map: (candidate) {
        candidate
          ..nextCompaction()
          ..nextCompaction();
      },
    );

    expect(builder.nextCompaction(), "pi:session:compaction:compaction:3");
  });
}

PiEvent _event(String type, [Map<String, Object?> fields = const {}]) => PiEvent.parse(
  type: type,
  json: {"type": type, ...fields},
);

Matcher _compactionPart(PluginCompactionState state) =>
    isA<PluginMessagePartCompaction>().having((part) => part.compactionState, "compactionState", state);

Map<String, dynamic> _assistant({
  required List<Map<String, Object?>> content,
  required int timestamp,
  String stopReason = "pending",
  String? errorMessage,
}) => {
  "role": "assistant",
  "content": content,
  "provider": "provider",
  "model": "model",
  "stopReason": stopReason,
  "errorMessage": errorMessage,
  "timestamp": timestamp,
};
