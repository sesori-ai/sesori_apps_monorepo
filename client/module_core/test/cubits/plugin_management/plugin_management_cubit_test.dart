import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockPluginManagementService() extends Mock implements PluginManagementService {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockUrlLauncher() extends Mock implements UrlLauncher;

const _response = PluginManagementResponse(
  snapshotToken: "snapshot-1",
  bridgeId: "bridge-1",
  defaultPluginId: "opencode",
  defaultIdleTimeoutMins: 10,
  plugins: [],
);

Future<void> _settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

T _harnessAction<T extends PluginManagementActionState>({
  required PluginManagementCubit cubit,
  required String pluginId,
}) {
  final action = (cubit.state as PluginManagementReady).harnessActions[pluginId];
  if (action is! T) fail("expected a ${T.toString()} for $pluginId, got ${action.runtimeType.toString()}");
  return action;
}

void main() {
  late _MockPluginManagementService service;
  late BehaviorSubject<PluginManagementLoadResult> snapshots;
  late BehaviorSubject<Map<String, PluginInstallState>> installStates;
  late StreamController<PluginAuthenticationTerminalUpdate> authenticationTerminal;
  late BehaviorSubject<Map<String, PluginAuthenticationBrowserState>> authenticationBrowserStates;
  late BehaviorSubject<Map<String, PluginAuthenticationChallenge>> authenticationChallenges;
  late PluginManagementCubit cubit;
  late _MockUrlLauncher urlLauncher;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(const PluginLifecycleCommandRequest.enable());
    registerFallbackValue(const PluginAuthenticationTarget.computer());
    registerFallbackValue(const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 1));
    registerFallbackValue(Uri.parse("https://example.com"));
    registerFallbackValue(UrlLaunchMode.externalApp);
  });

  setUp(() {
    service = _MockPluginManagementService();
    urlLauncher = _MockUrlLauncher();
    snapshots = BehaviorSubject();
    installStates = BehaviorSubject.seeded(const {});
    authenticationTerminal = StreamController.broadcast(sync: true);
    authenticationBrowserStates = BehaviorSubject.seeded(const {}, sync: true);
    authenticationChallenges = BehaviorSubject.seeded(const {});
    when(() => service.signsInComputer(pluginId: any(named: "pluginId"))).thenReturn(false);
    when(() => service.snapshots).thenAnswer((_) => snapshots.stream);
    when(() => service.installStates).thenAnswer((_) => installStates.stream);
    when(() => service.authenticationTerminal).thenAnswer((_) => authenticationTerminal.stream);
    when(() => service.authenticationBrowserStates).thenAnswer((_) => authenticationBrowserStates.stream);
    when(() => service.authenticationChallenges).thenAnswer((_) => authenticationChallenges.stream);
    when(() => service.refresh()).thenAnswer((_) async {});
    when(
      () => service.command(
        pluginId: any(named: "pluginId"),
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const PluginManagementMutationResult.success(response: _response));
    when(
      () => service.updateIdleTimeout(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const PluginManagementMutationResult.success(response: _response));
    when(
      () => service.startAuthentication(
        pluginId: any(named: "pluginId"),
        target: any(named: "target"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => PluginAuthenticationStartResult.challenge(
        challenge: PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      ),
    );
    when(
      () => service.retryBrowserAuthentication(pluginId: any(named: "pluginId")),
    ).thenAnswer((_) async {});
    when(
      () => service.cancelAuthentication(pluginId: any(named: "pluginId")),
    ).thenAnswer((_) async => const PluginAuthenticationCancelResult.success());
    when(
      () => urlLauncher.launch(any(), mode: any(named: "mode")),
    ).thenAnswer((_) async => true);
    cubit = PluginManagementCubit(service: service, urlLauncher: urlLauncher, textDrafts: textDraftsForTest());
  });

  tearDown(() async {
    await cubit.close();
    await snapshots.close();
    await installStates.close();
    await authenticationTerminal.close();
    await authenticationBrowserStates.close();
    await authenticationChallenges.close();
  });

  test("text typed for a harness is kept until its computer has it", () async {
    const computer = OnlyComputer(bridgeId: "bridge");
    const minutes = PluginManagementIdleTimeoutInput.custom(input: "45");
    const plan = PluginManagementCommandPlan.request(
      request: PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 45),
    );
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    when(() => service.planApplyAllIdleTimeout(input: minutes)).thenReturn(plan);
    when(() => service.planSetIdleTimeoutOverride(pluginId: "one", input: minutes)).thenReturn(plan);

    for (final fails in [true, false]) {
      final error = fails ? ApiError.generic() : null;
      when(
        () => service.renameAccount(pluginId: "one", accountId: "work", label: "Office", computer: computer),
      ).thenAnswer((_) async => error);
      when(
        () => service.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => error == null
            ? const PluginManagementMutationResult.success(response: _response)
            : PluginManagementMutationResult.failure(error: error),
      );
      await cubit.renameAccount(computer: computer, pluginId: "one", accountId: "work", label: "Office");
      await cubit.applyIdleTimeoutToAll(computer: computer, input: minutes);
      await cubit.setIdleTimeoutOverride(computer: computer, pluginId: "one", input: minutes);

      for (final (edit, typed) in const [
        (HarnessTextEdit.accountName(pluginId: "one", accountId: "work"), "Office"),
        (HarnessTextEdit.defaultIdleTimeout(), "45"),
        (HarnessTextEdit.idleTimeout(pluginId: "one"), "45"),
      ]) {
        expect(cubit.unsavedText(computer: computer, edit: edit), fails ? typed : null);
      }
    }

    // The bridge has the name once the sign-in started.
    await cubit.startAuthentication(
      computer: computer,
      pluginId: "one",
      target: const PluginAuthenticationTarget.newAccount(label: "Side"),
    );
    expect(
      cubit.unsavedText(
        computer: computer,
        edit: const HarnessTextEdit.newAccountName(pluginId: "one"),
      ),
      isNull,
    );
  });

  test("a save that succeeds late keeps the newer text that was refused", () async {
    const computer = OnlyComputer(bridgeId: "bridge");
    final office = Completer<ApiError?>();
    when(
      () => service.renameAccount(pluginId: "one", accountId: "work", label: "Office", computer: computer),
    ).thenAnswer((_) => office.future);
    when(
      () => service.renameAccount(pluginId: "one", accountId: "work", label: "Study", computer: computer),
    ).thenAnswer((_) async => ApiError.generic());

    final saving = cubit.renameAccount(computer: computer, pluginId: "one", accountId: "work", label: "Office");
    await cubit.renameAccount(computer: computer, pluginId: "one", accountId: "work", label: "Study");
    office.complete(null);
    expect(await saving, isTrue);

    expect(
      cubit.unsavedText(
        computer: computer,
        edit: const HarnessTextEdit.accountName(pluginId: "one", accountId: "work"),
      ),
      "Study",
    );
  });

  test("starts loading and maps supported snapshots to idle ready state", () async {
    expect(cubit.state, const PluginManagementState.loading());

    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();

    expect(
      cubit.state,
      const PluginManagementState.ready(
        response: _response,
        refresh: PluginManagementRefreshState.idle(),
        globalAction: PluginManagementActionState.idle(),
        harnessActions: {},
        authentication: PluginAuthenticationPresentationState.idle(),
        installs: {},
        authenticationTarget: null,
      ),
    );
  });

  test("maps unsupported and initial failure snapshots", () async {
    snapshots.add(const PluginManagementLoadResult.unsupported());
    await _settle();
    expect(cubit.state, const PluginManagementState.unsupported());

    final error = ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null);
    snapshots.add(PluginManagementLoadResult.failure(error: error));
    await _settle();
    expect(cubit.state, PluginManagementState.failure(error: error));
  });

  test("maps snapshot invalidation back to loading", () async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    expect(cubit.state, isA<PluginManagementReady>());

    snapshots.add(const PluginManagementLoadResult.loading());
    await _settle();

    expect(cubit.state, const PluginManagementState.loading());
  });

  test("a browser sign-in replaced by a code shows the code", () async {
    final browserChallenge = PluginAuthenticationBrowserChallenge(
      authorizationUri: Uri.parse("https://accounts.example/authorize"),
      expectedCallbackUri: Uri.parse("http://127.0.0.1/callback"),
    );
    final codeChallenge = PluginAuthenticationDeviceCodeChallenge(
      verificationUri: Uri.parse("https://accounts.example/device"),
      userCode: "ABCD-EFGH",
    );
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: browserChallenge));
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    authenticationChallenges.add({"codex": browserChallenge});
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserSwitchingToCode()});
    expect(
      (cubit.state as PluginManagementReady).authentication,
      PluginAuthenticationPresentationState.browserSwitchingToCode(pluginId: "codex", challenge: browserChallenge),
    );
    authenticationBrowserStates.add({"codex": PluginAuthenticationBrowserReplacedByCode(challenge: codeChallenge)});
    expect(
      (cubit.state as PluginManagementReady).authentication,
      isA<PluginAuthenticationPresentationChallenge>()
          .having((state) => state.pluginId, "pluginId", "codex")
          .having((state) => state.challenge.challenge, "challenge", same(codeChallenge)),
    );
  });

  test("browser authentication maps service-owned retained phases", () async {
    final browserChallenge = PluginAuthenticationBrowserChallenge(
      authorizationUri: Uri.parse("https://accounts.example/authorize"),
      expectedCallbackUri: Uri.parse("http://127.0.0.1/callback"),
    );
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: browserChallenge));
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    authenticationChallenges.add({"codex": browserChallenge});
    authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserOpening()});

    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    verifyNever(() => service.retryBrowserAuthentication(pluginId: "codex"));
    expect(
      (cubit.state as PluginManagementReady).authentication,
      PluginAuthenticationPresentationState.browserOpening(pluginId: "codex", challenge: browserChallenge),
    );
    authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserWaiting()});
    expect(
      (cubit.state as PluginManagementReady).authentication,
      PluginAuthenticationPresentationState.browserWaiting(pluginId: "codex", challenge: browserChallenge),
    );
    authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserFinalizing()});
    expect(
      (cubit.state as PluginManagementReady).authentication,
      PluginAuthenticationPresentationState.browserFinalizing(pluginId: "codex", challenge: browserChallenge),
    );

    final launchFailure = PluginAuthenticationBrowserFlowFailed(
      innerError: StateError("synthetic launch failure"),
      stackTrace: StackTrace.current,
      retryableWithActiveListener: true,
    );
    authenticationBrowserStates.add({
      "codex": PluginAuthenticationBrowserRetryableFailure(failure: launchFailure),
    });
    expect(
      (cubit.state as PluginManagementReady).authentication,
      PluginAuthenticationPresentationState.browserLaunchFailed(
        reason: PluginAuthenticationBrowserRetryReason.launchFailed,
        pluginId: "codex",
        challenge: browserChallenge,
      ),
    );
    await cubit.launchAuthenticationBrowser();
    verify(() => service.retryBrowserAuthentication(pluginId: "codex")).called(1);

    authenticationBrowserStates.add({
      "codex": PluginAuthenticationBrowserFatalFailure(
        failure: PluginAuthenticationBrowserFlowFailed(
          innerError: TimeoutException("synthetic timeout"),
          stackTrace: StackTrace.current,
          retryableWithActiveListener: false,
        ),
      ),
    });
    expect(
      (cubit.state as PluginManagementReady).authentication,
      PluginAuthenticationPresentationState.cancelling(pluginId: "codex", challenge: browserChallenge),
    );

    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
    await _settle();
    expect(
      (cubit.state as PluginManagementReady).authentication,
      const PluginAuthenticationPresentationState.succeeded(pluginId: "codex", appliesAfterRestart: false),
    );
  });

  for (final progress in [
    const PluginAuthenticationProgress.completed(),
    const PluginAuthenticationProgress.cancelled(),
    const PluginAuthenticationProgress.failed(message: "Provider rejected authentication"),
  ]) {
    test("active browser login preserves terminal $progress across failed reconnect refresh", () async {
      final browserChallenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://accounts.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1/callback"),
      );
      when(
        () => service.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: browserChallenge));
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();
      authenticationChallenges.add({"codex": browserChallenge});
      authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserWaiting()});
      await cubit.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      final refreshError = ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null);
      snapshots.add(PluginManagementLoadResult.failure(error: refreshError));
      await _settle();

      final failedRefresh = cubit.state as PluginManagementReady;
      expect(failedRefresh.refresh, PluginManagementRefreshState.failed(error: refreshError));
      expect(failedRefresh.authentication, isA<PluginAuthenticationPresentationBrowserWaiting>());

      authenticationTerminal.add((pluginId: "codex", progress: progress));
      snapshots.add(
        PluginManagementLoadResult.supported(
          response: _response.copyWith(snapshotToken: "recovered"),
          refreshError: null,
        ),
      );
      await _settle();

      final recovered = cubit.state as PluginManagementReady;
      expect(recovered.response.snapshotToken, "recovered");
      expect(
        recovered.authentication,
        switch (progress) {
          PluginAuthenticationCompletedProgress() => isA<PluginAuthenticationPresentationSucceeded>(),
          PluginAuthenticationCancelledProgress() => isA<PluginAuthenticationPresentationCancelled>(),
          PluginAuthenticationFailedProgress() => isA<PluginAuthenticationPresentationFailed>(),
          PluginAuthenticationUnknownProgress() => throw StateError("Unexpected test progress"),
        },
      );
    });
  }

  for (final progress in [
    const PluginAuthenticationProgress.completed(),
    const PluginAuthenticationProgress.cancelled(),
  ]) {
    test("terminal $progress can start another login without pressing its sheet action", () async {
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();
      authenticationChallenges.add({
        "one": PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      });

      await cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      authenticationTerminal.add((pluginId: "one", progress: progress));
      await _settle();
      await cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      verify(
        () => service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).called(2);
    });
  }

  test("a retry signs in the same account on the same computer its failed start targeted", () async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    when(
      () => service.startAuthentication(
        pluginId: any(named: "pluginId"),
        target: any(named: "target"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.notFound()),
    );

    await cubit.startAuthentication(
      pluginId: "one",
      target: const PluginAuthenticationTarget.existingAccount(accountId: "work"),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    when(() => service.computer).thenReturn(const OnlyComputer(bridgeId: "other"));
    await cubit.retryAuthentication(pluginId: "one");

    final targets = verify(
      () => service.startAuthentication(
        pluginId: "one",
        target: captureAny(named: "target"),
        computer: any(
          named: "computer",
          that: isA<OnlyComputer>().having((computer) => computer.bridgeId, "bridgeId", "bridge"),
        ),
      ),
    ).captured;
    expect(targets, [
      isA<PluginAuthenticationTargetExistingAccount>().having((target) => target.accountId, "accountId", "work"),
      isA<PluginAuthenticationTargetExistingAccount>().having((target) => target.accountId, "accountId", "work"),
    ]);
  });

  for (final (name, target, sameLogin, shown) in [
    (
      "goes on here",
      const PluginAuthenticationTarget.computer(),
      true,
      isA<PluginAuthenticationPresentationChallenge>(),
    ),
    (
      "for an added account isn't taken for the computer's",
      const PluginAuthenticationTarget.computer(),
      false,
      isA<PluginAuthenticationPresentationFailed>(),
    ),
    (
      "for the computer isn't taken for a new account's",
      const PluginAuthenticationTarget.newAccount(label: null),
      true,
      isA<PluginAuthenticationPresentationFailed>(),
    ),
  ]) {
    test("a sign-in opened elsewhere in the app $name", () async {
      when(() => service.signsInComputer(pluginId: "one")).thenReturn(sameLogin);
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();
      authenticationChallenges.add({
        "one": PluginAuthenticationPastedCodeChallenge(authorizationUri: Uri.parse("https://auth.example")),
      });
      // The service takes one sign-in per harness.
      when(
        () => service.startAuthentication(
          pluginId: any(named: "pluginId"),
          target: any(named: "target"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => PluginAuthenticationStartResult.failed(
          failure: PluginAuthenticationFailure.request(error: ApiError.generic()),
        ),
      );

      await cubit.startAuthentication(
        pluginId: "one",
        target: target,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(
        cubit.state,
        isA<PluginManagementReady>().having(
          (state) => state.authentication,
          "authentication",
          shown,
        ),
      );
    });
  }

  test("shows the login an open sign-in signs in, through a new snapshot", () async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    final start = Completer<PluginAuthenticationStartResult>();
    when(
      () => service.startAuthentication(
        pluginId: any(named: "pluginId"),
        target: any(named: "target"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => start.future);

    unawaited(
      cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.newAccount(label: "Work"),
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
    );
    final targetLabel = isA<PluginManagementReady>().having(
      (state) => state.authenticationTarget,
      "authenticationTarget",
      isA<PluginAuthenticationTargetNewAccount>().having((target) => target.label, "label", "Work"),
    );
    expect(cubit.state, targetLabel);

    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    expect(cubit.state, targetLabel);
    start.complete(
      const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.notFound()),
    );
  });

  test("a failed account removal stays on the harness' action", () async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    when(
      () => service.removeAccount(
        pluginId: "one",
        accountId: "work",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const HarnessAccountRemoveResult.uncertain());

    await cubit.removeAccount(
      pluginId: "one",
      accountId: "work",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    final ready = cubit.state;
    expect(
      ready is PluginManagementReady ? ready.harnessActions["one"] : null,
      isA<PluginManagementActionFailed>().having(
        (failure) => failure.error,
        "error",
        const PluginManagementActionError.uncertain(),
      ),
    );
  });

  test("terminal success after sheet dismissal leaves the next login available", () async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    authenticationChallenges.add({
      "one": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });

    await cubit.startAuthentication(
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    cubit.dismissAuthentication();
    authenticationTerminal.add((pluginId: "one", progress: const PluginAuthenticationProgress.completed()));
    await cubit.startAuthentication(
      pluginId: "one",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    verify(
      () => service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(2);
  });

  for (final progress in [
    const PluginAuthenticationProgress.completed(),
    const PluginAuthenticationProgress.cancelled(),
    const PluginAuthenticationProgress.failed(message: "Login failed"),
  ]) {
    test("terminal $progress releases retry despite stale metadata and failed refresh", () async {
      final plugin = _conflict([]).current;
      final initial = _response.copyWith(plugins: [plugin]);
      snapshots.add(PluginManagementLoadResult.supported(response: initial, refreshError: null));
      await _settle();
      authenticationChallenges.add({
        "one": PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      });
      await cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final stale = initial.copyWith(
        plugins: [plugin.copyWith(authenticationState: PluginAuthenticationState.inProgress)],
      );
      snapshots.add(PluginManagementLoadResult.supported(response: stale, refreshError: null));
      await _settle();
      expect((cubit.state as PluginManagementReady).harnessControlsBlocked(pluginId: "one"), isTrue);
      authenticationTerminal.add((pluginId: "one", progress: progress));
      final refreshError = ApiError.generic();
      snapshots.add(PluginManagementLoadResult.supported(response: stale, refreshError: refreshError));
      await _settle();
      final ready = cubit.state as PluginManagementReady;
      expect(ready.response, same(stale));
      expect(ready.refresh, PluginManagementRefreshState.failed(error: refreshError));
      expect(ready.harnessControlsBlocked(pluginId: "one"), isFalse);
      if (progress is PluginAuthenticationFailedProgress) {
        expect(ready.authentication, isA<PluginAuthenticationPresentationFailed>());
      } else if (progress is PluginAuthenticationCompletedProgress) {
        expect(ready.authentication, isA<PluginAuthenticationPresentationSucceeded>());
      } else {
        expect(ready.authentication, isA<PluginAuthenticationPresentationCancelled>());
      }
      cubit.dismissAuthentication();
      // Admission is not success: a still-busy bridge can reject the retry.
      final conflict = PluginAuthenticationConflict(
        pluginId: "one",
        reasons: const [PluginAuthenticationConflictReason.inFlight],
        current: stale.plugins.single,
      );
      when(
        () => service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => PluginAuthenticationStartResult.failed(
          failure: PluginAuthenticationFailure.conflict(conflict: conflict),
        ),
      );
      await cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      verify(
        () => service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).called(2);
      expect(
        (cubit.state as PluginManagementReady).authentication,
        PluginAuthenticationPresentationState.failed(
          pluginId: "one",
          error: PluginAuthenticationPresentationError.conflict(conflict: conflict),
        ),
      );
      when(
        () => service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.uncertain()),
      );
      await cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(
        (cubit.state as PluginManagementReady).authentication,
        const PluginAuthenticationPresentationState.failed(
          pluginId: "one",
          error: PluginAuthenticationPresentationError.uncertain(),
        ),
      );
    });
  }

  test("authentication maps a thrown browser launch and allows retry", () async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    when(
      () => urlLauncher.launch(any(), mode: any(named: "mode")),
    ).thenThrow(StateError("launcher unavailable"));
    await _settle();
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    await cubit.launchAuthenticationBrowser();

    expect(
      (cubit.state as PluginManagementReady).authentication,
      isA<PluginAuthenticationPresentationBrowserLaunchFailedState>(),
    );

    when(() => urlLauncher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => true);
    await cubit.launchAuthenticationBrowser();

    expect(
      (cubit.state as PluginManagementReady).authentication,
      isA<PluginAuthenticationPresentationChallenge>(),
    );
  });

  group("pasted-code authentication", () {
    final challenge = PluginAuthenticationPastedCodeChallenge(
      authorizationUri: Uri.parse("https://accounts.example/oauth/authorize?state=opaque"),
    );
    PluginAuthenticationPresentationState authentication() => (cubit.state as PluginManagementReady).authentication;

    setUp(() async {
      when(
        () => service.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      authenticationChallenges.add({"codex": challenge});
      await _settle();
      await cubit.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
    });

    test("opens the sign-in page and waits for terminal progress after the bridge accepts a code", () async {
      final submission = Completer<PluginAuthenticationContinuationResult>();
      when(
        () => service.submitAuthenticationCode(pluginId: "codex", code: "opaque#state"),
      ).thenAnswer((_) => submission.future);
      expect(
        authentication(),
        isA<PluginAuthenticationPresentationChallenge>().having(
          (state) => state.challenge,
          "challenge",
          isA<PluginAuthenticationPastedCodePresentation>().having((it) => it.challenge, "challenge", same(challenge)),
        ),
      );

      await cubit.launchAuthenticationBrowser();
      verify(() => urlLauncher.launch(challenge.authorizationUri, mode: any(named: "mode"))).called(1);

      final submitting = cubit.submitAuthenticationCode(code: "opaque#state");
      expect(
        authentication(),
        PluginAuthenticationPresentationState.codeSubmitting(pluginId: "codex", challenge: challenge),
      );
      submission.complete(const PluginAuthenticationContinuationResult.applied());
      await submitting;
      expect(
        authentication(),
        PluginAuthenticationPresentationState.codeSubmitted(pluginId: "codex", challenge: challenge),
      );

      authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
      await _settle();
      expect(
        authentication(),
        const PluginAuthenticationPresentationState.succeeded(pluginId: "codex", appliesAfterRestart: false),
      );
    });

    for (final (result, expected) in [
      (
        const PluginAuthenticationContinuationResult.rejected(
          reason: PluginAuthenticationContinuationRejection.alreadySubmitted,
        ),
        PluginAuthenticationPresentationState.codeSubmitted(pluginId: "codex", challenge: challenge),
      ),
      (
        const PluginAuthenticationContinuationResult.invalidInput(),
        PluginAuthenticationPresentationState.codeRetry(
          pluginId: "codex",
          challenge: challenge,
          reason: PluginAuthenticationCodeRetryReason.invalidCode,
        ),
      ),
      (
        const PluginAuthenticationContinuationResult.uncertain(),
        PluginAuthenticationPresentationState.codeRetry(
          pluginId: "codex",
          challenge: challenge,
          reason: PluginAuthenticationCodeRetryReason.notConfirmed,
        ),
      ),
      (
        PluginAuthenticationContinuationResult.request(error: ApiError.generic()),
        PluginAuthenticationPresentationState.codeRetry(
          pluginId: "codex",
          challenge: challenge,
          reason: PluginAuthenticationCodeRetryReason.notConfirmed,
        ),
      ),
      (
        const PluginAuthenticationContinuationResult.notFound(),
        const PluginAuthenticationPresentationState.failed(
          pluginId: "codex",
          error: PluginAuthenticationPresentationError.notFound(),
        ),
      ),
      (
        const PluginAuthenticationContinuationResult.rejected(
          reason: PluginAuthenticationContinuationRejection.noActive,
        ),
        const PluginAuthenticationPresentationState.failed(
          pluginId: "codex",
          error: PluginAuthenticationPresentationError.uncertain(),
        ),
      ),
    ]) {
      test("maps a ${result.runtimeType} submission", () async {
        when(
          () => service.submitAuthenticationCode(pluginId: "codex", code: "opaque#state"),
        ).thenAnswer((_) async => result);

        await cubit.submitAuthenticationCode(code: "opaque#state");

        expect(authentication(), expected);
        verifyNever(() => service.refresh());
      });
    }

    test("a retry state accepts another code", () async {
      final results = [
        const PluginAuthenticationContinuationResult.invalidInput(),
        const PluginAuthenticationContinuationResult.applied(),
      ];
      when(
        () => service.submitAuthenticationCode(
          pluginId: "codex",
          code: any(named: "code"),
        ),
      ).thenAnswer((_) async => results.removeAt(0));

      await cubit.submitAuthenticationCode(code: "opaque state");
      await cubit.submitAuthenticationCode(code: "opaque#state");

      expect(authentication(), isA<PluginAuthenticationPresentationCodeSubmitted>());
    });

    test("a late submission response cannot overwrite terminal settlement", () async {
      final submission = Completer<PluginAuthenticationContinuationResult>();
      when(
        () => service.submitAuthenticationCode(pluginId: "codex", code: "opaque#state"),
      ).thenAnswer((_) => submission.future);

      final submitting = cubit.submitAuthenticationCode(code: "opaque#state");
      authenticationTerminal.add((
        pluginId: "codex",
        progress: const PluginAuthenticationProgress.failed(message: "Provider rejected authentication"),
      ));
      await _settle();
      submission.complete(const PluginAuthenticationContinuationResult.uncertain());
      await submitting;

      expect(authentication(), isA<PluginAuthenticationPresentationFailed>());
    });
  });

  test("a stale browser failure cannot overwrite terminal settlement", () async {
    final launch = Completer<bool>();
    when(
      () => urlLauncher.launch(any(), mode: any(named: "mode")),
    ).thenAnswer((_) => launch.future);
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _settle();
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final launching = cubit.launchAuthenticationBrowser();
    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
    await _settle();
    launch.complete(false);
    await launching;

    expect(
      (cubit.state as PluginManagementReady).authentication,
      const PluginAuthenticationPresentationState.succeeded(pluginId: "codex", appliesAfterRestart: false),
    );
  });

  test("a browser failure cannot overwrite cancellation", () async {
    final launch = Completer<bool>();
    when(
      () => urlLauncher.launch(any(), mode: any(named: "mode")),
    ).thenAnswer((_) => launch.future);
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _settle();
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final launching = cubit.launchAuthenticationBrowser();
    final cancelling = cubit.cancelAuthentication();
    launch.complete(false);
    await launching;

    expect(
      (cubit.state as PluginManagementReady).authentication,
      isA<PluginAuthenticationPresentationCancelling>(),
    );
    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.cancelled()));
    await cancelling;
  });

  test("a stale same-plugin start response cannot overwrite a newer attempt", () async {
    final first = Completer<PluginAuthenticationStartResult>();
    var call = 0;
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) {
      call++;
      return call == 1
          ? first.future
          : Future.value(
              PluginAuthenticationStartResult.failed(
                failure: PluginAuthenticationFailure.request(error: ApiError.generic()),
              ),
            );
    });
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await _settle();
    final firstStart = cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    authenticationTerminal.add((
      pluginId: "codex",
      progress: const PluginAuthenticationProgress.failed(message: "First attempt failed."),
    ));
    await _settle();
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    first.complete(
      PluginAuthenticationStartResult.challenge(
        challenge: PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://stale.example/device"),
          userCode: "STALE-CODE",
        ),
      ),
    );
    await firstStart;

    expect(
      (cubit.state as PluginManagementReady).authentication,
      isA<PluginAuthenticationPresentationFailed>(),
    );
  });

  test("authentication cancellation waits for terminal progress", () async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _settle();
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    await cubit.cancelAuthentication();
    final cancelling = (cubit.state as PluginManagementReady).authentication;
    expect(
      cancelling,
      isA<PluginAuthenticationPresentationCancelling>(),
    );
    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.cancelled()));
    await _settle();
    expect(
      (cubit.state as PluginManagementReady).authentication,
      const PluginAuthenticationPresentationState.cancelled(pluginId: "codex"),
    );
  });

  test("authentication cancellation blocks re-entry and ignores a stale response", () async {
    final cancel = Completer<PluginAuthenticationCancelResult>();
    when(
      () => service.cancelAuthentication(pluginId: "codex"),
    ).thenAnswer((_) => cancel.future);
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _settle();
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final firstCancel = cubit.cancelAuthentication();
    await cubit.cancelAuthentication();
    verify(() => service.cancelAuthentication(pluginId: "codex")).called(1);
    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.cancelled()));
    await _settle();
    cancel.complete(const PluginAuthenticationCancelResult.failed(failure: PluginAuthenticationFailure.uncertain()));
    await firstCancel;

    expect(
      (cubit.state as PluginManagementReady).authentication,
      const PluginAuthenticationPresentationState.cancelled(pluginId: "codex"),
    );
  });

  test("a cancellation response cannot resurrect state after snapshot reset", () async {
    final cancel = Completer<PluginAuthenticationCancelResult>();
    when(
      () => service.cancelAuthentication(pluginId: "codex"),
    ).thenAnswer((_) => cancel.future);
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _settle();
    await cubit.startAuthentication(
      pluginId: "codex",
      target: const PluginAuthenticationTarget.computer(),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final cancelling = cubit.cancelAuthentication();
    snapshots.add(const PluginManagementLoadResult.loading());
    await _settle();
    cancel.complete(const PluginAuthenticationCancelResult.failed(failure: PluginAuthenticationFailure.uncertain()));
    await cancelling;

    expect(cubit.state, const PluginManagementState.loading());
  });

  test("delegates refresh and retains a published refresh error with the ready snapshot", () async {
    final error = ApiError.dartHttpClient(Exception("offline"));
    snapshots.add(PluginManagementLoadResult.supported(response: _response, refreshError: error));
    await _settle();

    await cubit.refresh();

    verify(() => service.refresh()).called(1);
    expect((cubit.state as PluginManagementReady).response, _response);
    expect(
      (cubit.state as PluginManagementReady).refresh,
      PluginManagementRefreshState.failed(error: error),
    );
  });

  test("dismisses a ready-state refresh error without dropping the snapshot", () async {
    final error = ApiError.dartHttpClient(Exception("offline"));
    snapshots.add(PluginManagementLoadResult.supported(response: _response, refreshError: error));
    await _settle();

    cubit.dismissRefreshError();

    final state = cubit.state as PluginManagementReady;
    expect(state.response, _response);
    expect(state.refresh, const PluginManagementRefreshState.idle());
  });

  test("ignores a late refresh-error dismissal after close", () async {
    final error = ApiError.dartHttpClient(Exception("offline"));
    snapshots.add(PluginManagementLoadResult.supported(response: _response, refreshError: error));
    await _settle();
    await cubit.close();

    expect(cubit.dismissRefreshError, returnsNormally);
  });

  group("actions", () {
    setUp(() async {
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();
    });

    test("constructs every lifecycle command exactly", () async {
      await cubit.enable(pluginId: "one");
      await cubit.disable(pluginId: "two");
      await cubit.restart(pluginId: "three");
      await cubit.refreshSetup(pluginId: "four");

      verify(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: any(named: "computer"),
        ),
      ).called(1);
      verify(
        () => service.command(
          pluginId: "two",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).called(1);
      verify(
        () => service.command(
          pluginId: "three",
          request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).called(1);
      verify(
        () => service.command(
          pluginId: "four",
          request: const PluginLifecycleCommandRequest.refresh(),
          computer: any(named: "computer"),
        ),
      ).called(1);
      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.idle(),
      );
    });

    test("install sends the install command and surfaces streamed progress", () async {
      await cubit.install(pluginId: "one");

      verify(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.install(),
          computer: any(named: "computer"),
        ),
      ).called(1);

      installStates.add(const {
        "one": PluginInstallState.inProgress(
          progress: PluginInstallProgress.downloading(
            percent: 42,
            receivedBytes: null,
            totalBytes: null,
          ),
        ),
      });
      await _settle();
      expect(
        (cubit.state as PluginManagementReady).installs,
        const {
          "one": PluginInstallState.inProgress(
            progress: PluginInstallProgress.downloading(
              percent: 42,
              receivedBytes: null,
              totalBytes: null,
            ),
          ),
        },
      );

      installStates.add(const {});
      await _settle();
      expect((cubit.state as PluginManagementReady).installs, isEmpty);
    });

    test("a cubit created mid-install seeds progress from the service", () async {
      installStates.add(const {
        "one": PluginInstallState.inProgress(
          progress: PluginInstallProgress.verifying(),
        ),
      });
      await _settle();

      // The screen builds a fresh cubit on every visit, so reopening harness
      // settings during an install must not hide it.
      final reopened = PluginManagementCubit(
        service: service,
        urlLauncher: urlLauncher,
        textDrafts: textDraftsForTest(),
      );
      addTearDown(reopened.close);
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();

      expect(
        (reopened.state as PluginManagementReady).installs,
        const {
          "one": PluginInstallState.inProgress(
            progress: PluginInstallProgress.verifying(),
          ),
        },
      );
    });

    test("a recreated flow reattaches to the retained browser listener without restarting it", () async {
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://accounts.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1/callback"),
      );
      authenticationChallenges.add({"one": challenge});
      authenticationBrowserStates.add({"one": const PluginAuthenticationBrowserFinalizing()});
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();

      final reopened = PluginManagementCubit(
        service: service,
        urlLauncher: urlLauncher,
        textDrafts: textDraftsForTest(),
      );
      addTearDown(reopened.close);
      await _settle();

      expect(
        (reopened.state as PluginManagementReady).authentication,
        PluginAuthenticationPresentationState.browserFinalizing(pluginId: "one", challenge: challenge),
      );
      verifyNever(() => service.retryBrowserAuthentication(pluginId: "one"));
    });

    test("retained install failure replays into a recreated flow cubit", () async {
      installStates.add(const {"one": PluginInstallState.failed()});
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();
      final reopened = PluginManagementCubit(
        service: service,
        urlLauncher: urlLauncher,
        textDrafts: textDraftsForTest(),
      );
      addTearDown(reopened.close);
      await _settle();
      expect((reopened.state as PluginManagementReady).installs["one"], const PluginInstallState.failed());
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();
      expect((reopened.state as PluginManagementReady).installs["one"], const PluginInstallState.failed());
      await reopened.enable(pluginId: "two");
      expect((reopened.state as PluginManagementReady).installs["one"], const PluginInstallState.failed());
    });

    test("a loading transition mid-install restores progress with the next snapshot", () async {
      installStates.add(const {
        "one": PluginInstallState.inProgress(
          progress: PluginInstallProgress.downloading(
            percent: 10,
            receivedBytes: null,
            totalBytes: null,
          ),
        ),
      });
      await _settle();

      snapshots.add(const PluginManagementLoadResult.loading());
      await _settle();
      expect(cubit.state, const PluginManagementState.loading());

      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();

      expect(
        (cubit.state as PluginManagementReady).installs,
        const {
          "one": PluginInstallState.inProgress(
            progress: PluginInstallProgress.downloading(
              percent: 10,
              receivedBytes: null,
              totalBytes: null,
            ),
          ),
        },
      );
    });

    test("an equivalent progress map does not emit a new state", () async {
      installStates.add(const {
        "one": PluginInstallState.inProgress(
          progress: PluginInstallProgress.extracting(),
        ),
      });
      await _settle();
      final emitted = <PluginManagementState>[];
      final subscription = cubit.stream.listen(emitted.add);
      addTearDown(subscription.cancel);

      installStates.add(const {
        "one": PluginInstallState.inProgress(
          progress: PluginInstallProgress.extracting(),
        ),
      });
      await _settle();

      expect(emitted, isEmpty);
    });

    test("install progress survives a refreshed snapshot", () async {
      installStates.add(const {
        "one": PluginInstallState.inProgress(
          progress: PluginInstallProgress.extracting(),
        ),
      });
      await _settle();

      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await _settle();

      expect(
        (cubit.state as PluginManagementReady).installs,
        const {
          "one": PluginInstallState.inProgress(
            progress: PluginInstallProgress.extracting(),
          ),
        },
      );
    });

    test("executes service-owned typed timeout plans and keeps clear override separate", () async {
      const applyInput = PluginManagementIdleTimeoutInput.noTimeout();
      const overrideInput = PluginManagementIdleTimeoutInput.custom(input: " 15 ");
      when(
        () => service.planApplyAllIdleTimeout(input: applyInput),
      ).thenReturn(
        const PluginManagementCommandPlan.request(
          request: PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0),
        ),
      );
      when(
        () => service.planSetIdleTimeoutOverride(pluginId: "one", input: overrideInput),
      ).thenReturn(
        const PluginManagementCommandPlan.request(
          request: PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 15),
        ),
      );
      when(
        () => service.planClearIdleTimeoutOverride(pluginId: "one"),
      ).thenReturn(
        const PluginManagementCommandPlan.request(
          request: PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "one"),
        ),
      );

      await cubit.applyIdleTimeoutToAll(
        input: applyInput,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await cubit.setIdleTimeoutOverride(
        pluginId: "one",
        input: overrideInput,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await cubit.clearIdleTimeoutOverride(
        pluginId: "one",
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      verify(() => service.planApplyAllIdleTimeout(input: applyInput)).called(1);
      verify(() => service.planSetIdleTimeoutOverride(pluginId: "one", input: overrideInput)).called(1);
      verify(() => service.planClearIdleTimeoutOverride(pluginId: "one")).called(1);
      verify(
        () => service.updateIdleTimeout(
          request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0),
          computer: any(named: "computer"),
        ),
      ).called(1);
      verify(
        () => service.updateIdleTimeout(
          request: const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 15),
          computer: any(named: "computer"),
        ),
      ).called(1);
      verify(
        () => service.updateIdleTimeout(
          request: const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "one"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("maps invalid timeout plans without dispatching", () async {
      const input = PluginManagementIdleTimeoutInput.custom(input: "not a number");
      when(
        () => service.planApplyAllIdleTimeout(input: input),
      ).thenReturn(const PluginManagementCommandPlan.invalidInput());

      await cubit.applyIdleTimeoutToAll(
        input: input,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(
        (cubit.state as PluginManagementReady).globalAction,
        const PluginManagementActionState.failed(
          target: PluginManagementActionTarget.allHarnesses(),
          error: PluginManagementActionError.invalidIdleTimeout(),
        ),
      );
      verifyNever(
        () => service.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      );
    });

    test("safe conflict requires one explicit force confirmation", () async {
      final conflict = _conflict(const [PluginLifecycleConflictReason.busy]);
      when(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginManagementMutationResult.conflict(conflict: conflict));
      when(
        () => service.assessForce(conflict: conflict, action: PluginManagementForceAction.disable),
      ).thenReturn(
        const PluginManagementForceAssessment.requiresConfirmation(
          request: PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
        ),
      );

      await cubit.disable(pluginId: "one");

      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        PluginManagementActionState.forceConfirmationRequired(
          pluginId: "one",
          action: PluginManagementForceAction.disable,
          conflict: conflict,
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
      );
      verifyNever(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
          computer: any(named: "computer"),
        ),
      );

      await cubit.confirmForce(
        confirmation: _harnessAction<PluginManagementActionForceConfirmationRequired>(cubit: cubit, pluginId: "one"),
      );

      verify(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
          computer: any(named: "computer"),
        ),
      ).called(1);
      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.idle(),
      );
    });

    test("dismissing force confirmation allows another action", () async {
      final conflict = _conflict(const [PluginLifecycleConflictReason.busy]);
      when(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginManagementMutationResult.conflict(conflict: conflict));
      when(
        () => service.assessForce(conflict: conflict, action: PluginManagementForceAction.disable),
      ).thenReturn(
        const PluginManagementForceAssessment.requiresConfirmation(
          request: PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
        ),
      );
      await cubit.disable(pluginId: "one");

      cubit.dismissForceConfirmation(
        confirmation: _harnessAction<PluginManagementActionForceConfirmationRequired>(cubit: cubit, pluginId: "one"),
      );
      await cubit.enable(pluginId: "two");

      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.idle(),
      );
      verify(
        () => service.command(
          pluginId: "two",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("maps a non-forceable conflict to an explicit action error", () async {
      final conflict = _conflict(const [PluginLifecycleConflictReason.unknown]);
      when(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginManagementMutationResult.conflict(conflict: conflict));
      when(
        () => service.assessForce(conflict: conflict, action: PluginManagementForceAction.restart),
      ).thenReturn(const PluginManagementForceAssessment.notForceable());

      await cubit.restart(pluginId: "one");

      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        PluginManagementActionState.failed(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
          error: PluginManagementActionError.conflict(conflict: conflict),
        ),
      );
    });

    test("maps uncertain mutations and dismisses their explicit error", () async {
      when(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const PluginManagementMutationResult.uncertain());

      await cubit.enable(pluginId: "one");
      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.failed(
          target: PluginManagementActionTarget.harness(pluginId: "one"),
          error: PluginManagementActionError.uncertain(),
        ),
      );

      cubit.dismissActionError(
        failure: _harnessAction<PluginManagementActionFailed>(cubit: cubit, pluginId: "one"),
      );
      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.idle(),
      );
    });

    test("preserves an in-flight action across successful and failed refresh publications", () async {
      final command = Completer<PluginManagementMutationResult>();
      when(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => command.future);

      final action = cubit.enable(pluginId: "one");
      const target = PluginManagementActionTarget.harness(pluginId: "one");
      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.inProgress(target: target),
      );

      snapshots.add(
        PluginManagementLoadResult.supported(
          response: _response.copyWith(snapshotToken: "successful-refresh"),
          refreshError: null,
        ),
      );
      await _settle();
      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.inProgress(target: target),
      );

      snapshots.add(
        PluginManagementLoadResult.supported(
          response: _response.copyWith(snapshotToken: "refresh"),
          refreshError: ApiError.generic(),
        ),
      );
      await _settle();
      final refreshed = cubit.state as PluginManagementReady;
      expect(refreshed.actionFor(target: target), const PluginManagementActionState.inProgress(target: target));
      expect(refreshed.refresh, isA<PluginManagementRefreshFailed>());

      command.complete(const PluginManagementMutationResult.success(response: _response));
      await action;
      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        const PluginManagementActionState.idle(),
      );
    });

    test("preserves pending force confirmation across refresh", () async {
      final conflict = _conflict(const [PluginLifecycleConflictReason.inFlight]);
      when(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginManagementMutationResult.conflict(conflict: conflict));
      when(
        () => service.assessForce(conflict: conflict, action: PluginManagementForceAction.restart),
      ).thenReturn(
        const PluginManagementForceAssessment.requiresConfirmation(
          request: PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
        ),
      );
      await cubit.restart(pluginId: "one");
      final pending = (cubit.state as PluginManagementReady).actionFor(
        target: const PluginManagementActionTarget.harness(pluginId: "one"),
      );

      snapshots.add(
        PluginManagementLoadResult.supported(
          response: _response.copyWith(snapshotToken: "refresh"),
          refreshError: null,
        ),
      );
      await _settle();

      expect(
        (cubit.state as PluginManagementReady).actionFor(
          target: const PluginManagementActionTarget.harness(pluginId: "one"),
        ),
        pending,
      );
    });

    for (final reverse in [false, true]) {
      test("independent harness outcomes and duplicate exclusion reversed=$reverse", () async {
        final one = Completer<PluginManagementMutationResult>();
        final two = Completer<PluginManagementMutationResult>();
        when(
          () => service.command(
            pluginId: "one",
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => one.future);
        when(
          () => service.command(
            pluginId: "two",
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => two.future);
        when(() => service.planClearIdleTimeoutOverride(pluginId: "one")).thenReturn(
          const PluginManagementCommandPlan.request(
            request: PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "one"),
          ),
        );
        const input = PluginManagementIdleTimeoutInput.noTimeout();
        when(() => service.planApplyAllIdleTimeout(input: input)).thenReturn(
          const PluginManagementCommandPlan.request(
            request: PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0),
          ),
        );
        final first = cubit.enable(pluginId: "one");
        final second = cubit.disable(pluginId: "two");
        expect((cubit.state as PluginManagementReady).harnessActions.keys, ["one", "two"]);
        for (final duplicate in [
          cubit.enable(pluginId: "one"),
          cubit.disable(pluginId: "one"),
          cubit.restart(pluginId: "one"),
          cubit.install(pluginId: "one"),
          cubit.refreshSetup(pluginId: "one"),
          cubit.clearIdleTimeoutOverride(
            pluginId: "one",
            computer: const OnlyComputer(bridgeId: "bridge"),
          ),
          cubit.applyIdleTimeoutToAll(
            input: input,
            computer: const OnlyComputer(bridgeId: "bridge"),
          ),
          cubit.startAuthentication(
            pluginId: "one",
            target: const PluginAuthenticationTarget.computer(),
            computer: const OnlyComputer(bridgeId: "bridge"),
          ),
        ]) {
          await duplicate;
        }
        verify(
          () => service.command(
            pluginId: "one",
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).called(1);
        verify(
          () => service.command(
            pluginId: "two",
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).called(1);
        verifyNever(
          () => service.updateIdleTimeout(
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        );
        verifyNever(
          () => service.startAuthentication(
            pluginId: "one",
            target: const PluginAuthenticationTarget.computer(),
            computer: any(named: "computer"),
          ),
        );
        final error = ApiError.generic();
        if (reverse) {
          two.complete(PluginManagementMutationResult.failure(error: error));
          await second;
          one.complete(const PluginManagementMutationResult.success(response: _response));
          await first;
        } else {
          one.complete(const PluginManagementMutationResult.success(response: _response));
          await first;
          two.complete(PluginManagementMutationResult.failure(error: error));
          await second;
        }
        final ready = cubit.state as PluginManagementReady;
        expect(ready.harnessActions.keys, ["two"]);
        final failure = _harnessAction<PluginManagementActionFailed>(cubit: cubit, pluginId: "two");
        expect((failure.error as PluginManagementActionRequestError).error, same(error));
        cubit.dismissActionError(failure: failure);
        expect((cubit.state as PluginManagementReady).harnessActions, isEmpty);
      });
    }

    test("global timeout excludes harness commands and overrides until settlement", () async {
      final pending = Completer<PluginManagementMutationResult>();
      const input = PluginManagementIdleTimeoutInput.noTimeout();
      when(() => service.planApplyAllIdleTimeout(input: input)).thenReturn(
        const PluginManagementCommandPlan.request(request: PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0)),
      );
      when(() => service.planClearIdleTimeoutOverride(pluginId: "two")).thenReturn(
        const PluginManagementCommandPlan.request(
          request: PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "two"),
        ),
      );
      when(
        () => service.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => pending.future);
      final global = cubit.applyIdleTimeoutToAll(
        input: input,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await cubit.enable(pluginId: "one");
      await cubit.clearIdleTimeoutOverride(
        pluginId: "two",
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await cubit.applyIdleTimeoutToAll(
        input: input,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      verifyNever(
        () => service.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      );
      verify(
        () => service.updateIdleTimeout(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).called(1);
      pending.complete(const PluginManagementMutationResult.uncertain());
      await global;
      final failure = (cubit.state as PluginManagementReady).globalAction as PluginManagementActionFailed;
      await cubit.enable(pluginId: "one");
      expect((cubit.state as PluginManagementReady).globalAction, same(failure));
      cubit.dismissActionError(failure: failure);
      expect((cubit.state as PluginManagementReady).globalAction, isA<PluginManagementActionIdle>());
    });

    test("two confirmations retain independent authority and stale callbacks cannot authorize a retry", () async {
      for (final pluginId in ["one", "two"]) {
        final base = _conflict(const [PluginLifecycleConflictReason.busy]);
        final conflict = base.copyWith(
          pluginId: pluginId,
          current: base.current.copyWith(
            setup: base.current.setup.copyWith(id: pluginId, displayName: pluginId),
          ),
        );
        when(
          () => service.command(
            pluginId: pluginId,
            request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => PluginManagementMutationResult.conflict(conflict: conflict));
        when(() => service.assessForce(conflict: conflict, action: PluginManagementForceAction.disable)).thenReturn(
          const PluginManagementForceAssessment.requiresConfirmation(
            request: PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
          ),
        );
      }
      const input = PluginManagementIdleTimeoutInput.noTimeout();
      when(() => service.planApplyAllIdleTimeout(input: input))
          .thenReturn(const PluginManagementCommandPlan.invalidInput());
      await cubit.disable(pluginId: "one");
      final first = _harnessAction<PluginManagementActionForceConfirmationRequired>(cubit: cubit, pluginId: "one");
      await cubit.disable(pluginId: "two");
      final second = _harnessAction<PluginManagementActionForceConfirmationRequired>(cubit: cubit, pluginId: "two");
      await cubit.applyIdleTimeoutToAll(
        input: input,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect((cubit.state as PluginManagementReady).globalAction, isA<PluginManagementActionIdle>());
      await cubit.enable(pluginId: "one");
      verifyNever(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: any(named: "computer"),
        ),
      );
      cubit.dismissForceConfirmation(confirmation: first);
      await cubit.disable(pluginId: "one");
      final replacement =
          (cubit.state as PluginManagementReady).harnessActions["one"] ?? fail("no action for plugin one");
      await cubit.confirmForce(confirmation: first);
      cubit.dismissForceConfirmation(confirmation: first);
      expect((cubit.state as PluginManagementReady).harnessActions["one"], same(replacement));
      await cubit.confirmForce(confirmation: second);
      await cubit.confirmForce(confirmation: second);
      verify(
        () => service.command(
          pluginId: "two",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
          computer: any(named: "computer"),
        ),
      ).called(1);
      verifyNever(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
          computer: any(named: "computer"),
        ),
      );
    });

    for (final reset in [
      const PluginManagementLoadResult.loading(),
      const PluginManagementLoadResult.unsupported(),
      PluginManagementLoadResult.failure(error: ApiError.generic()),
      PluginManagementLoadResult.supported(response: _response.copyWith(bridgeId: "replacement"), refreshError: null),
    ]) {
      test("reset ${reset.runtimeType} fences both pending targets and admits fresh attempts", () async {
        final one = Completer<PluginManagementMutationResult>();
        final two = Completer<PluginManagementMutationResult>();
        when(
          () => service.command(
            pluginId: "one",
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => one.future);
        when(
          () => service.command(
            pluginId: "two",
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => two.future);
        final first = cubit.enable(pluginId: "one");
        final second = cubit.enable(pluginId: "two");
        snapshots.add(reset);
        await _settle();
        snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
        await _settle();
        final retry = Completer<PluginManagementMutationResult>();
        when(
          () => service.command(
            pluginId: "one",
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => retry.future);
        final newAttempt = cubit.enable(pluginId: "one");
        final entry = (cubit.state as PluginManagementReady).harnessActions["one"];
        one.complete(const PluginManagementMutationResult.success(response: _response));
        two.complete(const PluginManagementMutationResult.uncertain());
        await Future.wait([first, second]);
        expect((cubit.state as PluginManagementReady).harnessActions.keys, ["one"]);
        expect((cubit.state as PluginManagementReady).harnessActions["one"], same(entry));
        retry.complete(const PluginManagementMutationResult.success(response: _response));
        await newAttempt;
        expect((cubit.state as PluginManagementReady).harnessActions, isEmpty);
      });
    }

    test("active authentication and install reserve only their named harness", () async {
      final auth = Completer<PluginAuthenticationStartResult>();
      when(
        () => service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => auth.future);
      final starting = cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await cubit.enable(pluginId: "one");
      await cubit.enable(pluginId: "two");
      verifyNever(
        () => service.command(
          pluginId: "one",
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      );
      verify(
        () => service.command(
          pluginId: "two",
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).called(1);
      auth.complete(const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.uncertain()));
      await starting;
      installStates.add(const {
        "one": PluginInstallState.inProgress(
          progress: PluginInstallProgress.unknown(),
        ),
      });
      await _settle();
      await cubit.install(pluginId: "one");
      await cubit.enable(pluginId: "one");
      await cubit.enable(pluginId: "two");
      verifyNever(
        () => service.command(
          pluginId: "one",
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      );
      verify(
        () => service.command(
          pluginId: "two",
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("does not emit after closing during an action", () async {
      final command = Completer<PluginManagementMutationResult>();
      when(
        () => service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => command.future);
      final action = cubit.enable(pluginId: "one");

      await cubit.close();
      command.complete(const PluginManagementMutationResult.success(response: _response));

      await expectLater(action, completes);
    });
  });
}

PluginLifecycleConflict _conflict(List<PluginLifecycleConflictReason> reasons) {
  return PluginLifecycleConflict(
    pluginId: "one",
    reasons: reasons,
    current: const PluginManagementMetadata(
      setup: PluginSetupMetadata(
        id: "one",
        displayName: "One",
        state: PluginSetupState.ready,
        runtimeVersion: null,
        newerRuntimeVersion: null,
        actionHint: null,
      ),
      runtimeState: PluginRuntimeState.dormant,
      workState: PluginManagementWorkState.idle,
      installActivity: PluginInstallActivity.idle,
      installProgress: null,
      idleTimeoutMins: 10,
      hasIdleTimeoutOverride: false,
      managementCapabilities: {
        PluginManagementCapability.lifecycle,
        PluginManagementCapability.setupRefresh,
        PluginManagementCapability.idleTimeout,
      },
      mcpScopes: null,
      actionHint: null,
      failureReason: null,
      accountsSupport: null,
      accountDefaultName: null,
      accountRemovalNotice: null,
      computerAccountEmail: null,
    ),
  );
}
