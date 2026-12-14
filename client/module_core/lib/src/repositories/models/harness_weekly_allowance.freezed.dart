// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'harness_weekly_allowance.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HarnessWeeklyAllowance {

 String get pluginId; String get displayName;/// From 0 to 100.
 int get percentLeft;/// When the weekly window resets; null when the harness did not say.
 DateTime? get resetsAt;
/// Create a copy of HarnessWeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HarnessWeeklyAllowanceCopyWith<HarnessWeeklyAllowance> get copyWith => _$HarnessWeeklyAllowanceCopyWithImpl<HarnessWeeklyAllowance>(this as HarnessWeeklyAllowance, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HarnessWeeklyAllowance;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessWeeklyAllowance&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.percentLeft, _this.percentLeft) || other.percentLeft == _this.percentLeft)&&(identical(other.resetsAt, _this.resetsAt) || other.resetsAt == _this.resetsAt));
}


@override
int get hashCode {
  final _this = this as HarnessWeeklyAllowance;
  return Object.hash(runtimeType,_this.pluginId,_this.displayName,_this.percentLeft,_this.resetsAt);
}

@override
String toString() {
  final _this = this as HarnessWeeklyAllowance;
  return 'HarnessWeeklyAllowance(pluginId: ${_this.pluginId}, displayName: ${_this.displayName}, percentLeft: ${_this.percentLeft}, resetsAt: ${_this.resetsAt})';
}


}

/// @nodoc
abstract mixin class $HarnessWeeklyAllowanceCopyWith<$Res>  {
  factory $HarnessWeeklyAllowanceCopyWith(HarnessWeeklyAllowance value, $Res Function(HarnessWeeklyAllowance) _then) = _$HarnessWeeklyAllowanceCopyWithImpl;
@useResult
$Res call({
 String pluginId, String displayName, int percentLeft, DateTime? resetsAt
});




}
/// @nodoc
class _$HarnessWeeklyAllowanceCopyWithImpl<$Res>
    implements $HarnessWeeklyAllowanceCopyWith<$Res> {
  _$HarnessWeeklyAllowanceCopyWithImpl(this._self, this._then);

  final HarnessWeeklyAllowance _self;
  final $Res Function(HarnessWeeklyAllowance) _then;

/// Create a copy of HarnessWeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pluginId = null,Object? displayName = null,Object? percentLeft = null,Object? resetsAt = freezed,}) {
  return _then(HarnessWeeklyAllowance(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,percentLeft: null == percentLeft ? _self.percentLeft : percentLeft // ignore: cast_nullable_to_non_nullable
as int,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}



/// @nodoc


class _HarnessWeeklyAllowance implements HarnessWeeklyAllowance {
  const _HarnessWeeklyAllowance({required this.pluginId, required this.displayName, required this.percentLeft, required this.resetsAt});
  

@override final  String pluginId;
@override final  String displayName;
/// From 0 to 100.
@override final  int percentLeft;
/// When the weekly window resets; null when the harness did not say.
@override final  DateTime? resetsAt;

/// Create a copy of HarnessWeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HarnessWeeklyAllowanceCopyWith<_HarnessWeeklyAllowance> get copyWith => __$HarnessWeeklyAllowanceCopyWithImpl<_HarnessWeeklyAllowance>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HarnessWeeklyAllowance&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.percentLeft, percentLeft) || other.percentLeft == percentLeft)&&(identical(other.resetsAt, resetsAt) || other.resetsAt == resetsAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,displayName,percentLeft,resetsAt);
}

@override
String toString() {
    return 'HarnessWeeklyAllowance(pluginId: $pluginId, displayName: $displayName, percentLeft: $percentLeft, resetsAt: $resetsAt)';
}


}

/// @nodoc
abstract mixin class _$HarnessWeeklyAllowanceCopyWith<$Res> implements $HarnessWeeklyAllowanceCopyWith<$Res> {
  factory _$HarnessWeeklyAllowanceCopyWith(_HarnessWeeklyAllowance value, $Res Function(_HarnessWeeklyAllowance) _then) = __$HarnessWeeklyAllowanceCopyWithImpl;
@override @useResult
$Res call({
 String pluginId, String displayName, int percentLeft, DateTime? resetsAt
});




}
/// @nodoc
class __$HarnessWeeklyAllowanceCopyWithImpl<$Res>
    implements _$HarnessWeeklyAllowanceCopyWith<$Res> {
  __$HarnessWeeklyAllowanceCopyWithImpl(this._self, this._then);

  final _HarnessWeeklyAllowance _self;
  final $Res Function(_HarnessWeeklyAllowance) _then;

/// Create a copy of HarnessWeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? displayName = null,Object? percentLeft = null,Object? resetsAt = freezed,}) {
  return _then(_HarnessWeeklyAllowance(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,percentLeft: null == percentLeft ? _self.percentLeft : percentLeft // ignore: cast_nullable_to_non_nullable
as int,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
