import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockPluginManagementService() extends Mock implements PluginManagementService {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockLifecycleSource() extends Mock implements LifecycleSource;

const _claude = "claude";
const _codex = "codex";
const _install = PluginLifecycleCommandRequest.install();
const _enable = PluginLifecycleCommandRequest.enable();

SesoriEligibleHarness _harness({
  required String pluginId,
  SesoriHarnessUnavailableReason? reason = SesoriHarnessUnavailableReason.notInstalled,
}) => SesoriEligibleHarness(
  pluginId: pluginId,
  name: pluginId,
  available: reason == null,
  unavailableReason: reason,
);

SesoriComputerState _computer({
  List<SesoriEligibleHarness>? harnesses,
  String bridgeId = "studio",
}) => SesoriComputerState.notSetUp(
  bridgeId: bridgeId,
  eligibleHarnesses: harnesses ?? [_harness(pluginId: _claude), _harness(pluginId: _codex)],
);

PluginManagementLoadResult _snapshot({
  PluginSetupState state = PluginSetupState.runtimeMissing,
  Set<PluginManagementCapability> capabilities = const {
    PluginManagementCapability.install,
    PluginManagementCapability.authentication,
  },
}) => PluginManagementLoadResult.supported(
  refreshError: null,
  response: PluginManagementResponse(
    snapshotToken: "token",
    bridgeId: "studio",
    defaultPluginId: null,
    defaultIdleTimeoutMins: 10,
    plugins: [
      for (final id in [_claude, _codex])
        PluginManagementMetadata(
          setup: PluginSetupMetadata(
            id: id,
            displayName: id,
            state: state,
            runtimeVersion: null,
            newerRuntimeVersion: null,
            actionHint: null,
          ),
          runtimeState: PluginRuntimeState.dormant,
          workState: PluginManagementWorkState.idle,
          installActivity: null,
          installProgress: null,
          idleTimeoutMins: 10,
          hasIdleTimeoutOverride: false,
          managementCapabilities: capabilities,
          mcpScopes: null,
          actionHint: null,
          failureReason: null,
          accountsSupport: null,
          accountDefaultName: null,
          accountRemovalNotice: null,
          computerAccountEmail: null,
        ),
    ],
  ),
);

const _running = PluginInstallState.inProgress(progress: PluginInstallProgress.unknown());

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockPluginManagementService management;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<PluginManagementLoadResult> snapshots;
  late BehaviorSubject<Map<String, PluginInstallState>> installs;
  late BehaviorSubject<Map<String, PluginAuthenticationChallenge>> challenges;
  late SesoriProfileService profiles;
  late BehaviorSubject<LifecycleState> lifecycle;
  late LifecycleSource lifecycleSource;

  setUpAll(() => registerFallbackValue(_install));

  setUp(() {
    management = _MockPluginManagementService();
    profiles = _MockSesoriProfileService();
    lifecycle = BehaviorSubject.seeded(LifecycleState.resumed, sync: true);
    lifecycleSource = _MockLifecycleSource();
    when(() => lifecycleSource.lifecycleStateStream).thenAnswer((_) => lifecycle.stream);
    computer = BehaviorSubject.seeded(_computer(), sync: true);
    snapshots = BehaviorSubject.seeded(_snapshot(), sync: true);
    installs = BehaviorSubject.seeded(const {}, sync: true);
    challenges = BehaviorSubject.seeded(const {}, sync: true);
    when(() => profiles.computer).thenAnswer((_) => computer.stream);
    when(profiles.refresh).thenAnswer((_) async {});
    when(() => management.snapshots).thenAnswer((_) => snapshots.stream);
    when(() => management.installStates).thenAnswer((_) => installs.stream);
    when(() => management.authenticationChallenges).thenAnswer((_) => challenges.stream);
    when(management.refresh).thenAnswer((_) async {});
    when(() => management.checkSetup(pluginId: any(named: "pluginId"))).thenAnswer((_) async {});
    // As the service does, the row shows from the tap on.
    when(
      () => management.command(
        pluginId: any(named: "pluginId"),
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((
      call,
    ) async {
      installs.add({call.namedArguments[#pluginId] as String: _running});
      return const PluginManagementMutationResult.uncertain();
    });
  });

  SesoriFirstSetupCubit newCubit() =>
      SesoriFirstSetupCubit(managementService: management, profileService: profiles, lifecycleSource: lifecycleSource);

  Future<SesoriFirstSetupCubit> build() async {
    final cubit = newCubit();
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  SesoriFirstSetupState at(SesoriFirstSetupStep step) => SesoriFirstSetupState.tool(pluginId: _claude, step: step);
  const installing = SesoriFirstSetupStep.installing();
  const stopped = SesoriFirstSetupStep.installFailed(problem: SesoriInstallProblem.stopped);

  test("a picked tool installs, asks for its sign-in and ends ready", () async {
    final cubit = await build();
    expect(cubit.state, const SesoriFirstSetupState.closed());
    cubit.choose();
    expect(cubit.state, const SesoriFirstSetupState.choosing(installable: {_claude, _codex}));

    final steps = <SesoriFirstSetupState>[];
    final subscription = cubit.stream.listen(steps.add);
    addTearDown(subscription.cancel);
    expect(cubit.open(pluginId: _claude, installsByHand: true), isTrue);
    await pumpEventQueue();
    verify(
      () => management.command(
        pluginId: _claude,
        request: _install,
        computer: any(named: "computer"),
      ),
    ).called(1);

    // The install's row goes before the computer says how the tool is now.
    installs.add(const {});
    await pumpEventQueue();
    snapshots.add(_snapshot(state: PluginSetupState.authenticationRequired));
    await pumpEventQueue();
    snapshots.add(_snapshot(state: PluginSetupState.ready));
    computer.add(
      _computer(
        harnesses: [_harness(pluginId: _claude, reason: null)],
      ),
    );
    await pumpEventQueue();

    expect(steps, [
      at(const SesoriFirstSetupStep.checking()),
      at(installing),
      at(const SesoriFirstSetupStep.signIn()),
      at(const SesoriFirstSetupStep.ready()),
    ]);
  });

  test("a tool already installed skips the install", () async {
    snapshots.add(_snapshot(state: PluginSetupState.authenticationRequired));
    final cubit = await build();

    cubit.open(pluginId: _claude, installsByHand: true);
    await pumpEventQueue();

    expect(cubit.state, at(const SesoriFirstSetupStep.signIn()));
    verifyNever(
      () => management.command(
        pluginId: any(named: "pluginId"),
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    );
  });

  test("a running install shows again on a new page, without a second one", () async {
    installs.add(const {_claude: _running});
    final cubit = await build();

    expect(cubit.state, at(installing));
    verifyNever(
      () => management.command(
        pluginId: any(named: "pluginId"),
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    );
  });

  /// The phone's page while the computer installs Claude Code, stops at its
  /// sign-in and installs Codex instead.
  Future<void> installAnotherTool() async {
    installs.add(const {_claude: _running});
    await pumpEventQueue();
    installs.add(const {});
    snapshots.add(_snapshot(state: PluginSetupState.authenticationRequired));
    await pumpEventQueue();
    installs.add(const {_codex: _running});
    await pumpEventQueue();
  }

  test("a page that follows another device's setup goes on to the next tool installed there", () async {
    final cubit = await build();
    await installAnotherTool();
    expect(cubit.state, const SesoriFirstSetupState.tool(pluginId: _codex, step: installing));
  });

  test("a tool picked here keeps its page while another device installs another one", () async {
    final cubit = await build();
    cubit.open(pluginId: _claude, installsByHand: true);
    await installAnotherTool();
    expect(cubit.state, at(const SesoriFirstSetupStep.signIn()));
  });

  test("a running install does not take the page while another tool is ready", () async {
    computer.add(
      _computer(
        harnesses: [
          _harness(pluginId: _claude),
          _harness(pluginId: _codex, reason: null),
        ],
      ),
    );
    installs.add(const {_claude: _running});

    expect((await build()).state, const SesoriFirstSetupState.closed());
  });

  test("a failed install can be tried again", () async {
    final cubit = await build();
    cubit.open(pluginId: _claude, installsByHand: true);
    await pumpEventQueue();
    installs.add(const {_claude: PluginInstallState.failed()});
    await pumpEventQueue();
    expect(cubit.state, at(stopped));

    cubit.retryInstall();
    await pumpEventQueue();
    expect(cubit.state, at(installing));
    verify(
      () => management.command(
        pluginId: _claude,
        request: _install,
        computer: any(named: "computer"),
      ),
    ).called(2);
  });

  test("an install the computer refuses says so and stays open to a retry", () async {
    when(
      () => management.command(
        pluginId: _claude,
        request: _install,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      installs
        ..add(const {_claude: _running})
        ..add(const {});
      return PluginManagementMutationResult.failure(error: ApiError.generic());
    });
    final cubit = await build();
    cubit.open(pluginId: _claude, installsByHand: true);
    await pumpEventQueue();

    expect(
      cubit.state,
      at(const SesoriFirstSetupStep.installFailed(problem: SesoriInstallProblem.refused)),
    );
  });

  test("a lost connection keeps the running install's page, and is no failed install", () async {
    final cubit = await build();
    cubit.open(pluginId: _claude, installsByHand: true);
    await pumpEventQueue();
    final steps = <SesoriFirstSetupState>[];
    final subscription = cubit.stream.listen(steps.add);
    addTearDown(subscription.cancel);

    // As the services drop everything with the connection.
    installs.add(const {});
    snapshots.add(const PluginManagementLoadResult.loading());
    computer.add(const SesoriComputerState.pending());
    await pumpEventQueue();
    // Back, with Sesori's own state first.
    computer.add(_computer());
    await pumpEventQueue();
    installs.add(const {_claude: _running});
    snapshots.add(_snapshot());
    await pumpEventQueue();

    expect(steps, isEmpty);
    expect(cubit.state, at(installing));
  });

  test("a failed load after a reconnect keeps the running install's page, and is asked again", () {
    fakeAsync((async) {
      final cubit = newCubit();
      async.flushMicrotasks();
      cubit.open(pluginId: _claude, installsByHand: true);
      async.flushMicrotasks();

      installs.add(const {});
      snapshots.add(PluginManagementLoadResult.failure(error: ApiError.generic()));
      async.flushMicrotasks();
      expect(cubit.state, at(installing));
      async.elapse(SesoriFirstSetupCubit.checkInterval);
      verify(() => management.checkSetup(pluginId: _claude)).called(1);

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test("a failed load is no failed install while the user installs by hand", () async {
    snapshots.add(_snapshot(capabilities: const {}));
    final cubit = await build();
    cubit.open(pluginId: _claude, installsByHand: true);

    snapshots
      ..add(const PluginManagementLoadResult.loading())
      ..add(PluginManagementLoadResult.failure(error: ApiError.generic()));
    await pumpEventQueue();
    expect(cubit.state, at(const SesoriFirstSetupStep.checking()));

    snapshots.add(_snapshot(capabilities: const {}));
    await pumpEventQueue();
    expect(cubit.state, at(const SesoriFirstSetupStep.installByHand(update: false)));
  });

  test("Try again during a check installs once the check is done", () {
    fakeAsync((async) {
      final check = Completer<void>();
      when(() => management.checkSetup(pluginId: _claude)).thenAnswer((_) => check.future);
      final cubit = newCubit();
      async.flushMicrotasks();
      cubit.open(pluginId: _claude, installsByHand: true);
      async.flushMicrotasks();
      installs.add(const {_claude: PluginInstallState.failed()});
      async.elapse(SesoriFirstSetupCubit.checkInterval);
      clearInteractions(management);

      cubit.retryInstall();
      async.flushMicrotasks();
      expect(cubit.state, at(installing));
      verifyNever(
        () => management.command(
          pluginId: _claude,
          request: _install,
          computer: any(named: "computer"),
        ),
      );

      check.complete();
      async.flushMicrotasks();
      expect(cubit.state, at(installing));
      verify(
        () => management.command(
          pluginId: _claude,
          request: _install,
          computer: any(named: "computer"),
        ),
      ).called(1);

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test("another computer starts over", () async {
    final cubit = await build();
    cubit.choose();

    computer.add(_computer(bridgeId: "laptop"));
    await pumpEventQueue();

    expect(cubit.state, const SesoriFirstSetupState.closed());
  });

  test("a computer that can't install Claude Code gives the command, and notices the tool", () {
    fakeAsync((async) {
      snapshots.add(_snapshot(capabilities: const {PluginManagementCapability.authentication}));
      final cubit = newCubit();
      async.flushMicrotasks();
      cubit.choose();
      expect(cubit.state, const SesoriFirstSetupState.choosing(installable: {}));
      cubit.open(pluginId: _claude, installsByHand: true);
      async.flushMicrotasks();
      expect(cubit.state, at(const SesoriFirstSetupStep.installByHand(update: false)));
      verifyNever(
        () => management.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      );

      async.elapse(SesoriFirstSetupCubit.checkInterval * 2);
      verify(() => management.checkSetup(pluginId: _claude)).called(2);

      snapshots.add(
        _snapshot(
          state: PluginSetupState.authenticationRequired,
          capabilities: const {PluginManagementCapability.authentication},
        ),
      );
      async.flushMicrotasks();
      expect(cubit.state, at(const SesoriFirstSetupStep.signIn()));
      async.elapse(SesoriFirstSetupCubit.checkInterval * 3);
      verifyNever(() => management.checkSetup(pluginId: _claude));

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test("the checks stop with the page", () {
    fakeAsync((async) {
      installs.add(const {_claude: PluginInstallState.failed()});
      final cubit = newCubit();
      async.flushMicrotasks();
      snapshots.add(_snapshot(capabilities: const {}));
      cubit.open(pluginId: _claude, installsByHand: true);
      async.elapse(SesoriFirstSetupCubit.checkInterval);
      verify(() => management.checkSetup(pluginId: _claude)).called(1);

      cubit.leave();
      async.elapse(SesoriFirstSetupCubit.checkInterval * 3);
      expect(cubit.state, const SesoriFirstSetupState.closed());
      verifyNever(() => management.checkSetup(pluginId: _claude));

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test("the checks stop while the app is in the background and start again after", () {
    fakeAsync((async) {
      snapshots.add(_snapshot(capabilities: const {}));
      final cubit = newCubit();
      async.flushMicrotasks();
      cubit.open(pluginId: _claude, installsByHand: true);
      async.elapse(SesoriFirstSetupCubit.checkInterval);
      verify(() => management.checkSetup(pluginId: _claude)).called(1);

      lifecycle
        ..add(LifecycleState.inactive)
        ..add(LifecycleState.hidden)
        ..add(LifecycleState.paused);
      async.elapse(SesoriFirstSetupCubit.checkInterval * 3);
      // A new answer meanwhile does not start them.
      snapshots.add(_snapshot(capabilities: const {}));
      async.elapse(SesoriFirstSetupCubit.checkInterval * 3);
      verifyNever(() => management.checkSetup(pluginId: _claude));

      lifecycle.add(LifecycleState.resumed);
      async.elapse(SesoriFirstSetupCubit.checkInterval * 2);
      verify(() => management.checkSetup(pluginId: _claude)).called(2);

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test("an old tool with a command is updated by hand, and noticed", () {
    fakeAsync((async) {
      snapshots.add(_snapshot(state: PluginSetupState.runtimeOutdated));
      final cubit = newCubit();
      async.flushMicrotasks();
      expect(cubit.open(pluginId: _claude, installsByHand: true), isTrue);
      async.flushMicrotasks();
      expect(cubit.state, at(const SesoriFirstSetupStep.installByHand(update: true)));
      async.elapse(SesoriFirstSetupCubit.checkInterval);
      verify(() => management.checkSetup(pluginId: _claude)).called(1);
      verifyNever(
        () => management.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      );

      snapshots.add(_snapshot(state: PluginSetupState.authenticationRequired));
      async.flushMicrotasks();
      expect(cubit.state, at(const SesoriFirstSetupStep.signIn()));

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  for (final (setup, reason) in [
    (PluginSetupState.ready, SesoriHarnessUnavailableReason.turnedOff),
    (PluginSetupState.ready, SesoriHarnessUnavailableReason.failed),
    (PluginSetupState.unavailable, SesoriHarnessUnavailableReason.unusable),
    (PluginSetupState.unknown, SesoriHarnessUnavailableReason.setupUnknown),
    (PluginSetupState.runtimeOutdated, SesoriHarnessUnavailableReason.outdated),
  ]) {
    test("a tool that can't start as ${reason.name} is started from its page", () async {
      computer.add(
        _computer(
          harnesses: [_harness(pluginId: _claude, reason: reason)],
        ),
      );
      snapshots.add(_snapshot(state: setup, capabilities: const {PluginManagementCapability.lifecycle}));
      final answer = Completer<PluginManagementMutationResult>();
      when(
        () => management.command(
          pluginId: _claude,
          request: _enable,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => answer.future);
      final cubit = await build();
      SesoriFirstSetupState blocked({required bool tried}) =>
          at(SesoriFirstSetupStep.blocked(reason: reason, hint: null, tried: tried));

      expect(cubit.open(pluginId: _claude, installsByHand: false), isTrue);
      expect(cubit.state, blocked(tried: false));
      final started = cubit.start();
      unawaited(cubit.start());
      expect(cubit.state, at(const SesoriFirstSetupStep.checking()));
      answer.complete(const PluginManagementMutationResult.uncertain());
      await started;
      expect(cubit.state, blocked(tried: true));
      verify(
        () => management.command(
          pluginId: _claude,
          request: _enable,
          computer: any(named: "computer"),
        ),
      ).called(1);

      computer.add(_computer(harnesses: [_harness(pluginId: _claude, reason: null)]));
      await pumpEventQueue();
      expect(cubit.state, at(const SesoriFirstSetupStep.ready()));
    });
  }

  test("a computer that takes no start for the tool leaves it to the settings", () async {
    snapshots.add(_snapshot(state: PluginSetupState.runtimeOutdated));
    final cubit = await build();

    expect(cubit.open(pluginId: _claude, installsByHand: false), isFalse);
    expect(cubit.state, const SesoriFirstSetupState.closed());
  });
}
