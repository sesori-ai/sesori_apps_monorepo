import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _builder = TranscriptBuilder();

MessageWithParts _assistant(
  String id,
  List<MessagePart> parts, {
  MessageSender sender = MessageSender.agent,
}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    sender: sender,
    time: null,
    notice: null,
  ),
  parts: parts,
);

MessageWithParts _user(String id) => MessageWithParts(
  info: Message.user(invocation: null, handoff: null, id: id, sessionID: "s", agent: null, time: null, promptId: null),
  parts: [MessagePart.text(id: "$id-text", sessionID: "s", messageID: id, text: "hi")],
);

MessageWithParts _error(String id) => MessageWithParts(
  info: Message.error(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    errorName: "E",
    errorMessage: "boom",
    time: null,
  ),
  parts: const [],
);

/// A turn that ended early, with what it streamed before it ended.
MessageWithParts _ended(String id, {required MessageErrorKind kind, required List<MessagePart> parts}) =>
    MessageWithParts(
      info: Message.error(
        id: id,
        sessionID: "s",
        agent: null,
        modelID: null,
        providerID: null,
        errorName: "E",
        errorMessage: "boom",
        kind: kind,
        time: null,
      ),
      parts: parts,
    );

MessagePart _text(String id, {String text = "words"}) =>
    MessagePart.text(id: id, sessionID: "s", messageID: "m", text: text);

MessagePart _tool(String id, {ToolStatus status = ToolStatus.completed}) => MessagePart.tool(
  id: id,
  sessionID: "s",
  messageID: "m",
  tool: "read",
  state: ToolState(status: status, title: null, shellCommand: null, output: null, error: null),
  sesoriTool: null,
  sesoriDetail: null,
);

MessagePart _thought(String id, {String text = "hmm"}) =>
    MessagePart.reasoning(id: id, sessionID: "s", messageID: "m", text: text);

MessagePart _subtask(String id, {ToolState? taskState, String? childSessionID, String description = "Explore"}) =>
    MessagePart.subtask(
      id: id,
      sessionID: "s",
      messageID: "m",
      description: description,
      taskState: taskState,
      childSessionID: childSessionID,
    );

MessagePart _stepStart(String id) => MessagePart.stepStart(id: id, sessionID: "s", messageID: "m");
MessagePart _stepFinish(String id) => MessagePart.stepFinish(id: id, sessionID: "s", messageID: "m");
MessagePart _patch(String id) => MessagePart.patch(id: id, sessionID: "s", messageID: "m");
MessagePart _file(String id) => MessagePart.file(
  id: id,
  sessionID: "s",
  messageID: "m",
  attachment: const MessageAttachment.metadata(mime: "image/png", filename: null),
);

Session _child(String id, {String? title}) => Session(
  approvalOverride: null,
  id: id,
  projectID: "p",
  directory: "/d",
  parentID: "s",
  title: title,
  time: null,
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

ToolState _taskState(ToolStatus status) =>
    ToolState(status: status, title: null, shellCommand: null, output: null, error: null);

Transcript _build(
  List<MessageWithParts> messages, {
  Map<String, String> streamingText = const {},
  List<Session> children = const [],
  Map<String, SessionStatus> childStatuses = const {},
}) => _builder.build(
  messages: messages,
  streamingText: streamingText,
  children: children,
  childStatuses: childStatuses,
);

/// A compact picture of one row: `text[a,b]` for a parts block and
/// `group(id: steps)` for a group.
List<String> _shape(Transcript transcript, String messageId) => [
  for (final block in transcript.blocksFor(messageId: messageId))
    switch (block) {
      TranscriptPartsBlock(:final parts) => "parts[${parts.map((part) => part.id).join(",")}]",
      TranscriptGroupBlock(:final id, :final steps) => "group($id: ${steps.map((step) => step.id).join(",")})",
      TranscriptAgentTalkBlock(:final id, :final lines) => "talk($id: ${lines.map((line) => line.id).join(",")})",
      TranscriptSkillShareBlock(:final id) => "share($id)",
      TranscriptOneOffTaskBlock(:final id) => "task($id)",
    },
];

/// Sesori's `message_agent` call, with its detail once it has a result.
MessagePart _messageAgent(
  String id, {
  ToolStatus status = ToolStatus.completed,
  String? to,
  SesoriWorkItemRef? workItem,
  String? preview,
  bool truncated = false,
  String? text,
}) => MessagePart.tool(
  id: id,
  sessionID: "s",
  messageID: "m",
  tool: "mcp__sesori_bridge__message_agent",
  state: ToolState(status: status, title: null, shellCommand: null, output: null, error: null),
  sesoriTool: "message_agent",
  sesoriDetail: to == null
      ? null
      : SesoriToolDetail.messageAgent(
          truncated: truncated,
          agentId: "$to-id",
          agentName: to,
          preview: preview ?? "to $to",
          workItem: workItem,
          messageId: "msg-1",
          text: text,
        ),
);

/// An agent's messages to Sesori, as the bridge's notice row.
MessageWithParts _agentNotice(
  String id, {
  required String agent,
  required List<String> texts,
  SesoriMessageDirection direction = SesoriMessageDirection.toSesori,
}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.sesori,
    time: null,
    notice: SesoriNotice.agentMessage(
      messageIds: [for (final (index, _) in texts.indexed) "$id-$index"],
      agentId: "$agent-id",
      agentName: agent,
      direction: direction,
    ),
  ),
  parts: [_text("$id-text", text: texts.join("\n\n---\n\n"))],
);

TranscriptAgentTalkBlock _onlyTalk(Transcript transcript, String messageId) =>
    transcript.blocksFor(messageId: messageId).whereType<TranscriptAgentTalkBlock>().single;

TranscriptGroupBlock _onlyGroup(Transcript transcript, String messageId) =>
    transcript.blocksFor(messageId: messageId).whereType<TranscriptGroupBlock>().single;

void main() {
  group("TranscriptBuilder grouping", () {
    test("consecutive tools, thinking and steps form one group", () {
      final transcript = _build([
        _assistant("m1", [_stepStart("s1"), _thought("r1"), _tool("t1"), _tool("t2"), _stepFinish("f1")]),
      ]);

      expect(_shape(transcript, "m1"), ["group(r1: r1,t1,t2)"]);
    });

    test("a group ends at every piece of text", () {
      final transcript = _build([
        _assistant("m1", [_tool("t1"), _text("x1"), _tool("t2"), _tool("t3"), _text("x2")]),
      ]);

      expect(_shape(transcript, "m1"), ["group(t1: t1)", "parts[x1]", "group(t2: t2,t3)", "parts[x2]"]);
    });

    test("a group spans agent messages and sits in the row it started in", () {
      final transcript = _build([
        _assistant("m1", [_text("x1"), _tool("t1")]),
        _assistant("m2", [_stepStart("s2"), _tool("t2")]),
        _assistant("m3", [_tool("t3"), _text("x3")]),
      ]);

      expect(_shape(transcript, "m1"), ["parts[x1]", "group(t1: t1,t2,t3)"]);
      expect(_shape(transcript, "m2"), isEmpty);
      expect(_shape(transcript, "m3"), ["parts[x3]"]);
    });

    test("user and error messages end a group", () {
      final transcript = _build([
        _assistant("m1", [_tool("t1")]),
        _user("u1"),
        _assistant("m2", [_tool("t2")]),
        _error("e1"),
        _assistant("m3", [_tool("t3")]),
      ]);

      expect(_shape(transcript, "m1"), ["group(t1: t1)"]);
      expect(_shape(transcript, "m2"), ["group(t2: t2)"]);
      expect(_shape(transcript, "m3"), ["group(t3: t3)"]);
      expect(transcript.blocksByMessageId.containsKey("u1"), isFalse);
    });

    group("a turn that ended early keeps what it streamed", () {
      for (final kind in MessageErrorKind.values) {
        test("${kind.name}: an OpenCode turn's last step message, live and after a reload", () {
          // OpenCode ends the turn on its last step message: earlier steps sit
          // in their own messages, and the ended one carries its thinking and
          // text. Live, the text may still be streaming.
          for (final streamingText in [
            const <String, String>{},
            {"x2": "half a sent"},
          ]) {
            final transcript = _build(
              [
                _user("u1"),
                _assistant("m1", [_stepStart("s1"), _tool("t1"), _stepFinish("f1")]),
                _ended("e1", kind: kind, parts: [_stepStart("s2"), _thought("r2"), _text("x2")]),
              ],
              streamingText: streamingText,
            );

            expect(_shape(transcript, "m1"), ["group(t1: t1,r2)"]);
            expect(_shape(transcript, "e1"), ["parts[x2]"]);
          }
        });

        test("${kind.name}: a Pi turn's one message, live and after a reload", () {
          // Pi keeps the whole turn in one message: its text, then the tool it
          // was running, which the bridge closes as failed.
          for (final streamingText in [
            const <String, String>{},
            {"x1": "half a sent"},
          ]) {
            final transcript = _build(
              [
                _user("u1"),
                _ended(
                  "e1",
                  kind: kind,
                  parts: [
                    _text("x1"),
                    _tool("t1", status: ToolStatus.error),
                  ],
                ),
              ],
              streamingText: streamingText,
            );

            expect(_shape(transcript, "e1"), ["parts[x1]", "group(t1: t1)"]);
            expect(_onlyGroup(transcript, "e1").steps.single.status, TranscriptStepStatus.failed);
            expect(transcript.endsInOpenGroup, isFalse);
          }
        });
      }

      test("steps after an ended turn start a group of their own", () {
        final transcript = _build([
          _ended("e1", kind: MessageErrorKind.failure, parts: [_tool("t1")]),
          _assistant("m2", [_tool("t2")]),
        ]);

        expect(_shape(transcript, "e1"), ["group(t1: t1)"]);
        expect(_shape(transcript, "m2"), ["group(t2: t2)"]);
      });
    });

    test("automation messages group only their own steps", () {
      final transcript = _build([
        _assistant("m1", [_tool("t1")]),
        _assistant("a1", [_tool("t2")], sender: MessageSender.system),
        _assistant("m2", [_tool("t3")]),
      ]);

      expect(_shape(transcript, "m1"), ["group(t1: t1)"]);
      expect(_shape(transcript, "a1"), ["group(t2: t2)"]);
      expect(_shape(transcript, "m2"), ["group(t3: t3)"]);
    });

    test("hidden parts never end a group", () {
      final transcript = _build([
        _assistant("m1", [_tool("t1"), _patch("p1"), _text("empty", text: ""), _thought("r0", text: ""), _tool("t2")]),
      ]);

      expect(_shape(transcript, "m1"), ["group(t1: t1,t2)"]);
    });

    test("line breaks alone and a file without its data take no row", () {
      const file = MessagePart.file(id: "f1", sessionID: "s", messageID: "m");
      for (final part in [_text("breaks", text: "\n\n \n"), file]) {
        final transcript = _build([
          _assistant("m1", [part]),
        ]);

        expect(_shape(transcript, "m1"), isEmpty);
      }
    });

    test("hidden parts keep the attachment runs of a parts block apart", () {
      final transcript = _build([
        _assistant("m1", [_file("f1"), _patch("p1"), _file("f2")]),
      ]);

      expect(_shape(transcript, "m1"), ["parts[f1,p1,f2]"]);
    });

    test("files, agent switches and retries end a group like text", () {
      final transcript = _build([
        _assistant("m1", [
          _tool("t1"),
          _file("f1"),
          _tool("t2"),
          const MessagePart.agent(id: "a1", sessionID: "s", messageID: "m", agentName: "plan"),
          _tool("t3"),
          const MessagePart.retry(id: "y1", sessionID: "s", messageID: "m", attempt: 2, retryError: "rate"),
        ]),
      ]);

      expect(_shape(transcript, "m1"), [
        "group(t1: t1)",
        "parts[f1]",
        "group(t2: t2)",
        "parts[a1]",
        "group(t3: t3)",
        "parts[y1]",
      ]);
    });

    test("streaming text ends a group even while it is still empty", () {
      final transcript = _build(
        [
          _assistant("m1", [_tool("t1"), _text("x1", text: ""), _tool("t2")]),
        ],
        streamingText: {"x1": ""},
      );

      expect(_shape(transcript, "m1"), ["group(t1: t1)", "parts[x1]", "group(t2: t2)"]);
    });

    test("a message with no parts has an empty row", () {
      final transcript = _build([_assistant("m1", const [])]);

      expect(transcript.blocksFor(messageId: "m1"), isEmpty);
      expect(transcript.blocksFor(messageId: "missing"), isEmpty);
    });
  });

  group("TranscriptBuilder agent talk", () {
    test("Sesori's messages and its agents' replies fold into one talk", () {
      final transcript = _build([
        _assistant("m1", [
          _text("x1"),
          _messageAgent("a1", to: "SEO"),
          _thought("r1"),
          _messageAgent("a2", to: "Billing"),
        ]),
        _agentNotice("n1", agent: "SEO", texts: ["Done.", "Also this."]),
        _agentNotice("n2", agent: "Billing", texts: ["Paid."]),
        _assistant("m2", [_messageAgent("a3", to: "SEO"), _text("x2")]),
      ]);

      expect(_shape(transcript, "m1"), ["parts[x1]", "talk(a1: a1,a2,n1-0,n1-1,n2-0,a3)", "group(r1: r1)"]);
      expect(_shape(transcript, "n1"), isEmpty);
      expect(_shape(transcript, "n2"), isEmpty);
      expect(_shape(transcript, "m2"), ["parts[x2]"]);
      final talk = _onlyTalk(transcript, "m1");
      expect(talk.lines[2], isA<AgentTalkFromAgent>().having((line) => line.text, "text", "Done."));
      expect(
        talk.lines.first,
        isA<AgentTalkFromSesori>().having((line) => line.message, "message", (
          agentId: "SEO-id",
          agentName: "SEO",
          text: "to SEO",
        )),
      );
      expect(transcript.endsInOpenGroup, isFalse);
    });

    test("an agent's reply starts a talk in its own row and stays open", () {
      final transcript = _build([
        _assistant("m1", [_tool("t1")]),
        _agentNotice("n1", agent: "SEO", texts: ["Done."]),
        _assistant("m2", [_thought("r2"), _messageAgent("a2", status: ToolStatus.running)]),
      ]);

      expect(_shape(transcript, "m1"), ["group(t1: t1)"]);
      expect(_shape(transcript, "n1"), ["talk(n1: n1-0,a2)", "group(r2: r2)"]);
      expect(
        _onlyTalk(transcript, "n1").lines.last,
        isA<AgentTalkFromSesori>()
            .having((line) => line.message, "message", isNull)
            .having((line) => line.status, "status", TranscriptStepStatus.running),
      );
      expect(transcript.endsInOpenGroup, isTrue);
      // The running call is the live step, so no generic Working row joins it.
      expect(transcript.liveStep?.id, "a2");
    });

    test("a user message or another Sesori row ends the talk", () {
      final transcript = _build([
        _agentNotice("n1", agent: "SEO", texts: ["Done."]),
        _user("u1"),
        _agentNotice("n2", agent: "SEO", texts: ["More."]),
        _assistant("c1", [_text("x1")], sender: MessageSender.sesori),
        _agentNotice("n3", agent: "SEO", texts: ["Again."]),
      ]);

      expect(_shape(transcript, "n1"), ["talk(n1: n1-0)"]);
      expect(_shape(transcript, "n2"), ["talk(n2: n2-0)"]);
      expect(_shape(transcript, "n3"), ["talk(n3: n3-0)"]);
    });

    test("a summary whose pieces do not match its messages is one line", () {
      final notice = _agentNotice("n1", agent: "SEO", texts: ["One.", "Two."]);
      final transcript = _build([
        MessageWithParts(
          info: notice.info,
          parts: [_text("n1-text", text: "One and two.")],
        ),
      ]);

      expect(
        _onlyTalk(transcript, "n1").lines.single,
        isA<AgentTalkFromAgent>().having((line) => line.id, "id", "n1").having((l) => l.text, "text", "One and two."),
      );
    });

    test("Sesori's messages in an agent's chat read as Sesori's lines", () {
      final transcript = _build([
        _agentNotice("n1", agent: "SEO", texts: ["Audit pricing."], direction: SesoriMessageDirection.toAgent),
      ]);

      expect(
        _onlyTalk(transcript, "n1").lines.single,
        isA<AgentTalkFromSesori>().having((line) => line.message?.text, "text", "Audit pricing."),
      );
    });

    test("each message's reply is the next one the other way with the same agent, across talks", () {
      final transcript = _build([
        _assistant("m1", [
          _messageAgent("a1", to: "SEO"),
          _messageAgent("a2", to: "Billing"),
          _messageAgent("a3", to: "SEO"),
          _text("x1"),
        ]),
        _agentNotice("n1", agent: "SEO", texts: ["Done.", "Also this."]),
        _assistant("m2", [_messageAgent("a4", status: ToolStatus.error, to: "SEO"), _messageAgent("a5", to: "SEO")]),
      ]);

      final asked = _onlyTalk(transcript, "m1");
      final answered = _onlyTalk(transcript, "n1");
      String? replyTo(TranscriptAgentTalkBlock talk, String id) => talk.repliesByLineId[id]?.id;
      // Both messages to SEO get its first reply; Billing never answered.
      expect(replyTo(asked, "a1"), "n1-0");
      expect(replyTo(asked, "a3"), "n1-0");
      expect(replyTo(asked, "a2"), isNull);
      // SEO's messages get Sesori's next sent message, not the failed one.
      expect(replyTo(answered, "n1-0"), "a5");
      expect(replyTo(answered, "n1-1"), "a5");
      expect(replyTo(answered, "a4"), isNull);
      expect(replyTo(answered, "a5"), isNull);
    });

    test("a line carries its message's creation time", () {
      final notice = _agentNotice("n1", agent: "SEO", texts: ["Done."]);
      final transcript = _build([
        MessageWithParts(
          info: switch (notice.info) {
            final MessageAssistant info => info.copyWith(time: const MessageTime(created: 42, completed: null)),
            final info => info,
          },
          parts: notice.parts,
        ),
      ]);

      expect(_onlyTalk(transcript, "n1").lines.single.sentAt, 42);
    });

    test("Sesori's message carries the work item it handed over, and only that one", () {
      const item = SesoriWorkItemRef(id: "w1", name: "Pricing titles");
      final transcript = _build([
        _assistant("m1", [_messageAgent("a1", to: "SEO", workItem: item), _messageAgent("a2", to: "SEO")]),
      ]);

      expect(
        [for (final line in _onlyTalk(transcript, "m1").lines) (line as AgentTalkFromSesori).workItem],
        [
          item,
          null,
        ],
      );
    });

    test("Sesori's message is a preview exactly when the bridge says it cut it", () {
      final transcript = _build([
        _assistant("m1", [
          _messageAgent("a1", to: "SEO", preview: "a" * 50, truncated: true),
          _messageAgent("a2", to: "SEO", preview: "a" * 200, truncated: false),
        ]),
      ]);

      expect(
        [for (final line in _onlyTalk(transcript, "m1").lines) (line as AgentTalkFromSesori).isPreview],
        [
          true,
          false,
        ],
      );
    });

    test("Sesori's message reads the whole text when the bridge sent it, and is no preview then", () {
      final whole = "a" * 600;
      final transcript = _build([
        _assistant("m1", [_messageAgent("a1", to: "SEO", preview: "a" * 200, text: whole)]),
      ]);

      final line = _onlyTalk(transcript, "m1").lines.single as AgentTalkFromSesori;
      expect(line.message?.text, whole);
      expect(line.isPreview, isFalse);
    });

    test("a shared skill is a block of its own that ends the talk", () {
      final share = MessagePart.tool(
        id: "s1",
        sessionID: "s",
        messageID: "m",
        tool: "mcp__sesori_bridge__share_skill",
        state: _taskState(ToolStatus.completed),
        sesoriTool: "share_skill",
        sesoriDetail: const SesoriToolDetail.shareSkill(skillId: "deploy", name: "Deploy"),
      );
      final transcript = _build([
        _assistant("m1", [_messageAgent("a1", to: "SEO"), share, _tool("t1")]),
      ]);

      expect(_shape(transcript, "m1"), ["talk(a1: a1)", "share(s1)", "group(t1: t1)"]);
    });

    test("a started one-off task stands on its own, and stays a step without its detail", () {
      MessagePart start(String id, {required SesoriToolDetail? detail}) => MessagePart.tool(
        id: id,
        sessionID: "s",
        messageID: "m",
        tool: "mcp__sesori_bridge__start_one_off_task",
        state: _taskState(ToolStatus.completed),
        sesoriTool: "start_one_off_task",
        sesoriDetail: detail,
      );
      final transcript = _build([
        _assistant("m1", [
          _tool("t1"),
          start(
            "s1",
            detail: const SesoriToolDetail.startedOneOffTask(
              sessionId: "task",
              projectId: "/proj",
              name: "Second look",
              harnessName: "Codex",
            ),
          ),
          start("s2", detail: null),
        ]),
      ]);

      expect(_shape(transcript, "m1"), ["group(t1: t1)", "task(s1)", "group(s2: s2)"]);
    });
  });

  group("TranscriptBuilder step status", () {
    test("maps tool states, counting cancelled and unknown as finished", () {
      final transcript = _build([
        _assistant("m1", [
          for (final status in ToolStatus.values) _tool(status.name, status: status),
        ]),
      ]);

      final statuses = {for (final step in _onlyGroup(transcript, "m1").steps) step.id: step.status};
      expect(statuses, {
        "pending": TranscriptStepStatus.running,
        "running": TranscriptStepStatus.running,
        "completed": TranscriptStepStatus.finished,
        "error": TranscriptStepStatus.failed,
        "cancelled": TranscriptStepStatus.finished,
        "unknown": TranscriptStepStatus.finished,
      });
    });

    test("streaming thinking runs and carries the streamed text", () {
      final transcript = _build(
        [
          _assistant("m1", [_thought("r1", text: ""), _thought("r2", text: "done thinking")]),
        ],
        streamingText: {"r1": "latest words"},
      );

      final steps = _onlyGroup(transcript, "m1").steps.cast<TranscriptThinkingStep>();
      expect(
        [for (final step in steps) (step.text, step.status)],
        [
          ("latest words", TranscriptStepStatus.running),
          ("done thinking", TranscriptStepStatus.finished),
        ],
      );
    });

    test("a sub-agent's own lifecycle is authoritative", () {
      final transcript = _build(
        [
          _assistant("m1", [_subtask("k1", taskState: _taskState(ToolStatus.error), childSessionID: "c1")]),
        ],
        children: [_child("c1")],
        childStatuses: {"c1": const SessionStatus.busy(since: null)},
      );

      final step = _onlyGroup(transcript, "m1").steps.single as TranscriptSubAgentStep;
      expect(step.status, TranscriptStepStatus.failed);
      expect(step.childSession?.id, "c1");
    });

    test("without a lifecycle a sub-agent follows its child session", () {
      final transcript = _build(
        [
          _assistant("m1", [
            _subtask("k1", childSessionID: "c1"),
            _subtask("k2", childSessionID: "c2"),
            _subtask("k3", childSessionID: "c3"),
            _subtask("k4", childSessionID: "missing"),
          ]),
        ],
        children: [_child("c1"), _child("c2"), _child("c3")],
        childStatuses: {"c1": const SessionStatus.busy(since: null), "c2": const SessionStatus.idle()},
      );

      final statuses = {for (final step in _onlyGroup(transcript, "m1").steps) step.id: step.status};
      expect(statuses, {
        "k1": TranscriptStepStatus.running,
        "k2": TranscriptStepStatus.finished,
        "k3": TranscriptStepStatus.finished,
        "k4": TranscriptStepStatus.finished,
      });
    });

    test("finished and running steps split in order", () {
      final transcript = _build([
        _assistant("m1", [
          _tool("t1"),
          _tool("t2", status: ToolStatus.running),
          _tool("t3", status: ToolStatus.error),
        ]),
      ]);

      final group = _onlyGroup(transcript, "m1");
      expect(group.finishedSteps.map((step) => step.id), ["t1", "t3"]);
      expect(group.runningSteps.map((step) => step.id), ["t2"]);
    });

    test("the live step is the newest running step", () {
      final transcript = _build([
        _assistant("m1", [_tool("t1", status: ToolStatus.running), _text("x1")]),
        _assistant("m2", [_tool("t2", status: ToolStatus.running), _tool("t3")]),
      ]);

      expect(transcript.liveStep?.id, "t2");
      expect(
        _build([
          _assistant("m1", [_tool("t1")]),
        ]).liveStep,
        isNull,
      );
    });
  });

  group("TranscriptBuilder summary", () {
    test("every finished thinking block, tool call and sub-agent counts as one step, failed ones included", () {
      final transcript = _build(
        [
          _assistant("m1", [
            _tool("t1"),
            _thought("r1"),
            _tool("t2", status: ToolStatus.error),
            _subtask("k1", taskState: _taskState(ToolStatus.completed), childSessionID: null),
            _thought("r2"),
            _tool("t3", status: ToolStatus.cancelled),
          ]),
        ],
      );

      expect(_onlyGroup(transcript, "m1").finishedSteps.map((step) => step.id), ["t1", "r1", "t2", "k1", "r2", "t3"]);
    });

    test("a lone finished step counts as one step", () {
      final transcript = _build([
        _assistant("m1", [_tool("t1")]),
      ]);

      expect(_onlyGroup(transcript, "m1").finishedSteps, hasLength(1));
    });

    test("running steps are not counted until they finish", () {
      final transcript = _build(
        [
          _assistant("m1", [_thought("r1"), _tool("t1", status: ToolStatus.running)]),
        ],
        streamingText: {"r1": "still"},
      );

      expect(_onlyGroup(transcript, "m1").finishedSteps, isEmpty);
    });
  });

  group("TranscriptBuilder.childSessionFor", () {
    MessagePartSubtask subtask({String? childSessionID, String description = "", String prompt = ""}) =>
        MessagePart.subtask(
          id: "k",
          sessionID: "s",
          messageID: "m",
          description: description,
          prompt: prompt,
          taskState: null,
          childSessionID: childSessionID,
        ) as MessagePartSubtask;

    test("a named child is matched by id only", () {
      final children = [_child("c1", title: "Explore"), _child("c2")];

      expect(
        _builder
            .childSessionFor(
              part: subtask(childSessionID: "c2"),
              children: children,
            )
            ?.id,
        "c2",
      );
      expect(
        _builder.childSessionFor(
          part: subtask(childSessionID: "c9", description: "Explore"),
          children: children,
        ),
        isNull,
      );
    });

    test("an unnamed child falls back to the only child, then to its title", () {
      expect(_builder.childSessionFor(part: subtask(), children: [_child("only")])?.id, "only");
      expect(_builder.childSessionFor(part: subtask(), children: const []), isNull);

      final children = [_child("a", title: "Fix the tests"), _child("b", title: "Explore the repo")];
      expect(
        _builder
            .childSessionFor(
              part: subtask(description: "Explore the repo"),
              children: children,
            )
            ?.id,
        "b",
      );
      expect(
        _builder
            .childSessionFor(
              part: subtask(description: "explore THE repo"),
              children: children,
            )
            ?.id,
        "b",
      );
      expect(
        _builder
            .childSessionFor(
              part: subtask(prompt: "Fix the tests now"),
              children: children,
            )
            ?.id,
        "a",
      );
      expect(_builder.childSessionFor(part: subtask(), children: children), isNull);
      expect(
        _builder.childSessionFor(
          part: subtask(description: "Deploy"),
          children: children,
        ),
        isNull,
      );
    });
  });
}
