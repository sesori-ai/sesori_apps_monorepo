import "dart:async";

import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

/// A harness whose activity can't be read, so one that is asked always counts
/// as not having said what it runs.
class _UnreadablePlugin() extends FakeBridgePlugin {
  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => throw StateError("no answer");
}

void main() {
  Future<List<bool>> readsFailed({required PluginRuntime runtime, required FakeBridgePlugin plugin}) async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final repository = singlePluginSessionRepository(
      plugin: plugin,
      runtime: runtime,
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
    );
    return [for (final work in await repository.restartImpacts()) work.activityReadFailed];
  }

  for (final (what, check, gate) in [
    ("switched off", const PluginSetupReady(), PluginRuntimeAccessGate.disabled),
    ("not installed", const PluginSetupRuntimeMissing(actionHint: null), PluginRuntimeAccessGate.enabled),
    ("not signed in", const PluginSetupAuthenticationRequired(actionHint: null), PluginRuntimeAccessGate.enabled),
  ]) {
    test("a harness that is $what is not asked, so its read can't fail", () async {
      final plugin = _UnreadablePlugin();
      addTearDown(plugin.close);
      final runtime = createUncheckedTestPluginRuntime(api: plugin, checks: [check]);
      addTearDown(runtime.dispose);
      await runtime.inspectSetup(pluginIds: {plugin.id}, markUnselectedNotInspected: false);
      runtime.applyAccess(entries: [PluginRuntimeAccess(pluginId: plugin.id, gate: gate, startAllowed: false)]);

      expect(await readsFailed(runtime: runtime, plugin: plugin), isEmpty);
    });
  }

  test("a harness counts as unread only once it runs, not while it is stopped or starts", () async {
    final plugin = _UnreadablePlugin();
    addTearDown(plugin.close);
    final started = Completer<void>();
    final runtime = createUncheckedTestPluginRuntime(
      api: plugin,
      checks: [const PluginSetupReady()],
      startGate: started.future,
    );
    addTearDown(runtime.dispose);
    await runtime.inspectSetup(pluginIds: {plugin.id}, markUnselectedNotInspected: false);
    runtime.applyAccess(
      entries: [PluginRuntimeAccess(pluginId: plugin.id, gate: PluginRuntimeAccessGate.enabled, startAllowed: true)],
    );
    expect(await readsFailed(runtime: runtime, plugin: plugin), isEmpty);

    final use = runtime.use<void>(
      pluginId: plugin.id,
      operation: SessionOperation.getProjectActivitySummaries,
      body: (_) async {},
    );
    await pumpEventQueue();
    expect(runtime.snapshot.single.state, isA<PluginRuntimeStarting>());
    expect(await readsFailed(runtime: runtime, plugin: plugin), isEmpty);

    started.complete();
    await use;
    expect(await readsFailed(runtime: runtime, plugin: plugin), [true]);
  });
}
