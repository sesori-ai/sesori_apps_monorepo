import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockWeeklyAllowanceApi() extends Mock implements WeeklyAllowanceApi;

ConnectionStatus _connected() => const ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
  health: HealthResponse(healthy: true, version: "2.0.0", filesystemAccessDegraded: false, bridgeKind: BridgeKind.cli),
);

PluginMetadata _plugin({required String id, required String displayName, required bool reports}) => PluginMetadata(
  id: id,
  displayName: displayName,
  isDefault: false,
  state: PluginLifecycleState.ready,
  actionHint: null,
  failureBlock: null,
  mcpScopes: null,
  failureReason: null,
  reportsWeeklyAllowance: reports,
);

void main() {
  late _MockWeeklyAllowanceApi api;
  late MockConnectionService connectionService;
  late BehaviorSubject<ConnectionStatus> status;
  late StreamController<SseEvent> events;

  setUp(() {
    api = _MockWeeklyAllowanceApi();
    connectionService = MockConnectionService();
    status = BehaviorSubject.seeded(_connected());
    events = StreamController.broadcast(sync: true);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => connectionService.events).thenAnswer((_) => events.stream);
  });

  tearDown(() async {
    await status.close();
    await events.close();
  });

  WeeklyAllowanceCubit createCubit({required List<PluginMetadata> plugins}) => WeeklyAllowanceCubit(
    repository: WeeklyAllowanceRepository(
      pluginRepository: stubbedPluginRepository(plugins: plugins),
      api: api,
      connectionService: connectionService,
    ),
    connectionService: connectionService,
  );

  test("loads the reporting harnesses' computer-login allowances, sorted by name, as percent left", () async {
    when(api.list).thenAnswer(
      (_) async => ApiResponse.success(
        const WeeklyAllowanceListResponse(
          allowances: [
            WeeklyAllowance(pluginId: "codex", accountId: null, usedPercent: 20, resetsAt: null),
            WeeklyAllowance(pluginId: "claude-code", accountId: null, usedPercent: 38, resetsAt: 1766048400000),
            WeeklyAllowance(pluginId: "claude-code", accountId: "work", usedPercent: 90, resetsAt: null),
          ],
        ),
      ),
    );
    final cubit = createCubit(
      plugins: [
        _plugin(id: "codex", displayName: "Codex", reports: true),
        _plugin(id: "claude-code", displayName: "Claude Code", reports: true),
      ],
    );
    addTearDown(cubit.close);
    await pumpEventQueue();

    expect(cubit.state, [
      HarnessWeeklyAllowance(
        pluginId: "claude-code",
        displayName: "Claude Code",
        percentLeft: 62,
        resetsAt: DateTime.fromMillisecondsSinceEpoch(1766048400000),
      ),
      const HarnessWeeklyAllowance(pluginId: "codex", displayName: "Codex", percentLeft: 80, resetsAt: null),
    ]);
  });

  test("never calls the route when no harness reports an allowance, as on older bridges", () async {
    final cubit = createCubit(
      plugins: [_plugin(id: "opencode", displayName: "OpenCode", reports: false)],
    );
    addTearDown(cubit.close);
    await pumpEventQueue();

    expect(cubit.state, isEmpty);
    verifyNever(api.list);
  });

  test("replaces a harness's entry from a reading after a turn and reloads on reconnect", () async {
    when(api.list).thenAnswer(
      (_) async => ApiResponse.success(
        const WeeklyAllowanceListResponse(
          allowances: [WeeklyAllowance(pluginId: "codex", accountId: null, usedPercent: 20, resetsAt: null)],
        ),
      ),
    );
    final cubit = createCubit(
      plugins: [_plugin(id: "codex", displayName: "Codex", reports: true)],
    );
    addTearDown(cubit.close);
    await pumpEventQueue();

    events.add(
      SseEvent(
        data: const SesoriSseEvent.weeklyAllowanceChanged(
          allowance: WeeklyAllowance(pluginId: "codex", accountId: null, usedPercent: 25, resetsAt: null),
        ),
      ),
    );
    expect(cubit.state.single.percentLeft, 75);

    status.add(_connected());
    await pumpEventQueue();
    verify(api.list).called(2);
    expect(cubit.state.single.percentLeft, 80);
  });

  test("a load that finishes after a newer one is dropped", () async {
    final first = Completer<ApiResponse<WeeklyAllowanceListResponse>>();
    var calls = 0;
    ApiResponse<WeeklyAllowanceListResponse> used(int percent) => ApiResponse.success(
      WeeklyAllowanceListResponse(
        allowances: [WeeklyAllowance(pluginId: "codex", accountId: null, usedPercent: percent, resetsAt: null)],
      ),
    );
    when(api.list).thenAnswer((_) => ++calls == 1 ? first.future : Future.value(used(40)));
    final cubit = createCubit(
      plugins: [_plugin(id: "codex", displayName: "Codex", reports: true)],
    );
    addTearDown(cubit.close);
    await pumpEventQueue();

    status.add(_connected());
    await pumpEventQueue();
    expect(cubit.state.single.percentLeft, 60);

    first.complete(used(10));
    await pumpEventQueue();
    expect(cubit.state.single.percentLeft, 60);
  });
}
