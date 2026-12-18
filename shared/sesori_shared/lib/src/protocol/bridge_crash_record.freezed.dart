// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bridge_crash_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BridgeCrashRecord {

 String get type; List<String> get frames; String get bridgeVersion; DateTime get at;
/// Create a copy of BridgeCrashRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeCrashRecordCopyWith<BridgeCrashRecord> get copyWith => _$BridgeCrashRecordCopyWithImpl<BridgeCrashRecord>(this as BridgeCrashRecord, _$identity);

  /// Serializes this BridgeCrashRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BridgeCrashRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeCrashRecord&&(identical(other.type, _this.type) || other.type == _this.type)&&const DeepCollectionEquality().equals(other.frames, _this.frames)&&(identical(other.bridgeVersion, _this.bridgeVersion) || other.bridgeVersion == _this.bridgeVersion)&&(identical(other.at, _this.at) || other.at == _this.at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BridgeCrashRecord;
  return Object.hash(runtimeType,_this.type,const DeepCollectionEquality().hash(_this.frames),_this.bridgeVersion,_this.at);
}

@override
String toString() {
  final _this = this as BridgeCrashRecord;
  return 'BridgeCrashRecord(type: ${_this.type}, frames: ${_this.frames}, bridgeVersion: ${_this.bridgeVersion}, at: ${_this.at})';
}


}

/// @nodoc
abstract mixin class $BridgeCrashRecordCopyWith<$Res>  {
  factory $BridgeCrashRecordCopyWith(BridgeCrashRecord value, $Res Function(BridgeCrashRecord) _then) = _$BridgeCrashRecordCopyWithImpl;
@useResult
$Res call({
 String type, List<String> frames, String bridgeVersion, DateTime at
});




}
/// @nodoc
class _$BridgeCrashRecordCopyWithImpl<$Res>
    implements $BridgeCrashRecordCopyWith<$Res> {
  _$BridgeCrashRecordCopyWithImpl(this._self, this._then);

  final BridgeCrashRecord _self;
  final $Res Function(BridgeCrashRecord) _then;

/// Create a copy of BridgeCrashRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? frames = null,Object? bridgeVersion = null,Object? at = null,}) {
  return _then(BridgeCrashRecord(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,frames: null == frames ? _self.frames : frames // ignore: cast_nullable_to_non_nullable
as List<String>,bridgeVersion: null == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _BridgeCrashRecord implements BridgeCrashRecord {
  const _BridgeCrashRecord({required this.type, required  List<String> frames, required this.bridgeVersion, required this.at}): _frames = frames;
  factory _BridgeCrashRecord.fromJson(Map<String, dynamic> json) => _$BridgeCrashRecordFromJson(json);

@override final  String type;
 final  List<String> _frames;
@override List<String> get frames {
  if (_frames is EqualUnmodifiableListView) return _frames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_frames);
}

@override final  String bridgeVersion;
@override final  DateTime at;

/// Create a copy of BridgeCrashRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BridgeCrashRecordCopyWith<_BridgeCrashRecord> get copyWith => __$BridgeCrashRecordCopyWithImpl<_BridgeCrashRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BridgeCrashRecordToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BridgeCrashRecord&&(identical(other.type, type) || other.type == type)&&const DeepCollectionEquality().equals(other.frames, _frames)&&(identical(other.bridgeVersion, bridgeVersion) || other.bridgeVersion == bridgeVersion)&&(identical(other.at, at) || other.at == at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,const DeepCollectionEquality().hash(_frames),bridgeVersion,at);
}

@override
String toString() {
    return 'BridgeCrashRecord(type: $type, frames: $frames, bridgeVersion: $bridgeVersion, at: $at)';
}


}

/// @nodoc
abstract mixin class _$BridgeCrashRecordCopyWith<$Res> implements $BridgeCrashRecordCopyWith<$Res> {
  factory _$BridgeCrashRecordCopyWith(_BridgeCrashRecord value, $Res Function(_BridgeCrashRecord) _then) = __$BridgeCrashRecordCopyWithImpl;
@override @useResult
$Res call({
 String type, List<String> frames, String bridgeVersion, DateTime at
});




}
/// @nodoc
class __$BridgeCrashRecordCopyWithImpl<$Res>
    implements _$BridgeCrashRecordCopyWith<$Res> {
  __$BridgeCrashRecordCopyWithImpl(this._self, this._then);

  final _BridgeCrashRecord _self;
  final $Res Function(_BridgeCrashRecord) _then;

/// Create a copy of BridgeCrashRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? frames = null,Object? bridgeVersion = null,Object? at = null,}) {
  return _then(_BridgeCrashRecord(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,frames: null == frames ? _self._frames : frames // ignore: cast_nullable_to_non_nullable
as List<String>,bridgeVersion: null == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
