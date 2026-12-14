import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../runtime/plugin_runtime.dart";
import "mappers/plugin_weekly_allowance_mapper.dart";

/// Weekly plan allowances of the running harnesses that report one. A harness
/// that is not running or fails to answer is left out.
class WeeklyAllowanceRepository({required final PluginRuntime _runtime}) {
  Future<List<WeeklyAllowance>> read() async {
    final pluginIds = _runtime.activePluginIds.where((id) => _runtime.reportsWeeklyAllowance(pluginId: id));
    final allowances = await Future.wait(pluginIds.map((pluginId) => _readOne(pluginId: pluginId)));
    return allowances.nonNulls.toList();
  }

  Future<WeeklyAllowance?> _readOne({required String pluginId}) async {
    try {
      final allowance = await _runtime.useIfActive(
        pluginId: pluginId,
        operation: _WeeklyAllowanceOperation.read,
        body: (plugin, _) async {
          if (plugin case final WeeklyAllowancePluginApi api) return await api.readWeeklyAllowance();
          Log.w("[weekly-allowance] $pluginId declares weekly allowances but does not implement reading them");
          return null;
        },
      );
      return allowance?.toShared(pluginId: pluginId);
    } on Object catch (error, stackTrace) {
      Log.w("[weekly-allowance] reading $pluginId failed", error, stackTrace);
      return null;
    }
  }
}

enum _WeeklyAllowanceOperation() {
  read,
}
