import "dart:async";

import "package:sesori_bridge/src/repositories/bridge_settings.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/mappers/harness_start_blocker_mapper.dart";
import "package:sesori_bridge/src/repositories/models/harness_start_blocker.dart";
import "package:sesori_bridge/src/repositories/plugin_lifecycle_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/plugin_authentication_conflict_exception.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/plugin_management_plugin_not_found_exception.dart";
import "package:sesori_bridge/src/services/plugin_sign_in_target.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared show PluginRuntimeState;
import "package:sesori_shared/sesori_shared.dart" hide PluginRuntimeState;
import "package:test/test.dart";

import "../helpers/plugin_lifecycle_test_support.dart";
import "../helpers/plugin_runtime_test_support.dart";
import "../helpers/test_helpers.dart";

void main() {
  test("publishes each harness's added accounts and clears them again", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);
    expect(service.managementSnapshot.plugins.single.accounts, isEmpty);

    const work = HarnessAccountSummary(id: "work", label: "Work", email: null);
    service.replaceAccounts(
      accountsByPluginId: const {
        "one": [work],
        "other": [HarnessAccountSummary(id: "x", label: "X", email: null)],
      },
      computerAccountEmails: const {"one": "me@example.com"},
    );
    expect(service.managementSnapshot.plugins.single.accounts, const [work]);
    expect(service.managementSnapshot.plugins.single.computerAccountEmail, "me@example.com");

    service.replaceAccounts(accountsByPluginId: const {}, computerAccountEmails: const {});
    expect(service.managementSnapshot.plugins.single.accounts, isEmpty);
    expect(service.managementSnapshot.plugins.single.computerAccountEmail, isNull);
  });

  test("maps authoritative setup without exposing managed install", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {
        PluginControlCapability.setupRefresh,
        PluginControlCapability.install,
      },
      disabledPluginIds: const {},
      setupById: const {
        "one": PluginSetupRuntimeOutdated(
          actionHint: "Update the global runtime.",
          runtimeVersion: "1.0.0",
        ),
      },
    );
    addTearDown(service.dispose);

    final plugin = service.managementSnapshot.plugins.single;
    expect(plugin.setup.state, PluginSetupState.runtimeOutdated);
    expect(plugin.setup.runtimeVersion, "1.0.0");
    expect(plugin.managementCapabilities, {PluginManagementCapability.setupRefresh});

    final newerService = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {
        PluginControlCapability.setupRefresh,
        PluginControlCapability.install,
      },
      disabledPluginIds: const {},
      setupById: const {
        "one": PluginSetupManagedInstallBlockedUnknown(
          actionHint: "The PATH runtime is newer than this bridge.",
          runtimeVersion: "2.0.0",
        ),
      },
    );
    addTearDown(newerService.dispose);

    expect(newerService.managementSnapshot.plugins.single.managementCapabilities, {
      PluginManagementCapability.setupRefresh,
    });
    expect(
      () => newerService.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install()),
      throwsA(isA<PluginManagementConflictException>()),
    );
    expect(repository.installCalls, isZero);
    repository.needsUpgrade = true;
    await newerService.upgradeManagedRuntimes();
    expect(repository.upgradeQueries, ["one"]);
    expect(repository.installCalls, isZero);

    final managedUnknownService = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.setupRefresh, PluginControlCapability.install},
      disabledPluginIds: const {},
      setupById: const {
        "one": PluginSetupUnknown.versioned(actionHint: "Retry managed setup.", runtimeVersion: "1.0.0"),
      },
    );
    addTearDown(managedUnknownService.dispose);
    expect(
      managedUnknownService.managementSnapshot.plugins.single.managementCapabilities,
      {PluginManagementCapability.setupRefresh, PluginManagementCapability.install},
    );
  });

  test("authentication joins, publishes state, reinspects, and starts when ready", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginAuthenticationProgressUpdate>[];
    service.authenticationProgress.listen(progress.add);

    final first = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    final joined = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    expect(service.managementSnapshot.plugins.single.authenticationState, PluginAuthenticationState.inProgress);
    repository.authenticationEvents.add(
      PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    );

    expect(await first, await joined);
    expect(repository.authenticationCalls, 1);
    repository.authenticationEvents.add(const PluginAuthenticationCompleted(suggestedLabel: null));
    await repository.authenticationEvents.close();
    while (progress.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(progress.single.progress, const PluginAuthenticationProgress.completed());
    expect(repository.inspectCalls, 1);
    expect(repository.startCalls, 1);
    expect(service.managementSnapshot.plugins.single.authenticationState, PluginAuthenticationState.idle);
    expect(service.managementSnapshot.plugins.single.setup.state, PluginSetupState.ready);
  });

  test("browser terminal setup reinspection waits for operation stream cleanup", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final terminal = service.authenticationProgress.first;
    final challenge = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    repository.authenticationEvents.add(
      PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://auth.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:9876/"),
      ),
    );
    await challenge;
    repository.authenticationEvents.add(const PluginAuthenticationCompleted(suggestedLabel: null));
    await Future<void>(() {});
    expect(repository.inspectCalls, 0, reason: "terminal event alone must not race plugin cleanup");
    await repository.authenticationEvents.close();
    expect((await terminal).progress, const PluginAuthenticationProgress.completed());
    expect(repository.inspectCalls, 1);
    expect(repository.startCalls, 1);
  });

  test("pasted-code authentication publishes its challenge and forwards the code", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final terminal = service.authenticationProgress.first;
    final challenge = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    repository.authenticationEvents.add(
      PluginAuthenticationPastedCodeChallenge(authorizationUri: Uri.parse("https://auth.example/oauth?state=opaque")),
    );

    expect(
      (await challenge).toJson(),
      const PluginAuthenticationChallengeResponse.pastedCode(
        authorizationUrl: "https://auth.example/oauth?state=opaque",
      ).toJson(),
    );
    await service.submitAuthenticationCode(pluginId: "one", code: "opaque#state");
    expect(repository.authenticationCodes, [(pluginId: "one", generation: 1, code: "opaque#state")]);
    repository.authenticationEvents.add(const PluginAuthenticationCompleted(suggestedLabel: null));
    await repository.authenticationEvents.close();
    expect((await terminal).progress, const PluginAuthenticationProgress.completed());
    expect(repository.startCalls, 1);
  });

  for (final (setupAfter, expected) in [
    (const PluginSetupReady(), const PluginAuthenticationProgress.completed()),
    (
      const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
      const PluginAuthenticationProgress.failed(
        message: "Authentication finished, but the harness still requires setup.",
      ),
    ),
  ]) {
    test("a link sign-in ends with what the setup check says: ${setupAfter.runtimeType}", () async {
      final repository = _CommandLifecycleRepository(
        inspectionResult: setupAfter,
        inspectionGate: null,
        startFailureMessage: null,
      );
      final service = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: const {PluginControlCapability.linkAuthentication},
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
      );
      addTearDown(service.dispose);
      final terminal = service.authenticationProgress.first;
      final challenge = service.authenticate(
        acceptsBrowserReturn: true,
        pluginId: "one",
        target: const PluginSignInTarget.computer(),
      );
      repository.authenticationEvents.add(
        PluginAuthenticationLinkChallenge(
          authorizationUri: Uri.parse("https://auth.example/made-up"),
          matchingCode: "WXYZ-AB2C",
          showsHost: true,
        ),
      );
      expect((await challenge).toJson(), {
        "type": "link",
        "authorizationUrl": "https://auth.example/made-up",
        "matchingCode": "WXYZ-AB2C",
        "showsHost": true,
      });
      repository.authenticationEvents.add(const PluginAuthenticationCompleted(suggestedLabel: null));
      await repository.authenticationEvents.close();
      expect((await terminal).progress, expected);
    });
  }

  test("authentication continuation maps active-generation outcomes and terminal cleanup", () async {
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..authenticationContinuationResult = const PluginRuntimeAuthenticationContinuationConflict(
            reason: PluginRuntimeAuthenticationContinuationConflictReason.wrongKind,
          );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final challenge = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    final redirectUri = Uri.parse("http://127.0.0.1/callback?code=code");

    await expectLater(
      service.submitAuthenticationRedirect(pluginId: "one", redirectUri: redirectUri),
      throwsA(
        isA<PluginAuthenticationContinuationConflictException>().having(
          (error) => error.reason,
          "reason",
          PluginAuthenticationContinuationConflictReason.wrongKind,
        ),
      ),
    );
    repository.authenticationEvents.add(
      PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    );
    await challenge;

    repository.authenticationContinuationResult = const PluginRuntimeAuthenticationContinuationConflict(
      reason: PluginRuntimeAuthenticationContinuationConflictReason.alreadySubmitted,
    );
    await expectLater(
      service.submitAuthenticationRedirect(pluginId: "one", redirectUri: redirectUri),
      throwsA(
        isA<PluginAuthenticationContinuationConflictException>().having(
          (error) => error.reason,
          "reason",
          PluginAuthenticationContinuationConflictReason.alreadySubmitted,
        ),
      ),
    );
    repository.authenticationContinuationResult = const PluginRuntimeAuthenticationContinuationConflict(
      reason: PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration,
    );
    await expectLater(
      service.submitAuthenticationRedirect(pluginId: "one", redirectUri: redirectUri),
      throwsA(
        isA<PluginAuthenticationContinuationConflictException>().having(
          (error) => error.reason,
          "reason",
          PluginAuthenticationContinuationConflictReason.noActive,
        ),
      ),
    );
    repository.authenticationContinuationResult = const PluginRuntimeAuthenticationContinuationApplied();
    await service.submitAuthenticationRedirect(pluginId: "one", redirectUri: redirectUri);
    expect(repository.authenticationRedirects.map((request) => request.generation), everyElement(1));

    repository.authenticationEvents.add(const PluginAuthenticationFailed(message: "done"));
    await repository.authenticationEvents.close();
    while (service.managementSnapshot.plugins.single.authenticationState != PluginAuthenticationState.idle) {
      await Future<void>.delayed(Duration.zero);
    }
    await expectLater(
      service.submitAuthenticationRedirect(pluginId: "one", redirectUri: redirectUri),
      throwsA(
        isA<PluginAuthenticationContinuationConflictException>().having(
          (error) => error.reason,
          "reason",
          PluginAuthenticationContinuationConflictReason.noActive,
        ),
      ),
    );
  });

  test("authentication cancellation aborts upstream and emits cancelled", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginAuthenticationProgressUpdate>[];
    service.authenticationProgress.listen(progress.add);
    final challenge = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    repository.authenticationEvents.add(
      PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    );
    await challenge;

    await service.cancelAuthentication(pluginId: "one");

    expect(repository.authenticationAborted, isTrue);
    expect(repository.inspectCalls, 1, reason: "cancelled operations also refresh setup after settling");
    expect(progress.single.progress, const PluginAuthenticationProgress.cancelled());
    expect(service.managementSnapshot.plugins.single.authenticationState, PluginAuthenticationState.idle);
    await expectLater(
      service.submitAuthenticationRedirect(
        pluginId: "one",
        redirectUri: Uri.parse("http://127.0.0.1/callback?code=late"),
      ),
      throwsA(
        isA<PluginAuthenticationContinuationConflictException>().having(
          (error) => error.reason,
          "reason",
          PluginAuthenticationContinuationConflictReason.noActive,
        ),
      ),
    );
  });

  group("switching a browser sign-in to a code", () {
    late _CommandLifecycleRepository repository;
    late PluginLifecycleService service;
    late List<PluginAuthenticationProgressUpdate> progress;

    setUp(() async {
      repository = _CommandLifecycleRepository(
        inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
        inspectionGate: null,
        startFailureMessage: null,
      );
      service = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: const {PluginControlCapability.authentication},
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
      );
      addTearDown(service.dispose);
      progress = [];
      service.authenticationProgress.listen(progress.add);
      final challenge = service.authenticate(
        pluginId: "one",
        target: const PluginSignInTarget.computer(),
        acceptsBrowserReturn: true,
      );
      repository.authenticationEvents.add(
        PluginAuthenticationBrowserChallenge(
          authorizationUri: Uri.parse("https://auth.example/authorize"),
          expectedCallbackUri: Uri.parse("http://127.0.0.1:1455/auth/callback"),
        ),
      );
      expect(await challenge, isA<PluginAuthenticationBrowserChallengeResponse>());
    });

    test("replaces the attempt without reporting an outcome for it", () async {
      final browserEvents = repository.authenticationEvents;
      repository.authenticationEvents = StreamController();

      final code = service.useAuthenticationCode(pluginId: "one");
      repository.authenticationEvents.add(
        PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      );

      expect(await code, isA<PluginAuthenticationDeviceCodeChallengeResponse>());
      expect(browserEvents.isClosed, isTrue);
      expect(repository.acceptedBrowserReturns, [true, false]);
      expect(progress, isEmpty);
      expect(service.managementSnapshot.plugins.single.authenticationState, PluginAuthenticationState.inProgress);

      // A repeated request, such as after a lost response, keeps the code.
      expect(await service.useAuthenticationCode(pluginId: "one"), same(await code));
      expect(repository.authenticationCalls, 2);

      await service.cancelAuthentication(pluginId: "one");
      expect(progress.single.progress, const PluginAuthenticationProgress.cancelled());
    });

    test("a cancellation meanwhile wins", () async {
      final code = expectLater(
        service.useAuthenticationCode(pluginId: "one"),
        throwsA(isA<PluginAuthenticationConflictException>()),
      );
      await service.cancelAuthentication(pluginId: "one");
      await code;

      expect(repository.authenticationCalls, 1);
      expect(progress.single.progress, const PluginAuthenticationProgress.cancelled());
    });

    test("needs a running sign-in", () async {
      await service.cancelAuthentication(pluginId: "one");

      await expectLater(
        service.useAuthenticationCode(pluginId: "one"),
        throwsA(
          isA<PluginAuthenticationConflictException>().having(
            (error) => error.conflict.reasons,
            "reasons",
            [PluginAuthenticationConflictReason.noActive],
          ),
        ),
      );
    });
  });

  test("authentication cancellation remains cancelled when setup inspection fails", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
      inspectionGate: null,
      startFailureMessage: null,
    )..inspectionError = StateError("inspection failed");
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginAuthenticationProgressUpdate>[];
    service.authenticationProgress.listen(progress.add);
    final started = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );

    final cancelled = service.cancelAuthentication(pluginId: "one");
    await expectLater(started, throwsA(isA<PluginAuthenticationChallengeUnavailableException>()));
    await cancelled;

    expect(repository.authenticationAborted, isTrue);
    expect(progress.single.progress, const PluginAuthenticationProgress.cancelled());
  });

  test("authentication plugin failure message is replaced before wire progress", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginAuthenticationProgressUpdate>[];
    service.authenticationProgress.listen(progress.add);
    final started = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    repository.authenticationEvents
      ..add(
        PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      )
      ..add(const PluginAuthenticationFailed(message: "private workspace policy detail"));
    await started;
    await repository.authenticationEvents.close();
    while (progress.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(
      progress.single.progress,
      const PluginAuthenticationProgress.failed(
        message: "The sign-in didn't work. Try again.",
      ),
    );
  });

  test("an overridden account sign-in tells the user which setting to remove", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginAuthenticationProgressUpdate>[];
    service.authenticationProgress.listen(progress.add);
    final started = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    repository.authenticationEvents
      ..add(PluginAuthenticationPastedCodeChallenge(authorizationUri: Uri.parse("https://auth.example/sign-in")))
      ..add(const PluginAuthenticationAccountOverridden());
    await started;
    await repository.authenticationEvents.close();
    while (progress.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(
      progress.single.progress,
      const PluginAuthenticationProgress.failed(message: PluginLifecycleService.accountOverriddenMessage),
    );
  });

  test("authentication completion fails when authoritative setup stays blocked", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginAuthenticationProgressUpdate>[];
    service.authenticationProgress.listen(progress.add);
    final challenge = service.authenticate(
      acceptsBrowserReturn: false,
      pluginId: "one",
      target: const PluginSignInTarget.computer(),
    );
    repository.authenticationEvents
      ..add(
        PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      )
      ..add(const PluginAuthenticationCompleted(suggestedLabel: null));
    await challenge;
    await repository.authenticationEvents.close();
    while (progress.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(progress.single.progress, isA<PluginAuthenticationFailedProgress>());
    expect(repository.startCalls, 0);
  });

  test("authentication rejects unsupported, unnecessary, and command-conflicting starts", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: Completer<void>(),
      startFailureMessage: null,
    );
    final unsupported = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(unsupported.dispose);
    expect(
      () => unsupported.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: const PluginSignInTarget.computer(),
      ),
      throwsA(
        isA<PluginAuthenticationConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginAuthenticationConflictReason.unsupported],
        ),
      ),
    );

    final ready = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.authentication},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(ready.dispose);
    expect(
      () =>
          ready.authenticate(acceptsBrowserReturn: false, pluginId: "one", target: const PluginSignInTarget.computer()),
      throwsA(
        isA<PluginAuthenticationConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginAuthenticationConflictReason.setupNotRequired],
        ),
      ),
    );

    final inspectionGate = Completer<void>();
    final commandRepository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in."),
      inspectionGate: inspectionGate,
      startFailureMessage: null,
    );
    final commandConflict = _commandService(
      repository: commandRepository,
      settingsRepository: null,
      managementCapabilities: const {
        PluginControlCapability.authentication,
        PluginControlCapability.setupRefresh,
      },
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
    );
    addTearDown(commandConflict.dispose);
    unawaited(commandConflict.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh()));
    await Future<void>.delayed(Duration.zero);
    expect(
      () => commandConflict.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: const PluginSignInTarget.computer(),
      ),
      throwsA(
        isA<PluginAuthenticationConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginAuthenticationConflictReason.inFlight],
        ),
      ),
    );
    inspectionGate.complete();
  });

  group("computer sign-in again", () {
    late _CommandLifecycleRepository repository;

    setUp(() {
      repository = _CommandLifecycleRepository(
        inspectionResult: const PluginSetupReady(),
        inspectionGate: null,
        startFailureMessage: null,
      );
    });

    PluginLifecycleService readyService({required Set<PluginControlCapability> capabilities}) {
      final service = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: capabilities,
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupReady()},
      );
      addTearDown(service.dispose);
      return service;
    }

    Future<PluginAuthenticationProgress> signIn({required PluginLifecycleService service}) async {
      final terminal = service.authenticationProgress.first;
      final challenge = service.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: const PluginSignInTarget.computer(),
      );
      repository.authenticationEvents.add(
        PluginAuthenticationPastedCodeChallenge(authorizationUri: Uri.parse("https://auth.example/oauth")),
      );
      await challenge;
      repository.authenticationEvents.add(const PluginAuthenticationCompleted(suggestedLabel: null));
      await repository.authenticationEvents.close();
      return (await terminal).progress;
    }

    test("a ready harness refuses it without support, and reports no support", () {
      final service = readyService(capabilities: const {PluginControlCapability.authentication});

      expect(
        service.managementSnapshot.plugins.single.managementCapabilities,
        isNot(contains(PluginManagementCapability.signInAgain)),
      );
      expect(
        () => service.authenticate(
          acceptsBrowserReturn: false,
          pluginId: "one",
          target: const PluginSignInTarget.computer(),
        ),
        throwsA(
          isA<PluginAuthenticationConflictException>().having(
            (error) => error.conflict.reasons,
            "reasons",
            [PluginAuthenticationConflictReason.setupNotRequired],
          ),
        ),
      );
      expect(repository.authenticationCalls, 0);
    });

    test("a ready harness with support signs the computer in again, then restarts a running harness", () async {
      final service = readyService(
        capabilities: const {PluginControlCapability.authentication, PluginControlCapability.signInAgain},
      );
      repository.alreadyRunning = true;

      expect(
        service.managementSnapshot.plugins.single.managementCapabilities,
        {PluginManagementCapability.authentication, PluginManagementCapability.signInAgain},
      );
      expect(await signIn(service: service), const PluginAuthenticationProgress.completed());
      expect(repository.authenticationTargets.single, isA<PluginAuthenticationComputerTarget>());
      expect(repository.restartAfterSignInAgainCalls, 1);
    });

    test("a busy harness that keeps its login reports that the new one applies after it restarts", () async {
      final service = readyService(
        capabilities: const {PluginControlCapability.authentication, PluginControlCapability.signInAgain},
      );
      repository
        ..alreadyRunning = true
        ..busy = true;

      expect(
        await signIn(service: service),
        const PluginAuthenticationProgress.completed(appliesAfterRestart: true),
      );
      expect(repository.restartAfterSignInAgainCalls, 1);
    });

    test("a harness that was not running starts on the new login without a restart", () async {
      final service = readyService(
        capabilities: const {PluginControlCapability.authentication, PluginControlCapability.signInAgain},
      );

      expect(await signIn(service: service), const PluginAuthenticationProgress.completed());
      expect(repository.startCalls, 1);
      expect(repository.restartAfterSignInAgainCalls, 0);
    });
  });

  group("account sign-in", () {
    late _CommandLifecycleRepository repository;
    late PluginLifecycleService service;

    setUp(() {
      repository = _CommandLifecycleRepository(
        inspectionResult: const PluginSetupReady(),
        inspectionGate: null,
        startFailureMessage: null,
      );
      service = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: const {PluginControlCapability.authentication, PluginControlCapability.accounts},
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupReady()},
      );
      addTearDown(service.dispose);
    });

    PluginSignInTarget account({
      required String accountId,
      required Future<void> Function({required String? suggestedLabel}) onSignedIn,
    }) => PluginSignInTarget.account(accountId: accountId, onSignedIn: onSignedIn);

    void sendChallenge() => repository.authenticationEvents.add(
      PluginAuthenticationPastedCodeChallenge(authorizationUri: Uri.parse("https://auth.example/oauth")),
    );

    test("tells the plugin the account, adds it on completion, and leaves setup alone", () async {
      final names = <String?>[];
      final terminal = service.authenticationProgress.first;
      final challenge = service.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: account(accountId: "a1", onSignedIn: ({required suggestedLabel}) async => names.add(suggestedLabel)),
      );
      sendChallenge();
      await challenge;
      repository.authenticationEvents.add(const PluginAuthenticationCompleted(suggestedLabel: "me@example.com"));
      await repository.authenticationEvents.close();

      expect((await terminal).progress, const PluginAuthenticationProgress.completed());
      expect(names, ["me@example.com"]);
      expect(repository.authenticationTargets, [
        isA<PluginAuthenticationAccountTarget>().having((target) => target.accountId, "accountId", "a1"),
      ]);
      expect(repository.inspectCalls, 0);
      expect(repository.startCalls, 0);
    });

    test("fails, and has the plugin forget the stored login, when the account can't be added", () async {
      final terminal = service.authenticationProgress.first;
      final challenge = service.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: account(accountId: "a1", onSignedIn: ({required suggestedLabel}) async => throw StateError("disk")),
      );
      sendChallenge();
      await challenge;
      repository.authenticationEvents.add(const PluginAuthenticationCompleted(suggestedLabel: null));
      await repository.authenticationEvents.close();

      expect((await terminal).progress, isA<PluginAuthenticationFailedProgress>());
      expect(repository.forgottenAccounts, ["one/a1"]);
    });

    Matcher inFlightConflict() => throwsA(
      isA<PluginAuthenticationConflictException>().having(
        (error) => error.conflict.reasons,
        "reasons",
        [PluginAuthenticationConflictReason.inFlight],
      ),
    );

    test("refuses to remove an account while it signs in, and removes it otherwise", () async {
      Future<void> noop({required String? suggestedLabel}) async {}
      final deleted = <String>[];
      final challenge = service.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: account(accountId: "a1", onSignedIn: noop),
      );
      sendChallenge();
      await challenge;

      await expectLater(
        service.removeAccount(pluginId: "one", accountId: "a1", deleteRow: () async => deleted.add("a1")),
        inFlightConflict(),
      );
      await service.removeAccount(pluginId: "one", accountId: "a2", deleteRow: () async => deleted.add("a2"));
      await service.removeAccount(pluginId: "unknown", accountId: "a3", deleteRow: () async => deleted.add("a3"));

      expect(repository.forgottenAccounts, ["one/a2"]);
      expect(deleted, ["a2", "a3"]);
    });

    test("refuses to sign in an account until its removal has dropped the row", () async {
      Future<void> noop({required String? suggestedLabel}) async {}
      final gate = Completer<void>();
      repository.forgetGate = gate;
      var rowDeleted = false;
      final removal = service.removeAccount(
        pluginId: "one",
        accountId: "a1",
        deleteRow: () async => rowDeleted = true,
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        () => service.authenticate(
          acceptsBrowserReturn: false,
          pluginId: "one",
          target: account(accountId: "a1", onSignedIn: noop),
        ),
        inFlightConflict(),
      );
      await expectLater(
        service.removeAccount(pluginId: "one", accountId: "a1", deleteRow: () async {}),
        inFlightConflict(),
      );
      gate.complete();
      await removal;

      expect(rowDeleted, isTrue);
      expect(repository.authenticationCalls, 0);
    });

    test("needs the accounts capability and a ready harness", () async {
      Future<void> noop({required String? suggestedLabel}) async {}
      final computerOnly = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: const {PluginControlCapability.authentication},
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupReady()},
      );
      addTearDown(computerOnly.dispose);
      final signedOut = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: const {PluginControlCapability.accounts},
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in.")},
      );
      addTearDown(signedOut.dispose);

      for (final (candidate, reason) in [
        (computerOnly, PluginAuthenticationConflictReason.unsupported),
        (signedOut, PluginAuthenticationConflictReason.setupNotReady),
      ]) {
        expect(
          () => candidate.authenticate(
            acceptsBrowserReturn: false,
            pluginId: "one",
            target: account(accountId: "a1", onSignedIn: noop),
          ),
          throwsA(
            isA<PluginAuthenticationConflictException>().having(
              (error) => error.conflict.reasons,
              "reasons",
              [reason],
            ),
          ),
        );
      }
      expect(repository.authenticationCalls, 0);
    });
  });

  test("rejects duplicate plugin ids during construction", () {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["one"]);
    addTearDown(runtime.dispose);
    const plugin = (
      id: "one",
      displayName: "One",
      activationPolicy: PluginActivationPolicy.onDemand,
      residencyPolicy: PluginResidencyPolicy.transient,
      sessionOptionsScope: PluginSessionOptionsScope.project,
      managementCapabilities: defaultManagementCapabilities,
      supportsPromptAttachments: false,
      namesCommandInvocations: false,
      supportsSideQuestions: false,
      reportsWeeklyAllowance: false,
      supportsCompactionOnRequest: false,
      busyPromptHandling: PluginBusyPromptHandling.steer,
      mcpScopes: noMcpScopes,
      sessionBranching: noSessionBranching,
      accountDefaultName: null,
      accountRemovalNotice: null,
    );

    expect(
      () => _service(
        runtime: runtime,
        plugins: const [plugin, plugin],
        disabledPluginIds: const {},
        setupById: {plugin.id: const PluginSetupReady()},
      ),
      throwsArgumentError,
    );
  });

  test("derives alphabetical eligibility and default from setup", () {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["zeta", "alpha", "beta"]);
    addTearDown(runtime.dispose);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "zeta",
          displayName: "Zeta",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "beta",
          displayName: "Beta",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "alpha",
          displayName: "Alpha",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {"beta", "future-plugin"},
      setupById: const {
        "alpha": PluginSetupReady(),
        "beta": PluginSetupNotInspected(),
        "zeta": PluginSetupRuntimeMissing(actionHint: "Install Zeta."),
      },
    );
    addTearDown(service.dispose);

    final policy = service.startupPolicy;

    expect(policy.eligiblePluginIds, ["alpha", "zeta"]);
    expect(service.compositionView.defaultPluginId, "alpha");
    expect(policy.eagerPluginIds, isEmpty);
    expect(service.compositionView.eligiblePluginIds, ["alpha", "zeta"]);
    expect(service.compositionView.orderedPluginIds, ["alpha", "beta", "zeta"]);
    final sessionOptionsScopeById = service.compositionView.sessionOptionsScopeById;
    expect(sessionOptionsScopeById, const {
      "alpha": PluginSessionOptionsScope.project,
      "beta": PluginSessionOptionsScope.plugin,
      "zeta": PluginSessionOptionsScope.project,
    });
    expect(
      () => sessionOptionsScopeById["alpha"] = PluginSessionOptionsScope.plugin,
      throwsUnsupportedError,
    );
    expect(runtime.snapshot.singleWhere((entry) => entry.pluginId == "beta").state, const PluginRuntimeDisabled());
    expect(runtime.snapshot.singleWhere((entry) => entry.pluginId == "zeta").state, const PluginRuntimeBlocked());
  });

  test("eager plugins activate only when eligible and setup-ready", () {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["wombat", "xenon", "yeti", "zebra"]);
    addTearDown(runtime.dispose);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "zebra",
          displayName: "Zebra",
          activationPolicy: PluginActivationPolicy.eager,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "yeti",
          displayName: "Yeti",
          activationPolicy: PluginActivationPolicy.eager,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "xenon",
          displayName: "Xenon",
          activationPolicy: PluginActivationPolicy.eager,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "wombat",
          displayName: "Wombat",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {"yeti"},
      setupById: const {
        "zebra": PluginSetupReady(),
        "yeti": PluginSetupReady(),
        "xenon": PluginSetupRuntimeMissing(actionHint: "Install Xenon."),
        "wombat": PluginSetupReady(),
      },
    );
    addTearDown(service.dispose);

    final policy = service.startupPolicy;

    expect(policy.eagerPluginIds, ["zebra"]);
  });

  test("prefers OpenCode as the default before falling back to alphabetical setup readiness", () async {
    final opencode = _FakePluginApi(id: "opencode");
    final alpha = _FakePluginApi(id: "alpha");
    final runtime = createTestPluginRuntime(plugins: [alpha, opencode]);
    addTearDown(runtime.dispose);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "alpha",
          displayName: "Alpha",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "opencode",
          displayName: "OpenCode",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {
        "alpha": PluginSetupReady(),
        "opencode": PluginSetupReady(),
      },
    );
    addTearDown(service.dispose);

    await Future<void>.delayed(Duration.zero);

    expect(service.compositionView.defaultPluginId, "opencode");
    expect(
      service.selectableMetadataSnapshot.singleWhere((entry) => entry.isDefault).id,
      "opencode",
    );
  });

  test("falls back to the first setup-ready plugin when OpenCode is unavailable", () {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["opencode", "alpha"]);
    addTearDown(runtime.dispose);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "opencode",
          displayName: "OpenCode",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "alpha",
          displayName: "Alpha",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {
        "opencode": PluginSetupRuntimeMissing(actionHint: "Install OpenCode."),
        "alpha": PluginSetupReady(),
      },
    );
    addTearDown(service.dispose);

    expect(service.compositionView.defaultPluginId, "alpha");
  });

  test("management snapshot reports alphabetical startup setup", () {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["cursor", "opencode"]);
    addTearDown(runtime.dispose);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "opencode",
          displayName: "OpenCode",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "cursor",
          displayName: "Cursor",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {"cursor"},
      setupById: const {
        "cursor": PluginSetupNotInspected(),
        "opencode": PluginSetupAuthenticationRequired.versioned(
          actionHint: "Run opencode auth login.",
          runtimeVersion: "1.18.11",
          newerRuntimeVersion: "1.19.0",
        ),
      },
    );
    addTearDown(service.dispose);

    expect(
      service.managementSnapshot.plugins.map((plugin) => plugin.setup),
      [
        const PluginSetupMetadata(
          id: "cursor",
          displayName: "Cursor",
          state: PluginSetupState.notInspected,
          runtimeVersion: null,
          newerRuntimeVersion: null,
          actionHint: null,
        ),
        const PluginSetupMetadata(
          id: "opencode",
          displayName: "OpenCode",
          state: PluginSetupState.authenticationRequired,
          runtimeVersion: "1.18.11",
          newerRuntimeVersion: "1.19.0",
          actionHint: "Run opencode auth login.",
        ),
      ],
    );
  });

  test("management snapshot reports stable read-only lifecycle and timeout state", () {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["opencode", "alpha", "beta"]);
    addTearDown(runtime.dispose);
    final settingsRepository = createTestBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(
          defaults: PluginLifecycleSettings(idleTimeoutMins: 30),
          settingsByPluginId: {
            "opencode": PluginLifecycleSettings(idleTimeoutMins: 45),
          },
        ),
      ),
    );
    final bridgeIdProvider = FakeBridgeIdProvider();
    final service = PluginLifecycleService(
      lifecycleRepository: PluginLifecycleRepository(runtime: runtime),
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: bridgeIdProvider,
      plugins: const [
        (
          id: "opencode",
          displayName: "OpenCode",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.resident,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "alpha",
          displayName: "Alpha",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "beta",
          displayName: "Beta",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {"beta"},
      setupById: const {
        "opencode": PluginSetupReady(),
        "alpha": PluginSetupRuntimeMissing(actionHint: "Install Alpha."),
        "beta": PluginSetupNotInspected(),
      },
    );
    addTearDown(service.dispose);

    // Lifecycle initialization precedes bridge registration in the runtime;
    // management must fail closed until the authority supplies an identity,
    // then attach that current identity when returning.
    expect(() => service.managementSnapshot, throwsStateError);
    expect(
      () => service.command(
        pluginId: "opencode",
        request: const PluginLifecycleCommandRequest.refresh(),
      ),
      throwsStateError,
    );
    expect(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 60),
      ),
      throwsStateError,
    );
    expect(settingsRepository.currentSettings.plugins.defaults.idleTimeoutMins, 30);
    bridgeIdProvider.id = "br_test1234";
    final response = service.managementSnapshot;

    expect(response.bridgeId, "br_test1234");
    expect(response.defaultPluginId, "opencode");
    expect(response.defaultIdleTimeoutMins, 30);
    expect(response.plugins.map((plugin) => plugin.setup.id), ["alpha", "beta", "opencode"]);
    final alpha = response.plugins[0];
    final beta = response.plugins[1];
    final opencode = response.plugins[2];
    expect(alpha.runtimeState, shared.PluginRuntimeState.blocked);
    expect(alpha.idleTimeoutMins, 30);
    expect(alpha.actionHint, "Install Alpha.");
    expect(beta.runtimeState, shared.PluginRuntimeState.disabled);
    expect(opencode.runtimeState, shared.PluginRuntimeState.dormant);
    // Residency no longer zeroes the reported timeout: the configured value is
    // surfaced so resident plugins that consume it internally show the real knob.
    expect(opencode.idleTimeoutMins, 45);
    expect(opencode.hasIdleTimeoutOverride, isTrue);
    expect(settingsRepository.currentSettings.plugins.idleTimeoutMinsFor(pluginId: "opencode"), 45);
    expect(runtime.activePluginIds, isEmpty);
  });

  test("management snapshot publishes each plugin's declared capabilities", () {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: const {PluginControlCapability.setupRefresh},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });

    expect(
      service.managementSnapshot.plugins.single.managementCapabilities,
      const {PluginManagementCapability.setupRefresh},
    );
  });

  test("management snapshot publishes each plugin's declared MCP scopes", () {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      mcpScopes: const {PluginMcpScopeKind.project, PluginMcpScopeKind.session},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });

    expect(service.managementSnapshot.plugins.single.mcpScopes, const {McpScopeKind.project, McpScopeKind.session});
  });

  for (final (name, capabilities, defaultName, support, wireName) in [
    (
      "supported where it declares accounts",
      {...defaultManagementCapabilities, PluginControlCapability.accounts},
      PluginAccountDefaultName.accountEmail,
      HarnessAccountsSupport.supported,
      HarnessAccountDefaultName.accountEmail,
    ),
    (
      "unavailable on a platform without the accounts capability",
      defaultManagementCapabilities,
      PluginAccountDefaultName.numbered,
      HarnessAccountsSupport.unavailableOnThisPlatform,
      HarnessAccountDefaultName.numbered,
    ),
    ("absent for a plugin without accounts", defaultManagementCapabilities, null, null, null),
  ]) {
    test("management snapshot reports account support $name", () {
      final repository = _CommandLifecycleRepository(
        inspectionResult: const PluginSetupReady(),
        inspectionGate: null,
        startFailureMessage: null,
      );
      final service = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: capabilities,
        accountDefaultName: defaultName,
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupReady()},
      );
      addTearDown(() async {
        await service.dispose();
        await repository.dispose();
      });

      final plugin = service.managementSnapshot.plugins.single;
      expect(plugin.accountsSupport, support);
      expect(plugin.accountDefaultName, wireName);
    });
  }

  for (final (notice, wireNotice) in [
    (PluginAccountRemovalNotice.claudeAiSignInStaysActive, HarnessAccountRemovalNotice.claudeAiSignInStaysActive),
    (null, null),
  ]) {
    test("management snapshot passes on the account removal notice $notice", () {
      final repository = _CommandLifecycleRepository(
        inspectionResult: const PluginSetupReady(),
        inspectionGate: null,
        startFailureMessage: null,
      );
      final service = _commandService(
        repository: repository,
        settingsRepository: null,
        accountDefaultName: PluginAccountDefaultName.numbered,
        accountRemovalNotice: notice,
        disabledPluginIds: const {},
        setupById: const {"one": PluginSetupReady()},
      );
      addTearDown(() async {
        await service.dispose();
        await repository.dispose();
      });

      expect(service.managementSnapshot.plugins.single.accountRemovalNotice, wireNotice);
    });
  }

  test("management snapshot reports no MCP scopes for a harness without MCP", () {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });

    // Empty, not omitted: an omitted field means an older bridge that never said.
    expect(service.managementSnapshot.plugins.single.mcpScopes, isEmpty);
    expect(service.managementSnapshot.plugins.single.toJson()["mcpScopes"], isEmpty);
  });

  test("management snapshot uses the immutable capability registration snapshot", () {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final capabilities = <PluginControlCapability>{PluginControlCapability.setupRefresh};
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: capabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    capabilities
      ..clear()
      ..add(PluginControlCapability.lifecycle);
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });

    expect(
      service.managementSnapshot.plugins.single.managementCapabilities,
      const {PluginManagementCapability.setupRefresh},
    );
  });

  test("reports disabled plugins that cannot be lifecycle-managed", () {
    final disabledPluginIds = PluginLifecycleService.uncontrollableDisabledPluginIds(
      plugins: const [
        (
          id: "external",
          displayName: "External",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.resident,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: {PluginControlCapability.setupRefresh},
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "managed",
          displayName: "Managed",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {"external", "managed", "future-plugin"},
    );

    expect(disabledPluginIds, const {"external"});
  });

  test("management snapshot tokens publish only externally visible changes", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["alpha"]);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "alpha",
          displayName: "Alpha",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"alpha": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });
    final snapshotTokens = <String>[];
    final subscription = service.managementSnapshotTokens.listen(snapshotTokens.add);
    addTearDown(subscription.cancel);

    final initialToken = service.managementSnapshot.snapshotToken;
    expect(initialToken, isNotNull);
    expect(initialToken, hasLength(22));

    runtime.applyAccess(
      entries: const [
        PluginRuntimeAccess(
          pluginId: "alpha",
          gate: PluginRuntimeAccessGate.enabled,
          startAllowed: false,
        ),
      ],
    );
    await Future<void>.delayed(Duration.zero);

    expect(snapshotTokens, hasLength(1));
    expect(service.managementSnapshot.snapshotToken, snapshotTokens.single);
    expect(snapshotTokens.single, isNot(initialToken));
    expect(service.managementSnapshot.plugins.single.runtimeState, shared.PluginRuntimeState.blocked);

    runtime.applyAccess(
      entries: const [
        PluginRuntimeAccess(
          pluginId: "alpha",
          gate: PluginRuntimeAccessGate.enabled,
          startAllowed: false,
        ),
      ],
    );
    await Future<void>.delayed(Duration.zero);

    expect(snapshotTokens, hasLength(1));
  });

  test("management tokens do not strand transient or unrelated plugin changes", () async {
    final alpha = _FakePluginApi(id: "alpha");
    final beta = _FakePluginApi(id: "beta");
    final runtime = createTestPluginRuntime(plugins: [alpha, beta]);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "alpha",
          displayName: "Alpha",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "beta",
          displayName: "Beta",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"alpha": PluginSetupReady(), "beta": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });
    final snapshotTokens = <String>[];
    final subscription = service.managementSnapshotTokens.listen(snapshotTokens.add);
    addTearDown(subscription.cancel);
    final initialToken = service.managementSnapshot.snapshotToken;
    await Future<void>.delayed(Duration.zero);

    runtime.emitRuntimeState(
      pluginId: "alpha",
      state: const PluginRuntimeStarting(),
      transition: PluginRuntimeTransition.starting,
    );

    expect(service.managementSnapshot.plugins.first.runtimeState, shared.PluginRuntimeState.starting);
    expect(snapshotTokens, hasLength(1));
    expect(service.managementSnapshot.snapshotToken, snapshotTokens.last);

    runtime.emitRuntimeState(pluginId: "beta", state: const PluginRuntimeDegraded(actionHint: null));

    expect(service.managementSnapshot.plugins.last.runtimeState, shared.PluginRuntimeState.degraded);
    expect(snapshotTokens, hasLength(2));
    expect(service.managementSnapshot.snapshotToken, snapshotTokens.last);

    runtime.emitRuntimeState(pluginId: "alpha", state: const PluginRuntimeActive());

    expect(service.managementSnapshot.plugins.first.runtimeState, shared.PluginRuntimeState.active);
    expect(snapshotTokens, hasLength(3));
    expect(service.managementSnapshot.snapshotToken, snapshotTokens.last);
    expect({initialToken, ...snapshotTokens}, hasLength(4));
  });

  test("unsupported per-plugin timeout updates fail before settings or runtime effects", () async {
    final repository = _IdleLifecycleRepository();
    final settingsRepository = _MutableBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(
          settingsByPluginId: {
            "one": PluginLifecycleSettings(idleTimeoutMins: 15),
          },
        ),
      ),
    );
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final service = _singleIdleService(
      lifecycleRepository: repository,
      settingsRepository: settingsRepository,
      timerScheduler: timerScheduler,
      residencyPolicy: PluginResidencyPolicy.transient,
      managementCapabilities: const {PluginControlCapability.setupRefresh},
    );
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });
    final unsupportedConflict = isA<PluginManagementConflictException>()
        .having((error) => error.conflict.pluginId, "pluginId", "one")
        .having(
          (error) => error.conflict.reasons,
          "reasons",
          const [PluginLifecycleConflictReason.unsupported],
        );

    for (final request in const <PluginIdleTimeoutUpdateRequest>[
      PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 45),
      PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "one"),
    ]) {
      await expectLater(
        Future<PluginManagementResponse>.sync(
          () => service.updateIdleTimeout(request: request),
        ),
        throwsA(unsupportedConflict),
      );
    }

    expect(settingsRepository.loadCalls, isZero);
    expect(settingsRepository.settings.plugins.settingsByPluginId["one"]?.idleTimeoutMins, 15);
    expect(timerScheduler.timers, isEmpty);
    expect(repository.stopCalls, isZero);
  });

  test("apply-all updates the default and clears only timeout-capable overrides", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["managed", "external"]);
    final settingsRepository = _MutableBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(
          defaults: PluginLifecycleSettings(idleTimeoutMins: 10),
          settingsByPluginId: {
            "managed": PluginLifecycleSettings(idleTimeoutMins: 20),
            "external": PluginLifecycleSettings(idleTimeoutMins: 25),
          },
        ),
      ),
    );
    final service = PluginLifecycleService(
      lifecycleRepository: PluginLifecycleRepository(runtime: runtime),
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "managed",
          displayName: "Managed",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: {PluginControlCapability.idleTimeout},
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "external",
          displayName: "External",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: {PluginControlCapability.setupRefresh},
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {
        "managed": PluginSetupReady(),
        "external": PluginSetupReady(),
      },
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });

    final response = await service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 30),
    );
    final responseById = {for (final plugin in response.plugins) plugin.setup.id: plugin};

    expect(response.defaultIdleTimeoutMins, 30);
    expect(settingsRepository.settings.plugins.defaults.idleTimeoutMins, 30);
    expect(settingsRepository.settings.plugins.settingsByPluginId, isNot(contains("managed")));
    expect(settingsRepository.settings.plugins.settingsByPluginId["external"]?.idleTimeoutMins, 25);
    expect(responseById["managed"]?.idleTimeoutMins, 30);
    expect(responseById["managed"]?.hasIdleTimeoutOverride, isFalse);
    expect(responseById["external"]?.idleTimeoutMins, 25);
    expect(responseById["external"]?.hasIdleTimeoutOverride, isTrue);
  });

  group("a harness still being checked when the bridge goes online", () {
    late Completer<PluginSetupStatus> gate;
    late PluginRuntime runtime;
    late PluginLifecycleRepository repository;
    late PluginLifecycleService service;

    Future<Map<String, PluginSetupStatus>> inspectAtStart({required Duration onlineAfter, Future<void>? aborted}) =>
        repository.inspectAtStart(
          pluginIds: const {"quick", "slow"},
          onlineAfter: onlineAfter,
          aborted: aborted ?? Completer<void>().future,
        );

    Future<void> start({String preferredId = "slow", String slowName = "slow"}) async {
      service = PluginLifecycleService(
        lifecycleRepository: repository,
        preferredDefaultPluginId: preferredId,
        bridgeSettingsRepository: createTestBridgeSettingsRepository(),
        idleTimerScheduler: const PluginIdleTimerScheduler(),
        bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
        plugins: [
          for (final id in const ["quick", "slow"])
            (
              id: id,
              displayName: id == "slow" ? slowName : id,
              activationPolicy: PluginActivationPolicy.onDemand,
              residencyPolicy: PluginResidencyPolicy.transient,
              sessionOptionsScope: PluginSessionOptionsScope.project,
              managementCapabilities: defaultManagementCapabilities,
              supportsPromptAttachments: false,
              namesCommandInvocations: false,
              supportsSideQuestions: false,
              reportsWeeklyAllowance: false,
              supportsCompactionOnRequest: false,
              busyPromptHandling: PluginBusyPromptHandling.steer,
              mcpScopes: noMcpScopes,
              sessionBranching: noSessionBranching,
              accountDefaultName: null,
              accountRemovalNotice: null,
            ),
        ],
        disabledPluginIds: const {},
        setupById: await inspectAtStart(onlineAfter: const Duration(milliseconds: 20)),
      );
      addTearDown(service.dispose);
    }

    PluginSetupState slowSetup() =>
        service.managementSnapshot.plugins.singleWhere((plugin) => plugin.setup.id == "slow").setup.state;

    setUp(() {
      gate = Completer();
      runtime = createRegisteredTestPluginRuntime(pluginIds: const ["quick", "slow"], setupGates: {"slow": gate});
      repository = PluginLifecycleRepository(runtime: runtime);
      addTearDown(runtime.dispose);
    });

    test("waits for every check that is quick enough", () async {
      gate.complete(const PluginSetupReady());

      final setup = await inspectAtStart(onlineAfter: const Duration(minutes: 1));

      expect(setup, {"quick": isA<PluginSetupReady>(), "slow": isA<PluginSetupReady>()});
    });

    test("stops waiting when the start is aborted", () async {
      final setup = await inspectAtStart(onlineAfter: const Duration(minutes: 1), aborted: Future<void>.value());

      expect(setup["slow"], isA<PluginSetupNotInspected>());
    });

    test("stays the default and is listed, with the others usable", () async {
      await start();

      expect(slowSetup(), PluginSetupState.notInspected);
      expect(service.managementSnapshot.plugins.singleWhere((plugin) => plugin.setup.id == "slow").actionHint, isNull);
      expect(service.startBlocker(pluginId: "slow"), HarnessStartBlocker.checking);
      expect(HarnessStartBlocker.checking.toUnavailableReason(), SesoriHarnessUnavailableReason.checking);
      expect(service.startBlocker(pluginId: "quick"), isNull);
      expect(service.compositionView.defaultPluginId, "slow");
      final slow = service.selectableMetadataSnapshot.singleWhere((plugin) => plugin.id == "slow");
      expect(slow.isDefault, isTrue);
      expect(slow.actionHint, "Sesori is still checking this harness.");
    });

    test("stays the default as the first by name, when the preferred one is missing", () async {
      await start(preferredId: legacyMissingPluginId, slowName: "a slow one");

      expect(service.compositionView.defaultPluginId, "slow");
      gate.complete(const PluginSetupReady());
      await _waitUntil(() => slowSetup() == PluginSetupState.ready);
      expect(service.compositionView.defaultPluginId, "slow");
    });

    test("becomes ready by itself once its check passes", () async {
      await start();
      expect(await service.readyPluginIds.first, ["quick"]);

      gate.complete(const PluginSetupReady());

      await expectLater(service.readyPluginIds, emitsThrough(["quick", "slow"]));
      expect(slowSetup(), PluginSetupState.ready);
      expect(service.startBlocker(pluginId: "slow"), isNull);
    });

    test("shows why once its check fails, and is no longer the default", () async {
      await start();

      gate.complete(const PluginSetupRuntimeMissing(actionHint: "Install it."));

      await _waitUntil(() => slowSetup() == PluginSetupState.runtimeMissing);
      expect(service.startBlocker(pluginId: "slow"), HarnessStartBlocker.notInstalled);
      expect(service.compositionView.defaultPluginId, "quick");
    });

    test("stays off when it was turned off during its check", () async {
      await start();
      await service.command(
        pluginId: "slow",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
      );

      gate.complete(const PluginSetupReady());
      await pumpEventQueue();

      expect(service.startBlocker(pluginId: "slow"), HarnessStartBlocker.turnedOff);
      expect(await service.readyPluginIds.first, ["quick"]);
    });
  });

  test("named refresh commands overlap and join only their own slot", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["one", "two"]);
    final gateOne = Completer<void>();
    final gateTwo = Completer<void>();
    final gates = {"one": gateOne, "two": gateTwo};
    final repository = _GatedInspectionRepository(runtime: runtime, gates: gates);
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: [
        for (final id in gates.keys)
          (
            id: id,
            displayName: id,
            activationPolicy: PluginActivationPolicy.onDemand,
            residencyPolicy: PluginResidencyPolicy.transient,
            sessionOptionsScope: PluginSessionOptionsScope.project,
            managementCapabilities: defaultManagementCapabilities,
            supportsPromptAttachments: false,
            namesCommandInvocations: false,
            supportsSideQuestions: false,
            reportsWeeklyAllowance: false,
            supportsCompactionOnRequest: false,
            busyPromptHandling: PluginBusyPromptHandling.steer,
            mcpScopes: noMcpScopes,
            sessionBranching: noSessionBranching,
            accountDefaultName: null,
            accountRemovalNotice: null,
          ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupNotInspected(), "two": PluginSetupNotInspected()},
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });
    final one = service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh());
    final two = service.command(pluginId: "two", request: const PluginLifecycleCommandRequest.refresh());
    final joined = service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh());
    expect(joined, same(one));
    await _waitUntil(() => repository.inspected.length == 2);
    expect(repository.inspected, ["one", "two"]);
    expect(
      () => service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
      ),
      throwsA(isA<PluginManagementConflictException>()),
    );
    gateTwo.complete();
    final second = await two;
    expect(
      second.plugins.singleWhere((plugin) => plugin.setup.id == "two").setup.state,
      PluginSetupState.ready,
    );
    expect(
      () => service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.enable()),
      throwsA(isA<PluginManagementConflictException>()),
    );
    gateOne.complete();
    await one;
    expect(service.managementSnapshot.plugins.every((plugin) => plugin.runtimeState.isEnabled), isTrue);
  });

  test("idle timeout writes serialize and preserve unknown plugin settings", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final saveGate = Completer<void>();
    final settingsRepository = _MutableBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(
          settingsByPluginId: {
            "one": PluginLifecycleSettings(
              idleTimeoutMins: 5,
              additionalProperties: {"futureOption": "registered-kept"},
            ),
            "future-plugin": PluginLifecycleSettings(
              idleTimeoutMins: 7,
              additionalProperties: {"futureOption": "unknown-kept"},
            ),
          },
        ),
      ),
    )..saveGate = saveGate;
    final service = _singleIdleService(
      lifecycleRepository: repository,
      settingsRepository: settingsRepository,
      timerScheduler: _ControllablePluginIdleTimerScheduler(),
      residencyPolicy: PluginResidencyPolicy.transient,
    );
    addTearDown(service.dispose);
    final snapshotTokens = <String>[];
    final subscription = service.managementSnapshotTokens.listen(snapshotTokens.add);
    addTearDown(subscription.cancel);

    final applyAll = service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 30),
    );
    await settingsRepository.saveStarted.future;
    final setOverride = service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: -1),
    );
    await Future<void>.delayed(Duration.zero);

    expect(settingsRepository.loadCalls, 1);
    saveGate.complete();
    final responses = await Future.wait([applyAll, setOverride]);

    expect(responses.first.defaultIdleTimeoutMins, 30);
    expect(responses.first.plugins.single.hasIdleTimeoutOverride, isFalse);
    expect(responses.last.plugins.single.idleTimeoutMins, -1);
    expect(responses.last.plugins.single.hasIdleTimeoutOverride, isTrue);
    expect(settingsRepository.loadCalls, 2);
    expect(settingsRepository.settings.plugins.settingsByPluginId["one"]?.idleTimeoutMins, -1);
    expect(settingsRepository.settings.plugins.toJson()["future-plugin"], {
      "futureOption": "unknown-kept",
      "idleTimeoutMins": 7,
    });
    expect(snapshotTokens, hasLength(2));
    expect(service.managementSnapshot.snapshotToken, snapshotTokens.last);
    expect(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "missing"),
      ),
      throwsA(isA<PluginManagementPluginNotFoundException>()),
    );
  });

  test("queued idle timeout writes fail closed after bridge identity is revoked", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final saveGate = Completer<void>();
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings())..saveGate = saveGate;
    final bridgeIdProvider = FakeBridgeIdProvider("br_test1234");
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: bridgeIdProvider,
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    final active = service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 30),
    );
    await settingsRepository.saveStarted.future;
    final queued = service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 45),
    );
    bridgeIdProvider.id = null;
    final activeExpectation = expectLater(active, throwsA(isA<PluginManagementMutationOutcomeUncertainException>()));
    final queuedExpectation = expectLater(queued, throwsStateError);
    saveGate.complete();

    await Future.wait([activeExpectation, queuedExpectation]);
    expect(settingsRepository.loadCalls, 1);
    expect(settingsRepository.settings.plugins.defaults.idleTimeoutMins, 30);
    expect(settingsRepository.settings.plugins.settingsByPluginId, isEmpty);
  });

  test("successful timeout writes resync live timers while failed writes change nothing", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings());
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final service = _singleIdleService(
      lifecycleRepository: repository,
      settingsRepository: settingsRepository,
      timerScheduler: timerScheduler,
      residencyPolicy: PluginResidencyPolicy.transient,
    );
    addTearDown(service.dispose);
    repository.publish(workState: PluginWorkState.idle, leaseCount: 0);
    await _waitFor(() => timerScheduler.timers.length == 1);
    final initialTimer = timerScheduler.timers.single;
    final snapshotTokens = <String>[];
    final subscription = service.managementSnapshotTokens.listen(snapshotTokens.add);
    addTearDown(subscription.cancel);

    final response = await service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 25),
    );

    expect(initialTimer.isActive, isFalse);
    expect(timerScheduler.timers.last.duration, const Duration(minutes: 25));
    expect(timerScheduler.timers.last.isActive, isTrue);
    expect(response.plugins.single.idleTimeoutMins, 25);
    expect(snapshotTokens, hasLength(1));

    final cleared = await service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "one"),
    );

    expect(timerScheduler.timers[1].isActive, isFalse);
    expect(timerScheduler.timers.last.duration, const Duration(minutes: defaultPluginIdleTimeoutMins));
    expect(timerScheduler.timers.last.isActive, isTrue);
    expect(cleared.plugins.single.idleTimeoutMins, defaultPluginIdleTimeoutMins);
    expect(cleared.plugins.single.hasIdleTimeoutOverride, isFalse);
    expect(snapshotTokens, hasLength(2));
    final successfulToken = cleared.snapshotToken;

    settingsRepository.saveError = StateError("disk full");
    await expectLater(
      service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 40),
      ),
      throwsA(isA<StateError>()),
    );

    expect(
      settingsRepository.settings.plugins.idleTimeoutMinsFor(pluginId: "one"),
      defaultPluginIdleTimeoutMins,
    );
    expect(timerScheduler.timers, hasLength(3));
    expect(timerScheduler.timers.last.isActive, isTrue);
    expect(service.managementSnapshot.snapshotToken, successfulToken);
    expect(service.managementSnapshot.plugins.single.idleTimeoutMins, defaultPluginIdleTimeoutMins);
    expect(snapshotTokens, hasLength(2));

    settingsRepository.saveError = null;
    final recovered = await service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 15),
    );

    expect(recovered.plugins.single.idleTimeoutMins, 15);
    expect(timerScheduler.timers, hasLength(4));
    expect(timerScheduler.timers.last.duration, const Duration(minutes: 15));
    expect(snapshotTokens, hasLength(3));
  });

  test("resident plugins persist timeout edits and report the configured value", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final settingsRepository = _MutableBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(
          settingsByPluginId: {
            "one": PluginLifecycleSettings(idleTimeoutMins: 45),
          },
        ),
      ),
    );
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final service = _singleIdleService(
      lifecycleRepository: repository,
      settingsRepository: settingsRepository,
      timerScheduler: timerScheduler,
      residencyPolicy: PluginResidencyPolicy.resident,
    );
    addTearDown(service.dispose);
    repository.publish(workState: PluginWorkState.idle, leaseCount: 0);

    final response = await service.updateIdleTimeout(
      request: const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 20),
    );

    expect(settingsRepository.settings.plugins.settingsByPluginId["one"]?.idleTimeoutMins, 20);
    // The configured value is reported (a resident plugin may consume it for
    // internal reclamation via PluginHost.pluginIdleTimeout); only the
    // whole-plugin suspension timer stays disarmed.
    expect(response.plugins.single.idleTimeoutMins, 20);
    expect(response.plugins.single.hasIdleTimeoutOverride, isTrue);
    expect(timerScheduler.timers, isEmpty);
  });

  test("idle suspension requires lifecycle and idle-timeout capabilities", () async {
    final repository = _IdleLifecycleRepository();
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings());
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final service = _singleIdleService(
      lifecycleRepository: repository,
      settingsRepository: settingsRepository,
      timerScheduler: timerScheduler,
      residencyPolicy: PluginResidencyPolicy.transient,
      managementCapabilities: const {PluginControlCapability.setupRefresh},
    );
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });

    repository.publish(workState: PluginWorkState.idle, leaseCount: 0);

    expect(timerScheduler.timers, isEmpty);
    expect(repository.stopCalls, isZero);
  });

  test("unsupported lifecycle commands fail before runtime or settings effects", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings());
    final service = _commandService(
      repository: repository,
      settingsRepository: settingsRepository,
      managementCapabilities: const {PluginControlCapability.setupRefresh},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });
    final unsupportedConflict = isA<PluginManagementConflictException>().having(
      (error) => error.conflict.reasons,
      "reasons",
      const [PluginLifecycleConflictReason.unsupported],
    );

    for (final request in const <PluginLifecycleCommandRequest>[
      PluginLifecycleCommandRequest.enable(),
      PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
      PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
    ]) {
      await expectLater(
        Future<PluginManagementResponse>.sync(
          () => service.command(pluginId: "one", request: request),
        ),
        throwsA(unsupportedConflict),
      );
    }

    expect(repository.inspectCalls, isZero);
    expect(repository.startCalls, isZero);
    expect(repository.restartCalls, isZero);
    expect(repository.prepareDisableCalls, isZero);
    expect(repository.snapshot.single.state, const PluginRuntimeDormant());
    expect(settingsRepository.loadCalls, isZero);
    expect(settingsRepository.settings, const BridgeSettings());
  });

  test("setup refresh remains allowed without lifecycle capability", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings());
    final service = _commandService(
      repository: repository,
      settingsRepository: settingsRepository,
      managementCapabilities: const {PluginControlCapability.setupRefresh},
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: "Install")},
    );
    addTearDown(() async {
      await service.dispose();
      await repository.dispose();
    });

    final response = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.refresh(),
    );

    expect(repository.inspectCalls, 1);
    expect(repository.startCalls, isZero);
    expect(repository.restartCalls, isZero);
    expect(repository.prepareDisableCalls, isZero);
    expect(settingsRepository.loadCalls, isZero);
    expect(response.plugins.single.setup.state, PluginSetupState.ready);
  });

  test("disable commits durable eligibility and equal commands join", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["one"]);
    final saveGate = Completer<void>();
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings())..saveGate = saveGate;
    final service = PluginLifecycleService(
      lifecycleRepository: PluginLifecycleRepository(runtime: runtime),
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });
    const request = PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe);
    final initialToken = service.managementSnapshot.snapshotToken;

    final first = service.command(pluginId: "one", request: request);
    await settingsRepository.saveStarted.future;
    final joined = service.command(pluginId: "one", request: request);

    expect(settingsRepository.loadCalls, 1);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.stopping);
    expect(service.managementSnapshot.snapshotToken, isNot(initialToken));
    expect(service.managementSnapshot.plugins.single.runtimeState, shared.PluginRuntimeState.stopping);
    saveGate.complete();
    final responses = await Future.wait([first, joined]);

    expect(responses[0], responses[1]);
    expect(responses.last.defaultPluginId, isNull);
    expect(responses.last.plugins.single.runtimeState, shared.PluginRuntimeState.disabled);
    expect(settingsRepository.settings.plugins.isDisabled(pluginId: "one"), isTrue);
    expect(runtime.snapshot.single.state, const PluginRuntimeDisabled());
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
    expect(service.compositionView.eligiblePluginIds, isEmpty);
  });

  test("a different disable mode conflicts while a command is active", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["one"]);
    final saveGate = Completer<void>();
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings())..saveGate = saveGate;
    final service = PluginLifecycleService(
      lifecycleRepository: PluginLifecycleRepository(runtime: runtime),
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });
    final safe = service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
    );
    await settingsRepository.saveStarted.future;

    expect(
      () => service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
      ),
      throwsA(
        isA<PluginManagementConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginLifecycleConflictReason.transitioning],
        ),
      ),
    );

    saveGate.complete();
    await safe;
  });

  test("command completion marks identity loss after dispatch as uncertain without hanging", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["one"]);
    final saveGate = Completer<void>();
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings())..saveGate = saveGate;
    final bridgeIdProvider = FakeBridgeIdProvider("br_test1234");
    final service = PluginLifecycleService(
      lifecycleRepository: PluginLifecycleRepository(runtime: runtime),
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: bridgeIdProvider,
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });

    final response = service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
    );
    await settingsRepository.saveStarted.future;
    bridgeIdProvider.id = null;
    saveGate.complete();

    await expectLater(response, throwsA(isA<PluginManagementMutationOutcomeUncertainException>()));
  });

  test("failed disable persistence rolls runtime access back and allows retry", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["one"]);
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings())
      ..saveError = StateError("disk full");
    final service = PluginLifecycleService(
      lifecycleRepository: PluginLifecycleRepository(runtime: runtime),
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(() async {
      await service.dispose();
      await runtime.dispose();
    });
    const request = PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force);

    await expectLater(
      service.command(pluginId: "one", request: request),
      throwsA(isA<PluginManagementCommandFailedException>()),
    );

    expect(settingsRepository.settings.plugins.isDisabled(pluginId: "one"), isFalse);
    expect(runtime.snapshot.single.state, const PluginRuntimeDormant());
    expect(runtime.snapshot.single.accessGate != PluginRuntimeAccessGate.disabled, isTrue);
    expect(runtime.snapshot.single.transition, PluginRuntimeTransition.none);
    expect(service.compositionView.eligiblePluginIds, ["one"]);
    expect(service.managementSnapshot.plugins.single.runtimeState, shared.PluginRuntimeState.dormant);

    settingsRepository.saveError = null;
    final recovered = await service.command(pluginId: "one", request: request);

    expect(recovered.plugins.single.runtimeState, shared.PluginRuntimeState.disabled);
  });

  test("failed runtime commit retains durable disabled eligibility", () async {
    final repository = _CommitFailingDisableLifecycleRepository();
    addTearDown(repository.dispose);
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings());
    final service = _singleIdleService(
      lifecycleRepository: repository,
      settingsRepository: settingsRepository,
      timerScheduler: _ControllablePluginIdleTimerScheduler(),
      residencyPolicy: PluginResidencyPolicy.transient,
    );
    addTearDown(service.dispose);

    await expectLater(
      service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
      ),
      throwsA(isA<PluginManagementCommandFailedException>()),
    );

    expect(settingsRepository.settings.plugins.isDisabled(pluginId: "one"), isTrue);
    expect(repository.rollbackCalls, isZero);
    expect(repository.snapshot.single.accessGate, PluginRuntimeAccessGate.disabled);
    expect(repository.snapshot.single.transition, PluginRuntimeTransition.none);
    expect(service.compositionView.eligiblePluginIds, isEmpty);

    final retry = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
    );
    expect(retry.plugins.single.runtimeState, shared.PluginRuntimeState.disabled);
  });

  test("safe disable conflicts map to the typed management response without writing settings", () async {
    final repository = _ConflictingDisableLifecycleRepository();
    addTearDown(repository.dispose);
    final settingsRepository = _MutableBridgeSettingsRepository(settings: const BridgeSettings());
    final service = _singleIdleService(
      lifecycleRepository: repository,
      settingsRepository: settingsRepository,
      timerScheduler: _ControllablePluginIdleTimerScheduler(),
      residencyPolicy: PluginResidencyPolicy.transient,
    );
    addTearDown(service.dispose);

    await expectLater(
      service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
      ),
      throwsA(
        isA<PluginManagementConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginLifecycleConflictReason.busy],
        ),
      ),
    );

    expect(settingsRepository.loadCalls, isZero);
  });

  test("equal commands join while a different same-plugin command conflicts", () async {
    final inspectionGate = Completer<void>();
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: inspectionGate,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    final first = service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh());
    final joined = service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh());
    expect(
      () => service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.enable()),
      throwsA(
        isA<PluginManagementConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginLifecycleConflictReason.transitioning],
        ),
      ),
    );

    inspectionGate.complete();
    final responses = await Future.wait([first, joined]);

    expect(responses[0], responses[1]);
    expect(repository.inspectCalls, 1);
  });

  test("enable persists eligibility, inspects setup, and starts only when ready", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupRuntimeMissing(actionHint: "Install"),
      inspectionGate: null,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final settingsRepository = _MutableBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(disabledPluginIds: {"one"}),
      ),
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: settingsRepository,
      disabledPluginIds: const {"one"},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    addTearDown(service.dispose);

    final blocked = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.enable(),
    );

    expect(settingsRepository.settings.plugins.isDisabled(pluginId: "one"), isFalse);
    expect(service.compositionView.eligiblePluginIds, ["one"]);
    expect(repository.inspectCalls, 1);
    expect(repository.startCalls, isZero);
    expect(blocked.plugins.single.setup.state, PluginSetupState.runtimeMissing);
    expect(blocked.plugins.single.runtimeState, shared.PluginRuntimeState.blocked);

    repository.inspectionResult = const PluginSetupReady();
    final ready = service.readyPluginIds.firstWhere((ids) => ids.contains("one"));
    final enabled = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.enable(),
    );

    expect(await ready, ["one"]);
    expect(repository.startCalls, 1);
    expect(enabled.plugins.single.runtimeState, shared.PluginRuntimeState.active);
    expect(settingsRepository.loadCalls, 1);
  });

  test("failed enable start defers the ready id until a successful retry", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: "start failed",
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {"one"},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    addTearDown(service.dispose);
    final readyEvents = <List<String>>[];
    final readySubscription = service.readyPluginIds.listen(readyEvents.add);
    addTearDown(readySubscription.cancel);

    await expectLater(
      service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.enable()),
      throwsA(isA<PluginManagementCommandFailedException>()),
    );
    expect(readyEvents, everyElement(isNot(contains("one"))));

    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh());
    expect(readyEvents, everyElement(isNot(contains("one"))));

    repository.startFailureMessage = null;
    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.enable());

    expect(readyEvents.last, ["one"]);
  });

  test("install streams progress, enables, re-inspects, and starts when ready", () async {
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [
            ProvisionResolving(),
            ProvisionDownloading(receivedBytes: 10, totalBytes: 100),
            ProvisionVerifying(),
            ProvisionExtracting(),
            ProvisionReady(binaryPath: "/managed/one"),
          ];
    addTearDown(repository.dispose);
    final settingsRepository = _MutableBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(disabledPluginIds: {"one"}),
      ),
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: settingsRepository,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {"one"},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    final accepted = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.install(),
    );
    expect(accepted.plugins.single.setup.state, PluginSetupState.notInspected);

    await installSettled(progress: progress);

    expect(repository.installCalls, 1);
    expect(repository.inspectCalls, 1);
    expect(repository.startCalls, 1);
    expect(settingsRepository.settings.plugins.isDisabled(pluginId: "one"), isFalse);
    expect(progress.map((update) => update.phase).toList(), const [
      PluginInstallPhase.downloading,
      PluginInstallPhase.verifying,
      PluginInstallPhase.extracting,
      PluginInstallPhase.finalizing,
      PluginInstallPhase.completed,
    ]);
    expect(progress.first.percent, 10);
  });

  test("a failed install reports a terminal failure without enabling the plugin", () async {
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupRuntimeMissing(actionHint: "Install"),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [
            ProvisionResolving(),
            ProvisionFailed(message: "checksum verification failed"),
          ];
    addTearDown(repository.dispose);
    final settingsRepository = _MutableBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(disabledPluginIds: {"one"}),
      ),
    );
    final service = _commandService(
      repository: repository,
      settingsRepository: settingsRepository,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {"one"},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    await installSettled(progress: progress);

    expect(progress.last.phase, PluginInstallPhase.failed);
    // The descriptor's failure text never reaches the wire.
    expect(progress.last.message, isNot(contains("checksum")));
    expect(repository.inspectCalls, isZero);
    expect(repository.startCalls, isZero);
    expect(settingsRepository.settings.plugins.isDisabled(pluginId: "one"), isTrue);
  });

  test("an installed runtime needing login reports completed without starting the harness", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Log in"),
      inspectionGate: null,
      startFailureMessage: null,
    )..installEvents = const [ProvisionReady(binaryPath: "/managed/one")];
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {"one"},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    await installSettled(progress: progress);

    expect(progress.map((update) => update.phase).toList(), const [
      PluginInstallPhase.finalizing,
      PluginInstallPhase.completed,
    ]);
    expect(progress.last.message, isNull);
    expect(repository.startCalls, isZero);
    expect(service.managementSnapshot.plugins.single.setup.state, PluginSetupState.authenticationRequired);
    expect(service.managementSnapshot.plugins.single.runtimeState, shared.PluginRuntimeState.blocked);
  });

  test("dispose keeps install progress open until an active provision settles", () async {
    final installGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupRuntimeMissing(actionHint: "Install"),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionFailed(message: "aborted")]
          ..installGate = installGate;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    await _waitUntil(() => repository.installCalls == 1);
    var disposed = false;
    final disposal = service.dispose().then((_) => disposed = true);
    await Future<void>.delayed(Duration.zero);
    expect(disposed, isFalse);

    installGate.complete();
    await disposal;
    expect(disposed, isTrue);
    expect(progress.single.phase, PluginInstallPhase.failed);
  });

  test("dispose waits for an active lifecycle command before closing owned streams", () async {
    final inspectionGate = Completer<void>();
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: inspectionGate,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );

    final refresh = service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh());
    await _waitUntil(() => repository.inspectCalls == 1);
    var disposed = false;
    final disposal = service.dispose().then((_) => disposed = true);
    await Future<void>.delayed(Duration.zero);
    expect(disposed, isFalse);
    expect(
      () => service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh()),
      throwsStateError,
    );
    expect(
      () => service.authenticate(
        acceptsBrowserReturn: false,
        pluginId: "one",
        target: const PluginSignInTarget.computer(),
      ),
      throwsStateError,
    );
    await expectLater(
      service.submitAuthenticationRedirect(pluginId: "one", redirectUri: Uri.parse("http://localhost/callback")),
      throwsStateError,
    );
    await expectLater(service.cancelAuthentication(pluginId: "one"), throwsStateError);
    expect(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 30),
      ),
      throwsStateError,
    );
    await service.upgradeManagedRuntimes();
    expect(repository.upgradeQueries, isEmpty);

    inspectionGate.complete();
    await refresh;
    await disposal;
    expect(disposed, isTrue);
  });

  test("a duplicate install joins and a different command conflicts while installing", () async {
    final installGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..installGate = installGate;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    expect(repository.installCalls, 1);

    final conflict = isA<PluginManagementConflictException>().having(
      (error) => error.conflict.reasons,
      "reasons",
      [PluginLifecycleConflictReason.transitioning],
    );
    expect(
      () => service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh()),
      throwsA(conflict),
    );

    installGate.complete();
    await installSettled(progress: progress);
    expect(repository.startCalls, 1);
  });

  test("startup upgrades only eligible plugins with a superseded managed runtime", () async {
    final installGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..installGate = installGate
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: "Install One.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    // Returns after bounded eligibility probes: bridge startup must not wait on a download.
    await service.upgradeManagedRuntimes();
    expect(repository.upgradeQueries, ["one"]);

    await Future<void>.delayed(Duration.zero);
    expect(repository.installCalls, 1);
    expect(progress, isEmpty, reason: "the install is admitted but still gated on the download");

    installGate.complete();
    await installSettled(progress: progress);
    expect(repository.startCalls, isZero, reason: "a startup upgrade never spawns a process");
    expect(progress.last.phase, PluginInstallPhase.completed);
  });

  test("a missing runtime without a setup hint gets no generic one", () {
    final repository = _IdleLifecycleRepository(initialState: const PluginRuntimeBlocked());
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: null)},
    );
    addTearDown(service.dispose);

    final one = service.managementSnapshot.plugins.single;
    expect(one.runtimeState, shared.PluginRuntimeState.blocked);
    expect(one.actionHint, isNull);
  });

  test("startup does not admit an upgrade after disposal begins during its PATH probe", () async {
    final upgradeGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..needsUpgrade = true
          ..upgradeGate = upgradeGate;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );

    final upgrading = service.upgradeManagedRuntimes();
    await _waitUntil(() => repository.upgradeQueries.isNotEmpty);
    final disposal = service.dispose();
    upgradeGate.complete();
    await upgrading;
    await disposal;

    expect(repository.installCalls, isZero);
  });

  test("startup skips a plugin whose descriptor reports no superseded runtime", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    await service.upgradeManagedRuntimes();

    expect(repository.upgradeQueries, ["one"]);
    expect(repository.installCalls, isZero);
  });

  test("a harness whose upgrade check fails doesn't keep another from upgrading", () async {
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..upgradeErrors["hung"] = TimeoutException("claude --version")
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      pluginIds: const ["hung", "one"],
      setupById: const {"hung": PluginSetupReady(), "one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    await service.upgradeManagedRuntimes();
    await pumpEventQueue();

    expect(repository.upgradeQueries, unorderedEquals(["hung", "one"]));
    expect(repository.installCalls, 1);
  });

  test("startup does not ask a disabled plugin whether it needs an upgrade", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    )..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {"one"},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    await service.upgradeManagedRuntimes();

    expect(repository.upgradeQueries, isEmpty);
    expect(repository.installCalls, isZero);
  });

  test("a startup upgrade makes a blocked harness ready without starting it", () async {
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: "This bridge needs a newer One.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);
    final ready = <List<String>>[];
    final readySubscription = service.readyPluginIds.listen(ready.add);
    addTearDown(readySubscription.cancel);

    await service.upgradeManagedRuntimes();
    await installSettled(progress: progress);

    expect(repository.inspectCalls, 1);
    expect(repository.startCalls, isZero);
    expect(ready.last, ["one"]);
  });

  test("a failed startup upgrade leaves the previous setup in place", () async {
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionFailed(message: "download died")]
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    const priorSetup = PluginSetupReady.versioned(runtimeVersion: "1.0.0", newerRuntimeVersion: null);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": priorSetup},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.upgradeManagedRuntimes();
    // Waits for the active install to settle.
    await service.dispose();

    expect(repository.installCalls, 1);
    expect(progress, isEmpty, reason: "a background update of a ready harness never reports a failed install");
    expect(repository.inspectCalls, isZero, reason: "a failed upgrade must not re-inspect");
    expect(service.managementSnapshot.plugins.single.setup.runtimeVersion, "1.0.0");
  });

  for (final (name, setup, hint, newer) in [
    (
      "a harness that works",
      const PluginSetupReady.versioned(runtimeVersion: "1.0.0", newerRuntimeVersion: "2.0.0"),
      "Couldn't update it.",
      "2.0.0",
    ),
    (
      "a harness below its minimum",
      const PluginSetupRuntimeOutdated(actionHint: "Update One.", runtimeVersion: "0.1.0"),
      "Update One.",
      null,
    ),
  ]) {
    test("a failed vendor update of $name keeps it as it was and says why on its page", () async {
      final repository =
          _CommandLifecycleRepository(
              inspectionResult: setup,
              inspectionGate: null,
              startFailureMessage: null,
            )
            ..installEvents = const [ProvisionVendorUpdateFailed(message: "Couldn't update it.")]
            ..needsUpgrade = true;
      addTearDown(repository.dispose);
      final service = _commandService(
        repository: repository,
        settingsRepository: null,
        managementCapabilities: installCapableManagementCapabilities,
        disabledPluginIds: const {},
        setupById: {"one": setup},
      );
      addTearDown(service.dispose);

      const refresh = PluginLifecycleCommandRequest.refresh();
      await service.command(pluginId: "one", request: refresh);

      await service.upgradeManagedRuntimes();
      await pumpEventQueue();

      expect(repository.installUpgradeFlags, [true], reason: "it isn't tried again before the next start");
      final failed = service.managementSnapshot.plugins.single;
      expect(failed.actionHint, hint);
      expect(failed.setup.newerRuntimeVersion, newer);
      expect(failed.setup.runtimeVersion, setup.runtimeVersion);

      repository.inspectionResult = const PluginSetupReady.versioned(
        runtimeVersion: "2.0.0",
        newerRuntimeVersion: null,
      );
      await service.command(pluginId: "one", request: refresh);
      final refreshed = service.managementSnapshot.plugins.single;
      expect(refreshed.setup.runtimeVersion, "2.0.0");
      expect(refreshed.actionHint, isNull, reason: "the text goes once the copy is current");
    });
  }

  test("a startup upgrade of a runtime-missing harness reports the install in progress until it ends", () async {
    final installGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..installGate = installGate
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: "This bridge needs a newer One.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);
    final tokens = <String>[];
    final tokenSubscription = service.managementSnapshotTokens.listen(tokens.add);
    addTearDown(tokenSubscription.cancel);
    expect(service.managementSnapshot.plugins.single.installActivity, PluginInstallActivity.idle);

    await service.upgradeManagedRuntimes();

    final installing = service.managementSnapshot.plugins.single;
    expect(installing.installActivity, PluginInstallActivity.inProgress);
    expect(installing.setup.state, PluginSetupState.runtimeMissing);
    expect(tokens, hasLength(1), reason: "clients learn of the install before its first progress event");

    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    expect(repository.installCalls, 1, reason: "an Install pressed meanwhile joins the running upgrade");

    installGate.complete();
    await installSettled(progress: progress);
    final settled = service.managementSnapshot.plugins.single;
    expect(settled.installActivity, PluginInstallActivity.idle);
    expect(settled.setup.state, PluginSetupState.ready);
  });

  test("a snapshot taken mid-download carries the bytes downloaded and the total", () async {
    final download = StreamController<RuntimeProvisionProgress>();
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    )..installController = download;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: "Install")},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);
    final tokens = <String>[];
    final tokenSubscription = service.managementSnapshotTokens.listen(tokens.add);
    addTearDown(tokenSubscription.cancel);

    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    download.add(const ProvisionDownloading(receivedBytes: 20000000, totalBytes: 164000000));
    await pumpEventQueue();

    expect(
      service.managementSnapshot.plugins.single.installProgress,
      const PluginInstallProgress.downloading(percent: 12, receivedBytes: 20000000, totalBytes: 164000000),
    );
    expect(progress.single.receivedBytes, 20000000);
    expect(progress.single.totalBytes, 164000000);
    final publishedTokens = tokens.length;

    // Past the event throttle, later chunks reach the live event and the served
    // snapshot, but don't republish it; only a phase change does. A client that
    // reconnects while the download stalls still reads the latest bytes.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    download.add(const ProvisionDownloading(receivedBytes: 40000000, totalBytes: 164000000));
    await pumpEventQueue();
    expect(progress.last.receivedBytes, 40000000);
    expect(
      service.managementSnapshot.plugins.single.installProgress,
      const PluginInstallProgress.downloading(percent: 24, receivedBytes: 40000000, totalBytes: 164000000),
    );
    expect(tokens, hasLength(publishedTokens));

    download.add(const ProvisionVerifying());
    await pumpEventQueue();
    expect(service.managementSnapshot.plugins.single.installProgress, const PluginInstallProgress.verifying());
    expect(tokens, hasLength(publishedTokens + 1));

    download.add(const ProvisionReady(binaryPath: "/managed/one"));
    await installSettled(progress: progress);
    expect(service.managementSnapshot.plugins.single.installProgress, isNull);
    await download.close();
  });

  test("a startup upgrade of a ready harness stays silent and keeps it ready", () async {
    final installGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady.versioned(runtimeVersion: "1.1.0", newerRuntimeVersion: null),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [
            ProvisionDownloading(receivedBytes: 1, totalBytes: 2),
            ProvisionReady(binaryPath: "/managed/one"),
          ]
          ..installGate = installGate
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: {
        ...installCapableManagementCapabilities,
        PluginControlCapability.authentication,
        PluginControlCapability.accounts,
      },
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady.versioned(runtimeVersion: "1.0.0", newerRuntimeVersion: null)},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.upgradeManagedRuntimes();
    final updating = service.managementSnapshot.plugins.single;
    expect(updating.installActivity, PluginInstallActivity.idle);
    expect(updating.setup.state, PluginSetupState.ready);
    for (final request in const [
      PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
      PluginLifecycleCommandRequest.refresh(),
    ]) {
      expect(
        () => service.command(pluginId: "one", request: request),
        throwsA(
          isA<PluginManagementConflictException>().having((error) => error.conflict.reasons, "reasons", [
            PluginLifecycleConflictReason.updating,
          ]),
        ),
      );
    }
    for (final target in [
      const PluginSignInTarget.computer(),
      PluginAccountSignInTarget(accountId: "new", onSignedIn: ({required suggestedLabel}) async {}),
    ]) {
      expect(
        () => service.authenticate(pluginId: "one", target: target, acceptsBrowserReturn: false),
        throwsA(
          isA<PluginAuthenticationConflictException>().having((error) => error.conflict.reasons, "reasons", [
            PluginAuthenticationConflictReason.updating,
          ]),
        ),
      );
    }

    installGate.complete();
    // Waits for the active install to settle.
    await service.dispose();

    expect(repository.installCalls, 1);
    expect(progress, isEmpty, reason: "a working harness must not read as installing while it updates");
    expect(service.managementSnapshot.plugins.single.setup.runtimeVersion, "1.1.0");
  });

  test("a startup upgrade of an installed harness that needs sign-in stays silent", () async {
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupAuthenticationRequired(actionHint: "Sign in to One."),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupAuthenticationRequired(actionHint: "Sign in to One.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.upgradeManagedRuntimes();
    expect(service.managementSnapshot.plugins.single.installActivity, PluginInstallActivity.idle);
    // Waits for the active install to settle.
    await service.dispose();

    expect(repository.installCalls, 1);
    expect(progress, isEmpty, reason: "its runtime already works; only the sign-in is missing");
  });

  test("an explicit install joins a running startup upgrade and a refresh conflicts", () async {
    final installGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..installGate = installGate
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.upgradeManagedRuntimes();
    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());

    expect(repository.installCalls, 1, reason: "the explicit install joined the upgrade already in flight");
    expect(
      service.managementSnapshot.plugins.single.installActivity,
      PluginInstallActivity.inProgress,
      reason: "the joined install is now the user's, so clients see it",
    );
    expect(
      () => service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.refresh()),
      throwsA(
        isA<PluginManagementConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginLifecycleConflictReason.transitioning],
        ),
      ),
    );

    installGate.complete();
    await installSettled(progress: progress);
    expect(
      repository.startCalls,
      1,
      reason: "the explicit Install carries the user's intent to start, so it promotes the upgrade",
    );
  });

  test("an explicit install joining during the post-upgrade inspection still starts the harness", () async {
    final inspectionGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: inspectionGate,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: "This bridge needs a newer One.")},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.upgradeManagedRuntimes();
    // The download is done and the upgrade is inside its re-inspection, past
    // the point where it already chose reinspect-only.
    await _waitUntil(() => repository.inspectCalls == 1);
    await service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install());
    inspectionGate.complete();
    await installSettled(progress: progress);

    expect(repository.installCalls, 1, reason: "the explicit install joined rather than starting a second one");
    expect(repository.startCalls, 1, reason: "a promotion arriving during the inspection is still honoured");
  });

  test("a startup upgrade alone still does not start the harness", () async {
    final installGate = Completer<void>();
    final repository =
        _CommandLifecycleRepository(
            inspectionResult: const PluginSetupReady(),
            inspectionGate: null,
            startFailureMessage: null,
          )
          ..installEvents = const [ProvisionReady(binaryPath: "/managed/one")]
          ..installGate = installGate
          ..needsUpgrade = true;
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      managementCapabilities: installCapableManagementCapabilities,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);
    final progress = <PluginInstallProgressUpdate>[];
    final progressSubscription = service.installProgress.listen(progress.add);
    addTearDown(progressSubscription.cancel);

    await service.upgradeManagedRuntimes();
    installGate.complete();
    // Waits for the active install to settle.
    await service.dispose();

    expect(repository.installCalls, 1);
    expect(repository.startCalls, isZero);
  });

  test("install requires the install capability", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupNotInspected()},
    );
    addTearDown(service.dispose);

    expect(
      () => service.command(pluginId: "one", request: const PluginLifecycleCommandRequest.install()),
      throwsA(
        isA<PluginManagementConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginLifecycleConflictReason.unsupported],
        ),
      ),
    );
  });

  test("restart requires eligibility and does not replace a newly blocked plugin", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupRuntimeMissing(actionHint: "Install"),
      inspectionGate: null,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    final response = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
    );

    expect(repository.restartCalls, isZero);
    expect(response.plugins.single.setup.state, PluginSetupState.runtimeMissing);
    expect(response.plugins.single.runtimeState, shared.PluginRuntimeState.blocked);

    repository.inspectionResult = const PluginSetupReady();
    final restarted = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
    );

    expect(repository.restartCalls, 1);
    expect(restarted.plugins.single.runtimeState, shared.PluginRuntimeState.active);

    await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
    );
    await expectLater(
      service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
      ),
      throwsA(
        isA<PluginManagementConflictException>().having(
          (error) => error.conflict.reasons,
          "reasons",
          [PluginLifecycleConflictReason.notEnabled],
        ),
      ),
    );
  });

  test("refresh updates setup and ready ids without starting the plugin", () async {
    final repository = _CommandLifecycleRepository(
      inspectionResult: const PluginSetupReady(),
      inspectionGate: null,
      startFailureMessage: null,
    );
    addTearDown(repository.dispose);
    final service = _commandService(
      repository: repository,
      settingsRepository: null,
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupRuntimeMissing(actionHint: "Install")},
    );
    addTearDown(service.dispose);
    final ready = service.readyPluginIds.firstWhere((ids) => ids.contains("one"));

    final response = await service.command(
      pluginId: "one",
      request: const PluginLifecycleCommandRequest.refresh(),
    );

    expect(await ready, ["one"]);
    expect(repository.startCalls, isZero);
    expect(response.plugins.single.setup.state, PluginSetupState.ready);
    expect(response.plugins.single.runtimeState, shared.PluginRuntimeState.dormant);
  });

  test("runtime snapshots drive selectable metadata and derived default", () async {
    final alpha = _FakePluginApi(id: "alpha");
    final beta = _FakePluginApi(id: "beta");
    final runtime = createTestPluginRuntime(plugins: [beta, alpha]);
    addTearDown(runtime.dispose);
    final service = _service(
      runtime: runtime,
      plugins: const [
        (
          id: "beta",
          displayName: "Beta",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.plugin,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
        (
          id: "alpha",
          displayName: "Alpha",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: true,
          namesCommandInvocations: false,
          supportsSideQuestions: true,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: true,
          busyPromptHandling: PluginBusyPromptHandling.stopTurn,
          mcpScopes: {PluginMcpScopeKind.project, PluginMcpScopeKind.session},
          sessionBranching: {PluginSessionBranching.rewind},
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {
        "alpha": PluginSetupReady(),
        "beta": PluginSetupReady(),
      },
    );
    addTearDown(service.dispose);

    await Future<void>.delayed(Duration.zero);

    expect(service.selectableMetadataSnapshot.map((entry) => entry.id), ["alpha", "beta"]);
    expect(
      {
        for (final metadata in service.selectableMetadataSnapshot) metadata.id: metadata.supportsPromptAttachments,
      },
      {"alpha": true, "beta": false},
    );
    expect(
      {for (final metadata in service.selectableMetadataSnapshot) metadata.id: metadata.supportsSideQuestions},
      {"alpha": true, "beta": false},
    );
    expect(
      {
        for (final metadata in service.selectableMetadataSnapshot) metadata.id: metadata.supportsCompactionOnRequest,
      },
      {"alpha": true, "beta": false},
    );
    expect(
      {
        for (final metadata in service.selectableMetadataSnapshot) metadata.id: metadata.busyPromptHandling,
      },
      {"alpha": BusyPromptHandling.stopTurn, "beta": BusyPromptHandling.steer},
    );
    expect(
      {for (final metadata in service.selectableMetadataSnapshot) metadata.id: metadata.sessionBranching},
      {
        "alpha": {SessionBranchingOperation.rewind},
        "beta": <SessionBranchingOperation>{},
      },
    );
    // Discovery carries each harness's MCP scopes, so a session screen can
    // leave MCP out for a harness that has none.
    expect(
      {for (final metadata in service.selectableMetadataSnapshot) metadata.id: metadata.mcpScopes},
      {
        "alpha": {McpScopeKind.project, McpScopeKind.session},
        "beta": <McpScopeKind>{},
      },
    );
    expect(service.compositionView.defaultPluginId, "alpha");
  });

  test("supports a zero-plugin composition", () async {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const []);
    addTearDown(runtime.dispose);
    final service = _service(
      runtime: runtime,
      plugins: const [],
      disabledPluginIds: const {},
      setupById: const {},
    );
    addTearDown(service.dispose);

    final policy = service.startupPolicy;

    expect(policy.eligiblePluginIds, isEmpty);
    expect(service.compositionView.defaultPluginId, isNull);
    expect(await service.metadataSnapshots.first, isEmpty);
    expect(service.managementSnapshot.plugins, isEmpty);
  });

  test("rejects incomplete setup snapshots", () {
    final runtime = createRegisteredTestPluginRuntime(pluginIds: const ["alpha"]);
    addTearDown(runtime.dispose);
    expect(
      () => _service(
        runtime: runtime,
        plugins: const [
          (
            id: "alpha",
            displayName: "Alpha",
            activationPolicy: PluginActivationPolicy.onDemand,
            residencyPolicy: PluginResidencyPolicy.transient,
            sessionOptionsScope: PluginSessionOptionsScope.project,
            managementCapabilities: defaultManagementCapabilities,
            supportsPromptAttachments: false,
            namesCommandInvocations: false,
            supportsSideQuestions: false,
            reportsWeeklyAllowance: false,
            supportsCompactionOnRequest: false,
            busyPromptHandling: PluginBusyPromptHandling.steer,
            mcpScopes: noMcpScopes,
            sessionBranching: noSessionBranching,
            accountDefaultName: null,
            accountRemovalNotice: null,
          ),
        ],
        disabledPluginIds: const {},
        setupById: const {},
      ),
      throwsArgumentError,
    );
  });

  test("ready plugin ids replay setup-ready dormant plugins", () async {
    final repository = _IdleLifecycleRepository(initialState: const PluginRuntimeDormant());
    addTearDown(repository.dispose);
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    expect(await service.readyPluginIds.first, ["one"]);
    expect(service.selectableMetadataSnapshot.map((entry) => entry.id), ["one"]);
  });

  test("the harness list keeps a harness an authentication failure blocked, and only that kind of block", () async {
    final repository = _IdleLifecycleRepository(initialState: const PluginRuntimeDormant());
    addTearDown(repository.dispose);
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);
    const gatewayHint = "Check the gateway's credentials, then check setup.";

    repository.publish(
      state: const PluginRuntimeBlocked(),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
      setup: const PluginSetupUnavailable(actionHint: gatewayHint),
      setupSource: PluginSetupSource.authenticationFailure,
    );
    final blocked = service.selectableMetadataSnapshot.single;
    expect(blocked.id, "one");
    expect(blocked.state, PluginLifecycleState.unavailable);
    expect(blocked.failureBlock, PluginFailureBlock.unavailable);
    expect(blocked.actionHint, gatewayHint);
    expect(blocked.isDefault, isFalse);

    repository.publish(
      state: const PluginRuntimeBlocked(),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
      setup: const PluginSetupAuthenticationRequired(actionHint: "Log in again."),
      setupSource: PluginSetupSource.authenticationFailure,
    );
    expect(service.selectableMetadataSnapshot.single.failureBlock, PluginFailureBlock.authenticationRequired);

    // The shutdown the refusal starts keeps it listed as held back, while a
    // restart's shutdown, which may start again, does not.
    repository.publish(
      state: const PluginRuntimeStopping(),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
      transition: PluginRuntimeTransition.stopping,
      setup: const PluginSetupUnavailable(actionHint: gatewayHint),
      setupSource: PluginSetupSource.authenticationFailure,
      startAllowed: false,
    );
    final stopping = service.selectableMetadataSnapshot.single;
    expect(stopping.failureBlock, PluginFailureBlock.unavailable);
    expect(stopping.state, PluginLifecycleState.unavailable);
    expect(stopping.actionHint, gatewayHint);
    repository.publish(
      state: const PluginRuntimeStopping(),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
      transition: PluginRuntimeTransition.stopping,
      setup: const PluginSetupUnavailable(actionHint: gatewayHint),
      setupSource: PluginSetupSource.authenticationFailure,
    );
    expect(service.selectableMetadataSnapshot, isEmpty);

    // The same setup found by inspection, as for a harness never installed or
    // never set up, keeps the harness out of the list.
    repository.publish(
      state: const PluginRuntimeBlocked(),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
      setup: const PluginSetupUnavailable(actionHint: gatewayHint),
      setupSource: PluginSetupSource.inspection,
    );
    expect(service.selectableMetadataSnapshot, isEmpty);

    repository.publish(
      state: const PluginRuntimeDormant(),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
    );
    final ready = service.selectableMetadataSnapshot.single;
    expect(ready.failureBlock, isNull);
    expect(ready.state, PluginLifecycleState.ready);
  });

  test("a stopping runtime reports ready metadata while a degraded one reports degraded", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    repository.publish(
      state: const PluginRuntimeStopping(),
      workState: PluginWorkState.idle,
      leaseCount: 0,
      transition: PluginRuntimeTransition.stopping,
    );
    expect((await service.metadataSnapshots.first).single.state, PluginLifecycleState.ready);
    expect((await service.metadataSnapshots.first).single.actionHint, isNull);

    repository.publish(
      state: const PluginRuntimeDegraded(actionHint: null),
      workState: PluginWorkState.idle,
      leaseCount: 0,
    );
    expect((await service.metadataSnapshots.first).single.state, PluginLifecycleState.degraded);
    expect((await service.metadataSnapshots.first).single.actionHint, isNotNull);
  });

  test("a degraded plugin's own hint replaces the generic one in its metadata and management row", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);
    const genericHint = "Check the bridge console if this plugin needs attention.";
    const pluginHint = "Verify the configured One binary and retry.";

    repository.publish(
      state: const PluginRuntimeDegraded(actionHint: null),
      workState: PluginWorkState.idle,
      leaseCount: 0,
    );
    expect((await service.metadataSnapshots.first).single.actionHint, genericHint);
    expect(service.managementSnapshot.plugins.single.actionHint, genericHint);

    repository.publish(
      state: const PluginRuntimeDegraded(actionHint: pluginHint),
      workState: PluginWorkState.idle,
      leaseCount: 0,
    );
    expect((await service.metadataSnapshots.first).single.state, PluginLifecycleState.degraded);
    expect((await service.metadataSnapshots.first).single.actionHint, pluginHint);
    expect(service.managementSnapshot.plugins.single.actionHint, pluginHint);

    repository.publish(state: const PluginRuntimeActive(), workState: PluginWorkState.idle, leaseCount: 0);
    expect((await service.metadataSnapshots.first).single.actionHint, isNull);
    expect(service.managementSnapshot.plugins.single.actionHint, isNull);
  });

  test("a failed start's own reason reaches its metadata and management row beside the generic hint", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: const PluginIdleTimerScheduler(),
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);
    const genericHint = "Check the bridge console and restart the bridge to retry this plugin.";
    const reason = "Remove the flag to let the bridge generate a password.";

    repository.publish(
      state: const PluginRuntimeFailed(userFacingReason: null),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
    );
    expect((await service.metadataSnapshots.first).single.failureReason, isNull);

    repository.publish(
      state: const PluginRuntimeFailed(userFacingReason: reason),
      workState: PluginWorkState.unknown,
      leaseCount: 0,
    );
    final metadata = (await service.metadataSnapshots.first).single;
    expect(metadata.failureReason, reason);
    expect(metadata.actionHint, genericHint);
    expect(service.managementSnapshot.plugins.single.failureReason, reason);
    // The new-session picker lists it, so it can say why it can't be picked.
    final listed = service.selectableMetadataSnapshot.single;
    expect(listed.failureReason, reason);
    expect(listed.isDefault, isFalse);

    repository.publish(state: const PluginRuntimeActive(), workState: PluginWorkState.idle, leaseCount: 0);
    expect((await service.metadataSnapshots.first).single.failureReason, isNull);
    expect(service.managementSnapshot.plugins.single.failureReason, isNull);
  });

  test("idle suspension requires every safe-stop gate and a full timeout", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: timerScheduler,
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    repository.publish(workState: PluginWorkState.busy, leaseCount: 0);
    repository.publish(workState: PluginWorkState.idle, leaseCount: 1);
    repository.publish(
      workState: PluginWorkState.idle,
      leaseCount: 0,
      transition: PluginRuntimeTransition.stopping,
    );
    await Future<void>.delayed(Duration.zero);
    expect(timerScheduler.timers, isEmpty);

    repository.publish(workState: PluginWorkState.idle, leaseCount: 0);
    await _waitFor(() => timerScheduler.timers.length == 1);
    expect(timerScheduler.timers.single.duration, const Duration(minutes: defaultPluginIdleTimeoutMins));
    timerScheduler.timers.single.elapse();
    await _waitFor(() => repository.stopCalls == 1);
  });

  test("transient generation uses five-minute suspension cap until promoted", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(),
      idleTimerScheduler: timerScheduler,
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    repository.publish(
      workState: PluginWorkState.idle,
      leaseCount: 0,
      generationResidency: PluginGenerationResidency.transient,
    );
    await _waitFor(() => timerScheduler.timers.isNotEmpty);
    expect(timerScheduler.timers.last.duration, const Duration(minutes: 5));

    repository.publish(
      workState: PluginWorkState.idle,
      leaseCount: 0,
      generationResidency: PluginGenerationResidency.normal,
    );
    await _waitFor(() => timerScheduler.timers.length == 2);
    expect(timerScheduler.timers.last.duration, const Duration(minutes: defaultPluginIdleTimeoutMins));
  });

  test("non-positive idle timeout keeps a demanded plugin resident", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: createTestBridgeSettingsRepository(
        settings: const BridgeSettings(
          plugins: BridgePluginSettings(
            settingsByPluginId: {
              "one": PluginLifecycleSettings(idleTimeoutMins: 0),
            },
          ),
        ),
      ),
      idleTimerScheduler: timerScheduler,
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    repository.publish(workState: PluginWorkState.idle, leaseCount: 0);
    await Future<void>.delayed(Duration.zero);

    expect(timerScheduler.timers, isEmpty);
    expect(repository.stopCalls, isZero);
  });

  test("resident policy overrides a positive timeout without rewriting settings", () async {
    final repository = _IdleLifecycleRepository();
    addTearDown(repository.dispose);
    final timerScheduler = _ControllablePluginIdleTimerScheduler();
    final settingsRepository = createTestBridgeSettingsRepository(
      settings: const BridgeSettings(
        plugins: BridgePluginSettings(
          settingsByPluginId: {
            "one": PluginLifecycleSettings(idleTimeoutMins: 45),
          },
        ),
      ),
    );
    final service = PluginLifecycleService(
      lifecycleRepository: repository,
      preferredDefaultPluginId: legacyMissingPluginId,
      bridgeSettingsRepository: settingsRepository,
      idleTimerScheduler: timerScheduler,
      bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
      plugins: const [
        (
          id: "one",
          displayName: "One",
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.resident,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: defaultManagementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: noMcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: null,
          accountRemovalNotice: null,
        ),
      ],
      disabledPluginIds: const {},
      setupById: const {"one": PluginSetupReady()},
    );
    addTearDown(service.dispose);

    repository.publish(workState: PluginWorkState.idle, leaseCount: 0);
    await Future<void>.delayed(Duration.zero);

    expect(timerScheduler.timers, isEmpty);
    expect(repository.stopCalls, isZero);
    expect(settingsRepository.currentSettings.plugins.idleTimeoutMinsFor(pluginId: "one"), 45);
  });
}

const installCapableManagementCapabilities = <PluginControlCapability>{
  ...defaultManagementCapabilities,
  PluginControlCapability.install,
};

/// Completes when [progress] contains a terminal install event, then yields
/// once more so the service's finally-block cleanup runs. The caller must
/// subscribe its collector before issuing the install command.
Future<void> installSettled({required List<PluginInstallProgressUpdate> progress}) async {
  while (!progress.any(
    (update) => update.phase == PluginInstallPhase.completed || update.phase == PluginInstallPhase.failed,
  )) {
    await Future<void>.delayed(Duration.zero);
  }
  await Future<void>.delayed(Duration.zero);
}

PluginLifecycleService _service({
  required PluginRuntime runtime,
  required List<RegisteredPluginMetadata> plugins,
  required Set<String> disabledPluginIds,
  required Map<String, PluginSetupStatus> setupById,
}) {
  return PluginLifecycleService(
    lifecycleRepository: PluginLifecycleRepository(runtime: runtime),
    preferredDefaultPluginId: legacyMissingPluginId,
    bridgeSettingsRepository: createTestBridgeSettingsRepository(),
    idleTimerScheduler: const PluginIdleTimerScheduler(),
    bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
    plugins: plugins,
    disabledPluginIds: disabledPluginIds,
    setupById: setupById,
  );
}

PluginLifecycleService _singleIdleService({
  required PluginLifecycleRepository lifecycleRepository,
  required BridgeSettingsRepository settingsRepository,
  required PluginIdleTimerScheduler timerScheduler,
  required PluginResidencyPolicy residencyPolicy,
  Set<PluginControlCapability> managementCapabilities = defaultManagementCapabilities,
}) {
  return PluginLifecycleService(
    lifecycleRepository: lifecycleRepository,
    preferredDefaultPluginId: legacyMissingPluginId,
    bridgeSettingsRepository: settingsRepository,
    idleTimerScheduler: timerScheduler,
    bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
    plugins: [
      (
        id: "one",
        displayName: "One",
        activationPolicy: PluginActivationPolicy.onDemand,
        residencyPolicy: residencyPolicy,
        sessionOptionsScope: PluginSessionOptionsScope.project,
        managementCapabilities: managementCapabilities,
        supportsPromptAttachments: false,
        namesCommandInvocations: false,
        supportsSideQuestions: false,
        reportsWeeklyAllowance: false,
        supportsCompactionOnRequest: false,
        busyPromptHandling: PluginBusyPromptHandling.steer,
        mcpScopes: noMcpScopes,
        sessionBranching: noSessionBranching,
        accountDefaultName: null,
        accountRemovalNotice: null,
      ),
    ],
    disabledPluginIds: const {},
    setupById: const {"one": PluginSetupReady()},
  );
}

PluginLifecycleService _commandService({
  required PluginLifecycleRepository repository,
  required BridgeSettingsRepository? settingsRepository,
  required Set<String> disabledPluginIds,
  required Map<String, PluginSetupStatus> setupById,
  List<String> pluginIds = const ["one"],
  Set<PluginControlCapability> managementCapabilities = defaultManagementCapabilities,
  Set<PluginMcpScopeKind> mcpScopes = noMcpScopes,
  PluginAccountDefaultName? accountDefaultName,
  PluginAccountRemovalNotice? accountRemovalNotice,
}) {
  return PluginLifecycleService(
    lifecycleRepository: repository,
    preferredDefaultPluginId: legacyMissingPluginId,
    bridgeSettingsRepository: settingsRepository ?? createTestBridgeSettingsRepository(),
    idleTimerScheduler: const PluginIdleTimerScheduler(),
    bridgeIdProvider: FakeBridgeIdProvider("br_test1234"),
    plugins: [
      for (final pluginId in pluginIds)
        (
          id: pluginId,
          displayName: pluginId == "one" ? "One" : pluginId,
          activationPolicy: PluginActivationPolicy.onDemand,
          residencyPolicy: PluginResidencyPolicy.transient,
          sessionOptionsScope: PluginSessionOptionsScope.project,
          managementCapabilities: managementCapabilities,
          supportsPromptAttachments: false,
          namesCommandInvocations: false,
          supportsSideQuestions: false,
          reportsWeeklyAllowance: false,
          supportsCompactionOnRequest: false,
          busyPromptHandling: PluginBusyPromptHandling.steer,
          mcpScopes: mcpScopes,
          sessionBranching: noSessionBranching,
          accountDefaultName: accountDefaultName,
          accountRemovalNotice: accountRemovalNotice,
        ),
    ],
    disabledPluginIds: disabledPluginIds,
    setupById: setupById,
  );
}

class _FakePluginApi({@override required final String id}) extends BridgeDerivedProjectsPluginApi {
  @override
  Stream<BridgeSseEvent> get events => const Stream.empty();

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IdleLifecycleRepository({PluginRuntimeState initialState = const PluginRuntimeActive()})
    implements PluginLifecycleRepository {
  final StreamController<List<PluginRuntimeSnapshot>> _snapshots = StreamController.broadcast(sync: true);
  List<PluginRuntimeSnapshot> _current = [
    _snapshot(state: initialState, workState: PluginWorkState.unknown, leaseCount: 0),
  ];
  int stopCalls = 0;

  @override
  Stream<List<PluginRuntimeSnapshot>> get snapshots => _snapshots.stream;

  @override
  List<PluginRuntimeSnapshot> get snapshot => List.unmodifiable(_current);

  @override
  void applyAccess({required Set<String> eligiblePluginIds, required Set<String> startAllowedPluginIds}) {}

  void publish({
    PluginRuntimeState state = const PluginRuntimeActive(),
    required PluginWorkState workState,
    required int leaseCount,
    PluginRuntimeTransition transition = PluginRuntimeTransition.none,
    PluginGenerationResidency generationResidency = PluginGenerationResidency.normal,
    PluginSetupStatus setup = const PluginSetupReady(),
    PluginSetupSource setupSource = PluginSetupSource.inspection,
    bool startAllowed = true,
  }) {
    _current = [
      _snapshot(
        state: state,
        workState: workState,
        leaseCount: leaseCount,
        transition: transition,
        generationResidency: generationResidency,
        setup: setup,
        setupSource: setupSource,
        startAllowed: startAllowed,
      ),
    ];
    _snapshots.add(snapshot);
  }

  @override
  Future<PluginRuntimeCommandResult> stopSafely({required String pluginId}) async {
    stopCalls++;
    _current = [
      _snapshot(state: const PluginRuntimeDormant(), workState: PluginWorkState.unknown, leaseCount: 0),
    ];
    _snapshots.add(snapshot);
    return PluginRuntimeCommandApplied(
      snapshot: PluginRuntimeSnapshot(
        pluginId: pluginId,
        projectOwnership: PluginProjectOwnership.native,
        setup: const PluginSetupReady(),
        setupSource: PluginSetupSource.inspection,
        accessGate: PluginRuntimeAccessGate.enabled,
        startAllowed: true,
        generation: 1,
        state: const PluginRuntimeDormant(),
        workState: PluginWorkState.unknown,
        leaseCount: 0,
        transition: PluginRuntimeTransition.none,
        generationResidency: PluginGenerationResidency.normal,
        signInCheckDue: false,
      ),
    );
  }

  Future<void> dispose() => _snapshots.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  static PluginRuntimeSnapshot _snapshot({
    PluginRuntimeState state = const PluginRuntimeActive(),
    required PluginWorkState workState,
    required int leaseCount,
    PluginRuntimeTransition transition = PluginRuntimeTransition.none,
    PluginRuntimeAccessGate accessGate = PluginRuntimeAccessGate.enabled,
    bool startAllowed = true,
    PluginGenerationResidency generationResidency = PluginGenerationResidency.normal,
    PluginSetupStatus setup = const PluginSetupReady(),
    PluginSetupSource setupSource = PluginSetupSource.inspection,
  }) {
    return PluginRuntimeSnapshot(
      pluginId: "one",
      projectOwnership: PluginProjectOwnership.native,
      setup: setup,
      setupSource: setupSource,
      accessGate: accessGate,
      startAllowed: startAllowed,
      generation: 1,
      state: state,
      workState: workState,
      leaseCount: leaseCount,
      transition: transition,
      generationResidency: generationResidency,
      signInCheckDue: false,
    );
  }
}

class _ConflictingDisableLifecycleRepository() extends _IdleLifecycleRepository {
  @override
  Future<PluginRuntimeCommandResult> prepareDisable({
    required String pluginId,
    required PluginStopIntent intent,
  }) async {
    return PluginRuntimeCommandConflict(
      snapshot: PluginRuntimeSnapshot(
        pluginId: pluginId,
        projectOwnership: PluginProjectOwnership.native,
        setup: const PluginSetupReady(),
        setupSource: PluginSetupSource.inspection,
        accessGate: PluginRuntimeAccessGate.enabled,
        startAllowed: true,
        generation: 1,
        state: const PluginRuntimeActive(),
        workState: PluginWorkState.busy,
        leaseCount: 0,
        transition: PluginRuntimeTransition.none,
        generationResidency: PluginGenerationResidency.normal,
        signInCheckDue: false,
      ),
      reasons: const [PluginRuntimeConflictReason.busy],
    );
  }
}

class _CommitFailingDisableLifecycleRepository() extends _IdleLifecycleRepository {
  int rollbackCalls = 0;

  @override
  Future<PluginRuntimeCommandResult> prepareDisable({
    required String pluginId,
    required PluginStopIntent intent,
  }) async {
    return PluginRuntimeCommandCurrent(
      snapshot: PluginRuntimeSnapshot(
        pluginId: pluginId,
        projectOwnership: PluginProjectOwnership.native,
        setup: const PluginSetupReady(),
        setupSource: PluginSetupSource.inspection,
        accessGate: PluginRuntimeAccessGate.draining,
        startAllowed: true,
        generation: 1,
        state: const PluginRuntimeStopping(),
        workState: PluginWorkState.unknown,
        leaseCount: 0,
        transition: PluginRuntimeTransition.stopping,
        generationResidency: PluginGenerationResidency.normal,
        signInCheckDue: false,
      ),
    );
  }

  @override
  void commitDisable({required String pluginId}) {
    _current = [
      _IdleLifecycleRepository._snapshot(
        state: const PluginRuntimeDisabled(),
        workState: PluginWorkState.unknown,
        leaseCount: 0,
        accessGate: PluginRuntimeAccessGate.disabled,
        startAllowed: false,
      ),
    ];
    _snapshots.add(snapshot);
    throw StateError("commit invariant failed");
  }

  @override
  void rollbackDisable({required String pluginId}) {
    rollbackCalls++;
  }
}

class _CommandLifecycleRepository({
  required var PluginSetupStatus inspectionResult,
  required final Completer<void>? inspectionGate,
  required var String? startFailureMessage,
}) implements PluginLifecycleRepository {
  final StreamController<List<PluginRuntimeSnapshot>> _snapshots = StreamController.broadcast(sync: true);
  PluginRuntimeSnapshot _current = const PluginRuntimeSnapshot(
    pluginId: "one",
    projectOwnership: PluginProjectOwnership.native,
    setup: PluginSetupNotInspected(),
    setupSource: PluginSetupSource.inspection,
    accessGate: PluginRuntimeAccessGate.disabled,
    startAllowed: false,
    generation: null,
    state: PluginRuntimeDisabled(),
    workState: PluginWorkState.unknown,
    leaseCount: 0,
    transition: PluginRuntimeTransition.none,
    generationResidency: PluginGenerationResidency.normal,
    signInCheckDue: false,
  );
  int inspectCalls = 0;
  int startCalls = 0;
  int restartCalls = 0;
  int prepareDisableCalls = 0;
  int installCalls = 0;
  final List<bool> installUpgradeFlags = [];
  List<RuntimeProvisionProgress> installEvents = const [];

  /// Replaces [installEvents] for a test that feeds the install step by step.
  StreamController<RuntimeProvisionProgress>? installController;
  Completer<void>? installGate;
  bool needsUpgrade = false;
  Completer<void>? upgradeGate;

  /// Plugins whose upgrade check throws, listed next to "one".
  final Map<String, Object> upgradeErrors = {};
  final List<String> upgradeQueries = [];
  StreamController<PluginAuthenticationEvent> authenticationEvents = StreamController<PluginAuthenticationEvent>();
  int authenticationCalls = 0;
  bool authenticationAborted = false;
  PluginRuntimeAuthenticationContinuationResult authenticationContinuationResult =
      const PluginRuntimeAuthenticationContinuationApplied();
  final List<({String pluginId, int generation, Uri redirectUri})> authenticationRedirects = [];
  final List<({String pluginId, int generation, String code})> authenticationCodes = [];
  Object? inspectionError;

  final List<PluginAuthenticationTarget> authenticationTargets = [];
  final List<bool> acceptedBrowserReturns = [];
  final List<String> forgottenAccounts = [];

  Completer<void>? forgetGate;

  @override
  Future<void> forgetAccount({required String pluginId, required String accountId}) async {
    forgottenAccounts.add("$pluginId/$accountId");
    await forgetGate?.future;
  }

  @override
  PluginRuntimeAuthenticationOperation authenticate({
    required bool acceptsBrowserReturn,
    required String pluginId,
    required PluginAuthenticationTarget target,
  }) {
    authenticationCalls++;
    authenticationTargets.add(target);
    acceptedBrowserReturns.add(acceptsBrowserReturn);
    final events = authenticationEvents;
    return PluginRuntimeAuthenticationOperation(
      events: events.stream,
      abort: () {
        authenticationAborted = true;
        if (events.isClosed) return;
        events
          ..addError(const PluginStartAbortedException())
          ..close();
      },
      generation: authenticationCalls,
    );
  }

  @override
  Future<PluginRuntimeAuthenticationContinuationResult> submitAuthenticationRedirect({
    required String pluginId,
    required int generation,
    required Uri redirectUri,
  }) async {
    authenticationRedirects.add((pluginId: pluginId, generation: generation, redirectUri: redirectUri));
    return authenticationContinuationResult;
  }

  @override
  Future<PluginRuntimeAuthenticationContinuationResult> submitAuthenticationCode({
    required String pluginId,
    required int generation,
    required String code,
  }) async {
    authenticationCodes.add((pluginId: pluginId, generation: generation, code: code));
    return authenticationContinuationResult;
  }

  @override
  Stream<RuntimeProvisionProgress> installRuntime({required String pluginId, required bool isUpgrade}) async* {
    installCalls++;
    installUpgradeFlags.add(isUpgrade);
    await installGate?.future;
    yield* installController?.stream ?? Stream.fromIterable(installEvents);
  }

  @override
  Future<bool> needsManagedRuntimeUpgrade({required String pluginId}) async {
    upgradeQueries.add(pluginId);
    await upgradeGate?.future;
    if (upgradeErrors[pluginId] case final error?) throw error;
    return needsUpgrade;
  }

  @override
  List<PluginRuntimeSnapshot> get snapshot => [
    _current,
    for (final pluginId in upgradeErrors.keys)
      PluginRuntimeSnapshot(
        pluginId: pluginId,
        projectOwnership: _current.projectOwnership,
        setup: _current.setup,
        setupSource: _current.setupSource,
        accessGate: _current.accessGate,
        startAllowed: _current.startAllowed,
        generation: null,
        state: _current.state,
        workState: _current.workState,
        leaseCount: 0,
        transition: _current.transition,
        generationResidency: _current.generationResidency,
        signInCheckDue: false,
      ),
  ];

  @override
  Stream<List<PluginRuntimeSnapshot>> get snapshots => _snapshots.stream;

  @override
  void applyAccess({required Set<String> eligiblePluginIds, required Set<String> startAllowedPluginIds}) {
    final enabled = eligiblePluginIds.contains("one");
    final startAllowed = startAllowedPluginIds.contains("one");
    _current = _copySnapshot(
      setup: _current.setup,
      accessGate: enabled ? PluginRuntimeAccessGate.enabled : PluginRuntimeAccessGate.disabled,
      startAllowed: startAllowed,
      state: !enabled
          ? const PluginRuntimeDisabled()
          : !startAllowed
          ? const PluginRuntimeBlocked()
          : _current.state is PluginRuntimeActive
          ? const PluginRuntimeActive()
          : const PluginRuntimeDormant(),
      transition: PluginRuntimeTransition.none,
      generationResidency: PluginGenerationResidency.normal,
    );
    _publish();
  }

  @override
  Future<Map<String, PluginSetupStatus>> inspect({
    required Set<String> pluginIds,
    required bool markUnselectedNotInspected,
  }) async {
    inspectCalls++;
    await inspectionGate?.future;
    final currentInspectionError = inspectionError;
    if (currentInspectionError != null) throw currentInspectionError;
    _current = _copySnapshot(
      setup: inspectionResult,
      accessGate: _current.accessGate,
      startAllowed: _current.startAllowed,
      state: _current.state,
      transition: PluginRuntimeTransition.none,
      generationResidency: PluginGenerationResidency.normal,
    );
    _publish();
    return {"one": inspectionResult};
  }

  /// Whether a start finds the plugin running already.
  bool alreadyRunning = false;
  int restartAfterSignInAgainCalls = 0;

  /// Whether the restart after signing in again finds the plugin busy.
  bool busy = false;

  @override
  Future<PluginRuntimeCommandResult> restartAfterSignInAgain({required String pluginId}) async {
    restartAfterSignInAgainCalls++;
    if (busy) {
      return PluginRuntimeCommandConflict(
        snapshot: _runtimeSnapshot(),
        reasons: const [PluginRuntimeConflictReason.busy],
      );
    }
    return PluginRuntimeCommandApplied(snapshot: _runtimeSnapshot());
  }

  @override
  Future<PluginRuntimeCommandResult> start({required String pluginId}) async {
    startCalls++;
    if (alreadyRunning) return PluginRuntimeCommandCurrent(snapshot: _runtimeSnapshot());
    final failureMessage = startFailureMessage;
    if (failureMessage != null) {
      return PluginRuntimeCommandFailed(snapshot: _runtimeSnapshot(), message: failureMessage);
    }
    _current = _copySnapshot(
      setup: _current.setup,
      accessGate: _current.accessGate,
      startAllowed: _current.startAllowed,
      state: const PluginRuntimeActive(),
      transition: PluginRuntimeTransition.none,
      generationResidency: PluginGenerationResidency.normal,
    );
    _publish();
    return PluginRuntimeCommandApplied(snapshot: _runtimeSnapshot());
  }

  @override
  Future<PluginRuntimeCommandResult> restart({
    required String pluginId,
    required PluginStopIntent intent,
  }) async {
    restartCalls++;
    return await start(pluginId: pluginId);
  }

  @override
  Future<PluginRuntimeCommandResult> prepareDisable({
    required String pluginId,
    required PluginStopIntent intent,
  }) async {
    prepareDisableCalls++;
    _current = _copySnapshot(
      setup: _current.setup,
      accessGate: PluginRuntimeAccessGate.draining,
      startAllowed: _current.startAllowed,
      state: const PluginRuntimeStopping(),
      transition: PluginRuntimeTransition.stopping,
      generationResidency: PluginGenerationResidency.normal,
    );
    _publish();
    return PluginRuntimeCommandApplied(snapshot: _runtimeSnapshot());
  }

  @override
  void commitDisable({required String pluginId}) {
    _current = _copySnapshot(
      setup: _current.setup,
      accessGate: PluginRuntimeAccessGate.disabled,
      startAllowed: false,
      state: const PluginRuntimeDisabled(),
      transition: PluginRuntimeTransition.none,
      generationResidency: PluginGenerationResidency.normal,
    );
    _publish();
  }

  @override
  void rollbackDisable({required String pluginId}) => throw UnsupportedError("unused");

  PluginRuntimeSnapshot _copySnapshot({
    required PluginSetupStatus setup,
    required PluginRuntimeAccessGate accessGate,
    required bool startAllowed,
    required PluginRuntimeState state,
    required PluginRuntimeTransition transition,
    required PluginGenerationResidency generationResidency,
  }) {
    return PluginRuntimeSnapshot(
      pluginId: "one",
      projectOwnership: PluginProjectOwnership.native,
      setup: setup,
      setupSource: PluginSetupSource.inspection,
      accessGate: accessGate,
      startAllowed: startAllowed,
      generation: _current.generation,
      state: state,
      workState: PluginWorkState.unknown,
      leaseCount: 0,
      transition: transition,
      generationResidency: generationResidency,
      signInCheckDue: false,
    );
  }

  PluginRuntimeSnapshot _runtimeSnapshot() => PluginRuntimeSnapshot(
    pluginId: "one",
    projectOwnership: PluginProjectOwnership.native,
    setup: _current.setup,
    setupSource: _current.setupSource,
    accessGate: _current.accessGate,
    startAllowed: _current.startAllowed,
    generation: 1,
    state: _current.state,
    workState: _current.workState,
    leaseCount: _current.leaseCount,
    transition: _current.transition,
    generationResidency: _current.generationResidency,
    signInCheckDue: _current.signInCheckDue,
  );

  void _publish() => _snapshots.add(snapshot);

  Future<void> dispose() => _snapshots.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MutableBridgeSettingsRepository({required var BridgeSettings settings}) implements BridgeSettingsRepository {
  Completer<void>? saveGate;
  Object? saveError;
  int loadCalls = 0;
  final Completer<void> saveStarted = Completer<void>();

  @override
  BridgeSettings get currentSettings => settings;

  @override
  Future<BridgeSettings> loadSettings() async {
    loadCalls++;
    return settings;
  }

  @override
  Future<BridgeSettings> mutateSettings({
    required BridgeSettings Function({required BridgeSettings current}) mutation,
  }) async {
    loadCalls++;
    final updated = mutation(current: settings);
    if (!saveStarted.isCompleted) saveStarted.complete();
    await saveGate?.future;
    final error = saveError;
    if (error != null) throw error;
    return settings = updated;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ControllablePluginIdleTimerScheduler() implements PluginIdleTimerScheduler {
  final List<_ControllablePluginIdleTimer> timers = [];

  @override
  Timer schedule({required Duration duration, required void Function() onElapsed}) {
    final timer = _ControllablePluginIdleTimer(duration: duration, onElapsed: onElapsed);
    timers.add(timer);
    return timer;
  }
}

class _ControllablePluginIdleTimer({required final Duration duration, required final void Function() _onElapsed})
    implements Timer {
  bool _isActive = true;

  void elapse() {
    if (!_isActive) return;
    _isActive = false;
    _onElapsed();
  }

  @override
  void cancel() => _isActive = false;

  @override
  bool get isActive => _isActive;

  @override
  int get tick => _isActive ? 0 : 1;
}

Future<void> _waitFor(bool Function() predicate) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (predicate()) return;
    await Future<void>.delayed(Duration.zero);
  }
  throw StateError("condition was not reached");
}

Future<void> _waitUntil(bool Function() predicate) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    if (predicate()) return;
    await Future<void>.delayed(Duration.zero);
  }
  throw StateError("condition did not become true");
}

class _GatedInspectionRepository({required super.runtime, required final Map<String, Completer<void>> gates})
    extends PluginLifecycleRepository {
  final List<String> inspected = [];

  @override
  Future<Map<String, PluginSetupStatus>> inspect({
    required Set<String> pluginIds,
    required bool markUnselectedNotInspected,
  }) async {
    final id = pluginIds.single;
    inspected.add(id);
    await (gates[id] ?? fail("no inspection gate for $id")).future;
    return await super.inspect(pluginIds: pluginIds, markUnselectedNotInspected: markUnselectedNotInspected);
  }
}
