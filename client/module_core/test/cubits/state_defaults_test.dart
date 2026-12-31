import "package:sesori_dart_core/src/cubits/session_detail/local_send_phase.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_state.dart";
import "package:sesori_dart_core/src/foundation/models/session_interaction_state.dart";
import "package:sesori_dart_core/src/foundation/models/side_question_availability.dart";
import "package:sesori_dart_core/src/services/models/project_list_state.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("SessionDetailLoaded.isRefreshing defaults to false", () {
    const state = SessionDetailState.loaded(
      launchHandoff: null,
      interaction: SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
      messages: [],
      olderMessagesCursor: null,
      userMessagesBeforeOldest: null,
      promptBeforeOldest: null,
      promptIndex: null,
      streamingText: {},
      sessionStatus: SessionStatus.idle(),
      pendingQuestions: [],
      pendingPermissions: [],
      sessionTitle: null,
      session: testConstSession,
      pluginId: "opencode",
      supportsPromptAttachments: false,
      supportsFileUploads: false,
      offersSessionMcp: true,
      sideQuestions: SideQuestionAvailability.unresolved,
      assistantAgentModel: null,
      children: [],
      childStatuses: {},
      isRootSession: true,
      isArchived: false,
      queuedMessages: [],
      bridgePromptAttachments: {},
      localSend: LocalSendPhase.idle(),
      availableAgents: [],
      availableProviders: [],
      availableCommands: [],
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
    const loaded = state as SessionDetailLoaded;
    expect(loaded.isRefreshing, isFalse);
    expect(loaded.retryErrorMessage, isNull);
    expect(
      loaded
          .copyWith(
            sessionStatus: const SessionStatus.retry(attempt: 1, message: "Provider overloaded", next: 2, since: null),
          )
          .retryErrorMessage,
      "Provider overloaded",
    );
  });

  test("ProjectListLoaded.isRefreshing defaults to false", () {
    const state = ProjectListState.loaded(projects: []);
    expect((state as ProjectListLoaded).isRefreshing, isFalse);
  });
}
