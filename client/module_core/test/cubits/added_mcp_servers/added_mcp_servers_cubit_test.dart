import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart" show MockSesoriProfileService, connectedStatus;

class _MockSignIns() extends Mock implements AddedMcpSignInService;

class _MockApi() extends Mock implements AddedMcpServersApi;

const _posts = AddedMcpServerSummary(
  id: "posts",
  name: "Posts",
  signIn: AddedMcpServerSignIn.key,
  status: AddedMcpServerStatus.ready,
  users: AddedMcpServerUsers.all,
  toolCount: 2,
);
const _issues = AddedMcpServerSummary(
  id: "issues",
  name: "Issues",
  signIn: AddedMcpServerSignIn.none,
  status: AddedMcpServerStatus.ready,
  users: AddedMcpServerUsers.all,
  toolCount: null,
);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockApi api;
  late BehaviorSubject<SesoriProfileSelection?> selection;
  late BehaviorSubject<ConnectionStatus> status;
  late StreamController<SseEvent> events;
  late MockSesoriProfileService profiles;
  late MockConnectionService connection;

  void answer({required String profileId, required List<AddedMcpServerSummary> servers}) =>
      when(() => api.list(profileId: profileId))
          .thenAnswer((_) async => ApiResponse.success(AddedMcpServerList(servers: servers)));

  setUp(() {
    api = _MockApi();
    selection = BehaviorSubject.seeded(const SesoriProfileSelection(bridgeId: "a", profileId: "main"));
    status = BehaviorSubject.seeded(connectedStatus());
    events = StreamController.broadcast();
    addTearDown(selection.close);
    addTearDown(status.close);
    addTearDown(events.close);
    profiles = MockSesoriProfileService();
    connection = MockConnectionService();
    when(() => profiles.selection).thenAnswer((_) => selection.stream);
    when(() => profiles.computer).thenAnswer((_) => BehaviorSubject.seeded(const SesoriComputerState.pending()));
    when(() => connection.status).thenAnswer((_) => status.stream);
    when(() => connection.events).thenAnswer((_) => events.stream);
    answer(profileId: "main", servers: const [_posts, _issues]);
  });

  Future<AddedMcpServersCubit> create() async {
    final cubit = AddedMcpServersCubit(
      repository: AddedMcpServersRepository(api: api),
      profileService: profiles,
      connectionService: connection,
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  TypeMatcher<AddedMcpServersReady> shows(List<AddedMcpServerSummary> servers, {Set<String> removing = const {}}) =>
      isA<AddedMcpServersReady>()
          .having((state) => state.servers, "servers", servers)
          .having((state) => state.removing, "removing", removing);

  test("lists the open profile's servers and follows the profile", () async {
    final cubit = await create();
    expect(cubit.state, shows(const [_posts, _issues]));

    answer(profileId: "work", servers: const [_issues]);
    selection.add(const SesoriProfileSelection(bridgeId: "a", profileId: "work"));
    await pumpEventQueue();
    expect(cubit.state, shows(const [_issues]).having((state) => state.profileId, "profileId", "work"));

    selection.add(null);
    await pumpEventQueue();
    expect(cubit.state, isA<AddedMcpServersNoProfile>());
  });

  test("follows changes on the computer and reconnects; only a read the user asked for shows a failure", () async {
    final cubit = await create();
    answer(profileId: "main", servers: const [_posts]);
    events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
    await pumpEventQueue();
    expect(cubit.state, shows(const [_posts]));

    answer(profileId: "main", servers: const [_issues]);
    status.add(connectedStatus());
    await pumpEventQueue();
    expect(cubit.state, shows(const [_issues]));

    when(() => api.list(profileId: "main")).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    status.add(connectedStatus());
    await pumpEventQueue();
    expect(cubit.state, shows(const [_issues]));
    await cubit.refresh();
    expect(cubit.state, isA<AddedMcpServersFailed>());
  });

  test("a change whose read failed still shows after the next try", () {
    fakeAsync((async) {
      late AddedMcpServersCubit cubit;
      unawaited(create().then((created) => cubit = created));
      async.elapse(const Duration(seconds: 1));
      when(() => api.list(profileId: "main")).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      async.flushMicrotasks();
      expect(cubit.state, shows(const [_posts, _issues]));

      answer(profileId: "main", servers: const [_posts]);
      async.elapse(failedLoadRetryDelays.first);
      expect(cubit.state, shows(const [_posts]));
    });
  });

  test("a missed change still shows after a refresh by the user failed too", () {
    fakeAsync((async) {
      late AddedMcpServersCubit cubit;
      unawaited(create().then((created) => cubit = created));
      async.elapse(const Duration(seconds: 1));
      when(() => api.list(profileId: "main")).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      async.flushMicrotasks();
      unawaited(cubit.refresh());
      async.flushMicrotasks();
      expect(cubit.state, isA<AddedMcpServersFailed>());

      answer(profileId: "main", servers: const [_posts]);
      async.elapse(failedLoadRetryDelays[1]);
      expect(cubit.state, shows(const [_posts]));
    });
  });

  test("a try stopped after its server was added leaves the server in the list", () async {
    answer(profileId: "main", servers: const []);
    final list = await create();
    final added = Completer<ApiResponse<AddAddedMcpServerResult>>();
    registerFallbackValue(
      const AddAddedMcpServerRequest(attemptId: "", profileId: "", name: "", address: "", key: null),
    );
    registerFallbackValue(const CancelAddedMcpServerAddRequest(attemptId: ""));
    when(
      () => api.add(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => added.future);
    when(
      () => api.cancelAdd(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(const SuccessEmptyResponse()),
    );
    final adding = AddMcpServerCubit(
      repository: AddedMcpServersRepository(api: api),
      signIns: _MockSignIns(),
      profileId: "main",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    addTearDown(adding.close);
    unawaited(adding.add(name: "Posts", address: "https://mcp.example.com", key: "made-up", canSignInInBrowser: false));
    adding.cancel();

    // The computer had stored it before the stop arrived, and says so.
    answer(profileId: "main", servers: const [_posts]);
    added.complete(ApiResponse.success(const AddAddedMcpServerResult.added(server: _posts)));
    events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
    await pumpEventQueue();
    expect(adding.state, isA<AddMcpServerEditing>().having((state) => state.failure, "failure", isNull));
    expect(list.state, shows(const [_posts]));
  });

  test("removing locks the row until the computer answered, and a list read before doesn't bring it back", () async {
    const request = RemoveAddedMcpServerRequest(serverId: "posts");
    final removed = Completer<ApiResponse<SuccessEmptyResponse>>();
    when(
      () => api.remove(
        request: request,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => removed.future);
    final cubit = await create();
    final stale = Completer<ApiResponse<AddedMcpServerList>>();
    when(() => api.list(profileId: "main")).thenAnswer((_) => stale.future);
    final reading = cubit.refresh();

    final removing = cubit.remove(
      serverId: "posts",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(cubit.state, shows(const [_posts, _issues], removing: {"posts"}));
    expect(
      await cubit.remove(
        serverId: "posts",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isFalse,
      reason: "once is enough",
    );

    answer(profileId: "main", servers: const [_issues]);
    removed.complete(ApiResponse.success(const SuccessEmptyResponse()));
    expect(await removing, isTrue);
    stale.complete(ApiResponse.success(const AddedMcpServerList(servers: [_posts, _issues])));
    await reading;
    expect(cubit.state, shows(const [_issues]));
    verify(
      () => api.remove(
        request: request,
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  test("a removal the computer didn't confirm shows what it holds", () async {
    when(
      () => api.remove(
        request: const RemoveAddedMcpServerRequest(serverId: "posts"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = await create();
    expect(
      await cubit.remove(
        serverId: "posts",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isFalse,
    );
    expect(cubit.state, shows(const [_posts, _issues]));
  });
}
