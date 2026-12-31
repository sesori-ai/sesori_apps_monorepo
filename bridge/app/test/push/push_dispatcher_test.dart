import "dart:async";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:http/http.dart" as http;
import "package:sesori_bridge/src/push/inbox_handled_push_listener.dart";
import "package:sesori_bridge/src/push/inbox_push_listener.dart";
import "package:sesori_bridge/src/push/interaction_push_listener.dart";
import "package:sesori_bridge/src/push/maintenance_push_listener.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_notification_client.dart";
import "package:sesori_bridge/src/push/push_notification_content_builder.dart";
import "package:sesori_bridge/src/push/push_send_exception.dart";
import "package:sesori_bridge/src/push/push_send_outcome.dart";
import "package:sesori_bridge/src/push/push_session_state_tracker.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, LogLevel;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  group("PushDispatcher", () {
    test("AC1a: SesoriMessageUpdated with user role sends no notification", () {
      final harness = _newHarness();

      harness.listener.handleSseEvent(
        event: const SesoriSseEvent.messageUpdated(
          info: Message.assistant(
            id: "msg-1",
            sessionID: "session-a",
            agent: null,
            modelID: null,
            providerID: null,
            time: null,
            notice: null,
          ),
        ),
        permissionAsker: null,
      );

      expect(harness.client.sentPayloads, isEmpty);
    });

    test("AC6a: SesoriQuestionAsked sends questionAsked notification", () {
      final harness = _newHarness();

      harness.dispatcher.dispatchImmediateIfApplicable(
        event: const SesoriSseEvent.questionAsked(
          id: "q-1",
          sessionID: "session-a",
          displaySessionId: null,
          questions: [QuestionInfo(header: "Prompt", question: "Continue?")],
        ),
        permissionAsker: null,
        ownChat: null,
      );

      expect(harness.client.sentPayloads, hasLength(1));
      final payload = harness.client.sentPayloads.single;
      expect(payload.category, equals(NotificationCategory.aiInteraction));
      expect(payload.data?.eventType, equals(NotificationEventType.questionAsked));
      expect(payload.data?.bridgeId, equals("br_this_computer"));
    });

    for (final (:name, :title) in [
      (name: "Work", title: "Sesori · Work"),
      (name: "*Side* [x](y) `#1` _z_ <b>", title: "Sesori · *Side* [x](y) `#1` _z_ <b>"),
      (
        name: "The very long name of a profile for all the work of the week",
        title: "Sesori · The very long name of a profile for all...",
      ),
      (name: null, title: "Sesori"),
    ]) {
      test("the own chat of profile $name titles its question and permission '$title'", () async {
        final harness = _newHarness(ownChats: {"sesori": name});
        const question = QuestionInfo(header: "Prompt", question: "Continue?");
        for (final sessionId in ["sesori", "other"]) {
          harness.listener.handleSseEvent(
            event: SesoriSseEvent.questionAsked(
              id: "q-$sessionId",
              sessionID: "$sessionId-child",
              displaySessionId: sessionId,
              questions: const [question],
            ),
            permissionAsker: null,
          );
          harness.listener.handleSseEvent(
            event: SesoriSseEvent.permissionAsked(
              requestID: "p-$sessionId",
              sessionID: sessionId,
              displaySessionId: null,
              tool: "bash",
              description: "Run ls",
            ),
            permissionAsker: (name: "Codex", viaSesori: false),
          );
        }
        await pumpEventQueue();

        List<({String title, String body})> sentFor({required String sessionId}) => [
          for (final payload in harness.client.sentPayloads)
            if (payload.data?.sessionId == sessionId) (title: payload.title, body: payload.body),
        ];
        const permissionBody = "Codex wants to run a command. Open Sesori to see it.";
        expect(sentFor(sessionId: "sesori"), [
          (title: title, body: "Continue?"),
          (title: title, body: permissionBody),
        ]);
        expect(sentFor(sessionId: "other"), [
          (title: "Question requires input", body: "Continue?"),
          (title: "Permission requested", body: permissionBody),
        ]);
      });
    }

    test("rapid permissions and questions all notify their display session", () {
      final harness = _newHarness(now: () => DateTime(2026, 1, 1));
      const events = <SesoriSseEvent>[
        SesoriSseEvent.permissionAsked(
          requestID: "perm-1",
          sessionID: "root",
          displaySessionId: null,
          tool: "bash",
          description: "Run ls",
        ),
        SesoriSseEvent.permissionReplied(
          requestID: "perm-1",
          sessionID: "root",
          displaySessionId: null,
          reply: "once",
        ),
        SesoriSseEvent.questionAsked(
          id: "q-1",
          sessionID: "root",
          displaySessionId: null,
          questions: [QuestionInfo(header: "Target", question: "Which target?")],
        ),
        SesoriSseEvent.questionReplied(
          requestID: "q-1",
          sessionID: "root",
          displaySessionId: null,
        ),
        SesoriSseEvent.questionAsked(
          id: "q-2",
          sessionID: "child",
          displaySessionId: "root",
          questions: [QuestionInfo(header: "Mode", question: "Which mode?")],
        ),
        SesoriSseEvent.permissionAsked(
          requestID: "perm-2",
          sessionID: "child",
          displaySessionId: "root",
          tool: "bash",
          description: "Run tests",
        ),
      ];

      for (final event in events) {
        harness.listener.handleSseEvent(event: event, permissionAsker: null);
      }

      expect(
        harness.client.sentPayloads.map((payload) => payload.data?.eventType),
        [
          NotificationEventType.permissionAsked,
          NotificationEventType.questionAsked,
          NotificationEventType.questionAsked,
          NotificationEventType.permissionAsked,
        ],
      );
      expect(
        harness.client.sentPayloads.map((payload) => payload.data?.sessionId),
        everyElement("root"),
      );
      expect(
        harness.client.sentPayloads.map((payload) => payload.collapseKey),
        everyElement(sessionNotificationId(sessionId: "root").toString()),
      );
    });

    test("permission notification resolves the project from the owner session when the root project is unknown", () {
      final harness = _newHarness();

      // Only the child's creation is seen (so its project is tracked); the root
      // session is not yet known to the push tracker.
      harness.listener.handleSseEvent(
        event: SesoriSseEvent.sessionCreated(
          info: _session(id: "child", projectID: "project-a", parentID: "root"),
        ),
        permissionAsker: null,
      );

      harness.dispatcher.dispatchImmediateIfApplicable(
        event: const SesoriSseEvent.permissionAsked(
          requestID: "perm-1",
          sessionID: "child",
          displaySessionId: "root",
          tool: "bash",
          description: "Run ls",
        ),
        permissionAsker: null,
        ownChat: null,
      );

      expect(harness.client.sentPayloads, hasLength(1));
      final payload = harness.client.sentPayloads.single;
      // Notification still targets the display (root) session...
      expect(payload.data?.sessionId, equals("root"));
      // ...but the project falls back to the owner session's (same project).
      expect(payload.data?.projectId, equals("project-a"));
    });

    test("collapseKey is session-scoped (category-independent) for session notifications", () {
      final harness = _newHarness();

      harness.dispatcher.dispatchImmediateIfApplicable(
        event: const SesoriSseEvent.questionAsked(
          id: "q-1",
          sessionID: "session-a",
          displaySessionId: null,
          questions: [QuestionInfo(header: "Prompt", question: "Continue?")],
        ),
        permissionAsker: null,
        ownChat: null,
      );
      harness.dispatcher.dispatchImmediateIfApplicable(
        event: const SesoriSseEvent.permissionAsked(
          requestID: "perm-1",
          sessionID: "session-a",
          displaySessionId: null,
          tool: "bash",
          description: "Run tests",
        ),
        permissionAsker: null,
        ownChat: null,
      );

      expect(harness.client.sentPayloads, hasLength(2));
      final keys = harness.client.sentPayloads.map((p) => p.collapseKey).toList();
      final expected = sessionNotificationId(sessionId: "session-a").toString();
      // Two notifications for the same session share one collapse key, so the
      // newer replaces the older.
      expect(keys, everyElement(equals(expected)));
    });

    test("collapseKey falls back to a category-scoped global key without a session", () {
      final harness = _newHarness();

      harness.dispatcher.dispatchImmediateIfApplicable(
        event: const SesoriSseEvent.installationUpdateAvailable(version: "1.2.3"),
        permissionAsker: null,
        ownChat: null,
      );

      expect(harness.client.sentPayloads, hasLength(1));
      expect(
        harness.client.sentPayloads.single.collapseKey,
        equals("${NotificationCategory.systemUpdate.id}-global"),
      );
    });

    test("a can't-start push carries its task and is collapsed per task", () {
      final harness = _newHarness(now: () => DateTime.utc(2026, 11, 15, 9));

      harness.dispatcher.dispatchScheduledTaskFailure(taskId: "stk_a", title: "Morning summary", body: "Couldn't");
      harness.dispatcher.dispatchScheduledTaskFailure(taskId: "stk_b", title: "Nightly review", body: "Couldn't");
      harness.dispatcher.dispatchScheduledTaskFailure(taskId: "stk_a", title: "Morning summary", body: "Again");

      final payloads = harness.client.sentPayloads;
      expect([for (final payload in payloads) payload.data?.taskId], ["stk_a", "stk_b", "stk_a"]);
      expect(
        [for (final payload in payloads) payload.collapseKey],
        [
          "${NotificationCategory.aiInteraction.id}-task-stk_a",
          "${NotificationCategory.aiInteraction.id}-task-stk_b",
          "${NotificationCategory.aiInteraction.id}-task-stk_a",
        ],
      );
      expect(payloads.first.category, NotificationCategory.aiInteraction);
      expect(payloads.first.data?.eventType, NotificationEventType.scheduledTaskRunFailed);
      expect(payloads.first.data?.sessionId, isNull);
      expect(payloads.first.data?.bridgeId, "br_this_computer");
    });

    test("an inbox item at any priority carries it, names its profile and stays beside another", () async {
      final harness = _newHarness(now: () => DateTime.utc(2026, 12, 8, 9));
      final items = StreamController<InboxPushItem>();
      final listener = InboxPushListener(
        source: items.stream,
        contentBuilder: const PushNotificationContentBuilder(),
        dispatcher: harness.dispatcher,
      )..start();
      addTearDown(listener.dispose);

      const pageId = "question-page-a";
      items
        ..add((
          kind: InboxPushKind.filed,
          profileName: "Work",
          item: (kind: SesoriInboxItemKind.page, itemId: pageId, profileId: "profile-work"),
          announcedAt: null,
          title: "Pick the launch date",
          priority: SesoriInboxPriority.urgent,
        ))
        ..add((
          kind: InboxPushKind.filed,
          profileName: "Home",
          item: (kind: SesoriInboxItemKind.todo, itemId: "todo-b", profileId: "profile-home"),
          announcedAt: null,
          title: "Renew the domain",
          priority: SesoriInboxPriority.whenever,
        ));
      await pumpEventQueue();

      final payloads = harness.client.sentPayloads;
      expect(
        [for (final payload in payloads) (payload.title, payload.body)],
        [
          ("Sesori · Work", "Urgent: Pick the launch date"),
          ("Sesori · Home", "Renew the domain"),
        ],
      );
      expect(
        [for (final payload in payloads) payload.collapseKey],
        [
          "${inboxNotificationId(itemId: pageId, announcedAt: null)}",
          "${inboxNotificationId(itemId: "todo-b", announcedAt: null)}",
        ],
      );
      expect(
        [for (final payload in payloads) (payload.category, payload.priority)],
        [
          (NotificationCategory.sesoriInbox, SesoriInboxPriority.urgent),
          (NotificationCategory.sesoriInbox, SesoriInboxPriority.whenever),
        ],
      );
      expect(
        [
          for (final payload in payloads)
            (payload.data?.inboxItemKind, payload.data?.inboxItemId, payload.data?.profileId),
        ],
        [
          (SesoriInboxItemKind.page, pageId, "profile-work"),
          (SesoriInboxItemKind.todo, "todo-b", "profile-home"),
        ],
      );
      expect(payloads.first.data?.eventType, NotificationEventType.inboxItem);
      expect(payloads.first.data?.sessionId, isNull);
      expect(payloads.first.data?.taskId, isNull);
    });

    test("a reminder says so and goes out as urgent whatever the item's priority", () async {
      final harness = _newHarness(now: () => DateTime.utc(2026, 12, 8, 9));
      final items = StreamController<InboxPushItem>();
      final listener = InboxPushListener(
        source: items.stream,
        contentBuilder: const PushNotificationContentBuilder(),
        dispatcher: harness.dispatcher,
      )..start();
      addTearDown(listener.dispose);

      items.add((
        kind: InboxPushKind.reminder,
        profileName: "Home",
        item: (kind: SesoriInboxItemKind.todo, itemId: "todo-b", profileId: "profile-home"),
        announcedAt: DateTime.utc(2026, 12, 8, 9),
        title: "Renew the domain",
        priority: SesoriInboxPriority.whenever,
      ));
      await pumpEventQueue();

      final payload = harness.client.sentPayloads.single;
      expect(
        (payload.title, payload.body, payload.category, payload.priority, payload.collapseKey),
        (
          "Sesori · Home",
          "Reminder: Renew the domain",
          NotificationCategory.sesoriInbox,
          SesoriInboxPriority.urgent,
          "${inboxNotificationId(itemId: "todo-b", announcedAt: DateTime.utc(2026, 12, 8, 9))}",
        ),
      );
      expect(payload.data?.eventType, NotificationEventType.inboxItem);
    });

    test("an item announced twice has two keys, and dealing with it takes back exactly the last one", () async {
      final harness = _newHarness();
      final items = StreamController<InboxPushItem>();
      final handled = StreamController<InboxHandledItem>();
      final listener = InboxPushListener(
        source: items.stream,
        contentBuilder: const PushNotificationContentBuilder(),
        dispatcher: harness.dispatcher,
      )..start();
      addTearDown(listener.dispose);
      final handledListener = InboxHandledPushListener(source: handled.stream, dispatcher: harness.dispatcher)..start();
      addTearDown(handledListener.dispose);
      final again = DateTime.utc(2026, 12, 8, 9);

      for (final announcedAt in [null, again]) {
        items.add((
          kind: InboxPushKind.filed,
          profileName: "Work",
          item: (kind: SesoriInboxItemKind.todo, itemId: "todo-b", profileId: "profile-work"),
          announcedAt: announcedAt,
          title: "Renew the domain",
          priority: SesoriInboxPriority.high,
        ));
      }
      handled.add((itemId: "todo-b", announcedAt: again));
      await pumpEventQueue();

      final keys = [for (final payload in harness.client.sentPayloads) payload.collapseKey];
      expect(keys.toSet(), hasLength(2));
      expect(harness.client.dismissedKeys, [keys.last]);
    });

    test("dealing with a notify_user notification takes its push back", () async {
      final harness = _newHarness();
      await harness.dispatcher.sendAgentNotification(
        todoId: "todo-1",
        kind: SesoriNotificationKind.requested,
        agentId: null,
        senderName: "Sesori",
        title: "Flight under €500",
        body: "Lisbon, 12 March, €420.",
      );
      harness.dispatcher.dispatchInboxItemHandled(itemId: "todo-1", announcedAt: null);
      await pumpEventQueue();
      expect(harness.client.dismissedKeys, [harness.client.sentPayloads.single.collapseKey]);
    });

    test("an auth server that can't take pushes back is logged once", () async {
      final harness = _newHarness(
        client: FakePushNotificationClient()..dismissError = const PushSendException(statusCode: 404),
      );
      final buffer = _BufferingStdout();
      final previousLevel = Log.level;
      Log.level = LogLevel.debug;
      addTearDown(() => Log.level = previousLevel);
      await IOOverrides.runZoned(
        () async {
          harness.dispatcher.dispatchInboxItemHandled(itemId: "todo-1", announcedAt: null);
          harness.dispatcher.dispatchInboxItemHandled(itemId: "todo-2", announcedAt: null);
          await pumpEventQueue();
        },
        stdout: () => buffer,
        stderr: () => buffer,
      );
      expect(harness.client.dismissedKeys, hasLength(2));
      expect("take notifications back".allMatches(buffer.text), hasLength(1));
      expect(buffer.text, isNot(contains("send error")));
    });

    group("agent notification", () {
      Future<PushSendOutcome> send({required PushDispatcher dispatcher}) {
        return dispatcher.sendAgentNotification(
          todoId: "todo-${"c" * 32}",
          kind: SesoriNotificationKind.urgent,
          agentId: "agent-1",
          senderName: "SEO",
          title: "Production is down",
          body: "The API answers 502 since 09:00.",
        );
      }

      test("carries its sender and is collapsed per To-do under its kind's category", () async {
        final harness = _newHarness();
        expect(
          await send(dispatcher: harness.dispatcher),
          isA<PushSent>().having((sent) => sent.devices, "devices", 1),
        );

        final payload = harness.client.sentPayloads.single;
        expect((payload.title, payload.body), ("SEO: Production is down", "The API answers 502 since 09:00."));
        expect(payload.category, NotificationCategory.agentUrgent);
        expect(payload.priority, isNull);
        expect(payload.collapseKey, "${inboxNotificationId(itemId: "todo-${"c" * 32}", announcedAt: null)}");
        expect(payload.data?.eventType, NotificationEventType.agentNotification);
        expect(payload.data?.agentId, "agent-1");
        expect(payload.data?.sessionId, isNull);
      });

      test("a requested one goes under its own category", () async {
        final harness = _newHarness();
        await harness.dispatcher.sendAgentNotification(
          todoId: "todo-1",
          kind: SesoriNotificationKind.requested,
          agentId: null,
          senderName: "Sesori",
          title: "Flight under €500",
          body: "Lisbon, 12 March, €420.",
        );
        final payload = harness.client.sentPayloads.single;
        expect(payload.category, NotificationCategory.agentRequested);
        expect(payload.data?.agentId, isNull);
      });

      test("each outcome of the auth server maps to a result", () async {
        final cases = <(SendNotificationResponse, PushSendOutcome)>[
          (
            const SendNotificationResponse(devicesNotified: 2, outcome: NotificationSendOutcome.sent),
            const PushSent(devices: 2),
          ),
          for (final (outcome, reason) in [
            (NotificationSendOutcome.noDevice, PushUndeliveredReason.noDevice),
            (NotificationSendOutcome.turnedOff, PushUndeliveredReason.turnedOff),
            (NotificationSendOutcome.pushError, PushUndeliveredReason.pushError),
            (NotificationSendOutcome.permissionDenied, PushUndeliveredReason.permissionDenied),
            (NotificationSendOutcome.inactiveDevices, PushUndeliveredReason.inactiveDevices),
          ])
            (
              SendNotificationResponse(devicesNotified: 0, outcome: outcome),
              PushNotDelivered(reason: reason),
            ),
          // An outcome this bridge doesn't know counts as sent only when a device took it.
          (
            const SendNotificationResponse(devicesNotified: 1, outcome: NotificationSendOutcome.unknown),
            const PushSent(devices: 1),
          ),
          (
            const SendNotificationResponse(devicesNotified: 0, outcome: NotificationSendOutcome.unknown),
            const PushNotDelivered(reason: PushUndeliveredReason.pushError),
          ),
        ];
        for (final (response, expected) in cases) {
          final harness = _newHarness(client: FakePushNotificationClient()..reply = response);
          final outcome = await send(dispatcher: harness.dispatcher);
          switch ((outcome, expected)) {
            case (PushSent(devices: final got), PushSent(devices: final want)):
              expect(got, want, reason: "${response.outcome}");
            case (PushNotDelivered(reason: final got), PushNotDelivered(reason: final want)):
              expect(got, want, reason: "${response.outcome}");
            case _:
              fail("${response.outcome}: got $outcome, expected $expected");
          }
        }
      });

      test("a send with no answer is a push error after the timeout, sent once", () {
        fakeAsync((async) {
          final client = FakePushNotificationClient()..hang = true;
          final harness = _newHarness(client: client);
          PushSendOutcome? outcome;
          unawaited(send(dispatcher: harness.dispatcher).then((value) => outcome = value));

          async.elapse(PushDispatcher.agentNotificationTimeout - const Duration(milliseconds: 1));
          expect(outcome, isNull);
          async.elapse(const Duration(milliseconds: 1));
          expect(outcome, isA<PushNotDelivered>().having((x) => x.reason, "reason", PushUndeliveredReason.pushError));
          expect(client.sentPayloads, hasLength(1));
        });
      });

      test("a failed request is a push error, never a throw", () async {
        final harness = _newHarness(
          client: FakePushNotificationClient()..reply = const PushSendException(statusCode: 500),
        );
        final outcome = await send(dispatcher: harness.dispatcher);
        expect(outcome, isA<PushNotDelivered>().having((x) => x.reason, "reason", PushUndeliveredReason.pushError));
      });
    });

    test("M2: prunable roots trigger tracker prune", () {
      fakeAsync((async) {
        final harness = _newHarness(
          now: () => DateTime(2026, 4, 16).add(async.elapsed),
        );

        harness.listener.handleSseEvent(
          event: SesoriSseEvent.sessionCreated(info: _session(id: "root")),
          permissionAsker: null,
        );
        harness.listener.handleSseEvent(
          event: SesoriSseEvent.sessionCreated(
            info: _session(id: "child", parentID: "root"),
          ),
          permissionAsker: null,
        );
        async.elapse(const Duration(minutes: 40));
        async.flushMicrotasks();
        final logOutput = _captureLogOutput(level: LogLevel.debug, action: harness.maintenanceListener.runNow);

        expect(harness.tracker.sessionCount, equals(0));
        expect(harness.tracker.findPrunableRoots(), isEmpty);
        expect(
          logOutput,
          contains("[push] maintenance: pruned 1 idle roots; tracking 0 sessions"),
        );
      });
    });

    test("M3b: maintenance still logs its summary when root pruning throws", () {
      final tracker = ThrowingPushSessionStateTracker(
        now: DateTime.now,
        throwFindPrunableRoots: true,
      );
      final harness = _newHarness(tracker: tracker);

      final logOutput = _captureLogOutput(level: LogLevel.debug, action: harness.maintenanceListener.runNow);

      expect(logOutput, contains("[push] maintenance step 'root-prune' failed"));
      expect(logOutput, contains("findPrunableRoots boom"));
      expect(logOutput, contains("pruned 0 idle roots; tracking 0 sessions"));
    });
  });
}

({
  PushDispatcher dispatcher,
  FakePushNotificationClient client,
  PushSessionStateTracker tracker,
  InteractionPushListener listener,
  MaintenancePushListener maintenanceListener,
})
_newHarness({
  FakePushNotificationClient? client,
  PushSessionStateTracker? tracker,
  DateTime Function()? now,
  Map<String, String?> ownChats = const {},
}) {
  final resolvedClient = client ?? FakePushNotificationClient();
  final resolvedTracker = tracker ?? PushSessionStateTracker(now: now ?? DateTime.now);
  const contentBuilder = PushNotificationContentBuilder();
  final dispatcher = PushDispatcher(
    client: resolvedClient,
    tracker: resolvedTracker,
    contentBuilder: contentBuilder,
    bridgeIdProvider: FakeBridgeIdProvider("br_this_computer"),
  );
  final listener = InteractionPushListener(
    tracker: resolvedTracker,
    dispatcher: dispatcher,
    roleOfSession: ({required sessionId}) => ownChats.containsKey(sessionId) ? SesoriAgentRole.orchestrator : null,
    profileNameOfChat: ({required sessionId}) async => switch (ownChats[sessionId]) {
      null => throw StateError("no profile"),
      final name => name,
    },
  );
  final maintenanceListener = MaintenancePushListener(tracker: resolvedTracker);

  return (
    dispatcher: dispatcher,
    client: resolvedClient,
    tracker: resolvedTracker,
    listener: listener,
    maintenanceListener: maintenanceListener,
  );
}

class ThrowingPushSessionStateTracker({required super.now, final bool throwFindPrunableRoots = false})
    extends PushSessionStateTracker {
  @override
  List<String> findPrunableRoots() {
    if (throwFindPrunableRoots) {
      throw StateError("findPrunableRoots boom");
    }

    return super.findPrunableRoots();
  }
}

class FakePushNotificationClient() extends PushNotificationClient {
  final List<SendNotificationPayload> sentPayloads = [];

  /// What the next sends answer, or throw when it is an error.
  Object reply = const SendNotificationResponse(devicesNotified: 1, outcome: NotificationSendOutcome.sent);

  final List<String> dismissedKeys = [];

  /// What dismissals throw, or null when they succeed.
  PushSendException? dismissError;

  /// Whether sends never answer.
  bool hang = false;

  this
    : super(
        authBackendURL: "https://example.com",
        tokenRefreshManager: FakeTokenRefresher(token: "token"),
        client: http.Client(),
      );

  @override
  Future<SendNotificationResponse> sendNotification({required SendNotificationPayload payload}) async {
    sentPayloads.add(payload);
    if (hang) return await Completer<SendNotificationResponse>().future;
    return switch (reply) {
      final SendNotificationResponse response => response,
      final error => throw error,
    };
  }

  @override
  Future<void> dismissNotification({required DismissNotificationRequest request}) async {
    dismissedKeys.add(request.collapseKey);
    if (dismissError case final error?) throw error;
  }
}

class _BufferingStdout() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  String get text => _buffer.toString();

  @override
  void write(Object? object) {
    _buffer.write(object);
  }

  @override
  void writeln([Object? object = ""]) {
    _buffer.writeln(object);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return null;
  }
}

String _captureLogOutput({required LogLevel level, required void Function() action}) {
  final stdoutBuffer = _BufferingStdout();
  final stderrBuffer = _BufferingStdout();
  final previousLevel = Log.level;
  try {
    Log.level = level;
    IOOverrides.runZoned(
      action,
      stdout: () => stdoutBuffer,
      stderr: () => stderrBuffer,
    );
  } finally {
    Log.level = previousLevel;
  }

  // Diagnostic logs (including the maintenance summary) are written to stderr.
  return stderrBuffer.text;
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
    accountId: null,
  );
}
