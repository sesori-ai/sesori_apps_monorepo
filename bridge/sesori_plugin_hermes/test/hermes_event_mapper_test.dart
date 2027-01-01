import "package:acp_plugin/acp_plugin.dart";
import "package:hermes_plugin/src/hermes_event_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "fixtures/hermes_failure_copy_fixtures.dart";

void main() {
  group("HermesEventMapper", () {
    late HermesEventMapper mapper;

    setUp(() {
      final childSessions = AcpChildSessionTracker();
      mapper = HermesEventMapper(
        launchDirectory: "/repo",
        pluginId: "hermes",
        configurationTracker: AcpSessionConfigurationTracker()
          ..setProcessDefaults(modelId: "custom:model", providerId: "custom"),
        childSessions: childSessions,
        clock: const ServerClock(),
      );
      mapper.beginTurn(sessionId: "s1", messageId: null);
    });

    // Hermes sends the final response as one `agent_message_chunk` carrying a
    // fresh UUID message id (acp_adapter/server.py::_finish_turn); for a failed
    // turn it then fails `session/prompt` with `admitted_turn_failed`.
    AcpNotification finalResponse({required String text}) => AcpNotification(
      method: "session/update",
      params: {
        "sessionId": "s1",
        "update": {
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": text},
          "messageId": "0b7d4c2e-6a1f-4f3b-9d0e-2f5c8a1b7e44",
        },
      },
    );

    test("a provider failure becomes one error notice, not assistant text", () {
      final events = mapper.map(finalResponse(text: providerTimeoutNotice));

      final message = events.whereType<BridgeSseMessageUpdated>().single.info;
      expect(
        message,
        isA<PluginMessageError>()
            .having((error) => error.errorName, "errorName", "hermes_failed_turn")
            .having((error) => error.errorMessage, "errorMessage", _providerTimeoutPlain),
      );
      expect(events.whereType<BridgeSseMessagePartUpdated>(), isEmpty);
      expect(events.whereType<BridgeSseMessagePartDelta>(), isEmpty);
    });

    test("every family of Hermes failure copy is a notice", () {
      for (final MapEntry(key: family, value: notice) in failureNotices.entries) {
        expect(mapper.classifyHaltNotice(text: notice)?.errorName, "hermes_failed_turn", reason: family);
      }
    });

    // An error notice shows as plain text, so the Markdown code spans Hermes
    // writes in its copy would read as literal backticks.
    test("every family of Hermes failure copy shows its code spans without backticks", () {
      for (final MapEntry(key: family, value: notice) in failureNotices.entries) {
        mapper.beginTurn(sessionId: "s1", messageId: null);
        final events = mapper.map(finalResponse(text: notice));

        expect(
          events.whereType<BridgeSseMessageUpdated>().single.info,
          isA<PluginMessageError>().having(
            (error) => error.errorMessage,
            "errorMessage",
            allOf(isNot(contains("`")), notice.replaceAll("`", "")),
          ),
          reason: family,
        );
      }
    });

    // The bridge keeps one notice per failed turn and adds a replayed wording
    // only when its error name differs: the generic saved row is a stand-in
    // for the live reason, the rows warning that actions may already have run
    // add a warning of their own.
    test("Hermes's generic saved row and its content-refused row are the same kind of notice as the live reason", () {
      for (final row in [failedTurnBoundary, contentRefusedRow]) {
        expect(mapper.classifyHaltNotice(text: row)?.errorName, "hermes_failed_turn", reason: row);
      }
    });

    // With part of the reply already streamed, Hermes sends no explanation and
    // only fails the prompt.
    test("a failed prompt with no explanation shows Hermes's saved-row wording as the same kind of notice", () {
      expect(
        mapper.mapPromptError(sessionId: "s1", message: "admitted_turn_failed").info,
        isA<PluginMessageError>()
            .having((error) => error.errorName, "errorName", "hermes_failed_turn")
            .having((error) => error.errorMessage, "errorMessage", failedTurnBoundary),
      );
    });

    test("any other prompt failure keeps the shared notice", () {
      expect(
        mapper.mapPromptError(sessionId: "s1", message: "Connection closed").info,
        isA<PluginMessageError>()
            .having((error) => error.errorName, "errorName", "ACP prompt failed")
            .having((error) => error.errorMessage, "errorMessage", "Connection closed"),
      );
    });

    // Hermes replays each row stripped; only a reply's start loses whitespace.
    test("a reply keeps its paragraph breaks but not the whitespace it starts with", () {
      AcpNotification chunk({required String messageId, required String text}) => AcpNotification(
        method: "session/update",
        params: {
          "sessionId": "s1",
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": text},
            "messageId": messageId,
          },
        },
      );
      final events = [
        for (final (messageId, text) in [
          ("m1", "\n"),
          ("m1", "\n\nFirst."),
          ("m1", "\n\nSecond."),
          ("m2", "\n\nNext."),
        ])
          ...mapper.map(chunk(messageId: messageId, text: text)),
      ];

      expect(
        [for (final delta in events.whereType<BridgeSseMessagePartDelta>()) (delta.messageID, delta.delta)],
        [("s1-mm1-assistant", "First."), ("s1-mm1-assistant", "\n\nSecond."), ("s1-mm2-assistant", "Next.")],
      );
    });

    test("Hermes's partial-turn and interrupted-automation rows are notices of their own kind", () {
      for (final row in [partialFailedTurnBoundary, automationInterruptedBoundary]) {
        expect(mapper.classifyHaltNotice(text: row)?.errorName, "hermes_partial_turn", reason: row);
      }
    });

    // Hermes 0.23.1 closes a live reason with its generic saved row, which
    // the history store drops on reload as the same kind of notice.
    test("a live notice drops the generic saved row Hermes appends after the reason", () {
      final events = mapper.map(finalResponse(text: "$providerTimeoutNotice\n\n$failedTurnBoundary"));

      expect(
        events.whereType<BridgeSseMessageUpdated>().single.info,
        isA<PluginMessageError>().having((error) => error.errorMessage, "errorMessage", _providerTimeoutPlain),
      );
    });

    test("a live notice keeps the generic saved row when it is the only text", () {
      final events = mapper.map(finalResponse(text: failedTurnBoundary));

      expect(
        events.whereType<BridgeSseMessageUpdated>().single.info,
        isA<PluginMessageError>().having((error) => error.errorMessage, "errorMessage", failedTurnBoundary),
      );
    });

    test("a live notice keeps an appended partial-turn warning", () {
      final events = mapper.map(finalResponse(text: "$providerTimeoutNotice\n\n$partialFailedTurnBoundary"));

      expect(
        events.whereType<BridgeSseMessageUpdated>().single.info,
        isA<PluginMessageError>().having(
          (error) => error.errorMessage,
          "errorMessage",
          "$_providerTimeoutPlain\n\n$partialFailedTurnBoundary",
        ),
      );
    });

    test("a reply that only ends with Hermes's launch-credentials details line stays a reply", () {
      for (final reply in const {
        "plain text first": "Your key was rejected earlier.\n\nDetails: launch_credentials_unavailable (OPENROUTER_API_KEY: unavailable)",
        "a paragraph between":
            "⚠️ Hermes said this before (OPENROUTER_API_KEY: unavailable).\n\nThen I retried.\n\n"
            "Details: launch_credentials_unavailable (OPENROUTER_API_KEY: unavailable)",
        "another key named":
            "⚠️ Hermes refused the key (ANTHROPIC_API_KEY: unavailable).\n\n"
            "Details: launch_credentials_unavailable (OPENROUTER_API_KEY: unavailable)",
      }.values) {
        expect(mapper.classifyHaltNotice(text: reply), isNull, reason: reply);
      }
    });

    // Every assistant text starting with "⚠️ " reaches this check, so a long
    // first line full of parentheses must not take seconds to classify.
    test("a long warning reply with many parentheses is classified in one scan", () {
      final reply = "⚠️ ${List.filled(2000, "word (note) more").join(" ")}\n\nA second paragraph.";
      final stopwatch = Stopwatch()..start();

      expect(mapper.classifyHaltNotice(text: reply), isNull);
      expect(stopwatch.elapsed, lessThan(const Duration(milliseconds: 200)));
    });

    test("a no-reply explanation for an exit that does not fail the turn stays a reply", () {
      for (final text in advisoryNoReplyTexts.values) {
        expect(mapper.classifyHaltNotice(text: text), isNull, reason: text);
      }
    });

    test("Hermes's live-only queue acknowledgement is dropped", () {
      const acknowledgement = AcpNotification(
        method: "session/update",
        params: {
          "sessionId": "s1",
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "Queued for the next turn. (1 queued)"},
          },
        },
      );

      expect(mapper.map(acknowledgement), isEmpty);
      expect(mapper.map(finalResponse(text: "Queued for the next turn. (1 queued)")), isNotEmpty);
      expect(
        mapper.map(finalResponse(text: "Queued for the next turn. (1 queued) Then I will run it.")),
        isNotEmpty,
      );
    });

    test("a real reply stays assistant text", () {
      final events = mapper.map(finalResponse(text: "The build passes now."));

      expect(events.whereType<BridgeSseMessageUpdated>().single.info, isA<PluginMessageAssistant>());
      expect(events.whereType<BridgeSseMessagePartDelta>().single.delta, "The build passes now.");
    });

    test("a reply that quotes a notice stays assistant text", () {
      for (final notice in [
        ...failureNotices.values,
        failedTurnBoundary,
        partialFailedTurnBoundary,
        automationInterruptedBoundary,
        contentRefusedRow,
      ]) {
        final quoted = "Hermes printed this earlier:\n\n$notice\n\nI switched to a backup provider.";
        expect(mapper.classifyHaltNotice(text: quoted), isNull, reason: notice);
      }
      expect(
        mapper
            .map(finalResponse(text: "Hermes printed this earlier:\n\n$providerTimeoutNotice"))
            .whereType<BridgeSseMessageUpdated>()
            .single
            .info,
        isA<PluginMessageAssistant>(),
      );
    });

    test("a reply that keeps a lead but drops Hermes's tail stays assistant text", () {
      expect(
        mapper.classifyHaltNotice(text: "custom didn't respond in time on any of 3 attempts — try again later."),
        isNull,
      );
    });

    test("a reasoning-only stop stays a reply, because it carries the model's own thoughts", () {
      expect(
        mapper.classifyHaltNotice(
          text:
              "⚠️ gpt-5 spent all of its output budget thinking and never wrote an answer. Lower its reasoning "
              "effort with `/reasoning low`, or switch to a different model with /model. Its last thoughts, "
              "which may contain the answer:\n\nThe fix is to pin the version.",
        ),
        isNull,
      );
    });

    group("/compress reply", () {
      AcpNotification commandReply({required String text}) => AcpNotification(
        method: "session/update",
        params: {
          "sessionId": "s1",
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": text},
          },
        },
      );
      PluginCompactionState? stateOf({required List<BridgeSseEvent> events}) =>
          switch (events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).singleOrNull) {
            PluginMessagePartCompaction(:final compactionState) => compactionState,
            _ => null,
          };

      test("a compressed session shows a completed manual compaction row", () {
        // Recorded from Hermes v0.21.5, whose estimate rose after compressing.
        final events = mapper.map(
          commandReply(text: "Context compressed: 6 -> 4 messages\n~14,116 -> ~18,896 tokens"),
        );

        expect(
          events.whereType<BridgeSseMessageUpdated>().single.info,
          isA<PluginMessageAssistant>().having((info) => info.time?.created, "created", isNotNull),
        );
        expect(
          stateOf(events: events),
          const PluginCompactionState.completed(summary: null, freedTokens: null, trigger: .manual),
        );
        expect(
          stateOf(
            events: mapper.map(commandReply(text: "Context compressed: 9 -> 4 messages\n~20,000 -> ~5,500 tokens")),
          ),
          const PluginCompactionState.completed(summary: null, freedTokens: 14500, trigger: .manual),
        );
      });

      test("a session with nothing to compress shows the failed row", () {
        for (final text in ["Nothing to compress yet.", "Nothing to compress — conversation is empty."]) {
          expect(
            stateOf(events: mapper.map(commandReply(text: text))),
            const PluginCompactionState.failed(reason: .nothingToCompact),
            reason: text,
          );
        }
      });

      test("a model reply with the same words stays assistant text", () {
        final events = mapper.map(finalResponse(text: "Context compressed: 6 -> 4 messages\n~14,116 -> ~9,000 tokens"));

        expect(stateOf(events: events), isNull);
        expect(events.whereType<BridgeSseMessagePartDelta>(), isNotEmpty);
      });
    });

    group("session split by compaction", () {
      // Recorded from Hermes v0.21.5 with `compression.in_place: false`, after
      // the reply of a turn that compacted twice; ids are synthetic.
      AcpNotification sessionInfo({required String? reason}) => AcpNotification(
        method: "session/update",
        params: {
          "sessionId": "s1",
          "update": {
            "_meta": {
              "hermes": {
                "sessionProvenance": {
                  "acpSessionId": "s1",
                  "currentHermesSessionId": "20260101_000002_000002",
                  "rootHermesSessionId": "s1",
                  "parentHermesSessionId": "20260101_000001_000001",
                  "sessionKind": "continuation",
                  "compressionDepth": 2,
                  "previousHermesSessionId": "s1",
                  "reason": ?reason,
                  "creatorKind": ?reason,
                },
              },
            },
            "updatedAt": "2026-11-16T02:08:33.594709+00:00",
            "sessionUpdate": "session_info_update",
          },
        },
      );

      test("shows one completed automatic compaction row", () {
        final events = mapper.map(sessionInfo(reason: "compression"));

        expect(
          events.whereType<BridgeSseMessagePartUpdated>().single.part,
          isA<PluginMessagePartCompaction>().having(
            (part) => part.compactionState,
            "compactionState",
            const PluginCompactionState.completed(summary: null, freedTokens: null, trigger: .auto),
          ),
        );
      });

      test("a session info update without the compression reason adds no row", () {
        expect(mapper.map(sessionInfo(reason: null)).whereType<BridgeSseMessagePartUpdated>(), isEmpty);
      });
    });

    // Update shapes captured from Hermes 1.0.8 and 1.1.2 on 2026-12-31, with
    // made-up commands.
    group("shell steps", () {
      List<BridgeSseEvent> send({required Map<String, dynamic> update}) => mapper.map(
        AcpNotification(method: "session/update", params: {"sessionId": "s1", "update": update}),
      );
      List<Map<String, dynamic>> content({required String text}) => [
        {
          "type": "content",
          "content": {"type": "text", "text": text},
        },
      ];
      PluginToolState finish({required String status, required String text}) {
        send(
          update: {
            "sessionUpdate": "tool_call",
            "toolCallId": "call-1",
            "title": "terminal: echo a + 1 command",
            "kind": "execute",
            "content": content(text: r"$ echo a; echo b"),
          },
        );
        final events = send(
          update: {
            "sessionUpdate": "tool_call_update",
            "toolCallId": "call-1",
            "kind": "execute",
            "status": status,
            "content": content(text: text),
          },
        );
        return events
            .whereType<BridgeSseMessagePartUpdated>()
            .map((event) => event.part)
            .whereType<PluginMessagePartTool>()
            .single
            .state;
      }

      for (final (name, status, text, output, error) in [
        ("output", "completed", "terminal result\n- **output:** a\nb\n- **exit_code:** 0", "a\nb", null),
        ("a failure", "failed", "terminal result\n- **output:** a\n- **exit_code:** 3", null, "a"),
        ("no output", "completed", "terminal result\n- **exit_code:** 0", null, null),
        (
          "a failure without output",
          "failed",
          "terminal result\n- **exit_code:** 1",
          null,
          "terminal result\n- **exit_code:** 1",
        ),
        (
          "an approved command",
          "completed",
          "terminal result\n- **output:** b\n- **exit_code:** 0\n- **approval:** Approved by the user.",
          "b",
          null,
        ),
        (
          "output that looks like the frame",
          "completed",
          "terminal result\n- **output:** x\n- **exit_code:** 9\ny\n- **exit_code:** 0",
          "x\n- **exit_code:** 9\ny",
          null,
        ),
        (
          "a refusal",
          "failed",
          "terminal failed: BLOCKED: Command denied.",
          null,
          "terminal failed: BLOCKED: Command denied.",
        ),
        (
          "a command the user refused",
          "failed",
          "terminal failed: BLOCKED: Command denied by user. The user has NOT consented to this action. Do NOT retry this command.",
          null,
          "You didn't allow this step",
        ),
        (
          "a command nobody approved in time",
          "failed",
          "terminal failed: BLOCKED: Command timed out without user response. The user has NOT consented to this action. Do NOT retry this command.",
          null,
          "Not run: nobody answered in time",
        ),
        (
          "a command that prints such a sentence",
          "completed",
          "terminal result\n- **output:** terminal failed: BLOCKED: Command timed out without user response. The user has NOT consented to this action. Do NOT retry this command.\n- **exit_code:** 0",
          "terminal failed: BLOCKED: Command timed out without user response. The user has NOT consented to this action. Do NOT retry this command.",
          null,
        ),
        ("an unknown frame", "completed", "terminal result\n- **pid:** 7", "terminal result\n- **pid:** 7", null),
      ]) {
        test("$name shows with the whole command", () {
          final state = finish(status: status, text: text);
          expect((state.shellCommand, state.output, state.error), ("echo a; echo b", output, error));
        });
      }

      test("a file edit refused or not answered in time says so, and no other failed edit", () {
        PluginToolState edit({required String text}) {
          send(
            update: {"sessionUpdate": "tool_call", "toolCallId": "e", "title": "write_file: a: b.txt", "kind": "edit"},
          );
          final events = send(
            update: {
              "sessionUpdate": "tool_call_update",
              "toolCallId": "e",
              "status": "failed",
              "content": content(text: text),
            },
          );
          return events
              .whereType<BridgeSseMessagePartUpdated>()
              .map((event) => event.part)
              .whereType<PluginMessagePartTool>()
              .last
              .state;
        }

        const refused = "Edit approval denied by ACP client; file was not modified.";
        expect(
          edit(text: "write_file failed for a: b.txt: $refused").error,
          "Not run: refused or not answered in time",
        );
        for (final other in [
          "write_file failed for a.txt: $refused Or was it?",
          "write_file failed for a.txt: No space",
        ]) {
          expect(edit(text: other).error, other);
        }
      });

      test("the close of an approval adds no row", () {
        for (final id in ["perm-check-1", "edit-approval-1"]) {
          for (final status in ["completed", "failed"]) {
            expect(send(update: {"sessionUpdate": "tool_call_update", "toolCallId": id, "status": status}), isEmpty);
          }
        }
      });

      test("another tool is not a shell step", () {
        for (final (title, text) in [("read_file: a.txt", r"$ a.txt"), ("terminal: a", "a")]) {
          expect(
            mapper.shellCommandForToolUpdate(
              update: {
                "title": title,
                "content": content(text: text),
              },
            ),
            isNull,
          );
        }
      });
    });

    group("Sesori's tools", () {
      const sesoriBrief = "mcp__editor_sesori_bridge_1a2b3c4d__get_brief";

      PluginMessagePartTool toolPart({required Map<String, dynamic> update}) {
        final events = mapper.map(
          AcpNotification(method: AcpMethods.sessionUpdate, params: {"sessionId": "s1", "update": update}),
        );
        return events.whereType<BridgeSseMessagePartUpdated>().single.part as PluginMessagePartTool;
      }

      test("a direct call is marked, and its titleless completion keeps the mark", () {
        // Hermes titles a call `<registry name>` or `<registry name>: <preview>`
        // (acp_adapter/tools.py::build_tool_title).
        final started = toolPart(
          update: {
            "sessionUpdate": "tool_call",
            "toolCallId": "call-1",
            "title": "$sesoriBrief: profile",
            "kind": "other",
            "status": "pending",
          },
        );
        expect(started.sesoriTool, "get_brief");

        final completed = toolPart(
          update: {"sessionUpdate": "tool_call_update", "toolCallId": "call-1", "status": "completed"},
        );
        expect(completed.sesoriTool, "get_brief");
      });

      test("a tool_call bridge calling one Sesori tool is marked", () {
        // Hermes echoes `tool_call`'s arguments as rawInput; its preview names
        // the server by its display title.
        const title = "tool_call: Editor Sesori Bridge 1a2b3c4d · get brief";
        for (final rawInput in <Map<String, dynamic>>[
          {
            "calls": [
              {"name": sesoriBrief, "arguments": <String, dynamic>{}},
            ],
          },
          {"name": sesoriBrief, "arguments": <String, dynamic>{}},
          // Hermes reads one object under `calls` as a batch of one.
          {
            "calls": {"name": sesoriBrief, "arguments": <String, dynamic>{}},
          },
          // Hermes also takes no arguments, a blank string, or a JSON object string.
          {"name": sesoriBrief},
          {"name": sesoriBrief, "arguments": " "},
          {"name": sesoriBrief, "arguments": '{"profile": "main"}'},
        ]) {
          expect(
            mapper.sesoriToolForToolUpdate(update: {"title": title, "rawInput": rawInput}),
            "get_brief",
            reason: "$rawInput",
          );
        }
      });

      test("only an exact Sesori tool under the session's editor server is marked", () {
        for (final (update, reason) in <(Map<String, dynamic>, String)>[
          ({"title": "mcp__editor_sesori_bridge_1a2b3c4d__not_a_sesori_tool"}, "not one of sesoriToolNames"),
          ({"title": "mcp__sesori_bridge__get_brief"}, "a profile server, not the session's"),
          ({"title": "mcp__editor_github_1a2b3c4d__get_brief"}, "another editor server"),
          ({"title": "mcp__editor_sesori_bridge_1a2b3c4d__get_brief_x"}, "a longer tool name"),
          ({"title": "get_brief"}, "a bare name"),
          (
            {
              "title": "terminal: ls",
              "rawInput": {"name": sesoriBrief},
            },
            "another tool's arguments",
          ),
          ({"title": "tool_search: Searching tools · sesori"}, "a search calls nothing"),
          ({"title": "tool_call"}, "no input"),
          (
            {
              "title": "tool_call: Editor Sesori Bridge 1a2b3c4d · get brief +1",
              "rawInput": {
                "calls": [
                  {"name": sesoriBrief},
                  {"name": sesoriBrief},
                ],
              },
            },
            "a batch",
          ),
          (
            {
              "title": "tool_call",
              "rawInput": {"calls": "[]"},
            },
            "a batch sent as a string",
          ),
          (
            {
              "title": "tool_call",
              "rawInput": {
                "calls": [
                  {"name": sesoriBrief, "arguments": 3},
                ],
              },
            },
            "arguments Hermes rejects: not an object",
          ),
          (
            {
              "title": "tool_call",
              "rawInput": {"name": sesoriBrief, "arguments": "[1]"},
            },
            "arguments Hermes rejects: JSON that is not an object",
          ),
          (
            {
              "title": "tool_call",
              "rawInput": {"name": sesoriBrief, "arguments": "{not json"},
            },
            "arguments Hermes rejects: not JSON",
          ),
          ({"title": 7}, "a malformed title"),
          (<String, dynamic>{}, "no title"),
        ]) {
          expect(mapper.sesoriToolForToolUpdate(update: update), isNull, reason: reason);
        }
      });
    });
  });
}

/// [providerTimeoutNotice] as shown: its `hermes fallback add` code span unwrapped.
const String _providerTimeoutPlain =
    "custom didn't respond in time on any of 3 attempts — it looks temporarily unavailable. "
    "Wait a minute and send /retry, or switch models with /model. To avoid this in future, "
    "add a backup provider with hermes fallback add.\n\nProvider said: Connection error.";
