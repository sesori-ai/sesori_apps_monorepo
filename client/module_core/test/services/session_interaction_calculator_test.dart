import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const calculator = SessionInteractionCalculator();
  const config = ServerConnectionConfig(relayUrl: "relay.example", authToken: null, bridgeId: null);
  const health = HealthResponse(healthy: true, version: "1.8.0", filesystemAccessDegraded: false);
  const connected = ConnectionStatus.connected(config: config, health: health);

  for (final setup in PluginSetupState.values) {
    for (final runtime in PluginRuntimeState.values) {
      test("$setup / $runtime admission", () {
        final state = calculator.calculate(
          pluginId: "harness",
          managementResult: managementFixture(setup: setup, runtime: runtime),
          connectionStatus: connected,
          previous: null,
        );
        expect(state.canInteract, setup == PluginSetupState.ready && runtime.isRoutable);
        if (runtime == PluginRuntimeState.disabled) {
          expect((state as SessionInteractionBlocked).reason, SessionInteractionBlockedReason.disabled);
        } else if (setup == PluginSetupState.authenticationRequired) {
          final blocked = state as SessionInteractionBlocked;
          expect(blocked.reason, SessionInteractionBlockedReason.authenticationRequired);
          expect(blocked.displayName, "Test harness");
          expect(blocked.actionHint, "Open harness settings");
        }
      });
    }
  }

  test("missing harness never falls back to another ready entry", () {
    expect(
      calculator.calculate(
        pluginId: "not-registered",
        managementResult: managementFixture(setup: PluginSetupState.ready, runtime: PluginRuntimeState.active),
        connectionStatus: connected,
        previous: null,
      ),
      isA<SessionInteractionBlocked>().having(
        (state) => state.reason,
        "reason",
        SessionInteractionBlockedReason.missingHarness,
      ),
    );
  });

  test("loading, failure and unsupported remain distinct", () {
    for (final result in <PluginManagementLoadResult?>[null, const PluginManagementLoadResult.loading()]) {
      expect(
        calculator.calculate(
          pluginId: "harness",
          managementResult: result,
          connectionStatus: connected,
          previous: null,
        ),
        isA<SessionInteractionChecking>(),
      );
    }
    final loadError = ApiError.generic();
    expect(
      calculator.calculate(
        pluginId: "harness",
        managementResult: PluginManagementLoadResult.failure(error: loadError),
        connectionStatus: connected,
        previous: null,
      ),
      isA<SessionInteractionBlocked>()
          .having(
            (state) => state.reason,
            "reason",
            SessionInteractionBlockedReason.statusCheckFailed,
          )
          .having((state) => state.refreshError, "original error", same(loadError)),
    );
    expect(
      calculator.calculate(
        pluginId: "harness",
        managementResult: const PluginManagementLoadResult.unsupported(),
        connectionStatus: connected,
        previous: null,
      ),
      isA<SessionInteractionLegacyUnverified>(),
    );
  });

  test("disconnect and reconnect preserve availability until management reports a result", () {
    final previousStates = [
      const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
      const SessionInteractionState.legacyUnverified(),
      const SessionInteractionState.checking(),
      for (final reason in SessionInteractionBlockedReason.values)
        SessionInteractionState.blocked(
          reason: reason,
          displayName: "Test harness",
          actionHint: null,
          refreshError: null,
        ),
    ];
    for (final status in [
      const ConnectionStatus.disconnected(),
      const ConnectionStatus.connectionLost(config: config),
      const ConnectionStatus.reconnecting(config: config),
      const ConnectionStatus.bridgeOffline(config: config),
      connected,
    ]) {
      for (final result in <PluginManagementLoadResult?>[null, const PluginManagementLoadResult.loading()]) {
        for (final previous in previousStates) {
          expect(
            calculator.calculate(
              pluginId: "harness",
              managementResult: result,
              connectionStatus: status,
              previous: previous,
            ),
            previous,
            reason: "$status / $result must preserve $previous",
          );
        }
      }
    }
  });

  test("a confirmed disable after reconnect replaces previous availability", () {
    final result = calculator.calculate(
      pluginId: "harness",
      managementResult: managementFixture(setup: PluginSetupState.ready, runtime: PluginRuntimeState.disabled),
      connectionStatus: connected,
      previous: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
    );
    expect(
      result,
      isA<SessionInteractionBlocked>().having(
        (state) => state.reason,
        "reason",
        SessionInteractionBlockedReason.disabled,
      ),
    );
    expect(result.canInteract, isFalse);
  });

  test("retained refresh error preserves the decision and original error", () {
    final error = ApiError.generic();
    final fixture = managementFixture(
      setup: PluginSetupState.ready,
      runtime: PluginRuntimeState.degraded,
    ) as PluginManagementLoadResultSupported;
    final result = calculator.calculate(
      pluginId: "harness",
      managementResult: PluginManagementLoadResult.supported(response: fixture.response, refreshError: error),
      connectionStatus: connected,
      previous: null,
    );
    expect(result.canInteract, isTrue);
    expect(
      result,
      isA<SessionInteractionAvailable>()
          .having((state) => state.displayName, "displayName", "Test harness")
          .having((state) => state.refreshError, "refreshError", same(error)),
    );
  });

  test("a harness the bridge is installing is blocked as installing, not as missing", () {
    final installing = switch (managementFixture(
      setup: PluginSetupState.runtimeMissing,
      runtime: PluginRuntimeState.blocked,
    )) {
      PluginManagementLoadResultSupported(:final response) => PluginManagementLoadResult.supported(
        response: response.copyWith(
          plugins: [
            for (final plugin in response.plugins) plugin.copyWith(installActivity: PluginInstallActivity.inProgress),
          ],
        ),
        refreshError: null,
      ),
      final other => fail("expected a supported fixture, got $other"),
    };

    final state = calculator.calculate(
      pluginId: "harness",
      managementResult: installing,
      connectionStatus: connected,
      previous: null,
    );

    expect(
      state,
      isA<SessionInteractionBlocked>()
          .having((state) => state.reason, "reason", SessionInteractionBlockedReason.installing)
          .having((state) => state.displayName, "displayName", "Test harness")
          .having((state) => state.actionHint, "actionHint", isNull),
    );
  });

  test("a ready harness's failed start reason replaces the generic console hint", () {
    const generic = "Check the bridge console and restart the bridge to retry this plugin.";
    for (final (setup, failureReason, expected) in [
      (PluginSetupState.ready, "Remove the flag.", "Remove the flag."),
      (PluginSetupState.ready, null, generic),
      // A setup that is not ready keeps the hint that unblocks it.
      (PluginSetupState.authenticationRequired, "Remove the flag.", generic),
    ]) {
      final result = calculator.calculate(
        pluginId: "harness",
        managementResult: managementFixture(
          setup: setup,
          runtime: PluginRuntimeState.failed,
          runtimeActionHint: generic,
          failureReason: failureReason,
        ),
        connectionStatus: connected,
        previous: null,
      );
      expect(result, isA<SessionInteractionBlocked>().having((state) => state.actionHint, "actionHint", expected));
    }
  });
}

PluginManagementLoadResult managementFixture({
  required PluginSetupState setup,
  required PluginRuntimeState runtime,
  String pluginId = "harness",
  String actionHint = "Open harness settings",
  String? runtimeActionHint,
  String? failureReason,
  List<HarnessAccountSummary> accounts = const [],
}) => PluginManagementLoadResult.supported(
  response: PluginManagementResponse(
    snapshotToken: "test",
    bridgeId: "bridge",
    defaultPluginId: pluginId,
    defaultIdleTimeoutMins: 45,
    plugins: [
      PluginManagementMetadata(
        setup: PluginSetupMetadata(
          id: pluginId,
          displayName: "Test harness",
          state: setup,
          runtimeVersion: null,
          newerRuntimeVersion: null,
          actionHint: actionHint,
        ),
        runtimeState: runtime,
        workState: PluginManagementWorkState.idle,
        installActivity: PluginInstallActivity.idle,
        installProgress: null,
        idleTimeoutMins: 45,
        hasIdleTimeoutOverride: false,
        managementCapabilities: const {},
        mcpScopes: null,
        actionHint: runtimeActionHint,
        failureReason: failureReason,
        accounts: accounts,
        accountsSupport: null,
        accountDefaultName: null,
        accountRemovalNotice: null,
        computerAccountEmail: null,
      ),
    ],
  ),
  refreshError: null,
);
