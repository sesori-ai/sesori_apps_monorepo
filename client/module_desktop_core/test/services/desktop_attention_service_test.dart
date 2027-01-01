import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _user = AuthUser(
  id: "user-1",
  provider: AuthProvider.github,
  providerUserId: "provider-user-1",
  providerUsername: "alex",
  email: null,
);

const _otherUser = AuthUser(
  id: "user-2",
  provider: AuthProvider.github,
  providerUserId: "provider-user-2",
  providerUsername: "sam",
  email: null,
);

const _session = Session(
  approvalOverride: null,
  autoContinuation: null,
  id: "session-root",
  pluginId: "pi",
  projectID: "project-1",
  directory: "/private/project",
  parentID: null,
  title: "Fix the build",
  time: null,
  promptDefaults: null,
  branchName: null,
  lastUserActivityAt: null,
  pinOrder: null,
  scheduledTask: null,
  interruption: null,
  forkedFrom: null,
  accountId: null,
);

const SesoriComputerState _computerReady = SesoriComputerState.ready(
  bridgeId: "computer-a",
  sesori: SesoriState(profiles: [_profile], eligibleHarnesses: []),
  openProfile: _profile,
);
const _profile = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "scratch",
    sessionNumber: 1,
    sessionId: "sesori-session",
  ),
);

void main() {
  setUpAll(() {
    registerFallbackValue(NotificationCategory.unknown);
    registerFallbackValue(RouteStack(paths: const <String>[]));
  });

  late _MockConnectionService connectionService;
  late _MockSessionRepository sessionRepository;
  late _MockLocalNotificationClient localNotificationClient;
  late _MockWindowHost windowHost;
  late _MockDesktopInstanceRepository desktopInstanceRepository;
  late _MockAuthSession authSession;
  late _MockRouteDispatcher routeDispatcher;
  late _MockRouteSource routeSource;
  late StreamController<SseEvent> connectionEvents;
  late StreamController<WindowHostState> windowStates;
  late StreamController<NotificationOpenRequest> notificationOpens;
  late BehaviorSubject<AuthState> authStates;
  late _MockSesoriProfileService profileService;
  late SesoriChatService chatService;
  late DesktopAttentionService service;

  setUp(() {
    connectionService = _MockConnectionService();
    sessionRepository = _MockSessionRepository();
    localNotificationClient = _MockLocalNotificationClient();
    windowHost = _MockWindowHost();
    desktopInstanceRepository = _MockDesktopInstanceRepository();
    authSession = _MockAuthSession();
    routeDispatcher = _MockRouteDispatcher();
    when(() => routeDispatcher.homePath).thenReturn(const AppRoute.sesori().buildPath());
    routeSource = _MockRouteSource();
    connectionEvents = StreamController<SseEvent>.broadcast(sync: true);
    windowStates = StreamController<WindowHostState>.broadcast(sync: true);
    notificationOpens = StreamController<NotificationOpenRequest>.broadcast(sync: true);
    authStates = BehaviorSubject<AuthState>.seeded(const AuthState.authenticated(user: _user));

    when(() => connectionService.events).thenAnswer((_) => connectionEvents.stream);
    when(() => windowHost.currentState).thenReturn(WindowHostState.hidden);
    when(() => windowHost.states).thenAnswer((_) => windowStates.stream);
    when(() => desktopInstanceRepository.readAttentionPreference()).thenAnswer(
      (_) async => DesktopAttentionPreference.enabled,
    );
    when(localNotificationClient.initialize).thenAnswer((_) async {});
    when(localNotificationClient.getInitialNotificationOpen).thenAnswer((_) async => null);
    when(localNotificationClient.cancelAll).thenAnswer((_) async {});
    when(() => localNotificationClient.notificationOpenedStream).thenAnswer((_) => notificationOpens.stream);
    when(() => authSession.currentState).thenAnswer((_) => authStates.value);
    when(() => authSession.authStateStream).thenAnswer((_) => authStates.stream);
    when(authSession.hasLocallyValidSession).thenAnswer((_) async => false);
    when(() => routeSource.currentLocation).thenReturn("/sessions");
    when(() => routeSource.isRouteCovered).thenReturn(false);
    when(() => routeDispatcher.replaceStack(stack: any(named: "stack"))).thenReturn(null);
    when(() => windowHost.show()).thenAnswer((_) async {});
    when(
      () => localNotificationClient.cancelForSession(sessionId: any(named: "sessionId")),
    ).thenAnswer((_) async {});

    profileService = _MockSesoriProfileService();
    when(() => profileService.computer).thenAnswer((_) => BehaviorSubject.seeded(_computerReady).stream);
    when(() => profileService.select(profileId: any(named: "profileId"))).thenAnswer((_) async {});
    chatService = SesoriChatService(profileService: profileService, routeSource: routeSource);
    service = DesktopAttentionService(
      connectionService: connectionService,
      sessionRepository: sessionRepository,
      localNotificationClient: localNotificationClient,
      windowHost: windowHost,
      desktopInstanceRepository: desktopInstanceRepository,
      authSession: authSession,
      routeDispatcher: routeDispatcher,
      routeSource: routeSource,
      chatService: chatService,
    );
  });

  tearDown(() async {
    await service.dispose();
    await connectionEvents.close();
    await windowStates.close();
    await notificationOpens.close();
    await authStates.close();
  });

  test("starts the local client and restores the desktop preference", () async {
    when(() => desktopInstanceRepository.readAttentionPreference()).thenAnswer(
      (_) async => DesktopAttentionPreference.disabled,
    );

    await service.start();
    await _flushAsync();

    expect(service.currentPreference, DesktopAttentionPreference.disabled);
    verify(localNotificationClient.initialize).called(1);
    verify(localNotificationClient.getInitialNotificationOpen).called(1);
  });

  test("subscribes before initialization can emit a Linux launch open", () async {
    when(localNotificationClient.initialize).thenAnswer((_) async {
      notificationOpens.add(
        const NotificationOpenRequest(
          target: NotificationOpenTarget.session(
            projectId: "project-1",
            sessionId: "session-root",
            sessionTitle: "Fix the build",
          ),
          accountId: "user-1",
          bridgeId: null,
        ),
      );
    });

    await service.start();
    await _flushAsync();

    verify(() => windowHost.show()).called(1);
    verify(() => routeDispatcher.replaceStack(stack: any(named: "stack"))).called(1);
  });

  test("tracks window state while native initialization is pending", () async {
    final initialization = Completer<void>();
    when(() => windowHost.currentState).thenReturn(WindowHostState.focused);
    when(localNotificationClient.initialize).thenAnswer((_) => initialization.future);
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});

    final start = service.start();
    await _flushAsync();
    windowStates.add(WindowHostState.unfocused);
    initialization.complete();
    await start;
    connectionEvents.add(_permissionAsked());
    await pumpEventQueue(times: 20);

    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: "session-root",
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  for (final initializationFails in <bool>[false, true]) {
    test("start returns and captures attention during native initialization (failure: $initializationFails)", () async {
      final initialization = Completer<void>();
      var attempts = 0;
      when(localNotificationClient.initialize).thenAnswer((_) {
        attempts++;
        return attempts == 1 ? initialization.future : Future<void>.value();
      });
      when(
        () => sessionRepository.getSession(sessionId: "session-root"),
      ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
      when(
        () => localNotificationClient.show(
          title: any(named: "title"),
          body: any(named: "body"),
          category: any(named: "category"),
          sessionId: any(named: "sessionId"),
          projectId: any(named: "projectId"),
          sessionTitle: any(named: "sessionTitle"),
          accountId: any(named: "accountId"),
          bridgeId: any(named: "bridgeId"),
          agentId: any(named: "agentId"),
          inboxItem: any(named: "inboxItem"),
          notificationId: any(named: "notificationId"),
        ),
      ).thenAnswer((_) async {});

      try {
        await service.start().timeout(const Duration(seconds: 1));
        connectionEvents.add(_permissionAsked());
        await _flushAsync();
      } finally {
        if (initializationFails) {
          initialization.completeError(StateError("Native initialization unavailable"));
        } else {
          initialization.complete();
        }
      }
      await pumpEventQueue(times: 20);

      expect(attempts, initializationFails ? 2 : 1);
      verify(
        () => localNotificationClient.show(
          title: any(named: "title"),
          body: "Permission approval needed",
          category: any(named: "category"),
          sessionId: "session-root",
          projectId: any(named: "projectId"),
          sessionTitle: any(named: "sessionTitle"),
          accountId: "user-1",
          bridgeId: null,
          agentId: null,
          inboxItem: null,
          notificationId: null,
        ),
      ).called(1);
    });
  }

  test("startup failure retries captured attention only once if native support remains unavailable", () async {
    final initialization = Completer<void>();
    var attempts = 0;
    when(localNotificationClient.initialize).thenAnswer((_) {
      attempts++;
      if (attempts == 1) {
        return initialization.future;
      }
      throw StateError("Native initialization still unavailable");
    });
    await service.start();
    connectionEvents.add(_permissionAsked());
    await _flushAsync();
    initialization.completeError(StateError("Native initialization unavailable"));
    await pumpEventQueue(times: 20);

    expect(attempts, 2);
    verifyNever(() => sessionRepository.getSession(sessionId: any(named: "sessionId")));
  });

  for (final disposeService in <bool>[false, true]) {
    test("cleanup excludes pending initialization (dispose: $disposeService)", () async {
      final initialization = Completer<void>();
      when(localNotificationClient.initialize).thenAnswer((_) => initialization.future);
      await service.start();
      connectionEvents.add(_permissionAsked());
      await _flushAsync();
      try {
        final cleanup = disposeService ? service.dispose() : service.suspendAndClearForLogout();
        await cleanup.timeout(const Duration(seconds: 1));
        expect(initialization.isCompleted, isFalse);
        if (!disposeService) {
          verify(localNotificationClient.cancelAll).called(1);
          service.completeSuccessfulLogout();
        }
      } finally {
        initialization.complete();
      }
      await _flushAsync();

      verifyNever(() => sessionRepository.getSession(sessionId: any(named: "sessionId")));
    });
  }

  for (final initializationFails in <bool>[false, true]) {
    test("late native startup (failure: $initializationFails) consumes but drops opens after disposal", () async {
      final initialization = Completer<void>();
      when(localNotificationClient.initialize).thenAnswer((_) => initialization.future);
      when(localNotificationClient.getInitialNotificationOpen).thenAnswer(
        (_) async => const NotificationOpenRequest(
          target: NotificationOpenTarget.session(projectId: "project-1", sessionId: "session-root", sessionTitle: null),
          accountId: "user-1",
          bridgeId: null,
        ),
      );
      final start = service.start();
      await _flushAsync();
      await service.dispose().timeout(const Duration(seconds: 1));

      if (initializationFails) {
        initialization.completeError(StateError("Native initialization unavailable"));
      } else {
        initialization.complete();
      }
      await start;
      await _flushAsync();

      verify(localNotificationClient.getInitialNotificationOpen).called(1);
      verifyNever(() => windowHost.show());
      verifyNever(() => routeDispatcher.replaceStack(stack: any(named: "stack")));
    });
  }

  test("does not route a startup open after disposal while window focus is pending", () async {
    final windowFocus = Completer<void>();
    when(() => windowHost.show()).thenAnswer((_) => windowFocus.future);
    when(localNotificationClient.getInitialNotificationOpen).thenAnswer(
      (_) async => const NotificationOpenRequest(
        target: NotificationOpenTarget.session(projectId: "project-1", sessionId: "session-root", sessionTitle: null),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await service.start();
    await _flushAsync();
    await service.dispose();
    windowFocus.complete();
    await _flushAsync();

    verify(() => windowHost.show()).called(1);
    verifyNever(() => routeDispatcher.replaceStack(stack: any(named: "stack")));
  });

  test("retries transient native initialization on a later attention event", () async {
    var initializationAttempts = 0;
    when(localNotificationClient.initialize).thenAnswer((_) async {
      initializationAttempts++;
      if (initializationAttempts == 1) {
        throw StateError("native initialization unavailable");
      }
    });
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});

    await service.start();
    connectionEvents.add(_permissionAsked());
    await pumpEventQueue(times: 20);

    verify(localNotificationClient.initialize).called(2);
    verify(
      () => localNotificationClient.show(
        title: "Fix the build",
        body: "Permission approval needed",
        category: NotificationCategory.aiInteraction,
        sessionId: "session-root",
        projectId: "project-1",
        sessionTitle: "Fix the build",
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  test("suppresses attention while the window is focused", () async {
    when(() => windowHost.currentState).thenReturn(WindowHostState.focused);
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();

    verifyNever(() => sessionRepository.getSession(sessionId: any(named: "sessionId")));
    verifyNever(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    );
  });

  test("suppresses attention while the persisted preference is disabled", () async {
    when(() => desktopInstanceRepository.readAttentionPreference()).thenAnswer(
      (_) async => DesktopAttentionPreference.disabled,
    );
    await service.start();

    connectionEvents.add(_questionAsked());
    await _flushAsync();

    verifyNever(() => sessionRepository.getSession(sessionId: any(named: "sessionId")));
  });

  test("shows pending attention after the focused window becomes unfocused", () async {
    when(() => windowHost.currentState).thenReturn(WindowHostState.focused);
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();
    verifyNever(() => sessionRepository.getSession(sessionId: any(named: "sessionId")));

    windowStates.add(WindowHostState.unfocused);
    await pumpEventQueue(times: 20);

    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: "session-root",
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  for (final (:profileName, :sessionId, :title) in [
    (profileName: "Work", sessionId: "sesori-session", title: "Sesori · Work"),
    (
      profileName: "*Side* [x](y) `#1` _z_ <b>",
      sessionId: "sesori-session",
      title: "Sesori · *Side* [x](y) `#1` _z_ <b>",
    ),
    (
      profileName: "The very long name of a profile for all the work of the week",
      sessionId: "sesori-session",
      title: "Sesori · The very long name of a profile for all the work of the week",
    ),
    (profileName: "Work", sessionId: "session-root", title: "Fix the build"),
    // Sesori has not loaded, so its chat can't be told from others.
    (profileName: null, sessionId: "sesori-session", title: "Fix the build"),
  ]) {
    test("an alert of $sessionId is titled '$title' with the profile $profileName", () async {
      final profile = profileName == null ? null : _profile.copyWith(name: profileName);
      final computer = BehaviorSubject.seeded(
        profile == null
            ? const SesoriComputerState.pending()
            : SesoriComputerState.ready(
                bridgeId: "computer-a",
                sesori: SesoriState(profiles: [profile], eligibleHarnesses: const []),
                openProfile: profile,
              ),
      );
      addTearDown(computer.close);
      when(() => profileService.computer).thenAnswer((_) => computer.stream);
      when(
        () => sessionRepository.getSession(sessionId: sessionId),
      ).thenAnswer((_) async => ApiResponse<Session>.success(_session.copyWith(id: sessionId)));
      final shown = <({Object? title, Object? body})>[];
      when(
        () => localNotificationClient.show(
          title: any(named: "title"),
          body: any(named: "body"),
          category: any(named: "category"),
          sessionId: any(named: "sessionId"),
          projectId: any(named: "projectId"),
          sessionTitle: any(named: "sessionTitle"),
          accountId: any(named: "accountId"),
          bridgeId: any(named: "bridgeId"),
          agentId: any(named: "agentId"),
          inboxItem: any(named: "inboxItem"),
          notificationId: any(named: "notificationId"),
        ),
      ).thenAnswer((call) async {
        shown.add((title: call.namedArguments[#title], body: call.namedArguments[#body]));
      });
      await service.start();

      connectionEvents.add(
        SseEvent(
          data: SesoriSseEvent.questionAsked(
            id: "question-own",
            sessionID: sessionId,
            displaySessionId: null,
            questions: const [],
          ),
        ),
      );
      await pumpEventQueue(times: 20);

      expect(shown, [(title: title, body: "Question waiting for your response")]);
    });
  }

  test("alerts once of a request that stays open while the window is left again and again", () async {
    when(() => windowHost.currentState).thenReturn(WindowHostState.focused);
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();
    verifyNever(() => sessionRepository.getSession(sessionId: any(named: "sessionId")));

    Future<void> leave() async {
      windowStates
        ..add(WindowHostState.focused)
        ..add(WindowHostState.unfocused);
      await pumpEventQueue(times: 20);
    }

    await leave();
    await leave();
    await leave();
    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: "session-root",
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);

    // Something new still alerts.
    windowStates.add(WindowHostState.focused);
    connectionEvents.add(_questionAsked());
    await leave();
    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: "session-root",
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  test("shows pending attention after the preference is re-enabled", () async {
    when(() => desktopInstanceRepository.readAttentionPreference()).thenAnswer(
      (_) async => DesktopAttentionPreference.disabled,
    );
    when(
      () => desktopInstanceRepository.writeAttentionPreference(
        preference: DesktopAttentionPreference.enabled,
      ),
    ).thenAnswer((_) async {});
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_questionAsked());
    await _flushAsync();
    await service.setPreference(preference: DesktopAttentionPreference.enabled);
    await pumpEventQueue(times: 20);

    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: "Question waiting for your response",
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  test("shows pending attention after authentication restoration", () async {
    authStates.add(const AuthState.initial());
    when(authSession.hasLocallyValidSession).thenAnswer((_) async => true);
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();
    authStates.add(const AuthState.authenticated(user: _user));
    await pumpEventQueue(times: 20);

    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  test("shows category-only permission attention for a hidden window", () async {
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();

    verify(
      () => localNotificationClient.show(
        title: "Fix the build",
        body: "Permission approval needed",
        category: NotificationCategory.aiInteraction,
        sessionId: "session-root",
        projectId: "project-1",
        sessionTitle: "Fix the build",
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  test("classifies question attention independently of its payload", () async {
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_questionAsked());
    await _flushAsync();

    verify(
      () => localNotificationClient.show(
        title: "Fix the build",
        body: "Question waiting for your response",
        category: NotificationCategory.aiInteraction,
        sessionId: "session-root",
        projectId: "project-1",
        sessionTitle: "Fix the build",
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  test("title lookup failure suppresses the notification", () async {
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.error(ApiError.generic()));
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();

    verifyNever(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    );
  });

  test("rechecks focus after an asynchronous title lookup", () async {
    final response = Completer<ApiResponse<Session>>();
    when(() => sessionRepository.getSession(sessionId: "session-root")).thenAnswer((_) => response.future);
    await service.start();

    connectionEvents.add(_questionAsked());
    windowStates.add(WindowHostState.focused);
    response.complete(ApiResponse<Session>.success(_session));
    await _flushAsync();

    verifyNever(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    );
  });

  test("a resolved request cannot reappear after its title lookup completes", () async {
    final response = Completer<ApiResponse<Session>>();
    when(() => sessionRepository.getSession(sessionId: "session-root")).thenAnswer((_) => response.future);
    await service.start();

    connectionEvents.add(_permissionAsked());
    connectionEvents.add(_permissionReplied(requestId: "permission-1"));
    response.complete(ApiResponse<Session>.success(_session));
    await _flushAsync();

    verify(() => localNotificationClient.cancelForSession(sessionId: "session-root")).called(1);
    verifyNever(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    );
  });

  test("resolution waits for a started native alert before cancelling it", () async {
    final nativeWrite = Completer<void>();
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) => nativeWrite.future);
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();
    connectionEvents.add(_permissionReplied(requestId: "permission-1"));
    await _flushAsync();
    verifyNever(() => localNotificationClient.cancelForSession(sessionId: "session-root"));

    nativeWrite.complete();
    await _flushAsync();
    verify(() => localNotificationClient.cancelForSession(sessionId: "session-root")).called(1);
  });

  test("serializes a replacement alert after the resolved alert cancellation", () async {
    final cancellation = Completer<void>();
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    when(
      () => localNotificationClient.cancelForSession(sessionId: "session-root"),
    ).thenAnswer((_) => cancellation.future);
    await service.start();

    connectionEvents.add(_permissionAsked());
    await pumpEventQueue(times: 20);
    connectionEvents.add(_permissionReplied(requestId: "permission-1"));
    await pumpEventQueue(times: 20);
    verify(() => localNotificationClient.cancelForSession(sessionId: "session-root")).called(1);

    connectionEvents.add(_questionAsked());
    await pumpEventQueue(times: 20);
    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: "Permission approval needed",
        category: any(named: "category"),
        sessionId: "session-root",
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).called(1);

    cancellation.complete();
    await pumpEventQueue(times: 20);
    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: "Question waiting for your response",
        category: any(named: "category"),
        sessionId: "session-root",
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).called(1);
  });

  test("serializes native writes so the latest request owns the session alert", () async {
    final firstWrite = Completer<void>();
    var showCalls = 0;
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) {
      showCalls++;
      return showCalls == 1 ? firstWrite.future : Future<void>.value();
    });
    await service.start();

    connectionEvents.add(_permissionAsked());
    await pumpEventQueue(times: 20);
    expect(showCalls, 1);

    connectionEvents.add(_questionAsked());
    await pumpEventQueue(times: 20);
    expect(showCalls, 1);

    firstWrite.complete();
    await pumpEventQueue(times: 20);
    expect(showCalls, 2);
    final bodies = verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: captureAny(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).captured;
    expect(
      bodies,
      <String>[
        "Permission approval needed",
        "Question waiting for your response",
      ],
    );
  });

  test("keeps a session alert until its last outstanding request resolves", () async {
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_permissionAsked());
    connectionEvents.add(_questionAsked());
    await _flushAsync();
    connectionEvents.add(_permissionReplied(requestId: "permission-1"));
    await _flushAsync();

    verifyNever(() => localNotificationClient.cancelForSession(sessionId: "session-root"));

    connectionEvents.add(
      SseEvent(
        data: const SesoriSseEvent.questionRejected(
          requestID: "question-1",
          sessionID: "session-child",
          displaySessionId: "session-root",
        ),
      ),
    );
    await _flushAsync();

    verify(() => localNotificationClient.cancelForSession(sessionId: "session-root")).called(1);
  });

  test("resolved requests cancel the display session notification", () async {
    await service.start();

    connectionEvents.add(
      SseEvent(
        data: const SesoriSseEvent.questionRejected(
          requestID: "question-1",
          sessionID: "session-child",
          displaySessionId: "session-root",
        ),
      ),
    );
    await _flushAsync();

    verify(() => localNotificationClient.cancelForSession(sessionId: "session-root")).called(1);
  });

  test("disabling attention clears delivered alerts when initialization is unavailable", () async {
    when(
      () => desktopInstanceRepository.writeAttentionPreference(
        preference: DesktopAttentionPreference.disabled,
      ),
    ).thenAnswer((_) async {});
    when(localNotificationClient.initialize).thenThrow(StateError("native initialization unavailable"));
    when(localNotificationClient.cancelAll).thenAnswer((_) async {});
    await service.start();

    await service.setPreference(preference: DesktopAttentionPreference.disabled);

    expect(service.currentPreference, DesktopAttentionPreference.disabled);
    verify(
      () => desktopInstanceRepository.writeAttentionPreference(
        preference: DesktopAttentionPreference.disabled,
      ),
    ).called(1);
    verify(localNotificationClient.cancelAll).called(1);
  });

  test("authentication loss attempts cleanup when initialization is unavailable", () async {
    when(localNotificationClient.initialize).thenThrow(StateError("native initialization unavailable"));
    await service.start();

    authStates.add(const AuthState.unauthenticated());
    await _flushAsync();
    authStates.add(const AuthState.authenticated(user: _otherUser));
    await _flushAsync();
    notificationOpens.add(
      const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-root",
          sessionTitle: "Fix the build",
        ),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await _flushAsync();

    verify(localNotificationClient.cancelAll).called(1);
    verifyNever(() => windowHost.show());
    verifyNever(() => routeDispatcher.replaceStack(stack: any(named: "stack")));
  });

  test("authentication cleanup fences and then restores new-account attention", () async {
    final oldAccountWrite = Completer<void>();
    final operations = <String>[];
    var showCalls = 0;
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) {
      showCalls++;
      if (showCalls == 1) {
        operations.add("show-account-a");
        return oldAccountWrite.future;
      }
      operations.add("show-account-b");
      return Future<void>.value();
    });
    when(localNotificationClient.cancelAll).thenAnswer((_) async => operations.add("cancel-account-a"));
    await service.start();

    connectionEvents.add(_permissionAsked());
    await _flushAsync();
    authStates.add(const AuthState.unauthenticated());
    await _flushAsync();
    authStates.add(const AuthState.authenticated(user: _otherUser));
    await _flushAsync();
    connectionEvents.add(_questionAsked());
    await _flushAsync();

    expect(operations, <String>["show-account-a"]);

    oldAccountWrite.complete();
    await pumpEventQueue(times: 20);

    expect(
      operations,
      <String>["show-account-a", "cancel-account-a", "show-account-b"],
    );
  });

  test("logout cleanup waits for native writes, cancels all, and fences later alerts", () async {
    final nativeWrite = Completer<void>();
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) => nativeWrite.future);
    await service.start();
    connectionEvents.add(_permissionAsked());
    await _flushAsync();

    var settled = false;
    final settlement = service.suspendAndClearForLogout();
    unawaited(settlement.then((_) => settled = true));
    await _flushAsync();
    expect(settled, isFalse);

    connectionEvents.add(_questionAsked());
    nativeWrite.complete();
    await settlement;
    await _flushAsync();

    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).called(1);
    verify(localNotificationClient.cancelAll).called(1);
  });

  test("completed logout discards old alerts without keeping attention suspended", () async {
    when(() => windowHost.currentState).thenReturn(WindowHostState.focused);
    when(
      () => sessionRepository.getSession(sessionId: "session-root"),
    ).thenAnswer((_) async => ApiResponse<Session>.success(_session));
    when(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    ).thenAnswer((_) async {});
    await service.start();

    connectionEvents.add(_permissionAsked());
    await service.suspendAndClearForLogout();
    service.completeSuccessfulLogout();
    windowStates.add(WindowHostState.unfocused);
    await _flushAsync();
    verifyNever(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: any(named: "body"),
        category: any(named: "category"),
        sessionId: any(named: "sessionId"),
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: any(named: "accountId"),
        bridgeId: any(named: "bridgeId"),
        agentId: any(named: "agentId"),
        inboxItem: any(named: "inboxItem"),
        notificationId: any(named: "notificationId"),
      ),
    );

    connectionEvents.add(_questionAsked());
    await pumpEventQueue(times: 20);
    verify(
      () => localNotificationClient.show(
        title: any(named: "title"),
        body: "Question waiting for your response",
        category: any(named: "category"),
        sessionId: "session-root",
        projectId: any(named: "projectId"),
        sessionTitle: any(named: "sessionTitle"),
        accountId: "user-1",
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      ),
    ).called(1);
  });

  test("notification opens focus the window, dismiss popups, then replace the session stack", () async {
    final operations = <String>[];
    when(windowHost.show).thenAnswer((_) async => operations.add("focus"));
    when(routeDispatcher.dismissPopups).thenAnswer((_) => operations.add("dismiss"));
    when(() => routeDispatcher.replaceStack(stack: any(named: "stack"))).thenAnswer((_) => operations.add("replace"));
    await service.start();

    notificationOpens.add(
      const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-root",
          sessionTitle: "Fix the build",
        ),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await _flushAsync();

    expect(operations, ["focus", "dismiss", "replace"]);
    final captured =
        verify(
              () => routeDispatcher.replaceStack(stack: captureAny(named: "stack")),
            ).captured.single
            as RouteStack;
    expect(
      captured.paths,
      <String>[
        const AppRoute.sesori().buildPath(),
        const AppRoute.sessionDetail(
          projectId: "project-1",
          projectName: null,
          sessionId: "session-root",
          sessionTitle: "Fix the build",
          readOnly: false,
        ).buildPath(),
      ],
    );
  });

  test("a notification from Sesori's own chat shows the chat on the home, never as a page of its own", () async {
    await service.start();

    notificationOpens.add(
      const NotificationOpenRequest(
        target: NotificationOpenTarget.session(projectId: "scratch", sessionId: "sesori-session", sessionTitle: null),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await _flushAsync();

    verify(() => profileService.select(profileId: "main")).called(1);
    final stack = verify(() => routeDispatcher.replaceStack(stack: captureAny(named: "stack"))).captured.single;
    expect((stack as RouteStack).paths, [const AppRoute.sesori().buildPath()]);
  });

  test("a notification from Sesori's own chat leaves it alone while it is already in front", () async {
    when(() => routeSource.currentLocation).thenReturn(const AppRoute.sesori().buildPath());
    chatService.setInFront(home: SesoriChatHome(), sessionId: "sesori-session");
    await service.start();

    notificationOpens.add(
      const NotificationOpenRequest(
        target: NotificationOpenTarget.session(projectId: "scratch", sessionId: "sesori-session", sessionTitle: null),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await _flushAsync();

    verify(windowHost.show).called(1);
    verifyNever(routeDispatcher.dismissPopups);
    verifyNever(() => routeDispatcher.replaceStack(stack: any(named: "stack")));
  });

  test("a newer notification tap while the chat's profile is saved wins", () async {
    final saved = Completer<void>();
    when(() => profileService.select(profileId: "main")).thenAnswer((_) => saved.future);
    await service.start();
    for (final sessionId in ["sesori-session", "session-root"]) {
      notificationOpens.add(
        NotificationOpenRequest(
          target: NotificationOpenTarget.session(projectId: "project-1", sessionId: sessionId, sessionTitle: null),
          accountId: "user-1",
          bridgeId: null,
        ),
      );
      await _flushAsync();
    }
    saved.complete();
    await _flushAsync();

    final stack = verify(() => routeDispatcher.replaceStack(stack: captureAny(named: "stack"))).captured.single;
    expect((stack as RouteStack).paths.last, contains("session-root"));
  });

  test("a newer notification tap while Sesori loads wins", () async {
    final computer = BehaviorSubject.seeded(const SesoriComputerState.pending());
    addTearDown(computer.close);
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    await service.start();
    for (final sessionId in ["sesori-session", "session-root"]) {
      notificationOpens.add(
        NotificationOpenRequest(
          target: NotificationOpenTarget.session(projectId: "project-1", sessionId: sessionId, sessionTitle: null),
          accountId: "user-1",
          bridgeId: null,
        ),
      );
    }
    await _flushAsync();
    computer.add(_computerReady);
    await _flushAsync();

    verifyNever(() => profileService.select(profileId: any(named: "profileId")));
    final stack = verify(() => routeDispatcher.replaceStack(stack: captureAny(named: "stack"))).captured.single;
    expect((stack as RouteStack).paths.last, contains("session-root"));
  });

  test("a notification for the current editable session still dismisses popups without replacing its stack", () async {
    when(() => routeSource.currentLocation).thenReturn(
      const AppRoute.sessionDetail(
        projectId: "project-1",
        projectName: "Existing project title",
        sessionId: "session-root",
        sessionTitle: "Existing session title",
        readOnly: false,
      ).buildPath(),
    );
    await service.start();
    notificationOpens.add(
      const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-root",
          sessionTitle: "Fix the build",
        ),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await _flushAsync();
    verifyInOrder([windowHost.show, routeDispatcher.dismissPopups]);
    verifyNever(() => routeDispatcher.replaceStack(stack: any(named: "stack")));
  });

  test("does not route an old-account notification after window focus awaits", () async {
    final windowFocus = Completer<void>();
    when(() => windowHost.show()).thenAnswer((_) => windowFocus.future);
    await service.start();

    notificationOpens.add(
      const NotificationOpenRequest(
        target: NotificationOpenTarget.session(
          projectId: "project-1",
          sessionId: "session-root",
          sessionTitle: "Fix the build",
        ),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await _flushAsync();
    authStates.add(const AuthState.authenticated(user: _otherUser));
    windowFocus.complete();
    await _flushAsync();

    verify(() => windowHost.show()).called(1);
    verifyNever(routeDispatcher.dismissPopups);
    verifyNever(() => routeDispatcher.replaceStack(stack: any(named: "stack")));
  });

  test("drops an initial open when no local session can be restored", () async {
    authStates.add(const AuthState.initial());
    when(localNotificationClient.getInitialNotificationOpen).thenAnswer(
      (_) async => const NotificationOpenRequest(
        target: NotificationOpenTarget.session(projectId: "project-1", sessionId: "session-root", sessionTitle: null),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await service.start();

    authStates.add(const AuthState.authenticated(user: _otherUser));
    await _flushAsync();

    verifyNever(() => windowHost.show());
    verifyNever(() => routeDispatcher.replaceStack(stack: any(named: "stack")));
  });

  test("an initial open waits for authenticated session restoration", () async {
    authStates.add(const AuthState.initial());
    when(authSession.hasLocallyValidSession).thenAnswer((_) async => true);
    when(localNotificationClient.getInitialNotificationOpen).thenAnswer(
      (_) async => const NotificationOpenRequest(
        target: NotificationOpenTarget.session(projectId: "project-1", sessionId: "session-root", sessionTitle: null),
        accountId: "user-1",
        bridgeId: null,
      ),
    );
    await service.start();
    verifyNever(() => windowHost.show());

    authStates.add(const AuthState.authenticated(user: _user));
    await _flushAsync();

    verify(() => windowHost.show()).called(1);
    verify(() => routeDispatcher.replaceStack(stack: any(named: "stack"))).called(1);
  });
}

SseEvent _permissionAsked() {
  return SseEvent(
    data: const SesoriSseEvent.permissionAsked(
      requestID: "permission-1",
      sessionID: "session-child",
      displaySessionId: "session-root",
      tool: "secret-tool-name",
      description: "sensitive permission payload",
    ),
  );
}

SseEvent _permissionReplied({required String requestId}) {
  return SseEvent(
    data: SesoriSseEvent.permissionReplied(
      requestID: requestId,
      sessionID: "session-child",
      displaySessionId: "session-root",
      reply: "once",
    ),
  );
}

SseEvent _questionAsked() {
  return SseEvent(
    data: const SesoriSseEvent.questionAsked(
      id: "question-1",
      sessionID: "session-child",
      displaySessionId: "session-root",
      questions: <QuestionInfo>[],
    ),
  );
}

Future<void> _flushAsync() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

class _MockConnectionService() extends Mock implements ConnectionService;

class _MockSessionRepository() extends Mock implements SessionRepository;

class _MockLocalNotificationClient() extends Mock implements LocalNotificationClient;

class _MockWindowHost() extends Mock implements WindowHost;

class _MockDesktopInstanceRepository() extends Mock implements DesktopInstanceRepository;

class _MockAuthSession() extends Mock implements AuthSession;

class _MockRouteDispatcher() extends Mock implements RouteDispatcher;

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockRouteSource() extends Mock implements RouteSource;
