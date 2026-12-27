import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _harness = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);
const _main = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "codex",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "scratch",
    sessionNumber: 1,
    sessionId: "orchestrator",
  ),
);

const _paired = ProjectListState.bridgeDisconnected(hasRegisteredBridges: true);
const _neverPaired = ProjectListState.bridgeDisconnected(hasRegisteredBridges: false);
const _reachable = ProjectListState.loaded(projects: []);

void main() {
  SesoriHomeSurface surface({required SesoriHomeState home, required ProjectListState projects}) =>
      SesoriHomeSurface.of(home: home, projects: projects);

  test("a launch still waiting on the computer opens the chat's placeholder, not a waiting page", () {
    for (final projects in [const ProjectListState.loading(), _reachable]) {
      expect(
        surface(home: const SesoriHomeState.loading(setupUnconfirmed: false), projects: projects),
        const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.connecting),
      );
    }
  });

  test("while the first setup may still be ahead, a waiting launch shows neither the chat nor a setup", () {
    const home = SesoriHomeState.loading(setupUnconfirmed: true);
    for (final projects in [const ProjectListState.loading(), _reachable]) {
      expect(surface(home: home, projects: projects), const SesoriHomeSurface.checkingSetup());
    }
    // What is known about the computer still shows, so nobody waits for one out of reach.
    expect(surface(home: home, projects: _neverPaired), const SesoriHomeSurface.connectSetup());
    expect(
      surface(home: home, projects: _paired),
      const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.offline),
    );
    // With no connection at all, the list fails and the computer never answers.
    expect(
      surface(
        home: home,
        projects: const ProjectListState.failed(reason: RemoteFailureReason.unknown),
      ),
      const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.connecting),
    );
  });

  test("a paired computer out of reach says so in the chat's placeholder, whatever Sesori last showed", () {
    for (final home in [
      const SesoriHomeState.loading(setupUnconfirmed: false),
      const SesoriHomeState.loadFailed(),
      const SesoriHomeState.firstRun(eligibleHarnesses: [_harness], setup: SesoriFirstRunSetup.idle()),
      const SesoriHomeState.bridgeUpdateRequired(bridgeVersion: "1.0.0", bridgeKind: BridgeKind.cli),
    ]) {
      expect(
        surface(home: home, projects: _paired),
        const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.offline),
      );
    }
  });

  test("a failed load says so in the chat's placeholder", () {
    expect(
      surface(home: const SesoriHomeState.loadFailed(), projects: _reachable),
      const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.loadFailed),
    );
  });

  test("a loaded chat stays on screen while its computer is offline", () {
    const counts = InboxCounts(profileId: "main", questions: 1, todos: 0, unread: null);
    for (final projects in [_reachable, _paired, const ProjectListState.loading()]) {
      expect(
        surface(
          home: const SesoriHomeState.chat(profile: _main, counts: counts),
          projects: projects,
        ),
        const SesoriHomeSurface.chat(profile: _main, counts: counts),
      );
    }
  });

  test("an account that never paired a computer gets the setup checklist", () {
    expect(
      surface(home: const SesoriHomeState.loading(setupUnconfirmed: false), projects: _neverPaired),
      const SesoriHomeSurface.connectSetup(),
    );
  });

  test("Sesori's first run and an outdated bridge take the page once the computer answers", () {
    expect(
      surface(
        home: const SesoriHomeState.firstRun(eligibleHarnesses: [_harness], setup: SesoriFirstRunSetup.idle()),
        projects: _reachable,
      ),
      const SesoriHomeSurface.firstRun(eligibleHarnesses: [_harness], setup: SesoriFirstRunSetup.idle()),
    );
    expect(
      surface(
        home: const SesoriHomeState.bridgeUpdateRequired(bridgeVersion: "1.0.0", bridgeKind: BridgeKind.cli),
        projects: _reachable,
      ),
      const SesoriHomeSurface.bridgeUpdate(bridgeVersion: "1.0.0"),
    );
  });
}
