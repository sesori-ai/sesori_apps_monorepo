import "dart:async";

import "package:meta/meta.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/foundation/models/notification_permission.dart";
import "package:sesori_dart_core/src/platform/lifecycle_source.dart";
import "package:sesori_dart_core/src/platform/local_notification_client.dart";
import "package:sesori_dart_core/src/platform/notification_open_request.dart";
import "package:sesori_dart_core/src/platform/push_messaging_source.dart";
import "package:sesori_dart_core/src/platform/push_notification_message.dart";
import "package:sesori_dart_core/src/platform/route_source.dart";
import "package:sesori_dart_core/src/services/foreground_notification_dispatcher.dart";
import "package:sesori_dart_core/src/services/notification_preferences_service.dart";
import "package:sesori_dart_core/src/services/sesori_chat_service.dart";
import "package:sesori_dart_core/src/testing/test_helpers.dart" show FakeLifecycleSource, MockConnectionService;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../cubits/agents/sesori_agents_fixtures.dart";

const _config = ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: "here");

void main() {
  group("ForegroundNotificationDispatcher", () {
    late FakeNotificationPreferencesService preferencesService;
    late RecordingLocalNotificationClient localNotificationClient;
    late FakePushMessagingSource pushMessagingSource;
    late _MockRouteSource routeSource;
    late FakeLifecycleSource lifecycleSource;
    late MockConnectionService connectionService;
    late SesoriChatService chatService;
    late ForegroundNotificationDispatcher dispatcher;

    setUp(() {
      preferencesService = FakeNotificationPreferencesService();
      localNotificationClient = RecordingLocalNotificationClient();
      pushMessagingSource = FakePushMessagingSource();
      routeSource = _MockRouteSource();
      when(() => routeSource.currentLocation).thenReturn("/sessions/project-1/session-1");
      when(() => routeSource.isRouteCovered).thenReturn(false);
      lifecycleSource = FakeLifecycleSource();
      connectionService = MockConnectionService();
      when(() => connectionService.currentStatus).thenReturn(
        const ConnectionStatus.connected(
          config: _config,
          health: HealthResponse(healthy: true, version: "1.0.0", filesystemAccessDegraded: false),
        ),
      );
      chatService = SesoriChatService(profileService: MockSesoriProfileService(), routeSource: routeSource);
      dispatcher = ForegroundNotificationDispatcher(
        notificationPreferencesService: preferencesService,
        localNotificationClient: localNotificationClient,
        pushMessagingSource: pushMessagingSource,
        routeSource: routeSource,
        lifecycleSource: lifecycleSource,
        connectionService: connectionService,
        chatService: chatService,
      );
    });

    tearDown(() async {
      await dispatcher.dispose();
      await pushMessagingSource.dispose();
      await localNotificationClient.dispose();
      await lifecycleSource.dispose();
    });

    Future<void> push({required Map<String, dynamic> data}) async {
      await dispatcher.start();
      pushMessagingSource.emitForegroundMessage(
        PushNotificationMessage(
          data: {"category": "ai_interaction", ...data},
          title: "Weekly planning",
          body: "Which day works best?",
          collapseKey: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);
    }

    test("foreground messages dispatch local notifications through preferences", () async {
      preferencesService.enabledCategories[NotificationCategory.aiInteraction] = true;
      await dispatcher.start();

      pushMessagingSource.emitForegroundMessage(
        const PushNotificationMessage(
          data: {
            "category": "ai_interaction",
            "eventType": "question_asked",
            "sessionId": "session-1",
            "projectId": "project-1",
            "bridgeId": "br_workstation",
          },
          title: "Weekly planning",
          body: "Agent finished its turn",
          collapseKey: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(localNotificationClient.shownNotifications, hasLength(1));
      expect(
        localNotificationClient.shownNotifications.single,
        equals(
          const ShownNotification(
            title: "Weekly planning",
            body: "Agent finished its turn",
            category: NotificationCategory.aiInteraction,
            sessionId: "session-1",
            projectId: "project-1",
            sessionTitle: "Weekly planning",
            bridgeId: "br_workstation",
            agentId: null,
            inboxItem: null,
          ),
        ),
      );
    });

    test("a task's can't-start push is shown with no session", () async {
      await dispatcher.start();

      pushMessagingSource.emitForegroundMessage(
        const PushNotificationMessage(
          data: {
            "category": "ai_interaction",
            "eventType": "scheduled_task_run_failed",
            "taskId": "stk_1",
            "bridgeId": "br_workstation",
          },
          title: "Morning summary",
          body: "Couldn't start this run.",
          collapseKey: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(localNotificationClient.shownNotifications, [
        const ShownNotification(
          title: "Morning summary",
          body: "Couldn't start this run.",
          category: NotificationCategory.aiInteraction,
          sessionId: null,
          projectId: null,
          sessionTitle: null,
          bridgeId: "br_workstation",
          agentId: null,
          inboxItem: null,
        ),
      ]);
    });

    test("an agent notification keeps its agent, so its tap opens the agent's page", () async {
      preferencesService.enabledCategories[NotificationCategory.agentUrgent] = true;
      await dispatcher.start();

      pushMessagingSource.emitForegroundMessage(
        const PushNotificationMessage(
          data: {
            "category": "agent_urgent",
            "eventType": "agent_notification",
            "agentId": "agt_reviewer",
            "bridgeId": "br_workstation",
          },
          title: "Reviewer: Production is down",
          body: "The API returns 500 on every request.",
          collapseKey: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(localNotificationClient.shownNotifications, [
        const ShownNotification(
          title: "Reviewer: Production is down",
          body: "The API returns 500 on every request.",
          category: NotificationCategory.agentUrgent,
          sessionId: null,
          projectId: null,
          sessionTitle: null,
          bridgeId: "br_workstation",
          agentId: "agt_reviewer",
          inboxItem: null,
        ),
      ]);
    });

    test("an Inbox notification keeps its item, so its tap opens it", () async {
      await dispatcher.start();

      pushMessagingSource.emitForegroundMessage(
        const PushNotificationMessage(
          data: {
            "category": "sesori_inbox",
            "eventType": "inbox_item",
            "bridgeId": "br_workstation",
            "inboxItemId": "page-1",
            "inboxItemKind": "page",
            "profileId": "main",
          },
          title: "Sesori",
          body: "Which photo?",
          collapseKey: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        localNotificationClient.shownNotifications.single.inboxItem,
        const NotificationOpenInboxItem(kind: SesoriInboxItemKind.page, itemId: "page-1", profileId: "main"),
      );
    });

    group("a push for the page on screen", () {
      for (final (name, location, ids, shown) in [
        ("the open session", "/sessions/project-1/session-1?sessionTitle=Plan", _sessionIds, false),
        ("another session", "/sessions/project-1/session-2", _sessionIds, true),
        ("a session shown read-only", "/sessions/project-1/session-1?readOnly=true", _sessionIds, true),
        ("the open agent", "/sesori/agents/agent-1?name=Rowan", _agentIds, false),
        ("another agent", "/sesori/agents/agent-2", _agentIds, true),
        ("Sesori itself on the home", "/sesori", const <String, dynamic>{}, true),
      ]) {
        test("$name is ${shown ? "shown" : "not shown"}", () async {
          when(() => routeSource.currentLocation).thenReturn(location);
          await push(data: {...ids, "bridgeId": "here"});
          expect(localNotificationClient.shownNotifications, hasLength(shown ? 1 : 0));
        });
      }

      group("from Sesori's own chat", () {
        setUp(() => when(() => routeSource.currentLocation).thenReturn("/sesori"));

        test("is not shown while that chat is in front", () async {
          chatService.setInFront(home: SesoriChatHome(), sessionId: "session-1");
          await push(data: {..._sessionIds, "bridgeId": "here"});
          expect(localNotificationClient.shownNotifications, isEmpty);
        });

        test("shows while another tab is in front", () async {
          chatService.setInFront(home: SesoriChatHome(), sessionId: null);
          await push(data: {..._sessionIds, "bridgeId": "here"});
          expect(localNotificationClient.shownNotifications, hasLength(1));
        });

        test("shows while another profile's chat is in front", () async {
          chatService.setInFront(home: SesoriChatHome(), sessionId: "session-2");
          await push(data: {..._sessionIds, "bridgeId": "here"});
          expect(localNotificationClient.shownNotifications, hasLength(1));
        });

        test("is not shown when the home it replaced is gone", () async {
          final oldHome = SesoriChatHome();
          chatService
            ..setInFront(home: oldHome, sessionId: "session-1")
            ..setInFront(home: SesoriChatHome(), sessionId: "session-1")
            ..removeHome(home: oldHome);
          await push(data: {..._sessionIds, "bridgeId": "here"});
          expect(localNotificationClient.shownNotifications, isEmpty);
        });

        test("shows while a page lies over the home", () async {
          chatService.setInFront(home: SesoriChatHome(), sessionId: "session-1");
          when(() => routeSource.currentLocation).thenReturn("/settings");
          await push(data: {..._sessionIds, "bridgeId": "here"});
          expect(localNotificationClient.shownNotifications, hasLength(1));
        });

        test("shows while a menu or sheet covers that chat", () async {
          chatService.setInFront(home: SesoriChatHome(), sessionId: "session-1");
          when(() => routeSource.isRouteCovered).thenReturn(true);
          await push(data: {..._sessionIds, "bridgeId": "here"});
          expect(localNotificationClient.shownNotifications, hasLength(1));
        });
      });

      test("shows under a sheet or dialog", () async {
        when(() => routeSource.isRouteCovered).thenReturn(true);
        await push(data: {..._sessionIds, "bridgeId": "here"});
        expect(localNotificationClient.shownNotifications, hasLength(1));
      });

      test("shows while the app is not in focus", () async {
        lifecycleSource.emitState(LifecycleState.inactive);
        await push(data: {..._sessionIds, "bridgeId": "here"});
        expect(localNotificationClient.shownNotifications, hasLength(1));
      });

      test("shows without a live connection, as the page gets no updates", () async {
        when(() => connectionService.currentStatus).thenReturn(const ConnectionStatus.connectionLost(config: _config));
        await push(data: {..._sessionIds, "bridgeId": "here"});
        expect(localNotificationClient.shownNotifications, hasLength(1));
      });

      for (final bridgeId in ["elsewhere", null]) {
        test("shows when it names computer $bridgeId", () async {
          await push(data: {..._sessionIds, "bridgeId": ?bridgeId});
          expect(localNotificationClient.shownNotifications, hasLength(1));
        });
      }
    });

    for (final (collapseKey, notificationId) in [("66783357", 66783357), ("page-1", null), (null, null)]) {
      test("the banner of a push with key $collapseKey is shown under $notificationId", () async {
        await dispatcher.start();
        pushMessagingSource.emitForegroundMessage(
          PushNotificationMessage(
            data: const {
              "category": "sesori_inbox",
              "eventType": "inbox_item",
              "inboxItemId": "page-1",
              "inboxItemKind": "page",
              "profileId": "main",
            },
            title: "Work",
            body: "Which colour?",
            collapseKey: collapseKey,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(localNotificationClient.shownNotificationIds, [notificationId]);
      });
    }

    test("a silent push clears the notification it names and shows nothing, whatever the preferences", () async {
      preferencesService.enabledCategories[NotificationCategory.sesoriInbox] = false;
      await push(
        data: {"category": "sesori_inbox", "eventType": "notification_dismissed", "collapseKey": "66783357"},
      );

      expect(localNotificationClient.cancelledNotificationIds, [66783357]);
      expect(localNotificationClient.shownNotifications, isEmpty);
    });

    test("disabled category suppresses local notification", () async {
      preferencesService.enabledCategories[NotificationCategory.aiInteraction] = false;
      await dispatcher.start();

      pushMessagingSource.emitForegroundMessage(
        const PushNotificationMessage(
          data: {
            "category": "ai_interaction",
            "eventType": "question_asked",
            "sessionId": "session-1",
            "projectId": "project-1",
          },
          title: "Weekly planning",
          body: "Agent finished its turn",
          collapseKey: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(localNotificationClient.shownNotifications, isEmpty);
    });
  });
}

const _sessionIds = <String, dynamic>{"projectId": "project-1", "sessionId": "session-1"};
const _agentIds = <String, dynamic>{"agentId": "agent-1"};

class _MockRouteSource() extends Mock implements RouteSource;

class FakeNotificationPreferencesService() extends Mock implements NotificationPreferencesService {
  final Map<NotificationCategory, bool> enabledCategories = <NotificationCategory, bool>{};

  @override
  Future<bool> isEnabled({required NotificationCategory category}) async {
    return enabledCategories[category] ?? true;
  }
}

class RecordingLocalNotificationClient() implements LocalNotificationClient {
  final StreamController<NotificationOpenRequest> _notificationOpenedController =
      StreamController<NotificationOpenRequest>.broadcast();
  final List<ShownNotification> shownNotifications = <ShownNotification>[];
  final List<int?> shownNotificationIds = <int?>[];
  final List<int> cancelledNotificationIds = <int>[];

  @override
  Future<void> cancelForSession({required String sessionId}) async {}

  @override
  Future<void> cancelForInboxItem({required int notificationId}) async => cancelledNotificationIds.add(notificationId);

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> dispose() async {
    await _notificationOpenedController.close();
  }

  @override
  Future<NotificationOpenRequest?> getInitialNotificationOpen() async => null;

  @override
  Future<void> initialize() async {}

  @override
  Stream<NotificationOpenRequest> get notificationOpenedStream => _notificationOpenedController.stream;

  @override
  Future<void> show({
    required String title,
    required String body,
    required NotificationCategory category,
    required String? sessionId,
    required String? projectId,
    required String? sessionTitle,
    required String? accountId,
    required String? bridgeId,
    required String? agentId,
    required NotificationOpenInboxItem? inboxItem,
    required int? notificationId,
  }) async {
    shownNotificationIds.add(notificationId);
    shownNotifications.add(
      ShownNotification(
        title: title,
        body: body,
        category: category,
        sessionId: sessionId,
        projectId: projectId,
        sessionTitle: sessionTitle,
        bridgeId: bridgeId,
        agentId: agentId,
        inboxItem: inboxItem,
      ),
    );
  }
}

class FakePushMessagingSource() implements PushMessagingSource {
  final StreamController<PushNotificationMessage> _foregroundMessageController =
      StreamController<PushNotificationMessage>.broadcast();
  final StreamController<NotificationOpenRequest> _notificationOpenedController =
      StreamController<NotificationOpenRequest>.broadcast();

  Future<void> dispose() async {
    await _foregroundMessageController.close();
    await _notificationOpenedController.close();
  }

  void emitForegroundMessage(PushNotificationMessage message) => _foregroundMessageController.add(message);

  @override
  bool get canRequestPermission => false;

  @override
  Future<void> requestPermission() async {}

  @override
  DevicePlatform get devicePlatform => DevicePlatform.android;

  @override
  Future<NotificationPermission> notificationPermission() async => NotificationPermission.granted;

  @override
  Stream<PushNotificationMessage> get foregroundMessageStream => _foregroundMessageController.stream;

  @override
  Future<NotificationOpenRequest?> getInitialNotificationOpen() async => null;

  @override
  Future<void> register() async {}

  @override
  Future<void> unregister() async {}

  @override
  Future<void> initialize() async {}

  @override
  Stream<NotificationOpenRequest> get notificationOpenedStream => _notificationOpenedController.stream;

  @override
  Stream<String> get registeredFidStream => const Stream<String>.empty();
}

@immutable
class const ShownNotification({
  required final String title,
  required final String body,
  required final NotificationCategory category,
  required final String? sessionId,
  required final String? projectId,
  required final String? sessionTitle,
  required final String? bridgeId,
  required final String? agentId,
  required final NotificationOpenInboxItem? inboxItem,
}) {
  @override
  bool operator ==(Object other) {
    return other is ShownNotification &&
        other.title == title &&
        other.body == body &&
        other.category == category &&
        other.sessionId == sessionId &&
        other.projectId == projectId &&
        other.sessionTitle == sessionTitle &&
        other.bridgeId == bridgeId &&
        other.agentId == agentId &&
        other.inboxItem == inboxItem;
  }

  @override
  int get hashCode =>
      Object.hash(title, body, category, sessionId, projectId, sessionTitle, bridgeId, agentId, inboxItem);
}
