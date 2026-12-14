import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

MessageWithParts _prompt({required String id, required int? at, String? promptId}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: null,
    id: id,
    sessionID: "s",
    agent: null,
    time: at == null ? null : MessageTime(created: at, completed: null),
    promptId: promptId,
  ),
  parts: [MessagePart.text(id: "$id-text", sessionID: "s", messageID: id, text: "Fix the build")],
);

MessageWithParts _agent({required String id, required List<MessagePart> parts, int? at}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.agent,
    time: at == null ? null : MessageTime(created: at, completed: null),
    notice: null,
  ),
  parts: parts,
);

MessagePart _subAgent({required String id, required String childId}) => MessagePart.subtask(
  id: id,
  sessionID: "s",
  messageID: "a",
  taskState: null,
  childSessionID: childId,
);

Session _child({required String id, required int? createdAt}) => Session(
  approvalOverride: null,
  id: id,
  projectID: "p",
  directory: "/d",
  parentID: "s",
  title: null,
  time: createdAt == null ? null : SessionTime(created: createdAt, updated: createdAt, archived: null),
  promptDefaults: null,
  branchName: null,
  lastUserActivityAt: null,
  autoContinuation: null,
  pinOrder: null,
  scheduledTask: null,
  interruption: null,
  forkedFrom: null,
  accountId: null,
);

MessagePart _tool({required ToolStatus status}) => MessagePart.tool(
  id: "tool",
  sessionID: "s",
  messageID: "a",
  tool: "read",
  state: ToolState(status: status, title: null, shellCommand: null, output: null, error: null),
  sesoriTool: null,
  sesoriDetail: null,
);

/// The activity over [messages], with the inputs the message list passes.
TranscriptActivity _activity({
  required List<MessageWithParts> messages,
  required bool isBusy,
  bool mainAgentRunning = false,
  String? retryErrorMessage,
  Map<String, String> streamingText = const {},
  List<Session> children = const [],
  Map<String, SessionStatus> childStatuses = const {},
  List<ActiveSessionBackgroundCommand> backgroundCommands = const [],
  List<({String promptId, int? acceptedAt})> pendingPrompts = const [],
  ({String promptId, int acceptedAt})? lastHeldPrompt,
}) {
  final transcript = const TranscriptBuilder().build(
    messages: messages,
    streamingText: streamingText,
    children: children,
    childStatuses: childStatuses,
  );
  return const TranscriptActivityBuilder().build(
    transcript: transcript,
    messages: messages,
    isBusy: isBusy,
    mainAgentRunning: mainAgentRunning,
    retryErrorMessage: retryErrorMessage,
    streamingText: streamingText,
    children: children,
    childStatuses: childStatuses,
    backgroundCommands: backgroundCommands,
    pendingPrompts: pendingPrompts,
    lastHeldPrompt: lastHeldPrompt,
  );
}

/// A finished earlier turn: its prompt at 1000 and the agent's answer.
final List<MessageWithParts> _finishedTurn = [
  _prompt(id: "u1", at: 1000, promptId: "p1"),
  _agent(
    id: "a1",
    parts: [const MessagePart.text(id: "t", sessionID: "s", messageID: "a1", text: "Done.")],
  ),
];

/// An agent reply whose text part "t" streams.
final MessageWithParts _streamingReply = _agent(
  id: "a-streaming",
  parts: [const MessagePart.text(id: "t", sessionID: "s", messageID: "a-streaming", text: "")],
);

void main() {
  group("TranscriptActivityBuilder", () {
    group("a new prompt that has not shown its message", () {
      test("shows no time while this surface still sends it", () {
        final activity = _activity(
          messages: _finishedTurn,
          isBusy: true,
          pendingPrompts: [(promptId: "p2", acceptedAt: null)],
        );

        expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", isNull));
      });

      test("counts from when the bridge accepted it, not from the earlier turn", () {
        final activity = _activity(
          messages: _finishedTurn,
          isBusy: true,
          pendingPrompts: [(promptId: "p2", acceptedAt: 9000)],
        );

        expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 9000));
      });

      test("the newest one decides, so an older send never hides a newer held prompt's time", () {
        final held = _activity(
          messages: _finishedTurn,
          isBusy: true,
          pendingPrompts: [(promptId: "p2", acceptedAt: null), (promptId: "p3", acceptedAt: 9000)],
        );
        final sending = _activity(
          messages: _finishedTurn,
          isBusy: true,
          pendingPrompts: [(promptId: "p2", acceptedAt: 9000), (promptId: "p3", acceptedAt: null)],
        );

        expect(held, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 9000));
        expect(sending, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", isNull));
      });

      test("keeps its acceptance time once its later message arrives", () {
        final activity = _activity(
          messages: [
            ..._finishedTurn,
            _prompt(id: "u2", at: 12000, promptId: "p2"),
          ],
          isBusy: true,
          // The bridge may still list it for a moment after the message lands.
          pendingPrompts: [(promptId: "p2", acceptedAt: 9000)],
          lastHeldPrompt: (promptId: "p2", acceptedAt: 9000),
        );

        expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 9000));
      });

      test("keeps its acceptance time when its message carries none", () {
        final activity = _activity(
          messages: [
            ..._finishedTurn,
            _prompt(id: "u2", at: null, promptId: "p2"),
          ],
          isBusy: true,
          lastHeldPrompt: (promptId: "p2", acceptedAt: 9000),
        );

        expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 9000));
      });
    });

    test("works since the running turn's prompt was sent", () {
      final activity = _activity(
        messages: [
          _prompt(id: "u1", at: 1000),
          _agent(
            id: "a1",
            parts: [const MessagePart.text(id: "t", sessionID: "s", messageID: "a1", text: "Done.")],
          ),
          _prompt(id: "u2", at: 5000),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 5000));
    });

    test("an ended turn's error row takes the working row's place before the idle lands", () {
      const stopped = MessageWithParts(
        info: Message.error(
          id: "e1",
          sessionID: "s",
          agent: null,
          modelID: null,
          providerID: null,
          errorName: "aborted",
          errorMessage: "Step interrupted",
          kind: MessageErrorKind.stopped,
          time: null,
        ),
        parts: [],
      );

      expect(
        _activity(
          messages: [
            _prompt(id: "u1", at: 1000),
            stopped,
          ],
          isBusy: true,
        ),
        isA<TranscriptActivityIdle>(),
      );
      // A prompt sent after it works again.
      expect(
        _activity(
          messages: [
            _prompt(id: "u1", at: 1000),
            stopped,
          ],
          isBusy: true,
          pendingPrompts: [(promptId: "p2", acceptedAt: 9000)],
        ),
        isA<TranscriptActivityWorking>(),
      );
    });

    test("works since the latest message sent mid-turn", () {
      final activity = _activity(
        messages: [
          _prompt(id: "u1", at: 1000),
          _agent(
            id: "a1",
            parts: [_tool(status: ToolStatus.completed)],
          ),
          _prompt(id: "u2", at: 4000),
          _agent(
            id: "a2",
            parts: [_tool(status: ToolStatus.completed)],
          ),
          _prompt(id: "u3", at: 7000),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 7000));
    });

    test("keeps the opener's time while no message joins the turn", () {
      final activity = _activity(
        messages: [
          _prompt(id: "u1", at: 1000),
          _agent(
            id: "a1",
            parts: [_tool(status: ToolStatus.completed)],
          ),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 1000));
    });

    test("keeps the opener's time through automation and hidden user messages", () {
      final activity = _activity(
        messages: [
          _prompt(id: "u1", at: 1000),
          _agent(
            id: "a1",
            parts: [_tool(status: ToolStatus.completed)],
          ),
          const MessageWithParts(
            info: Message.assistant(
              id: "auto",
              sessionID: "s",
              agent: null,
              modelID: null,
              providerID: null,
              sender: MessageSender.system,
              time: MessageTime(created: 6000, completed: null),
              notice: null,
            ),
            parts: [MessagePart.text(id: "auto-text", sessionID: "s", messageID: "auto", text: "Reminder")],
          ),
          const MessageWithParts(
            info: Message.user(
              invocation: null,
              handoff: null,
              id: "hidden",
              sessionID: "s",
              agent: null,
              time: MessageTime(created: 8000, completed: null),
              promptId: null,
            ),
            parts: [],
          ),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 1000));
    });

    test("works since a Sesori notice that opened the turn, not the earlier prompt", () {
      final activity = _activity(
        messages: [
          _prompt(id: "u1", at: 1000),
          _agent(
            id: "a1",
            parts: [_tool(status: ToolStatus.completed)],
          ),
          const MessageWithParts(
            info: Message.assistant(
              id: "notice",
              sessionID: "s",
              agent: null,
              modelID: null,
              providerID: null,
              sender: MessageSender.sesori,
              time: MessageTime(created: 9000, completed: null),
              notice: null,
            ),
            parts: [MessagePart.text(id: "notice-text", sessionID: "s", messageID: "notice", text: "Allowed")],
          ),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 9000));
    });

    test("works since a follow-up sent before any loaded prompt", () {
      final activity = _activity(
        messages: [
          _agent(
            id: "a1",
            parts: [_tool(status: ToolStatus.completed)],
          ),
          _prompt(id: "u2", at: 4000),
          _agent(
            id: "a2",
            parts: [_tool(status: ToolStatus.completed)],
          ),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 4000));
    });

    test("works without a time when the latest mid-turn message carries none", () {
      final activity = _activity(
        messages: [
          _prompt(id: "u1", at: 1000),
          _agent(
            id: "a1",
            parts: [_tool(status: ToolStatus.completed)],
          ),
          _prompt(id: "u2", at: null),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", isNull));
    });

    test("works without a time when the prompt carries none", () {
      final activity = _activity(messages: [_prompt(id: "u1", at: null)], isBusy: true);

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", isNull));
    });

    test("works without a time in a headless segment", () {
      final activity = _activity(
        messages: [
          _agent(
            id: "a1",
            parts: [_tool(status: ToolStatus.completed)],
          ),
        ],
        isBusy: true,
      );

      expect(activity, isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", isNull));
    });

    test("is idle when the session is not busy", () {
      expect(_activity(messages: [_prompt(id: "u1", at: 1000)], isBusy: false), isA<TranscriptActivityIdle>());
    });

    test("is idle while a step is live, text streams or the retry row shows", () {
      final prompt = _prompt(id: "u1", at: 1000);
      expect(
        _activity(
          messages: [
            prompt,
            _agent(
              id: "a1",
              parts: [_tool(status: ToolStatus.running)],
            ),
          ],
          isBusy: true,
        ),
        isA<TranscriptActivityIdle>(),
      );
      expect(
        _activity(messages: [prompt, _streamingReply], isBusy: true, streamingText: const {"t": "Hel"}),
        isA<TranscriptActivityIdle>(),
      );
      expect(
        _activity(messages: [prompt], isBusy: true, retryErrorMessage: "Overloaded"),
        isA<TranscriptActivityIdle>(),
      );
    });

    test("keeps working while streaming text waits for its part, since nothing shows it yet", () {
      final prompt = _prompt(id: "u1", at: 1000);

      expect(
        _activity(messages: [prompt], isBusy: true, streamingText: const {"t": "Hel"}),
        isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 1000),
      );
    });

    test("gives way to a running compaction's own row, and returns once it settles", () {
      final prompt = _prompt(id: "u1", at: 1000);
      MessageWithParts compaction({required CompactionState state}) => _agent(
        id: "a1",
        parts: [MessagePart.compaction(id: "c", sessionID: "s", messageID: "a1", state: state)],
      );

      expect(
        _activity(
          messages: [
            prompt,
            compaction(state: const CompactionState.running(summary: null)),
          ],
          isBusy: true,
        ),
        isA<TranscriptActivityIdle>(),
      );
      for (final settled in [
        const CompactionState.completed(summary: null, freedTokens: null, trigger: null),
        const CompactionState.failed(reason: null),
      ]) {
        expect(
          _activity(
            messages: [
              prompt,
              compaction(state: settled),
            ],
            isBusy: true,
          ),
          isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 1000),
        );
      }
    });

    group("sub-agents", () {
      final prompt = _prompt(id: "u1", at: 1000);
      final spawned = _agent(
        id: "a1",
        at: 2000,
        parts: [
          _subAgent(id: "sa1", childId: "c1"),
          _subAgent(id: "sa2", childId: "c2"),
        ],
      );
      final children = [_child(id: "c1", createdAt: 3000), _child(id: "c2", createdAt: 4000)];
      const bothRunning = {
        "c1": SessionStatus.busy(since: null),
        "c2": SessionStatus.retry(attempt: 1, message: "", next: 0, since: null),
      };

      test("show while only sub-agents run, counted from their step's message", () {
        final activity = _activity(
          messages: [prompt, spawned],
          isBusy: true,
          children: children,
          childStatuses: bothRunning,
        );

        expect(
          activity,
          isA<TranscriptActivitySubAgents>()
              .having((a) => a.count, "count", 2)
              .having((a) => a.sinceMs, "sinceMs", 2000),
        );
      });

      test("count a resumed sub-agent from when the bridge saw it go busy, not from its older step", () {
        for (final status in const [
          SessionStatus.busy(since: 5000),
          SessionStatus.retry(attempt: 1, message: "", next: 0, since: 5000),
        ]) {
          final activity = _activity(
            messages: [prompt, spawned],
            isBusy: true,
            children: children,
            childStatuses: {"c1": status, "c2": const SessionStatus.idle()},
          );

          expect(
            activity,
            isA<TranscriptActivitySubAgents>().having((a) => a.sinceMs, "sinceMs", 5000),
            reason: "$status",
          );
        }
      });

      test("fall back to the earliest running child's own start", () {
        // No sub-agent step links either child, so each child's creation counts.
        final activity = _activity(
          messages: [prompt],
          isBusy: true,
          children: children,
          childStatuses: const {"c1": SessionStatus.idle(), "c2": SessionStatus.busy(since: null)},
        );

        expect(
          activity,
          isA<TranscriptActivitySubAgents>()
              .having((a) => a.count, "count", 1)
              .having((a) => a.sinceMs, "sinceMs", 4000),
        );
      });

      test("show without a time when no start is known", () {
        final activity = _activity(
          messages: [prompt],
          isBusy: true,
          children: [_child(id: "c1", createdAt: null)],
          childStatuses: const {"c1": SessionStatus.busy(since: null)},
        );

        expect(activity, isA<TranscriptActivitySubAgents>().having((a) => a.sinceMs, "sinceMs", isNull));
      });

      test("give way to the main agent's own work", () {
        final ownStep = _agent(
          id: "a2",
          parts: [_tool(status: ToolStatus.running)],
        );
        expect(
          _activity(messages: [prompt, spawned, ownStep], isBusy: true, children: children, childStatuses: bothRunning),
          isA<TranscriptActivityIdle>(),
        );
        const compaction = MessagePart.compaction(
          id: "c",
          sessionID: "s",
          messageID: "a2",
          state: CompactionState.running(summary: null),
        );
        final compacting = _agent(id: "a2", parts: [compaction]);
        expect(
          _activity(
            messages: [prompt, spawned, compacting],
            isBusy: true,
            children: children,
            childStatuses: bothRunning,
          ),
          isA<TranscriptActivityIdle>(),
        );
        expect(
          _activity(
            messages: [prompt, spawned, _streamingReply],
            isBusy: true,
            streamingText: const {"t": "Hel"},
            children: children,
            childStatuses: bothRunning,
          ),
          isA<TranscriptActivityIdle>(),
        );
        expect(
          _activity(
            messages: [prompt, spawned],
            isBusy: true,
            retryErrorMessage: "Overloaded",
            children: children,
            childStatuses: bothRunning,
          ),
          isA<TranscriptActivityIdle>(),
        );
      });

      test("give way while the main agent is mid-turn, as when it waits on a foreground sub-agent", () {
        // The running sub-agent steps show instead, and a prompt would wait.
        expect(
          _activity(
            messages: [prompt, spawned],
            isBusy: true,
            mainAgentRunning: true,
            children: children,
            childStatuses: bothRunning,
          ),
          isA<TranscriptActivityIdle>(),
        );
      });

      test("hide when the session is not busy", () {
        expect(
          _activity(messages: [prompt, spawned], isBusy: false, children: children, childStatuses: bothRunning),
          isA<TranscriptActivityIdle>(),
        );
      });

      test("leave Working when no sub-agent runs", () {
        expect(
          _activity(
            messages: [prompt, spawned],
            isBusy: true,
            children: children,
            childStatuses: const {"c1": SessionStatus.idle(), "c2": SessionStatus.idle()},
          ),
          isA<TranscriptActivityWorking>(),
        );
      });
    });

    group("background commands", () {
      const early = ActiveSessionBackgroundCommand(id: "b1", command: "sleep 60", startedAt: 5000, stoppable: true);
      const late = ActiveSessionBackgroundCommand(id: "b2", command: null, startedAt: 9000, stoppable: true);
      final answered = [..._finishedTurn];

      test("show once the main agent stops, timed from the earliest start", () {
        final activity = _activity(messages: answered, isBusy: true, backgroundCommands: const [late, early]);

        expect(
          activity,
          isA<TranscriptActivityBackgroundCommands>()
              .having((a) => a.commands, "commands", const [late, early])
              .having((a) => a.sinceMs, "sinceMs", 5000),
        );
      });

      test("show while the session is idle, since the bridge counts their turn done", () {
        expect(
          _activity(messages: answered, isBusy: false, backgroundCommands: const [early]),
          isA<TranscriptActivityBackgroundCommands>().having((a) => a.sinceMs, "sinceMs", 5000),
        );
      });

      test("hide while the idle main agent waits on the user", () {
        expect(
          _activity(messages: answered, isBusy: false, mainAgentRunning: true, backgroundCommands: const [early]),
          isA<TranscriptActivityIdle>(),
        );
      });

      test("give way to the main agent's wake-up turn", () {
        expect(
          _activity(messages: answered, isBusy: true, mainAgentRunning: true, backgroundCommands: const [early]),
          isA<TranscriptActivityWorking>(),
        );
      });

      test("give way to a prompt on its way", () {
        expect(
          _activity(
            messages: answered,
            isBusy: true,
            backgroundCommands: const [early],
            pendingPrompts: const [(promptId: "p2", acceptedAt: 12000)],
          ),
          isA<TranscriptActivityWorking>().having((a) => a.sinceMs, "sinceMs", 12000),
        );
      });

      test("hide for a prompt sent while the session is idle", () {
        expect(
          _activity(
            messages: answered,
            isBusy: false,
            backgroundCommands: const [early],
            pendingPrompts: const [(promptId: "p2", acceptedAt: 12000)],
          ),
          isA<TranscriptActivityIdle>(),
        );
      });
    });
  });

  test("isChildRunning holds for busy and retrying statuses only", () {
    expect(isChildRunning(status: const SessionStatus.busy(since: null)), isTrue);
    expect(isChildRunning(status: const SessionStatus.retry(attempt: 1, message: "", next: 0, since: null)), isTrue);
    expect(isChildRunning(status: const SessionStatus.idle()), isFalse);
    expect(isChildRunning(status: null), isFalse);
  });

  test("runningChildren keeps busy and retrying children", () {
    expect(
      runningChildren(
        children: [
          _child(id: "busy", createdAt: null),
          _child(id: "retry", createdAt: null),
          _child(id: "idle", createdAt: null),
          _child(id: "unknown", createdAt: null),
        ],
        childStatuses: const {
          "busy": SessionStatus.busy(since: null),
          "retry": SessionStatus.retry(attempt: 1, message: "", next: 0, since: null),
          "idle": SessionStatus.idle(),
        },
      ).map((child) => child.id),
      ["busy", "retry"],
    );
  });
}
