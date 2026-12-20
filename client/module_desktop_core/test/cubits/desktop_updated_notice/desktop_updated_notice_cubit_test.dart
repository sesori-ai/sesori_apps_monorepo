import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _version = DesktopUpdateVersion(version: "2.0.1", internalBuildNumber: null);
const _starting = DesktopUpdatedNoticeState.startingBridge(version: _version);
const _updated = DesktopUpdatedNoticeState.updated(version: _version);
const _hidden = DesktopUpdatedNoticeState.hidden();

const _config = ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: "studio");
const _connected = ConnectionStatus.connected(
  config: _config,
  health: HealthResponse(healthy: true, version: "2.0.1", filesystemAccessDegraded: false),
);

void main() {
  late BehaviorSubject<BridgeProcessState> processStates;
  late BehaviorSubject<ConnectionStatus> statuses;
  late _MockBridgeProcessService processService;
  late _MockConnectionService connectionService;
  late _MockDesktopUpdateService updateService;

  setUp(() {
    processStates = BehaviorSubject.seeded(const BridgeProcessStopped());
    statuses = BehaviorSubject.seeded(const ConnectionStatus.disconnected());
    processService = _MockBridgeProcessService();
    when(() => processService.states).thenAnswer((_) => processStates.stream);
    when(() => processService.state).thenAnswer((_) => processStates.value);
    connectionService = _MockConnectionService();
    when(() => connectionService.status).thenAnswer((_) => statuses.stream);
    when(() => connectionService.currentStatus).thenAnswer((_) => statuses.value);
    updateService = _MockDesktopUpdateService();
  });

  tearDown(() async {
    await processStates.close();
    await statuses.close();
  });

  /// [afterUpdate]: whether this launch follows a restart into an update,
  /// which the update service learns from what the restart recorded.
  DesktopUpdatedNoticeCubit create({required bool afterUpdate}) {
    when(() => updateService.takeUpdatedVersion()).thenAnswer((_) async => afterUpdate ? _version : null);
    return DesktopUpdatedNoticeCubit(
      updateService: updateService,
      processService: processService,
      connectionService: connectionService,
    );
  }

  test("a launch that isn't after an update says nothing", () {
    fakeAsync((async) {
      final cubit = create(afterUpdate: false);
      processStates.add(const BridgeProcessStarting());
      async.flushMicrotasks();
      statuses.add(_connected);
      async.flushMicrotasks();

      expect(cubit.state, _hidden);
      cubit.close();
      async.flushMicrotasks();
    });
  });

  test("after an update it waits for the bridge, says updated a moment, then goes", () {
    fakeAsync((async) {
      final cubit = create(afterUpdate: true);
      async.flushMicrotasks();
      // The bridge has not been started yet when the window opens.
      expect(cubit.state, _updated);

      processStates.add(const BridgeProcessStarting());
      async.flushMicrotasks();
      expect(cubit.state, _starting);
      processStates.add(const BridgeProcessRunning(pid: 7));
      async.flushMicrotasks();
      // Running comes at spawn, before the app reaches the bridge.
      async.elapse(const Duration(seconds: 30));
      expect(cubit.state, _starting);

      statuses.add(_connected);
      async.flushMicrotasks();
      expect(cubit.state, _updated);

      async.elapse(DesktopUpdatedNoticeCubit.updatedHold - const Duration(milliseconds: 1));
      expect(cubit.state, _updated);
      async.elapse(const Duration(milliseconds: 1));
      expect(cubit.state, _hidden);

      // A later bridge restart doesn't bring it back.
      processStates.add(const BridgeProcessStarting());
      async.flushMicrotasks();
      expect(cubit.state, _hidden);
      cubit.close();
      async.flushMicrotasks();
    });
  });

  test("a bridge that starts and connects while the record is read says updated at once", () {
    fakeAsync((async) {
      final cubit = create(afterUpdate: true);
      processStates.add(const BridgeProcessRunning(pid: 7));
      statuses.add(_connected);
      async.flushMicrotasks();

      expect(cubit.state, _updated);
      async.elapse(DesktopUpdatedNoticeCubit.updatedHold);
      expect(cubit.state, _hidden);
      cubit.close();
      async.flushMicrotasks();
    });
  });

  test("a connection that comes before the local start never waits for it", () {
    fakeAsync((async) {
      final cubit = create(afterUpdate: true);
      async.flushMicrotasks();
      statuses.add(_connected);
      async.flushMicrotasks();

      processStates.add(const BridgeProcessStarting());
      async.flushMicrotasks();
      expect(cubit.state, _updated);
      async.elapse(DesktopUpdatedNoticeCubit.updatedHold);
      expect(cubit.state, _hidden);
      cubit.close();
      async.flushMicrotasks();
    });
  });

  test("a bridge already starting when the window opens shows the wait at once", () async {
    processStates.add(const BridgeProcessStarting());
    final cubit = create(afterUpdate: true);
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, _starting);
  });

  test("a bridge left off only says updated, then goes", () {
    fakeAsync((async) {
      final cubit = create(afterUpdate: true);
      async.flushMicrotasks();
      async.elapse(DesktopUpdatedNoticeCubit.updatedHold);

      expect(cubit.state, _hidden);
      cubit.close();
      async.flushMicrotasks();
    });
  });

  test("a bridge that fails to start ends the wait", () {
    fakeAsync((async) {
      final cubit = create(afterUpdate: true);
      async.flushMicrotasks();
      processStates.add(const BridgeProcessStarting());
      async.flushMicrotasks();

      processStates.add(const BridgeProcessStartFailed(message: "fixture"));
      async.flushMicrotasks();
      expect(cubit.state, _updated);
      async.elapse(DesktopUpdatedNoticeCubit.updatedHold);
      expect(cubit.state, _hidden);
      cubit.close();
      async.flushMicrotasks();
    });
  });
}

class _MockBridgeProcessService() extends Mock implements BridgeProcessService;

class _MockConnectionService() extends Mock implements ConnectionService;

class _MockDesktopUpdateService() extends Mock implements DesktopUpdateService;
