import "package:sesori_bridge/src/push/interaction_push_listener.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_notification_content_builder.dart";
import "package:sesori_bridge/src/push/push_send_outcome.dart";
import "package:sesori_bridge/src/push/push_session_state_tracker.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("InteractionPushListener", () {
    test("handleSseEvent updates tracker state and forwards immediate sends", () {
      final harness = _newHarness();

      harness.listener.handleSseEvent(
        event: SesoriSseEvent.sessionCreated(info: _session(id: "session-a")),
        permissionAsker: null,
      );
      harness.listener.handleSseEvent(
        event: const SesoriSseEvent.questionAsked(
          id: "q-1",
          sessionID: "session-a",
          displaySessionId: null,
          questions: [QuestionInfo(header: "Prompt", question: "Continue?")],
        ),
        permissionAsker: null,
      );

      expect(harness.tracker.getSessionProjectId(sessionId: "session-a"), equals("project-a"));
      expect(harness.dispatcher.immediateEvents, hasLength(2));
    });

    test("an agent's question pushes nothing; Sesori's own still does", () async {
      final harness = _newHarness(agentSessionIds: {"agent"});

      for (final sessionId in ["agent", "sesori"]) {
        harness.listener.handleSseEvent(
          event: SesoriSseEvent.questionAsked(
            id: "q-$sessionId",
            sessionID: "$sessionId-child",
            displaySessionId: sessionId,
            questions: const [QuestionInfo(header: "Prompt", question: "Continue?")],
          ),
          permissionAsker: null,
        );
      }

      await pumpEventQueue();
      expect(
        harness.dispatcher.immediateEvents,
        [isA<SesoriQuestionAsked>().having((event) => event.id, "id", "q-sesori")],
      );
    });
  });
}

typedef _Harness = ({
  PushSessionStateTracker tracker,
  InteractionPushListener listener,
  _FakePushDispatcher dispatcher,
});

_Harness _newHarness({Set<String> agentSessionIds = const {}}) {
  final tracker = PushSessionStateTracker(now: DateTime.now);
  final dispatcher = _FakePushDispatcher();
  final listener = InteractionPushListener(
    tracker: tracker,
    dispatcher: dispatcher,
    roleOfSession: ({required sessionId}) => switch (sessionId) {
      "sesori" => SesoriAgentRole.orchestrator,
      _ => agentSessionIds.contains(sessionId) ? SesoriAgentRole.agent : null,
    },
    profileNameOfChat: ({required sessionId}) async => "Work",
  );
  return (tracker: tracker, listener: listener, dispatcher: dispatcher);
}

class _FakePushDispatcher() implements PushDispatcher {
  final List<SesoriSseEvent> immediateEvents = [];

  @override
  void dispatchImmediateIfApplicable({
    required SesoriSseEvent event,
    required PushPermissionAsker? permissionAsker,
    required PushOwnChat? ownChat,
  }) {
    immediateEvents.add(event);
  }

  @override
  void dispatchScheduledTaskFailure({required String taskId, required String title, required String body}) {
    throw UnimplementedError();
  }

  @override
  void dispatchInboxItem({
    required InboxPushTarget item,
    required DateTime? announcedAt,
    required SesoriInboxPriority priority,
    required String title,
    required String body,
  }) {
    throw UnimplementedError();
  }

  @override
  void dispatchInboxItemHandled({required String itemId, required DateTime? announcedAt}) {
    throw UnimplementedError();
  }

  @override
  Future<PushSendOutcome> sendAgentNotification({
    required String todoId,
    required SesoriNotificationKind kind,
    required String? agentId,
    required String? senderName,
    required String title,
    required String body,
  }) {
    throw UnimplementedError();
  }
}

Session _session({required String id}) {
  return Session(
    approvalOverride: null,
    autoContinuation: null,
    branchName: null,
    id: id,
    pluginId: "fake",
    projectID: "project-a",
    directory: "/tmp/project",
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
}
