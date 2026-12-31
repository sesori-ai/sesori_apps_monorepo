import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/api/permission_api.dart";
import "package:sesori_dart_core/src/api/side_chat_api.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockDrafts() extends Mock implements ComposerDraftRepository;

const _computer = OnlyComputer(bridgeId: "a");

/// An open chat can still be acted on while the app moves to another computer:
/// what is asked for it reaches its own computer or none.
void main() {
  late TwoComputers computers;
  late SessionRepository sessions;
  late PermissionRepository permissions;
  late SideChatRepository sideChats;

  setUp(() {
    computers = TwoComputers();
    addTearDown(computers.dispose);
    sessions = SessionRepository(api: SessionApi(client: computers.client));
    permissions = PermissionRepository(api: PermissionApi(client: computers.client));
    sideChats = SideChatRepository(api: SideChatApi(client: computers.client));
    computers.switchToB();
  });

  for (final (name, ask) in <(String, Future<Object?> Function())>[
    (
      "an edited message",
      () => sessions.rewindSession(
        computer: _computer,
        sessionId: "chat",
        messageId: "1",
        promptId: "2",
        text: "typed",
        attachments: const [],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
      ),
    ),
    ("a retry", () => sessions.retryQueuedPrompt(computer: _computer, sessionId: "chat", promptId: "1")),
    ("auto-continue", () => sessions.setAutoContinuation(computer: _computer, sessionId: "chat", enabled: true)),
    ("a wake-up's end", () => sessions.cancelWakeUp(computer: _computer, sessionId: "chat", wakeUpId: "1")),
    ("a command's end", () => sessions.stopBackgroundCommand(computer: _computer, sessionId: "chat", commandId: "1")),
    (
      "a watch's end",
      () => sessions.stopPullRequestWatch(computer: _computer, sessionId: "chat", repository: "a/b", number: 1),
    ),
    (
      "auto-merge",
      () => sessions.setPullRequestWatchAutoMerge(
        computer: _computer,
        sessionId: "chat",
        repository: "a/b",
        number: 1,
        enabled: true,
      ),
    ),
    (
      "the approval mode",
      () => sessions.setApprovalOverride(computer: _computer, sessionId: "chat", approvalOverride: null),
    ),
    ("the end of accepted edits", () => sessions.stopAcceptingEdits(computer: _computer, sessionId: "chat")),
    (
      "a stop",
      () => sessions.abortSession(
        computer: _computer,
        sessionId: "chat",
        subAgents: SessionAbortSubAgentPolicy.stop,
      ),
    ),
    (
      "an answer",
      () => sessions.replyToQuestion(computer: _computer, requestId: "1", sessionId: "chat", answers: const []),
    ),
    ("a rejection", () => sessions.rejectQuestion(computer: _computer, requestId: "1", sessionId: "chat")),
    (
      "an approval",
      () => permissions.replyToPermission(
        computer: _computer,
        requestId: "1",
        sessionId: "chat",
        reply: PermissionReply.once,
      ),
    ),
    (
      "a side question",
      () => sideChats.askSideQuestion(computer: _computer, sessionId: "chat", sideChatId: null, question: "why?"),
    ),
    ("a side chat's merge", () => sideChats.mergeSideChat(computer: _computer, sessionId: "chat", sideChatId: "1")),
    (
      "a tool's output",
      () => sessions.getToolOutput(computer: _computer, sessionId: "chat", messageId: "1", partId: "1"),
    ),
    (
      "a spoken summary",
      () => VoiceSummaryApi(client: computers.client).summarize(computer: _computer, sessionId: "chat"),
    ),
    ("a prompt search", () => sessions.searchPrompts(computer: _computer, sessionId: "chat", query: "why")),
  ]) {
    test("$name is not asked of another computer", () async {
      await ask();

      expect(computers.changes, {"a": isEmpty, "b": isEmpty});
    });
  }

  test("a form opened from the chat on another computer is not taken for settled", () async {
    final form = PendingFormCubit(
      service: PendingFormService(repository: sessions),
      connectionService: computers.connection,
      computer: _computer,
      requestId: "1",
      sessionId: "chat",
    );
    addTearDown(form.close);
    await pumpEventQueue();

    expect(form.state, isA<FormReadFailed>());
    expect(computers.changes, {"a": isEmpty, "b": isEmpty});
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
