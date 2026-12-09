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
  late MockSesoriProfileService profileService;
  late MockAgentsRepository agentsRepository;
  late MockPullRequestWatchRepository pullRequestWatchRepository;
  late MockConnectionService connectionService;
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
      ),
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
          ),
          SesoriPullRequest(watch: sesoriWatch, owner: const SesoriPullRequestOwner.sesori()),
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

  test("a shown pull request keeps its place when its agent is renamed and its status changes", () {
    SesoriPullRequest pullRequest({
      required int number,
      required PullRequestWatchStatus status,
      required String name,
    }) => SesoriPullRequest(
      watch: _watch(number: number, status: status),
      owner: SesoriPullRequestOwner.agent(agentId: "seo", name: name),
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
