import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/repositories/models/session_abort_rejected_exception.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSessionAbortService() extends Mock implements SessionAbortService;

const _sessionId = "session-1";
const _computer = OnlyComputer(bridgeId: "bridge-a");

QueuedSessionPrompt _prompt({required String id, required String text, MessageHandoff? handoff}) => QueuedSessionPrompt(
  commandSource: null,
  handoff: handoff,
  id: id,
  dispatchState: QueuedPromptDispatchState.dispatched,
  text: text,
  command: null,
  createdAt: 1,
);

QueuedSessionSubmission _sent({required String id, required String text, required int files}) =>
    QueuedSessionSubmission.text(
      promptId: id,
      text: text,
      inputMode: ComposerInputMode.typed,
      attachments: const [],
      missingAttachmentCount: files,
      agent: null,
      agentModel: null,
      fastMode: false,
    );

void main() {
  late _MockSessionAbortService abortService;
  late MockSessionRepository sessions;
  late ComposerDraftRepository drafts;
  late AgentStopService service;

  setUp(() async {
    abortService = _MockSessionAbortService();
    sessions = MockSessionRepository();
    drafts = inMemoryComposerDraftRepository();
    service = AgentStopService(
      abortService: abortService,
      sessionRepository: sessions,
      composerDraftRepository: drafts,
    );
    await drafts.saveForSession(
      sessionId: _sessionId,
      draft: ComposerDraft.typed(text: "half typed"),
    );
  });

  void queue({required List<QueuedSessionPrompt> prompts}) => when(
    () => sessions.getQueuedPrompts(sessionId: _sessionId),
  ).thenAnswer((_) async => ApiResponse.success(QueuedPromptResponse(data: prompts)));

  void abortWith({required Future<void> Function() answer}) => when(
    () => abortService.abortSession(
      computer: _computer,
      sessionId: _sessionId,
      subAgents: SessionAbortSubAgentPolicy.stop,
    ),
  ).thenAnswer((_) => answer());

  String draft() => drafts.readForSession(sessionId: _sessionId).text;

  test("returns what waited, oldest first, above the draft, and not the bridge's own summary request", () async {
    queue(
      prompts: [
        _prompt(id: "prm_1", text: "first"),
        _prompt(
          id: "prm_summary",
          text: "Fixture summary request",
          handoff: const MessageHandoff.sent(targetSessionId: "target", targetTitle: "Fixture target"),
        ),
        _prompt(id: "prm_2", text: "second"),
      ],
    );
    abortWith(answer: () async {});

    await service.stop(computer: _computer, sessionId: _sessionId);

    expect(draft(), "first\n\nsecond\n\nhalf typed");
  });

  test("a refused stop leaves the draft alone, an unanswered one still returns what waited", () async {
    queue(
      prompts: [_prompt(id: "prm_1", text: "first")],
    );
    abortWith(
      answer: () async => throw SessionAbortRejectedException(
        rejection: const SessionAbortRejection(runningSubAgentCount: 1, mainAgentRunning: true),
        innerError: StateError("409"),
      ),
    );
    await expectLater(
      service.stop(computer: _computer, sessionId: _sessionId),
      throwsA(isA<SessionAbortRejectedException>()),
    );
    expect(draft(), "half typed");

    abortWith(answer: () async => throw GenericError());
    await expectLater(service.stop(computer: _computer, sessionId: _sessionId), throwsA(isA<GenericError>()));
    expect(draft(), "first\n\nhalf typed");
  });

  test("still stops when the queue could not be read", () async {
    when(
      () => sessions.getQueuedPrompts(sessionId: _sessionId),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    abortWith(answer: () async {});

    await service.stop(computer: _computer, sessionId: _sessionId);

    expect(draft(), "half typed");
  });

  test("this app's own copy goes once its words are in the draft, unless its files are gone", () async {
    for (final (id, files) in [("prm_1", 0), ("prm_2", 1)]) {
      await drafts.addQueued(
        sessionId: _sessionId,
        submission: _sent(id: id, text: id, files: files),
        queuedAt: DateTime(2026),
      );
    }
    queue(
      prompts: [
        _prompt(id: "prm_1", text: "first"),
        _prompt(id: "prm_2", text: "with a file"),
      ],
    );
    abortWith(answer: () async {});

    await service.stop(computer: _computer, sessionId: _sessionId);

    expect(draft(), "first\n\nhalf typed");
    expect([for (final kept in drafts.readQueued(sessionId: _sessionId)) kept.submission.promptId], ["prm_2"]);
  });
}
