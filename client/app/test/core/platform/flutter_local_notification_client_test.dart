import "dart:async";
import "dart:convert";

import "package:flutter_local_notifications/flutter_local_notifications.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/platform/android_notification_group_client.dart";
import "package:sesori_mobile/core/platform/flutter_local_notification_client.dart";
import "package:sesori_shared/sesori_shared.dart";

class MockFlutterLocalNotificationsPlugin() extends Mock implements FlutterLocalNotificationsPlugin;

class MockAndroidNotificationGroupClient() extends Mock implements AndroidNotificationGroupClient;

void main() {
  setUpAll(() {
    registerFallbackValue(
      const InitializationSettings(
        android: AndroidInitializationSettings("@drawable/ic_notification"),
        iOS: DarwinInitializationSettings(),
      ),
    );
  });

  late MockFlutterLocalNotificationsPlugin mockPlugin;
  late MockAndroidNotificationGroupClient androidGroup;
  late FlutterLocalNotificationClient client;

  setUp(() {
    mockPlugin = MockFlutterLocalNotificationsPlugin();
    androidGroup = MockAndroidNotificationGroupClient();
    client = FlutterLocalNotificationClient(plugin: mockPlugin, androidGroup: androidGroup);
    when(mockPlugin.getNotificationAppLaunchDetails).thenAnswer((_) async => null);
    when(
      () => mockPlugin.initialize(
        settings: any(named: "settings"),
        onDidReceiveNotificationResponse: any(named: "onDidReceiveNotificationResponse"),
      ),
    ).thenAnswer((_) async => true);
  });

  tearDown(() => client.dispose());

  group("initialize", () {
    test("starts without the native permission prompt", () async {
      await client.initialize();

      final settings =
          verify(
                () => mockPlugin.initialize(
                  settings: captureAny(named: "settings"),
                  onDidReceiveNotificationResponse: any(named: "onDidReceiveNotificationResponse"),
                ),
              ).captured.single
              as InitializationSettings;
      expect(settings.iOS?.requestAlertPermission, isFalse);
      expect(settings.iOS?.requestSoundPermission, isFalse);
      expect(settings.iOS?.requestBadgePermission, isFalse);
    });

    test("coalesces concurrent native initialization", () async {
      final nativeInitialization = Completer<bool?>();
      when(
        () => mockPlugin.initialize(
          settings: any(named: "settings"),
          onDidReceiveNotificationResponse: any(named: "onDidReceiveNotificationResponse"),
        ),
      ).thenAnswer((_) => nativeInitialization.future);

      final first = client.initialize();
      final second = client.initialize();
      nativeInitialization.complete(true);
      await Future.wait<void>(<Future<void>>[first, second]);

      verify(mockPlugin.getNotificationAppLaunchDetails).called(1);
      verify(
        () => mockPlugin.initialize(
          settings: any(named: "settings"),
          onDidReceiveNotificationResponse: any(named: "onDidReceiveNotificationResponse"),
        ),
      ).called(1);
    });

    test("retries after native initialization fails", () async {
      var attempts = 0;
      when(
        () => mockPlugin.initialize(
          settings: any(named: "settings"),
          onDidReceiveNotificationResponse: any(named: "onDidReceiveNotificationResponse"),
        ),
      ).thenAnswer((_) async {
        if (attempts++ == 0) {
          throw StateError("native initialization failed");
        }
        return true;
      });

      await expectLater(client.initialize(), throwsStateError);
      await client.initialize();

      verify(
        () => mockPlugin.initialize(
          settings: any(named: "settings"),
          onDidReceiveNotificationResponse: any(named: "onDidReceiveNotificationResponse"),
        ),
      ).called(2);
    });
  });

  group("a tap on the entry Android folds several notifications into", () {
    const tap = NotificationResponse(
      id: AndroidNotificationGroupClient.summaryId,
      notificationResponseType: NotificationResponseType.selectedNotification,
    );

    test("opens the Inbox of the newest one's profile", () async {
      when(androidGroup.newest).thenAnswer((_) async => (bridgeId: "br_1", profileId: "work"));
      final opened = client.notificationOpenedStream.first;
      await client.handleNotificationResponseForTesting(tap);

      final request = await opened;
      expect(request.target, const NotificationOpenTarget.inbox(profileId: "work"));
      expect(request.bridgeId, "br_1");
    });

    test("does so with the app closed", () async {
      when(androidGroup.newest).thenAnswer((_) async => (bridgeId: "br_1", profileId: "work"));
      when(mockPlugin.getNotificationAppLaunchDetails).thenAnswer(
        (_) async => const NotificationAppLaunchDetails(true, notificationResponse: tap),
      );
      await client.initialize();

      final request = await client.getInitialNotificationOpen();
      expect(request?.target, const NotificationOpenTarget.inbox(profileId: "work"));
      expect(request?.bridgeId, "br_1");
    });

    test("still opens an Inbox when the newest one can't be read", () async {
      when(androidGroup.newest).thenThrow(Exception("channel boom"));
      final opened = client.notificationOpenedStream.first;
      await client.handleNotificationResponseForTesting(tap);

      expect((await opened).target, const NotificationOpenTarget.inbox(profileId: null));
    });
  });

  group("cancel", () {
    test("calls plugin.cancel with the notification ID", () async {
      when(() => mockPlugin.cancel(id: 42, tag: null)).thenAnswer((_) async {});

      await client.cancel(id: 42, tag: null);

      verify(() => mockPlugin.cancel(id: 42, tag: null)).called(1);
    });

    test("cancelAll delegates to the plugin", () async {
      when(mockPlugin.cancelAll).thenAnswer((_) async {});

      await client.cancelAll();

      verify(mockPlugin.cancelAll).called(1);
    });

    test("cancelForSession dismisses the deterministic session notification ID", () async {
      const sessionId = "ses_abc";
      final expectedId = sessionNotificationId(sessionId: sessionId);
      when(
        () => mockPlugin.cancel(
          id: any(named: "id"),
          tag: any(named: "tag"),
        ),
      ).thenAnswer((_) async {});

      await client.cancelForSession(sessionId: sessionId);

      // On a non-Android host the integer id covers foreground + iOS
      // delivered notifications; the Android (tag, 0) sweep is a no-op here.
      verify(() => mockPlugin.cancel(id: expectedId, tag: null)).called(1);
    });

    test("cancelForInboxItem dismisses that number", () async {
      when(
        () => mockPlugin.cancel(
          id: any(named: "id"),
          tag: any(named: "tag"),
        ),
      ).thenAnswer((_) async {});

      await client.cancelForInboxItem(notificationId: 66783357);

      verify(() => mockPlugin.cancel(id: 66783357, tag: null)).called(1);
    });

    test("cancelForSession swallows plugin cancel failures", () async {
      when(
        () => mockPlugin.cancel(
          id: any(named: "id"),
          tag: any(named: "tag"),
        ),
      ).thenThrow(Exception("cancel boom"));

      await client.cancelForSession(sessionId: "ses_abc");

      verify(
        () => mockPlugin.cancel(
          id: any(named: "id"),
          tag: any(named: "tag"),
        ),
      ).called(1);
    });
  });

  group("show", () {
    void stubPluginShow() {
      when(
        () => mockPlugin.show(
          id: any(named: "id"),
          title: any(named: "title"),
          body: any(named: "body"),
          notificationDetails: any(named: "notificationDetails"),
          payload: any(named: "payload"),
        ),
      ).thenAnswer((_) async {});
    }

    test("with sessionId uses deterministic ID", () async {
      stubPluginShow();

      const sessionId = "ses_abc";
      const category = NotificationCategory.aiInteraction;
      final expectedId = sessionNotificationId(sessionId: sessionId);

      await client.show(
        title: "Test Title",
        body: "Test Body",
        category: category,
        sessionId: sessionId,
        projectId: null,
        sessionTitle: null,
        accountId: null,
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      );

      verify(
        () => mockPlugin.show(
          id: expectedId,
          title: any(named: "title"),
          body: any(named: "body"),
          notificationDetails: any(named: "notificationDetails"),
          payload: any(named: "payload"),
        ),
      ).called(1);
    });

    test("an Inbox item's banner uses the number of its filing when its push has none", () async {
      stubPluginShow();

      await client.show(
        title: "Test Title",
        body: "Test Body",
        category: NotificationCategory.sesoriInbox,
        sessionId: null,
        projectId: null,
        sessionTitle: null,
        accountId: null,
        bridgeId: null,
        agentId: null,
        inboxItem: const NotificationOpenInboxItem(itemId: "page-1", kind: SesoriInboxItemKind.page, profileId: "main"),
        notificationId: null,
      );

      verify(
        () => mockPlugin.show(
          id: inboxNotificationId(itemId: "page-1", announcedAt: null),
          title: any(named: "title"),
          body: any(named: "body"),
          notificationDetails: any(named: "notificationDetails"),
          payload: any(named: "payload"),
        ),
      ).called(1);
    });

    test(
      "dismissing the filing leaves the banner of an item that came back, dismissing its return removes it",
      () async {
        final shown = <int>{};
        when(
          () => mockPlugin.show(
            id: any(named: "id"),
            title: any(named: "title"),
            body: any(named: "body"),
            notificationDetails: any(named: "notificationDetails"),
            payload: any(named: "payload"),
          ),
        ).thenAnswer((invocation) async {
          if (invocation.namedArguments[#id] case final int id) shown.add(id);
        });
        when(
          () => mockPlugin.cancel(
            id: any(named: "id"),
            tag: any(named: "tag"),
          ),
        ).thenAnswer((invocation) async => shown.remove(invocation.namedArguments[#id]));
        final returned = inboxNotificationId(itemId: "page-1", announcedAt: DateTime.utc(2026, 12, 31));

        await client.show(
          title: "Test Title",
          body: "Test Body",
          category: NotificationCategory.sesoriInbox,
          sessionId: null,
          projectId: null,
          sessionTitle: null,
          accountId: null,
          bridgeId: null,
          agentId: null,
          inboxItem: const NotificationOpenInboxItem(
            itemId: "page-1",
            kind: SesoriInboxItemKind.page,
            profileId: "main",
          ),
          notificationId: returned,
        );
        await client.cancelForInboxItem(notificationId: inboxNotificationId(itemId: "page-1", announcedAt: null));
        expect(shown, {returned});

        await client.cancelForInboxItem(notificationId: returned);
        expect(shown, isEmpty);
      },
    );

    test("without sessionId uses millisecond fallback IDs", () async {
      stubPluginShow();

      await client.show(
        title: "T1",
        body: "B1",
        category: NotificationCategory.systemUpdate,
        sessionId: null,
        projectId: null,
        sessionTitle: null,
        accountId: null,
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      );
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await client.show(
        title: "T2",
        body: "B2",
        category: NotificationCategory.systemUpdate,
        sessionId: null,
        projectId: null,
        sessionTitle: null,
        accountId: null,
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      );

      final capturedIds = verify(
        () => mockPlugin.show(
          id: captureAny(named: "id"),
          title: any(named: "title"),
          body: any(named: "body"),
          notificationDetails: any(named: "notificationDetails"),
          payload: any(named: "payload"),
        ),
      ).captured.cast<int>();

      expect(capturedIds, hasLength(2));
      expect(capturedIds.first, isNot(equals(capturedIds.last)));
    });

    test("payload preserves sessionTitle for newer notifications", () async {
      stubPluginShow();

      await client.show(
        title: "Visible Title",
        body: "Body",
        category: NotificationCategory.aiInteraction,
        sessionId: "s1",
        projectId: "p1",
        sessionTitle: "Session Title",
        accountId: null,
        bridgeId: "br_workstation",
        agentId: null,
        inboxItem: null,
        notificationId: null,
      );

      final captured = verify(
        () => mockPlugin.show(
          id: any(named: "id"),
          title: any(named: "title"),
          body: any(named: "body"),
          notificationDetails: any(named: "notificationDetails"),
          payload: captureAny(named: "payload"),
        ),
      ).captured;

      final payloadJson = captured.single as String?;
      expect(payloadJson, isNotNull);
      final decoded = jsonDecode(payloadJson ?? fail("notification has no payload")) as Map<String, dynamic>;
      expect(decoded["sessionId"], equals("s1"));
      expect(decoded["projectId"], equals("p1"));
      expect(decoded["sessionTitle"], equals("Session Title"));
      expect(decoded["bridgeId"], equals("br_workstation"));
    });

    test("a shown notification that names no session opens Sesori's home", () async {
      stubPluginShow();

      await client.show(
        title: "Nightly cleanup",
        body: "Body",
        category: NotificationCategory.aiInteraction,
        sessionId: null,
        projectId: null,
        sessionTitle: null,
        accountId: null,
        bridgeId: "br_workstation",
        agentId: null,
        inboxItem: null,
        notificationId: null,
      );
      final payload =
          verify(
                () => mockPlugin.show(
                  id: any(named: "id"),
                  title: any(named: "title"),
                  body: any(named: "body"),
                  notificationDetails: any(named: "notificationDetails"),
                  payload: captureAny(named: "payload"),
                ),
              ).captured.single
              as String;

      final request = client.notificationOpenFromPayloadForTesting(payload: payload);

      expect(request?.target, const NotificationOpenTarget.home());
    });

    test("a shown agent notification opens that agent's page when tapped", () async {
      stubPluginShow();

      await client.show(
        title: "Reviewer: Production is down",
        body: "Body",
        category: NotificationCategory.agentUrgent,
        sessionId: null,
        projectId: null,
        sessionTitle: null,
        accountId: null,
        bridgeId: "br_workstation",
        agentId: "agt_reviewer",
        inboxItem: null,
        notificationId: null,
      );
      final payload =
          verify(
                () => mockPlugin.show(
                  id: any(named: "id"),
                  title: any(named: "title"),
                  body: any(named: "body"),
                  notificationDetails: any(named: "notificationDetails"),
                  payload: captureAny(named: "payload"),
                ),
              ).captured.single
              as String;

      final request = client.notificationOpenFromPayloadForTesting(payload: payload);

      expect(request?.target, const NotificationOpenTarget.agent(agentId: "agt_reviewer"));
    });

    test("a shown Inbox notification opens its item when tapped", () async {
      const item = NotificationOpenInboxItem(kind: SesoriInboxItemKind.page, itemId: "page-1", profileId: "main");
      stubPluginShow();

      await client.show(
        title: "Sesori",
        body: "Body",
        category: NotificationCategory.sesoriInbox,
        sessionId: null,
        projectId: null,
        sessionTitle: null,
        accountId: null,
        bridgeId: "br_workstation",
        agentId: null,
        inboxItem: item,
        notificationId: null,
      );
      final payload =
          verify(
                () => mockPlugin.show(
                  id: any(named: "id"),
                  title: any(named: "title"),
                  body: any(named: "body"),
                  notificationDetails: any(named: "notificationDetails"),
                  payload: captureAny(named: "payload"),
                ),
              ).captured.single
              as String;

      final request = client.notificationOpenFromPayloadForTesting(payload: payload);

      expect(request?.target, item);
    });
  });

  group("LocalNotificationPayload serialization", () {
    test("toJson includes sessionTitle", () {
      const event = LocalNotificationPayload(
        sessionId: "ses_1",
        projectId: "proj_1",
        sessionTitle: "Title",
        accountId: null,
        bridgeId: null,
        agentId: null,
        inboxItemId: null,
        inboxItemKind: null,
        profileId: null,
      );

      expect(
        event.toJson(),
        equals({
          "sessionId": "ses_1",
          "projectId": "proj_1",
          "sessionTitle": "Title",
        }),
      );
    });

    test("fromJson stays backward compatible when sessionTitle is missing", () {
      final event = LocalNotificationPayload.fromJson({
        "sessionId": "ses_1",
        "projectId": "proj_1",
      });

      expect(event.sessionId, equals("ses_1"));
      expect(event.projectId, equals("proj_1"));
      expect(event.sessionTitle, isNull);
    });
  });

  group("notificationOpenFromPayloadForTesting", () {
    test("normalizes valid payload into core open request", () {
      final request = client.notificationOpenFromPayloadForTesting(
        payload: jsonEncode({
          "sessionId": "ses_123",
          "projectId": "proj_456",
          "sessionTitle": "Warm title",
          "bridgeId": "br_workstation",
        }),
      );

      if (request == null) fail("payload did not open a session");
      expect(
        request.target,
        const NotificationOpenTarget.session(projectId: "proj_456", sessionId: "ses_123", sessionTitle: "Warm title"),
      );
      expect(request.bridgeId, equals("br_workstation"));
    });

    test("accepts legacy payloads without sessionTitle", () {
      final request = client.notificationOpenFromPayloadForTesting(
        payload: jsonEncode({
          "sessionId": "ses_legacy",
          "projectId": "proj_legacy",
        }),
      );

      if (request == null) fail("legacy payload did not open a session");
      expect(
        request.target,
        const NotificationOpenTarget.session(projectId: "proj_legacy", sessionId: "ses_legacy", sessionTitle: null),
      );
    });

    test("returns null for malformed payloads", () {
      final request = client.notificationOpenFromPayloadForTesting(
        payload: "not-valid-json{{{",
      );

      expect(request, isNull);
    });
  });
}
