import "dart:async";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge/src/models/plugin_unavailable_after_check_exception.dart";
import "package:sesori_bridge/src/models/session_stop_source.dart";
import "package:sesori_bridge/src/runtime/bridge_runtime_server_exception.dart";
import "package:sesori_bridge/src/runtime/plugin_generation_factory.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "../../helpers/log_capture.dart";

const _testHostJsonStore = _UnusedHostJsonStore();

void main() {
  test("snapshot emissions cannot be mutated by subscribers", () async {
    final runtime = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));
    addTearDown(runtime.dispose);

    final snapshots = await runtime.snapshots.first;

    expect(snapshots.clear, throwsUnsupportedError);
    expect((await runtime.snapshots.first).single.pluginId, "one");
  });

  test("only the latest setup inspection can update a slot", () async {
    final firstGate = Completer<PluginSetupStatus>();
    final secondGate = Completer<PluginSetupStatus>();
    final gates = [firstGate, secondGate];
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(inspect: () => gates.removeAt(0).future),
    );
    addTearDown(runtime.dispose);

    final first = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
    final second = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
    secondGate.complete(const PluginSetupReady());
    expect((await second)["one"], isA<PluginSetupReady>());
    firstGate.complete(const PluginSetupRuntimeMissing(actionHint: "stale"));

    expect((await first)["one"], isA<PluginSetupReady>());
    expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
  });

  test("a running backend too old for Sesori's tools overrides its descriptor's claim", () async {
    for (final (carries, expected) in [(null, true), (true, true), (false, false)]) {
      final runtime = _runtime(
        factory: _FakeGenerationFactory(
          startGate: Future<void>.value(),
          pluginFactory: (_) => _FakePlugin(api: carries == null ? _FakeApi() : _SesoriToolsApi(carries: carries)),
        ),
        descriptor: const _SesoriToolsDescriptor(),
      );
      addTearDown(runtime.dispose);
      expect(runtime.injectsSesoriTools(pluginId: "one"), isTrue, reason: "declared before start");

      await runtime.startEager(pluginIds: const ["one"]);

      expect(runtime.injectsSesoriTools(pluginId: "one"), expected, reason: "running backend carries: $carries");
    }
    final undeclared = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));
    addTearDown(undeclared.dispose);
    expect(undeclared.injectsSesoriTools(pluginId: "one"), isFalse);
  });

  test("a started generation runs its warm-up exactly once", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    await runtime.startEager(pluginIds: const ["one"]);
    await runtime.use<void>(pluginId: "one", operation: _TestOperation.use, body: (_) async {});

    expect(factory.plugins.single.onStartedCount, 1);
  });

  test("logs entering degraded and recovering once per transition", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    final logs = BufferingStdout();

    await IOOverrides.runZoned(() async {
      await runtime.startEager(pluginIds: const ["one"]);
      final statuses = factory.plugins.single.statuses;
      for (final hint in ["Retry once.", "Retry twice."]) {
        statuses.add(
          PluginDegraded(
            since: DateTime.utc(2026, 11, 2),
            recoverable: true,
            requiresUserAction: true,
            userActionHint: hint,
          ),
        );
        await pumpEventQueue();
      }
      expect(runtime.snapshot.single.state, isA<PluginRuntimeDegraded>());
      statuses.add(const PluginReady());
      await pumpEventQueue();
    }, stderr: () => logs);

    expect(RegExp('Plugin "one" degraded: PluginDegraded').allMatches(logs.text), hasLength(1));
    expect(logs.text, contains("Retry once."));
    expect(RegExp('Plugin "one" recovered: PluginReady').allMatches(logs.text), hasLength(1));
  });

  test("snapshots carry the plugin's latest degraded hint only while degraded", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final statuses = factory.plugins.single.statuses;
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());

    for (final hint in ["Retry once.", "Retry twice."]) {
      statuses.add(
        PluginDegraded(
          since: DateTime.utc(2026, 11, 2),
          recoverable: true,
          requiresUserAction: true,
          userActionHint: hint,
        ),
      );
      await pumpEventQueue();
      expect(runtime.snapshot.single.state, PluginRuntimeDegraded(actionHint: hint));
    }

    statuses.add(
      PluginDegraded(
        since: DateTime.utc(2026, 11, 2),
        recoverable: true,
        requiresUserAction: false,
        userActionHint: "Not an instruction.",
      ),
    );
    await pumpEventQueue();
    expect(runtime.snapshot.single.state, const PluginRuntimeDegraded(actionHint: null));

    statuses.add(const PluginRestarting(attempt: 1, reason: null));
    await pumpEventQueue();
    expect(runtime.snapshot.single.state, const PluginRuntimeDegraded(actionHint: null));

    statuses.add(const PluginReady());
    await pumpEventQueue();
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());
  });

  test("a warm-up that fails or hangs neither fails nor delays the start", () async {
    final warmUpGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(api: _FakeApi())
        ..onStartedHandler = () async {
          await warmUpGate.future;
          throw StateError("warm-up failed");
        },
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    await runtime.startEager(pluginIds: const ["one"]);
    await runtime.use<void>(pluginId: "one", operation: _TestOperation.use, body: (_) async {});

    expect(runtime.snapshot.single.state, const PluginRuntimeActive());
    warmUpGate.complete();
    await Future<void>.delayed(Duration.zero);
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());
  });

  test("dispose aborts and awaits an active managed install", () async {
    final installGate = Completer<void>();
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(
        install: (startAborted, runtimeInUse) async* {
          yield const ProvisionResolving();
          await installGate.future;
          if (startAborted.isAborted) throw const PluginStartAbortedException();
          yield const ProvisionReady(binaryPath: "/managed/one");
        },
      ),
    );
    addTearDown(runtime.dispose);

    final events = <RuntimeProvisionProgress>[];
    final done = runtime.installRuntime(pluginId: "one", isUpgrade: false).listen(events.add).asFuture<void>();
    await Future<void>.delayed(Duration.zero);
    expect(events.single, isA<ProvisionResolving>());

    var disposed = false;
    final disposal = runtime.dispose().then((_) => disposed = true);
    await Future<void>.delayed(Duration.zero);
    expect(disposed, isFalse);

    installGate.complete();
    await expectLater(done, throwsA(isA<PluginStartAbortedException>()));
    await disposal;
    expect(disposed, isTrue);
  });

  test("installRuntime reports a live generation to the descriptor", () async {
    final installGate = Completer<void>();
    final inUseReadings = <bool>[];
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(
        install: (startAborted, runtimeInUse) async* {
          inUseReadings.add(runtimeInUse.isInUse);
          await installGate.future;
          inUseReadings.add(runtimeInUse.isInUse);
          yield const ProvisionReady(binaryPath: "/managed/one");
        },
      ),
    );
    addTearDown(runtime.dispose);

    final done = runtime.installRuntime(pluginId: "one", isUpgrade: false).drain<void>();
    await _waitUntil(() => inUseReadings.isNotEmpty);
    await runtime.start(pluginId: "one");
    installGate.complete();
    await done;

    expect(inUseReadings, [false, true], reason: "the signal is read live, not captured at install start");
  });

  test("needsManagedRuntimeUpgrade asks the descriptor with the slot's registration", () async {
    final queries =
        <
          ({PluginConfig config, Map<String, String> environment, HostProcessService processes, String stateDirectory})
        >[];
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(
        upgradeNeeded: ({required config, required processes, required environment, required stateDirectory}) {
          queries.add((config: config, processes: processes, environment: environment, stateDirectory: stateDirectory));
          return true;
        },
      ),
    );
    addTearDown(runtime.dispose);

    expect(await runtime.needsManagedRuntimeUpgrade(pluginId: "one"), isTrue);
    expect(queries.single.stateDirectory, ".");
    expect(queries.single.environment, isEmpty);
  });

  test("needsManagedRuntimeUpgrade declines for a descriptor without a managed runtime", () async {
    final runtime = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));
    addTearDown(runtime.dispose);

    expect(await runtime.needsManagedRuntimeUpgrade(pluginId: "one"), isFalse);
  });

  test("installRuntime fails immediately while shutting down", () async {
    final runtime = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));
    addTearDown(runtime.dispose);

    runtime.beginShutdown();
    final events = await runtime.installRuntime(pluginId: "one", isUpgrade: false).toList();

    expect(events.single, isA<ProvisionFailed>());
  });

  test("a plugin declaring accounts must be able to forget them", () {
    expect(
      () => _runtime(
        factory: _FakeGenerationFactory(startGate: Future<void>.value()),
        descriptor: const _AccountsWithoutForgetDescriptor(),
      ),
      throwsArgumentError,
    );
  });

  test("a plugin declaring sign-in again must say whether it restarts afterwards", () {
    expect(
      () => _runtime(
        factory: _FakeGenerationFactory(startGate: Future<void>.value()),
        descriptor: const _SignInAgainWithoutDescriptor(),
      ),
      throwsArgumentError,
    );
  });

  test("restartAfterSignInAgain restarts only a plugin that keeps its login, and never while it works", () async {
    final keepsLogin = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: keepsLogin, descriptor: const _SignInAgainDescriptor(restarts: true));
    addTearDown(runtime.dispose);
    final readsLogin = _FakeGenerationFactory(startGate: Future<void>.value());
    final perSpawn = _runtime(factory: readsLogin, descriptor: const _SignInAgainDescriptor(restarts: false));
    addTearDown(perSpawn.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    await perSpawn.startEager(pluginIds: const ["one"]);

    keepsLogin.plugins.single.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    expect(await runtime.restartAfterSignInAgain(pluginId: "one"), isA<PluginRuntimeCommandConflict>());
    expect(keepsLogin.startCount, 1, reason: "a running turn is not cut off");

    keepsLogin.plugins.single.workStates.add(PluginWorkState.idle);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.idle);
    expect(await runtime.restartAfterSignInAgain(pluginId: "one"), isA<PluginRuntimeCommandApplied>());
    expect(runtime.snapshot.single.generation, 2);

    expect(await perSpawn.restartAfterSignInAgain(pluginId: "one"), isA<PluginRuntimeCommandCurrent>());
    expect(readsLogin.startCount, 1);
  });

  test("authenticate tells the plugin whose login it is, and forgetAccount reaches only an accounts plugin", () async {
    final targets = <PluginAuthenticationTarget>[];
    final forgotten = <String>[];
    final forgetStores = <HostJsonStore>[];
    final stateDirectories = <String>[];
    final descriptor = _AccountsDescriptor(
      targets: targets,
      forgotten: forgotten,
      forgetStores: forgetStores,
      stateDirectories: stateDirectories,
    );
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: descriptor,
    );
    addTearDown(runtime.dispose);
    final plain = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));
    addTearDown(plain.dispose);

    final operation = runtime.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginAuthenticationTarget.account(accountId: "a1"),
    );
    await operation.events.drain<void>();
    await runtime.forgetAccount(pluginId: "one", accountId: "a1");
    await plain.forgetAccount(pluginId: "one", accountId: "a1");
    await runtime.forgetAccount(pluginId: "unregistered", accountId: "a1");

    expect(targets.single, isA<PluginAuthenticationAccountTarget>());
    expect(forgotten, ["a1"]);
    expect(identical(forgetStores.single, _testHostJsonStore), isTrue);
    // The plugin forgets the account in the same state directory it signed it in.
    expect(stateDirectories, hasLength(2));
    expect(stateDirectories.last, stateDirectories.first);
  });

  test("accountEmail asks only an accounts plugin, for an account or the computer's login", () async {
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: const _AccountsDescriptor(targets: [], forgotten: [], forgetStores: [], stateDirectories: []),
    );
    addTearDown(runtime.dispose);
    final plain = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));
    addTearDown(plain.dispose);

    expect(await runtime.accountEmail(pluginId: "one", accountId: "a1"), "a1@example.com");
    expect(await runtime.accountEmail(pluginId: "one", accountId: null), "computer@example.com");
    expect(await plain.accountEmail(pluginId: "one", accountId: null), isNull);
    expect(await runtime.accountEmail(pluginId: "unregistered", accountId: null), isNull);
  });

  test("forgetAccount stops the running plugin's processes on the account after its secret is gone", () async {
    final events = <String>[];
    final targets = <PluginAuthenticationTarget>[];
    final stores = <HostJsonStore>[];
    final stateDirectories = <String>[];
    final runtime = _runtime(
      factory: _FakeGenerationFactory(
        startGate: Future<void>.value(),
        pluginFactory: (_) => _FakePlugin(api: _AccountProcessesApi(log: events)),
      ),
      descriptor: _AccountsDescriptor(
        targets: targets,
        forgotten: events,
        forgetStores: stores,
        stateDirectories: stateDirectories,
      ),
    );
    addTearDown(runtime.dispose);

    await runtime.forgetAccount(pluginId: "one", accountId: "a1");
    expect(events, ["a1"], reason: "a stopped plugin has no processes to stop");

    await runtime.start(pluginId: "one");
    await runtime.forgetAccount(pluginId: "one", accountId: "a2");
    expect(events, ["a1", "a2", "stop a2"]);
  });

  test("authenticate forwards safe events and aborts on shutdown", () async {
    final authenticationGate = Completer<void>();
    final authenticationStores = <HostJsonStore>[];
    Stream<PluginAuthenticationDeviceCodeEvent> authenticationEvents({required StartAbortSignal aborted}) async* {
      yield PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      );
      await authenticationGate.future;
      if (aborted.isAborted) throw const PluginStartAbortedException();
      yield const PluginAuthenticationCompleted(
        suggestedLabel: null,
      );
    }

    final descriptor = _AuthenticationDescriptor(
      authenticate: ({required aborted}) =>
          PluginAuthenticationOperation.deviceCode(events: authenticationEvents(aborted: aborted)),
      recordStore: ({required store}) => authenticationStores.add(store),
    );
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: descriptor,
    );
    addTearDown(runtime.dispose);
    final events = <PluginAuthenticationEvent>[];
    final operation = runtime.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
    );
    final done = operation.events.listen(events.add).asFuture<void>();
    await Future<void>.delayed(Duration.zero);

    expect(events.single, isA<PluginAuthenticationDeviceCodeChallenge>());
    expect(identical(authenticationStores.single, _testHostJsonStore), isTrue);
    final wrongKind = await runtime.submitAuthenticationRedirect(
      pluginId: "one",
      generation: operation.generation,
      redirectUri: Uri.parse("http://127.0.0.1/callback?code=code"),
    );
    expect(
      wrongKind,
      isA<PluginRuntimeAuthenticationContinuationConflict>().having(
        (result) => result.reason,
        "reason",
        PluginRuntimeAuthenticationContinuationConflictReason.wrongKind,
      ),
    );

    runtime.beginShutdown();
    final shutdownSubmission = await runtime.submitAuthenticationRedirect(
      pluginId: "one",
      generation: operation.generation,
      redirectUri: Uri.parse("http://127.0.0.1/callback?code=code"),
    );
    expect(
      shutdownSubmission,
      isA<PluginRuntimeAuthenticationContinuationConflict>().having(
        (result) => result.reason,
        "reason",
        PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration,
      ),
    );
    authenticationGate.complete();
    await expectLater(done, throwsA(isA<PluginStartAbortedException>()));
  });

  test("browser redirects are one-shot and fenced to the active generation", () async {
    final streams = [
      StreamController<PluginAuthenticationBrowserEvent>(),
      StreamController<PluginAuthenticationBrowserEvent>(),
      StreamController<PluginAuthenticationBrowserEvent>(),
    ];
    var streamIndex = 0;
    var settleOnSubmit = false;
    final submitted = <Uri>[];
    Completer<void>? redirectGate;
    final descriptor = _AuthenticationDescriptor(
      authenticate: ({required aborted}) => PluginAuthenticationOperation.browser(
        events: streams[streamIndex++].stream,
        submitRedirect: ({required redirectUri}) async {
          submitted.add(redirectUri);
          if (settleOnSubmit) await streams[streamIndex - 1].close();
          await redirectGate?.future;
        },
      ),
      recordStore: ({required store}) {},
    );
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: descriptor,
    );
    addTearDown(runtime.dispose);

    final first = runtime.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
    );
    expect(
      () => runtime.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
      ),
      throwsStateError,
    );
    final firstDone = first.events.drain<void>();
    streams.first.add(
      PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://accounts.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1/callback"),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    final firstRedirect = Uri.parse("http://127.0.0.1/callback?code=first");
    expect(
      await runtime.submitAuthenticationRedirect(
        pluginId: "one",
        generation: first.generation,
        redirectUri: firstRedirect,
      ),
      isA<PluginRuntimeAuthenticationContinuationApplied>(),
    );
    final duplicate = await runtime.submitAuthenticationRedirect(
      pluginId: "one",
      generation: first.generation,
      redirectUri: firstRedirect,
    );
    expect(
      duplicate,
      isA<PluginRuntimeAuthenticationContinuationConflict>().having(
        (result) => result.reason,
        "reason",
        PluginRuntimeAuthenticationContinuationConflictReason.alreadySubmitted,
      ),
    );
    await streams.first.close();
    await firstDone;

    final second = runtime.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
    );
    final secondDone = second.events.drain<void>();
    final secondRedirect = Uri.parse("http://127.0.0.1/callback?code=second");
    final stale = await runtime.submitAuthenticationRedirect(
      pluginId: "one",
      generation: first.generation,
      redirectUri: firstRedirect,
    );
    expect(
      stale,
      isA<PluginRuntimeAuthenticationContinuationConflict>().having(
        (result) => result.reason,
        "reason",
        PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration,
      ),
    );
    redirectGate = Completer<void>();
    final cancelledSubmission = runtime.submitAuthenticationRedirect(
      pluginId: "one",
      generation: second.generation,
      redirectUri: secondRedirect,
    );
    expect(submitted, [firstRedirect, secondRedirect]);

    second.abort();
    redirectGate.complete();
    expect(
      await cancelledSubmission,
      isA<PluginRuntimeAuthenticationContinuationConflict>().having(
        (result) => result.reason,
        "reason",
        PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration,
      ),
    );
    final afterCancel = await runtime.submitAuthenticationRedirect(
      pluginId: "one",
      generation: second.generation,
      redirectUri: secondRedirect,
    );
    expect(
      afterCancel,
      isA<PluginRuntimeAuthenticationContinuationConflict>().having(
        (result) => result.reason,
        "reason",
        PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration,
      ),
    );
    await streams[1].close();
    await secondDone;

    settleOnSubmit = true;
    final third = runtime.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
    );
    final thirdDone = third.events.drain<void>();
    expect(
      await runtime.submitAuthenticationRedirect(
        pluginId: "one",
        generation: third.generation,
        redirectUri: Uri.parse("http://127.0.0.1/callback?code=third"),
      ),
      isA<PluginRuntimeAuthenticationContinuationApplied>(),
    );
    await thirdDone;
  });

  test("a login that takes a return or a code gets either, once", () async {
    final redirectUri = Uri.parse("http://127.0.0.1/callback?code=code");
    for (final sendsCode in [false, true]) {
      final submitted = <Object>[];
      final events = StreamController<PluginAuthenticationBrowserOrPastedCodeEvent>();
      final runtime = _runtime(
        factory: _FakeGenerationFactory(startGate: Future<void>.value()),
        descriptor: _AuthenticationDescriptor(
          authenticate: ({required aborted}) => PluginAuthenticationOperation.browserOrPastedCode(
            events: events.stream,
            submitRedirect: ({required redirectUri}) async => submitted.add(redirectUri),
            submitCode: ({required code}) async => submitted.add(code),
          ),
          recordStore: ({required store}) {},
        ),
      );
      addTearDown(runtime.dispose);
      final operation = runtime.authenticate(
        acceptsBrowserReturn: true,
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
      );
      final done = operation.events.drain<void>();
      Future<PluginRuntimeAuthenticationContinuationResult> submit({required bool code}) => code
          ? runtime.submitAuthenticationCode(pluginId: "one", generation: operation.generation, code: "opaque#state")
          : runtime.submitAuthenticationRedirect(
              pluginId: "one",
              generation: operation.generation,
              redirectUri: redirectUri,
            );

      expect(await submit(code: sendsCode), isA<PluginRuntimeAuthenticationContinuationApplied>());
      expect(
        await submit(code: !sendsCode),
        isA<PluginRuntimeAuthenticationContinuationConflict>().having(
          (result) => result.reason,
          "reason",
          PluginRuntimeAuthenticationContinuationConflictReason.alreadySubmitted,
        ),
      );
      expect(submitted, [sendsCode ? "opaque#state" : redirectUri]);
      await events.close();
      await done;
    }
  });

  test("pasted codes use the one-shot continuation gate", () async {
    final events = StreamController<PluginAuthenticationPastedCodeEvent>();
    final submitted = <String>[];
    final submitGate = Completer<void>();
    final descriptor = _AuthenticationDescriptor(
      authenticate: ({required aborted}) => PluginAuthenticationOperation.pastedCode(
        events: events.stream,
        submitCode: ({required code}) async {
          submitted.add(code);
          await submitGate.future;
        },
      ),
      recordStore: ({required store}) {},
    );
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: descriptor,
    );
    addTearDown(runtime.dispose);
    final operation = runtime.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
    );
    final done = operation.events.drain<void>();
    Future<PluginRuntimeAuthenticationContinuationResult> submitCode() =>
        runtime.submitAuthenticationCode(pluginId: "one", generation: operation.generation, code: "opaque#state");
    Matcher conflict(PluginRuntimeAuthenticationContinuationConflictReason reason) =>
        isA<PluginRuntimeAuthenticationContinuationConflict>().having((result) => result.reason, "reason", reason);

    expect(
      await runtime.submitAuthenticationRedirect(
        pluginId: "one",
        generation: operation.generation,
        redirectUri: Uri.parse("http://127.0.0.1/callback?code=code"),
      ),
      conflict(PluginRuntimeAuthenticationContinuationConflictReason.wrongKind),
    );
    final applied = submitCode();
    expect(await submitCode(), conflict(PluginRuntimeAuthenticationContinuationConflictReason.alreadySubmitted));
    submitGate.complete();
    expect(await applied, isA<PluginRuntimeAuthenticationContinuationApplied>());
    expect(submitted, ["opaque#state"]);

    await events.close();
    await done;
    expect(await submitCode(), conflict(PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration));
  });

  test("a sign-in on a computer that never ran the harness starts with its state folder in place", () async {
    final root = Directory.systemTemp.createTempSync("plugin-runtime-sign-in-");
    addTearDown(() => root.deleteSync(recursive: true));
    final stateDirectory = Directory("${root.path}/plugins/one");
    final existedAtStart = <bool>[];
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      stateDirectory: stateDirectory.path,
      descriptor: _AuthenticationDescriptor(
        authenticate: ({required aborted}) {
          existedAtStart.add(stateDirectory.existsSync());
          return const PluginAuthenticationOperation.deviceCode(events: Stream.empty());
        },
        recordStore: ({required store}) {},
      ),
    );
    addTearDown(runtime.dispose);

    final operation = runtime.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
    );
    await operation.events.drain<void>();

    expect(existedAtStart, [true]);
  });

  test("authenticate rejects descriptors without the optional capability", () {
    final runtime = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));
    addTearDown(runtime.dispose);

    expect(
      () => runtime.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
      ),
      throwsA(isA<StateError>()),
    );
  });

  group("an operation that needs a harness whose first setup check runs", () {
    late Completer<PluginSetupStatus> gate;
    late PluginRuntime runtime;

    Future<String> use() => runtime.use(pluginId: "one", operation: _TestOperation.use, body: (_) async => "used");

    setUp(() async {
      gate = Completer();
      runtime = _runtime(
        factory: _FakeGenerationFactory(startGate: Future<void>.value()),
        descriptor: _FakeDescriptor(inspect: () => gate.future),
      );
      addTearDown(runtime.dispose);
      await runtime.inspectSetup(pluginIds: const {}, markUnselectedNotInspected: true);
      runtime.applyAccess(
        entries: const [
          PluginRuntimeAccess(pluginId: "one", gate: PluginRuntimeAccessGate.enabled, startAllowed: false),
        ],
      );
    });

    test("waits for it and then runs", () async {
      final check = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      final used = use();
      await pumpEventQueue();
      gate.complete(const PluginSetupReady());

      expect(await used, "used");
      await check;
    });

    test("fails once the check does", () async {
      final check = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      final refused = expectLater(use(), throwsA(isA<PluginUnavailableAfterCheckException>()));
      gate.complete(const PluginSetupRuntimeMissing(actionHint: "Install it."));

      await refused;
      await check;
    });

    test("fails when the bridge stops meanwhile", () async {
      final check = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      final refused = expectLater(
        use(),
        throwsA(
          isA<PluginUnavailableAfterCheckException>().having((e) => e.message, "message", "bridge is shutting down"),
        ),
      );
      runtime.beginShutdown();
      gate.complete(const PluginSetupReady());

      await refused;
      await check;
    });

    test("fails when the harness is turned off meanwhile", () async {
      final check = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      final refused = expectLater(use(), throwsA(isA<PluginUnavailableAfterCheckException>()));
      await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.safe);
      gate.complete(const PluginSetupReady());

      await refused;
      await check;
      runtime.rollbackDisable(pluginId: "one");
    });

    test("fails at once when no check runs", () async {
      await expectLater(
        use(),
        throwsA(allOf(isA<PluginOperationException>(), isNot(isA<PluginUnavailableAfterCheckException>()))),
      );
    });
  });

  test("a setup check that takes too long counts as failed after 25 seconds", () {
    fakeAsync((async) {
      final runtime = _runtime(
        factory: _FakeGenerationFactory(startGate: Future<void>.value()),
        descriptor: _FakeDescriptor(inspect: () => Completer<PluginSetupStatus>().future),
      );
      Map<String, PluginSetupStatus>? result;
      unawaited(
        runtime
            .inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false)
            .then<void>((setup) => result = setup),
      );
      async.elapse(const Duration(seconds: 24));
      expect(result, isNull);

      async.elapse(const Duration(seconds: 2));
      expect(result?["one"], isA<PluginSetupUnknown>());
      unawaited(runtime.dispose());
      async.flushMicrotasks();
    });
  });

  test("disable invalidates an in-flight setup inspection", () async {
    final inspectionGate = Completer<PluginSetupStatus>();
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(inspect: () => inspectionGate.future),
    );
    addTearDown(runtime.dispose);
    final inspection = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);

    await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.safe);
    inspectionGate.complete(const PluginSetupReady());
    await inspection;

    expect(runtime.snapshot.single.setup, isA<PluginSetupUnknown>());
    runtime.rollbackDisable(pluginId: "one");
  });

  test("authentication loss invalidates an in-flight setup inspection", () async {
    final inspectionGate = Completer<PluginSetupStatus>();
    var inspections = 0;
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(
        inspect: () => ++inspections == 1
            ? inspectionGate.future
            : Future.value(const PluginSetupAuthenticationRequired(actionHint: null)),
      ),
    );
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final inspection = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);

    await expectLater(
      runtime.use<void>(
        pluginId: "one",
        operation: _TestOperation.use,
        body: (_) => throw const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Authenticate locally.",
          recovery: PluginAuthenticationRecovery.login,
        ),
      ),
      throwsA(isA<PluginAuthenticationRequiredException>()),
    );
    inspectionGate.complete(const PluginSetupReady());
    await inspection;
    expect(runtime.snapshot.single.signInCheckDue, isTrue);
    await runtime.recheckSignIn(pluginId: "one");

    expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
  });

  test("a generation change invalidates an in-flight setup inspection", () async {
    final inspectionGate = Completer<PluginSetupStatus>();
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(inspect: () => inspectionGate.future),
    );
    addTearDown(runtime.dispose);
    final inspection = runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);

    await runtime.start(pluginId: "one");
    inspectionGate.complete(const PluginSetupRuntimeMissing(actionHint: "stale"));
    await inspection;

    expect(runtime.snapshot.single.setup, isA<PluginSetupUnknown>());
  });

  test("access refresh cannot restore start permission after authentication loss", () async {
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _signedOut,
    );
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    await expectLater(
      runtime.use<void>(
        pluginId: "one",
        operation: _TestOperation.use,
        body: (_) => throw const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Authenticate locally.",
          recovery: PluginAuthenticationRecovery.login,
        ),
      ),
      throwsA(isA<PluginAuthenticationRequiredException>()),
    );
    await runtime.recheckSignIn(pluginId: "one");
    runtime.applyAccess(
      entries: const [
        PluginRuntimeAccess(
          pluginId: "one",
          gate: PluginRuntimeAccessGate.enabled,
          startAllowed: true,
        ),
      ],
    );

    expect(runtime.snapshot.single.startAllowed, isFalse);
  });

  test("externally configured authentication loss blocks start without asking for a login", () async {
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(inspect: () async => const PluginSetupReady()),
    );
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    const enabled = [
      PluginRuntimeAccess(pluginId: "one", gate: PluginRuntimeAccessGate.enabled, startAllowed: true),
    ];

    await expectLater(
      runtime.use<void>(
        pluginId: "one",
        operation: _TestOperation.use,
        body: (_) => throw const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Check the gateway, then refresh setup.",
          recovery: PluginAuthenticationRecovery.externalConfiguration,
        ),
      ),
      throwsA(isA<PluginAuthenticationRequiredException>()),
    );
    runtime.applyAccess(entries: enabled);

    expect(
      runtime.snapshot.single.setup,
      const PluginSetupUnavailable(actionHint: "Check the gateway, then refresh setup."),
    );
    expect(runtime.snapshot.single.startAllowed, isFalse);
    expect(runtime.snapshot.single.setupSource, PluginSetupSource.authenticationFailure);

    await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
    runtime.applyAccess(entries: enabled);

    expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
    expect(runtime.snapshot.single.setupSource, PluginSetupSource.inspection);
    expect(runtime.snapshot.single.startAllowed, isTrue);
  });

  test("a setup check that still finds the login refused keeps the authentication failure source", () async {
    var loggedIn = false;
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(
        inspect: () async =>
            loggedIn ? const PluginSetupReady() : const PluginSetupAuthenticationRequired(actionHint: "Log in again."),
      ),
    );
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    await expectLater(
      runtime.use<void>(
        pluginId: "one",
        operation: _TestOperation.use,
        body: (_) => throw const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Authenticate locally.",
          recovery: PluginAuthenticationRecovery.login,
        ),
      ),
      throwsA(isA<PluginAuthenticationRequiredException>()),
    );

    await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);

    expect(runtime.snapshot.single.setup, const PluginSetupAuthenticationRequired(actionHint: "Log in again."));
    expect(runtime.snapshot.single.setupSource, PluginSetupSource.authenticationFailure);

    loggedIn = true;
    await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);

    expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
    expect(runtime.snapshot.single.setupSource, PluginSetupSource.inspection);
  });

  test("setup recorded by inspection, even an unavailable one, keeps the inspection source", () async {
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
      descriptor: _FakeDescriptor(
        inspect: () async => const PluginSetupUnavailable(actionHint: "Install a supported version."),
      ),
    );
    addTearDown(runtime.dispose);

    await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);

    expect(runtime.snapshot.single.setup, isA<PluginSetupUnavailable>());
    expect(runtime.snapshot.single.setupSource, PluginSetupSource.inspection);
  });

  test("unknown plugin acquisitions preserve the typed unavailable contract", () async {
    final runtime = _runtime(
      factory: _FakeGenerationFactory(startGate: Future<void>.value()),
    );
    addTearDown(runtime.dispose);

    Matcher unavailableFor(String operation) => isA<PluginOperationException>()
        .having((error) => error.operation, "operation", operation)
        .having((error) => error.statusCode, "statusCode", 503)
        .having((error) => error.message, "message", contains("unknown"));

    await expectLater(
      runtime.use(pluginId: "removed-plugin", operation: _TestOperation.read, body: (_) async {}),
      throwsA(unavailableFor("read")),
    );
    await expectLater(
      runtime.useWithGeneration(
        pluginId: "removed-plugin",
        operation: _TestOperation.capture,
        residency: PluginGenerationResidency.normal,
        body: (_) async {},
      ),
      throwsA(unavailableFor("capture")),
    );
    await expectLater(
      runtime.useStreamIfActive<int>(
        pluginId: "removed-plugin",
        operation: _TestOperation.watch,
        body: (_, _) => const Stream<int>.empty(),
      ),
      emitsError(unavailableFor("watch")),
    );
    await expectLater(
      runtime.useIfActive<void>(
        pluginId: "removed-plugin",
        operation: _TestOperation.activeRead,
        body: (_, _) async {},
      ),
      throwsA(unavailableFor("activeRead")),
    );
    expect(
      () => runtime.requireCurrentGeneration(
        pluginId: "removed-plugin",
        generation: 1,
        operation: _TestOperation.directFence,
      ),
      throwsA(
        isA<PluginOperationException>()
            .having((error) => error.operation, "operation", "directFence")
            .having((error) => error.statusCode, "statusCode", 503),
      ),
    );
  });

  test("useWithGeneration activates, returns the acquired generation, and releases its lease", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    expect(
      await runtime.stop(pluginId: "one", intent: PluginStopIntent.safe),
      isA<PluginRuntimeCommandApplied>(),
    );
    BridgePluginApi? bodyApi;

    final result = await runtime.useWithGeneration(
      pluginId: "one",
      operation: _TestOperation.capture,
      residency: PluginGenerationResidency.normal,
      body: (api) async {
        bodyApi = api;
        expect(runtime.snapshot.single.leaseCount, 1);
        return "captured";
      },
    );

    expect(factory.startCount, 2);
    expect(bodyApi, same(factory.api));
    expect(result, (value: "captured", generation: 2));
    expect(runtime.snapshot.single.leaseCount, 0);
  });

  test("useWithGeneration handles authentication loss and releases its lease", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory, descriptor: _signedOut);
    addTearDown(runtime.dispose);

    await expectLater(
      runtime.useWithGeneration<void>(
        pluginId: "one",
        operation: _TestOperation.capture,
        residency: PluginGenerationResidency.normal,
        body: (_) => throw const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Authenticate locally.",
          recovery: PluginAuthenticationRecovery.login,
        ),
      ),
      throwsA(isA<PluginAuthenticationRequiredException>()),
    );
    await runtime.recheckSignIn(pluginId: "one");
    await _waitUntil(
      () => runtime.snapshot.single.state is PluginRuntimeBlocked && factory.plugins.single.shutdownCount == 1,
    );

    expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
    expect(runtime.snapshot.single.leaseCount, 0);
  });

  test("useWithGeneration checks the acquired generation before returning and releases its lease", () async {
    final operationGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final operation = runtime.useWithGeneration(
      pluginId: "one",
      operation: _TestOperation.capture,
      residency: PluginGenerationResidency.normal,
      body: (_) async {
        await operationGate.future;
        return "stale";
      },
    );
    final operationExpectation = expectLater(
      operation,
      throwsA(
        isA<PluginOperationException>().having((error) => error.operation, "operation", "capture"),
      ),
    );
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 1);

    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.force);
    await _waitUntil(() => runtime.snapshot.single.transition == PluginRuntimeTransition.stopping);
    operationGate.complete();

    await operationExpectation;
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    expect(runtime.snapshot.single.leaseCount, 0);
  });

  test("concurrent acquisitions join one start and hold independent leases", () async {
    final startGate = Completer<void>();
    final operationGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: startGate.future);
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    final first = runtime.use(
      pluginId: "one",
      operation: _TestOperation.first,
      body: (_) => operationGate.future,
    );
    final second = runtime.use(
      pluginId: "one",
      operation: _TestOperation.second,
      body: (_) => operationGate.future,
    );
    await Future<void>.delayed(Duration.zero);

    expect(factory.startCount, 1);
    startGate.complete();
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 2);
    expect(runtime.activePluginIds, {"one"});

    operationGate.complete();
    await Future.wait([first, second]);
    expect(runtime.snapshot.single.leaseCount, 0);
  });

  test("active-only streams do not start dormant plugins", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    var called = false;
    expect(
      await runtime
          .useStreamIfActive<int>(
            pluginId: "one",
            operation: _TestOperation.stream,
            body: (_, _) {
              called = true;
              return const Stream.empty();
            },
          )
          .toList(),
      isEmpty,
    );
    expect(called, isFalse);
    expect(factory.plugins, isEmpty);
  });

  test("active-only streams retain their generation lease until completion", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final source = StreamController<int>();
    final values = runtime
        .useStreamIfActive<int>(pluginId: "one", operation: _TestOperation.stream, body: (_, _) => source.stream)
        .toList();
    await _waitUntil(() => source.hasListener);
    expect(runtime.snapshot.single.leaseCount, 1);
    source.add(7);
    await source.close();
    expect(await values, [7]);
    expect(runtime.snapshot.single.leaseCount, 0);
  });

  test("stream acquisition retains its lease until cancellation", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final source = StreamController<int>();

    final subscription = runtime
        .useStreamIfActive(
          pluginId: "one",
          operation: _TestOperation.stream,
          body: (_, _) => source.stream,
        )
        .listen((_) {});
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 1 && source.hasListener);

    await subscription.cancel();
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 0);
    await source.close();
  });

  test("stream acquisition releases its lease and cancels its source after an error", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final source = StreamController<int>();
    final cancelled = Completer<void>();
    source.onCancel = cancelled.complete;

    final error = StateError("source failed");
    final completion = expectLater(
      runtime.useStreamIfActive(
        pluginId: "one",
        operation: _TestOperation.stream,
        body: (_, _) => source.stream,
      ),
      emitsError(same(error)),
    );
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 1 && source.hasListener);

    source.addError(error);

    await completion;
    await cancelled.future;
    expect(runtime.snapshot.single.leaseCount, 0);
    await source.close();
  });

  test("stream cancellation releases its lease when source cancellation fails", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final cancellationError = StateError("cancel failed");
    final source = StreamController<int>(
      onCancel: () => Future<void>.error(cancellationError),
    );
    final subscription = runtime
        .useStreamIfActive(
          pluginId: "one",
          operation: _TestOperation.stream,
          body: (_, _) => source.stream,
        )
        .listen((_) {});
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 1 && source.hasListener);

    await expectLater(subscription.cancel(), throwsA(same(cancellationError)));

    expect(runtime.snapshot.single.leaseCount, 0);
    await source.close();
  });

  test("stream cancellation before acquisition releases the eventual lease", () async {
    final startGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: startGate.future);
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(
        catalogSnapshot: () async => const PluginCatalogSnapshotUnavailable(),
      ),
    );
    addTearDown(runtime.dispose);
    var bodyCalled = false;
    final subscription = runtime
        .useCatalogImportStream<int>(
          pluginId: "one",
          operation: _TestOperation.read,
          cancellation: const _NeverCancelled(),
          body: (_) {
            bodyCalled = true;
            return const Stream<int>.empty();
          },
        )
        .listen((_) {});
    await _waitUntil(() => factory.startCount == 1);

    await subscription.cancel();
    startGate.complete();
    await _waitUntil(
      () => runtime.snapshot.single.state is PluginRuntimeActive && runtime.snapshot.single.leaseCount == 0,
    );

    expect(bodyCalled, isFalse);
  });

  test("generation teardown cancels active operation streams and releases their leases", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final source = StreamController<int>();
    final sourceCancelled = Completer<void>();
    source.onCancel = sourceCancelled.complete;
    final completion = expectLater(
      runtime.useStreamIfActive(
        pluginId: "one",
        operation: _TestOperation.stream,
        body: (_, _) => source.stream,
      ),
      emitsDone,
    );
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 1 && source.hasListener);

    expect(
      await runtime.stop(pluginId: "one", intent: PluginStopIntent.force),
      isA<PluginRuntimeCommandApplied>(),
    );

    await sourceCancelled.future;
    await completion;
    expect(runtime.snapshot.single.leaseCount, 0);
    await source.close();
  });

  test("generation teardown does not wait for a paused operation stream consumer", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final source = StreamController<int>();
    final sourceCancelled = Completer<void>();
    source.onCancel = sourceCancelled.complete;
    final subscription = runtime
        .useStreamIfActive(
          pluginId: "one",
          operation: _TestOperation.stream,
          body: (_, _) => source.stream,
        )
        .listen((_) {});
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 1 && source.hasListener);
    subscription.pause();

    final result = await runtime
        .stop(pluginId: "one", intent: PluginStopIntent.force)
        .timeout(const Duration(seconds: 1));

    expect(result, isA<PluginRuntimeCommandApplied>());
    await sourceCancelled.future;
    expect(runtime.snapshot.single.leaseCount, 0);
    subscription.resume();
    await subscription.cancel();
    await source.close();
  });

  test("revoking start permission removes an active generation from routing", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    runtime.applyAccess(
      entries: const [
        PluginRuntimeAccess(pluginId: "one", gate: PluginRuntimeAccessGate.enabled, startAllowed: false),
      ],
    );

    expect(runtime.activePluginIds, isEmpty);
    expect(runtime.isCurrentGeneration(pluginId: "one", generation: 1), isFalse);
    expect(
      await runtime.useIfActive(
        pluginId: "one",
        operation: _TestOperation.activeRead,
        body: (_, _) async => "unexpected",
      ),
      isNull,
    );
  });

  test("a safe stop blocks acquisitions once its transition begins", () async {
    final shutdownGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(api: _FakeApi(), shutdownGate: shutdownGate.future),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.safe);
    await _waitUntil(() => runtime.snapshot.single.transition == PluginRuntimeTransition.stopping);

    await expectLater(
      runtime.use(pluginId: "one", operation: _TestOperation.duringStop, body: (_) async {}),
      throwsA(isA<PluginOperationException>()),
    );

    shutdownGate.complete();
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
  });

  test("a safe stop refuses busy backend work", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    factory.plugins.single.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);

    final result = await runtime.stop(pluginId: "one", intent: PluginStopIntent.safe);

    expect(result, isA<PluginRuntimeCommandConflict>());
    expect((result as PluginRuntimeCommandConflict).reasons, contains(PluginRuntimeConflictReason.busy));
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());
  });

  test("shutdown interrupt asks every started plugin to quiesce active work within the budget", () async {
    final api = _FakeApi();
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    Duration? seenBudget;
    plugin.interruptActiveWorkHandler = (budget) async {
      seenBudget = budget;
      return const {};
    };

    await runtime.interruptActiveWorkForShutdown();

    expect(plugin.interruptActiveWorkCount, 1);
    expect(seenBudget, const Duration(seconds: 1));
  });

  test("the shutdown's interrupts settle once every plugin ended its work", () async {
    final api = _FakeApi();
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    // None were sent yet, so there is nothing to wait for.
    await runtime.shutdownInterruptsSettled;
    final quiesced = Completer<Set<String>>();
    plugin.interruptActiveWorkHandler = (_) => quiesced.future;
    var settled = false;

    final interrupts = runtime.interruptActiveWorkForShutdown();
    unawaited(runtime.shutdownInterruptsSettled.then((_) => settled = true));
    await pumpEventQueue();
    expect(settled, isFalse);

    quiesced.complete(const {});
    await interrupts;
    await pumpEventQueue();
    expect(settled, isTrue);
  });

  test("shutdown interrupt isolates a failing plugin and never throws", () async {
    final api = _FakeApi();
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    plugin.interruptActiveWorkHandler = (_) => Future.error(StateError("cannot quiesce"));

    await runtime.interruptActiveWorkForShutdown();

    expect(plugin.interruptActiveWorkCount, 1);
  });

  test("shutdown interrupt bounds a hung plugin", () async {
    final api = _FakeApi();
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(
      factory: factory,
      shutdownBudget: const Duration(milliseconds: 20),
    );
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    plugin.interruptActiveWorkHandler = (_) => Completer<Set<String>>().future;

    await runtime.interruptActiveWorkForShutdown();

    expect(plugin.interruptActiveWorkCount, 1);
  });

  test("a shutdown interrupt that times out still logs each active session's stop source", () async {
    final api = _FakeApi(
      activeSessionsSummary: const [
        PluginProjectActivitySummary(
          id: "project",
          activeSessions: [PluginActiveSession(id: "busy", mainAgentRunning: true)],
        ),
      ],
    );
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(
      factory: factory,
      shutdownBudget: const Duration(milliseconds: 20),
    );
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    final output = captureLogOutput();
    plugin.interruptActiveWorkHandler = (_) => Completer<Set<String>>().future;

    await runtime.interruptActiveWorkForShutdown();

    expect(output.text, contains("Stopping session busy (source: bridgeShutdown)"));
  });

  test("a forced stop whose interrupt fails still logs each active session's stop source", () async {
    final api = _FakeApi(
      activeSessionsSummary: const [
        PluginProjectActivitySummary(
          id: "project",
          activeSessions: [PluginActiveSession(id: "busy", mainAgentRunning: true)],
        ),
      ],
    );
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    plugin.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    final output = captureLogOutput();
    plugin.interruptActiveWorkHandler = (_) => Future.error(TimeoutException("cancel sent, no quiescence"));

    await runtime.stop(pluginId: "one", intent: PluginStopIntent.force);

    expect(output.text, contains("Stopping session busy (source: forcedPluginStop)"));
  });

  test("of the rows removed during a stop, only a notice left unread counts, and only until the next start", () async {
    final api = _FakeApi(
      activeSessionsSummary: const [
        PluginProjectActivitySummary(
          id: "project",
          activeSessions: [PluginActiveSession(id: "busy", mainAgentRunning: true)],
        ),
      ],
    );
    final plugins = <_FakePlugin>[];
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) {
        final plugin = _FakePlugin(api: api);
        plugins.add(plugin);
        return plugin;
      },
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    bool isCurrent(SourcedPluginRuntimeEvent event) => runtime.isCurrentEvent(
      pluginId: event.pluginId,
      generation: event.generation,
      allowDuringStop: event.allowDuringStop,
    );
    const notice = BridgeSseMessageRemoved(sessionID: "busy", messageID: "notice", isUnreadNotice: true);
    // As Pi swaps the row of a compaction it cut off for another one.
    const swapped = BridgeSseMessageRemoved(sessionID: "busy", messageID: "compaction", isUnreadNotice: false);
    final arrived = <SourcedPluginRuntimeEvent>[];
    final counted = <BridgeSseEvent>[];
    final subscription = runtime.backendEvents.listen((event) {
      if (event.event is! BridgeSseMessageRemoved) return;
      arrived.add(event);
      if (isCurrent(event)) counted.add(event.event);
    });
    addTearDown(subscription.cancel);
    plugins.single.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    plugins.single.interruptActiveWorkHandler = (_) async {
      api.eventsController
        ..add(notice)
        ..add(swapped);
      return const {"busy"};
    };

    await runtime.stop(pluginId: "one", intent: PluginStopIntent.force);
    expect(arrived.map((event) => event.event), [notice, swapped]);
    expect(counted, [notice]);

    await runtime.start(pluginId: "one");
    expect(arrived.map(isCurrent), everyElement(isFalse));
  });

  // The activity summary misses an ACP session held only by an untracked
  // permission and a Codex root whose turn/start is still pending; the plugin
  // still interrupts both and returns their IDs.
  group("sessions the activity summary misses", () {
    const summarized = PluginActiveSession(id: "busy", mainAgentRunning: true);
    const interrupted = {"busy", "acp-untracked-permission", "codex-pending-turn-start"};

    Future<(PluginRuntime, _FakePlugin)> started() async {
      final api = _FakeApi(
        activeSessionsSummary: const [
          PluginProjectActivitySummary(id: "project", activeSessions: [summarized]),
        ],
      );
      late _FakePlugin plugin;
      final factory = _FakeGenerationFactory(
        startGate: Future<void>.value(),
        pluginFactory: (_) => plugin = _FakePlugin(api: api),
      );
      final runtime = _runtime(factory: factory);
      addTearDown(runtime.dispose);
      await runtime.start(pluginId: "one");
      plugin.interruptActiveWorkHandler = (_) async => interrupted;
      return (runtime, plugin);
    }

    void expectEachLoggedOnce({required String text, required SessionStopSource source}) {
      for (final sessionId in interrupted) {
        expect(
          "Stopping session $sessionId (source: ${source.name})".allMatches(text),
          hasLength(1),
          reason: sessionId,
        );
      }
    }

    test("a shutdown logs their stop source once each", () async {
      final (runtime, _) = await started();
      final output = captureLogOutput();

      await runtime.interruptActiveWorkForShutdown();

      expectEachLoggedOnce(text: output.text, source: SessionStopSource.bridgeShutdown);
    });

    test("a forced stop logs their stop source once each", () async {
      final (runtime, plugin) = await started();
      plugin.workStates.add(PluginWorkState.busy);
      await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
      final output = captureLogOutput();

      await runtime.stop(pluginId: "one", intent: PluginStopIntent.force);

      expectEachLoggedOnce(text: output.text, source: SessionStopSource.forcedPluginStop);
    });
  });

  test("a force stop interrupts active sessions before retiring the generation", () async {
    final api = _FakeApi(
      activeSessionsSummary: const [
        PluginProjectActivitySummary(
          id: "project",
          activeSessions: [
            PluginActiveSession(
              id: "snapshot",
              mainAgentRunning: true,
              childSessionIds: ["snapshot-child"],
            ),
          ],
        ),
      ],
    );
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    plugin.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    final events = <SourcedPluginRuntimeEvent>[];
    final eventSubscription = runtime.backendEvents.listen((event) {
      events.add(event);
      final consumed = event.terminalHandoffConsumed;
      if (consumed != null && !consumed.isCompleted) consumed.complete();
    });
    plugin.interruptActiveWorkHandler = (budget) async {
      plugin.workStates.add(PluginWorkState.idle);
      return {"busy", "retry"};
    };

    final result = await runtime.stop(pluginId: "one", intent: PluginStopIntent.force);

    expect(result, isA<PluginRuntimeCommandApplied>());
    expect(plugin.interruptActiveWorkCount, 1);
    expect(
      events,
      everyElement(
        isA<SourcedPluginRuntimeEvent>().having((event) => event.allowDuringStop, "allowDuringStop", isTrue),
      ),
    );
    final handoffEvents = events.map((event) => (event.event as BridgeSseTerminalHandoff).event).toList();
    expect(
      handoffEvents.whereType<BridgeSseSessionIdle>().map((event) => event.sessionID),
      unorderedEquals(["snapshot", "snapshot-child", "busy", "retry"]),
    );
    expect(handoffEvents.whereType<BridgeSseProjectUpdated>(), hasLength(1));
    expect(runtime.isCurrentGeneration(pluginId: "one", generation: 1), isFalse);
    expect(
      runtime.isCurrentEvent(
        pluginId: "one",
        generation: 1,
        allowDuringStop: true,
      ),
      isTrue,
    );
    expect(
      runtime.isCurrentEvent(
        pluginId: "one",
        generation: 1,
        allowDuringStop: false,
      ),
      isFalse,
    );

    await runtime.start(pluginId: "one");
    expect(
      runtime.isCurrentEvent(
        pluginId: "one",
        generation: 1,
        allowDuringStop: true,
      ),
      isFalse,
    );
    await eventSubscription.cancel();
  });

  test("a failed interruption does not synthesize idle handoff", () async {
    final api = _FakeApi(
      activeSessionsSummary: const [
        PluginProjectActivitySummary(
          id: "project",
          activeSessions: [PluginActiveSession(id: "busy", mainAgentRunning: true)],
        ),
      ],
    );
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    plugin.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    final events = <SourcedPluginRuntimeEvent>[];
    final eventSubscription = runtime.backendEvents.listen(events.add);
    plugin.interruptActiveWorkHandler = (_) => Future.error(StateError("cannot quiesce"));

    expect(
      await runtime.stop(pluginId: "one", intent: PluginStopIntent.force),
      isA<PluginRuntimeCommandApplied>(),
    );

    expect(plugin.interruptActiveWorkCount, 1);
    expect(events, isEmpty);
    await eventSubscription.cancel();
  });

  test("a force stop reconciles the pre-barrier snapshot when work naturally becomes idle", () async {
    final api = _FakeApi(
      activeSessionsSummary: const [
        PluginProjectActivitySummary(
          id: "project",
          activeSessions: [
            PluginActiveSession(
              id: "root",
              mainAgentRunning: true,
              childSessionIds: ["child"],
            ),
          ],
        ),
      ],
    );
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    plugin.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    final operationStarted = Completer<void>();
    final operationGate = Completer<void>();
    final operation = runtime.use<void>(
      pluginId: "one",
      operation: _TestOperation.use,
      body: (_) async {
        operationStarted.complete();
        await operationGate.future;
      },
    );
    final operationCompletion = expectLater(operation, throwsA(isA<PluginOperationException>()));
    await operationStarted.future;
    final events = <SourcedPluginRuntimeEvent>[];
    final eventSubscription = runtime.backendEvents.listen((event) {
      events.add(event);
      final consumed = event.terminalHandoffConsumed;
      if (consumed != null && !consumed.isCompleted) consumed.complete();
    });

    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.force);
    await _waitUntil(() => api.getActiveSessionsSummaryCount == 1);
    plugin.workStates.add(PluginWorkState.idle);
    operationGate.complete();
    await operationCompletion;

    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    expect(plugin.interruptActiveWorkCount, 0);
    final handoffEvents = events.map((event) => (event.event as BridgeSseTerminalHandoff).event).toList();
    expect(
      handoffEvents.whereType<BridgeSseSessionIdle>().map((event) => event.sessionID),
      unorderedEquals(["root", "child"]),
    );
    expect(handoffEvents.last, isA<BridgeSseProjectUpdated>());
    expect(events.last.terminalHandoffConsumed, isNotNull);

    await eventSubscription.cancel();
  });

  test("only pending-input resolutions emitted during interruption are authorized", () async {
    final api = _FakeApi();
    late _FakePlugin plugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => plugin = _FakePlugin(api: api),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    final events = <SourcedPluginRuntimeEvent>[];
    final sentinelArrived = Completer<SourcedPluginRuntimeEvent>();
    final eventSubscription = runtime.backendEvents.listen((event) {
      events.add(event);
      if (event.terminalHandoffConsumed != null && !sentinelArrived.isCompleted) {
        sentinelArrived.complete(event);
      }
    });
    api.eventsController.add(
      const BridgeSsePermissionReplied(
        requestID: "before",
        sessionID: "busy",
        displaySessionId: "busy",
        reply: "reject",
      ),
    );
    await _waitUntil(() => events.isNotEmpty);
    plugin.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    plugin.interruptActiveWorkHandler = (_) async {
      api.eventsController
        ..add(
          const BridgeSsePermissionAsked(
            requestID: "ask",
            sessionID: "busy",
            displaySessionId: "busy",
            tool: "shell",
            description: "must remain fenced",
            allowAlways: true,
          ),
        )
        ..add(
          const BridgeSsePermissionReplied(
            requestID: "permission",
            sessionID: "busy",
            displaySessionId: "busy",
            reply: "reject",
          ),
        )
        ..add(
          const BridgeSseQuestionReplied(
            requestID: "question-replied",
            sessionID: "busy",
            displaySessionId: "busy",
          ),
        )
        ..add(
          const BridgeSseTerminalHandoff(
            event: BridgeSsePermissionReplied(
              requestID: "spoofed",
              sessionID: "busy",
              displaySessionId: "busy",
              reply: "reject",
            ),
          ),
        );
      scheduleMicrotask(
        () => api.eventsController.add(
          const BridgeSseQuestionRejected(
            requestID: "question-rejected",
            sessionID: "busy",
            displaySessionId: "busy",
          ),
        ),
      );
      plugin.workStates.add(PluginWorkState.idle);
      return const <String>{};
    };

    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.force);
    final sentinel = await sentinelArrived.future.timeout(const Duration(seconds: 1));
    expect(
      (sentinel.event as BridgeSseTerminalHandoff).event,
      isA<BridgeSseProjectUpdated>(),
    );
    expect(
      events.indexOf(sentinel),
      greaterThan(events.lastIndexWhere((event) => event.event is BridgeSseQuestionRejected)),
    );
    api.eventsController.add(
      const BridgeSsePermissionReplied(
        requestID: "after",
        sessionID: "busy",
        displaySessionId: "busy",
        reply: "reject",
      ),
    );
    await _waitUntil(
      () => events.where((event) => event.event is BridgeSsePermissionReplied).length == 3,
    );
    (sentinel.terminalHandoffConsumed ?? fail("sentinel carries no terminal handoff")).complete();
    expect(await stopping, isA<PluginRuntimeCommandApplied>());

    expect(
      events.where((event) => event.event is BridgeSsePermissionReplied).map((event) => event.allowDuringStop),
      [false, true, false],
    );
    expect(
      events.singleWhere((event) => event.event is BridgeSsePermissionAsked).allowDuringStop,
      isFalse,
    );
    expect(
      events.singleWhere((event) => event.event is BridgeSseQuestionReplied).allowDuringStop,
      isTrue,
    );
    expect(
      events.singleWhere((event) => event.event is BridgeSseQuestionRejected).allowDuringStop,
      isTrue,
    );
    expect(
      events
          .singleWhere(
            (event) =>
                event.event is BridgeSseTerminalHandoff &&
                (event.event as BridgeSseTerminalHandoff).event is BridgeSsePermissionReplied,
          )
          .allowDuringStop,
      isFalse,
    );
    expect(sentinel.allowDuringStop, isTrue);

    await eventSubscription.cancel();
  });

  test("a force restart waits for terminal handoff consumption before starting its successor", () async {
    late _FakePlugin firstPlugin;
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (generation) {
        final plugin = _FakePlugin(api: _FakeApi());
        if (generation == 1) firstPlugin = plugin;
        return plugin;
      },
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    firstPlugin.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);
    firstPlugin.interruptActiveWorkHandler = (_) async {
      firstPlugin.workStates.add(PluginWorkState.idle);
      return {"busy"};
    };
    final terminalHandoff = Completer<SourcedPluginRuntimeEvent>();
    final subscription = runtime.backendEvents.listen((event) {
      if (event.terminalHandoffConsumed != null && !terminalHandoff.isCompleted) {
        terminalHandoff.complete(event);
      }
    });

    final restarting = runtime.restart(pluginId: "one", intent: PluginStopIntent.force);
    final handoff = await terminalHandoff.future.timeout(const Duration(seconds: 1));

    expect(factory.startCount, 1);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.restarting);
    (handoff.terminalHandoffConsumed ?? fail("event carries no terminal handoff")).complete();
    expect(await restarting, isA<PluginRuntimeCommandApplied>());
    expect(factory.startCount, 2);
    expect(runtime.snapshot.single.generation, 2);

    await subscription.cancel();
  });

  test("prepare disable fences starts until rollback restores access", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    final result = await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.safe);

    expect(result, isA<PluginRuntimeCommandCurrent>());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.stopping);
    await expectLater(
      runtime.use(pluginId: "one", operation: _TestOperation.duringStop, body: (_) async {}),
      throwsA(isA<PluginOperationException>()),
    );

    runtime.rollbackDisable(pluginId: "one");

    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
    expect(await runtime.start(pluginId: "one"), isA<PluginRuntimeCommandApplied>());
  });

  test("prepare disable restores access after a safe conflict", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    factory.plugins.single.workStates.add(PluginWorkState.busy);
    await _waitUntil(() => runtime.snapshot.single.workState == PluginWorkState.busy);

    final result = await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.safe);

    expect(result, isA<PluginRuntimeCommandConflict>());
    expect(result.snapshot.state, const PluginRuntimeActive());
    expect(result.snapshot.accessGate != PluginRuntimeAccessGate.disabled, isTrue);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
    expect(
      await runtime.use(pluginId: "one", operation: _TestOperation.read, body: (_) async => "available"),
      "available",
    );
  });

  test("commit disable makes the retained dormant slot ineligible", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    expect(
      await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.force),
      isA<PluginRuntimeCommandCurrent>(),
    );

    runtime.commitDisable(pluginId: "one");

    expect(runtime.snapshot.single.state, const PluginRuntimeDisabled());
    expect(runtime.snapshot.single.accessGate != PluginRuntimeAccessGate.disabled, isFalse);
    expect(runtime.snapshot.single.startAllowed, isFalse);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
    expect(await runtime.start(pluginId: "one"), isA<PluginRuntimeCommandConflict>());
  });

  test("invalid disable commit settles the slot fail-closed", () async {
    final runtime = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));

    expect(() => runtime.commitDisable(pluginId: "one"), throwsStateError);

    expect(runtime.snapshot.single.accessGate, PluginRuntimeAccessGate.disabled);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
    await runtime.dispose().timeout(const Duration(seconds: 1));
  });

  test("invalid disable rollback settles the slot enabled", () async {
    final runtime = _runtime(factory: _FakeGenerationFactory(startGate: Future<void>.value()));

    expect(() => runtime.rollbackDisable(pluginId: "one"), throwsStateError);

    expect(runtime.snapshot.single.accessGate, PluginRuntimeAccessGate.enabled);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
    await runtime.dispose().timeout(const Duration(seconds: 1));
  });

  test("access refresh cannot overwrite a prepared disable gate", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.safe);

    runtime.applyAccess(
      entries: const [
        PluginRuntimeAccess(
          pluginId: "one",
          gate: PluginRuntimeAccessGate.disabled,
          startAllowed: false,
        ),
      ],
    );

    expect(runtime.snapshot.single.accessGate, PluginRuntimeAccessGate.draining);
    expect(runtime.snapshot.single.startAllowed, isTrue);
    runtime.commitDisable(pluginId: "one");
    expect(runtime.snapshot.single.accessGate, PluginRuntimeAccessGate.disabled);
  });

  test("runtime disposal waits for a prepared disable decision", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.safe);
    var disposeCompleted = false;

    final disposing = runtime.dispose().whenComplete(() => disposeCompleted = true);
    await Future<void>.delayed(Duration.zero);

    expect(disposeCompleted, isFalse);

    runtime.rollbackDisable(pluginId: "one");
    await disposing;
  });

  test("authentication failure fences and blocks its generation", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory, descriptor: _signedOut);
    addTearDown(runtime.dispose);

    await expectLater(
      runtime.use<void>(
        pluginId: "one",
        operation: _TestOperation.use,
        body: (_) => throw const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Authenticate locally.",
          recovery: PluginAuthenticationRecovery.login,
        ),
      ),
      throwsA(isA<PluginAuthenticationRequiredException>()),
    );
    await runtime.recheckSignIn(pluginId: "one");
    await _waitUntil(
      () => runtime.snapshot.single.state is PluginRuntimeBlocked && factory.plugins.single.shutdownCount == 1,
    );

    expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
    expect(runtime.activePluginIds, isEmpty);
    expect(factory.plugins.single.shutdownCount, 1);
  });

  test("authentication loss cancels operation streams before waiting for leases", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory, descriptor: _signedOut);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final failingSource = StreamController<int>();
    final silentSource = StreamController<int>();
    final failingSourceCancelled = Completer<void>();
    final silentSourceCancelled = Completer<void>();
    final failingDone = Completer<void>();
    final silentDone = Completer<void>();
    final errors = <Object>[];
    failingSource.onCancel = failingSourceCancelled.complete;
    silentSource.onCancel = silentSourceCancelled.complete;
    runtime
        .useStreamIfActive(
          pluginId: "one",
          operation: _TestOperation.stream,
          body: (_, _) => failingSource.stream,
        )
        .listen(
          (_) {},
          onError: errors.add,
          onDone: failingDone.complete,
        );
    runtime
        .useStreamIfActive(
          pluginId: "one",
          operation: _TestOperation.stream,
          body: (_, _) => silentSource.stream,
        )
        .listen((_) {}, onDone: silentDone.complete);
    await _waitUntil(
      () => runtime.snapshot.single.leaseCount == 2 && failingSource.hasListener && silentSource.hasListener,
    );

    failingSource.addError(
      const PluginAuthenticationRequiredException(
        operation: "stream",
        actionHint: "Authenticate locally.",
        recovery: PluginAuthenticationRecovery.login,
      ),
    );

    await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
    await runtime.recheckSignIn(pluginId: "one");

    await Future.wait([
      failingSourceCancelled.future,
      silentSourceCancelled.future,
      failingDone.future,
      silentDone.future,
    ]).timeout(const Duration(seconds: 1));
    await _waitUntil(
      () => runtime.snapshot.single.state is PluginRuntimeBlocked && factory.plugins.single.shutdownCount == 1,
    );
    expect(errors, [isA<PluginAuthenticationRequiredException>()]);
    expect(runtime.snapshot.single.leaseCount, 0);
    await failingSource.close();
    await silentSource.close();
  });

  test("a command-owned stop rejects force takeover until teardown finishes", () async {
    final shutdownGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (generation) => _FakePlugin(
        api: _FakeApi(),
        shutdownGate: generation == 1 ? shutdownGate.future : null,
      ),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(() async {
      if (!shutdownGate.isCompleted) shutdownGate.complete();
      await runtime.dispose();
    });
    await runtime.startEager(pluginIds: const ["one"]);
    final originalPlugin = factory.plugins.single;

    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.safe);
    final takeover = await runtime.restart(pluginId: "one", intent: PluginStopIntent.force);

    expect(takeover, isA<PluginRuntimeCommandConflict>());
    expect(factory.startCount, 1);
    shutdownGate.complete();
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    expect(originalPlugin.shutdownInvocationCount, 1);
    expect(runtime.snapshot.single.generation, 1);
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
  });

  test("disable conflict preserves another command's transition ownership", () async {
    final shutdownGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(api: _FakeApi(), shutdownGate: shutdownGate.future),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(() async {
      if (!shutdownGate.isCompleted) shutdownGate.complete();
      await runtime.dispose();
    });
    await runtime.startEager(pluginIds: const ["one"]);

    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.safe);
    await _waitUntil(() => factory.plugins.single.shutdownInvocationCount == 1);
    final conflict = await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.force);

    expect(conflict, isA<PluginRuntimeCommandConflict>());
    expect(runtime.snapshot.single.accessGate, PluginRuntimeAccessGate.enabled);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.stopping);

    shutdownGate.complete();
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
  });

  test("runtime disposal waits for command-owned generation teardown", () async {
    final shutdownGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(api: _FakeApi(), shutdownGate: shutdownGate.future),
    );
    final runtime = _runtime(factory: factory);
    await runtime.startEager(pluginIds: const ["one"]);

    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.safe);
    await _waitUntil(() => factory.plugins.single.shutdownInvocationCount == 1);
    var disposeCompleted = false;
    final disposing = runtime.dispose().whenComplete(() => disposeCompleted = true);
    await Future<void>.delayed(Duration.zero);

    expect(disposeCompleted, isFalse);

    shutdownGate.complete();
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    await disposing;
  });

  test("a force stop drains a pre-fence operation before retiring the generation", () async {
    final operationGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final operation = runtime.use(
      pluginId: "one",
      operation: _TestOperation.forceFenced,
      body: (_) => operationGate.future,
    );
    await _waitUntil(() => runtime.snapshot.single.leaseCount == 1);

    var stopCompleted = false;
    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.force).whenComplete(() {
      stopCompleted = true;
    });
    await _waitUntil(() => runtime.snapshot.single.transition == PluginRuntimeTransition.stopping);
    await Future<void>.delayed(Duration.zero);

    expect(stopCompleted, isFalse);
    operationGate.complete();

    await expectLater(
      operation,
      throwsA(
        isA<PluginOperationException>().having(
          (error) => error.operation,
          "operation",
          "forceFenced",
        ),
      ),
    );
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
  });

  test("a force stop waits for a generation's durable commit", () async {
    final commitStarted = Completer<void>();
    final commitGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    final operation = runtime.useAndCommit<String, String>(
      pluginId: "one",
      operation: _TestOperation.durableCommit,
      prepare: (_) async => "prepared",
      commit: (prepared, generation) async {
        expect(generation, 1);
        commitStarted.complete();
        await commitGate.future;
        return prepared;
      },
    );
    await commitStarted.future;

    var stopCompleted = false;
    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.force).whenComplete(() {
      stopCompleted = true;
    });
    await _waitUntil(() => runtime.snapshot.single.transition == PluginRuntimeTransition.stopping);
    await Future<void>.delayed(Duration.zero);

    expect(stopCompleted, isFalse);
    expect(factory.plugins.single.shutdownInvocationCount, 0);

    commitGate.complete();
    expect(await operation, "prepared");
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
    expect(factory.plugins.single.shutdownInvocationCount, 1);
  });

  test("a force stop waits for an explicit current-generation commit", () async {
    final commitStarted = Completer<void>();
    final commitGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    final operation = runtime.commitCurrentGeneration(
      pluginId: "one",
      generation: 1,
      operation: _TestOperation.durableCommit,
      commit: () async {
        commitStarted.complete();
        await commitGate.future;
        return "committed";
      },
    );
    await commitStarted.future;
    var stopCompleted = false;
    final stopping = runtime.stop(pluginId: "one", intent: PluginStopIntent.force).whenComplete(() {
      stopCompleted = true;
    });
    await _waitUntil(() => runtime.snapshot.single.transition == PluginRuntimeTransition.stopping);
    await Future<void>.delayed(Duration.zero);

    expect(stopCompleted, isFalse);

    commitGate.complete();
    expect(await operation, "committed");
    expect(await stopping, isA<PluginRuntimeCommandApplied>());
  });

  test("authentication loss cannot unsettle a prepared disable", () async {
    final commitStarted = Completer<void>();
    final commitGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final operation = runtime.useAndCommit<void, void>(
      pluginId: "one",
      operation: _TestOperation.durableCommit,
      prepare: (_) async {},
      commit: (_, _) async {
        commitStarted.complete();
        await commitGate.future;
      },
    );
    await commitStarted.future;

    final preparing = runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.force);
    await _waitUntil(() => runtime.snapshot.single.accessGate == PluginRuntimeAccessGate.draining);
    factory.api.eventsController.addError(
      const PluginAuthenticationRequiredException(
        operation: "test",
        actionHint: "Authenticate locally.",
        recovery: PluginAuthenticationRecovery.login,
      ),
    );
    await _waitUntil(() => runtime.snapshot.single.setup is PluginSetupAuthenticationRequired);
    commitGate.complete();
    await operation;

    expect(await preparing, isA<PluginRuntimeCommandApplied>());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.stopping);
    runtime.rollbackDisable(pluginId: "one");
    expect(runtime.snapshot.single.accessGate, PluginRuntimeAccessGate.enabled);
    expect(runtime.snapshot.single.state, const PluginRuntimeBlocked());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
  });

  test("a terminal failure waits for a generation's durable commit", () async {
    final commitStarted = Completer<void>();
    final commitGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final plugin = factory.plugins.single;

    final operation = runtime.useAndCommit<String, String>(
      pluginId: "one",
      operation: _TestOperation.durableCommit,
      prepare: (_) async => "prepared",
      commit: (prepared, generation) async {
        expect(generation, 1);
        commitStarted.complete();
        await commitGate.future;
        return prepared;
      },
    );
    await commitStarted.future;

    plugin.statuses.add(const PluginFailed(reason: "terminal", cause: null));
    await _waitUntil(() => runtime.snapshot.single.transition == PluginRuntimeTransition.stopping);
    expect(plugin.shutdownInvocationCount, 0);

    commitGate.complete();
    expect(await operation, "prepared");
    await _waitUntil(
      () =>
          runtime.snapshot.single.state is PluginRuntimeFailed &&
          runtime.snapshot.single.transition == PluginRuntimeTransition.none,
    );
    expect(plugin.shutdownInvocationCount, 1);
  });

  test("restart keeps its transition serialized through the successor start", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    final result = await runtime.restart(pluginId: "one", intent: PluginStopIntent.safe);

    expect(result, isA<PluginRuntimeCommandApplied>());
    expect(factory.startCount, 2);
    expect(runtime.snapshot.single.generation, 2);
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
  });

  test("a force restart aborts an in-flight start before starting its successor", () async {
    final startGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: startGate.future);
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    final initialStart = runtime.startEager(pluginIds: const ["one"]);
    await _waitUntil(() => factory.startCount == 1);

    final restarting = runtime.restart(pluginId: "one", intent: PluginStopIntent.force);
    startGate.complete();

    await expectLater(initialStart, throwsA(isA<PluginStartAbortedException>()));
    expect(await restarting, isA<PluginRuntimeCommandApplied>());
    expect(factory.startCount, 2);
    expect(runtime.snapshot.single.generation, 2);
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());
  });

  test("a force restart recovers a generation stuck in PluginStopping", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final stoppingPlugin = factory.plugins.single;

    stoppingPlugin.statuses.add(const PluginStopping());
    await _waitUntil(() => runtime.snapshot.single.transition == PluginRuntimeTransition.stopping);

    expect(
      await runtime.restart(pluginId: "one", intent: PluginStopIntent.safe),
      isA<PluginRuntimeCommandConflict>(),
    );
    expect(
      await runtime.restart(pluginId: "one", intent: PluginStopIntent.force),
      isA<PluginRuntimeCommandApplied>(),
    );
    expect(stoppingPlugin.shutdownCount, 1);
    expect(factory.startCount, 2);
    expect(runtime.snapshot.single.generation, 2);
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
  });

  test("a terminal plugin failure fences its generation and allows a later retry", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);
    final failedPlugin = factory.plugins.single;

    failedPlugin.statuses.add(const PluginFailed(reason: "terminal", cause: null));
    await _waitUntil(
      () =>
          runtime.snapshot.single.state is PluginRuntimeFailed &&
          runtime.snapshot.single.transition == PluginRuntimeTransition.none,
    );

    final result = await runtime.use(
      pluginId: "one",
      operation: _TestOperation.retry,
      body: (_) async => "retried",
    );

    expect(result, "retried");
    expect(factory.startCount, 2);
    expect(runtime.snapshot.single.generation, 2);
    expect(failedPlugin.shutdownCount, 1);
  });

  test("a plugin that stops on its own settles dormant and restarts on demand", () async {
    final shutdownGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(api: _FakeApi(), shutdownGate: shutdownGate.future),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(() {
      if (!shutdownGate.isCompleted) shutdownGate.complete();
      return runtime.dispose();
    });
    await runtime.startEager(pluginIds: const ["one"]);
    final stoppedPlugin = factory.plugins.single;

    stoppedPlugin.statuses
      ..add(const PluginStopping())
      ..add(const PluginStopped());
    await _waitUntil(() => stoppedPlugin.shutdownCount == 1);
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.stopping);

    shutdownGate.complete();
    await _waitUntil(
      () =>
          runtime.snapshot.single.state is PluginRuntimeDormant &&
          runtime.snapshot.single.transition == PluginRuntimeTransition.none,
    );

    final result = await runtime.use(
      pluginId: "one",
      operation: _TestOperation.retry,
      body: (_) async => "restarted",
    );

    expect(result, "restarted");
    expect(factory.startCount, 2);
    expect(runtime.snapshot.single.generation, 2);
    expect(stoppedPlugin.shutdownCount, 1);
  });

  test("shared factory failures propagate instead of degrading one plugin", () async {
    const error = BridgeRuntimeServerException(message: "bridge ownership failed");
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      startError: error,
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    await expectLater(
      runtime.startEager(pluginIds: const ["one"]),
      throwsA(same(error)),
    );
  });

  test("descriptor-local factory failures leave the plugin failed without aborting eager startup", () async {
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      startError: const PluginGenerationStartFailedException(
        pluginId: "one",
        cause: "descriptor failed",
      ),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    await runtime.startEager(pluginIds: const ["one"]);

    expect(runtime.snapshot.single.state, const PluginRuntimeFailed(userFacingReason: null));
    expect(runtime.activePluginIds, isEmpty);
  });

  test("a start failure the plugin explained to the user keeps that reason on the failed state", () async {
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      startError: const PluginGenerationStartFailedException(
        pluginId: "one",
        cause: PluginStartException.userFacing("Remove the flag to start.", cause: null),
      ),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    await runtime.startEager(pluginIds: const ["one"]);

    expect(runtime.snapshot.single.state, const PluginRuntimeFailed(userFacingReason: "Remove the flag to start."));
  });

  test("an invalid returned plugin is shut down and never routed", () async {
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(api: _FakeApi(id: "wrong")),
    );
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    await runtime.startEager(pluginIds: const ["one"]);

    expect(runtime.activePluginIds, isEmpty);
    expect(runtime.snapshot.single.state, const PluginRuntimeFailed(userFacingReason: null));
    expect(factory.plugins.single.shutdownCount, 1);
  });

  test("shutdown cleans up a plugin that returns after plugin shutdown begins", () async {
    final startGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: startGate.future,
      honorAbort: false,
    );
    final runtime = _runtime(factory: factory);
    final starting = runtime.startEager(pluginIds: const ["one"]);
    await _waitUntil(() => factory.startCount == 1);

    runtime.beginShutdown();
    final shuttingDownPlugins = runtime.shutdownStartedPlugins();
    startGate.complete();

    await expectLater(starting, throwsA(isA<PluginStartAbortedException>()));
    await shuttingDownPlugins;
    expect(factory.plugins.single.shutdownCount, 1);
    await runtime.dispose();
  });

  test("plugin shutdown owns API disposal before runtime lifecycle cleanup", () async {
    final shutdownGate = Completer<void>();
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(
        api: _FakeApi(),
        shutdownGate: shutdownGate.future,
      ),
    );
    final runtime = _runtime(factory: factory);
    await runtime.startEager(pluginIds: const ["one"]);

    runtime.beginShutdown();
    final shuttingDownPlugins = runtime.shutdownStartedPlugins();
    await _waitUntil(() => factory.plugins.single.shutdownCount == 1);

    expect(factory.api.disposeCount, 0, reason: "core must not bypass the plugin's teardown ordering");
    shutdownGate.complete();
    await shuttingDownPlugins;
    expect(factory.api.disposeCount, 1);
    await runtime.dispose();
  });

  test("event closure during plugin shutdown does not hide its failure", () async {
    final shutdownError = StateError("runtime shutdown failed");
    final factory = _FakeGenerationFactory(
      startGate: Future<void>.value(),
      pluginFactory: (_) => _FakePlugin(
        api: _FakeApi(closeEventsOnDispose: true),
        shutdownError: shutdownError,
      ),
    );
    final runtime = _runtime(factory: factory);
    await runtime.startEager(pluginIds: const ["one"]);

    runtime.beginShutdown();
    await expectLater(runtime.shutdownStartedPlugins(), throwsA(same(shutdownError)));
    expect(runtime.snapshot.single.state, const PluginRuntimeActive());

    await expectLater(runtime.dispose(), throwsA(same(shutdownError)));
  });

  test("backend events carry plugin and generation attribution", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    final eventFuture = runtime.backendEvents.first;
    factory.api.eventsController.add(const BridgeSseProjectUpdated());
    final sourced = await eventFuture;

    expect(sourced.pluginId, "one");
    expect(sourced.generation, 1);
    expect(sourced.event, isA<BridgeSseProjectUpdated>());
  });

  test("a failed sign-in's event outlives the generation it stops", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory, descriptor: _signedOut);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    final eventFuture = runtime.backendEvents.first;
    factory.api.eventsController
      ..add(const BridgeSseSessionSignInFailed(sessionID: "s1", failsHarness: true))
      ..addError(
        const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Authenticate locally.",
          recovery: PluginAuthenticationRecovery.login,
        ),
      );
    final SourcedPluginRuntimeEvent(:pluginId, :generation, :allowDuringStop) = await eventFuture;
    await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
    await runtime.recheckSignIn(pluginId: "one");
    await _waitUntil(() => runtime.snapshot.single.setup is PluginSetupAuthenticationRequired);

    expect(runtime.isCurrentGeneration(pluginId: pluginId, generation: generation), isFalse);
    expect(
      runtime.isCurrentEvent(pluginId: pluginId, generation: generation, allowDuringStop: allowDuringStop),
      isTrue,
    );
  });

  test("only message rows and turn ends that arrived before a stop outlive their running generation", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.start(pluginId: "one");
    final events = <SourcedPluginRuntimeEvent>[];
    final subscription = runtime.backendEvents.listen(events.add);
    addTearDown(subscription.cancel);
    const row = BridgeSseMessageRemoved(sessionID: "s1", messageID: "m1", isUnreadNotice: false);
    const turnStart = BridgeSseSessionStatus(sessionID: "s1", status: PluginSessionStatus.busy());
    const turnEnd = BridgeSseSessionIdle(sessionID: "s1");

    factory.api.eventsController
      ..add(turnStart)
      ..add(row)
      ..add(turnEnd)
      ..addError(
        const PluginAuthenticationRequiredException(
          operation: "test",
          actionHint: "Authenticate locally.",
          recovery: PluginAuthenticationRecovery.externalConfiguration,
        ),
      )
      ..add(row);
    await _waitUntil(() => runtime.snapshot.single.state is PluginRuntimeBlocked);

    bool isCurrent(SourcedPluginRuntimeEvent event) => runtime.isCurrentEvent(
      pluginId: event.pluginId,
      generation: event.generation,
      allowDuringStop: event.allowDuringStop,
    );
    expect(events.map((event) => event.event).take(3), [turnStart, row, turnEnd]);
    expect(events.map(isCurrent), [false, true, true, if (events.length > 3) false]);

    await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
    runtime.applyAccess(
      entries: const [
        PluginRuntimeAccess(pluginId: "one", gate: PluginRuntimeAccessGate.enabled, startAllowed: true),
      ],
    );
    expect(await runtime.start(pluginId: "one"), isA<PluginRuntimeCommandApplied>());
    expect(events.map(isCurrent), everyElement(isFalse));
  });

  group("a refused sign-in", () {
    const refusal = PluginAuthenticationRequiredException(
      operation: "test",
      actionHint: "Authenticate locally.",
      recovery: PluginAuthenticationRecovery.login,
    );

    void refuse({required _FakeGenerationFactory factory, required String sessionId}) => factory.api.eventsController
      ..add(BridgeSseSessionSignInFailed(sessionID: sessionId, failsHarness: true))
      ..addError(refusal);

    test("found signed out by a check lets the harness start once a later check finds it signed in", () async {
      var signedIn = false;
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(
        factory: factory,
        descriptor: _FakeDescriptor(
          inspect: () async =>
              signedIn ? const PluginSetupReady() : const PluginSetupAuthenticationRequired(actionHint: null),
        ),
      );
      addTearDown(runtime.dispose);
      const signedOutAccess = [
        PluginRuntimeAccess(pluginId: "one", gate: PluginRuntimeAccessGate.enabled, startAllowed: false),
      ];
      await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      runtime.applyAccess(entries: signedOutAccess);
      expect(runtime.snapshot.single.signInCheckDue, isTrue);

      signedIn = true;
      await runtime.recheckSignIn(pluginId: "one");

      expect(runtime.snapshot.single.signInCheckDue, isFalse);
      expect(runtime.snapshot.single.startAllowed, isTrue);
      expect(await runtime.use<int>(pluginId: "one", operation: _TestOperation.use, body: (_) async => 1), 1);
    });

    group("found by the first check", () {
      Future<PluginRuntime> start({required List<PluginSetupStatus> answers}) async {
        final runtime = _runtime(
          factory: _FakeGenerationFactory(startGate: Future<void>.value()),
          descriptor: _FakeDescriptor(inspect: () async => answers.removeAt(0)),
        );
        await runtime.inspectSetup(pluginIds: const {}, markUnselectedNotInspected: true);
        runtime.applyAccess(
          entries: const [
            PluginRuntimeAccess(pluginId: "one", gate: PluginRuntimeAccessGate.enabled, startAllowed: false),
          ],
        );
        await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
        return runtime;
      }

      test("still reads as being checked, and a message waits for the next check", () async {
        final runtime = await start(
          answers: [const PluginSetupAuthenticationRequired(actionHint: null), const PluginSetupReady()],
        );
        addTearDown(runtime.dispose);
        expect(runtime.snapshot.single.setup, isA<PluginSetupNotInspected>());
        expect(runtime.snapshot.single.signInCheckDue, isTrue);

        final message = runtime.use<String>(
          pluginId: "one",
          operation: _TestOperation.use,
          body: (_) async => "sent",
        );
        await runtime.recheckSignIn(pluginId: "one");

        expect(await message, "sent");
        expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
      });

      test("is reported once the next check confirms it", () async {
        final runtime = await start(
          answers: List.filled(2, const PluginSetupAuthenticationRequired(actionHint: null), growable: true),
        );
        addTearDown(runtime.dispose);
        Matcher refusedAsSignedOut() =>
            throwsA(allOf(isA<PluginOperationException>(), isNot(isA<PluginUnavailableAfterCheckException>())));
        Future<void> message() => runtime.use<void>(pluginId: "one", operation: _TestOperation.use, body: (_) async {});
        final refused = expectLater(message(), refusedAsSignedOut());

        final recheck = runtime.recheckSignIn(pluginId: "one");
        // Sent while the second check runs.
        final refusedDuringCheck = expectLater(message(), refusedAsSignedOut());
        await recheck;
        await refusedDuringCheck;

        await refused;
        expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
      });

      test("doesn't keep a message waiting once the harness is turned off", () async {
        final runtime = await start(answers: [const PluginSetupAuthenticationRequired(actionHint: null)]);
        addTearDown(runtime.dispose);
        final message = runtime.use<void>(pluginId: "one", operation: _TestOperation.use, body: (_) async {});
        final refused = expectLater(message, throwsA(isA<Exception>()));

        runtime.applyAccess(entries: const []);

        await refused;
      });
    });

    test("leaves the harness running when the check finds the login fine", () async {
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(factory: factory);
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      final running = Completer<String>();
      final healthyTurn = runtime.use<String>(
        pluginId: "one",
        operation: _TestOperation.use,
        body: (_) => running.future,
      );

      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      // The card and the stop wait for the check, and a new message still runs.
      expect(runtime.snapshot.single.setup, isNot(isA<PluginSetupAuthenticationRequired>()));
      expect(
        await runtime.use<String>(pluginId: "one", operation: _TestOperation.second, body: (_) async => "sent"),
        "sent",
      );
      await runtime.recheckSignIn(pluginId: "one");

      expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
      expect(runtime.snapshot.single.signInCheckDue, isFalse);
      expect(runtime.snapshot.single.state, isA<PluginRuntimeActive>());
      running.complete("done");
      expect(await healthyTurn, "done");
      expect(factory.plugins.single.shutdownCount, 0);
    });

    test("shares one check between sessions refused at once", () async {
      final gate = Completer<PluginSetupStatus>();
      var checks = 0;
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(
        factory: factory,
        descriptor: _FakeDescriptor(
          inspect: () {
            checks++;
            return gate.future;
          },
        ),
      );
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);

      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      final first = runtime.recheckSignIn(pluginId: "one");
      refuse(factory: factory, sessionId: "s2");
      await Future<void>.delayed(Duration.zero);
      final second = runtime.recheckSignIn(pluginId: "one");
      gate.complete(const PluginSetupReady());
      await Future.wait([first, second]);

      expect(checks, 1);
      expect(runtime.snapshot.single.signInCheckDue, isFalse);
      expect(factory.plugins.single.shutdownCount, 0);
    });

    test("stops the harness at once when the same session is refused after a good check", () async {
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(factory: factory);
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      await runtime.recheckSignIn(pluginId: "one");

      // A late refusal of the same moment gets its own check.
      refuse(factory: factory, sessionId: "s2");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      await runtime.recheckSignIn(pluginId: "one");
      expect(factory.plugins.single.shutdownCount, 0);

      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.state is PluginRuntimeBlocked);

      // The check can't tell, so only the user clears it.
      expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
      expect(runtime.snapshot.single.signInCheckDue, isFalse);

      await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
    });

    test("without a named session stops the harness when refused after a good check", () async {
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(factory: factory);
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      factory.api.eventsController.addError(refusal);
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      await runtime.recheckSignIn(pluginId: "one");

      factory.api.eventsController.addError(refusal);
      await _waitUntil(() => runtime.snapshot.single.state is PluginRuntimeBlocked);

      expect(runtime.snapshot.single.signInCheckDue, isFalse);
    });

    test("is checked again when the last good check is long ago", () async {
      final clock = _SettableClock();
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(factory: factory, clock: clock);
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      await runtime.recheckSignIn(pluginId: "one");

      clock.time = clock.time.add(const Duration(minutes: 6));
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);

      expect(runtime.snapshot.single.state, isA<PluginRuntimeActive>());
    });

    test("is checked again when only an unrelated setup check was good recently", () async {
      final clock = _SettableClock();
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(factory: factory, clock: clock);
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      await runtime.recheckSignIn(pluginId: "one");

      clock.time = clock.time.add(const Duration(days: 1));
      await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      clock.time = clock.time.add(const Duration(seconds: 10));
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(
        () => runtime.snapshot.single.signInCheckDue || runtime.snapshot.single.state is PluginRuntimeBlocked,
      );

      expect(runtime.snapshot.single.state, isA<PluginRuntimeActive>());
      expect(runtime.snapshot.single.signInCheckDue, isTrue);
    });

    test("stays found signed out when a later check can't tell", () async {
      final answers = [
        const PluginSetupAuthenticationRequired(actionHint: "Log in."),
        const PluginSetupUnknown(actionHint: "The check timed out."),
        const PluginSetupReady(),
      ];
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(
        factory: factory,
        descriptor: _FakeDescriptor(inspect: () async => answers.removeAt(0)),
      );
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);
      await runtime.recheckSignIn(pluginId: "one");
      expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());

      await runtime.recheckSignIn(pluginId: "one");
      expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
      expect(runtime.snapshot.single.signInCheckDue, isTrue);

      await runtime.recheckSignIn(pluginId: "one");
      expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
    });

    test("stops the harness at once when its setup check can't tell a login", () async {
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(factory: factory, descriptor: const _FakeDescriptor(setupChecksLogin: false));
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(
        () => runtime.snapshot.single.signInCheckDue || runtime.snapshot.single.state is PluginRuntimeBlocked,
      );

      expect(runtime.snapshot.single.state, isA<PluginRuntimeBlocked>());
      expect(runtime.snapshot.single.setup, isA<PluginSetupAuthenticationRequired>());
      // Checking again by itself would take the working program for a login.
      expect(runtime.snapshot.single.signInCheckDue, isFalse);

      // The user signed in and taps Check setup.
      await runtime.inspectSetup(pluginIds: const {"one"}, markUnselectedNotInspected: false);
      expect(runtime.snapshot.single.setup, isA<PluginSetupReady>());
      expect(runtime.snapshot.single.startAllowed, isTrue);
      expect(await runtime.use<int>(pluginId: "one", operation: _TestOperation.use, body: (_) async => 1), 1);
      expect(factory.plugins, hasLength(2));
    });

    test("needs no check once the harness was turned off", () async {
      final factory = _FakeGenerationFactory(startGate: Future<void>.value());
      final runtime = _runtime(factory: factory, descriptor: _signedOut);
      addTearDown(runtime.dispose);
      await runtime.startEager(pluginIds: const ["one"]);
      refuse(factory: factory, sessionId: "s1");
      await _waitUntil(() => runtime.snapshot.single.signInCheckDue);

      await runtime.prepareDisable(pluginId: "one", intent: PluginStopIntent.force);
      runtime.commitDisable(pluginId: "one");
      await runtime.recheckSignIn(pluginId: "one");

      expect(runtime.snapshot.single.signInCheckDue, isFalse);
      expect(runtime.snapshot.single.state, isA<PluginRuntimeDisabled>());
      expect(runtime.snapshot.single.setup, isNot(isA<PluginSetupAuthenticationRequired>()));
    });
  });

  test("dormant catalog snapshot completes without starting a generation", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final descriptor = _FakeDescriptor(
      catalogSnapshot: () async => const PluginCatalogSnapshotAvailable(
        snapshot: PluginCatalogSnapshot(projects: []),
      ),
    );
    final runtime = _runtime(factory: factory, descriptor: descriptor);
    addTearDown(runtime.dispose);

    final sources = await runtime
        .useCatalogImportStream<String>(
          pluginId: "one",
          operation: _TestOperation.read,
          cancellation: const _NeverCancelled(),
          body: (source) async* {
            expect(source, isA<PluginCatalogImportSnapshotSource>());
            await runtime.commitCatalogImport(
              authority: source.authority,
              operation: _TestOperation.read,
              commit: () async {},
            );
            yield "snapshot";
          },
        )
        .toList();

    expect(sources, ["snapshot"]);
    expect(factory.startCount, 0);
    expect(runtime.snapshot.single.generation, isNull);
  });

  test("unavailable catalog snapshot cold-starts transient and normal use promotes it", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(
        catalogSnapshot: () async => const PluginCatalogSnapshotUnavailable(),
      ),
    );
    addTearDown(runtime.dispose);

    await runtime
        .useCatalogImportStream<void>(
          pluginId: "one",
          operation: _TestOperation.read,
          cancellation: const _NeverCancelled(),
          body: (source) async* {
            expect(source, isA<PluginCatalogImportLiveSource>());
          },
        )
        .drain<void>();

    expect(factory.startCount, 1);
    expect(runtime.snapshot.single.generationResidency, PluginGenerationResidency.transient);
    await runtime.useIfActive<void>(
      pluginId: "one",
      operation: _TestOperation.activeRead,
      body: (_, _) async {},
    );
    expect(
      runtime.snapshot.single.generationResidency,
      PluginGenerationResidency.transient,
      reason: "passive no-start reads must not extend transient residency",
    );
    await runtime.use<void>(
      pluginId: "one",
      operation: _TestOperation.use,
      body: (_) async {},
    );
    expect(runtime.snapshot.single.generationResidency, PluginGenerationResidency.normal);
    expect(factory.startCount, 1);
  });

  test("a transient use cold-starts transient, never demotes, and normal use promotes it", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);

    await runtime.useWithGeneration<void>(
      pluginId: "one",
      operation: _TestOperation.capture,
      residency: PluginGenerationResidency.transient,
      body: (_) async {},
    );
    expect(runtime.snapshot.single.generationResidency, PluginGenerationResidency.transient);

    await runtime.use<void>(pluginId: "one", operation: _TestOperation.use, body: (_) async {});
    expect(runtime.snapshot.single.generationResidency, PluginGenerationResidency.normal);

    await runtime.useWithGeneration<void>(
      pluginId: "one",
      operation: _TestOperation.capture,
      residency: PluginGenerationResidency.transient,
      body: (_) async {},
    );
    expect(runtime.snapshot.single.generationResidency, PluginGenerationResidency.normal);
    expect(factory.startCount, 1);
  });

  test("force stop cancels snapshot body and releases permit without publication", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(
        catalogSnapshot: () async => const PluginCatalogSnapshotAvailable(
          snapshot: PluginCatalogSnapshot(projects: []),
        ),
      ),
    );
    addTearDown(runtime.dispose);
    final bodyStarted = Completer<void>();
    var catalogPublished = false;
    var hydrationPublished = false;
    final importDone = runtime
        .useCatalogImportStream<void>(
          pluginId: "one",
          operation: _TestOperation.read,
          cancellation: const _NeverCancelled(),
          body: (source) async* {
            bodyStarted.complete();
            while (!source.cancellation.isCancelled) {
              await Future<void>.delayed(Duration.zero);
            }
            if (source.cancellation.isCancelled) return;
            catalogPublished = true;
            hydrationPublished = true;
          },
        )
        .drain<void>();
    await bodyStarted.future;

    final result = await runtime.stop(pluginId: "one", intent: PluginStopIntent.force);
    await importDone;

    expect(result, isA<PluginRuntimeCommandApplied>());
    expect(catalogPublished, isFalse);
    expect(hydrationPublished, isFalse);
    expect(factory.startCount, 0);
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
    expect(runtime.snapshot.single.leaseCount, 0);
  });

  test("force stop bounds a pending snapshot read and fences its late result", () async {
    final descriptorReadStarted = Completer<void>();
    final descriptorReadGate = Completer<void>();
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(
        catalogSnapshot: () async {
          descriptorReadStarted.complete();
          await descriptorReadGate.future;
          return const PluginCatalogSnapshotAvailable(
            snapshot: PluginCatalogSnapshot(projects: []),
          );
        },
      ),
      shutdownBudget: const Duration(milliseconds: 20),
    );
    addTearDown(runtime.dispose);
    var published = false;
    final importDone = runtime
        .useCatalogImportStream<void>(
          pluginId: "one",
          operation: _TestOperation.read,
          cancellation: const _NeverCancelled(),
          body: (_) async* {
            published = true;
          },
        )
        .drain<void>();
    await descriptorReadStarted.future;

    final elapsed = Stopwatch()..start();
    final result = await runtime.stop(pluginId: "one", intent: PluginStopIntent.force);
    elapsed.stop();

    expect(result, isA<PluginRuntimeCommandApplied>());
    expect(elapsed.elapsed, lessThan(const Duration(seconds: 1)));
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
    expect(factory.startCount, 0);
    expect(published, isFalse);

    descriptorReadGate.complete();
    await importDone;
    expect(published, isFalse);
    expect(runtime.snapshot.single.leaseCount, 0);
  });

  test("start reports in-flight conflict while dormant snapshot permit is held", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(
        catalogSnapshot: () async => const PluginCatalogSnapshotAvailable(
          snapshot: PluginCatalogSnapshot(projects: []),
        ),
      ),
    );
    addTearDown(runtime.dispose);
    final bodyStarted = Completer<void>();
    final bodyGate = Completer<void>();
    final importDone = runtime
        .useCatalogImportStream<void>(
          pluginId: "one",
          operation: _TestOperation.read,
          cancellation: const _NeverCancelled(),
          body: (source) async* {
            bodyStarted.complete();
            await bodyGate.future;
          },
        )
        .drain<void>();
    await bodyStarted.future;

    final result = await runtime.start(pluginId: "one");

    expect(result, isA<PluginRuntimeCommandConflict>());
    expect((result as PluginRuntimeCommandConflict).reasons, [PluginRuntimeConflictReason.inFlight]);
    expect(result.snapshot.state, const PluginRuntimeDormant());
    expect(result.snapshot.leaseCount, 1);
    expect(factory.startCount, 0);
    bodyGate.complete();
    await importDone;
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
  });

  test("snapshot failure logs and falls back to one live import start", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(catalogSnapshot: () async => throw StateError("schema drift")),
    );
    addTearDown(runtime.dispose);

    final sources = await runtime
        .useCatalogImportStream<String>(
          pluginId: "one",
          operation: _TestOperation.read,
          cancellation: const _NeverCancelled(),
          body: (source) async* {
            yield source.runtimeType.toString();
          },
        )
        .toList();

    expect(sources, ["PluginCatalogImportLiveSource"]);
    expect(factory.startCount, 1);
  });

  test("session activity read failures and unknown plugins report unavailable without a start", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(
      factory: factory,
      descriptor: _FakeDescriptor(sessionActivity: () async => throw StateError("unreadable")),
    );
    addTearDown(runtime.dispose);

    expect(
      await runtime.readSessionActivity(pluginId: "one", sessionId: "s", directory: "/work"),
      isA<PluginSessionActivityUnavailable>(),
    );
    expect(
      await runtime.readSessionActivity(pluginId: "removed", sessionId: "s", directory: "/work"),
      isA<PluginSessionActivityUnavailable>(),
    );
    expect(factory.startCount, 0);
  });

  test("backend events emitted before the bridge listener attaches are replayed", () async {
    final factory = _FakeGenerationFactory(startGate: Future<void>.value());
    final runtime = _runtime(factory: factory);
    addTearDown(runtime.dispose);
    await runtime.startEager(pluginIds: const ["one"]);

    factory.api.eventsController.add(const BridgeSseProjectUpdated());
    final sourced = await runtime.backendEvents.first;

    expect(sourced.pluginId, "one");
    expect(sourced.generation, 1);
    expect(sourced.event, isA<BridgeSseProjectUpdated>());
  });
}

enum _TestOperation() {
  use,
  capture,
  read,
  watch,
  activeRead,
  directFence,
  first,
  second,
  stream,
  duringStop,
  forceFenced,
  durableCommit,
  retry,
}

const BridgePluginDescriptor _signedOut = _FakeDescriptor(inspect: _answerSignedOut);

Future<PluginSetupStatus> _answerSignedOut() async => const PluginSetupAuthenticationRequired(actionHint: null);

class _SettableClock() extends ServerClock {
  DateTime time = DateTime.utc(2026);

  @override
  DateTime now() => time;
}

PluginRuntime _runtime({
  required _FakeGenerationFactory factory,
  BridgePluginDescriptor descriptor = const _FakeDescriptor(),
  Duration shutdownBudget = const Duration(seconds: 1),
  String stateDirectory = ".",
  ServerClock clock = const ServerClock(),
}) {
  final runtime = PluginRuntime(
    registrations: [
      PluginRuntimeRegistration(
        descriptor: descriptor,
        config: const PluginConfig(values: {}),
        stateDirectory: stateDirectory,
        store: _testHostJsonStore,
      ),
    ],
    generationFactory: factory,
    setupProcesses: const _UnusedHostProcessService(),
    environment: const {},
    clock: clock,
    shutdownBudget: shutdownBudget,
  );
  runtime.applyAccess(
    entries: const [
      PluginRuntimeAccess(
        pluginId: "one",
        gate: PluginRuntimeAccessGate.enabled,
        startAllowed: true,
      ),
    ],
  );
  return runtime;
}

Future<void> _waitUntil(bool Function() predicate) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (predicate()) return;
    await Future<void>.delayed(Duration.zero);
  }
  throw StateError("condition did not become true");
}

class _FakeGenerationFactory({
  required final Future<void> startGate,
  final _FakePlugin Function(int generation)? pluginFactory,
  final Object? startError,
  final bool honorAbort = true,
}) implements PluginGenerationFactory {
  final List<_FakePlugin> plugins = <_FakePlugin>[];
  int startCount = 0;

  _FakeApi get api => plugins.last.api;

  @override
  Future<void> enforceBridgeOwnership() async {}

  @override
  Stream<PluginGenerationStartEvent> start({
    required PluginRuntimeRegistration registration,
    required StartAbortSignal startAborted,
    required PluginGenerationResidencyController residency,
  }) async* {
    startCount++;
    await startGate;
    if (startError case final error?) throw error;
    if (honorAbort && startAborted.isAborted) throw const PluginStartAbortedException();
    final plugin = pluginFactory?.call(startCount) ?? _FakePlugin(api: _FakeApi());
    plugins.add(plugin);
    yield PluginGenerationStarted(plugin: plugin);
  }
}

class const _SesoriToolsDescriptor() extends _FakeDescriptor {
  @override
  bool get injectsSesoriTools => true;
}

class _AccountProcessesApi({required final List<String> log}) extends _FakeApi implements AccountProcessesPluginApi {
  @override
  Future<void> stopAccountProcesses({required String accountId}) async => log.add("stop $accountId");
}

class _SesoriToolsApi({required final bool carries}) extends _FakeApi implements SesoriToolsPluginApi {
  @override
  bool get carriesSesoriTools => carries;
}

class const _NeverCancelled() implements PluginCatalogCancellationSignal {
  @override
  bool get isCancelled => false;
}

class const _FakeDescriptor({
  final Future<PluginSetupStatus> Function()? inspect,
  final Future<PluginCatalogSnapshotResult> Function()? catalogSnapshot,
  final Future<PluginSessionActivityResult> Function()? sessionActivity,
  final Stream<RuntimeProvisionProgress> Function(StartAbortSignal startAborted, RuntimeInUseSignal runtimeInUse)?
  install,
  final FutureOr<bool> Function({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  })?
  upgradeNeeded,
  @override final bool setupChecksLogin = true,
}) extends BridgePluginDescriptor {
  @override
  String get id => "one";

  @override
  String get displayName => "One";

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.native;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.project;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.steer;

  @override
  List<PluginOption> get options => const [];

  @override
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) {
    return inspect?.call() ?? Future.value(const PluginSetupReady());
  }

  @override
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({
    required PluginConfig config,
    required Map<String, String> environment,
    required PluginCatalogCancellationSignal cancellation,
  }) {
    return catalogSnapshot?.call() ?? Future.value(const PluginCatalogSnapshotUnavailable());
  }

  @override
  Future<PluginSessionActivityResult> readSessionActivity({
    required PluginConfig config,
    required Map<String, String> environment,
    required String sessionId,
    required String directory,
  }) {
    return sessionActivity?.call() ?? Future.value(const PluginSessionActivityUnavailable());
  }

  @override
  Stream<RuntimeProvisionProgress> installRuntime({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal startAborted,
    required RuntimeInUseSignal runtimeInUse,
  }) {
    final handler = install;
    if (handler == null) {
      return super.installRuntime(
        config: config,
        processes: processes,
        environment: environment,
        stateDirectory: stateDirectory,
        startAborted: startAborted,
        runtimeInUse: runtimeInUse,
      );
    }
    return handler(startAborted, runtimeInUse);
  }

  @override
  Future<bool> needsManagedRuntimeUpgrade({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async {
    final handler = upgradeNeeded;
    if (handler == null) {
      return await super.needsManagedRuntimeUpgrade(
        config: config,
        processes: processes,
        environment: environment,
        stateDirectory: stateDirectory,
      );
    }
    return await handler(
      config: config,
      processes: processes,
      environment: environment,
      stateDirectory: stateDirectory,
    );
  }

  @override
  Future<BridgePlugin> start(PluginHost host) => throw UnsupportedError("fake factory owns construction");
}

class const _AuthenticationDescriptor({
  required final PluginAuthenticationOperation Function({required StartAbortSignal aborted}) _authenticate,
  required final void Function({required HostJsonStore store}) _recordStore,
}) extends _FakeDescriptor implements InteractivePluginAuthenticationDescriptor {
  @override
  PluginAuthenticationOperation authenticate({
    required bool acceptsBrowserReturn,
    required PluginAuthenticationTarget target,
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required HostJsonStore store,
    required StartAbortSignal aborted,
  }) {
    _recordStore(store: store);
    return _authenticate(aborted: aborted);
  }
}

class const _AccountsDescriptor({
  required final List<PluginAuthenticationTarget> targets,
  required final List<String> forgotten,
  required final List<HostJsonStore> forgetStores,
  required final List<String> stateDirectories,
}) extends _FakeDescriptor implements InteractivePluginAuthenticationDescriptor, PluginAccountsDescriptor {
  @override
  PluginAccountDefaultName get accountDefaultName => PluginAccountDefaultName.numbered;

  @override
  PluginAccountRemovalNotice? get accountRemovalNotice => null;

  @override
  Future<String?> accountEmail({
    required String? accountId,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async => "${accountId ?? "computer"}@example.com";

  @override
  PluginAuthenticationOperation authenticate({
    required bool acceptsBrowserReturn,
    required PluginAuthenticationTarget target,
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required HostJsonStore store,
    required StartAbortSignal aborted,
  }) {
    targets.add(target);
    stateDirectories.add(stateDirectory);
    return PluginAuthenticationOperation.deviceCode(
      events: Stream.value(const PluginAuthenticationCompleted(suggestedLabel: null)),
    );
  }

  @override
  Future<void> forgetAccount({
    required String accountId,
    required HostJsonStore store,
    required String stateDirectory,
  }) async {
    forgotten.add(accountId);
    forgetStores.add(store);
    stateDirectories.add(stateDirectory);
  }
}

class const _AccountsWithoutForgetDescriptor() extends _FakeDescriptor {
  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) => const {
    PluginControlCapability.accounts,
  };
}

class const _SignInAgainDescriptor({required final bool restarts})
    extends _FakeDescriptor
    implements PluginSignInAgainDescriptor {
  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) => const {
    PluginControlCapability.lifecycle,
    PluginControlCapability.signInAgain,
  };

  @override
  bool get restartsAfterSignInAgain => restarts;
}

class const _SignInAgainWithoutDescriptor() extends _FakeDescriptor {
  @override
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) => const {
    PluginControlCapability.signInAgain,
  };
}

class const _UnusedHostJsonStore() implements HostJsonStore {
  @override
  HostJsonStore scope({required String directoryName}) => throw UnsupportedError("Unused child store");

  @override
  Future<void> delete({required String name}) => throw UnsupportedError("unused");

  @override
  Future<void> quarantine({required String name, required String quarantinedName}) => throw UnsupportedError("unused");

  @override
  Future<String?> readRestricted({required String name}) => read(name: name);

  @override
  Future<String?> read({required String name}) => throw UnsupportedError("unused");

  @override
  Future<String?> update({
    required String name,
    required FutureOr<String?> Function(String? current) transform,
  }) => throw UnsupportedError("unused");

  @override
  Future<void> writeRestricted({required String name, required String contents}) =>
      write(name: name, contents: contents);

  @override
  Future<void> write({required String name, required String contents}) => throw UnsupportedError("unused");
}

class _FakePlugin({
  @override required final _FakeApi api,
  final Future<void>? shutdownGate,
  final Object? shutdownError,
}) implements BridgePlugin {
  final BehaviorSubject<PluginStatus> statuses = BehaviorSubject.seeded(const PluginReady());
  final BehaviorSubject<PluginWorkState> workStates = BehaviorSubject.seeded(PluginWorkState.idle);
  Future<void>? _shutdownFuture;
  int shutdownInvocationCount = 0;
  int shutdownCount = 0;
  int interruptActiveWorkCount = 0;
  Future<Set<String>> Function(Duration budget)? interruptActiveWorkHandler;
  int onStartedCount = 0;
  Future<void> Function()? onStartedHandler;

  @override
  Future<void> onStarted() async {
    onStartedCount++;
    await onStartedHandler?.call();
  }

  @override
  PluginStatus get currentStatus => statuses.value;

  @override
  Stream<PluginStatus> get status => statuses.stream;

  @override
  PluginWorkState get currentWorkState => workStates.value;

  @override
  Stream<PluginWorkState> get workState => workStates.stream;

  @override
  PluginDiagnostics describe() => const PluginDiagnostics(pluginId: "one", endpoint: null, details: {});

  @override
  Future<Set<String>> interruptActiveWork({required Duration budget}) async {
    interruptActiveWorkCount++;
    return await interruptActiveWorkHandler?.call(budget) ?? const {};
  }

  @override
  Future<void> shutdown({required Duration? budget}) {
    shutdownInvocationCount++;
    return _shutdownFuture ??= _shutdown();
  }

  Future<void> _shutdown() async {
    shutdownCount++;
    await shutdownGate;
    await api.dispose();
    if (shutdownError case final error?) throw error;
    if (!api.eventsController.isClosed) await api.eventsController.close();
    if (!statuses.isClosed) await statuses.close();
    if (!workStates.isClosed) await workStates.close();
  }
}

class _FakeApi({
  @override final String id = "one",
  final bool closeEventsOnDispose = false,
  final List<PluginProjectActivitySummary> activeSessionsSummary = const [],
}) extends NativeProjectsPluginApi {
  final StreamController<BridgeSseEvent> eventsController = StreamController.broadcast();
  int disposeCount = 0;
  int getActiveSessionsSummaryCount = 0;

  @override
  Stream<BridgeSseEvent> get events => eventsController.stream;

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() {
    getActiveSessionsSummaryCount++;
    return activeSessionsSummary;
  }

  Future<void> dispose() async {
    disposeCount++;
    if (closeEventsOnDispose && !eventsController.isClosed) await eventsController.close();
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _UnusedHostProcessService() implements HostProcessService {
  @override
  Future<ProcessIdentity?> inspect({required int pid}) => throw UnsupportedError("unused");

  @override
  Future<SignalResult> signalForce({required int pid}) => throw UnsupportedError("unused");

  @override
  Future<SignalResult> signalGraceful({required int pid}) => throw UnsupportedError("unused");

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) => throw UnsupportedError("unused");
}
