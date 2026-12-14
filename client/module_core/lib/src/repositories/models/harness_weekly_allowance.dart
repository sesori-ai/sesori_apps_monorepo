import "package:freezed_annotation/freezed_annotation.dart";

part "harness_weekly_allowance.freezed.dart";

/// How much of the computer login's weekly plan allowance is left on one
/// harness.
@Freezed()
sealed class HarnessWeeklyAllowance with _$HarnessWeeklyAllowance {
  const factory({
    required String pluginId,
    required String displayName,

    /// From 0 to 100.
    required int percentLeft,

    /// When the weekly window resets; null when the harness did not say.
    required DateTime? resetsAt,
  }) = _HarnessWeeklyAllowance;
}
