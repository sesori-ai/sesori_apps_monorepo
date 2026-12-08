import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

MessageWithParts _user({
  required String id,
  MessageHandoff? handoff,
  String text = "Fix the build",
  String? promptId,
}) => MessageWithParts(
  info: Message.user(
    invocation: null,
    handoff: handoff,
    id: id,
    sessionID: "s",
    agent: null,
    time: null,
    promptId: promptId,
  ),
  parts: [MessagePart.text(id: "$id-text", sessionID: "s", messageID: id, text: text)],
);

MessageWithParts _agent({required String id, required List<MessagePart> parts}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.agent,
    time: null,
    notice: null,
  ),
  parts: parts,
);

MessagePart _text({required String text}) =>
    MessagePart.text(id: "text-$text", sessionID: "s", messageID: "m", text: text);

MessagePart _runningTool() => const MessagePart.tool(
  id: "tool",
  sessionID: "s",
  messageID: "m",
  tool: "read",
  state: ToolState(status: ToolStatus.running, title: null, shellCommand: null, output: null, error: null),
  sesoriTool: null,
  sesoriDetail: null,
);

const _sent = MessageHandoff.sent(targetSessionId: "target", targetTitle: "Fix login");
const _notSent = MessageHandoff.notSent(targetSessionId: "target", targetTitle: null);

const _received = MessageHandoff.received(
  sourceSessionId: "source",
  sourceTitle: "Old work",
  summary: "Goal: fix",
  transcriptPath: "/tmp/t.md",
);

TranscriptHandoffs _build({
  required List<MessageWithParts> messages,
  required bool isBusy,
  List<QueuedSessionPrompt> queuedPrompts = const [],
}) => const TranscriptHandoffBuilder().build(
  messages: messages,
  turns: const TranscriptTurnBuilder().build(messages: messages, hasOlderMessages: false, turnEndMessageIds: const {}),
  isBusy: isBusy,
  queuedPrompts: queuedPrompts,
);

QueuedSessionPrompt _queued({required String id, required MessageHandoff? handoff}) => QueuedSessionPrompt(
  id: id,
  dispatchState: QueuedPromptDispatchState.dispatched,
  text: "Sesori is sending this conversation",
  command: null,
  commandSource: null,
  handoff: handoff,
  createdAt: 0,
);

void main() {
  group("TranscriptHandoffBuilder", () {
    test("folds a running summary turn into a writing marker", () {
      final handoffs = _build(
        messages: [
          _user(id: "request", handoff: _sent),
          _agent(
            id: "reply",
            parts: [_text(text: "Goal: fix")],
          ),
        ],
        isBusy: true,
      );

      final marker = handoffs.markers["request"];
      expect(marker?.status, TranscriptHandoffMarkerStatus.writing);
      expect(marker?.targetSessionId, "target");
      expect(marker?.targetTitle, "Fix login");
      expect(handoffs.foldedMessageIds, {"reply"});
      expect(handoffs.writing, isTrue);
    });

    test("an ended summary turn reads as sent, with the agent's text as the summary", () {
      final handoffs = _build(
        messages: [
          _user(id: "earlier"),
          _agent(
            id: "earlier-reply",
            parts: [_text(text: "Done.")],
          ),
          _user(id: "request", handoff: _sent),
          _agent(
            id: "reply-1",
            parts: [_text(text: "Goal: fix")],
          ),
          _agent(
            id: "reply-2",
            parts: [
              _text(text: "  "),
              _text(text: "Next: test "),
            ],
          ),
        ],
        isBusy: false,
      );

      final marker = handoffs.markers["request"];
      expect(marker?.status, TranscriptHandoffMarkerStatus.sent);
      expect(marker?.summary, "Goal: fix\n\nNext: test");
      expect(handoffs.foldedMessageIds, {"reply-1", "reply-2"});
      expect(handoffs.writing, isFalse);
      expect(handoffs.markers.keys, ["request"]);
    });

    test("a summary turn that a newer turn follows is sent while the session works", () {
      final handoffs = _build(
        messages: [
          _user(id: "request", handoff: _sent),
          _agent(
            id: "reply",
            parts: [_text(text: "Goal: fix")],
          ),
          _user(id: "next"),
        ],
        isBusy: true,
      );

      expect(handoffs.markers["request"]?.status, TranscriptHandoffMarkerStatus.sent);
      expect(handoffs.foldedMessageIds, {"reply"});
      expect(handoffs.writing, isFalse);
    });

    test("a send that did not complete folds into a not-sent marker, with any reply", () {
      final withReply = _build(
        messages: [
          _user(id: "request", handoff: _notSent),
          _agent(
            id: "reply",
            parts: [_text(text: "Partial")],
          ),
        ],
        isBusy: false,
      );
      final withoutReply = _build(
        messages: [_user(id: "request", handoff: _notSent)],
        isBusy: false,
      );

      expect(withReply.markers["request"]?.status, TranscriptHandoffMarkerStatus.notSent);
      expect(withReply.markers["request"]?.summary, "Partial");
      expect(withReply.foldedMessageIds, {"reply"});
      expect(withoutReply.markers["request"]?.status, TranscriptHandoffMarkerStatus.notSent);
      expect(withoutReply.markers["request"]?.summary, isNull);
    });

    test("a prompt after a stopped, unanswered send keeps its own rows", () {
      final handoffs = _build(
        messages: [
          _user(id: "request", handoff: _notSent),
          _user(id: "next"),
          _agent(
            id: "next-reply",
            parts: [_text(text: "Fixed")],
          ),
        ],
        isBusy: false,
      );

      expect(handoffs.markers.keys, ["request"]);
      expect(handoffs.markers["request"]?.summary, isNull);
      expect(handoffs.foldedMessageIds, isEmpty);
    });

    test("a follow-up steered into the summary turn is folded too, and stays out of the summary", () {
      final handoffs = _build(
        messages: [
          _user(id: "request", handoff: _sent),
          _agent(
            id: "step",
            parts: [
              _text(text: "Goal: fix"),
              _runningTool(),
            ],
          ),
          _user(id: "steer", text: "Also mention the tests"),
          _agent(
            id: "after",
            parts: [_text(text: "Tests: green")],
          ),
        ],
        isBusy: true,
      );

      expect(handoffs.markers.keys, ["request"]);
      expect(handoffs.markers["request"]?.status, TranscriptHandoffMarkerStatus.writing);
      expect(handoffs.markers["request"]?.summary, "Goal: fix");
      expect(handoffs.foldedMessageIds, {"step", "steer", "after"});
    });

    test("a send retried after a stopped, unanswered one gets its own marker", () {
      final handoffs = _build(
        messages: [
          _user(id: "stopped", handoff: _notSent),
          _user(id: "retry", handoff: _sent),
          _agent(
            id: "reply",
            parts: [_text(text: "Goal: fix")],
          ),
        ],
        isBusy: true,
      );

      expect(handoffs.markers.keys, ["stopped", "retry"]);
      expect(handoffs.markers["stopped"]?.status, TranscriptHandoffMarkerStatus.notSent);
      expect(handoffs.markers["stopped"]?.summary, isNull);
      expect(handoffs.markers["retry"]?.status, TranscriptHandoffMarkerStatus.writing);
      expect(handoffs.markers["retry"]?.summary, "Goal: fix");
      expect(handoffs.foldedMessageIds, {"reply"});
    });

    test("a handoff from another session landing in the summary turn keeps its card", () {
      final handoffs = _build(
        messages: [
          _user(id: "request", handoff: _sent),
          _agent(
            id: "step",
            parts: [
              _text(text: "Goal: fix"),
              _runningTool(),
            ],
          ),
          _user(
            id: "received",
            handoff: const MessageHandoff.received(
              sourceSessionId: "other",
              sourceTitle: "Other",
              summary: "Goal: other",
              transcriptPath: "/tmp/other.md",
            ),
          ),
        ],
        isBusy: true,
      );

      expect(handoffs.foldedMessageIds, {"step"});
      expect(handoffs.cards.keys, ["received"]);
    });

    test("a request the turn rule reads as a follow-up folds from where it is", () {
      final handoffs = _build(
        messages: [
          _user(id: "earlier"),
          _agent(id: "mid-step", parts: [_runningTool()]),
          _user(id: "request", handoff: _sent),
          _agent(
            id: "reply",
            parts: [_text(text: "Goal: fix")],
          ),
        ],
        isBusy: false,
      );

      expect(handoffs.markers.keys, ["request"]);
      expect(handoffs.foldedMessageIds, {"reply"});
    });

    test("a handoff prompt in the target becomes a card", () {
      final handoffs = _build(
        messages: [
          _user(
            id: "handoff",
            handoff: const MessageHandoff.received(
              sourceSessionId: "source",
              sourceTitle: "Old work",
              summary: "Goal: fix",
              transcriptPath: "/tmp/t.md",
            ),
          ),
          _agent(
            id: "reply",
            parts: [_text(text: "On it")],
          ),
        ],
        isBusy: false,
      );

      final card = handoffs.cards["handoff"];
      expect(card?.sourceSessionId, "source");
      expect(card?.sourceTitle, "Old work");
      expect(card?.summary, "Goal: fix");
      expect(card?.transcriptPath, "/tmp/t.md");
      expect(handoffs.markers, isEmpty);
      expect(handoffs.foldedMessageIds, isEmpty);
    });

    test("ordinary and unknown-kind messages keep their own rows", () {
      final handoffs = _build(
        messages: [
          _user(id: "plain"),
          _agent(
            id: "reply",
            parts: [_text(text: "Done.")],
          ),
          _user(id: "later", handoff: const MessageHandoff.unknown()),
        ],
        isBusy: false,
      );

      expect(handoffs.markers, isEmpty);
      expect(handoffs.cards, isEmpty);
      expect(handoffs.foldedMessageIds, isEmpty);
      expect(handoffs.writing, isFalse);
    });

    test("a queued summary request shows as a writing marker before its message arrives", () {
      final handoffs = _build(
        messages: [_user(id: "earlier")],
        isBusy: false,
        queuedPrompts: [_queued(id: "request", handoff: _sent)],
      );

      final marker = handoffs.queuedMarkers["request"];
      expect(marker?.status, TranscriptHandoffMarkerStatus.writing);
      expect(marker?.targetSessionId, "target");
      expect(marker?.targetTitle, "Fix login");
      expect(marker?.summary, isNull);
      expect(handoffs.writing, isTrue);
      expect(handoffs.markers, isEmpty);
    });

    test("an earlier request stays sent while a newer queued one is written", () {
      final handoffs = _build(
        messages: [
          _user(id: "earlier", handoff: _sent, promptId: "earlier-prompt"),
          _agent(
            id: "earlier-reply",
            parts: [_text(text: "Goal: fix")],
          ),
        ],
        isBusy: true,
        queuedPrompts: [_queued(id: "request", handoff: _sent)],
      );

      expect(handoffs.markers["earlier"]?.status, TranscriptHandoffMarkerStatus.sent);
      expect(handoffs.queuedMarkers["request"]?.status, TranscriptHandoffMarkerStatus.writing);
    });

    test("a request keeps writing while the bridge still lists it as queued", () {
      final handoffs = _build(
        messages: [_user(id: "request-message", handoff: _sent, promptId: "request")],
        isBusy: true,
        queuedPrompts: [_queued(id: "request", handoff: _sent)],
      );

      expect(handoffs.markers["request-message"]?.status, TranscriptHandoffMarkerStatus.writing);
    });

    test("a queued request the bridge marked not sent shows as not sent", () {
      final handoffs = _build(
        messages: const [],
        isBusy: false,
        queuedPrompts: [_queued(id: "request", handoff: _notSent)],
      );

      expect(handoffs.queuedMarkers["request"]?.status, TranscriptHandoffMarkerStatus.notSent);
      expect(handoffs.writing, isFalse);
    });

    test("a stopped send's marker stands for the turn while the source still ends it", () {
      List<MessageWithParts> stopped({required bool nextPrompt}) => [
        _user(id: "request", handoff: _notSent),
        _agent(
          id: "reply",
          parts: [_text(text: "Partial")],
        ),
        if (nextPrompt) _user(id: "next"),
      ];

      expect(_build(messages: stopped(nextPrompt: false), isBusy: true).showsWork, isTrue);
      expect(_build(messages: stopped(nextPrompt: false), isBusy: false).showsWork, isFalse);
      // Held as queued before its marked message renders.
      expect(
        _build(
          messages: const [],
          isBusy: true,
          queuedPrompts: [_queued(id: "request", handoff: _notSent)],
        ).showsWork,
        isTrue,
      );
      // The user's next prompt works as any other.
      expect(_build(messages: stopped(nextPrompt: true), isBusy: true).showsWork, isFalse);
    });

    test("a queued handoff prompt shows as its card before its message arrives", () {
      final handoffs = _build(
        messages: const [],
        isBusy: true,
        queuedPrompts: [_queued(id: "handoff", handoff: _received)],
      );

      final card = handoffs.queuedCards["handoff"];
      expect(card?.sourceSessionId, "source");
      expect(card?.summary, "Goal: fix");
      expect(card?.transcriptPath, "/tmp/t.md");
      expect(handoffs.queuedMarkers, isEmpty);
      expect(handoffs.writing, isFalse);
    });

    test("a queued prompt with no handoff adds nothing", () {
      final handoffs = _build(
        messages: const [],
        isBusy: false,
        queuedPrompts: [
          _queued(id: "plain", handoff: null),
          _queued(id: "later", handoff: const MessageHandoff.unknown()),
        ],
      );

      expect(handoffs.queuedMarkers, isEmpty);
      expect(handoffs.queuedCards, isEmpty);
      expect(handoffs.writing, isFalse);
    });

    test("a queued request keeps its marker while its message has no parts to show yet", () {
      final handoffs = _build(
        messages: [_user(id: "request-message", handoff: _sent, promptId: "request")],
        isBusy: true,
        queuedPrompts: [_queued(id: "request", handoff: _sent)],
      );

      expect(handoffs.queuedMarkers["request"]?.status, TranscriptHandoffMarkerStatus.writing);
      expect(handoffs.markers.keys, ["request-message"]);
    });
  });
}
