import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

MessageWithParts _prompt({required String id}) => MessageWithParts(
  info: Message.user(invocation: null, handoff: null, id: id, sessionID: "s", agent: null, time: null, promptId: null),
  parts: [MessagePart.text(id: "$id-text", sessionID: "s", messageID: id, text: "Fix the build")],
);

/// A user message the list hides: no text and no known file.
MessageWithParts _hiddenUser({required String id}) => MessageWithParts(
  info: Message.user(invocation: null, handoff: null, id: id, sessionID: "s", agent: null, time: null, promptId: null),
  parts: const [],
);

MessageWithParts _agent({
  required String id,
  required List<MessagePart> parts,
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

MessageWithParts _automation({required String id, required List<MessagePart> parts}) =>
    _agent(id: id, parts: parts, sender: MessageSender.system);

MessageWithParts _error({required String id}) => MessageWithParts(
  info: Message.error(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    errorName: "E",
    errorMessage: "Rate limited",
    time: null,
  ),
  parts: const [],
);

MessagePart _text({String text = "Done."}) => MessagePart.text(id: "text", sessionID: "s", messageID: "m", text: text);
MessagePart _thought() => const MessagePart.reasoning(id: "thought", sessionID: "s", messageID: "m", text: "Hmm");
MessagePart _stepStart() => const MessagePart.stepStart(id: "start", sessionID: "s", messageID: "m");
MessagePart _file() => const MessagePart.file(
  id: "file",
  sessionID: "s",
  messageID: "m",
  attachment: MessageAttachment.metadata(mime: "image/png", filename: null),
);
MessagePart _tool({ToolStatus status = ToolStatus.completed}) => MessagePart.tool(
  id: "tool",
  sessionID: "s",
  messageID: "m",
  tool: "read",
  state: _state(status: status),
  sesoriTool: null,
  sesoriDetail: null,
);
MessagePart _subAgent({required ToolStatus? status}) => MessagePart.subtask(
  id: "sub",
  sessionID: "s",
  messageID: "m",
  taskState: status == null ? null : _state(status: status),
  childSessionID: null,
);
ToolState _state({required ToolStatus status}) =>
    ToolState(status: status, title: null, shellCommand: null, output: null, error: null);

TranscriptTurns _turns({required List<MessageWithParts> messages, bool hasOlderMessages = false}) =>
    const TranscriptTurnBuilder().build(
      messages: messages,
      hasOlderMessages: hasOlderMessages,
      turnEndMessageIds: const {},
    );

String _kind({required TranscriptTurn turn}) => switch (turn) {
  TranscriptPromptTurn() => "prompt",
  TranscriptPartialTurn() => "partial",
  TranscriptPreamble() => "preamble",
};

/// `prompt(u1,a1)`, `partial(a1)` or `preamble(x1)` per turn, oldest first.
List<String> _shape({required TranscriptTurns turns}) => [
  for (final turn in turns.turns) "${_kind(turn: turn)}(${turn.messageIds.join(",")})",
];

/// Each turn by kind and message positions, so builds over the same messages
/// under other ids compare equal.
List<String> _byPosition({required List<MessageWithParts> messages}) {
  final positionById = {for (final (index, message) in messages.indexed) message.info.id: index};
  return [
    for (final turn in _turns(messages: messages).turns)
      "${_kind(turn: turn)}${[for (final id in turn.messageIds) positionById[id]]}",
  ];
}

void main() {
  group("TranscriptTurns edit points", () {
    final turns = _turns(
      messages: [
        _prompt(id: "u1"),
        _agent(id: "a1", parts: [_text()]),
        _prompt(id: "u2"),
        _prompt(id: "u3"),
      ],
    );
    const bubble = PromptTurnShape.bubble();

    test("a turn's opener can be edited, a follow-up and a command cannot", () {
      expect(turns.editRefusal(messageId: "u1", shape: bubble), isNull);
      expect(turns.editRefusal(messageId: "u2", shape: bubble), isNull);
      expect(turns.editRefusal(messageId: "u3", shape: bubble), MessageEditRefusal.sentMidTurn);
      expect(
        turns.editRefusal(
          messageId: "u1",
          shape: const PromptTurnShape.invocation(name: "review", source: CommandSource.command, arguments: null),
        ),
        MessageEditRefusal.command,
      );
    });

    test("a message before the first loaded prompt is no edit point", () {
      final partial = _turns(
        messages: [
          _hiddenUser(id: "h1"),
          _agent(id: "a0", parts: [_text()]),
          _prompt(id: "u1"),
        ],
        hasOlderMessages: true,
      );
      expect(partial.editRefusal(messageId: "a0", shape: bubble), MessageEditRefusal.sentMidTurn);
    });

    test("only the newest turn's messages are in it", () {
      expect(turns.inNewestTurn(messageId: "u1"), isFalse);
      expect(turns.inNewestTurn(messageId: "u2"), isTrue);
      expect(turns.inNewestTurn(messageId: "u3"), isTrue);
    });
  });

  group("TranscriptTurns fork points", () {
    final turns = _turns(
      messages: [
        _prompt(id: "u1"),
        _agent(id: "a1", parts: [_tool()]),
        _agent(id: "a2", parts: [_text()]),
        _automation(id: "x1", parts: [_text()]),
        _prompt(id: "u2"),
        _agent(id: "a3", parts: [_stepStart()]),
        _prompt(id: "u3"),
        _agent(id: "a4", parts: [_text()]),
      ],
    );

    test("a turn's opener forks before it, a follow-up after it", () {
      expect(
        turns.userMessageForkPoint(messageId: "u1", working: false),
        const ForkPoint.beforeMessage(messageId: "u1"),
      );
      expect(
        turns.userMessageForkPoint(messageId: "u3", working: false),
        const ForkPoint.afterMessage(messageId: "u3"),
      );
    });

    test("only a finished turn's last agent reply forks, after it", () {
      expect(turns.replyForkPoint(messageId: "a1", working: false), isNull);
      expect(turns.replyForkPoint(messageId: "a2", working: false), const ForkPoint.afterMessage(messageId: "a2"));
      expect(turns.replyForkPoint(messageId: "x1", working: false), isNull);
      expect(turns.replyForkPoint(messageId: "a4", working: false), const ForkPoint.afterMessage(messageId: "a4"));
    });

    test("the running turn offers no fork, earlier turns still do", () {
      expect(turns.userMessageForkPoint(messageId: "u2", working: true), isNull);
      expect(turns.replyForkPoint(messageId: "a4", working: true), isNull);
      expect(
        turns.userMessageForkPoint(messageId: "u1", working: true),
        const ForkPoint.beforeMessage(messageId: "u1"),
      );
      expect(turns.replyForkPoint(messageId: "a2", working: true), const ForkPoint.afterMessage(messageId: "a2"));
    });
  });

  group("TranscriptTurnBuilder follow-up rule", () {
    test("the first loaded message opens a turn when it is a prompt", () {
      final turns = _turns(
        messages: [
          _prompt(id: "u1"),
          _agent(id: "a1", parts: [_text()]),
        ],
      );

      expect(_shape(turns: turns), ["prompt(u1,a1)"]);
    });

    test("a prompt still waiting for output takes the next messages as follow-ups", () {
      final turns = _turns(
        messages: [
          _prompt(id: "u1"),
          _agent(id: "a1", parts: [_text()]),
          _prompt(id: "u2"),
          _prompt(id: "u3"),
          _agent(id: "a2", parts: [_stepStart()]),
          _prompt(id: "u4"),
        ],
      );

      expect(_shape(turns: turns), ["prompt(u1,a1)", "prompt(u2,u3,a2,u4)"]);
    });

    test("output that ends mid-step keeps the turn open for a follow-up", () {
      final endings = {
        "pending tool": _tool(status: ToolStatus.pending),
        "running tool": _tool(status: ToolStatus.running),
        "completed tool": _tool(),
        "running sub-agent": _subAgent(status: ToolStatus.running),
        "completed sub-agent": _subAgent(status: ToolStatus.completed),
        "sub-agent without a lifecycle": _subAgent(status: null),
      };
      for (final MapEntry(key: ending, value: part) in endings.entries) {
        final turns = _turns(
          messages: [
            _prompt(id: "u1"),
            _agent(id: "a1", parts: [_text(), part]),
            _prompt(id: "u2"),
          ],
        );

        expect(_shape(turns: turns), ["prompt(u1,a1,u2)"], reason: ending);
      }
    });

    test("output that ends in an answer or a stop makes the next message a new prompt", () {
      final endings = {
        "text": _text(),
        "reasoning": _thought(),
        "a file": _file(),
        "a failed tool": _tool(status: ToolStatus.error),
        "a cancelled tool": _tool(status: ToolStatus.cancelled),
        "a tool status this app does not know": _tool(status: ToolStatus.unknown),
        "a failed sub-agent": _subAgent(status: ToolStatus.error),
        "a cancelled sub-agent": _subAgent(status: ToolStatus.cancelled),
      };
      for (final MapEntry(key: ending, value: part) in endings.entries) {
        final turns = _turns(
          messages: [
            _prompt(id: "u1"),
            _agent(id: "a1", parts: [_tool(), part]),
            _prompt(id: "u2"),
          ],
        );

        expect(_shape(turns: turns), ["prompt(u1,a1)", "prompt(u2)"], reason: ending);
      }
      final afterError = _turns(
        messages: [
          _prompt(id: "u1"),
          _agent(id: "a1", parts: [_tool()]),
          _error(id: "e1"),
          _prompt(id: "u2"),
        ],
      );

      expect(_shape(turns: afterError), ["prompt(u1,a1,e1)", "prompt(u2)"], reason: "an error message");
    });

    test("the latest output is the last part that shows any, even in an earlier message", () {
      final turns = _turns(
        messages: [
          _prompt(id: "u1"),
          _agent(
            id: "a1",
            parts: [
              _text(),
              _tool(),
              _text(text: ""),
              _stepStart(),
            ],
          ),
          _agent(id: "a2", parts: [_stepStart()]),
          _prompt(id: "u2"),
        ],
      );

      expect(_shape(turns: turns), ["prompt(u1,a1,a2,u2)"]);
    });

    test("hidden user messages neither join a turn nor open one", () {
      final turns = _turns(
        messages: [
          _hiddenUser(id: "h1"),
          _prompt(id: "u1"),
          _agent(id: "a1", parts: [_text()]),
          _hiddenUser(id: "h2"),
          _agent(id: "a2", parts: [_text()]),
        ],
      );

      expect(_shape(turns: turns), ["prompt(u1,a1,a2)"]);
      expect(turns.turnIndexByMessageId.keys, isNot(contains("h2")));
    });
  });

  group("TranscriptTurnBuilder automation", () {
    test("automation joins the turn it runs in and never opens one", () {
      final turns = _turns(
        messages: [
          _prompt(id: "u1"),
          _agent(id: "a1", parts: [_tool()]),
          _automation(
            id: "x1",
            parts: [_text(text: "Task finished")],
          ),
          _agent(id: "a2", parts: [_text()]),
          _automation(
            id: "x2",
            parts: [_text(text: "A peer says hi")],
          ),
        ],
      );

      expect(_shape(turns: turns), ["prompt(u1,a1,x1,a2,x2)"]);
    });

    test("a user message looks past automation to the agent's latest output", () {
      final afterStep = _turns(
        messages: [
          _prompt(id: "u1"),
          _agent(id: "a1", parts: [_tool()]),
          _automation(id: "x1", parts: [_text()]),
          _prompt(id: "u2"),
        ],
      );
      final afterAnswer = _turns(
        messages: [
          _prompt(id: "u1"),
          _agent(id: "a1", parts: [_text()]),
          _automation(id: "x1", parts: [_tool()]),
          _prompt(id: "u2"),
        ],
      );

      expect(_shape(turns: afterStep), ["prompt(u1,a1,x1,u2)"]);
      expect(_shape(turns: afterAnswer), ["prompt(u1,a1,x1)", "prompt(u2)"]);
    });

    test("automation before the first prompt forms a headless segment", () {
      final messages = [
        _automation(id: "x1", parts: [_text()]),
        _prompt(id: "u1"),
        _agent(id: "a1", parts: [_text()]),
      ];

      expect(_shape(turns: _turns(messages: messages)), ["preamble(x1)", "prompt(u1,a1)"]);
      expect(_shape(turns: _turns(messages: messages, hasOlderMessages: true)), ["partial(x1)", "prompt(u1,a1)"]);
    });
  });

  group("TranscriptTurnBuilder loaded pages", () {
    test("the oldest turn is partial while its prompt is on an unloaded page", () {
      final turns = _turns(
        messages: [
          _agent(id: "a1", parts: [_tool()]),
          _prompt(id: "u2"),
          _agent(id: "a2", parts: [_text()]),
          _prompt(id: "u3"),
        ],
        hasOlderMessages: true,
      );

      expect(_shape(turns: turns), ["partial(a1,u2,a2)", "prompt(u3)"]);
    });

    test("an older page joins the partial turn to its prompt and leaves later turns alone", () {
      final older = [
        _prompt(id: "u1"),
        _agent(id: "a1", parts: [_tool()]),
      ];
      final newer = [
        _agent(id: "a2", parts: [_text()]),
        _prompt(id: "u3"),
        _agent(id: "a3", parts: [_text()]),
      ];

      expect(_shape(turns: _turns(messages: newer, hasOlderMessages: true)), ["partial(a2)", "prompt(u3,a3)"]);
      expect(_shape(turns: _turns(messages: [...older, ...newer])), ["prompt(u1,a1,a2)", "prompt(u3,a3)"]);
    });
  });

  group("TranscriptTurns", () {
    final messages = [
      _automation(id: "x1", parts: [_text()]),
      _prompt(id: "u1"),
      _agent(id: "a1", parts: [_tool()]),
      _prompt(id: "u2"),
      _agent(id: "a2", parts: [_thought(), _text()]),
      _prompt(id: "u3"),
      _error(id: "e1"),
    ];

    test("maps each rendered message to its turn", () {
      final turns = _turns(messages: messages);

      expect(turns.turnIndexByMessageId, {"x1": 0, "u1": 1, "a1": 1, "u2": 1, "a2": 1, "u3": 2, "e1": 2});
      expect(turns.turns[1].messageIds, ["u1", "a1", "u2", "a2"]);
    });

    test("the same messages split the same way, whatever their ids", () {
      // A re-import can hand the same messages back under new ids.
      final reimported = [
        for (final (index, message) in messages.indexed)
          message.copyWith(
            info: message.info.copyWith(id: "h$index"),
            parts: [for (final part in message.parts) part.copyWith(id: "h$index-${part.id}", messageID: "h$index")],
          ),
      ];

      expect(_byPosition(messages: messages), ["preamble[0]", "prompt[1, 2, 3, 4]", "prompt[5, 6]"]);
      expect(_byPosition(messages: reimported), _byPosition(messages: messages));
    });
  });
}
