import "package:sesori_bridge/src/services/streaming_text_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late StreamingTextService service;
  late List<MessagePart> served;

  setUp(() {
    service = StreamingTextService();
    addTearDown(service.dispose);
    served = [];
    addTearDown(service.servedParts.listen(served.add).cancel);
  });

  void observe(List<SesoriSseEvent> events) {
    for (final event in events) {
      service.observe(event: event);
    }
  }

  List<MessagePart> partsOf({String sessionId = "s1", List<MessagePart>? stored}) => service
      .withTextSoFar(
        sessionId: sessionId,
        messages: [
          _message(
            sessionId: sessionId,
            parts: stored ?? [_text(sessionId: sessionId, text: "")],
          ),
        ],
      )
      .single
      .parts;

  test("a reply loaded while it is written has the text so far, and the later deltas continue it", () {
    final client = _Client();
    // Received while the client loads, so it replays them onto the page.
    final whileLoading = [_updated(_text(text: "")), _delta("Hello "), _delta("wor")];
    observe(whileLoading);

    final page = partsOf();
    expect(page, [_text(text: "Hello wor")]);
    expect(served, page, reason: "sets the part back after the replayed deltas doubled it");

    client
      ..parts = {for (final part in page) part.id: part}
      ..receive([...whileLoading, ...served.map(_updated), _delta("ld")]);
    expect(client.textOf("p1"), "Hello world");

    client.receive([_updated(_text(text: "Hello world"))]);
    expect(client.textOf("p1"), "Hello world");
  });

  test("a part missing from the stored message is added after its stored parts, reasoning included", () {
    observe([
      _updated(_reasoning(text: "")),
      _delta("Thinking", partId: "r1"),
      _updated(_text(text: "")),
      _delta("Answer"),
    ]);

    final before = _text(id: "p0", text: "Before");
    expect(partsOf(stored: [before]), [before, _reasoning(text: "Thinking"), _text(text: "Answer")]);
  });

  test("a finished part, a stopped turn and a deleted session leave the stored parts alone", () {
    final endings = <SesoriSseEvent>[
      _updated(_text(text: "Hello world")),
      const SesoriSseEvent.sessionStatus(sessionID: "s1", status: SessionStatus.idle()),
      const SesoriSseEvent.messagePartRemoved(sessionID: "s1", messageID: "m1", partID: "p1"),
      const SesoriSseEvent.messageRemoved(sessionID: "s1", messageID: "m1"),
      SesoriSseEvent.sessionDeleted(info: _session(id: "s1")),
    ];
    for (final ending in endings) {
      observe([_updated(_text(text: "")), _delta("Hello"), ending, _delta(" late")]);

      final stored = [_text(text: "Stored")];
      expect(partsOf(stored: stored), stored, reason: "$ending");
    }
    expect(served, isEmpty);
  });

  test("two sessions streaming at once keep their own text", () {
    observe([
      _updated(_text(text: "")),
      _updated(_text(sessionId: "s2", text: "")),
      _delta("one"),
      _delta("two", sessionId: "s2"),
      const SesoriSseEvent.sessionStatus(sessionID: "s1", status: SessionStatus.idle()),
      _delta(" more", sessionId: "s2"),
    ]);

    expect(partsOf(), [_text(text: "")]);
    expect(partsOf(sessionId: "s2"), [_text(sessionId: "s2", text: "two more")]);
  });
}

/// The rules by which the app applies live events to a loaded page.
class _Client() {
  Map<String, MessagePart> parts = {};
  final Map<String, String> _streaming = {};

  void receive(List<SesoriSseEvent> events) {
    for (final event in events) {
      if (event case SesoriMessagePartDelta(:final partID, :final delta)) {
        _streaming[partID] = (_streaming[partID] ?? _stored(partID)) + delta;
      } else if (event case SesoriMessagePartUpdated(:final part)) {
        _streaming.remove(part.id);
        parts[part.id] = part;
      }
    }
  }

  String textOf(String partId) => _streaming[partId] ?? _stored(partId);

  String _stored(String partId) => switch (parts[partId]) {
    MessagePartText(:final text) => text,
    _ => "",
  };
}

SesoriSseEvent _updated(MessagePart part) => SesoriSseEvent.messagePartUpdated(part: part);

SesoriSseEvent _delta(String delta, {String sessionId = "s1", String partId = "p1"}) => SesoriSseEvent.messagePartDelta(
  sessionID: sessionId,
  messageID: "m1",
  partID: partId,
  field: "text",
  delta: delta,
);

MessagePart _text({required String text, String id = "p1", String sessionId = "s1"}) =>
    MessagePart.text(id: id, sessionID: sessionId, messageID: "m1", text: text);

MessagePart _reasoning({required String text}) =>
    MessagePart.reasoning(id: "r1", sessionID: "s1", messageID: "m1", text: text);

MessageWithParts _message({required String sessionId, required List<MessagePart> parts}) => MessageWithParts(
  info: Message.assistant(
    id: "m1",
    sessionID: sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
  parts: parts,
);

Session _session({required String id}) => Session(
  approvalOverride: null,
  autoContinuation: null,
  branchName: null,
  id: id,
  pluginId: "one",
  projectID: "project",
  directory: "/work",
  parentID: null,
  title: null,
  time: null,
  promptDefaults: null,
  lastUserActivityAt: null,
  pinOrder: null,
  scheduledTask: null,
  interruption: null,
  forkedFrom: null,
  accountId: null,
);
