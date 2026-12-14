import "models/plugin_weekly_allowance.dart";

/// Optional support for reporting the weekly plan allowance. A plugin that
/// implements it also returns true from
/// `BridgePluginDescriptor.reportsWeeklyAllowance`, and emits
/// `BridgeSseWeeklyAllowanceChanged` when a turn brings a new reading.
abstract interface class WeeklyAllowancePluginApi() {
  /// The computer login's weekly allowance as the harness reports it now, or
  /// null when it reports none (an API-key login, a third-party provider, or
  /// a backend too old to say). Never guesses.
  Future<PluginWeeklyAllowance?> readWeeklyAllowance();
}
