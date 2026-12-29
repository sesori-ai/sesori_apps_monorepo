import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/plugin_lifecycle_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/plugin_warmup_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  test("starts the plugin owning the viewed session", () async {
    final sessionRepository = _FakeSessionRepository(
      lookup: ({required sessionId}) async => _storedSession(id: sessionId),
    );
    final pluginRuntime = _FakePluginRuntime();
    final service = PluginWarmupService(
      sessionRepository: sessionRepository,
      pluginLifecycleRepository: PluginLifecycleRepository(runtime: pluginRuntime),
    );

    await service.warmForSession(sessionId: "session-one");

    expect(sessionRepository.lookups, ["session-one"]);
    expect(pluginRuntime.startedPluginIds, ["opencode"]);
  });

  test("checks a signed-out harness again before starting it", () async {
    final pluginRuntime = _FakePluginRuntime()..setup = const PluginSetupAuthenticationRequired(actionHint: null);
    final service = PluginWarmupService(
      sessionRepository: _FakeSessionRepository(
        lookup: ({required sessionId}) async => _storedSession(id: sessionId),
      ),
      pluginLifecycleRepository: PluginLifecycleRepository(runtime: pluginRuntime),
    );

    await service.warmForSession(sessionId: "session-one");
    expect(pluginRuntime.recheckedPluginIds, ["opencode"]);

    pluginRuntime.setup = const PluginSetupReady();
    await service.warmForSession(sessionId: "session-one");
    expect(pluginRuntime.recheckedPluginIds, ["opencode"]);
  });

  test("starts nothing for a session the bridge does not store", () async {
    final pluginRuntime = _FakePluginRuntime();
    final service = PluginWarmupService(
      sessionRepository: _FakeSessionRepository(lookup: ({required sessionId}) async => null),
      pluginLifecycleRepository: PluginLifecycleRepository(runtime: pluginRuntime),
    );

    await service.warmForSession(sessionId: "missing");

    expect(pluginRuntime.startedPluginIds, isEmpty);
  });
}

class _FakeSessionRepository({
  final Future<StoredSession?> Function({required String sessionId})? lookup,
}) implements SessionRepository {
  final List<String> lookups = [];

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async {
    lookups.add(sessionId);
    return await lookup?.call(sessionId: sessionId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePluginRuntime() implements PluginRuntime {
  final List<String> startedPluginIds = [];
  final List<String> recheckedPluginIds = [];
  PluginSetupStatus setup = const PluginSetupReady();

  @override
  List<PluginRuntimeSnapshot> get snapshot => [_snapshot(setup: setup)];

  @override
  Future<void> recheckSignIn({required String pluginId}) async => recheckedPluginIds.add(pluginId);

  @override
  Future<PluginRuntimeCommandResult> start({required String pluginId}) async {
    startedPluginIds.add(pluginId);
    return PluginRuntimeCommandCurrent(snapshot: _snapshot(setup: setup));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

StoredSession _storedSession({required String id}) => StoredSession(
  id: id,
  backendSessionId: id,
  pluginId: "opencode",
  projectId: "project-one",
  parentSessionId: null,
  directory: "/project",
  worktreePath: null,
  branchName: null,
  isDedicated: false,
  archivedAt: null,
  baseBranch: null,
  baseCommit: null,
);

PluginRuntimeSnapshot _snapshot({required PluginSetupStatus setup}) => PluginRuntimeSnapshot(
  pluginId: "opencode",
  projectOwnership: PluginProjectOwnership.native,
  setup: setup,
  setupSource: PluginSetupSource.inspection,
  accessGate: PluginRuntimeAccessGate.enabled,
  startAllowed: true,
  generation: 1,
  state: const PluginRuntimeActive(),
  workState: PluginWorkState.idle,
  leaseCount: 0,
  transition: PluginRuntimeTransition.none,
  generationResidency: PluginGenerationResidency.normal,
  signInCheckDue: false,
);
