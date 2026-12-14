import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

extension PluginWeeklyAllowanceMapper on PluginWeeklyAllowance {
  WeeklyAllowance toShared({required String pluginId}) => WeeklyAllowance(
    pluginId: pluginId,
    // The computer login: plugins read no other login's allowance yet.
    accountId: null,
    usedPercent: usedPercent,
    resetsAt: resetsAt?.millisecondsSinceEpoch,
  );
}
