import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockDrafts() extends Mock implements ComposerDraftRepository;

const _computer = OnlyComputer(bridgeId: "a");

/// An open chat can still be acted on while the app moves to another computer:
/// what is asked for it reaches its own computer or none.
void main() {
  late TwoComputers computers;
  late SessionRepository sessions;

  setUp(() {
    computers = TwoComputers();
    addTearDown(computers.dispose);
    sessions = SessionRepository(api: SessionApi(client: computers.client));
    computers.switchToB();
  });

  test("a queued message taken back on another computer is kept, not taken for sent", () async {
    final drafts = _MockDrafts();
    final copy = RestoredSubmission(
      submission: const QueuedSessionSubmission.text(
        missingAttachmentCount: 0,
        promptId: "1",
        text: "typed",
        inputMode: ComposerInputMode.typed,
        attachments: [],
        agent: null,
        agentModel: null,
        fastMode: false,
      ),
      queuedAt: DateTime.utc(2026),
      delivery: UnconfirmedDelivery(sentAt: DateTime.utc(2026)),
    );
    when(() => drafts.keepOwed(sessionId: "chat", messages: [copy])).thenAnswer((_) async => true);
    // How a computer answers for a message it does not hold.
    computers.answers["POST /session/prompt/cancel"] = () => (status: 404, body: const <String, dynamic>{});

    final result = await QueuedPromptTakeBackService(
      sessionRepository: sessions,
      composerDraftRepository: drafts,
    ).takeBack(computer: _computer, sessionId: "chat", copy: copy);

    expect(result, QueuedPromptTakeBack.unclearCopySaved);
    expect(computers.changes, {"a": isEmpty, "b": isEmpty});
  });
}
