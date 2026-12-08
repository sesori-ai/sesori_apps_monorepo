// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_duty.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
DutyCadence _$DutyCadenceFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'script':
          return DutyCadenceScript.fromJson(
            json
          );
        
          default:
            return DutyCadenceScheduled.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$DutyCadence {



  /// Serializes this DutyCadence to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DutyCadence);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DutyCadence()';
}


}





/// @nodoc
@JsonSerializable()

class DutyCadenceScheduled implements DutyCadence {
  const DutyCadenceScheduled({required this.schedule, required this.timeZone,  String? $type}): $type = $type ?? 'scheduled';
  factory DutyCadenceScheduled.fromJson(Map<String, dynamic> json) => _$DutyCadenceScheduledFromJson(json);

 final  TaskSchedule schedule;
 final  String timeZone;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$DutyCadenceScheduledToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DutyCadenceScheduled&&(identical(other.schedule, schedule) || other.schedule == schedule)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,schedule,timeZone);
}

@override
String toString() {
    return 'DutyCadence.scheduled(schedule: $schedule, timeZone: $timeZone)';
}


}




/// @nodoc
@JsonSerializable()

class DutyCadenceScript implements DutyCadence {
  const DutyCadenceScript({required this.script, required this.everyMinutes,  String? $type}): $type = $type ?? 'script';
  factory DutyCadenceScript.fromJson(Map<String, dynamic> json) => _$DutyCadenceScriptFromJson(json);

 final  String script;
 final  int everyMinutes;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$DutyCadenceScriptToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DutyCadenceScript&&(identical(other.script, script) || other.script == script)&&(identical(other.everyMinutes, everyMinutes) || other.everyMinutes == everyMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,script,everyMinutes);
}

@override
String toString() {
    return 'DutyCadence.script(script: $script, everyMinutes: $everyMinutes)';
}


}





/// @nodoc
mixin _$WorkTemplate {

 String get name; String? get summary; String? get details; List<String> get subtasks;/// A shell command each fire runs first, whose result is appended to the
/// item's details; only a duty adopted from a pre-pivot task has one.
 WorkCommand? get command;
/// Create a copy of WorkTemplate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkTemplateCopyWith<WorkTemplate> get copyWith => _$WorkTemplateCopyWithImpl<WorkTemplate>(this as WorkTemplate, _$identity);

  /// Serializes this WorkTemplate to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkTemplate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkTemplate&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.details, _this.details) || other.details == _this.details)&&const DeepCollectionEquality().equals(other.subtasks, _this.subtasks)&&(identical(other.command, _this.command) || other.command == _this.command));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkTemplate;
  return Object.hash(runtimeType,_this.name,_this.summary,_this.details,const DeepCollectionEquality().hash(_this.subtasks),_this.command);
}

@override
String toString() {
  final _this = this as WorkTemplate;
  return 'WorkTemplate(name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details}, subtasks: ${_this.subtasks}, command: ${_this.command})';
}


}

/// @nodoc
abstract mixin class $WorkTemplateCopyWith<$Res>  {
  factory $WorkTemplateCopyWith(WorkTemplate value, $Res Function(WorkTemplate) _then) = _$WorkTemplateCopyWithImpl;
@useResult
$Res call({
 String name, String? summary, String? details, List<String> subtasks, WorkCommand? command
});


$WorkCommandCopyWith<$Res>? get command;

}
/// @nodoc
class _$WorkTemplateCopyWithImpl<$Res>
    implements $WorkTemplateCopyWith<$Res> {
  _$WorkTemplateCopyWithImpl(this._self, this._then);

  final WorkTemplate _self;
  final $Res Function(WorkTemplate) _then;

/// Create a copy of WorkTemplate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? command = freezed,}) {
  return _then(WorkTemplate(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self.subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<String>,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as WorkCommand?,
  ));
}
/// Create a copy of WorkTemplate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkCommandCopyWith<$Res>? get command {
    if (_self.command == null) {
    return null;
  }

  return $WorkCommandCopyWith<$Res>(_self.command!, (value) {
    return _then(_self.copyWith(command: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _WorkTemplate implements WorkTemplate {
  const _WorkTemplate({required this.name, required this.summary, required this.details, required  List<String> subtasks, required this.command}): _subtasks = subtasks;
  factory _WorkTemplate.fromJson(Map<String, dynamic> json) => _$WorkTemplateFromJson(json);

@override final  String name;
@override final  String? summary;
@override final  String? details;
 final  List<String> _subtasks;
@override List<String> get subtasks {
  if (_subtasks is EqualUnmodifiableListView) return _subtasks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_subtasks);
}

/// A shell command each fire runs first, whose result is appended to the
/// item's details; only a duty adopted from a pre-pivot task has one.
@override final  WorkCommand? command;

/// Create a copy of WorkTemplate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkTemplateCopyWith<_WorkTemplate> get copyWith => __$WorkTemplateCopyWithImpl<_WorkTemplate>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkTemplateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkTemplate&&(identical(other.name, name) || other.name == name)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.details, details) || other.details == details)&&const DeepCollectionEquality().equals(other.subtasks, _subtasks)&&(identical(other.command, command) || other.command == command));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,summary,details,const DeepCollectionEquality().hash(_subtasks),command);
}

@override
String toString() {
    return 'WorkTemplate(name: $name, summary: $summary, details: $details, subtasks: $subtasks, command: $command)';
}


}

/// @nodoc
abstract mixin class _$WorkTemplateCopyWith<$Res> implements $WorkTemplateCopyWith<$Res> {
  factory _$WorkTemplateCopyWith(_WorkTemplate value, $Res Function(_WorkTemplate) _then) = __$WorkTemplateCopyWithImpl;
@override @useResult
$Res call({
 String name, String? summary, String? details, List<String> subtasks, WorkCommand? command
});


@override $WorkCommandCopyWith<$Res>? get command;

}
/// @nodoc
class __$WorkTemplateCopyWithImpl<$Res>
    implements _$WorkTemplateCopyWith<$Res> {
  __$WorkTemplateCopyWithImpl(this._self, this._then);

  final _WorkTemplate _self;
  final $Res Function(_WorkTemplate) _then;

/// Create a copy of WorkTemplate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? command = freezed,}) {
  return _then(_WorkTemplate(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self._subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<String>,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as WorkCommand?,
  ));
}

/// Create a copy of WorkTemplate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkCommandCopyWith<$Res>? get command {
    if (_self.command == null) {
    return null;
  }

  return $WorkCommandCopyWith<$Res>(_self.command!, (value) {
    return _then(_self.copyWith(command: value));
  });
}
}


/// @nodoc
mixin _$WorkCommand {

 String get command; String get workingDirectory;
/// Create a copy of WorkCommand
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkCommandCopyWith<WorkCommand> get copyWith => _$WorkCommandCopyWithImpl<WorkCommand>(this as WorkCommand, _$identity);

  /// Serializes this WorkCommand to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkCommand;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkCommand&&(identical(other.command, _this.command) || other.command == _this.command)&&(identical(other.workingDirectory, _this.workingDirectory) || other.workingDirectory == _this.workingDirectory));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkCommand;
  return Object.hash(runtimeType,_this.command,_this.workingDirectory);
}

@override
String toString() {
  final _this = this as WorkCommand;
  return 'WorkCommand(command: ${_this.command}, workingDirectory: ${_this.workingDirectory})';
}


}

/// @nodoc
abstract mixin class $WorkCommandCopyWith<$Res>  {
  factory $WorkCommandCopyWith(WorkCommand value, $Res Function(WorkCommand) _then) = _$WorkCommandCopyWithImpl;
@useResult
$Res call({
 String command, String workingDirectory
});




}
/// @nodoc
class _$WorkCommandCopyWithImpl<$Res>
    implements $WorkCommandCopyWith<$Res> {
  _$WorkCommandCopyWithImpl(this._self, this._then);

  final WorkCommand _self;
  final $Res Function(WorkCommand) _then;

/// Create a copy of WorkCommand
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? command = null,Object? workingDirectory = null,}) {
  return _then(WorkCommand(
command: null == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String,workingDirectory: null == workingDirectory ? _self.workingDirectory : workingDirectory // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkCommand implements WorkCommand {
  const _WorkCommand({required this.command, required this.workingDirectory});
  factory _WorkCommand.fromJson(Map<String, dynamic> json) => _$WorkCommandFromJson(json);

@override final  String command;
@override final  String workingDirectory;

/// Create a copy of WorkCommand
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkCommandCopyWith<_WorkCommand> get copyWith => __$WorkCommandCopyWithImpl<_WorkCommand>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkCommandToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkCommand&&(identical(other.command, command) || other.command == command)&&(identical(other.workingDirectory, workingDirectory) || other.workingDirectory == workingDirectory));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,command,workingDirectory);
}

@override
String toString() {
    return 'WorkCommand(command: $command, workingDirectory: $workingDirectory)';
}


}

/// @nodoc
abstract mixin class _$WorkCommandCopyWith<$Res> implements $WorkCommandCopyWith<$Res> {
  factory _$WorkCommandCopyWith(_WorkCommand value, $Res Function(_WorkCommand) _then) = __$WorkCommandCopyWithImpl;
@override @useResult
$Res call({
 String command, String workingDirectory
});




}
/// @nodoc
class __$WorkCommandCopyWithImpl<$Res>
    implements _$WorkCommandCopyWith<$Res> {
  __$WorkCommandCopyWithImpl(this._self, this._then);

  final _WorkCommand _self;
  final $Res Function(_WorkCommand) _then;

/// Create a copy of WorkCommand
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? command = null,Object? workingDirectory = null,}) {
  return _then(_WorkCommand(
command: null == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String,workingDirectory: null == workingDirectory ? _self.workingDirectory : workingDirectory // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
