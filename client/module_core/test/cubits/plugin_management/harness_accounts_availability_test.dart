import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

PluginManagementMetadata _plugin({required String id, required bool accounts}) => PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: id,
    displayName: id,
    state: PluginSetupState.ready,
    runtimeVersion: null,
    actionHint: null,
  ),
  runtimeState: PluginRuntimeState.active,
  workState: PluginManagementWorkState.idle,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  idleTimeoutMins: 10,
  hasIdleTimeoutOverride: false,
  managementCapabilities: {if (accounts) PluginManagementCapability.accounts},
  mcpScopes: null,
  actionHint: null,
  failureReason: null,
);

void main() {
  test("a bridge that manages accounts makes them available on any platform", () {
    for (final platform in [...BridgePlatform.values, null]) {
      expect(
        HarnessAccountsAvailability.of(
          plugin: _plugin(id: "opencode", accounts: true),
          platform: platform,
        ),
        HarnessAccountsAvailability.available,
      );
    }
  });

  test("Claude Code and Codex without accounts say why only on Windows", () {
    for (final harness in [Harness.claude, Harness.codex]) {
      final plugin = _plugin(id: harness.name, accounts: false);
      expect(
        HarnessAccountsAvailability.of(plugin: plugin, platform: BridgePlatform.windows),
        HarnessAccountsAvailability.notOnWindows,
      );
      for (final platform in [BridgePlatform.macos, BridgePlatform.linux, BridgePlatform.unknown, null]) {
        expect(HarnessAccountsAvailability.of(plugin: plugin, platform: platform), HarnessAccountsAvailability.none);
      }
    }
  });

  test("other harnesses without accounts show nothing, even on Windows", () {
    expect(
      HarnessAccountsAvailability.of(
        plugin: _plugin(id: "opencode", accounts: false),
        platform: BridgePlatform.windows,
      ),
      HarnessAccountsAvailability.none,
    );
  });

  test("the switcher's current platform is the current computer's", () {
    final state = ComputerSwitcherState(
      computers: [
        testBridgeSummary(id: "mac"),
        testBridgeSummary(id: "win", platform: BridgePlatform.windows),
      ],
      targetId: "win",
      localId: null,
      waitingCounts: const {},
    );
    expect(state.currentPlatform, BridgePlatform.windows);
    expect(
      const ComputerSwitcherState(
        computers: [],
        targetId: "gone",
        localId: null,
        waitingCounts: {},
      ).currentPlatform,
      isNull,
    );
  });
}
