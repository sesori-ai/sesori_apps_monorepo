import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/foundation/models/notification_permission.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_event.dart";
import "package:sesori_dart_core/src/platform/local_notification_client.dart";
import "package:sesori_dart_core/src/platform/notification_open_request.dart";
import "package:sesori_dart_core/src/platform/push_messaging_source.dart";
import "package:sesori_dart_core/src/platform/push_notification_message.dart";
import "package:sesori_dart_core/src/platform/route_dispatcher.dart";
import "package:sesori_dart_core/src/platform/route_source.dart";
import "package:sesori_dart_core/src/repositories/pull_request_watch_repository.dart";
import "package:sesori_dart_core/src/repositories/session_repository.dart";
import "package:sesori_dart_core/src/routing/app_routes.dart";
import "package:sesori_dart_core/src/routing/computer_switch_dispatcher.dart";
import "package:sesori_dart_core/src/routing/notification_open_dispatcher.dart";
import "package:sesori_dart_core/src/services/inbox_item_open_service.dart";
import "package:sesori_dart_core/src/services/models/sesori_computer_state.dart";
import "package:sesori_dart_core/src/services/sesori_agents_service.dart";
import "package:sesori_dart_core/src/services/sesori_chat_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../cubits/agents/sesori_agents_fixtures.dart";
import "../helpers/test_helpers.dart";

class _MockPullRequestWatchRepository() extends Mock implements PullRequestWatchRepository;

class _MockSessionRepository() extends Mock implements SessionRepository;

const SesoriComputerState _currentComputerReady = SesoriComputerState.ready(
  bridgeId: "br_current",
  sesori: SesoriState(profiles: [mainProfile, workProfile], eligibleHarnesses: []),
  openProfile: mainProfile,
);

const SesoriComputerState _currentComputerWithoutWork = SesoriComputerState.ready(
  bridgeId: "br_current",
  sesori: SesoriState(profiles: [mainProfile], eligibleHarnesses: []),
  openProfile: mainProfile,
);

const SesoriComputerState _otherComputerReady = SesoriComputerState.ready(
  bridgeId: "br_other",
  sesori: SesoriState(profiles: [mainProfile], eligibleHarnesses: []),
  openProfile: mainProfile,
);

void main() {
  group("NotificationOpenDispatcher", () {
    late FakeAuthSession authSession;
    late FakePushMessagingSource pushMessagingSource;
    late FakeLocalNotificationClient localNotificationClient;
    late RecordingRouteDispatcher routeDispatcher;
    late FakeRouteSource routeSource;
    late RecordingSelectedComputerService selectedComputerService;
    late MockSesoriProfileService profileService;
    late BehaviorSubject<SesoriComputerState> computer;
    late StreamController<void> loads;
    late MockAgentsRepository agentsRepository;
    late SesoriChatService chatService;
    late InboxItemOpenService inboxItems;
    late int chatShown;
    late NotificationOpenDispatcher dispatcher;

    setUp(() {
      authSession = FakeAuthSession(initialState: _authenticatedState());
      pushMessagingSource = FakePushMessagingSource();
      localNotificationClient = FakeLocalNotificationClient();
      routeDispatcher = RecordingRouteDispatcher();
      routeSource = FakeRouteSource();
      selectedComputerService = RecordingSelectedComputerService(routeDispatcher: routeDispatcher)
        ..target = "br_current";
      computer = BehaviorSubject.seeded(_currentComputerReady);
      profileService = MockSesoriProfileService();
      when(() => profileService.computer).thenAnswer((_) => computer.stream);
      loads = StreamController.broadcast();
      when(() => profileService.loads).thenAnswer((_) => loads.stream);
      when(() => profileService.select(profileId: any(named: "profileId"))).thenAnswer((_) async {});
      agentsRepository = MockAgentsRepository();
      chatService = SesoriChatService(profileService: profileService, routeSource: routeSource);
      inboxItems = InboxItemOpenService(profileService: profileService);
      chatShown = 0;
      chatService.showRequests.listen((_) => chatShown++);
      dispatcher = NotificationOpenDispatcher(
        authSession: authSession,
        pushMessagingSource: pushMessagingSource,
        localNotificationClient: localNotificationClient,
        routeDispatcher: routeDispatcher,
        routeSource: routeSource,
        selectedComputerService: selectedComputerService,
        computerSwitchDispatcher: ComputerSwitchDispatcher(
          selectedComputerService: selectedComputerService,
          routeDispatcher: routeDispatcher,
        ),
        profileService: profileService,
        agentsService: SesoriAgentsService(
          agentsRepository: agentsRepository,
          calendarRepository: MockCalendarRepository(),
          pullRequestWatchRepository: _MockPullRequestWatchRepository(),
          sessionRepository: _MockSessionRepository(),
          pluginManagementService: stubbedPluginManagementService(),
          profileService: profileService,
          connectionService: MockConnectionService(),
        ),
        chatService: chatService,
        inboxItemOpenService: inboxItems,
      );
    });

    tearDown(() async {
      await dispatcher.dispose();
      await chatService.dispose();
      await inboxItems.dispose();
      await authSession.dispose();
      await pushMessagingSource.dispose();
      await localNotificationClient.dispose();
      await computer.close();
      await loads.close();
    });

    group("an agent's notification", () {
      const request = NotificationOpenRequest(
        target: NotificationOpenTarget.agent(agentId: "ops"),
        accountId: null,
        bridgeId: null,
      );
      final agentPage = const AppRoute.sesoriAgent(agentId: "ops", name: null).buildPath();

      test("opens the profile that holds the agent before its page", () async {
        when(
          () => agentsRepository.listAgents(profileId: "main"),
        ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "seo", pause: null)]));
        when(
          () => agentsRepository.listAgents(profileId: "work"),
        ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "ops", pause: null)]));
        pushMessagingSource.initialOpenRequest = request;

        await dispatcher.start();
        await Future<void>.delayed(Duration.zero);

        verify(() => profileService.select(profileId: "work")).called(1);
        expect(routeDispatcher.replacedStacks.single.paths.last, agentPage);
      });

      test("a newer tap while it waits for Sesori drops it", () async {
        when(
          () => agentsRepository.listAgents(profileId: any(named: "profileId")),
        ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "ops", pause: null)]));
        computer.add(const SesoriComputerState.pending());
        await dispatcher.start();
        pushMessagingSource.emitOpen(request);
        await Future<void>.delayed(Duration.zero);

        pushMessagingSource.emitOpen(
          const NotificationOpenRequest(
            target: NotificationOpenTarget.session(projectId: "project-1", sessionId: "session-1", sessionTitle: null),
            accountId: null,
            bridgeId: "br_other",
          ),
        );
        await Future<void>.delayed(Duration.zero);
        computer.add(_currentComputerReady);
        await Future<void>.delayed(Duration.zero);
        computer.add(_otherComputerReady);
        await Future<void>.delayed(Duration.zero);

        verifyNever(() => profileService.select(profileId: any(named: "profileId")));
        expect(routeDispatcher.replacedStacks.last.paths.last, contains("session-1"));
        expect(routeDispatcher.replacedStacks.any((stack) => stack.paths.last == agentPage), isFalse);
      });

      test("a switch to another computer while it waits for Sesori drops it", () async {
        when(
          () => agentsRepository.listAgents(profileId: any(named: "profileId")),
        ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "ops", pause: null)]));
        computer.add(const SesoriComputerState.pending());
        await dispatcher.start();
        pushMessagingSource.emitOpen(request);
        await Future<void>.delayed(Duration.zero);

        selectedComputerService.target = "br_other";
        computer.add(_currentComputerReady);
        await Future<void>.delayed(Duration.zero);

        verifyNever(() => profileService.select(profileId: any(named: "profileId")));
        expect(routeDispatcher.replacedStacks, isEmpty);
      });

      test("a sign-out while it waits for Sesori drops it", () async {
        when(
          () => agentsRepository.listAgents(profileId: any(named: "profileId")),
        ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "ops", pause: null)]));
        computer.add(const SesoriComputerState.pending());
        await dispatcher.start();
        pushMessagingSource.emitOpen(request);
        await Future<void>.delayed(Duration.zero);

        authSession.emit(const AuthState.unauthenticated());
        await Future<void>.delayed(Duration.zero);
        computer.add(_currentComputerReady);
        await Future<void>.delayed(Duration.zero);

        expect(routeDispatcher.replacedStacks, isEmpty);
      });

      test("keeps the open profile when it holds the agent", () async {
        when(
          () => agentsRepository.listAgents(profileId: "main"),
        ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "ops", pause: null)]));
        pushMessagingSource.initialOpenRequest = request;

        await dispatcher.start();
        await Future<void>.delayed(Duration.zero);

        verifyNever(() => agentsRepository.listAgents(profileId: "work"));
        verifyNever(() => profileService.select(profileId: any(named: "profileId")));
        expect(routeDispatcher.replacedStacks.single.paths.last, agentPage);
      });
    });

    group("a notification from Sesori's own chat", () {
      NotificationOpenRequest request({required String bridgeId}) => NotificationOpenRequest(
        target: const NotificationOpenTarget.session(
          projectId: "scratch",
          sessionId: "sesori-session",
          sessionTitle: null,
        ),
        accountId: null,
        bridgeId: bridgeId,
      );
      final home = [const AppRoute.sesori().buildPath()];

      test("shows the chat on the home, never as a page of its own", () async {
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
        await Future<void>.delayed(Duration.zero);

        verify(() => profileService.select(profileId: "main")).called(1);
        expect(chatShown, 1);
        expect(routeDispatcher.replacedStacks.map((stack) => stack.paths), [home]);
      });

      test("waits for Sesori to load after a cold start", () async {
        computer.add(const SesoriComputerState.pending());
        pushMessagingSource.initialOpenRequest = request(bridgeId: "br_current");
        await dispatcher.start();
        await Future<void>.delayed(Duration.zero);
        expect(routeDispatcher.replacedStacks, isEmpty);

        computer.add(_currentComputerReady);
        await Future<void>.delayed(Duration.zero);
        expect(chatShown, 1);
        expect(routeDispatcher.replacedStacks.map((stack) => stack.paths), [home]);
      });

      test("opens after the first connection chooses the computer", () async {
        selectedComputerService.target = null;
        computer.add(const SesoriComputerState.pending());
        await dispatcher.start();
        pushMessagingSource.emitOpen(
          const NotificationOpenRequest(
            target: NotificationOpenTarget.session(
              projectId: "scratch",
              sessionId: "sesori-session",
              sessionTitle: null,
            ),
            accountId: null,
            bridgeId: null,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        selectedComputerService.target = "br_current";
        computer.add(_currentComputerReady);
        await Future<void>.delayed(Duration.zero);
        expect(chatShown, 1);
      });

      test("leaves the chat alone while it is already in front", () async {
        routeSource.currentLocation = const AppRoute.sesori().buildPath();
        chatService.setInFront(home: SesoriChatHome(), sessionId: "sesori-session");
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
        await Future<void>.delayed(Duration.zero);

        expect(routeDispatcher.popupDismissals, 0);
        expect(routeDispatcher.replacedStacks, isEmpty);
      });

      test("gives way to a newer tap while its profile is saved", () async {
        final saved = Completer<void>();
        when(() => profileService.select(profileId: "main")).thenAnswer((_) => saved.future);
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
        await Future<void>.delayed(Duration.zero);
        pushMessagingSource.emitOpen(
          const NotificationOpenRequest(
            target: NotificationOpenTarget.session(projectId: "p", sessionId: "newer", sessionTitle: null),
            accountId: null,
            bridgeId: "br_current",
          ),
        );
        await Future<void>.delayed(Duration.zero);
        saved.complete();
        await Future<void>.delayed(Duration.zero);

        expect(chatShown, 0);
        expect(routeDispatcher.replacedStacks.single.paths.last, contains("newer"));
      });

      test("opens its page when the app ends up on another computer", () async {
        computer.add(const SesoriComputerState.pending());
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
        await Future<void>.delayed(Duration.zero);

        selectedComputerService.target = "br_other";
        computer.add(_currentComputerReady);
        await Future<void>.delayed(Duration.zero);
        expect(chatShown, 0);
        expect(routeDispatcher.replacedStacks.single.paths.last, contains("sesori-session"));
      });

      test("on another computer switches there first", () async {
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_other"));
        await Future<void>.delayed(Duration.zero);
        expect(chatShown, 0);

        computer.add(_otherComputerReady);
        await Future<void>.delayed(Duration.zero);
        expect(selectedComputerService.selections, [
          (bridgeId: "br_other", source: ComputerSwitchSource.notification),
        ]);
        expect(chatShown, 1);
        expect(routeDispatcher.replacedStacks.map((stack) => stack.paths), [home, home]);
      });
    });

    group("an Inbox item's notification", () {
      const work = NotificationOpenInboxItem(kind: SesoriInboxItemKind.todo, itemId: "todo-1", profileId: "work");
      final home = [const AppRoute.sesori().buildPath()];

      NotificationOpenRequest request({required String bridgeId, NotificationOpenInboxItem item = work}) =>
          NotificationOpenRequest(target: item, accountId: null, bridgeId: bridgeId);

      SesoriComputerState ready({required String bridgeId, required SesoriProfileSummary open}) =>
          SesoriComputerState.ready(
            bridgeId: bridgeId,
            sesori: const SesoriState(profiles: [mainProfile, workProfile], eligibleHarnesses: []),
            openProfile: open,
          );

      /// Opens the picked profile, as the real service does.
      void selectOpens() => when(() => profileService.select(profileId: "work")).thenAnswer((_) async {
        computer.add(ready(bridgeId: "br_current", open: workProfile));
      });

      test("after a cold start waits for Sesori, opens the item's profile and hands the item to the home", () async {
        selectOpens();
        computer.add(const SesoriComputerState.pending());
        pushMessagingSource.initialOpenRequest = request(bridgeId: "br_current");
        await dispatcher.start();
        await pumpEventQueue();
        expect(routeDispatcher.replacedStacks.map((stack) => stack.paths), [home]);
        expect(inboxItems.ready.value, isNull);

        computer.add(_currentComputerReady);
        await pumpEventQueue();
        verify(() => profileService.select(profileId: "work")).called(1);
        // Kept for a home that mounts only now.
        expect(inboxItems.ready.value?.item, work);
      });

      test("on another computer switches there first", () async {
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_other"));
        await pumpEventQueue();
        expect(selectedComputerService.selections, [
          (bridgeId: "br_other", source: ComputerSwitchSource.notification),
        ]);
        expect(inboxItems.ready.value, isNull);

        computer.add(ready(bridgeId: "br_other", open: workProfile));
        await pumpEventQueue();
        expect(inboxItems.ready.value?.item, work);
      });

      test("of a profile added while the app was away opens once the profiles are loaded again", () async {
        computer.add(_currentComputerWithoutWork);
        when(() => profileService.refresh()).thenAnswer((_) async {
          computer.add(_currentComputerReady);
          loads.add(null);
        });
        selectOpens();
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
        await pumpEventQueue();

        verify(() => profileService.select(profileId: "work")).called(1);
        expect(inboxItems.ready.value?.item, work);
      });

      test("of a profile that is gone is left to the open one once the profiles loaded", () async {
        when(() => profileService.refresh()).thenAnswer((_) async {});
        const gone = NotificationOpenInboxItem(kind: SesoriInboxItemKind.page, itemId: "p", profileId: "gone");
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_current", item: gone));
        await pumpEventQueue();

        // The profiles couldn't be loaded, so it isn't known to be gone yet.
        verify(() => profileService.refresh()).called(1);
        expect(inboxItems.ready.value, isNull);

        loads.add(null);
        await pumpEventQueue();
        verifyNever(() => profileService.select(profileId: any(named: "profileId")));
        expect(inboxItems.ready.value?.item, gone);
      });

      test("already in front stays as it is, and one covered opens again", () async {
        routeSource.inboxItemInFront = "todo-1";
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
        await pumpEventQueue();
        expect(routeDispatcher.popupDismissals, 0);
        expect(routeDispatcher.replacedStacks, isEmpty);

        routeSource.inboxItemInFront = null;
        pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
        await pumpEventQueue();
        expect(routeDispatcher.replacedStacks, hasLength(1));
      });

      for (final (name, moveOn) in [
        (
          "a newer tap",
          () => pushMessagingSource.emitOpen(
            const NotificationOpenRequest(target: NotificationOpenTarget.home(), accountId: null, bridgeId: null),
          ),
        ),
        ("moving to another profile", () => computer.add(ready(bridgeId: "br_current", open: mainProfile))),
        ("moving to another computer", () => computer.add(_otherComputerReady)),
      ]) {
        test("is dropped by $name", () async {
          selectOpens();
          await dispatcher.start();
          pushMessagingSource.emitOpen(request(bridgeId: "br_current"));
          await pumpEventQueue();
          final asked = inboxItems.ready.value;
          expect(asked, isNotNull);

          moveOn();
          await pumpEventQueue();
          expect(inboxItems.ready.value, isNull);
          if (asked != null) expect(inboxItems.take(request: asked), isFalse);
        });
      }
    });

    group("several folded notifications", () {
      NotificationOpenRequest request({required String? profileId}) => NotificationOpenRequest(
        target: NotificationOpenTarget.inbox(profileId: profileId),
        accountId: null,
        bridgeId: "br_current",
      );

      test("open the Inbox of the profile named, without an item", () async {
        when(() => profileService.select(profileId: "work")).thenAnswer((_) async {
          computer.add(
            const SesoriComputerState.ready(
              bridgeId: "br_current",
              sesori: SesoriState(profiles: [mainProfile, workProfile], eligibleHarnesses: []),
              openProfile: workProfile,
            ),
          );
        });
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(profileId: "work"));
        await pumpEventQueue();

        verify(() => profileService.select(profileId: "work")).called(1);
        final asked = inboxItems.ready.value;
        expect(asked, isNotNull);
        expect(asked?.item, isNull);
        expect(routeDispatcher.replacedStacks.map((stack) => stack.paths), [
          [const AppRoute.sesori().buildPath()],
        ]);
      });

      test("open the open profile's Inbox when none names a profile", () async {
        await dispatcher.start();
        pushMessagingSource.emitOpen(request(profileId: null));
        await pumpEventQueue();

        verifyNever(() => profileService.select(profileId: any(named: "profileId")));
        expect(inboxItems.ready.value, isNotNull);
      });
    });

    test("rebuilds the home -> detail stack through route dispatcher", () async {
      pushMessagingSource.initialOpenRequest = const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-1",
          sessionTitle: "Weekly planning",
        ),
        accountId: null,
        bridgeId: null,
      );

      await dispatcher.start();
      await Future<void>.delayed(Duration.zero);

      expect(routeDispatcher.replacedStacks, hasLength(1));
      final stack = routeDispatcher.replacedStacks.single;
      expect(
        stack.paths,
        equals([
          const AppRoute.sesori().buildPath(),
          const AppRoute.sessionDetail(
            projectId: "project-1",
            projectName: null,
            sessionId: "session-1",
            sessionTitle: "Weekly planning",
            readOnly: false,
          ).buildPath(),
        ]),
      );
    });

    test("a push for the current computer opens without switching", () async {
      pushMessagingSource.initialOpenRequest = const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-1",
          sessionTitle: "Weekly planning",
        ),
        accountId: null,
        bridgeId: "br_current",
      );

      await dispatcher.start();
      await Future<void>.delayed(Duration.zero);

      expect(selectedComputerService.selections, isEmpty);
      expect(routeDispatcher.replacedStacks.single.paths.last, contains("session-1"));
    });

    test("a push for another computer switches to it, then opens the session", () async {
      // The session on top has the same id on the previous computer; it must
      // not keep the app there.
      routeSource.currentLocation = "/sessions/project-1/session-1";
      pushMessagingSource.initialOpenRequest = const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-1",
          sessionTitle: "Weekly planning",
        ),
        accountId: null,
        bridgeId: "br_other",
      );

      await dispatcher.start();
      await Future<void>.delayed(Duration.zero);
      computer.add(_otherComputerReady);
      await Future<void>.delayed(Duration.zero);

      expect(selectedComputerService.selections, [(bridgeId: "br_other", source: ComputerSwitchSource.notification)]);
      // The switch lands on the home before it retargets, and the session
      // stack is built only after the retarget.
      expect(selectedComputerService.stacksBeforeSelect, [1]);
      expect(routeDispatcher.replacedStacks, hasLength(2));
      expect(routeDispatcher.replacedStacks.first.paths, [const AppRoute.sesori().buildPath()]);
      expect(
        routeDispatcher.replacedStacks.last.paths.last,
        const AppRoute.sessionDetail(
          projectId: "project-1",
          projectName: null,
          sessionId: "session-1",
          sessionTitle: "Weekly planning",
          readOnly: false,
        ).buildPath(),
      );
    });

    test("a push without a computer id opens on the current computer", () async {
      pushMessagingSource.initialOpenRequest = const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-1",
          sessionTitle: "Weekly planning",
        ),
        accountId: null,
        bridgeId: null,
      );

      await dispatcher.start();
      await Future<void>.delayed(Duration.zero);

      expect(selectedComputerService.selections, isEmpty);
      expect(routeDispatcher.replacedStacks, hasLength(1));
    });

    test("leaves the stack alone when that session detail is already on top", () async {
      // Display-only query parameters differ from what the notification would
      // build; they must not defeat the match.
      routeSource.currentLocation = "/sessions/project-1/session-1?readOnly=false&title=Renamed";
      pushMessagingSource.initialOpenRequest = const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-1",
          sessionTitle: "Weekly planning",
        ),
        accountId: null,
        bridgeId: null,
      );

      await dispatcher.start();
      await Future<void>.delayed(Duration.zero);

      // Rebuilding would tear down the live screen and force a full reload
      // before the prompt could show; the mounted screen already surfaces it.
      expect(routeDispatcher.replacedStacks, isEmpty);
    });

    test("latest pending notification wins after auth replay", () async {
      authSession.emit(const AuthState.unauthenticated());
      final initialOpenCompleter = Completer<NotificationOpenRequest?>();
      pushMessagingSource.initialOpenRequestFuture = initialOpenCompleter.future;

      final startFuture = dispatcher.start();
      initialOpenCompleter.complete(
        const NotificationOpenRequest(
          target: NotificationOpenTarget.session(
            projectId: "project-1",
            sessionId: "session-1",
            sessionTitle: "First title",
          ),
          accountId: null,
          bridgeId: null,
        ),
      );
      await startFuture;

      localNotificationClient.emitOpen(
        const NotificationOpenRequest(
          target: NotificationOpenTarget.session(
            projectId: "project-2",
            sessionId: "session-2",
            sessionTitle: "Latest title",
          ),
          accountId: null,
          bridgeId: null,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      authSession.emit(_authenticatedState());
      await Future<void>.delayed(Duration.zero);

      expect(routeDispatcher.replacedStacks, hasLength(1));
      expect(
        routeDispatcher.replacedStacks.single.paths.last,
        equals(
          const AppRoute.sessionDetail(
            projectId: "project-2",
            projectName: null,
            sessionId: "session-2",
            sessionTitle: "Latest title",
            readOnly: false,
          ).buildPath(),
        ),
      );
    });

    test("same-target reopen still rebuilds stack", () async {
      await dispatcher.start();

      const request = NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-1",
          sessionTitle: "Weekly planning",
        ),
        accountId: null,
        bridgeId: null,
      );
      pushMessagingSource.emitOpen(request);
      await Future<void>.delayed(Duration.zero);
      pushMessagingSource.emitOpen(request);
      await Future<void>.delayed(Duration.zero);

      expect(routeDispatcher.replacedStacks, hasLength(2));
      expect(
        routeDispatcher.replacedStacks.map((stack) => stack.paths.last).toList(),
        everyElement(
          const AppRoute.sessionDetail(
            projectId: "project-1",
            projectName: null,
            sessionId: "session-1",
            sessionTitle: "Weekly planning",
            readOnly: false,
          ).buildPath(),
        ),
      );
    });

    test("late initial opens are ignored after dispose", () async {
      final initialOpenCompleter = Completer<NotificationOpenRequest?>();
      pushMessagingSource.initialOpenRequestFuture = initialOpenCompleter.future;

      final startFuture = dispatcher.start();
      await dispatcher.dispose();
      initialOpenCompleter.complete(
        const NotificationOpenRequest(
          target: NotificationOpenTarget.session(
            projectId: "project-1",
            sessionId: "session-1",
            sessionTitle: "Late title",
          ),
          accountId: null,
          bridgeId: null,
        ),
      );
      await startFuture;

      expect(routeDispatcher.replacedStacks, isEmpty);
    });
  });
}

class FakePushMessagingSource() implements PushMessagingSource {
  final StreamController<PushNotificationMessage> _foregroundMessageController =
      StreamController<PushNotificationMessage>.broadcast();
  final StreamController<NotificationOpenRequest> _notificationOpenedController =
      StreamController<NotificationOpenRequest>.broadcast();
  NotificationOpenRequest? initialOpenRequest;
  Future<NotificationOpenRequest?>? initialOpenRequestFuture;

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
  Future<void> register() async {}

  @override
  Future<void> unregister() async {}

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationOpenRequest?> getInitialNotificationOpen() {
    return initialOpenRequestFuture ?? Future<NotificationOpenRequest?>.value(initialOpenRequest);
  }

  @override
  Stream<NotificationOpenRequest> get notificationOpenedStream => _notificationOpenedController.stream;

  @override
  Stream<String> get registeredFidStream => const Stream<String>.empty();

  void emitOpen(NotificationOpenRequest request) => _notificationOpenedController.add(request);

  Future<void> dispose() async {
    await _foregroundMessageController.close();
    await _notificationOpenedController.close();
  }
}

class FakeLocalNotificationClient() implements LocalNotificationClient {
  final StreamController<NotificationOpenRequest> _notificationOpenedController =
      StreamController<NotificationOpenRequest>.broadcast();
  NotificationOpenRequest? initialOpenRequest;
  Future<NotificationOpenRequest?>? initialOpenRequestFuture;

  @override
  Future<void> cancelForSession({required String sessionId}) async {}

  @override
  Future<void> cancelForInboxItem({required int notificationId}) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<NotificationOpenRequest?> getInitialNotificationOpen() {
    return initialOpenRequestFuture ?? Future<NotificationOpenRequest?>.value(initialOpenRequest);
  }

  @override
  Future<void> initialize() async {}

  @override
  Stream<NotificationOpenRequest> get notificationOpenedStream => _notificationOpenedController.stream;

  void emitOpen(NotificationOpenRequest request) => _notificationOpenedController.add(request);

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
  }) async {}

  @override
  Future<void> dispose() async {
    await _notificationOpenedController.close();
  }
}

class RecordingRouteDispatcher() implements RouteDispatcher {
  final List<RouteStack> replacedStacks = <RouteStack>[];

  @override
  String get homePath => const AppRoute.sesori().buildPath();

  @override
  void dismissPopups() => popupDismissals++;

  @override
  void returnToSignIn() => throw UnimplementedError();

  @override
  void returnHome() => replaceStack(stack: RouteStack(paths: [homePath]));

  int popupDismissals = 0;

  @override
  void replaceStack({required RouteStack stack}) {
    replacedStacks.add(stack);
  }
}

class RecordingSelectedComputerService({required final RecordingRouteDispatcher _routeDispatcher})
    extends FakeSelectedComputerService {
  String? target;
  final List<({String bridgeId, ComputerSwitchSource source})> selections = [];
  final List<int> stacksBeforeSelect = [];

  @override
  Future<String?> targetBridgeId() async => target;

  @override
  Future<void> select({required String bridgeId, required ComputerSwitchSource source}) async {
    stacksBeforeSelect.add(_routeDispatcher.replacedStacks.length);
    selections.add((bridgeId: bridgeId, source: source));
    target = bridgeId;
  }
}

class FakeRouteSource() implements RouteSource {
  @override
  String? currentLocation;

  @override
  bool get isRouteCovered => false;

  @override
  String? inboxItemInFront;

  final BehaviorSubject<AppRouteDef?> _currentRoute = BehaviorSubject.seeded(null);

  @override
  ValueStream<AppRouteDef?> get currentRouteStream => _currentRoute.stream;
}

AuthState _authenticatedState() {
  return const AuthState.authenticated(
    user: AuthUser(
      id: "user-1",
      provider: AuthProvider.github,
      providerUserId: "provider-user-1",
      providerUsername: "alex",
      email: null,
    ),
  );
}
