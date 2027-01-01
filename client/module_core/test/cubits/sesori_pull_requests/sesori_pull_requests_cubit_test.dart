import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart";

SessionPullRequestWatch _watch({required int number, required PullRequestWatchStatus status}) =>
    SessionPullRequestWatch(
      repository: "octo/site",
      number: number,
      title: "PR $number",
      url: "https://github.com/octo/site/pull/$number",
      autoMerge: false,
      status: status,
    );

PullRequestWatchListItem _listed({required String sessionId, required SessionPullRequestWatch watch}) =>
    PullRequestWatchListItem(sessionId: sessionId, sessionTitle: null, projectId: "scratch", watch: watch);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late MockSesoriProfileService profileService;
  late MockAgentsRepository agentsRepository;
  late MockPullRequestWatchRepository pullRequestWatchRepository;
  late MockConnectionService connectionService;
  late MockSessionRepository sessionRepository;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late PublishSubject<SseEvent> events;

  final seoWatch = _watch(number: 4, status: const PullRequestWatchStatus.waiting());
  final sesoriWatch = _watch(number: 5, status: const PullRequestWatchStatus.ready());

  SesoriPullRequestsCubit createCubit() {
    final cubit = SesoriPullRequestsCubit(
      profileService: profileService,
      agentsService: SesoriAgentsService(
        agentsRepository: agentsRepository,
        calendarRepository: MockCalendarRepository(),
        pullRequestWatchRepository: pullRequestWatchRepository,
        sessionRepository: MockSessionRepository(),
        pluginManagementService: stubbedPluginManagementService(),
        profileService: profileService,
        connectionService: MockConnectionService(),
      ),
      sessionRepository: sessionRepository,
      connectionService: connectionService,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    profileService = MockSesoriProfileService();
    agentsRepository = MockAgentsRepository();
    pullRequestWatchRepository = MockPullRequestWatchRepository();
    connectionService = MockConnectionService();
    sessionRepository = MockSessionRepository();
    computer = BehaviorSubject.seeded(readyComputer(profile: mainProfile));
    status = BehaviorSubject.seeded(connectedStatus());
    events = PublishSubject();
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    when(
      () => agentsRepository.listAgents(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "seo", pause: null)]));
    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success([
        _listed(sessionId: "seo-session", watch: seoWatch),
        _listed(sessionId: "sesori-session", watch: sesoriWatch),
        // Another of Sesori's sessions watching the same pull request.
        _listed(sessionId: "side-chat-session", watch: sesoriWatch),
      ]),
    );
  });

  tearDown(() async {
    await computer.close();
    await status.close();
    await events.close();
  });

  test("tags each of the open profile's pull requests with the agent or Sesori watching it, once each", () async {
    final cubit = createCubit();
    expect(cubit.state, const SesoriPullRequestsState.loading(showedTab: false));
    await pumpEventQueue();

    expect(
      cubit.state,
      SesoriPullRequestsState.loaded(
        pullRequests: [
          SesoriPullRequest(
            watch: seoWatch,
            owner: const SesoriPullRequestOwner.agent(agentId: "seo", name: "SEO"),
            sessionId: "seo-session",
            otherSessionIds: const [],
          ),
          SesoriPullRequest(
            watch: sesoriWatch,
            owner: const SesoriPullRequestOwner.sesori(),
            sessionId: "sesori-session",
            otherSessionIds: const ["side-chat-session"],
          ),
        ],
      ),
    );
  });

  test("loads again when a watch changes, and keeps a shown list through a failed load", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success([_listed(sessionId: "sesori-session", watch: sesoriWatch)]),
    );

    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await pumpEventQueue();
    expect((cubit.state as SesoriPullRequestsLoaded).pullRequests, hasLength(1));

    when(
      () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    status.add(connectedStatus());
    await pumpEventQueue();
    expect((cubit.state as SesoriPullRequestsLoaded).pullRequests, hasLength(1));
    // A pull to refresh that fails says so.
    expect(await cubit.refresh(), isFalse);
  });

  group("auto-merge and stop", () {
    SesoriPullRequest shown(SesoriPullRequestsCubit cubit, {required int number}) =>
        (cubit.state as SesoriPullRequestsLoaded).pullRequests.singleWhere((row) => row.watch.number == number);

    test("auto-merge moves at once, and the bridge's answer settles it on the owner's session", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final answer = Completer<PullRequestWatchAutoMergeResult>();
      when(
        () => sessionRepository.setPullRequestWatchAutoMerge(
          computer: any(named: "computer"),
          sessionId: "seo-session",
          repository: "octo/site",
          number: 4,
          enabled: true,
        ),
      ).thenAnswer((_) => answer.future);

      final change = cubit.setAutoMerge(pullRequest: shown(cubit, number: 4), enabled: true);
      expect(shown(cubit, number: 4).watch.autoMerge, isTrue);

      // A reload meanwhile does not flick it back.
      events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
      await pumpEventQueue();
      expect(shown(cubit, number: 4).watch.autoMerge, isTrue);

      answer.complete(
        PullRequestWatchAutoMergeUpdated(
          session: testSession(id: "seo-session").copyWith(pullRequestWatches: [seoWatch.copyWith(autoMerge: true)]),
        ),
      );
      expect(await change, isA<SesoriAutoMergeChanged>());
      expect(shown(cubit, number: 4).watch.autoMerge, isTrue);
    });

    void answerAutoMerge({
      required String sessionId,
      required int number,
      required bool enabled,
      required Future<PullRequestWatchAutoMergeResult> Function() answer,
    }) => when(
      () => sessionRepository.setPullRequestWatchAutoMerge(
        computer: any(named: "computer"),
        sessionId: sessionId,
        repository: "octo/site",
        number: number,
        enabled: enabled,
      ),
    ).thenAnswer((_) => answer());

    PullRequestWatchAutoMergeUpdated updated({required String sessionId, required SessionPullRequestWatch watch}) =>
        PullRequestWatchAutoMergeUpdated(
          session: testSession(id: sessionId).copyWith(pullRequestWatches: [watch]),
        );

    test("an older change the bridge took still lands when a newer one fails, which reports itself", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      // Reloads the failure starts stay on their way, so only the answers move the switch.
      when(
        () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
      ).thenAnswer((_) => Completer<ApiResponse<List<PullRequestWatchListItem>>>().future);
      final first = Completer<PullRequestWatchAutoMergeResult>();
      answerAutoMerge(sessionId: "seo-session", number: 4, enabled: true, answer: () => first.future);
      answerAutoMerge(
        sessionId: "seo-session",
        number: 4,
        enabled: false,
        answer: () async => PullRequestWatchAutoMergeFailure(error: GenericError()),
      );

      final on = cubit.setAutoMerge(pullRequest: shown(cubit, number: 4), enabled: true);
      final off = cubit.setAutoMerge(pullRequest: shown(cubit, number: 4), enabled: false);
      expect(shown(cubit, number: 4).watch.autoMerge, isFalse);

      first.complete(updated(sessionId: "seo-session", watch: seoWatch.copyWith(autoMerge: true)));
      expect(await on, isA<SesoriAutoMergeReplaced>());
      expect(await off, isA<SesoriAutoMergeFailed>());
      // The bridge has it on, so the switch shows on.
      expect(shown(cubit, number: 4).watch.autoMerge, isTrue);
    });

    test("a newer change waits for an older one, which stops sending once replaced", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final first = Completer<PullRequestWatchAutoMergeResult>();
      answerAutoMerge(sessionId: "sesori-session", number: 5, enabled: true, answer: () => first.future);
      answerAutoMerge(
        sessionId: "side-chat-session",
        number: 5,
        enabled: true,
        answer: () async => updated(sessionId: "side-chat-session", watch: sesoriWatch.copyWith(autoMerge: true)),
      );
      for (final sessionId in ["side-chat-session", "sesori-session"]) {
        answerAutoMerge(
          sessionId: sessionId,
          number: 5,
          enabled: false,
          answer: () async => updated(sessionId: sessionId, watch: sesoriWatch),
        );
      }

      final on = cubit.setAutoMerge(pullRequest: shown(cubit, number: 5), enabled: true);
      final off = cubit.setAutoMerge(pullRequest: shown(cubit, number: 5), enabled: false);
      await pumpEventQueue();
      verifyNever(
        () => sessionRepository.setPullRequestWatchAutoMerge(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          repository: "octo/site",
          number: 5,
          enabled: false,
        ),
      );

      first.complete(updated(sessionId: "sesori-session", watch: sesoriWatch.copyWith(autoMerge: true)));
      expect(await on, isA<SesoriAutoMergeReplaced>());
      expect(await off, isA<SesoriAutoMergeChanged>());
      // The side chat never gets the older position, and both end off.
      verifyNever(
        () => sessionRepository.setPullRequestWatchAutoMerge(
          computer: any(named: "computer"),
          sessionId: "side-chat-session",
          repository: "octo/site",
          number: 5,
          enabled: true,
        ),
      );
      for (final sessionId in ["sesori-session", "side-chat-session"]) {
        verify(
          () => sessionRepository.setPullRequestWatchAutoMerge(
            computer: any(named: "computer"),
            sessionId: sessionId,
            repository: "octo/site",
            number: 5,
            enabled: false,
          ),
        ).called(1);
      }
      expect(shown(cubit, number: 5).watch.autoMerge, isFalse);
    });

    test("an older change that fails while a newer one waits reports being replaced", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final second = Completer<PullRequestWatchAutoMergeResult>();
      answerAutoMerge(
        sessionId: "seo-session",
        number: 4,
        enabled: true,
        answer: () async => PullRequestWatchAutoMergeFailure(error: GenericError()),
      );
      answerAutoMerge(sessionId: "seo-session", number: 4, enabled: false, answer: () => second.future);

      final on = cubit.setAutoMerge(pullRequest: shown(cubit, number: 4), enabled: true);
      final off = cubit.setAutoMerge(pullRequest: shown(cubit, number: 4), enabled: false);
      expect(await on, isA<SesoriAutoMergeReplaced>());
      second.complete(updated(sessionId: "seo-session", watch: seoWatch));
      expect(await off, isA<SesoriAutoMergeChanged>());
    });

    test("an answer from a session that no longer watches the pull request says so", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      answerAutoMerge(
        sessionId: "seo-session",
        number: 4,
        enabled: true,
        answer: () async => PullRequestWatchAutoMergeUpdated(session: testSession(id: "seo-session")),
      );

      expect(
        await cubit.setAutoMerge(pullRequest: shown(cubit, number: 4), enabled: true),
        isA<SesoriAutoMergeNotWatched>(),
      );
    });

    test("a pull request shows auto-merge on, with that session's stage, when any owner session has it on", () async {
      when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer(
        (_) async => ApiResponse.success([
          _listed(
            sessionId: "sesori-session",
            watch: sesoriWatch.copyWith(
              status: const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]),
            ),
          ),
          _listed(sessionId: "side-chat-session", watch: sesoriWatch.copyWith(autoMerge: true)),
        ]),
      );
      final cubit = createCubit();
      await pumpEventQueue();

      expect(shown(cubit, number: 5).watch, sesoriWatch.copyWith(autoMerge: true));
      expect(shown(cubit, number: 5).otherSessionIds, ["side-chat-session"]);
    });

    test("turning auto-merge on that stops partway shows it on, since a session has it", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      when(
        () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
      ).thenAnswer((_) => Completer<ApiResponse<List<PullRequestWatchListItem>>>().future);
      answerAutoMerge(
        sessionId: "sesori-session",
        number: 5,
        enabled: true,
        answer: () async => updated(sessionId: "sesori-session", watch: sesoriWatch.copyWith(autoMerge: true)),
      );
      answerAutoMerge(
        sessionId: "side-chat-session",
        number: 5,
        enabled: true,
        answer: () async => PullRequestWatchAutoMergeFailure(error: GenericError()),
      );

      expect(
        await cubit.setAutoMerge(pullRequest: shown(cubit, number: 5), enabled: true),
        isA<SesoriAutoMergeFailed>(),
      );
      expect(shown(cubit, number: 5).watch.autoMerge, isTrue);
    });

    test("auto-merge changes on each of the owner's sessions watching the pull request", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      for (final sessionId in ["sesori-session", "side-chat-session"]) {
        when(
          () => sessionRepository.setPullRequestWatchAutoMerge(
            computer: any(named: "computer"),
            sessionId: sessionId,
            repository: "octo/site",
            number: 5,
            enabled: true,
          ),
        ).thenAnswer(
          (_) async => PullRequestWatchAutoMergeUpdated(
            session: testSession(id: sessionId).copyWith(pullRequestWatches: [sesoriWatch.copyWith(autoMerge: true)]),
          ),
        );
      }

      expect(
        await cubit.setAutoMerge(pullRequest: shown(cubit, number: 5), enabled: true),
        isA<SesoriAutoMergeChanged>(),
      );
      for (final sessionId in ["sesori-session", "side-chat-session"]) {
        verify(
          () => sessionRepository.setPullRequestWatchAutoMerge(
            computer: any(named: "computer"),
            sessionId: sessionId,
            repository: "octo/site",
            number: 5,
            enabled: true,
          ),
        ).called(1);
      }
      expect(shown(cubit, number: 5).watch.autoMerge, isTrue);
    });

    test("a failed merge puts auto-merge back and says why", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      when(
        () => sessionRepository.setPullRequestWatchAutoMerge(
          computer: any(named: "computer"),
          sessionId: "sesori-session",
          repository: "octo/site",
          number: 5,
          enabled: true,
        ),
      ).thenAnswer(
        (_) async =>
            const PullRequestWatchAutoMergeNotMerged(reason: PullRequestMergeFailureReason.headMoved, detail: null),
      );

      final change = await cubit.setAutoMerge(pullRequest: shown(cubit, number: 5), enabled: true);

      expect(change, isA<SesoriAutoMergeNotMerged>());
      expect(shown(cubit, number: 5).watch.autoMerge, isFalse);
      // The side chat's watch is left alone once the merge failed.
      verifyNever(
        () => sessionRepository.setPullRequestWatchAutoMerge(
          computer: any(named: "computer"),
          sessionId: "side-chat-session",
          repository: any(named: "repository"),
          number: any(named: "number"),
          enabled: any(named: "enabled"),
        ),
      );
    });

    test("stopping removes the pull request once the bridge agrees, and keeps it when it refuses", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      when(
        () => sessionRepository.stopPullRequestWatch(
          computer: any(named: "computer"),
          sessionId: "seo-session",
          repository: "octo/site",
          number: 4,
        ),
      ).thenAnswer((_) async => ApiResponse.error(GenericError()));

      expect(await cubit.stop(pullRequest: shown(cubit, number: 4)), isFalse);
      expect((cubit.state as SesoriPullRequestsLoaded).pullRequests, hasLength(2));

      when(
        () => sessionRepository.stopPullRequestWatch(
          computer: any(named: "computer"),
          sessionId: "seo-session",
          repository: "octo/site",
          number: 4,
        ),
      ).thenAnswer((_) async => ApiResponse.success(testSession(id: "seo-session")));

      expect(await cubit.stop(pullRequest: shown(cubit, number: 4)), isTrue);
      expect([for (final row in (cubit.state as SesoriPullRequestsLoaded).pullRequests) row.watch.number], [5]);
    });

    test("a load asked for before a stop landed does not bring the stopped pull request back", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final before = Completer<ApiResponse<List<PullRequestWatchListItem>>>();
      when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer((_) => before.future);
      events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
      await pumpEventQueue();
      when(
        () => sessionRepository.stopPullRequestWatch(
          computer: any(named: "computer"),
          sessionId: "seo-session",
          repository: "octo/site",
          number: 4,
        ),
      ).thenAnswer((_) async => ApiResponse.success(testSession(id: "seo-session")));
      final after = [
        _listed(sessionId: "sesori-session", watch: sesoriWatch),
        _listed(sessionId: "side-chat-session", watch: sesoriWatch),
      ];
      when(
        () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
      ).thenAnswer((_) async => ApiResponse.success(after));

      expect(await cubit.stop(pullRequest: shown(cubit, number: 4)), isTrue);
      before.complete(ApiResponse.success([_listed(sessionId: "seo-session", watch: seoWatch), ...after]));
      await pumpEventQueue();

      expect([for (final row in (cubit.state as SesoriPullRequestsLoaded).pullRequests) row.watch.number], [5]);
    });

    test("a session that starts watching while a stop is on its way keeps the pull request listed", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final answer = Completer<ApiResponse<Session>>();
      when(
        () => sessionRepository.stopPullRequestWatch(
          computer: any(named: "computer"),
          sessionId: "sesori-session",
          repository: "octo/site",
          number: 5,
        ),
      ).thenAnswer((_) => answer.future);
      when(
        () => sessionRepository.stopPullRequestWatch(
          computer: any(named: "computer"),
          sessionId: "side-chat-session",
          repository: "octo/site",
          number: 5,
        ),
      ).thenAnswer((_) async => ApiResponse.success(testSession(id: "side-chat-session")));
      final stop = cubit.stop(pullRequest: shown(cubit, number: 5));

      // A reload shows another of Sesori's sessions watching it before the stop answers.
      final listed = [
        _listed(sessionId: "seo-session", watch: seoWatch),
        _listed(sessionId: "sesori-session", watch: sesoriWatch),
        _listed(sessionId: "side-chat-session", watch: sesoriWatch),
        _listed(sessionId: "later-session", watch: sesoriWatch),
      ];
      when(
        () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
      ).thenAnswer((_) async => ApiResponse.success(listed));
      events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
      await pumpEventQueue();
      // The bridge has ended the two stopped watches by the time it answers.
      listed.removeRange(1, 3);
      answer.complete(ApiResponse.success(testSession(id: "sesori-session")));

      expect(await stop, isTrue);
      final row = shown(cubit, number: 5);
      expect(row.sessionId, "later-session");
      expect(row.otherSessionIds, isEmpty);
    });

    test("stopping hides the pull request at once, once, and stops each of the owner's sessions", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final answers = {
        for (final sessionId in ["sesori-session", "side-chat-session"]) sessionId: Completer<ApiResponse<Session>>(),
      };
      for (final MapEntry(key: sessionId, value: answer) in answers.entries) {
        when(
          () => sessionRepository.stopPullRequestWatch(
            computer: any(named: "computer"),
            sessionId: sessionId,
            repository: "octo/site",
            number: 5,
          ),
        ).thenAnswer((_) => answer.future);
      }
      final pullRequest = shown(cubit, number: 5);

      final stop = cubit.stop(pullRequest: pullRequest);
      expect([for (final row in (cubit.state as SesoriPullRequestsLoaded).pullRequests) row.watch.number], [4]);
      // A second stop while the first is on its way sends nothing more.
      expect(await cubit.stop(pullRequest: pullRequest), isTrue);

      answers["sesori-session"]?.complete(ApiResponse.success(testSession(id: "sesori-session")));
      answers["side-chat-session"]?.complete(ApiResponse.error(GenericError()));
      expect(await stop, isFalse);
      // One session refused, so the pull request is back.
      expect(shown(cubit, number: 5).watch.number, 5);
      for (final sessionId in ["sesori-session", "side-chat-session"]) {
        verify(
          () => sessionRepository.stopPullRequestWatch(
            computer: any(named: "computer"),
            sessionId: sessionId,
            repository: "octo/site",
            number: 5,
          ),
        ).called(1);
      }
    });
  });

  test("a pull request still shown after a move is stopped on the computer that listed it", () async {
    ConnectionStatus on({required String bridgeId}) => ConnectionStatus.connected(
      config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: bridgeId),
      health: testHealthResponse(),
    );
    when(() => connectionService.currentStatus).thenReturn(on(bridgeId: "a"));
    when(
      () => sessionRepository.stopPullRequestWatch(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
        repository: any(named: "repository"),
        number: any(named: "number"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();
    when(() => connectionService.currentStatus).thenReturn(on(bridgeId: "b"));

    await cubit.stop(pullRequest: (cubit.state as SesoriPullRequestsLoaded).pullRequests.first);

    final asked = verify(
      () => sessionRepository.stopPullRequestWatch(
        computer: captureAny(named: "computer"),
        sessionId: any(named: "sessionId"),
        repository: any(named: "repository"),
        number: any(named: "number"),
      ),
    ).captured;
    expect(asked, everyElement(isA<OnlyComputer>().having((it) => it.bridgeId, "bridgeId", "a")));
  });

  test("a stop answered after a switch to another profile and back touches nothing", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    final answer = Completer<ApiResponse<Session>>();
    when(
      () => sessionRepository.stopPullRequestWatch(
        computer: any(named: "computer"),
        sessionId: "seo-session",
        repository: "octo/site",
        number: 4,
      ),
    ).thenAnswer((_) => answer.future);
    when(() => agentsRepository.listAgents(profileId: "side")).thenAnswer((_) async => ApiResponse.success([]));
    when(
      () => pullRequestWatchRepository.listProfileWatches(profileId: "side"),
    ).thenAnswer((_) async => ApiResponse.success([]));
    final pullRequest = (cubit.state as SesoriPullRequestsLoaded).pullRequests.first;

    final stop = cubit.stop(pullRequest: pullRequest);
    computer.add(readyComputer(profile: mainProfile.copyWith(id: "side")));
    await pumpEventQueue();
    computer.add(readyComputer(profile: mainProfile));
    await pumpEventQueue();
    answer.complete(ApiResponse.error(GenericError()));

    expect(await stop, isFalse);
    // The reloaded list shows the pull request, which the old stop leaves alone.
    expect([for (final row in (cubit.state as SesoriPullRequestsLoaded).pullRequests) row.watch.number], [4, 5]);
  });

  test("an older load that answers last does not replace a newer one", () async {
    final first = Completer<ApiResponse<List<PullRequestWatchListItem>>>();
    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer((_) => first.future);
    final cubit = createCubit();
    await pumpEventQueue();
    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success([_listed(sessionId: "sesori-session", watch: sesoriWatch)]),
    );

    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await pumpEventQueue();
    first.complete(ApiResponse.success([]));
    await pumpEventQueue();

    expect((cubit.state as SesoriPullRequestsLoaded).pullRequests, hasLength(1));
  });

  test("a pull to refresh that a newer load replaces reports that load's failure", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    final first = Completer<ApiResponse<List<PullRequestWatchListItem>>>();
    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer((_) => first.future);
    final refreshed = cubit.refresh();
    await pumpEventQueue();
    when(
      () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));

    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await pumpEventQueue();
    first.complete(ApiResponse.success([]));

    expect(await refreshed, isFalse);
  });

  test("shows a failed first load, including when the agents cannot load, until a refresh works", () async {
    when(
      () => agentsRepository.listAgents(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();
    // A profile never seen with pull requests gets no PRs tab from a failure.
    expect(cubit.state, const SesoriPullRequestsState.loadFailed(showedTab: false));
    expect(cubit.state.showsTab, isFalse);

    when(() => agentsRepository.listAgents(profileId: "main")).thenAnswer((_) async => ApiResponse.success([]));
    expect(await cubit.refresh(), isTrue);

    expect((cubit.state as SesoriPullRequestsLoaded).pullRequests, hasLength(2));
  });

  test("loads the other profile's pull requests when it opens, keeping the PRs tab until they load", () async {
    final work = Completer<ApiResponse<List<PullRequestWatchListItem>>>();
    when(() => agentsRepository.listAgents(profileId: "work")).thenAnswer((_) async => ApiResponse.success([]));
    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "work")).thenAnswer((_) => work.future);
    final cubit = createCubit();
    await pumpEventQueue();

    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();
    expect(cubit.state, const SesoriPullRequestsState.loading(showedTab: true));

    work.complete(ApiResponse.success([]));
    await pumpEventQueue();
    expect(cubit.state, const SesoriPullRequestsState.loaded(pullRequests: []));
    expect(cubit.state.showsTab, isFalse);
  });

  test("a failed load keeps the PRs tab only where it already showed", () async {
    when(() => agentsRepository.listAgents(profileId: "work")).thenAnswer((_) async => ApiResponse.success([]));
    when(
      () => pullRequestWatchRepository.listProfileWatches(profileId: "work"),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();

    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();

    expect(cubit.state, const SesoriPullRequestsState.loadFailed(showedTab: true));
    expect(cubit.state.showsTab, isTrue);
  });

  test("while shown, pull requests keep their group; ended ones leave and new ones join, then regroup in order", () {
    SesoriPullRequest pullRequest({required int number, required PullRequestWatchStatus status}) => SesoriPullRequest(
      watch: _watch(number: number, status: status),
      owner: const SesoriPullRequestOwner.sesori(),
      sessionId: "sesori-session",
      otherSessionIds: const [],
    );
    const reviewing = PullRequestWatchStatus.waiting();
    const toMerge = PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]);
    final shown = sesoriPullRequestSections(
      pullRequests: [
        pullRequest(number: 20, status: reviewing),
        pullRequest(number: 30, status: reviewing),
        pullRequest(number: 40, status: reviewing),
      ],
      shown: null,
    );
    expect(sesoriPullRequestsMisgrouped(sections: shown), isFalse);

    // #20 became ready to merge, #30 ended and #10 arrived.
    final pullRequests = [
      pullRequest(number: 20, status: toMerge),
      pullRequest(number: 40, status: reviewing),
      pullRequest(number: 10, status: reviewing),
    ];
    final held = sesoriPullRequestSections(pullRequests: pullRequests, shown: shown);

    List<String> shape(List<SesoriPullRequestSection> sections) => [
      for (final (:group, :rows) in sections) "${group.name}: ${rows.map((row) => row.watch.number).join(", ")}",
    ];
    expect(shape(held), ["inReview: 20, 40, 10"]);
    expect(sesoriPullRequestsMisgrouped(sections: held), isTrue);

    final regrouped = sesoriPullRequestSections(pullRequests: pullRequests, shown: null);
    expect(shape(regrouped), ["needsYou: 20", "inReview: 10, 40"]);
    expect(sesoriPullRequestsMisgrouped(sections: regrouped), isFalse);
  });

  test("a new pull request that joins its group out of order is out of place, though every group is right", () {
    SesoriPullRequest pullRequest({required int number}) => SesoriPullRequest(
      watch: _watch(number: number, status: const PullRequestWatchStatus.waiting()),
      owner: const SesoriPullRequestOwner.sesori(),
      sessionId: "sesori-session",
      otherSessionIds: const [],
    );
    final shown = sesoriPullRequestSections(pullRequests: [pullRequest(number: 20)], shown: null);

    final held = sesoriPullRequestSections(
      pullRequests: [pullRequest(number: 20), pullRequest(number: 10)],
      shown: shown,
    );

    expect([for (final row in held.single.rows) row.watch.number], [20, 10]);
    expect(sesoriPullRequestsMisgrouped(sections: held), isTrue);
  });

  test("a shown pull request keeps its place when its agent is renamed and its status changes", () {
    SesoriPullRequest pullRequest({
      required int number,
      required PullRequestWatchStatus status,
      required String name,
    }) => SesoriPullRequest(
      watch: _watch(number: number, status: status),
      owner: SesoriPullRequestOwner.agent(agentId: "seo", name: name),
      sessionId: "seo-session",
      otherSessionIds: const [],
    );
    const reviewing = PullRequestWatchStatus.waiting();
    const toMerge = PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]);
    final shown = sesoriPullRequestSections(
      pullRequests: [
        pullRequest(number: 1, status: toMerge, name: "SEO"),
        pullRequest(number: 2, status: reviewing, name: "SEO"),
      ],
      shown: null,
    );

    final renamed = pullRequest(number: 2, status: toMerge, name: "Growth");
    final held = sesoriPullRequestSections(
      pullRequests: [
        pullRequest(number: 1, status: toMerge, name: "Growth"),
        renamed,
      ],
      shown: shown,
    );

    expect(
      [for (final section in held) section.group],
      [SesoriPullRequestGroup.needsYou, SesoriPullRequestGroup.inReview],
    );
    expect(held.last.rows, [renamed], reason: "the same row, now under its new name, where it was shown");
    expect(sesoriPullRequestsMisgrouped(sections: held), isTrue);
  });

  test("groups pull requests by where they stand, merged newest first", () {
    SesoriPullRequest pullRequest({required int number, required PullRequestWatchStatus status}) => SesoriPullRequest(
      watch: _watch(number: number, status: status),
      owner: const SesoriPullRequestOwner.sesori(),
      sessionId: "sesori-session",
      otherSessionIds: const [],
    );
    final toMerge = pullRequest(
      number: 9,
      status: const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]),
    );
    final failing = pullRequest(
      number: 3,
      status: const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.ciFailing]),
    );
    final waiting = pullRequest(number: 1, status: const PullRequestWatchStatus.waiting());
    final ready = pullRequest(number: 2, status: const PullRequestWatchStatus.ready());
    final older = pullRequest(number: 6, status: const PullRequestWatchStatus.merged(mergedAt: 10));
    final newer = pullRequest(number: 7, status: const PullRequestWatchStatus.merged(mergedAt: 20));

    final sections = sesoriPullRequestSections(
      pullRequests: [older, failing, toMerge, ready, newer, waiting],
      shown: null,
    );

    expect([for (final section in sections) section.group], SesoriPullRequestGroup.values);
    expect(
      [for (final section in sections) section.rows],
      [
        [toMerge],
        [waiting, failing],
        [ready],
        [newer, older],
      ],
    );
  });
}
