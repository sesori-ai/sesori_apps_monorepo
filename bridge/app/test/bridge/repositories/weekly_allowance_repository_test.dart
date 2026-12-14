import "package:sesori_bridge/src/repositories/weekly_allowance_repository.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/plugin_runtime_test_support.dart";

void main() {
  test("reads running plugins that report allowances and leaves out the rest", () async {
    final reporting = _AllowancePlugin(
      pluginId: "claude-code",
      read: () async => PluginWeeklyAllowance(
        usedPercent: 38,
        resetsAt: DateTime.utc(2026, 12, 18, 9),
        readStartedAt: DateTime.utc(2026, 12, 14, 12),
      ),
    );
    final failing = _AllowancePlugin(pluginId: "codex", read: () async => throw StateError("usageUnavailable"));
    final empty = _AllowancePlugin(pluginId: "empty", read: () async => null);
    final stopped = _AllowancePlugin(pluginId: "stopped", read: () async => fail("a stopped plugin is not read"));
    final undeclared = _AllowancePlugin(pluginId: "undeclared", read: () async => fail("only declared plugins"));
    final runtime = createTestPluginRuntime(plugins: [reporting, failing, empty, stopped, undeclared])
      ..weeklyAllowancePluginIds.addAll({"claude-code", "codex", "empty", "stopped"})
      ..stoppedPluginIds.add("stopped");
    addTearDown(runtime.dispose);

    final allowances = await WeeklyAllowanceRepository(runtime: runtime).read();

    expect(allowances, [
      WeeklyAllowance(
        pluginId: "claude-code",
        accountId: null,
        usedPercent: 38,
        resetsAt: DateTime.utc(2026, 12, 18, 9).millisecondsSinceEpoch,
      ),
    ]);
  });
}

class _AllowancePlugin({required final String pluginId, required final Future<PluginWeeklyAllowance?> Function() _read})
    extends FakeBridgePlugin
    implements WeeklyAllowancePluginApi {
  @override
  String get id => pluginId;

  @override
  Future<PluginWeeklyAllowance?> readWeeklyAllowance() => _read();
}
