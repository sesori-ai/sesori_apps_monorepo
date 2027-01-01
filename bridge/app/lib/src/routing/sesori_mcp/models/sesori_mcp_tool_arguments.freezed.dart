// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_mcp_tool_arguments.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ListTasksArguments {

@JsonKey(name: "project_id") String? get projectId;





@override
String toString() {
  final _this = this as ListTasksArguments;
  return 'ListTasksArguments(projectId: ${_this.projectId})';
}


}





/// @nodoc

@JsonSerializable(checked: true)
class _ListTasksArguments implements ListTasksArguments {
  const _ListTasksArguments({@JsonKey(name: "project_id") required this.projectId});
  factory _ListTasksArguments.fromJson(Map<String, dynamic> json) => _$ListTasksArgumentsFromJson(json);

@override@JsonKey(name: "project_id") final  String? projectId;






@override
String toString() {
    return 'ListTasksArguments(projectId: $projectId)';
}


}





/// @nodoc
mixin _$GetTaskArguments {

@JsonKey(name: "task_id") String? get taskId;





@override
String toString() {
  final _this = this as GetTaskArguments;
  return 'GetTaskArguments(taskId: ${_this.taskId})';
}


}





/// @nodoc

@JsonSerializable(checked: true)
class _GetTaskArguments implements GetTaskArguments {
  const _GetTaskArguments({@JsonKey(name: "task_id") required this.taskId});
  factory _GetTaskArguments.fromJson(Map<String, dynamic> json) => _$GetTaskArgumentsFromJson(json);

@override@JsonKey(name: "task_id") final  String? taskId;






@override
String toString() {
    return 'GetTaskArguments(taskId: $taskId)';
}


}





/// @nodoc
mixin _$TaskIdArguments {

@JsonKey(name: "task_id") String get taskId;





@override
String toString() {
  final _this = this as TaskIdArguments;
  return 'TaskIdArguments(taskId: ${_this.taskId})';
}


}





/// @nodoc

@JsonSerializable(checked: true)
class _TaskIdArguments implements TaskIdArguments {
  const _TaskIdArguments({@JsonKey(name: "task_id") required this.taskId});
  factory _TaskIdArguments.fromJson(Map<String, dynamic> json) => _$TaskIdArgumentsFromJson(json);

@override@JsonKey(name: "task_id") final  String taskId;






@override
String toString() {
    return 'TaskIdArguments(taskId: $taskId)';
}


}





/// @nodoc
mixin _$GetTaskRunTranscriptArguments {

@JsonKey(name: "task_id") String get taskId;@JsonKey(name: "run_id") String get runId;/// The previous page's `next_page`; null for the newest page.
 int? get page;





@override
String toString() {
  final _this = this as GetTaskRunTranscriptArguments;
  return 'GetTaskRunTranscriptArguments(taskId: ${_this.taskId}, runId: ${_this.runId}, page: ${_this.page})';
}


}





/// @nodoc

@JsonSerializable(checked: true)
class _GetTaskRunTranscriptArguments implements GetTaskRunTranscriptArguments {
  const _GetTaskRunTranscriptArguments({@JsonKey(name: "task_id") required this.taskId, @JsonKey(name: "run_id") required this.runId, required this.page});
  factory _GetTaskRunTranscriptArguments.fromJson(Map<String, dynamic> json) => _$GetTaskRunTranscriptArgumentsFromJson(json);

@override@JsonKey(name: "task_id") final  String taskId;
@override@JsonKey(name: "run_id") final  String runId;
/// The previous page's `next_page`; null for the newest page.
@override final  int? page;






@override
String toString() {
    return 'GetTaskRunTranscriptArguments(taskId: $taskId, runId: $runId, page: $page)';
}


}





/// @nodoc
mixin _$CreateTaskArguments {

 String get name; String get prompt; TaskSchedule get schedule;@JsonKey(name: "time_zone") String get timeZone;/// Null for the caller's project.
@JsonKey(name: "project_id") String? get projectId;@JsonKey(name: "missed_run_policy") TaskMissedRunPolicy get missedRunPolicy;@JsonKey(name: "run_mode") TaskRunMode get runMode; String? get model; String? get effort;@JsonKey(name: "approval_mode") TaskApprovalMode get approvalMode; String? get command;





@override
String toString() {
  final _this = this as CreateTaskArguments;
  return 'CreateTaskArguments(name: ${_this.name}, prompt: ${_this.prompt}, schedule: ${_this.schedule}, timeZone: ${_this.timeZone}, projectId: ${_this.projectId}, missedRunPolicy: ${_this.missedRunPolicy}, runMode: ${_this.runMode}, model: ${_this.model}, effort: ${_this.effort}, approvalMode: ${_this.approvalMode}, command: ${_this.command})';
}


}





/// @nodoc

@JsonSerializable(checked: true)
class _CreateTaskArguments implements CreateTaskArguments {
  const _CreateTaskArguments({required this.name, required this.prompt, required this.schedule, @JsonKey(name: "time_zone") required this.timeZone, @JsonKey(name: "project_id") required this.projectId, @JsonKey(name: "missed_run_policy") this.missedRunPolicy = TaskMissedRunPolicy.runWhenBack, @JsonKey(name: "run_mode") this.runMode = const TaskRunMode.newSession(), required this.model, required this.effort, @JsonKey(name: "approval_mode") this.approvalMode = TaskApprovalMode.ask, required this.command});
  factory _CreateTaskArguments.fromJson(Map<String, dynamic> json) => _$CreateTaskArgumentsFromJson(json);

@override final  String name;
@override final  String prompt;
@override final  TaskSchedule schedule;
@override@JsonKey(name: "time_zone") final  String timeZone;
/// Null for the caller's project.
@override@JsonKey(name: "project_id") final  String? projectId;
@override@JsonKey(name: "missed_run_policy") final  TaskMissedRunPolicy missedRunPolicy;
@override@JsonKey(name: "run_mode") final  TaskRunMode runMode;
@override final  String? model;
@override final  String? effort;
@override@JsonKey(name: "approval_mode") final  TaskApprovalMode approvalMode;
@override final  String? command;






@override
String toString() {
    return 'CreateTaskArguments(name: $name, prompt: $prompt, schedule: $schedule, timeZone: $timeZone, projectId: $projectId, missedRunPolicy: $missedRunPolicy, runMode: $runMode, model: $model, effort: $effort, approvalMode: $approvalMode, command: $command)';
}


}





/// @nodoc
mixin _$UpdateTaskArguments {

@JsonKey(name: "task_id") String get taskId; String? get name; String? get prompt;@JsonKey(name: "command_arguments") String? get commandArguments; TaskSchedule? get schedule;@JsonKey(name: "time_zone") String? get timeZone;@JsonKey(name: "missed_run_policy") TaskMissedRunPolicy? get missedRunPolicy;@JsonKey(name: "run_mode") TaskRunMode? get runMode; String? get model; String? get effort;@JsonKey(name: "approval_mode") TaskApprovalMode? get approvalMode; String? get command;/// Strict-schema providers send false for a field they leave out.
@JsonKey(name: "remove_command") bool get removeCommand;





@override
String toString() {
  final _this = this as UpdateTaskArguments;
  return 'UpdateTaskArguments(taskId: ${_this.taskId}, name: ${_this.name}, prompt: ${_this.prompt}, commandArguments: ${_this.commandArguments}, schedule: ${_this.schedule}, timeZone: ${_this.timeZone}, missedRunPolicy: ${_this.missedRunPolicy}, runMode: ${_this.runMode}, model: ${_this.model}, effort: ${_this.effort}, approvalMode: ${_this.approvalMode}, command: ${_this.command}, removeCommand: ${_this.removeCommand})';
}


}





/// @nodoc

@JsonSerializable(checked: true)
class _UpdateTaskArguments implements UpdateTaskArguments {
  const _UpdateTaskArguments({@JsonKey(name: "task_id") required this.taskId, required this.name, required this.prompt, @JsonKey(name: "command_arguments") required this.commandArguments, required this.schedule, @JsonKey(name: "time_zone") required this.timeZone, @JsonKey(name: "missed_run_policy") required this.missedRunPolicy, @JsonKey(name: "run_mode") required this.runMode, required this.model, required this.effort, @JsonKey(name: "approval_mode") required this.approvalMode, required this.command, @JsonKey(name: "remove_command") this.removeCommand = false});
  factory _UpdateTaskArguments.fromJson(Map<String, dynamic> json) => _$UpdateTaskArgumentsFromJson(json);

@override@JsonKey(name: "task_id") final  String taskId;
@override final  String? name;
@override final  String? prompt;
@override@JsonKey(name: "command_arguments") final  String? commandArguments;
@override final  TaskSchedule? schedule;
@override@JsonKey(name: "time_zone") final  String? timeZone;
@override@JsonKey(name: "missed_run_policy") final  TaskMissedRunPolicy? missedRunPolicy;
@override@JsonKey(name: "run_mode") final  TaskRunMode? runMode;
@override final  String? model;
@override final  String? effort;
@override@JsonKey(name: "approval_mode") final  TaskApprovalMode? approvalMode;
@override final  String? command;
/// Strict-schema providers send false for a field they leave out.
@override@JsonKey(name: "remove_command") final  bool removeCommand;






@override
String toString() {
    return 'UpdateTaskArguments(taskId: $taskId, name: $name, prompt: $prompt, commandArguments: $commandArguments, schedule: $schedule, timeZone: $timeZone, missedRunPolicy: $missedRunPolicy, runMode: $runMode, model: $model, effort: $effort, approvalMode: $approvalMode, command: $command, removeCommand: $removeCommand)';
}


}





/// @nodoc
mixin _$SendPageArguments {

 String get title; String? get intro; List<PageSectionArgument> get sections;





@override
String toString() {
  final _this = this as SendPageArguments;
  return 'SendPageArguments(title: ${_this.title}, intro: ${_this.intro}, sections: ${_this.sections})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _SendPageArguments implements SendPageArguments {
  const _SendPageArguments({required this.title, required this.intro, required  List<PageSectionArgument> sections}): _sections = sections;
  factory _SendPageArguments.fromJson(Map<String, dynamic> json) => _$SendPageArgumentsFromJson(json);

@override final  String title;
@override final  String? intro;
 final  List<PageSectionArgument> _sections;
@override List<PageSectionArgument> get sections {
  if (_sections is EqualUnmodifiableListView) return _sections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sections);
}







@override
String toString() {
    return 'SendPageArguments(title: $title, intro: $intro, sections: $sections)';
}


}





/// @nodoc
mixin _$PageSectionArgument {

 String? get heading; String? get body; List<PageImageArgument>? get images; List<PageQuestionArgument>? get questions;





@override
String toString() {
  final _this = this as PageSectionArgument;
  return 'PageSectionArgument(heading: ${_this.heading}, body: ${_this.body}, images: ${_this.images}, questions: ${_this.questions})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _PageSectionArgument implements PageSectionArgument {
  const _PageSectionArgument({required this.heading, required this.body, required  List<PageImageArgument>? images, required  List<PageQuestionArgument>? questions}): _images = images,_questions = questions;
  factory _PageSectionArgument.fromJson(Map<String, dynamic> json) => _$PageSectionArgumentFromJson(json);

@override final  String? heading;
@override final  String? body;
 final  List<PageImageArgument>? _images;
@override List<PageImageArgument>? get images {
  final value = _images;
  if (value == null) return null;
  if (_images is EqualUnmodifiableListView) return _images;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<PageQuestionArgument>? _questions;
@override List<PageQuestionArgument>? get questions {
  final value = _questions;
  if (value == null) return null;
  if (_questions is EqualUnmodifiableListView) return _questions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}







@override
String toString() {
    return 'PageSectionArgument(heading: $heading, body: $body, images: $images, questions: $questions)';
}


}





/// @nodoc
mixin _$PageImageArgument {

 String get path; String? get caption;





@override
String toString() {
  final _this = this as PageImageArgument;
  return 'PageImageArgument(path: ${_this.path}, caption: ${_this.caption})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _PageImageArgument implements PageImageArgument {
  const _PageImageArgument({required this.path, required this.caption});
  factory _PageImageArgument.fromJson(Map<String, dynamic> json) => _$PageImageArgumentFromJson(json);

@override final  String path;
@override final  String? caption;






@override
String toString() {
    return 'PageImageArgument(path: $path, caption: $caption)';
}


}





/// @nodoc
mixin _$PageQuestionArgument {

 String get id; String get title; String? get body; List<PageImageArgument>? get images; PageQuestionKindArgument get kind;/// Only for single and multiple; text questions take none.
 List<PageOptionArgument>? get options; bool get required;/// Only for secret questions, which need all but the note.
@JsonKey(name: "secret_name") String? get secretName;@JsonKey(name: "secret_note") String? get secretNote;@JsonKey(name: "secret_form") PageSecretFormArgument? get secretForm;@JsonKey(name: "secret_retention") PageSecretRetentionArgument? get secretRetention;





@override
String toString() {
  final _this = this as PageQuestionArgument;
  return 'PageQuestionArgument(id: ${_this.id}, title: ${_this.title}, body: ${_this.body}, images: ${_this.images}, kind: ${_this.kind}, options: ${_this.options}, required: ${_this.required}, secretName: ${_this.secretName}, secretNote: ${_this.secretNote}, secretForm: ${_this.secretForm}, secretRetention: ${_this.secretRetention})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _PageQuestionArgument implements PageQuestionArgument {
  const _PageQuestionArgument({required this.id, required this.title, required this.body, required  List<PageImageArgument>? images, required this.kind, required  List<PageOptionArgument>? options, this.required = false, @JsonKey(name: "secret_name") required this.secretName, @JsonKey(name: "secret_note") required this.secretNote, @JsonKey(name: "secret_form") required this.secretForm, @JsonKey(name: "secret_retention") required this.secretRetention}): _images = images,_options = options;
  factory _PageQuestionArgument.fromJson(Map<String, dynamic> json) => _$PageQuestionArgumentFromJson(json);

@override final  String id;
@override final  String title;
@override final  String? body;
 final  List<PageImageArgument>? _images;
@override List<PageImageArgument>? get images {
  final value = _images;
  if (value == null) return null;
  if (_images is EqualUnmodifiableListView) return _images;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  PageQuestionKindArgument kind;
/// Only for single and multiple; text questions take none.
 final  List<PageOptionArgument>? _options;
/// Only for single and multiple; text questions take none.
@override List<PageOptionArgument>? get options {
  final value = _options;
  if (value == null) return null;
  if (_options is EqualUnmodifiableListView) return _options;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey() final  bool required;
/// Only for secret questions, which need all but the note.
@override@JsonKey(name: "secret_name") final  String? secretName;
@override@JsonKey(name: "secret_note") final  String? secretNote;
@override@JsonKey(name: "secret_form") final  PageSecretFormArgument? secretForm;
@override@JsonKey(name: "secret_retention") final  PageSecretRetentionArgument? secretRetention;






@override
String toString() {
    return 'PageQuestionArgument(id: $id, title: $title, body: $body, images: $images, kind: $kind, options: $options, required: $required, secretName: $secretName, secretNote: $secretNote, secretForm: $secretForm, secretRetention: $secretRetention)';
}


}





/// @nodoc
mixin _$PageOptionArgument {

 String get id; String get label; String? get description; PageImageArgument? get image; bool get recommended;





@override
String toString() {
  final _this = this as PageOptionArgument;
  return 'PageOptionArgument(id: ${_this.id}, label: ${_this.label}, description: ${_this.description}, image: ${_this.image}, recommended: ${_this.recommended})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _PageOptionArgument implements PageOptionArgument {
  const _PageOptionArgument({required this.id, required this.label, required this.description, required this.image, this.recommended = false});
  factory _PageOptionArgument.fromJson(Map<String, dynamic> json) => _$PageOptionArgumentFromJson(json);

@override final  String id;
@override final  String label;
@override final  String? description;
@override final  PageImageArgument? image;
@override@JsonKey() final  bool recommended;






@override
String toString() {
    return 'PageOptionArgument(id: $id, label: $label, description: $description, image: $image, recommended: $recommended)';
}


}





/// @nodoc
mixin _$ScheduleWakeUpArguments {

 String get label; String get prompt; WakeUpWhenArgument get when;/// Null for the bridge computer's zone.
@JsonKey(name: "time_zone") String? get timeZone;/// A shell command run right before the prompt is sent.
 String? get command;





@override
String toString() {
  final _this = this as ScheduleWakeUpArguments;
  return 'ScheduleWakeUpArguments(label: ${_this.label}, prompt: ${_this.prompt}, when: ${_this.when}, timeZone: ${_this.timeZone}, command: ${_this.command})';
}


}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _ScheduleWakeUpArguments implements ScheduleWakeUpArguments {
  const _ScheduleWakeUpArguments({required this.label, required this.prompt, required this.when, @JsonKey(name: "time_zone") required this.timeZone, required this.command});
  factory _ScheduleWakeUpArguments.fromJson(Map<String, dynamic> json) => _$ScheduleWakeUpArgumentsFromJson(json);

@override final  String label;
@override final  String prompt;
@override final  WakeUpWhenArgument when;
/// Null for the bridge computer's zone.
@override@JsonKey(name: "time_zone") final  String? timeZone;
/// A shell command run right before the prompt is sent.
@override final  String? command;






@override
String toString() {
    return 'ScheduleWakeUpArguments(label: $label, prompt: $prompt, when: $when, timeZone: $timeZone, command: $command)';
}


}




WakeUpWhenArgument _$WakeUpWhenArgumentFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'in':
          return WakeUpWhenAfterArgument.fromJson(
            json
          );
                case 'every':
          return WakeUpWhenEveryArgument.fromJson(
            json
          );
                case 'daily':
          return WakeUpWhenDailyArgument.fromJson(
            json
          );
                case 'weekdays':
          return WakeUpWhenWeekdaysArgument.fromJson(
            json
          );
                case 'weekly':
          return WakeUpWhenWeeklyArgument.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'WakeUpWhenArgument',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$WakeUpWhenArgument {







@override
String toString() {
    return 'WakeUpWhenArgument()';
}


}





/// @nodoc
@JsonSerializable(createToJson: false)

class WakeUpWhenAfterArgument implements WakeUpWhenArgument {
  const WakeUpWhenAfterArgument({required this.minutes,  String? $type}): $type = $type ?? 'in';
  factory WakeUpWhenAfterArgument.fromJson(Map<String, dynamic> json) => _$WakeUpWhenAfterArgumentFromJson(json);

 final  int minutes;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WakeUpWhenArgument.after(minutes: $minutes)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class WakeUpWhenEveryArgument implements WakeUpWhenArgument {
  const WakeUpWhenEveryArgument({required this.minutes,  String? $type}): $type = $type ?? 'every';
  factory WakeUpWhenEveryArgument.fromJson(Map<String, dynamic> json) => _$WakeUpWhenEveryArgumentFromJson(json);

 final  int minutes;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WakeUpWhenArgument.every(minutes: $minutes)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class WakeUpWhenDailyArgument implements WakeUpWhenArgument {
  const WakeUpWhenDailyArgument({required this.time,  String? $type}): $type = $type ?? 'daily';
  factory WakeUpWhenDailyArgument.fromJson(Map<String, dynamic> json) => _$WakeUpWhenDailyArgumentFromJson(json);

 final  String time;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WakeUpWhenArgument.daily(time: $time)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class WakeUpWhenWeekdaysArgument implements WakeUpWhenArgument {
  const WakeUpWhenWeekdaysArgument({required this.time,  String? $type}): $type = $type ?? 'weekdays';
  factory WakeUpWhenWeekdaysArgument.fromJson(Map<String, dynamic> json) => _$WakeUpWhenWeekdaysArgumentFromJson(json);

 final  String time;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WakeUpWhenArgument.weekdays(time: $time)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class WakeUpWhenWeeklyArgument implements WakeUpWhenArgument {
  const WakeUpWhenWeeklyArgument({required  Set<TaskWeekday> days, required this.time,  String? $type}): _days = days,$type = $type ?? 'weekly';
  factory WakeUpWhenWeeklyArgument.fromJson(Map<String, dynamic> json) => _$WakeUpWhenWeeklyArgumentFromJson(json);

 final  Set<TaskWeekday> _days;
 Set<TaskWeekday> get days {
  if (_days is EqualUnmodifiableSetView) return _days;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_days);
}

 final  String time;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WakeUpWhenArgument.weekly(days: $days, time: $time)';
}


}





/// @nodoc
mixin _$CancelWakeUpArguments {

@JsonKey(name: "wakeup_id") String get wakeUpId;





@override
String toString() {
  final _this = this as CancelWakeUpArguments;
  return 'CancelWakeUpArguments(wakeUpId: ${_this.wakeUpId})';
}


}





/// @nodoc

@JsonSerializable(checked: true)
class _CancelWakeUpArguments implements CancelWakeUpArguments {
  const _CancelWakeUpArguments({@JsonKey(name: "wakeup_id") required this.wakeUpId});
  factory _CancelWakeUpArguments.fromJson(Map<String, dynamic> json) => _$CancelWakeUpArgumentsFromJson(json);

@override@JsonKey(name: "wakeup_id") final  String wakeUpId;






@override
String toString() {
    return 'CancelWakeUpArguments(wakeUpId: $wakeUpId)';
}


}





/// @nodoc
mixin _$ListHarnessesArguments {

 String? get harness;





@override
String toString() {
  final _this = this as ListHarnessesArguments;
  return 'ListHarnessesArguments(harness: ${_this.harness})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ListHarnessesArguments implements ListHarnessesArguments {
  const _ListHarnessesArguments({required this.harness});
  factory _ListHarnessesArguments.fromJson(Map<String, dynamic> json) => _$ListHarnessesArgumentsFromJson(json);

@override final  String? harness;






@override
String toString() {
    return 'ListHarnessesArguments(harness: $harness)';
}


}





/// @nodoc
mixin _$CreateAgentArguments {

 String get name; String get role; String get harness; String? get model; String? get effort; String? get folder; String? get label; String? get account;





@override
String toString() {
  final _this = this as CreateAgentArguments;
  return 'CreateAgentArguments(name: ${_this.name}, role: ${_this.role}, harness: ${_this.harness}, model: ${_this.model}, effort: ${_this.effort}, folder: ${_this.folder}, label: ${_this.label}, account: ${_this.account})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _CreateAgentArguments implements CreateAgentArguments {
  const _CreateAgentArguments({required this.name, required this.role, required this.harness, required this.model, required this.effort, required this.folder, required this.label, required this.account});
  factory _CreateAgentArguments.fromJson(Map<String, dynamic> json) => _$CreateAgentArgumentsFromJson(json);

@override final  String name;
@override final  String role;
@override final  String harness;
@override final  String? model;
@override final  String? effort;
@override final  String? folder;
@override final  String? label;
@override final  String? account;






@override
String toString() {
    return 'CreateAgentArguments(name: $name, role: $role, harness: $harness, model: $model, effort: $effort, folder: $folder, label: $label, account: $account)';
}


}





/// @nodoc
mixin _$StartOneOffTaskArguments {

 String get name; String get prompt; String get harness; String? get model; String? get effort; String? get folder; String? get account;





@override
String toString() {
  final _this = this as StartOneOffTaskArguments;
  return 'StartOneOffTaskArguments(name: ${_this.name}, prompt: ${_this.prompt}, harness: ${_this.harness}, model: ${_this.model}, effort: ${_this.effort}, folder: ${_this.folder}, account: ${_this.account})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _StartOneOffTaskArguments implements StartOneOffTaskArguments {
  const _StartOneOffTaskArguments({required this.name, required this.prompt, required this.harness, required this.model, required this.effort, required this.folder, required this.account});
  factory _StartOneOffTaskArguments.fromJson(Map<String, dynamic> json) => _$StartOneOffTaskArgumentsFromJson(json);

@override final  String name;
@override final  String prompt;
@override final  String harness;
@override final  String? model;
@override final  String? effort;
@override final  String? folder;
@override final  String? account;






@override
String toString() {
    return 'StartOneOffTaskArguments(name: $name, prompt: $prompt, harness: $harness, model: $model, effort: $effort, folder: $folder, account: $account)';
}


}





/// @nodoc
mixin _$SetAgentModelArguments {

@JsonKey(name: "agent_id") String get agentId; String? get model; String? get effort; String? get harness; String? get account;@JsonKey(name: "computer_login") bool? get computerLogin;





@override
String toString() {
  final _this = this as SetAgentModelArguments;
  return 'SetAgentModelArguments(agentId: ${_this.agentId}, model: ${_this.model}, effort: ${_this.effort}, harness: ${_this.harness}, account: ${_this.account}, computerLogin: ${_this.computerLogin})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _SetAgentModelArguments implements SetAgentModelArguments {
  const _SetAgentModelArguments({@JsonKey(name: "agent_id") required this.agentId, required this.model, required this.effort, required this.harness, required this.account, @JsonKey(name: "computer_login") required this.computerLogin});
  factory _SetAgentModelArguments.fromJson(Map<String, dynamic> json) => _$SetAgentModelArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String agentId;
@override final  String? model;
@override final  String? effort;
@override final  String? harness;
@override final  String? account;
@override@JsonKey(name: "computer_login") final  bool? computerLogin;






@override
String toString() {
    return 'SetAgentModelArguments(agentId: $agentId, model: $model, effort: $effort, harness: $harness, account: $account, computerLogin: $computerLogin)';
}


}





/// @nodoc
mixin _$ListOutsideSessionsArguments {

 String? get harness; String? get folder; int? get limit; bool? get rescan;





@override
String toString() {
  final _this = this as ListOutsideSessionsArguments;
  return 'ListOutsideSessionsArguments(harness: ${_this.harness}, folder: ${_this.folder}, limit: ${_this.limit}, rescan: ${_this.rescan})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ListOutsideSessionsArguments implements ListOutsideSessionsArguments {
  const _ListOutsideSessionsArguments({required this.harness, required this.folder, required this.limit, required this.rescan});
  factory _ListOutsideSessionsArguments.fromJson(Map<String, dynamic> json) => _$ListOutsideSessionsArgumentsFromJson(json);

@override final  String? harness;
@override final  String? folder;
@override final  int? limit;
@override final  bool? rescan;






@override
String toString() {
    return 'ListOutsideSessionsArguments(harness: $harness, folder: $folder, limit: $limit, rescan: $rescan)';
}


}





/// @nodoc
mixin _$CreateAgentFromSessionArguments {

@JsonKey(name: "session_id") String get sessionId; String get name; String get role; String? get label;





@override
String toString() {
  final _this = this as CreateAgentFromSessionArguments;
  return 'CreateAgentFromSessionArguments(sessionId: ${_this.sessionId}, name: ${_this.name}, role: ${_this.role}, label: ${_this.label})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _CreateAgentFromSessionArguments implements CreateAgentFromSessionArguments {
  const _CreateAgentFromSessionArguments({@JsonKey(name: "session_id") required this.sessionId, required this.name, required this.role, required this.label});
  factory _CreateAgentFromSessionArguments.fromJson(Map<String, dynamic> json) => _$CreateAgentFromSessionArgumentsFromJson(json);

@override@JsonKey(name: "session_id") final  String sessionId;
@override final  String name;
@override final  String role;
@override final  String? label;






@override
String toString() {
    return 'CreateAgentFromSessionArguments(sessionId: $sessionId, name: $name, role: $role, label: $label)';
}


}





/// @nodoc
mixin _$AgentIdArguments {

@JsonKey(name: "agent_id") String get agentId;





@override
String toString() {
  final _this = this as AgentIdArguments;
  return 'AgentIdArguments(agentId: ${_this.agentId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _AgentIdArguments implements AgentIdArguments {
  const _AgentIdArguments({@JsonKey(name: "agent_id") required this.agentId});
  factory _AgentIdArguments.fromJson(Map<String, dynamic> json) => _$AgentIdArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String agentId;






@override
String toString() {
    return 'AgentIdArguments(agentId: $agentId)';
}


}





/// @nodoc
mixin _$UpdateAgentArguments {

@JsonKey(name: "agent_id") String get agentId; String? get name; String? get label;





@override
String toString() {
  final _this = this as UpdateAgentArguments;
  return 'UpdateAgentArguments(agentId: ${_this.agentId}, name: ${_this.name}, label: ${_this.label})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateAgentArguments implements UpdateAgentArguments {
  const _UpdateAgentArguments({@JsonKey(name: "agent_id") required this.agentId, required this.name, required this.label});
  factory _UpdateAgentArguments.fromJson(Map<String, dynamic> json) => _$UpdateAgentArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String agentId;
@override final  String? name;
@override final  String? label;






@override
String toString() {
    return 'UpdateAgentArguments(agentId: $agentId, name: $name, label: $label)';
}


}





/// @nodoc
mixin _$CreateWorktreeArguments {

 String? get folder; String get branch; String? get base;





@override
String toString() {
  final _this = this as CreateWorktreeArguments;
  return 'CreateWorktreeArguments(folder: ${_this.folder}, branch: ${_this.branch}, base: ${_this.base})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _CreateWorktreeArguments implements CreateWorktreeArguments {
  const _CreateWorktreeArguments({required this.folder, required this.branch, required this.base});
  factory _CreateWorktreeArguments.fromJson(Map<String, dynamic> json) => _$CreateWorktreeArgumentsFromJson(json);

@override final  String? folder;
@override final  String branch;
@override final  String? base;






@override
String toString() {
    return 'CreateWorktreeArguments(folder: $folder, branch: $branch, base: $base)';
}


}





/// @nodoc
mixin _$ListWorktreesArguments {

@JsonKey(name: "agent_id") String? get agentId;





@override
String toString() {
  final _this = this as ListWorktreesArguments;
  return 'ListWorktreesArguments(agentId: ${_this.agentId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ListWorktreesArguments implements ListWorktreesArguments {
  const _ListWorktreesArguments({@JsonKey(name: "agent_id") required this.agentId});
  factory _ListWorktreesArguments.fromJson(Map<String, dynamic> json) => _$ListWorktreesArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;






@override
String toString() {
    return 'ListWorktreesArguments(agentId: $agentId)';
}


}





/// @nodoc
mixin _$RemoveWorktreeArguments {

 String get path;





@override
String toString() {
  final _this = this as RemoveWorktreeArguments;
  return 'RemoveWorktreeArguments(path: ${_this.path})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _RemoveWorktreeArguments implements RemoveWorktreeArguments {
  const _RemoveWorktreeArguments({required this.path});
  factory _RemoveWorktreeArguments.fromJson(Map<String, dynamic> json) => _$RemoveWorktreeArgumentsFromJson(json);

@override final  String path;






@override
String toString() {
    return 'RemoveWorktreeArguments(path: $path)';
}


}





/// @nodoc
mixin _$MergeAgentArguments {

@JsonKey(name: "agent_id") String get agentId;@JsonKey(name: "into_agent_id") String get intoAgentId;





@override
String toString() {
  final _this = this as MergeAgentArguments;
  return 'MergeAgentArguments(agentId: ${_this.agentId}, intoAgentId: ${_this.intoAgentId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _MergeAgentArguments implements MergeAgentArguments {
  const _MergeAgentArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "into_agent_id") required this.intoAgentId});
  factory _MergeAgentArguments.fromJson(Map<String, dynamic> json) => _$MergeAgentArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String agentId;
@override@JsonKey(name: "into_agent_id") final  String intoAgentId;






@override
String toString() {
    return 'MergeAgentArguments(agentId: $agentId, intoAgentId: $intoAgentId)';
}


}





/// @nodoc
mixin _$MoveAgentArguments {

@JsonKey(name: "agent_id") String get agentId;@JsonKey(name: "to_profile_id") String get toProfileId;





@override
String toString() {
  final _this = this as MoveAgentArguments;
  return 'MoveAgentArguments(agentId: ${_this.agentId}, toProfileId: ${_this.toProfileId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _MoveAgentArguments implements MoveAgentArguments {
  const _MoveAgentArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "to_profile_id") required this.toProfileId});
  factory _MoveAgentArguments.fromJson(Map<String, dynamic> json) => _$MoveAgentArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String agentId;
@override@JsonKey(name: "to_profile_id") final  String toProfileId;






@override
String toString() {
    return 'MoveAgentArguments(agentId: $agentId, toProfileId: $toProfileId)';
}


}





/// @nodoc
mixin _$PauseSelfArguments {

 String get reason;





@override
String toString() {
  final _this = this as PauseSelfArguments;
  return 'PauseSelfArguments(reason: ${_this.reason})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _PauseSelfArguments implements PauseSelfArguments {
  const _PauseSelfArguments({required this.reason});
  factory _PauseSelfArguments.fromJson(Map<String, dynamic> json) => _$PauseSelfArgumentsFromJson(json);

@override final  String reason;






@override
String toString() {
    return 'PauseSelfArguments(reason: $reason)';
}


}





/// @nodoc
mixin _$PauseAgentArguments {

@JsonKey(name: "agent_id") String get agentId; String get reason;





@override
String toString() {
  final _this = this as PauseAgentArguments;
  return 'PauseAgentArguments(agentId: ${_this.agentId}, reason: ${_this.reason})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _PauseAgentArguments implements PauseAgentArguments {
  const _PauseAgentArguments({@JsonKey(name: "agent_id") required this.agentId, required this.reason});
  factory _PauseAgentArguments.fromJson(Map<String, dynamic> json) => _$PauseAgentArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String agentId;
@override final  String reason;






@override
String toString() {
    return 'PauseAgentArguments(agentId: $agentId, reason: $reason)';
}


}





/// @nodoc
mixin _$MessageAgentArguments {

@JsonKey(name: "agent_id") String get agentId; String get text;@JsonKey(name: "work_item") MessageWorkItemArgument? get workItem;





@override
String toString() {
  final _this = this as MessageAgentArguments;
  return 'MessageAgentArguments(agentId: ${_this.agentId}, text: ${_this.text}, workItem: ${_this.workItem})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _MessageAgentArguments implements MessageAgentArguments {
  const _MessageAgentArguments({@JsonKey(name: "agent_id") required this.agentId, required this.text, @JsonKey(name: "work_item") required this.workItem});
  factory _MessageAgentArguments.fromJson(Map<String, dynamic> json) => _$MessageAgentArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String agentId;
@override final  String text;
@override@JsonKey(name: "work_item") final  MessageWorkItemArgument? workItem;






@override
String toString() {
    return 'MessageAgentArguments(agentId: $agentId, text: $text, workItem: $workItem)';
}


}





/// @nodoc
mixin _$MessageWorkItemArgument {

 String get name; String? get summary; String? get details; List<String>? get subtasks;





@override
String toString() {
  final _this = this as MessageWorkItemArgument;
  return 'MessageWorkItemArgument(name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details}, subtasks: ${_this.subtasks})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _MessageWorkItemArgument implements MessageWorkItemArgument {
  const _MessageWorkItemArgument({required this.name, required this.summary, required this.details, required  List<String>? subtasks}): _subtasks = subtasks;
  factory _MessageWorkItemArgument.fromJson(Map<String, dynamic> json) => _$MessageWorkItemArgumentFromJson(json);

@override final  String name;
@override final  String? summary;
@override final  String? details;
 final  List<String>? _subtasks;
@override List<String>? get subtasks {
  final value = _subtasks;
  if (value == null) return null;
  if (_subtasks is EqualUnmodifiableListView) return _subtasks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}







@override
String toString() {
    return 'MessageWorkItemArgument(name: $name, summary: $summary, details: $details, subtasks: $subtasks)';
}


}





/// @nodoc
mixin _$MessageSesoriArguments {

 String get text;





@override
String toString() {
  final _this = this as MessageSesoriArguments;
  return 'MessageSesoriArguments(text: ${_this.text})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _MessageSesoriArguments implements MessageSesoriArguments {
  const _MessageSesoriArguments({required this.text});
  factory _MessageSesoriArguments.fromJson(Map<String, dynamic> json) => _$MessageSesoriArgumentsFromJson(json);

@override final  String text;






@override
String toString() {
    return 'MessageSesoriArguments(text: $text)';
}


}





/// @nodoc
mixin _$FileQuestionPageArguments {

 String get title; String? get intro; List<PageSectionArgument> get sections; SesoriInboxPriority get priority;@JsonKey(name: "for_agent") String? get forAgent; QuestionPageOpeningArgument? get opening;





@override
String toString() {
  final _this = this as FileQuestionPageArguments;
  return 'FileQuestionPageArguments(title: ${_this.title}, intro: ${_this.intro}, sections: ${_this.sections}, priority: ${_this.priority}, forAgent: ${_this.forAgent}, opening: ${_this.opening})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _FileQuestionPageArguments implements FileQuestionPageArguments {
  const _FileQuestionPageArguments({required this.title, required this.intro, required  List<PageSectionArgument> sections, this.priority = SesoriInboxPriority.normal, @JsonKey(name: "for_agent") required this.forAgent, required this.opening}): _sections = sections;
  factory _FileQuestionPageArguments.fromJson(Map<String, dynamic> json) => _$FileQuestionPageArgumentsFromJson(json);

@override final  String title;
@override final  String? intro;
 final  List<PageSectionArgument> _sections;
@override List<PageSectionArgument> get sections {
  if (_sections is EqualUnmodifiableListView) return _sections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sections);
}

@override@JsonKey() final  SesoriInboxPriority priority;
@override@JsonKey(name: "for_agent") final  String? forAgent;
@override final  QuestionPageOpeningArgument? opening;






@override
String toString() {
    return 'FileQuestionPageArguments(title: $title, intro: $intro, sections: $sections, priority: $priority, forAgent: $forAgent, opening: $opening)';
}


}





/// @nodoc
mixin _$ListQuestionPagesArguments {

 QuestionPageListStatusArgument get status; String? get query;





@override
String toString() {
  final _this = this as ListQuestionPagesArguments;
  return 'ListQuestionPagesArguments(status: ${_this.status}, query: ${_this.query})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ListQuestionPagesArguments implements ListQuestionPagesArguments {
  const _ListQuestionPagesArguments({this.status = QuestionPageListStatusArgument.waiting, required this.query});
  factory _ListQuestionPagesArguments.fromJson(Map<String, dynamic> json) => _$ListQuestionPagesArgumentsFromJson(json);

@override@JsonKey() final  QuestionPageListStatusArgument status;
@override final  String? query;






@override
String toString() {
    return 'ListQuestionPagesArguments(status: $status, query: $query)';
}


}





/// @nodoc
mixin _$AddToQuestionPageArguments {

@JsonKey(name: "page_id") String get pageId; List<PageSectionArgument> get sections;





@override
String toString() {
  final _this = this as AddToQuestionPageArguments;
  return 'AddToQuestionPageArguments(pageId: ${_this.pageId}, sections: ${_this.sections})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _AddToQuestionPageArguments implements AddToQuestionPageArguments {
  const _AddToQuestionPageArguments({@JsonKey(name: "page_id") required this.pageId, required  List<PageSectionArgument> sections}): _sections = sections;
  factory _AddToQuestionPageArguments.fromJson(Map<String, dynamic> json) => _$AddToQuestionPageArgumentsFromJson(json);

@override@JsonKey(name: "page_id") final  String pageId;
 final  List<PageSectionArgument> _sections;
@override List<PageSectionArgument> get sections {
  if (_sections is EqualUnmodifiableListView) return _sections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sections);
}







@override
String toString() {
    return 'AddToQuestionPageArguments(pageId: $pageId, sections: $sections)';
}


}





/// @nodoc
mixin _$UpdateQuestionPageArguments {

@JsonKey(name: "page_id") String get pageId; String get title; String? get intro; List<PageSectionArgument> get sections;@JsonKey(name: "what_changed") String? get whatChanged;





@override
String toString() {
  final _this = this as UpdateQuestionPageArguments;
  return 'UpdateQuestionPageArguments(pageId: ${_this.pageId}, title: ${_this.title}, intro: ${_this.intro}, sections: ${_this.sections}, whatChanged: ${_this.whatChanged})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateQuestionPageArguments implements UpdateQuestionPageArguments {
  const _UpdateQuestionPageArguments({@JsonKey(name: "page_id") required this.pageId, required this.title, required this.intro, required  List<PageSectionArgument> sections, @JsonKey(name: "what_changed") required this.whatChanged}): _sections = sections;
  factory _UpdateQuestionPageArguments.fromJson(Map<String, dynamic> json) => _$UpdateQuestionPageArgumentsFromJson(json);

@override@JsonKey(name: "page_id") final  String pageId;
@override final  String title;
@override final  String? intro;
 final  List<PageSectionArgument> _sections;
@override List<PageSectionArgument> get sections {
  if (_sections is EqualUnmodifiableListView) return _sections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sections);
}

@override@JsonKey(name: "what_changed") final  String? whatChanged;






@override
String toString() {
    return 'UpdateQuestionPageArguments(pageId: $pageId, title: $title, intro: $intro, sections: $sections, whatChanged: $whatChanged)';
}


}





/// @nodoc
mixin _$DismissQuestionPageArguments {

@JsonKey(name: "page_id") String get pageId; String get reason;





@override
String toString() {
  final _this = this as DismissQuestionPageArguments;
  return 'DismissQuestionPageArguments(pageId: ${_this.pageId}, reason: ${_this.reason})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _DismissQuestionPageArguments implements DismissQuestionPageArguments {
  const _DismissQuestionPageArguments({@JsonKey(name: "page_id") required this.pageId, required this.reason});
  factory _DismissQuestionPageArguments.fromJson(Map<String, dynamic> json) => _$DismissQuestionPageArgumentsFromJson(json);

@override@JsonKey(name: "page_id") final  String pageId;
@override final  String reason;






@override
String toString() {
    return 'DismissQuestionPageArguments(pageId: $pageId, reason: $reason)';
}


}





/// @nodoc
mixin _$FileTodoArguments {

 String get title; String get details; String? get summary; SesoriInboxPriority get priority;@JsonKey(name: "for_agent") String? get forAgent;@JsonKey(name: "mcp_server") String? get mcpServer;





@override
String toString() {
  final _this = this as FileTodoArguments;
  return 'FileTodoArguments(title: ${_this.title}, details: ${_this.details}, summary: ${_this.summary}, priority: ${_this.priority}, forAgent: ${_this.forAgent}, mcpServer: ${_this.mcpServer})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _FileTodoArguments implements FileTodoArguments {
  const _FileTodoArguments({required this.title, required this.details, required this.summary, this.priority = SesoriInboxPriority.normal, @JsonKey(name: "for_agent") required this.forAgent, @JsonKey(name: "mcp_server") required this.mcpServer});
  factory _FileTodoArguments.fromJson(Map<String, dynamic> json) => _$FileTodoArgumentsFromJson(json);

@override final  String title;
@override final  String details;
@override final  String? summary;
@override@JsonKey() final  SesoriInboxPriority priority;
@override@JsonKey(name: "for_agent") final  String? forAgent;
@override@JsonKey(name: "mcp_server") final  String? mcpServer;






@override
String toString() {
    return 'FileTodoArguments(title: $title, details: $details, summary: $summary, priority: $priority, forAgent: $forAgent, mcpServer: $mcpServer)';
}


}





/// @nodoc
mixin _$ReportIssueArguments {

 String get title; String get description; String? get excerpt; SesoriInboxPriority get priority;





@override
String toString() {
  final _this = this as ReportIssueArguments;
  return 'ReportIssueArguments(title: ${_this.title}, description: ${_this.description}, excerpt: ${_this.excerpt}, priority: ${_this.priority})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ReportIssueArguments implements ReportIssueArguments {
  const _ReportIssueArguments({required this.title, required this.description, required this.excerpt, this.priority = SesoriInboxPriority.normal});
  factory _ReportIssueArguments.fromJson(Map<String, dynamic> json) => _$ReportIssueArgumentsFromJson(json);

@override final  String title;
@override final  String description;
@override final  String? excerpt;
@override@JsonKey() final  SesoriInboxPriority priority;






@override
String toString() {
    return 'ReportIssueArguments(title: $title, description: $description, excerpt: $excerpt, priority: $priority)';
}


}





/// @nodoc
mixin _$NotifyUserArguments {

 SesoriNotificationKind get kind; String get title; String get body; String get reason;





@override
String toString() {
  final _this = this as NotifyUserArguments;
  return 'NotifyUserArguments(kind: ${_this.kind}, title: ${_this.title}, body: ${_this.body}, reason: ${_this.reason})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _NotifyUserArguments implements NotifyUserArguments {
  const _NotifyUserArguments({required this.kind, required this.title, required this.body, required this.reason});
  factory _NotifyUserArguments.fromJson(Map<String, dynamic> json) => _$NotifyUserArgumentsFromJson(json);

@override final  SesoriNotificationKind kind;
@override final  String title;
@override final  String body;
@override final  String reason;






@override
String toString() {
    return 'NotifyUserArguments(kind: $kind, title: $title, body: $body, reason: $reason)';
}


}





/// @nodoc
mixin _$UpdateTodoArguments {

@JsonKey(name: "todo_id") String get todoId; String? get title; String? get details;@JsonKey(name: "append_details") String? get appendDetails; String? get summary; String? get reply;@JsonKey(name: "question_revision") int? get questionRevision;





@override
String toString() {
  final _this = this as UpdateTodoArguments;
  return 'UpdateTodoArguments(todoId: ${_this.todoId}, title: ${_this.title}, details: ${_this.details}, appendDetails: ${_this.appendDetails}, summary: ${_this.summary}, reply: ${_this.reply}, questionRevision: ${_this.questionRevision})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateTodoArguments implements UpdateTodoArguments {
  const _UpdateTodoArguments({@JsonKey(name: "todo_id") required this.todoId, required this.title, required this.details, @JsonKey(name: "append_details") required this.appendDetails, required this.summary, required this.reply, @JsonKey(name: "question_revision") required this.questionRevision});
  factory _UpdateTodoArguments.fromJson(Map<String, dynamic> json) => _$UpdateTodoArgumentsFromJson(json);

@override@JsonKey(name: "todo_id") final  String todoId;
@override final  String? title;
@override final  String? details;
@override@JsonKey(name: "append_details") final  String? appendDetails;
@override final  String? summary;
@override final  String? reply;
@override@JsonKey(name: "question_revision") final  int? questionRevision;






@override
String toString() {
    return 'UpdateTodoArguments(todoId: $todoId, title: $title, details: $details, appendDetails: $appendDetails, summary: $summary, reply: $reply, questionRevision: $questionRevision)';
}


}





/// @nodoc
mixin _$WithdrawTodoArguments {

@JsonKey(name: "todo_id") String get todoId; String get reason;





@override
String toString() {
  final _this = this as WithdrawTodoArguments;
  return 'WithdrawTodoArguments(todoId: ${_this.todoId}, reason: ${_this.reason})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _WithdrawTodoArguments implements WithdrawTodoArguments {
  const _WithdrawTodoArguments({@JsonKey(name: "todo_id") required this.todoId, required this.reason});
  factory _WithdrawTodoArguments.fromJson(Map<String, dynamic> json) => _$WithdrawTodoArgumentsFromJson(json);

@override@JsonKey(name: "todo_id") final  String todoId;
@override final  String reason;






@override
String toString() {
    return 'WithdrawTodoArguments(todoId: $todoId, reason: $reason)';
}


}





/// @nodoc
mixin _$RunWithSecretArguments {

@JsonKey(name: "secret_id") String get secretId; String get command;@JsonKey(name: "allow_for_minutes") int? get allowForMinutes; String? get reason;





@override
String toString() {
  final _this = this as RunWithSecretArguments;
  return 'RunWithSecretArguments(secretId: ${_this.secretId}, command: ${_this.command}, allowForMinutes: ${_this.allowForMinutes}, reason: ${_this.reason})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _RunWithSecretArguments implements RunWithSecretArguments {
  const _RunWithSecretArguments({@JsonKey(name: "secret_id") required this.secretId, required this.command, @JsonKey(name: "allow_for_minutes") required this.allowForMinutes, required this.reason});
  factory _RunWithSecretArguments.fromJson(Map<String, dynamic> json) => _$RunWithSecretArgumentsFromJson(json);

@override@JsonKey(name: "secret_id") final  String secretId;
@override final  String command;
@override@JsonKey(name: "allow_for_minutes") final  int? allowForMinutes;
@override final  String? reason;






@override
String toString() {
    return 'RunWithSecretArguments(secretId: $secretId, command: $command, allowForMinutes: $allowForMinutes, reason: $reason)';
}


}





/// @nodoc
mixin _$SaveSecretFromCommandArguments {

 String get command; String get name; String? get note; PageSecretRetentionArgument get retention;





@override
String toString() {
  final _this = this as SaveSecretFromCommandArguments;
  return 'SaveSecretFromCommandArguments(command: ${_this.command}, name: ${_this.name}, note: ${_this.note}, retention: ${_this.retention})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _SaveSecretFromCommandArguments implements SaveSecretFromCommandArguments {
  const _SaveSecretFromCommandArguments({required this.command, required this.name, required this.note, required this.retention});
  factory _SaveSecretFromCommandArguments.fromJson(Map<String, dynamic> json) => _$SaveSecretFromCommandArgumentsFromJson(json);

@override final  String command;
@override final  String name;
@override final  String? note;
@override final  PageSecretRetentionArgument retention;






@override
String toString() {
    return 'SaveSecretFromCommandArguments(command: $command, name: $name, note: $note, retention: $retention)';
}


}





/// @nodoc
mixin _$UpdateSecretArguments {

@JsonKey(name: "secret_id") String get secretId; String? get name; String? get note;





@override
String toString() {
  final _this = this as UpdateSecretArguments;
  return 'UpdateSecretArguments(secretId: ${_this.secretId}, name: ${_this.name}, note: ${_this.note})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateSecretArguments implements UpdateSecretArguments {
  const _UpdateSecretArguments({@JsonKey(name: "secret_id") required this.secretId, required this.name, required this.note});
  factory _UpdateSecretArguments.fromJson(Map<String, dynamic> json) => _$UpdateSecretArgumentsFromJson(json);

@override@JsonKey(name: "secret_id") final  String secretId;
@override final  String? name;
@override final  String? note;






@override
String toString() {
    return 'UpdateSecretArguments(secretId: $secretId, name: $name, note: $note)';
}


}





/// @nodoc
mixin _$ForgetSecretArguments {

@JsonKey(name: "secret_id") String get secretId;





@override
String toString() {
  final _this = this as ForgetSecretArguments;
  return 'ForgetSecretArguments(secretId: ${_this.secretId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ForgetSecretArguments implements ForgetSecretArguments {
  const _ForgetSecretArguments({@JsonKey(name: "secret_id") required this.secretId});
  factory _ForgetSecretArguments.fromJson(Map<String, dynamic> json) => _$ForgetSecretArgumentsFromJson(json);

@override@JsonKey(name: "secret_id") final  String secretId;






@override
String toString() {
    return 'ForgetSecretArguments(secretId: $secretId)';
}


}





/// @nodoc
mixin _$ListAddedToolsArguments {

 String? get server; String? get tool;





@override
String toString() {
  final _this = this as ListAddedToolsArguments;
  return 'ListAddedToolsArguments(server: ${_this.server}, tool: ${_this.tool})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ListAddedToolsArguments implements ListAddedToolsArguments {
  const _ListAddedToolsArguments({required this.server, required this.tool});
  factory _ListAddedToolsArguments.fromJson(Map<String, dynamic> json) => _$ListAddedToolsArgumentsFromJson(json);

@override final  String? server;
@override final  String? tool;






@override
String toString() {
    return 'ListAddedToolsArguments(server: $server, tool: $tool)';
}


}





/// @nodoc
mixin _$CallAddedToolArguments {

 String get server; String get tool; Map<String, dynamic>? get arguments;





@override
String toString() {
  final _this = this as CallAddedToolArguments;
  return 'CallAddedToolArguments(server: ${_this.server}, tool: ${_this.tool}, arguments: ${_this.arguments})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _CallAddedToolArguments implements CallAddedToolArguments {
  const _CallAddedToolArguments({required this.server, required this.tool, required  Map<String, dynamic>? arguments}): _arguments = arguments;
  factory _CallAddedToolArguments.fromJson(Map<String, dynamic> json) => _$CallAddedToolArgumentsFromJson(json);

@override final  String server;
@override final  String tool;
 final  Map<String, dynamic>? _arguments;
@override Map<String, dynamic>? get arguments {
  final value = _arguments;
  if (value == null) return null;
  if (_arguments is EqualUnmodifiableMapView) return _arguments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}







@override
String toString() {
    return 'CallAddedToolArguments(server: $server, tool: $tool, arguments: $arguments)';
}


}





/// @nodoc
mixin _$RequestAddedServerArguments {

 String get name; String get address;@JsonKey(name: "sign_in") AddedServerSignInArgument get signIn;@JsonKey(name: "all_agents") bool? get allAgents;@JsonKey(name: "agent_ids") List<String>? get agentIds; String? get purpose; String get why;@JsonKey(name: "change_address") bool? get changeAddress;





@override
String toString() {
  final _this = this as RequestAddedServerArguments;
  return 'RequestAddedServerArguments(name: ${_this.name}, address: ${_this.address}, signIn: ${_this.signIn}, allAgents: ${_this.allAgents}, agentIds: ${_this.agentIds}, purpose: ${_this.purpose}, why: ${_this.why}, changeAddress: ${_this.changeAddress})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _RequestAddedServerArguments implements RequestAddedServerArguments {
  const _RequestAddedServerArguments({required this.name, required this.address, @JsonKey(name: "sign_in") required this.signIn, @JsonKey(name: "all_agents") required this.allAgents, @JsonKey(name: "agent_ids") required  List<String>? agentIds, required this.purpose, required this.why, @JsonKey(name: "change_address") required this.changeAddress}): _agentIds = agentIds;
  factory _RequestAddedServerArguments.fromJson(Map<String, dynamic> json) => _$RequestAddedServerArgumentsFromJson(json);

@override final  String name;
@override final  String address;
@override@JsonKey(name: "sign_in") final  AddedServerSignInArgument signIn;
@override@JsonKey(name: "all_agents") final  bool? allAgents;
 final  List<String>? _agentIds;
@override@JsonKey(name: "agent_ids") List<String>? get agentIds {
  final value = _agentIds;
  if (value == null) return null;
  if (_agentIds is EqualUnmodifiableListView) return _agentIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? purpose;
@override final  String why;
@override@JsonKey(name: "change_address") final  bool? changeAddress;






@override
String toString() {
    return 'RequestAddedServerArguments(name: $name, address: $address, signIn: $signIn, allAgents: $allAgents, agentIds: $agentIds, purpose: $purpose, why: $why, changeAddress: $changeAddress)';
}


}





/// @nodoc
mixin _$UpdateAddedServerArguments {

 String get server;@JsonKey(name: "all_agents") bool? get allAgents;@JsonKey(name: "give_to") List<String>? get giveTo;@JsonKey(name: "take_from") List<String>? get takeFrom; String? get purpose;





@override
String toString() {
  final _this = this as UpdateAddedServerArguments;
  return 'UpdateAddedServerArguments(server: ${_this.server}, allAgents: ${_this.allAgents}, giveTo: ${_this.giveTo}, takeFrom: ${_this.takeFrom}, purpose: ${_this.purpose})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateAddedServerArguments implements UpdateAddedServerArguments {
  const _UpdateAddedServerArguments({required this.server, @JsonKey(name: "all_agents") required this.allAgents, @JsonKey(name: "give_to") required  List<String>? giveTo, @JsonKey(name: "take_from") required  List<String>? takeFrom, required this.purpose}): _giveTo = giveTo,_takeFrom = takeFrom;
  factory _UpdateAddedServerArguments.fromJson(Map<String, dynamic> json) => _$UpdateAddedServerArgumentsFromJson(json);

@override final  String server;
@override@JsonKey(name: "all_agents") final  bool? allAgents;
 final  List<String>? _giveTo;
@override@JsonKey(name: "give_to") List<String>? get giveTo {
  final value = _giveTo;
  if (value == null) return null;
  if (_giveTo is EqualUnmodifiableListView) return _giveTo;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<String>? _takeFrom;
@override@JsonKey(name: "take_from") List<String>? get takeFrom {
  final value = _takeFrom;
  if (value == null) return null;
  if (_takeFrom is EqualUnmodifiableListView) return _takeFrom;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? purpose;






@override
String toString() {
    return 'UpdateAddedServerArguments(server: $server, allAgents: $allAgents, giveTo: $giveTo, takeFrom: $takeFrom, purpose: $purpose)';
}


}





/// @nodoc
mixin _$WithdrawSecretRunArguments {

@JsonKey(name: "run_id") String get runId;





@override
String toString() {
  final _this = this as WithdrawSecretRunArguments;
  return 'WithdrawSecretRunArguments(runId: ${_this.runId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _WithdrawSecretRunArguments implements WithdrawSecretRunArguments {
  const _WithdrawSecretRunArguments({@JsonKey(name: "run_id") required this.runId});
  factory _WithdrawSecretRunArguments.fromJson(Map<String, dynamic> json) => _$WithdrawSecretRunArgumentsFromJson(json);

@override@JsonKey(name: "run_id") final  String runId;






@override
String toString() {
    return 'WithdrawSecretRunArguments(runId: $runId)';
}


}




// dart format on
