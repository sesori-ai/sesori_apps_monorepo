import "package:sesori_dart_core/src/cubits/session_detail/local_send_phase.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_state.dart";
import "package:sesori_dart_core/src/errors/remote_failure_reason.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/foundation/models/composer/queued_session_submission.dart";
import "package:sesori_dart_core/src/foundation/models/session_interaction_state.dart";
import "package:sesori_dart_core/src/foundation/models/side_question_availability.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("hasUserMessage", () {
    test("is false for a chat holding only Sesori's notices and replies", () {
      final state = _state(
        messages: [
          _notice(id: "n1", notice: _answered),
          _reply(id: "a1", partId: "p1", text: "Hello"),
        ],
      );

      expect(state.hasUserMessage, isFalse);
    });

    test("is true once a user message is loaded", () {
      final state = _state(
        messages: [
          _reply(id: "a1", partId: "p1", text: "Hello"),
          _user(id: "u1"),
        ],
      );

      expect(state.hasUserMessage, isTrue);
    });

    test("counts user messages on pages not loaded yet", () {
      final state = _state(
        messages: [_reply(id: "a1", partId: "p1", text: "Hello")],
        userMessagesBeforeOldest: 2,
      );

      expect(state.hasUserMessage, isTrue);
    });

    test("is true the moment a send is on its way", () {
      final state = _state(
        messages: const [],
        localSend: const LocalSendPhase.sending(submission: _submission),
      );

      expect(state.hasUserMessage, isTrue);
    });

    test("is true while a send waits in the queue", () {
      final state = _state(messages: const [], queuedMessages: const [_submission]);

      expect(state.hasUserMessage, isTrue);
    });

    test("is false when the bridge counts no earlier user messages", () {
      final state = _state(messages: const [], userMessagesBeforeOldest: 0);

      expect(state.hasUserMessage, isFalse);
    });
  });

  test("hasWaitingMessage covers a message a failed load still owes", () {
    const failed = SessionDetailFailed(reason: RemoteFailureReason.unknown);
    const message = QueuedSessionSubmission.text(
      promptId: "p1",
      text: "Hello",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      missingAttachmentCount: 0,
      agent: null,
      agentModel: null,
      fastMode: false,
    );

    expect(failed.hasWaitingMessage, isFalse);
    expect(failed.copyWith(queuedMessages: const [message]).hasWaitingMessage, isTrue);
  });

  group("hasUserAnswer", () {
    test("is true for a chat answered only from the Inbox", () {
      final state = _state(
        messages: [
          _reply(id: "a1", partId: "p1", text: "Hello"),
          _notice(id: "n1", notice: _answered),
        ],
      );

      expect(state.hasUserAnswer, isTrue);
    });

    test("is true once the user's own words are in the chat", () {
      final state = _state(messages: [_user(id: "u1")]);

      expect(state.hasUserAnswer, isTrue);
    });

    test("is false while Sesori's other notices and replies are all there is", () {
      final state = _state(
        messages: [
          _notice(
            id: "n1",
            notice: const SesoriNotice.harnessSet(pluginId: "claude", harnessName: "Claude Code"),
          ),
          _reply(id: "a1", partId: "p1", text: "Hello"),
        ],
      );

      expect(state.hasUserAnswer, isFalse);
    });
  });

  group("agentStreamingText", () {
    test("holds the words the agent's replies are streaming, by text part", () {
      final state = _state(
        messages: [
          _reply(id: "a1", partId: "p1", text: ""),
          _reply(id: "a2", partId: "p2", text: "Done"),
        ],
        streamingText: const {"p1": "Claude Code is"},
      );

      expect(state.agentStreamingText, {"p1": "Claude Code is"});
    });

    test("leaves out streams that are not the agent's reply text", () {
      final state = _state(
        messages: [
          _notice(id: "n1", notice: _answered),
          _reply(id: "a1", partId: "p1", text: "Hello"),
        ],
        streamingText: const {"reasoning-1": "thinking"},
      );

      expect(state.agentStreamingText, isEmpty);
    });
  });
}

const _answered = SesoriNotice.pagesAnswered(pageIds: ["page-1"], todoIds: []);

const _submission = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  text: "Catch me up on web",
  inputMode: ComposerInputMode.typed,
  attachments: [],
  agent: null,
  agentModel: null,
  fastMode: false,
);

MessageWithParts _user({required String id}) => MessageWithParts(
  info: Message.user(
    id: id,
    sessionID: "session-1",
    agent: null,
    time: null,
    promptId: null,
    invocation: null,
    handoff: null,
  ),
  parts: const [],
);

MessageWithParts _notice({required String id, required SesoriNotice notice}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "session-1",
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.sesori,
    time: null,
    notice: notice,
  ),
  parts: const [],
);

MessageWithParts _reply({required String id, required String partId, required String text}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "session-1",
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
  parts: [MessagePart.text(id: partId, sessionID: "session-1", messageID: id, text: text)],
);

SessionDetailLoaded _state({
  required List<MessageWithParts> messages,
  int? userMessagesBeforeOldest,
  LocalSendPhase localSend = const LocalSendPhase.idle(),
  List<QueuedSessionSubmission> queuedMessages = const [],
  Map<String, String> streamingText = const {},
}) {
  return SessionDetailLoaded(
    launchHandoff: null,
    interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
    messages: messages,
    olderMessagesCursor: null,
    userMessagesBeforeOldest: userMessagesBeforeOldest,
    promptBeforeOldest: null,
    promptIndex: null,
    streamingText: streamingText,
    sessionStatus: const SessionStatus.idle(),
    pendingQuestions: const [],
    pendingPermissions: const [],
    sessionTitle: null,
    session: testConstSession,
    pluginId: "opencode",
    supportsPromptAttachments: false,
    supportsFileUploads: false,
    offersSessionMcp: true,
    sideQuestions: SideQuestionAvailability.unresolved,
    assistantAgentModel: null,
    children: const [],
    childStatuses: const {},
    isRootSession: false,
    isArchived: false,
    queuedMessages: queuedMessages,
    bridgePromptAttachments: const {},
    localSend: localSend,
    availableAgents: const [],
    availableProviders: const [],
    availableCommands: const [],
    selectedAgent: "build",
    selectedAgentModel: null,
    promptDefaults: null,
    fastMode: false,
    stagedCommand: null,
    isRefreshing: false,
    cannotContinueMessage: null,
    namesCommandInvocations: false,
    account: null,
    computerAccountEmail: null,
  );
}
