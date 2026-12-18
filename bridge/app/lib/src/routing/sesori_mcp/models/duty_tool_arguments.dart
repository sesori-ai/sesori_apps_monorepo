// Freezed forwards `@JsonSerializable` on a factory to the generated class.
// Checked decoding names the key that failed, so a tool error can name it.
// ignore_for_file: invalid_annotation_target

import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart" show TaskSchedule;

part "duty_tool_arguments.freezed.dart";
part "duty_tool_arguments.g.dart";

// The duty arguments reject unknown fields, as their schemas say, so a
// misspelled field fails instead of being dropped. `owner` is an agent id or
// "sesori"; the group parses it.

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CreateDutyArguments with _$CreateDutyArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String name,
    required String? category,
    required List<String>? projects,
    required String? owner,
    required TaskSchedule? schedule,
    @JsonKey(name: "time_zone") required String? timeZone,
    required String? script,
    @JsonKey(name: "every_minutes") required int? everyMinutes,
    @JsonKey(name: "item_name") required String? itemName,
    @JsonKey(name: "item_summary") required String? itemSummary,
    @JsonKey(name: "item_details") required String? itemDetails,
    @JsonKey(name: "item_subtasks") required List<String>? itemSubtasks,
    @JsonKey(name: "secret_id") required String? secretId,
  }) = _CreateDutyArguments;

  factory fromJson(Map<String, dynamic> json) => _$CreateDutyArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateDutyArguments with _$UpdateDutyArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "duty_id") required String dutyId,
    required String? name,
    required String? category,
    required List<String>? projects,
    required String? owner,
    required TaskSchedule? schedule,
    @JsonKey(name: "time_zone") required String? timeZone,
    required String? script,
    @JsonKey(name: "every_minutes") required int? everyMinutes,
    @JsonKey(name: "item_name") required String? itemName,
    @JsonKey(name: "item_summary") required String? itemSummary,
    @JsonKey(name: "item_details") required String? itemDetails,
    @JsonKey(name: "item_subtasks") required List<String>? itemSubtasks,
    required bool? enabled,
    @JsonKey(name: "secret_id") required String? secretId,
  }) = _UpdateDutyArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateDutyArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class DutyIdArguments with _$DutyIdArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({@JsonKey(name: "duty_id") required String dutyId}) = _DutyIdArguments;

  factory fromJson(Map<String, dynamic> json) => _$DutyIdArgumentsFromJson(json);
}
