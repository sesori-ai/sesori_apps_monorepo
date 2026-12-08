import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/push/completion_notifier.dart";
import "package:sesori_bridge/src/push/completion_push_listener.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_notification_content_builder.dart";
import "package:sesori_bridge/src/push/push_session_state_tracker.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("CompletionPushListener", () {
    test("does not subscribe before start", () {
      fakeAsync((async) {
        final harness = _newHarness();

        harness.emitCompletion(rootSessionId: "session-a");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, isEmpty);
      });
    });

    test("forwards completion roots to the dispatcher after start", () {
      fakeAsync((async) {
        final harness = _newHarness();

        harness.listener.start();
        harness.emitCompletion(rootSessionId: "session-a");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a"]));
      });
    });

    test("start is idempotent", () {
      fakeAsync((async) {
        final harness = _newHarness();

        harness.listener.start();
        harness.listener.start();
        harness.emitCompletion(rootSessionId: "session-a");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a"]));
      });
    });

    test("dispose is safe before start", () async {
      final harness = _newHarness();

      await harness.listener.dispose();
      await harness.listener.dispose();

      expect(harness.dispatcher.dispatchedRootSessionIds, isEmpty);
    });

    test("dispose stops forwarding future completion roots", () async {
      await FakeAsync().run((async) async {
        final harness = _newHarness();

        harness.listener.start();
        harness.emitCompletion(rootSessionId: "session-a");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();
        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a"]));

        await harness.listener.dispose();
        harness.emitCompletion(rootSessionId: "session-b");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();
        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a"]));
      });
    });

    test("handleSseEvent updates tracker/notifier state and forwards immediate sends", () {
      final harness = _newHarness();

      harness.listener.handleSseEvent(
        event: SesoriSseEvent.sessionCreated(
          info: _session(id: "session-a", title: "Session A"),
        ),
      );
      harness.listener.handleSseEvent(
        event: const SesoriSseEvent.questionAsked(
          id: "q-1",
          sessionID: "session-a",
          displaySessionId: null,
          questions: [QuestionInfo(header: "Prompt", question: "Continue?")],
        ),
      );

      expect(harness.tracker.getSessionProjectId(sessionId: "session-a"), equals("project-a"));
      expect(harness.dispatcher.immediateEvents, hasLength(2));
    });

    test("completion title comes from the stored session, not from tracked events", () {
      fakeAsync((async) {
        final harness = _newHarness(storedTitles: {"session-a": "Stored session title"});
        harness.listener.start();

        // No session created/updated event: the root was pruned for idleness or
        // predates this bridge run, so only the stored title is left.
        harness.listener.handleSseEvent(
          event: const SesoriSseEvent.sessionStatus(sessionID: "session-a", status: SessionStatus.busy(since: null)),
        );
        harness.listener.handleSseEvent(
          event: const SesoriSseEvent.sessionStatus(sessionID: "session-a", status: SessionStatus.idle()),
        );

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.completionTitles, equals(["Stored session title"]));
      });
    });

    test("completion falls back to a generic title for an untitled session", () {
      fakeAsync((async) {
        final harness = _newHarness();
        harness.listener.start();

        harness.emitCompletion(rootSessionId: "session-a");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.completionTitles, equals(["Session completed"]));
      });
    });

    test("completion flow clears root subtree assistant text before dispatching outbound data", () {
      fakeAsync((async) {
        final harness = _newHarness();
        harness.listener.start();

        harness.listener.handleSseEvent(
          event: SesoriSseEvent.sessionCreated(
            info: _session(id: "root", title: "Root task"),
          ),
        );
        harness.listener.handleSseEvent(
          event: SesoriSseEvent.sessionCreated(
            info: _session(id: "child", parentID: "root"),
          ),
        );
        harness.listener.handleSseEvent(
          event: const SesoriSseEvent.messageUpdated(
            info: Message.assistant(
              id: "msg-1",
              sessionID: "child",
              agent: null,
              modelID: null,
              providerID: null,
              time: null,
              notice: null,
            ),
          ),
        );
        harness.listener.handleSseEvent(
          event: const SesoriSseEvent.messagePartUpdated(
            part: MessagePart.text(
              id: "part-1",
              sessionID: "child",
              messageID: "msg-1",
              text: "Child preview survives payload derivation but should be cleared after.",
            ),
          ),
        );
        harness.emitCompletion(rootSessionId: "root");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.tracker.getLatestAssistantText(sessionId: "root"), isNull);
        expect(harness.tracker.getLatestAssistantText(sessionId: "child"), isNull);
        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["root"]));
      });
    });

    test("an unattended scheduled run finishes without a push; other sessions still push", () {
      fakeAsync((async) {
        final harness = _newHarness(unattendedTaskRuns: {"task-run"});
        harness.listener.start();

        harness.emitCompletion(rootSessionId: "task-run");
        harness.emitCompletion(rootSessionId: "session-a");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a"]));
      });
    });

    test("Sesori's agents never push; its orchestrator pushes only for turns the user started", () {
      fakeAsync((async) {
        final harness = _newHarness(
          sesoriRoles: {"agent": SesoriAgentRole.agent, "sesori": SesoriAgentRole.orchestrator},
        );
        harness.listener.start();

        harness.prompt(sessionId: "agent", byNotice: false);
        harness.emitCompletion(rootSessionId: "agent");
        harness.prompt(sessionId: "sesori", byNotice: true);
        harness.emitCompletion(rootSessionId: "sesori");
        harness.prompt(sessionId: "session-a", byNotice: true);
        harness.emitCompletion(rootSessionId: "session-a");
        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a"]));

        harness.prompt(sessionId: "sesori", byNotice: false);
        harness.emitCompletion(rootSessionId: "sesori");
        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a", "sesori"]));

        // A notice steered into the user's turn does not take its push away.
        harness.prompt(sessionId: "sesori", byNotice: false);
        harness.prompt(sessionId: "sesori", byNotice: true);
        harness.emitCompletion(rootSessionId: "sesori");
        async.elapse(const Duration(seconds: 31));
        async.flushMicrotasks();
        // The next turn, started by a notice alone, is Sesori's own again.
        harness.prompt(sessionId: "sesori", byNotice: true);
        harness.emitCompletion(rootSessionId: "sesori");
        async.elapse(const Duration(seconds: 31));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a", "sesori", "sesori"]));

        // A stopped user turn spends the user's prompt, so a later turn started
        // by a notice alone stays silent.
        harness.prompt(sessionId: "sesori", byNotice: false);
        harness.listener.markSessionAborted(sessionId: "sesori");
        harness.prompt(sessionId: "sesori", byNotice: true);
        harness.emitCompletion(rootSessionId: "sesori");
        async.elapse(const Duration(seconds: 31));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["session-a", "sesori", "sesori"]));
      });
    });

    test("an agent's question pushes nothing; Sesori's own still does", () {
      final harness = _newHarness(
        sesoriRoles: {"agent": SesoriAgentRole.agent, "sesori": SesoriAgentRole.orchestrator},
      );

      for (final sessionId in ["agent", "sesori"]) {
        harness.listener.handleSseEvent(
          event: SesoriSseEvent.questionAsked(
            id: "q-$sessionId",
            sessionID: "$sessionId-child",
            displaySessionId: sessionId,
            questions: const [QuestionInfo(header: "Prompt", question: "Continue?")],
          ),
        );
      }

      expect(
        harness.dispatcher.immediateEvents,
        [isA<SesoriQuestionAsked>().having((event) => event.id, "id", "q-sesori")],
      );
    });

    test("a scheduled-run check that fails pushes the completion", () {
      fakeAsync((async) {
        final harness = _newHarness(unattendedTaskRunError: StateError("database closed"));
        harness.listener.start();

        harness.emitCompletion(rootSessionId: "task-run");

        async.elapse(const Duration(milliseconds: 500));
        async.flushMicrotasks();

        expect(harness.dispatcher.dispatchedRootSessionIds, equals(["task-run"]));
      });
    });
  });
}

class _Harness({
  required final PushSessionStateTracker tracker,
  required final CompletionNotifier notifier,
  required final CompletionPushListener listener,
  required final _FakePushDispatcher dispatcher,
}) {
  void emitCompletion({required String rootSessionId}) {
    listener.handleSseEvent(
      event: SesoriSseEvent.sessionCreated(info: _session(id: rootSessionId)),
    );
    listener.handleSseEvent(
      event: SesoriSseEvent.sessionUpdated(
        info: _session(id: rootSessionId, title: "Session $rootSessionId"),
      ),
    );
    _dispatch(
      SesoriSseEvent.sessionStatus(
        sessionID: rootSessionId,
        status: const SessionStatus.busy(since: null),
      ),
    );
    _dispatch(
      SesoriSseEvent.sessionStatus(
        sessionID: rootSessionId,
        status: const SessionStatus.idle(),
      ),
    );
  }

  /// [sessionId]'s next prompt, as the user's message or as the Sesori row a
  /// notice shows as.
  void prompt({required String sessionId, required bool byNotice}) {
    _dispatch(
      SesoriSseEvent.messageUpdated(
        info: byNotice
            ? Message.assistant(
                id: "prompt-$sessionId-${_prompts++}",
                sessionID: sessionId,
                agent: null,
                modelID: null,
                providerID: null,
                sender: MessageSender.sesori,
                time: null,
                notice: null,
              )
            : Message.user(
                id: "prompt-$sessionId-${_prompts++}",
                sessionID: sessionId,
                agent: null,
                time: null,
                promptId: null,
                invocation: null,
                handoff: null,
              ),
      ),
    );
  }

  int _prompts = 0;

  void _dispatch(SesoriSseEvent event) {
    listener.handleSseEvent(event: event);
  }
}

_Harness _newHarness({
  Map<String, String> storedTitles = const {},
  Set<String> unattendedTaskRuns = const {},
  Object? unattendedTaskRunError,
  Map<String, SesoriAgentRole> sesoriRoles = const {},
}) {
  final tracker = PushSessionStateTracker(now: DateTime.now);
  final notifier = CompletionNotifier(
    tracker: tracker,
    debounceDuration: const Duration(milliseconds: 500),
  );
  final dispatcher = _FakePushDispatcher();
  final listener = CompletionPushListener(
    tracker: tracker,
    completionNotifier: notifier,
    contentBuilder: const PushNotificationContentBuilder(),
    dispatcher: dispatcher,
    resolveSessionTitle: ({required String sessionId}) async => storedTitles[sessionId],
    isUnattendedTaskRun: ({required String sessionId}) async {
      if (unattendedTaskRunError case final error?) throw error;
      return unattendedTaskRuns.contains(sessionId);
    },
    isSesoriAgentSession: ({required String sessionId}) => sesoriRoles[sessionId] == SesoriAgentRole.agent,
    isSesoriOrchestratorSession: ({required String sessionId}) =>
        sesoriRoles[sessionId] == SesoriAgentRole.orchestrator,
  );
  return _Harness(
    tracker: tracker,
    notifier: notifier,
    listener: listener,
    dispatcher: dispatcher,
  );
}

class _FakePushDispatcher() implements PushDispatcher {
  final List<String> dispatchedRootSessionIds = [];
  final List<SesoriSseEvent> immediateEvents = [];
  final List<String> completionTitles = [];
  final List<String> completionBodies = [];

  @override
  void dispatchCompletion({
    required String rootSessionId,
    required String title,
    required String body,
    required String? projectId,
  }) {
    dispatchedRootSessionIds.add(rootSessionId);
    completionTitles.add(title);
    completionBodies.add(body);
  }

  @override
  void dispatchImmediateIfApplicable({required SesoriSseEvent event}) {
    immediateEvents.add(event);
  }

  @override
  void dispatchScheduledTaskFailure({required String taskId, required String title, required String body}) {
    throw UnimplementedError();
  }

  @override
  void dispatchInboxUrgent({required String itemId, required String title, required String body}) {
    throw UnimplementedError();
  }
}

Session _session({
  required String id,
  String projectID = "project-a",
  String directory = "/tmp/project",
  String? parentID,
  String? title,
}) {
  return Session(
    approvalOverride: null,
    autoContinuation: null,
    branchName: null,
    id: id,
    pluginId: "fake",
    projectID: projectID,
    directory: directory,
    parentID: parentID,
    title: title,
    time: null,
    promptDefaults: null,
    lastUserActivityAt: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
  );
}
