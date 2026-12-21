import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

MessageWithParts _user(String id, {required List<String> texts}) => MessageWithParts(
  info: Message.user(
    id: id,
    sessionID: "s",
    agent: null,
    time: null,
    promptId: null,
    invocation: null,
    handoff: null,
  ),
  parts: _texts(id, texts: texts),
);

MessageWithParts _assistant(String id, {required List<String> texts}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
  parts: _texts(id, texts: texts),
);

List<MessagePart> _texts(String messageId, {required List<String> texts}) => [
  for (final (index, text) in texts.indexed)
    MessagePart.text(id: "$messageId-$index", sessionID: "s", messageID: messageId, text: text),
];

void main() {
  test("keeps text messages in order and ends on the Orchestrator's reply", () {
    final primer = buildOmnioPrimer(
      messages: [
        _user("1", texts: ["Ship the fix?"]),
        _assistant("2", texts: ["Done.", "  ", "PR is open."]),
        _user("3", texts: ["Thanks, now the docs"]),
      ],
    );

    expect(primer, [
      const OmnioPrimerMessage(role: OmnioPrimerRole.user, text: "Ship the fix?"),
      const OmnioPrimerMessage(role: OmnioPrimerRole.assistant, text: "Done.\n\nPR is open."),
    ]);
  });

  test("leaves out messages without text and errors", () {
    final primer = buildOmnioPrimer(
      messages: [
        _user("1", texts: ["Hi"]),
        _assistant("2", texts: []),
        const MessageWithParts(
          info: Message.error(
            id: "3",
            sessionID: "s",
            agent: null,
            modelID: null,
            providerID: null,
            errorName: "Boom",
            errorMessage: "failed",
            time: null,
          ),
          parts: [],
        ),
        _assistant("4", texts: ["Hello"]),
      ],
    );

    expect(primer.map((message) => message.text), ["Hi", "Hello"]);
  });

  test("keeps only the newest messages, each capped in length", () {
    final primer = buildOmnioPrimer(
      messages: [
        for (var i = 0; i < 10; i++) _assistant("$i", texts: ["reply $i"]),
        _assistant("long", texts: ["x" * (omnioPrimerMaxMessageLength + 50)]),
      ],
    );

    expect(primer, hasLength(omnioPrimerMaxMessages));
    expect(primer.first.text, "reply 5");
    expect(primer.last.text, hasLength(omnioPrimerMaxMessageLength));
  });

  test("is empty without any Orchestrator reply", () {
    expect(
      buildOmnioPrimer(
        messages: [
          _user("1", texts: ["Hello?"]),
        ],
      ),
      isEmpty,
    );
  });
}
