// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'duty_tool_arguments.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreateDutyArguments {

 String get name; String? get category; List<String>? get projects; String? get owner; DutyScheduleArgument? get schedule;@JsonKey(name: "time_zone") String? get timeZone; String? get script;@JsonKey(name: "every_minutes") int? get everyMinutes;@JsonKey(name: "item_name") String? get itemName;@JsonKey(name: "item_summary") String? get itemSummary;@JsonKey(name: "item_details") String? get itemDetails;@JsonKey(name: "item_subtasks") List<String>? get itemSubtasks;@JsonKey(name: "secret_id") String? get secretId; String? get command;





@override
String toString() {
  final _this = this as CreateDutyArguments;
  return 'CreateDutyArguments(name: ${_this.name}, category: ${_this.category}, projects: ${_this.projects}, owner: ${_this.owner}, schedule: ${_this.schedule}, timeZone: ${_this.timeZone}, script: ${_this.script}, everyMinutes: ${_this.everyMinutes}, itemName: ${_this.itemName}, itemSummary: ${_this.itemSummary}, itemDetails: ${_this.itemDetails}, itemSubtasks: ${_this.itemSubtasks}, secretId: ${_this.secretId}, command: ${_this.command})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _CreateDutyArguments implements CreateDutyArguments {
  const _CreateDutyArguments({required this.name, required this.category, required  List<String>? projects, required this.owner, required this.schedule, @JsonKey(name: "time_zone") required this.timeZone, required this.script, @JsonKey(name: "every_minutes") required this.everyMinutes, @JsonKey(name: "item_name") required this.itemName, @JsonKey(name: "item_summary") required this.itemSummary, @JsonKey(name: "item_details") required this.itemDetails, @JsonKey(name: "item_subtasks") required  List<String>? itemSubtasks, @JsonKey(name: "secret_id") required this.secretId, required this.command}): _projects = projects,_itemSubtasks = itemSubtasks;
  factory _CreateDutyArguments.fromJson(Map<String, dynamic> json) => _$CreateDutyArgumentsFromJson(json);

@override final  String name;
@override final  String? category;
 final  List<String>? _projects;
@override List<String>? get projects {
  final value = _projects;
  if (value == null) return null;
  if (_projects is EqualUnmodifiableListView) return _projects;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? owner;
@override final  DutyScheduleArgument? schedule;
@override@JsonKey(name: "time_zone") final  String? timeZone;
@override final  String? script;
@override@JsonKey(name: "every_minutes") final  int? everyMinutes;
@override@JsonKey(name: "item_name") final  String? itemName;
@override@JsonKey(name: "item_summary") final  String? itemSummary;
@override@JsonKey(name: "item_details") final  String? itemDetails;
 final  List<String>? _itemSubtasks;
@override@JsonKey(name: "item_subtasks") List<String>? get itemSubtasks {
  final value = _itemSubtasks;
  if (value == null) return null;
  if (_itemSubtasks is EqualUnmodifiableListView) return _itemSubtasks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(name: "secret_id") final  String? secretId;
@override final  String? command;






@override
String toString() {
    return 'CreateDutyArguments(name: $name, category: $category, projects: $projects, owner: $owner, schedule: $schedule, timeZone: $timeZone, script: $script, everyMinutes: $everyMinutes, itemName: $itemName, itemSummary: $itemSummary, itemDetails: $itemDetails, itemSubtasks: $itemSubtasks, secretId: $secretId, command: $command)';
}


}





/// @nodoc
mixin _$UpdateDutyArguments {

@JsonKey(name: "duty_id") String get dutyId; String? get name; String? get category; List<String>? get projects; String? get owner; DutyScheduleArgument? get schedule;@JsonKey(name: "time_zone") String? get timeZone; String? get script;@JsonKey(name: "every_minutes") int? get everyMinutes;@JsonKey(name: "item_name") String? get itemName;@JsonKey(name: "item_summary") String? get itemSummary;@JsonKey(name: "item_details") String? get itemDetails;@JsonKey(name: "item_subtasks") List<String>? get itemSubtasks; bool? get enabled;@JsonKey(name: "secret_id") String? get secretId; String? get command;





@override
String toString() {
  final _this = this as UpdateDutyArguments;
  return 'UpdateDutyArguments(dutyId: ${_this.dutyId}, name: ${_this.name}, category: ${_this.category}, projects: ${_this.projects}, owner: ${_this.owner}, schedule: ${_this.schedule}, timeZone: ${_this.timeZone}, script: ${_this.script}, everyMinutes: ${_this.everyMinutes}, itemName: ${_this.itemName}, itemSummary: ${_this.itemSummary}, itemDetails: ${_this.itemDetails}, itemSubtasks: ${_this.itemSubtasks}, enabled: ${_this.enabled}, secretId: ${_this.secretId}, command: ${_this.command})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateDutyArguments implements UpdateDutyArguments {
  const _UpdateDutyArguments({@JsonKey(name: "duty_id") required this.dutyId, required this.name, required this.category, required  List<String>? projects, required this.owner, required this.schedule, @JsonKey(name: "time_zone") required this.timeZone, required this.script, @JsonKey(name: "every_minutes") required this.everyMinutes, @JsonKey(name: "item_name") required this.itemName, @JsonKey(name: "item_summary") required this.itemSummary, @JsonKey(name: "item_details") required this.itemDetails, @JsonKey(name: "item_subtasks") required  List<String>? itemSubtasks, required this.enabled, @JsonKey(name: "secret_id") required this.secretId, required this.command}): _projects = projects,_itemSubtasks = itemSubtasks;
  factory _UpdateDutyArguments.fromJson(Map<String, dynamic> json) => _$UpdateDutyArgumentsFromJson(json);

@override@JsonKey(name: "duty_id") final  String dutyId;
@override final  String? name;
@override final  String? category;
 final  List<String>? _projects;
@override List<String>? get projects {
  final value = _projects;
  if (value == null) return null;
  if (_projects is EqualUnmodifiableListView) return _projects;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? owner;
@override final  DutyScheduleArgument? schedule;
@override@JsonKey(name: "time_zone") final  String? timeZone;
@override final  String? script;
@override@JsonKey(name: "every_minutes") final  int? everyMinutes;
@override@JsonKey(name: "item_name") final  String? itemName;
@override@JsonKey(name: "item_summary") final  String? itemSummary;
@override@JsonKey(name: "item_details") final  String? itemDetails;
 final  List<String>? _itemSubtasks;
@override@JsonKey(name: "item_subtasks") List<String>? get itemSubtasks {
  final value = _itemSubtasks;
  if (value == null) return null;
  if (_itemSubtasks is EqualUnmodifiableListView) return _itemSubtasks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  bool? enabled;
@override@JsonKey(name: "secret_id") final  String? secretId;
@override final  String? command;






@override
String toString() {
    return 'UpdateDutyArguments(dutyId: $dutyId, name: $name, category: $category, projects: $projects, owner: $owner, schedule: $schedule, timeZone: $timeZone, script: $script, everyMinutes: $everyMinutes, itemName: $itemName, itemSummary: $itemSummary, itemDetails: $itemDetails, itemSubtasks: $itemSubtasks, enabled: $enabled, secretId: $secretId, command: $command)';
}


}





/// @nodoc
mixin _$DutyIdArguments {

@JsonKey(name: "duty_id") String get dutyId;





@override
String toString() {
  final _this = this as DutyIdArguments;
  return 'DutyIdArguments(dutyId: ${_this.dutyId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _DutyIdArguments implements DutyIdArguments {
  const _DutyIdArguments({@JsonKey(name: "duty_id") required this.dutyId});
  factory _DutyIdArguments.fromJson(Map<String, dynamic> json) => _$DutyIdArgumentsFromJson(json);

@override@JsonKey(name: "duty_id") final  String dutyId;






@override
String toString() {
    return 'DutyIdArguments(dutyId: $dutyId)';
}


}





/// @nodoc
mixin _$RelativeScheduleArguments {

 int get minutes;





@override
String toString() {
  final _this = this as RelativeScheduleArguments;
  return 'RelativeScheduleArguments(minutes: ${_this.minutes})';
}


}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _RelativeScheduleArguments implements RelativeScheduleArguments {
  const _RelativeScheduleArguments({required this.minutes});
  factory _RelativeScheduleArguments.fromJson(Map<String, dynamic> json) => _$RelativeScheduleArgumentsFromJson(json);

@override final  int minutes;






@override
String toString() {
    return 'RelativeScheduleArguments(minutes: $minutes)';
}


}




// dart format on
