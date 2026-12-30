import "package:sesori_bridge/src/sse/bridge_event_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

void main() {
  group("BridgeEventMapper", () {
    late BridgeEventMapper mapper;

    setUp(() {
      mapper = BridgeEventMapper(
        failureReporter: FakeFailureReporter(),
      );
    });

    SesoriSseEvent? mapEvent(BridgeSseEvent event) {
      if (event case BridgeSseMessagePartUpdated(:final part)) {
        if (!mapper.isMessagePartVisible(part: part)) return null;
        return mapper.buildMessagePartEvent(part: mapper.mapMessagePart(part: part));
      }
      return mapper.map(event: event, pluginId: "test-plugin");
    }

    test("a weekly allowance reading becomes the computer login's entry for its plugin", () {
      final event = mapEvent(
        BridgeSseWeeklyAllowanceChanged(
          allowance: PluginWeeklyAllowance(
            usedPercent: 38,
            resetsAt: DateTime.utc(2026, 12, 18, 9),
            readStartedAt: DateTime.utc(2026, 12, 14, 12),
          ),
        ),
      );

      expect(
        event,
        SesoriSseEvent.weeklyAllowanceChanged(
          allowance: WeeklyAllowance(
            pluginId: "test-plugin",
            accountId: null,
            usedPercent: 38,
            resetsAt: DateTime.utc(2026, 12, 18, 9).millisecondsSinceEpoch,
          ),
        ),
      );
    });

    test("internal quota reports never become client SSE payloads", () {
      expect(
        mapEvent(
          BridgeSseSessionQuotaBlocked(
            sessionID: "session",
            interruption: PluginQuotaInterruption(
              errorMessageId: "error",
              observedAt: DateTime.utc(2026, 9, 23),
              reset: const PluginQuotaResetUnknown(),
              limitedModel: null,
            ),
          ),
        ),
        isNull,
      );
    });

    test("finalized part events require the store-before-delivery mapping seam", () {
      expect(
        mapper.map(
          event: const BridgeSseMessagePartUpdated(
            part: PluginMessagePart.text(id: "p1", sessionID: "s1", messageID: "m1", text: "hello"),
          ),
          pluginId: "test-plugin",
        ),
        isNull,
      );
    });

    test("filters plugin lifecycle events from bridge-global wire semantics", () {
      const lifecycleEvents = <BridgeSseEvent>[
        BridgeSseServerConnected(),
        BridgeSseServerHeartbeat(),
        BridgeSseServerInstanceDisposed(directory: "/repo"),
        BridgeSseGlobalDisposed(),
      ];

      for (final event in lifecycleEvents) {
        expect(mapEvent(event), isNull, reason: event.runtimeType.toString());
      }
    });

    test("does not expose the internal session-options change event to clients", () {
      expect(
        mapEvent(const BridgeSseSessionOptionsChanged(sessionID: "backend-session")),
        isNull,
      );
    });

    test("leaves backend-originated prompt defaults to the prompt service", () {
      // SessionPromptService publishes them with the session's stored fast mode.
      expect(
        mapEvent(
          const BridgeSseSessionPromptDefaultsChanged(
            sessionID: "stable-session",
            agent: "Default",
            model: null,
          ),
        ),
        isNull,
      );
    });

    test("builds the public status event from the normalized shared status", () {
      const status = SessionStatus.retry(attempt: 1, message: "provider overloaded", next: 2000, since: null);

      final event = mapper.buildSessionStatusEvent(sessionId: "s1", status: status) as SesoriSessionStatus;

      expect(event.sessionID, "s1");
      expect(event.status, status);
    });

    test("sends no wire event for a command catalog change", () {
      // It refreshes the bridge's own options cache instead; clients hear about
      // it as session.options_updated once that refresh commits.
      final result = mapper.map(
        event: const BridgeSseCommandCatalogUpdated(),
        pluginId: "cursor",
      );

      expect(result, isNull);
    });

    test("maps toast session attribution to the wire event", () {
      final result = mapEvent(
        const BridgeSseTuiToastShow(
          sessionID: "stable-session",
          title: "Pi",
          message: "Extension finished",
          variant: "success",
        ),
      );

      expect(
        result,
        const SesoriTuiToastShow(
          sessionID: "stable-session",
          title: "Pi",
          message: "Extension finished",
          variant: "success",
        ),
      );
    });

    test("maps session.created with the provided payload", () {
      final result = mapEvent(
        const BridgeSseSessionCreated(
          info: {
            "id": "s1",
            "projectID": "p1",
            "directory": "/tmp/project",
            "parentID": null,
            "title": "session",
            "time": {"created": 1, "updated": 2, "archived": null},
            "summary": null,
            "hasWorktree": true,
          },
        ),
      );

      final event = result;
      if (event is! SesoriSessionCreated) fail("expected SesoriSessionCreated, got $event");
      expect(event.info.hasWorktree, isTrue);
    });

    test("maps session.updated with the provided payload", () {
      final result = mapEvent(
        const BridgeSseSessionUpdated(
          info: {
            "id": "s1",
            "projectID": "p1",
            "directory": "/tmp/project",
            "parentID": null,
            "title": "replacement session",
            "time": {"created": 3, "updated": 4, "archived": null},
            "summary": null,
          },
          titleChanged: false,
        ),
      );

      final event = result;
      if (event is! SesoriSessionUpdated) fail("expected SesoriSessionUpdated, got $event");
      expect(event.info.title, equals("replacement session"));
    });

    test("maps prompt settlement events", () {
      final result = mapEvent(
        const BridgeSsePromptSettled(sessionID: "s1", promptID: "prompt-1"),
      );

      expect(result, const SesoriSessionPromptSettled(sessionID: "s1", promptID: "prompt-1"));
    });

    test("maps edits auto-accepted changes with their value", () {
      expect(
        mapEvent(const BridgeSseSessionEditsAutoAcceptedChanged(sessionID: "s1", editsAutoAccepted: true)),
        const SesoriSessionEditsAutoAccepted(sessionID: "s1", editsAutoAccepted: true),
      );
      expect(
        mapEvent(const BridgeSseSessionEditsAutoAcceptedChanged(sessionID: "s1", editsAutoAccepted: false)),
        const SesoriSessionEditsAutoAccepted(sessionID: "s1", editsAutoAccepted: false),
      );
    });

    test("maps command.executed events", () {
      final result = mapEvent(
        const BridgeSseCommandExecuted(
          name: "review",
          sessionID: "s1",
          arguments: "lib/main.dart",
          messageID: "m1",
        ),
      );

      final event = result;
      if (event is! SesoriCommandExecuted) fail("expected SesoriCommandExecuted, got $event");
      expect(event.name, equals("review"));
      expect(event.sessionID, equals("s1"));
      expect(event.arguments, equals("lib/main.dart"));
      expect(event.messageID, equals("m1"));
    });

    test("passes file message part updates with normalized attachment data", () async {
      final result = mapEvent(
        const BridgeSseMessagePartUpdated(
          part: PluginMessagePart.file(
            id: "p1",
            sessionID: "s1",
            messageID: "m1",
            attachment: PluginMessageAttachment.metadata(mime: "text/plain", filename: "notes.txt"),
          ),
        ),
      );

      final event = result;
      if (event is! SesoriMessagePartUpdated) fail("expected SesoriMessagePartUpdated, got $event");
      expect(
        (event.part as MessagePartFile).attachment,
        equals(const MessageAttachment.metadata(mime: "text/plain", filename: "notes.txt")),
      );
    });

    test("filters snapshot message part updates", () async {
      final result = mapEvent(
        const BridgeSseMessagePartUpdated(
          part: PluginMessagePart.snapshot(id: "p1", sessionID: "s1", messageID: "m1"),
        ),
      );

      expect(result, isNull);
    });

    test("filters patch message part updates", () async {
      final result = mapEvent(
        const BridgeSseMessagePartUpdated(
          part: PluginMessagePart.patch(id: "p1", sessionID: "s1", messageID: "m1"),
        ),
      );

      expect(result, isNull);
    });

    const compactionStates = <(PluginCompactionState, CompactionState)>[
      (.running(summary: "## Go"), .running(summary: "## Go")),
      (.running(summary: null), .running(summary: null)),
      (
        .completed(summary: "## Goal", freedTokens: 142000, trigger: PluginCompactionTrigger.auto),
        .completed(summary: "## Goal", freedTokens: 142000, trigger: CompactionTrigger.auto),
      ),
      (
        .completed(summary: null, freedTokens: null, trigger: PluginCompactionTrigger.manual),
        .completed(summary: null, freedTokens: null, trigger: CompactionTrigger.manual),
      ),
      (
        .completed(summary: null, freedTokens: null, trigger: null),
        .completed(summary: null, freedTokens: null, trigger: null),
      ),
      (.failed(reason: .nothingToCompact), .failed(reason: .nothingToCompact)),
      (.failed(reason: .alreadyCompacted), .failed(reason: .alreadyCompacted)),
      (.failed(reason: .cancelled), .failed(reason: .cancelled)),
      (.failed(reason: null), .failed(reason: null)),
    ];
    for (final (pluginState, sharedState) in compactionStates) {
      test("passes a compaction part update with its state: $pluginState", () async {
        final result = mapEvent(
          BridgeSseMessagePartUpdated(
            part: PluginMessagePart.compaction(
              id: "p1",
              sessionID: "s1",
              messageID: "m1",
              compactionState: pluginState,
            ),
          ),
        );

        expect(
          result,
          equals(
            SesoriMessagePartUpdated(
              part: MessagePart.compaction(id: "p1", sessionID: "s1", messageID: "m1", state: sharedState),
            ),
          ),
        );
      });
    }

    test("passes agent message part updates", () async {
      final result = mapEvent(
        const BridgeSseMessagePartUpdated(
          part: PluginMessagePart.agent(
            id: "p1",
            sessionID: "s1",
            messageID: "m1",
            agentName: "test-agent",
          ),
        ),
      );

      expect(result, isNotNull);
      expect(result, isA<SesoriMessagePartUpdated>());
    });

    test("passes retry message part updates", () async {
      final result = mapEvent(
        const BridgeSseMessagePartUpdated(
          part: PluginMessagePart.retry(
            id: "p1",
            sessionID: "s1",
            messageID: "m1",
            attempt: 2,
            retryError: "timeout",
          ),
        ),
      );

      expect(result, isNotNull);
      expect(result, isA<SesoriMessagePartUpdated>());
    });

    test("truncates tool output to 500 characters", () async {
      final longOutput = List.filled(1000, "x").join();
      final result = mapEvent(
        BridgeSseMessagePartUpdated(
          part: PluginMessagePart.tool(
            id: "p1",
            sessionID: "s1",
            messageID: "m1",
            tool: "tool",
            state: PluginToolState(
              status: PluginToolStatus.completed,
              title: null,
              shellCommand: "printf output",
              output: longOutput,
              error: null,
              attachments: const [],
            ),
            sesoriTool: null,
          ),
        ),
      );

      final event = result;
      if (event is! SesoriMessagePartUpdated) fail("expected SesoriMessagePartUpdated, got $event");
      final state = (event.part as MessagePartTool).state as ToolStateFull;
      expect(state.output?.length, lessThanOrEqualTo(500));
      expect(state.output?.length, equals(500));
    });

    test("passes through text message parts", () async {
      final result = mapEvent(
        const BridgeSseMessagePartUpdated(
          part: PluginMessagePart.text(id: "p1", sessionID: "s1", messageID: "m1", text: "hello"),
        ),
      );

      final event = result;
      if (event is! SesoriMessagePartUpdated) fail("expected SesoriMessagePartUpdated, got $event");
      expect(event.part, isA<MessagePartText>());
      expect((event.part as MessagePartText).text, equals("hello"));
    });

    test("keeps short tool output unchanged", () async {
      final result = mapEvent(
        const BridgeSseMessagePartUpdated(
          part: PluginMessagePart.tool(
            id: "p1",
            sessionID: "s1",
            messageID: "m1",
            tool: "tool",
            state: PluginToolState(
              status: PluginToolStatus.completed,
              title: null,
              shellCommand: "printf short",
              output: "short",
              error: null,
              attachments: [],
            ),
            sesoriTool: null,
          ),
        ),
      );

      final event = result;
      if (event is! SesoriMessagePartUpdated) fail("expected SesoriMessagePartUpdated, got $event");
      expect(((event.part as MessagePartTool).state as ToolStateFull).output, equals("short"));
    });

    test("map() drops BridgeSseProjectUpdated (the orchestrator builds the summary)", () {
      final result = mapEvent(const BridgeSseProjectUpdated());

      expect(result, isNull);
    });

    test("buildProjectsSummaryEvent() wraps already-remapped summary data", () {
      final result = mapper.buildProjectsSummaryEvent(
        projects: const [
          ProjectActivitySummary(
            id: "/repo",
            activeSessions: [
              ActiveSession(
                sending: null,
                id: "s1",
                mainAgentRunning: true,
                awaitingInput: false,
                isRetrying: false,
                childSessionIds: [],
                lastUserActivityAt: null,
                updatedAt: null,
              ),
            ],
          ),
        ],
      );

      final event = result as SesoriProjectsSummary;
      expect(event.projects.single.id, "/repo");
      expect(event.projects.single.activeSessions.single.id, "s1");
    });
  });
}
