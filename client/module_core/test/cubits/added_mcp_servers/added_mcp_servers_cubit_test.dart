import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart" show MockSesoriProfileService, connectedStatus;

class _MockApi() extends Mock implements AddedMcpServersApi;

const _posts = AddedMcpServerSummary(
  id: "posts",
  name: "Posts",
  signIn: AddedMcpServerSignIn.key,
  status: AddedMcpServerStatus.ready,
  allAgents: true,
  toolCount: 2,
);
const _issues = AddedMcpServerSummary(
  id: "issues",
  name: "Issues",
  signIn: AddedMcpServerSignIn.none,
  status: AddedMcpServerStatus.ready,
  allAgents: true,
  toolCount: null,
);

void main() {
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

  test("removing locks the row until the computer answered, and a list read before doesn't bring it back", () async {
    const request = RemoveAddedMcpServerRequest(serverId: "posts");
    final removed = Completer<ApiResponse<SuccessEmptyResponse>>();
    when(() => api.remove(request: request)).thenAnswer((_) => removed.future);
    final cubit = await create();
    final stale = Completer<ApiResponse<AddedMcpServerList>>();
    when(() => api.list(profileId: "main")).thenAnswer((_) => stale.future);
    final reading = cubit.refresh();

    final removing = cubit.remove(serverId: "posts");
    expect(cubit.state, shows(const [_posts, _issues], removing: {"posts"}));
    expect(await cubit.remove(serverId: "posts"), isFalse, reason: "once is enough");

    answer(profileId: "main", servers: const [_issues]);
    removed.complete(ApiResponse.success(const SuccessEmptyResponse()));
    expect(await removing, isTrue);
    stale.complete(ApiResponse.success(const AddedMcpServerList(servers: [_posts, _issues])));
    await reading;
    expect(cubit.state, shows(const [_issues]));
    verify(() => api.remove(request: request)).called(1);
  });

  test("a removal the computer didn't confirm shows what it holds", () async {
    when(() => api.remove(request: const RemoveAddedMcpServerRequest(serverId: "posts")))
        .thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = await create();
    expect(await cubit.remove(serverId: "posts"), isFalse);
    expect(cubit.state, shows(const [_posts, _issues]));
  });
}
