// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'weekly_allowance.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WeeklyAllowance {

 String get pluginId;/// The harness account this allowance belongs to; null for the
/// computer's own login.
 String? get accountId;/// Share of the weekly allowance used, from 0 to 100.
 int get usedPercent;/// When the weekly window resets, in milliseconds since the epoch; null
/// when the harness did not say.
 int? get resetsAt;
/// Create a copy of WeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeeklyAllowanceCopyWith<WeeklyAllowance> get copyWith => _$WeeklyAllowanceCopyWithImpl<WeeklyAllowance>(this as WeeklyAllowance, _$identity);

  /// Serializes this WeeklyAllowance to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WeeklyAllowance;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeeklyAllowance&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.usedPercent, _this.usedPercent) || other.usedPercent == _this.usedPercent)&&(identical(other.resetsAt, _this.resetsAt) || other.resetsAt == _this.resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WeeklyAllowance;
  return Object.hash(runtimeType,_this.pluginId,_this.accountId,_this.usedPercent,_this.resetsAt);
}

@override
String toString() {
  final _this = this as WeeklyAllowance;
  return 'WeeklyAllowance(pluginId: ${_this.pluginId}, accountId: ${_this.accountId}, usedPercent: ${_this.usedPercent}, resetsAt: ${_this.resetsAt})';
}


}

/// @nodoc
abstract mixin class $WeeklyAllowanceCopyWith<$Res>  {
  factory $WeeklyAllowanceCopyWith(WeeklyAllowance value, $Res Function(WeeklyAllowance) _then) = _$WeeklyAllowanceCopyWithImpl;
@useResult
$Res call({
 String pluginId, String? accountId, int usedPercent, int? resetsAt
});




}
/// @nodoc
class _$WeeklyAllowanceCopyWithImpl<$Res>
    implements $WeeklyAllowanceCopyWith<$Res> {
  _$WeeklyAllowanceCopyWithImpl(this._self, this._then);

  final WeeklyAllowance _self;
  final $Res Function(WeeklyAllowance) _then;

/// Create a copy of WeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pluginId = null,Object? accountId = freezed,Object? usedPercent = null,Object? resetsAt = freezed,}) {
  return _then(WeeklyAllowance(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,usedPercent: null == usedPercent ? _self.usedPercent : usedPercent // ignore: cast_nullable_to_non_nullable
as int,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WeeklyAllowance implements WeeklyAllowance {
  const _WeeklyAllowance({required this.pluginId, required this.accountId, required this.usedPercent, required this.resetsAt});
  factory _WeeklyAllowance.fromJson(Map<String, dynamic> json) => _$WeeklyAllowanceFromJson(json);

@override final  String pluginId;
/// The harness account this allowance belongs to; null for the
/// computer's own login.
@override final  String? accountId;
/// Share of the weekly allowance used, from 0 to 100.
@override final  int usedPercent;
/// When the weekly window resets, in milliseconds since the epoch; null
/// when the harness did not say.
@override final  int? resetsAt;

/// Create a copy of WeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WeeklyAllowanceCopyWith<_WeeklyAllowance> get copyWith => __$WeeklyAllowanceCopyWithImpl<_WeeklyAllowance>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WeeklyAllowanceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WeeklyAllowance&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.usedPercent, usedPercent) || other.usedPercent == usedPercent)&&(identical(other.resetsAt, resetsAt) || other.resetsAt == resetsAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,accountId,usedPercent,resetsAt);
}

@override
String toString() {
    return 'WeeklyAllowance(pluginId: $pluginId, accountId: $accountId, usedPercent: $usedPercent, resetsAt: $resetsAt)';
}


}

/// @nodoc
abstract mixin class _$WeeklyAllowanceCopyWith<$Res> implements $WeeklyAllowanceCopyWith<$Res> {
  factory _$WeeklyAllowanceCopyWith(_WeeklyAllowance value, $Res Function(_WeeklyAllowance) _then) = __$WeeklyAllowanceCopyWithImpl;
@override @useResult
$Res call({
 String pluginId, String? accountId, int usedPercent, int? resetsAt
});




}
/// @nodoc
class __$WeeklyAllowanceCopyWithImpl<$Res>
    implements _$WeeklyAllowanceCopyWith<$Res> {
  __$WeeklyAllowanceCopyWithImpl(this._self, this._then);

  final _WeeklyAllowance _self;
  final $Res Function(_WeeklyAllowance) _then;

/// Create a copy of WeeklyAllowance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? accountId = freezed,Object? usedPercent = null,Object? resetsAt = freezed,}) {
  return _then(_WeeklyAllowance(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,usedPercent: null == usedPercent ? _self.usedPercent : usedPercent // ignore: cast_nullable_to_non_nullable
as int,resetsAt: freezed == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$WeeklyAllowanceListResponse {

 List<WeeklyAllowance> get allowances;
/// Create a copy of WeeklyAllowanceListResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeeklyAllowanceListResponseCopyWith<WeeklyAllowanceListResponse> get copyWith => _$WeeklyAllowanceListResponseCopyWithImpl<WeeklyAllowanceListResponse>(this as WeeklyAllowanceListResponse, _$identity);

  /// Serializes this WeeklyAllowanceListResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WeeklyAllowanceListResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeeklyAllowanceListResponse&&const DeepCollectionEquality().equals(other.allowances, _this.allowances));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WeeklyAllowanceListResponse;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.allowances));
}

@override
String toString() {
  final _this = this as WeeklyAllowanceListResponse;
  return 'WeeklyAllowanceListResponse(allowances: ${_this.allowances})';
}


}

/// @nodoc
abstract mixin class $WeeklyAllowanceListResponseCopyWith<$Res>  {
  factory $WeeklyAllowanceListResponseCopyWith(WeeklyAllowanceListResponse value, $Res Function(WeeklyAllowanceListResponse) _then) = _$WeeklyAllowanceListResponseCopyWithImpl;
@useResult
$Res call({
 List<WeeklyAllowance> allowances
});




}
/// @nodoc
class _$WeeklyAllowanceListResponseCopyWithImpl<$Res>
    implements $WeeklyAllowanceListResponseCopyWith<$Res> {
  _$WeeklyAllowanceListResponseCopyWithImpl(this._self, this._then);

  final WeeklyAllowanceListResponse _self;
  final $Res Function(WeeklyAllowanceListResponse) _then;

/// Create a copy of WeeklyAllowanceListResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? allowances = null,}) {
  return _then(WeeklyAllowanceListResponse(
allowances: null == allowances ? _self.allowances : allowances // ignore: cast_nullable_to_non_nullable
as List<WeeklyAllowance>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WeeklyAllowanceListResponse implements WeeklyAllowanceListResponse {
  const _WeeklyAllowanceListResponse({required  List<WeeklyAllowance> allowances}): _allowances = allowances;
  factory _WeeklyAllowanceListResponse.fromJson(Map<String, dynamic> json) => _$WeeklyAllowanceListResponseFromJson(json);

 final  List<WeeklyAllowance> _allowances;
@override List<WeeklyAllowance> get allowances {
  if (_allowances is EqualUnmodifiableListView) return _allowances;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allowances);
}


/// Create a copy of WeeklyAllowanceListResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WeeklyAllowanceListResponseCopyWith<_WeeklyAllowanceListResponse> get copyWith => __$WeeklyAllowanceListResponseCopyWithImpl<_WeeklyAllowanceListResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WeeklyAllowanceListResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WeeklyAllowanceListResponse&&const DeepCollectionEquality().equals(other.allowances, _allowances));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_allowances));
}

@override
String toString() {
    return 'WeeklyAllowanceListResponse(allowances: $allowances)';
}


}

/// @nodoc
abstract mixin class _$WeeklyAllowanceListResponseCopyWith<$Res> implements $WeeklyAllowanceListResponseCopyWith<$Res> {
  factory _$WeeklyAllowanceListResponseCopyWith(_WeeklyAllowanceListResponse value, $Res Function(_WeeklyAllowanceListResponse) _then) = __$WeeklyAllowanceListResponseCopyWithImpl;
@override @useResult
$Res call({
 List<WeeklyAllowance> allowances
});




}
/// @nodoc
class __$WeeklyAllowanceListResponseCopyWithImpl<$Res>
    implements _$WeeklyAllowanceListResponseCopyWith<$Res> {
  __$WeeklyAllowanceListResponseCopyWithImpl(this._self, this._then);

  final _WeeklyAllowanceListResponse _self;
  final $Res Function(_WeeklyAllowanceListResponse) _then;

/// Create a copy of WeeklyAllowanceListResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? allowances = null,}) {
  return _then(_WeeklyAllowanceListResponse(
allowances: null == allowances ? _self._allowances : allowances // ignore: cast_nullable_to_non_nullable
as List<WeeklyAllowance>,
  ));
}


}

// dart format on
