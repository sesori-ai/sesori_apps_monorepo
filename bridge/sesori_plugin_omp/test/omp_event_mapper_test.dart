import "package:acp_plugin/acp_plugin.dart";
import "package:omp_plugin/src/omp_event_mapper.dart";
import "package:omp_plugin/src/omp_identity.dart";
import "package:omp_plugin/src/trackers/omp_compaction_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late _FakeClock clock;
  late OmpEventMapper mapper;
  late Set<String> pendingTurns;

  setUp(() {
    pendingTurns = {};
    clock = _FakeClock(DateTime.fromMillisecondsSinceEpoch(5000));
    mapper = OmpEventMapper(
      launchDirectory: "/repo",
      pluginId: OmpPluginIdentity.id,
      configurationTracker: AcpSessionConfigurationTracker(),
      childSessions: AcpChildSessionTracker(),
      compactionTracker: OmpCompactionTracker(clock: clock),
      hasPendingTurn: ({required sessionId}) => pendingTurns.contains(sessionId),
      clock: clock,
    );
  });

  List<BridgeSseEvent> start() => mapper.map(
    const AcpNotification(
      method: OmpEventMapper.compactionStartMethod,
      params: {"sessionId": "session-1", "reason": "threshold", "action": "context-full"},
    ),
  );

  List<BridgeSseEvent> end(Map<String, dynamic> fields) => mapper.map(
    AcpNotification(
      method: OmpEventMapper.compactionEndMethod,
      params: {"sessionId": "session-1", "action": "context-full", "aborted": false, "willRetry": false, ...fields},
    ),
  );

  Matcher row({required String id, required int created, required PluginCompactionState state}) => containsAllInOrder([
    isA<BridgeSseMessageUpdated>().having(
      (event) => event.info,
      "info",
      isA<PluginMessageAssistant>()
          .having((info) => info.id, "id", id)
          .having((info) => info.sender, "sender", PluginMessageSender.agent)
          .having((info) => info.agent, "agent", OmpPluginIdentity.id)
          .having((info) => info.time, "time", PluginMessageTime(created: created, completed: null)),
    ),
    isA<BridgeSseMessagePartUpdated>().having(
      (event) => event.part,
      "part",
      isA<PluginMessagePartCompaction>()
          .having((part) => part.id, "id", "$id-part")
          .having((part) => part.compactionState, "compactionState", state),
    ),
  ]);

  test("marks only calls to Sesori's MCP tools, however OMP runs them", () {
    for (final (name, rawInput, expected) in <(String, Map<String, dynamic>, String?)>[
      ("mcp__sesori_bridge_send_page", {}, "send_page"),
      ("bash", {"command": "mcp__sesori_bridge_message_agent --agent-id a1 --message hi"}, "message_agent"),
      ("bash", {"command": "mcp__sesori_bridge_send_page --help"}, null),
      ("bash", {"command": "ls mcp__sesori_bridge_send_page"}, null),
      ("write", {"path": "xd://mcp__sesori_bridge_send_page", "content": "{}"}, "send_page"),
      ("write", {"path": "/repo/mcp__sesori_bridge_send_page"}, null),
      ("mcp__github_search", {}, null),
    ]) {
      expect(
        mapper.sesoriToolForToolUpdate(update: {"name": name, "rawInput": rawInput}),
        expected,
        reason: "$name $rawInput",
      );
    }
  });

  test("a start shows the running row and a successful end settles it as an automatic compaction", () {
    final started = start();
    clock.current = DateTime.fromMillisecondsSinceEpoch(9000);
    // willRetry on success means OMP re-sends the overflowed turn; the
    // compaction itself is done.
    final ended = end({"willRetry": true, "tokensBefore": 120000});

    // No live busy status: with the idle at the end, the bridge would push a
    // completion notification for a turn the user never ran.
    expect(started, hasLength(2));
    expect(started, isNot(contains(isA<BridgeSseSessionStatus>())));
    expect(started, row(id: "session-1-compaction-5000-0", created: 5000, state: const .running(summary: null)));
    expect(ended, hasLength(4));
    expect(
      ended,
      row(
        id: "session-1-compaction-5000-0",
        created: 5000,
        state: const .completed(summary: null, freedTokens: null, trigger: .auto),
      ),
    );
    expect(ended[2], isA<BridgeSseSessionCompacted>());
    // Idle comes after the settled row, so the idle cleanup finds nothing running.
    expect(ended.last, isA<BridgeSseSessionIdle>());
  });

  test("inside a prompt turn a compaction leaves the session status to the turn", () {
    pendingTurns.add("session-1");

    expect(
      start(),
      allOf(hasLength(2), row(id: "session-1-compaction-5000-0", created: 5000, state: const .running(summary: null))),
    );
    expect(end({}), allOf(hasLength(3), isNot(contains(isA<BridgeSseSessionIdle>()))));
  });

  test("an idle compaction that ends while an accepted prompt waits to begin leaves the session busy", () {
    start();
    // The plugin published busy on accepting the prompt; its turn begins
    // only after the model and mode selection is applied.
    pendingTurns.add("session-1");

    expect(end({}), isNot(contains(isA<BridgeSseSessionIdle>())));
  });

  test("a finished turn forgets a compaction whose end never came", () {
    pendingTurns.add("session-1");
    start();
    mapper.finalizeTurn(sessionId: "session-1");

    expect(mapper.compactingSessionIds, isEmpty);
    expect(end({"aborted": true}), isEmpty);
  });

  test("an OMP exit ends a compaction running outside a turn", () {
    start();

    expect(mapper.endCompactionsAfterExit(), [isA<BridgeSseSessionIdle>()]);
    expect(mapper.compactingSessionIds, isEmpty);
  });

  test("a malformed compaction notification maps to nothing", () {
    expect(
      mapper.map(const AcpNotification(method: OmpEventMapper.compactionStartMethod, params: {"reason": "threshold"})),
      isEmpty,
    );
    expect(mapper.compactingSessionIds, isEmpty);
  });

  test("an aborted end settles the row as cancelled", () {
    start();
    expect(
      end({"aborted": true}),
      allOf(
        hasLength(3),
        row(
          id: "session-1-compaction-5000-0",
          created: 5000,
          state: const .failed(reason: .cancelled),
        ),
      ),
    );
  });

  test("a benign skip settles the row as nothing to compact", () {
    start();
    expect(
      end({"skipped": true, "errorMessage": "Auto-shake found nothing eligible to drop."}),
      allOf(
        hasLength(3),
        row(
          id: "session-1-compaction-5000-0",
          created: 5000,
          state: const .failed(reason: .nothingToCompact),
        ),
      ),
    );
  });

  test("an end with an error settles the row as failed", () {
    start();

    expect(
      end({"errorMessage": "Auto-compaction failed: provider unavailable"}),
      allOf(
        hasLength(3),
        row(id: "session-1-compaction-5000-0", created: 5000, state: const .failed(reason: null)),
      ),
    );
  });

  test("a fallback attempt after a failed one gets its own row", () {
    start();
    end({"errorMessage": "Auto-handoff returned no document; trying the next preferred compaction method."});
    clock.current = DateTime.fromMillisecondsSinceEpoch(6000);

    expect(start(), row(id: "session-1-compaction-6000-1", created: 6000, state: const .running(summary: null)));
  });

  test("an end without a recorded start reports only a successful compaction", () {
    expect(end({}), [isA<BridgeSseSessionCompacted>()]);
    expect(end({"aborted": true}), isEmpty);
  });

  group("an aborted reply OMP sends as its abort reason", () {
    // A stop's reason is named like the row the shared plugin sends for a live
    // stop, so a reload folds the two into one row.
    const reasons = [
      (reason: "Interrupted by user", errorName: AcpEventMapper.stoppedErrorName, kind: PluginErrorKind.stopped),
      (reason: "Request was aborted", errorName: "omp_aborted", kind: PluginErrorKind.failure),
      (reason: "Request was aborted.", errorName: "omp_aborted", kind: PluginErrorKind.failure),
    ];

    for (final (:reason, :errorName, :kind) in reasons) {
      test("'$reason' becomes a ${kind.name} row, not a reply bubble", () {
        mapper.beginTurn(sessionId: "session-1", messageId: null);
        final events = mapper.map(
          AcpNotification(
            method: "session/update",
            params: {
              "sessionId": "session-1",
              "update": {
                "sessionUpdate": "agent_message_chunk",
                // As `acp-agent.ts` `#replayAssistantMessage` sends it.
                "content": {"type": "text", "text": reason},
                "messageId": "assistant-1",
              },
            },
          ),
        );

        final message = events.whereType<BridgeSseMessageUpdated>().single.info;
        expect(
          message,
          isA<PluginMessageError>()
              .having((error) => error.errorName, "errorName", errorName)
              .having((error) => error.kind, "kind", kind)
              .having((error) => error.errorMessage, "errorMessage", reason),
        );
        expect(events.whereType<BridgeSseMessagePartDelta>(), isEmpty);
      });
    }

    for (final (:reason, :errorName, :kind) in reasons) {
      test("'$reason' replays as the user's prompt and one ${kind.name} row", () {
        final collector = AcpReplayCollector(
          sessionUpdateNormalizer: mapper.normalizeSessionUpdate,
          shellCommandResolver: null,
          toolNameResolver: null,
          sesoriToolResolver: null,
          sessionId: "session-1",
          agentId: OmpPluginIdentity.id,
          initialUserMessage: null,
          messageIdOverride: null,
          messageTimeResolver: null,
          haltClassifier: mapper.classifyHaltNotice,
          toolPartReplacement: null,
          toolPartSuppression: null,
        );
        for (final update in [
          {
            "sessionUpdate": "user_message_chunk",
            "content": {"type": "text", "text": "Hello"},
            "messageId": "user-1",
          },
          {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": reason},
            "messageId": "assistant-1",
          },
        ]) {
          collector.consumeNotification(
            notification: AcpNotification(
              method: "session/update",
              params: {"sessionId": "session-1", "update": update},
            ),
          );
        }

        final messages = collector.buildWithAssistantSelection(modelId: null, providerId: null, variant: null);
        expect(messages.map((message) => message.info), [
          isA<PluginMessageUser>(),
          isA<PluginMessageError>()
              .having((error) => error.errorName, "errorName", errorName)
              .having((error) => error.kind, "kind", kind)
              .having((error) => error.errorMessage, "errorMessage", reason),
        ]);
      });
    }

    test("a reply that only mentions the reason stays prose", () {
      expect(mapper.classifyHaltNotice(text: "The request was aborted because the build failed."), isNull);
    });
  });

  group("provider retries", () {
    List<BridgeSseEvent> retryStart() => mapper.map(
      const AcpNotification(
        method: OmpEventMapper.retryStartMethod,
        params: {
          "sessionId": "session-1",
          "attempt": 2,
          "maxAttempts": 3,
          "delayMs": 4000,
          "errorMessage": "429 Too Many Requests",
        },
      ),
    );

    List<BridgeSseEvent> retryEnd(Map<String, dynamic> fields) => mapper.map(
      AcpNotification(
        method: OmpEventMapper.retryEndMethod,
        params: {"sessionId": "session-1", "attempt": 2, ...fields},
      ),
    );

    test("a retry inside a turn shows the retry status, then busy again", () {
      pendingTurns.add("session-1");

      expect(retryStart(), [
        isA<BridgeSseSessionStatus>()
            .having((event) => event.sessionID, "sessionID", "session-1")
            .having(
              (event) => event.status,
              "status",
              const PluginSessionStatus.retry(attempt: 2, message: "429 Too Many Requests", next: 9000),
            ),
      ]);
      expect(retryEnd({"success": true}), [
        isA<BridgeSseSessionStatus>().having((event) => event.status, "status", const PluginSessionStatus.busy()),
      ]);
    });

    test("a failed retry returns to busy and leaves the turn's end to the prompt error", () {
      pendingTurns.add("session-1");

      expect(retryEnd({"success": false, "finalError": "429 Too Many Requests"}), [
        isA<BridgeSseSessionStatus>().having((event) => event.status, "status", const PluginSessionStatus.busy()),
      ]);
    });

    test("a retry without an error message falls back to a generic one", () {
      pendingTurns.add("session-1");

      final events = mapper.map(
        const AcpNotification(
          method: OmpEventMapper.retryStartMethod,
          params: {"sessionId": "session-1", "attempt": 1, "maxAttempts": 3, "delayMs": 0},
        ),
      );

      expect(events, [
        isA<BridgeSseSessionStatus>().having(
          (event) => event.status,
          "status",
          const PluginSessionStatus.retry(
            attempt: 1,
            message: "Oh My Pi is retrying the provider request.",
            next: 5000,
          ),
        ),
      ]);
    });

    test("a retry outside a turn sends no live status", () {
      expect(retryStart(), isEmpty);
      expect(retryEnd({"success": true}), isEmpty);
    });

    test("keeps the active retry in the status snapshot until the retry ends", () {
      pendingTurns.add("session-1");

      retryStart();
      expect(mapper.retryStatuses, {
        "session-1": const PluginSessionStatus.retry(attempt: 2, message: "429 Too Many Requests", next: 9000),
      });
      retryEnd({"success": true});
      expect(mapper.retryStatuses, isEmpty);
    });

    test("drops a retry whose end never came when the turn settles", () {
      pendingTurns.add("session-1");
      retryStart();

      mapper.finalizeTurn(sessionId: "session-1");
      pendingTurns.remove("session-1");
      expect(mapper.retryStatuses, isEmpty);

      // A later turn must not pick the old retry back up.
      pendingTurns.add("session-1");
      expect(mapper.retryStatuses, isEmpty);
    });

    test("drops a removed session's retry", () {
      pendingTurns.add("session-1");
      retryStart();

      mapper.forgetSession("session-1");
      expect(mapper.retryStatuses, isEmpty);
    });
  });

  // Update shapes of OMP 17.2.13 and 19.8.6, which name the tool from 18.18.8.
  group("shell steps", () {
    List<Map<String, dynamic>> blocks({required List<String> texts}) => [
      for (final text in texts)
        {
          "type": "content",
          "content": {"type": "text", "text": text},
        },
    ];

    PluginToolState send({required Map<String, dynamic> update}) => mapper
        .map(
          AcpNotification(
            method: "session/update",
            params: {
              "sessionId": "session-1",
              "update": {"toolCallId": "call-1", ...update},
            },
          ),
        )
        .whereType<BridgeSseMessagePartUpdated>()
        .map((event) => event.part)
        .whereType<PluginMessagePartTool>()
        .single
        .state;

    PluginToolState begin({required String command}) => send(
      update: {
        "sessionUpdate": "tool_call",
        "name": "bash",
        "title": "\$ $command",
        "kind": "execute",
        "status": "pending",
        "rawInput": {"command": command, "_i": "Trying a command"},
        "content": blocks(texts: ["\$ $command"]),
      },
    );

    test("the command shows alone until there is output", () {
      final state = begin(command: "echo a; echo b");
      expect((state.shellCommand, state.output, state.error), ("echo a; echo b", null, null));
    });

    for (final (name, status, content, rawOutput, output, error) in [
      ("output", "completed", ["a\nb\n", "a\nb"], "a\nb\n", "a\nb\n", null),
      ("a failure", "failed", ["oops\n\n[exit code 3]"], "oops\n\n[exit code 3]", null, "oops\n\n[exit code 3]"),
      (
        "a refusal",
        "failed",
        ["Tool call rejected by user (bash)"],
        "Tool call rejected by user (bash)",
        null,
        "Tool call rejected by user (bash)",
      ),
      ("a reason without raw output", "failed", ["Stopped"], null, null, "Stopped"),
    ]) {
      test("$name shows once, without the command", () {
        begin(command: "echo a");
        final state = send(
          update: {
            "sessionUpdate": "tool_call_update",
            "status": status,
            "content": blocks(texts: [r"$ echo a", ...content]),
            if (rawOutput != null)
              "rawOutput": {
                "content": [
                  {"type": "text", "text": rawOutput},
                ],
              },
          },
        );
        expect((state.shellCommand, state.output, state.error), ("echo a", output, error));
      });
    }

    test("other tools, and Sesori's own through bash, are not shell steps", () {
      for (final (name, title, input) in [
        ("eval", "[py]", {"code": "1"}),
        ("ssh", "ssh: ls", {"command": "ls", "host": "x"}),
        ("bash", r"$ mcp__sesori_bridge_list_tasks {}", {"command": "mcp__sesori_bridge_list_tasks {}"}),
      ]) {
        expect(
          mapper.shellCommandForToolUpdate(update: {"name": name, "title": title, "rawInput": input}),
          isNull,
          reason: name,
        );
      }
    });
  });

  test("compaction and retry notifications wait behind an accepted prompt write", () {
    for (final method in [
      OmpEventMapper.compactionStartMethod,
      OmpEventMapper.compactionEndMethod,
      OmpEventMapper.retryStartMethod,
      OmpEventMapper.retryEndMethod,
    ]) {
      expect(
        mapper.shouldBufferDuringPromptWrite(
          notification: AcpNotification(method: method, params: const {"sessionId": "session-1"}),
        ),
        isTrue,
      );
    }
  });
}

final class _FakeClock(var DateTime current) implements ServerClock {
  @override
  DateTime now() => current;

  @override
  Future<void> delay({required Duration duration}) async {}
}
