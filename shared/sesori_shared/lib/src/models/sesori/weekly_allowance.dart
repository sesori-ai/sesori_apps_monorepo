import "package:freezed_annotation/freezed_annotation.dart";

part "weekly_allowance.freezed.dart";
part "weekly_allowance.g.dart";

/// How much of a harness login's weekly plan allowance is used, as the
/// harness last reported it.
@Freezed(fromJson: true, toJson: true)
sealed class WeeklyAllowance with _$WeeklyAllowance {
  const factory({
    required String pluginId,

    /// The harness account this allowance belongs to; null for the
    /// computer's own login.
    required String? accountId,

    /// Share of the weekly allowance used, from 0 to 100.
    required int usedPercent,

    /// When the weekly window resets, in milliseconds since the epoch; null
    /// when the harness did not say.
    required int? resetsAt,
  }) = _WeeklyAllowance;

  factory fromJson(Map<String, dynamic> json) => _$WeeklyAllowanceFromJson(json);
}

/// `GET /weekly-allowances`: the allowances the running harnesses report now.
/// A harness that reports none is left out.
@Freezed(fromJson: true, toJson: true)
sealed class WeeklyAllowanceListResponse with _$WeeklyAllowanceListResponse {
  const factory({required List<WeeklyAllowance> allowances}) = _WeeklyAllowanceListResponse;

  factory fromJson(Map<String, dynamic> json) => _$WeeklyAllowanceListResponseFromJson(json);
}
