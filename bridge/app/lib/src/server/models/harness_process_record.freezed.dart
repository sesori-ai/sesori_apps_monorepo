// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'harness_process_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HarnessProcessRecords {

 List<HarnessProcessRecord> get processes;
/// Create a copy of HarnessProcessRecords
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HarnessProcessRecordsCopyWith<HarnessProcessRecords> get copyWith => _$HarnessProcessRecordsCopyWithImpl<HarnessProcessRecords>(this as HarnessProcessRecords, _$identity);

  /// Serializes this HarnessProcessRecords to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HarnessProcessRecords;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessProcessRecords&&const DeepCollectionEquality().equals(other.processes, _this.processes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HarnessProcessRecords;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.processes));
}

@override
String toString() {
  final _this = this as HarnessProcessRecords;
  return 'HarnessProcessRecords(processes: ${_this.processes})';
}


}

/// @nodoc
abstract mixin class $HarnessProcessRecordsCopyWith<$Res>  {
  factory $HarnessProcessRecordsCopyWith(HarnessProcessRecords value, $Res Function(HarnessProcessRecords) _then) = _$HarnessProcessRecordsCopyWithImpl;
@useResult
$Res call({
 List<HarnessProcessRecord> processes
});




}
/// @nodoc
class _$HarnessProcessRecordsCopyWithImpl<$Res>
    implements $HarnessProcessRecordsCopyWith<$Res> {
  _$HarnessProcessRecordsCopyWithImpl(this._self, this._then);

  final HarnessProcessRecords _self;
  final $Res Function(HarnessProcessRecords) _then;

/// Create a copy of HarnessProcessRecords
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? processes = null,}) {
  return _then(HarnessProcessRecords(
processes: null == processes ? _self.processes : processes // ignore: cast_nullable_to_non_nullable
as List<HarnessProcessRecord>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HarnessProcessRecords extends HarnessProcessRecords {
  const _HarnessProcessRecords({required  List<HarnessProcessRecord> processes}): _processes = processes,super._();
  factory _HarnessProcessRecords.fromJson(Map<String, dynamic> json) => _$HarnessProcessRecordsFromJson(json);

 final  List<HarnessProcessRecord> _processes;
@override List<HarnessProcessRecord> get processes {
  if (_processes is EqualUnmodifiableListView) return _processes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_processes);
}


/// Create a copy of HarnessProcessRecords
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HarnessProcessRecordsCopyWith<_HarnessProcessRecords> get copyWith => __$HarnessProcessRecordsCopyWithImpl<_HarnessProcessRecords>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HarnessProcessRecordsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HarnessProcessRecords&&const DeepCollectionEquality().equals(other.processes, _processes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_processes));
}

@override
String toString() {
    return 'HarnessProcessRecords(processes: $processes)';
}


}

/// @nodoc
abstract mixin class _$HarnessProcessRecordsCopyWith<$Res> implements $HarnessProcessRecordsCopyWith<$Res> {
  factory _$HarnessProcessRecordsCopyWith(_HarnessProcessRecords value, $Res Function(_HarnessProcessRecords) _then) = __$HarnessProcessRecordsCopyWithImpl;
@override @useResult
$Res call({
 List<HarnessProcessRecord> processes
});




}
/// @nodoc
class __$HarnessProcessRecordsCopyWithImpl<$Res>
    implements _$HarnessProcessRecordsCopyWith<$Res> {
  __$HarnessProcessRecordsCopyWithImpl(this._self, this._then);

  final _HarnessProcessRecords _self;
  final $Res Function(_HarnessProcessRecords) _then;

/// Create a copy of HarnessProcessRecords
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? processes = null,}) {
  return _then(_HarnessProcessRecords(
processes: null == processes ? _self._processes : processes // ignore: cast_nullable_to_non_nullable
as List<HarnessProcessRecord>,
  ));
}


}


/// @nodoc
mixin _$HarnessProcessRecord {

 int get pid;/// The harness that runs in it, or null for one a sign-in or setup check
/// started, which holds no session.
 String? get pluginId; String? get workingDirectory; String get startMarker;/// The name of the launched program. Its arguments are never stored, since
/// they can hold prompts, settings or keys.
 String get program;/// The harness's fixed markers of its shared helpers.
 List<String> get sharedHelperArguments; int get bridgePid; String get bridgeStartMarker;/// Not its command line, which can hold a password option.
 String? get bridgeExecutable;
/// Create a copy of HarnessProcessRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HarnessProcessRecordCopyWith<HarnessProcessRecord> get copyWith => _$HarnessProcessRecordCopyWithImpl<HarnessProcessRecord>(this as HarnessProcessRecord, _$identity);

  /// Serializes this HarnessProcessRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HarnessProcessRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessProcessRecord&&(identical(other.pid, _this.pid) || other.pid == _this.pid)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.workingDirectory, _this.workingDirectory) || other.workingDirectory == _this.workingDirectory)&&(identical(other.startMarker, _this.startMarker) || other.startMarker == _this.startMarker)&&(identical(other.program, _this.program) || other.program == _this.program)&&const DeepCollectionEquality().equals(other.sharedHelperArguments, _this.sharedHelperArguments)&&(identical(other.bridgePid, _this.bridgePid) || other.bridgePid == _this.bridgePid)&&(identical(other.bridgeStartMarker, _this.bridgeStartMarker) || other.bridgeStartMarker == _this.bridgeStartMarker)&&(identical(other.bridgeExecutable, _this.bridgeExecutable) || other.bridgeExecutable == _this.bridgeExecutable));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HarnessProcessRecord;
  return Object.hash(runtimeType,_this.pid,_this.pluginId,_this.workingDirectory,_this.startMarker,_this.program,const DeepCollectionEquality().hash(_this.sharedHelperArguments),_this.bridgePid,_this.bridgeStartMarker,_this.bridgeExecutable);
}

@override
String toString() {
  final _this = this as HarnessProcessRecord;
  return 'HarnessProcessRecord(pid: ${_this.pid}, pluginId: ${_this.pluginId}, workingDirectory: ${_this.workingDirectory}, startMarker: ${_this.startMarker}, program: ${_this.program}, sharedHelperArguments: ${_this.sharedHelperArguments}, bridgePid: ${_this.bridgePid}, bridgeStartMarker: ${_this.bridgeStartMarker}, bridgeExecutable: ${_this.bridgeExecutable})';
}


}

/// @nodoc
abstract mixin class $HarnessProcessRecordCopyWith<$Res>  {
  factory $HarnessProcessRecordCopyWith(HarnessProcessRecord value, $Res Function(HarnessProcessRecord) _then) = _$HarnessProcessRecordCopyWithImpl;
@useResult
$Res call({
 int pid, String? pluginId, String? workingDirectory, String startMarker, String program, List<String> sharedHelperArguments, int bridgePid, String bridgeStartMarker, String? bridgeExecutable
});




}
/// @nodoc
class _$HarnessProcessRecordCopyWithImpl<$Res>
    implements $HarnessProcessRecordCopyWith<$Res> {
  _$HarnessProcessRecordCopyWithImpl(this._self, this._then);

  final HarnessProcessRecord _self;
  final $Res Function(HarnessProcessRecord) _then;

/// Create a copy of HarnessProcessRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pid = null,Object? pluginId = freezed,Object? workingDirectory = freezed,Object? startMarker = null,Object? program = null,Object? sharedHelperArguments = null,Object? bridgePid = null,Object? bridgeStartMarker = null,Object? bridgeExecutable = freezed,}) {
  return _then(HarnessProcessRecord(
pid: null == pid ? _self.pid : pid // ignore: cast_nullable_to_non_nullable
as int,pluginId: freezed == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String?,workingDirectory: freezed == workingDirectory ? _self.workingDirectory : workingDirectory // ignore: cast_nullable_to_non_nullable
as String?,startMarker: null == startMarker ? _self.startMarker : startMarker // ignore: cast_nullable_to_non_nullable
as String,program: null == program ? _self.program : program // ignore: cast_nullable_to_non_nullable
as String,sharedHelperArguments: null == sharedHelperArguments ? _self.sharedHelperArguments : sharedHelperArguments // ignore: cast_nullable_to_non_nullable
as List<String>,bridgePid: null == bridgePid ? _self.bridgePid : bridgePid // ignore: cast_nullable_to_non_nullable
as int,bridgeStartMarker: null == bridgeStartMarker ? _self.bridgeStartMarker : bridgeStartMarker // ignore: cast_nullable_to_non_nullable
as String,bridgeExecutable: freezed == bridgeExecutable ? _self.bridgeExecutable : bridgeExecutable // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HarnessProcessRecord extends HarnessProcessRecord {
  const _HarnessProcessRecord({required this.pid, required this.pluginId, required this.workingDirectory, required this.startMarker, required this.program, required  List<String> sharedHelperArguments, required this.bridgePid, required this.bridgeStartMarker, required this.bridgeExecutable}): _sharedHelperArguments = sharedHelperArguments,super._();
  factory _HarnessProcessRecord.fromJson(Map<String, dynamic> json) => _$HarnessProcessRecordFromJson(json);

@override final  int pid;
/// The harness that runs in it, or null for one a sign-in or setup check
/// started, which holds no session.
@override final  String? pluginId;
@override final  String? workingDirectory;
@override final  String startMarker;
/// The name of the launched program. Its arguments are never stored, since
/// they can hold prompts, settings or keys.
@override final  String program;
/// The harness's fixed markers of its shared helpers.
 final  List<String> _sharedHelperArguments;
/// The harness's fixed markers of its shared helpers.
@override List<String> get sharedHelperArguments {
  if (_sharedHelperArguments is EqualUnmodifiableListView) return _sharedHelperArguments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sharedHelperArguments);
}

@override final  int bridgePid;
@override final  String bridgeStartMarker;
/// Not its command line, which can hold a password option.
@override final  String? bridgeExecutable;

/// Create a copy of HarnessProcessRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HarnessProcessRecordCopyWith<_HarnessProcessRecord> get copyWith => __$HarnessProcessRecordCopyWithImpl<_HarnessProcessRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HarnessProcessRecordToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HarnessProcessRecord&&(identical(other.pid, pid) || other.pid == pid)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.workingDirectory, workingDirectory) || other.workingDirectory == workingDirectory)&&(identical(other.startMarker, startMarker) || other.startMarker == startMarker)&&(identical(other.program, program) || other.program == program)&&const DeepCollectionEquality().equals(other.sharedHelperArguments, _sharedHelperArguments)&&(identical(other.bridgePid, bridgePid) || other.bridgePid == bridgePid)&&(identical(other.bridgeStartMarker, bridgeStartMarker) || other.bridgeStartMarker == bridgeStartMarker)&&(identical(other.bridgeExecutable, bridgeExecutable) || other.bridgeExecutable == bridgeExecutable));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pid,pluginId,workingDirectory,startMarker,program,const DeepCollectionEquality().hash(_sharedHelperArguments),bridgePid,bridgeStartMarker,bridgeExecutable);
}

@override
String toString() {
    return 'HarnessProcessRecord(pid: $pid, pluginId: $pluginId, workingDirectory: $workingDirectory, startMarker: $startMarker, program: $program, sharedHelperArguments: $sharedHelperArguments, bridgePid: $bridgePid, bridgeStartMarker: $bridgeStartMarker, bridgeExecutable: $bridgeExecutable)';
}


}

/// @nodoc
abstract mixin class _$HarnessProcessRecordCopyWith<$Res> implements $HarnessProcessRecordCopyWith<$Res> {
  factory _$HarnessProcessRecordCopyWith(_HarnessProcessRecord value, $Res Function(_HarnessProcessRecord) _then) = __$HarnessProcessRecordCopyWithImpl;
@override @useResult
$Res call({
 int pid, String? pluginId, String? workingDirectory, String startMarker, String program, List<String> sharedHelperArguments, int bridgePid, String bridgeStartMarker, String? bridgeExecutable
});




}
/// @nodoc
class __$HarnessProcessRecordCopyWithImpl<$Res>
    implements _$HarnessProcessRecordCopyWith<$Res> {
  __$HarnessProcessRecordCopyWithImpl(this._self, this._then);

  final _HarnessProcessRecord _self;
  final $Res Function(_HarnessProcessRecord) _then;

/// Create a copy of HarnessProcessRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pid = null,Object? pluginId = freezed,Object? workingDirectory = freezed,Object? startMarker = null,Object? program = null,Object? sharedHelperArguments = null,Object? bridgePid = null,Object? bridgeStartMarker = null,Object? bridgeExecutable = freezed,}) {
  return _then(_HarnessProcessRecord(
pid: null == pid ? _self.pid : pid // ignore: cast_nullable_to_non_nullable
as int,pluginId: freezed == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String?,workingDirectory: freezed == workingDirectory ? _self.workingDirectory : workingDirectory // ignore: cast_nullable_to_non_nullable
as String?,startMarker: null == startMarker ? _self.startMarker : startMarker // ignore: cast_nullable_to_non_nullable
as String,program: null == program ? _self.program : program // ignore: cast_nullable_to_non_nullable
as String,sharedHelperArguments: null == sharedHelperArguments ? _self._sharedHelperArguments : sharedHelperArguments // ignore: cast_nullable_to_non_nullable
as List<String>,bridgePid: null == bridgePid ? _self.bridgePid : bridgePid // ignore: cast_nullable_to_non_nullable
as int,bridgeStartMarker: null == bridgeStartMarker ? _self.bridgeStartMarker : bridgeStartMarker // ignore: cast_nullable_to_non_nullable
as String,bridgeExecutable: freezed == bridgeExecutable ? _self.bridgeExecutable : bridgeExecutable // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
