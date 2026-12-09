// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'record_first_session_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RecordFirstSessionRequest {

/// Attributes the first session to this computer. Null before the bridge
/// has registered.
 String? get bridgeId;
/// Create a copy of RecordFirstSessionRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecordFirstSessionRequestCopyWith<RecordFirstSessionRequest> get copyWith => _$RecordFirstSessionRequestCopyWithImpl<RecordFirstSessionRequest>(this as RecordFirstSessionRequest, _$identity);

  /// Serializes this RecordFirstSessionRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RecordFirstSessionRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecordFirstSessionRequest&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RecordFirstSessionRequest;
  return Object.hash(runtimeType,_this.bridgeId);
}

@override
String toString() {
  final _this = this as RecordFirstSessionRequest;
  return 'RecordFirstSessionRequest(bridgeId: ${_this.bridgeId})';
}


}

/// @nodoc
abstract mixin class $RecordFirstSessionRequestCopyWith<$Res>  {
  factory $RecordFirstSessionRequestCopyWith(RecordFirstSessionRequest value, $Res Function(RecordFirstSessionRequest) _then) = _$RecordFirstSessionRequestCopyWithImpl;
@useResult
$Res call({
 String? bridgeId
});




}
/// @nodoc
class _$RecordFirstSessionRequestCopyWithImpl<$Res>
    implements $RecordFirstSessionRequestCopyWith<$Res> {
  _$RecordFirstSessionRequestCopyWithImpl(this._self, this._then);

  final RecordFirstSessionRequest _self;
  final $Res Function(RecordFirstSessionRequest) _then;

/// Create a copy of RecordFirstSessionRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bridgeId = freezed,}) {
  return _then(RecordFirstSessionRequest(
bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createFactory: false)

class _RecordFirstSessionRequest implements RecordFirstSessionRequest {
  const _RecordFirstSessionRequest({required this.bridgeId});
  

/// Attributes the first session to this computer. Null before the bridge
/// has registered.
@override final  String? bridgeId;

/// Create a copy of RecordFirstSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecordFirstSessionRequestCopyWith<_RecordFirstSessionRequest> get copyWith => __$RecordFirstSessionRequestCopyWithImpl<_RecordFirstSessionRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecordFirstSessionRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecordFirstSessionRequest&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId);
}

@override
String toString() {
    return 'RecordFirstSessionRequest(bridgeId: $bridgeId)';
}


}

/// @nodoc
abstract mixin class _$RecordFirstSessionRequestCopyWith<$Res> implements $RecordFirstSessionRequestCopyWith<$Res> {
  factory _$RecordFirstSessionRequestCopyWith(_RecordFirstSessionRequest value, $Res Function(_RecordFirstSessionRequest) _then) = __$RecordFirstSessionRequestCopyWithImpl;
@override @useResult
$Res call({
 String? bridgeId
});




}
/// @nodoc
class __$RecordFirstSessionRequestCopyWithImpl<$Res>
    implements _$RecordFirstSessionRequestCopyWith<$Res> {
  __$RecordFirstSessionRequestCopyWithImpl(this._self, this._then);

  final _RecordFirstSessionRequest _self;
  final $Res Function(_RecordFirstSessionRequest) _then;

/// Create a copy of RecordFirstSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = freezed,}) {
  return _then(_RecordFirstSessionRequest(
bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
