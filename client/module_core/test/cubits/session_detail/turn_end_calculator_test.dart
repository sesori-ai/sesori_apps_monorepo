import "package:sesori_dart_core/src/cubits/session_detail/interrupted_turn.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_composer_mode.dart";
import "package:sesori_dart_core/src/cubits/session_detail/turn_end_calculator.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

MessageWithParts _prompt({required String id}) => MessageWithParts(
  info: Message.user(invocation: null, handoff: null, id: id, sessionID: "s", agent: null, time: null, promptId: null),
  parts: [MessagePart.text(id: "$id-text", sessionID: "s", messageID: id, text: "Fix the build")],
);

MessageWithParts _reply({required String id}) => MessageWithParts(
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
  parts: [MessagePart.text(id: "$id-text", sessionID: "s", messageID: id, text: "Working on it.")],
);

/// The row Claude Code and Codex record when a bridge stop ends their run,
/// the same as a user's Stop.
MessageWithParts _stopped({required String id, MessageErrorKind kind = MessageErrorKind.stopped}) => MessageWithParts(
  info: Message.error(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    errorName: "aborted",
    errorMessage: "Step interrupted",
    kind: kind,
    time: null,
  ),
  parts: const [],
);

MessageWithParts _failed({required String id}) => MessageWithParts(
  info: Message.error(
    id: id,
    sessionID: "s",
    agent: null,
    modelID: null,
    providerID: null,
    errorName: "api_error",
    errorMessage: "API Error: Connection closed mid-response.",
    time: null,
  ),
  parts: const [],
);

FailedTurnView _failedView({
  required List<MessageWithParts> messages,
  InterruptedTurnView interruptedTurn = const InterruptedTurnView.absent(),
  SessionAutoContinuationView? autoContinuation,
  SessionStatus sessionStatus = const SessionStatus.idle(),
  bool hasPendingPrompts = false,
  SessionEditPhase? editPhase,
}) => const TurnEndCalculator().failedTurn(
  messages: messages,
  interruptedTurn: interruptedTurn,
  autoContinuation: autoContinuation,
  sessionStatus: sessionStatus,
  hasPendingPrompts: hasPendingPrompts,
  editPhase: editPhase,
);

SessionAutoContinuationView _continuation({required bool enabled, required SessionAutoContinuationStatus status}) =>
    SessionAutoContinuationView(
      enabled: enabled,
      availability: AutoContinuationAvailability.conditional,
      status: status,
    );

InterruptedTurnView _view({
  required List<MessageWithParts> messages,
  required String? afterMessageId,
  SessionStatus sessionStatus = const SessionStatus.idle(),
  bool hasPendingPrompts = false,
  SessionEditPhase? editPhase,
}) => const TurnEndCalculator().interruptedTurn(
  messages: messages,
  interruption: afterMessageId == null
      ? null
      : SessionInterruption(afterMessageId: afterMessageId, unacknowledged: false),
  sessionStatus: sessionStatus,
  hasPendingPrompts: hasPendingPrompts,
  editPhase: editPhase,
);

InterruptedTurnView _shown({
  required String afterMessageId,
  required String lineAfterMessageId,
  Set<String> supersededStoppedIds = const {},
  required TurnContinueRefusal? continueRefusal,
}) => InterruptedTurnView.shown(
  afterMessageId: afterMessageId,
  lineAfterMessageId: lineAfterMessageId,
  supersededStoppedIds: supersededStoppedIds,
  continueRefusal: continueRefusal,
);

void main() {
  group("TurnEndCalculator", () {
    test("shows nothing without an interruption", () {
      expect(
        _view(
          messages: [
            _prompt(id: "u1"),
            _reply(id: "a1"),
          ],
          afterMessageId: null,
        ),
        const InterruptedTurnView.absent(),
      );
    });

    test("shows nothing while the interrupted message is not loaded", () {
      expect(
        _view(
          messages: [
            _prompt(id: "u2"),
            _reply(id: "a2"),
          ],
          afterMessageId: "a1",
        ),
        const InterruptedTurnView.absent(),
      );
    });

    test("ends the cut-off turn after its last message and offers Continue", () {
      expect(
        _view(
          messages: [
            _prompt(id: "u1"),
            _reply(id: "a1"),
            _reply(id: "a2"),
          ],
          afterMessageId: "a1",
        ),
        _shown(afterMessageId: "a1", lineAfterMessageId: "a2", continueRefusal: null),
      );
    });

    test("a turn cut off before any reply ends under its prompt, and Continue's prompt opens a new turn", () {
      expect(
        _view(
          messages: [_prompt(id: "u1")],
          afterMessageId: "u1",
        ),
        _shown(afterMessageId: "u1", lineAfterMessageId: "u1", continueRefusal: null),
      );

      // Continue's prompt follows with no reply between, yet the line stays
      // under the first prompt and the new turn takes Continue away.
      expect(
        _view(
          messages: [
            _prompt(id: "u1"),
            _prompt(id: "u2"),
          ],
          afterMessageId: "u1",
        ),
        _shown(
          afterMessageId: "u1",
          lineAfterMessageId: "u1",
          continueRefusal: TurnContinueRefusal.laterTurn,
        ),
      );
    });

    test("a Stopped row the bridge stop left in the cut-off turn draws no line of its own", () {
      // Claude Code and Codex record the stop after the interrupted message,
      // so the row is the turn's last and the Interrupted line follows it.
      expect(
        _view(
          messages: [
            _prompt(id: "u1"),
            _reply(id: "a1"),
            _stopped(id: "e1"),
          ],
          afterMessageId: "a1",
        ),
        _shown(
          afterMessageId: "a1",
          lineAfterMessageId: "e1",
          supersededStoppedIds: {"e1"},
          continueRefusal: null,
        ),
      );
    });

    test("a Stopped row in another turn keeps its own line", () {
      expect(
        _view(
          messages: [
            _prompt(id: "u1"),
            _stopped(id: "e1"),
            _prompt(id: "u2"),
            _reply(id: "a2"),
          ],
          afterMessageId: "a2",
        ),
        _shown(afterMessageId: "a2", lineAfterMessageId: "a2", continueRefusal: null),
      );
    });

    test("offers no Continue while the session works or a prompt waits", () {
      final messages = [_prompt(id: "u1"), _reply(id: "a1")];
      expect(
        _view(messages: messages, afterMessageId: "a1", sessionStatus: const SessionStatus.busy(since: null)),
        _shown(
          afterMessageId: "a1",
          lineAfterMessageId: "a1",
          continueRefusal: TurnContinueRefusal.sessionWorking,
        ),
      );
      expect(
        _view(
          messages: messages,
          afterMessageId: "a1",
          sessionStatus: const SessionStatus.retry(attempt: 1, message: "Overloaded", next: 0, since: null),
        ),
        _shown(
          afterMessageId: "a1",
          lineAfterMessageId: "a1",
          continueRefusal: TurnContinueRefusal.sessionWorking,
        ),
      );
      expect(
        _view(messages: messages, afterMessageId: "a1", hasPendingPrompts: true),
        _shown(
          afterMessageId: "a1",
          lineAfterMessageId: "a1",
          continueRefusal: TurnContinueRefusal.promptPending,
        ),
      );
    });

    test("an open or sending edit locks Continue, and a working session still wins", () {
      final messages = [_prompt(id: "u1"), _reply(id: "a1")];
      TurnContinueRefusal? refusal({
        required SessionEditPhase editPhase,
        SessionStatus sessionStatus = const SessionStatus.idle(),
      }) => switch (_view(
        messages: messages,
        afterMessageId: "a1",
        sessionStatus: sessionStatus,
        hasPendingPrompts: true,
        editPhase: editPhase,
      )) {
        InterruptedTurnShown(:final continueRefusal) => continueRefusal,
        InterruptedTurnAbsent() => fail("the line should show"),
      };

      expect(refusal(editPhase: SessionEditPhase.restoring), TurnContinueRefusal.editOpen);
      expect(refusal(editPhase: SessionEditPhase.composing), TurnContinueRefusal.editOpen);
      expect(refusal(editPhase: SessionEditPhase.stopping), TurnContinueRefusal.editSending);
      expect(refusal(editPhase: SessionEditPhase.sending), TurnContinueRefusal.editSending);
      expect(
        refusal(editPhase: SessionEditPhase.composing, sessionStatus: const SessionStatus.busy(since: null)),
        TurnContinueRefusal.sessionWorking,
      );
    });
  });

  group("failedTurn", () {
    final messages = [_prompt(id: "p1"), _failed(id: "e1")];

    test("offers Continue under the failure the transcript ends with", () {
      expect(_failedView(messages: messages), const FailedTurnView.shown(messageId: "e1", continueRefusal: null));
    });

    test("is absent when anything follows, for a stopped or refused turn, and under the Interrupted line", () {
      expect(_failedView(messages: const []), const FailedTurnView.absent());
      expect(
        _failedView(
          messages: [
            ...messages,
            _prompt(id: "p2"),
          ],
        ),
        const FailedTurnView.absent(),
      );
      expect(
        _failedView(
          messages: [
            ...messages,
            _reply(id: "r2"),
          ],
        ),
        const FailedTurnView.absent(),
      );
      for (final kind in const [MessageErrorKind.stopped, MessageErrorKind.permissionRefused]) {
        expect(
          _failedView(
            messages: [
              _prompt(id: "p1"),
              _stopped(id: "s1", kind: kind),
            ],
          ),
          const FailedTurnView.absent(),
        );
      }
      expect(
        _failedView(
          messages: messages,
          interruptedTurn: _shown(afterMessageId: "e1", lineAfterMessageId: "e1", continueRefusal: null),
        ),
        const FailedTurnView.absent(),
      );
    });

    test("holds Continue while something runs, waits or is edited", () {
      expect(
        _failedView(messages: messages, sessionStatus: const SessionStatus.busy(since: null)),
        const FailedTurnView.shown(messageId: "e1", continueRefusal: TurnContinueRefusal.sessionWorking),
      );
      expect(
        _failedView(messages: messages, hasPendingPrompts: true),
        const FailedTurnView.shown(messageId: "e1", continueRefusal: TurnContinueRefusal.promptPending),
      );
      expect(
        _failedView(messages: messages, editPhase: SessionEditPhase.composing),
        const FailedTurnView.shown(messageId: "e1", continueRefusal: TurnContinueRefusal.editOpen),
      );
    });

    test("hides Continue only while auto continuation will pick the turn up", () {
      const offered = FailedTurnView.shown(messageId: "e1", continueRefusal: null);
      const reset = SessionAutoContinuationStatus.resetKnown(resetAt: 1, continueAt: 2);
      FailedTurnView view({required bool enabled, required SessionAutoContinuationStatus status}) => _failedView(
        messages: messages,
        autoContinuation: _continuation(enabled: enabled, status: status),
      );

      expect(
        view(enabled: true, status: reset),
        const FailedTurnView.shown(messageId: "e1", continueRefusal: TurnContinueRefusal.autoContinuing),
      );
      expect(view(enabled: false, status: reset), offered);
      expect(view(enabled: true, status: const SessionAutoContinuationStatus.idle()), offered);
      expect(view(enabled: true, status: const SessionAutoContinuationStatus.resetUnknown()), offered);
    });
  });
}
