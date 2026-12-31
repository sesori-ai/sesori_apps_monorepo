// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dismiss_notification_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DismissNotificationRequest {

 String get collapseKey;
/// Create a copy of DismissNotificationRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DismissNotificationRequestCopyWith<DismissNotificationRequest> get copyWith => _$DismissNotificationRequestCopyWithImpl<DismissNotificationRequest>(this as DismissNotificationRequest, _$identity);

  /// Serializes this DismissNotificationRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DismissNotificationRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DismissNotificationRequest&&(identical(other.collapseKey, _this.collapseKey) || other.collapseKey == _this.collapseKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DismissNotificationRequest;
  return Object.hash(runtimeType,_this.collapseKey);
}

@override
String toString() {
  final _this = this as DismissNotificationRequest;
  return 'DismissNotificationRequest(collapseKey: ${_this.collapseKey})';
}


}

/// @nodoc
abstract mixin class $DismissNotificationRequestCopyWith<$Res>  {
  factory $DismissNotificationRequestCopyWith(DismissNotificationRequest value, $Res Function(DismissNotificationRequest) _then) = _$DismissNotificationRequestCopyWithImpl;
@useResult
$Res call({
 String collapseKey
});




}
/// @nodoc
class _$DismissNotificationRequestCopyWithImpl<$Res>
    implements $DismissNotificationRequestCopyWith<$Res> {
  _$DismissNotificationRequestCopyWithImpl(this._self, this._then);

  final DismissNotificationRequest _self;
  final $Res Function(DismissNotificationRequest) _then;

/// Create a copy of DismissNotificationRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? collapseKey = null,}) {
  return _then(DismissNotificationRequest(
collapseKey: null == collapseKey ? _self.collapseKey : collapseKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _DismissNotificationRequest implements DismissNotificationRequest {
  const _DismissNotificationRequest({required this.collapseKey});
  factory _DismissNotificationRequest.fromJson(Map<String, dynamic> json) => _$DismissNotificationRequestFromJson(json);

@override final  String collapseKey;

/// Create a copy of DismissNotificationRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DismissNotificationRequestCopyWith<_DismissNotificationRequest> get copyWith => __$DismissNotificationRequestCopyWithImpl<_DismissNotificationRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DismissNotificationRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DismissNotificationRequest&&(identical(other.collapseKey, collapseKey) || other.collapseKey == collapseKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,collapseKey);
}

@override
String toString() {
    return 'DismissNotificationRequest(collapseKey: $collapseKey)';
}


}

/// @nodoc
abstract mixin class _$DismissNotificationRequestCopyWith<$Res> implements $DismissNotificationRequestCopyWith<$Res> {
  factory _$DismissNotificationRequestCopyWith(_DismissNotificationRequest value, $Res Function(_DismissNotificationRequest) _then) = __$DismissNotificationRequestCopyWithImpl;
@override @useResult
$Res call({
 String collapseKey
});




}
/// @nodoc
class __$DismissNotificationRequestCopyWithImpl<$Res>
    implements _$DismissNotificationRequestCopyWith<$Res> {
  __$DismissNotificationRequestCopyWithImpl(this._self, this._then);

  final _DismissNotificationRequest _self;
  final $Res Function(_DismissNotificationRequest) _then;

/// Create a copy of DismissNotificationRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? collapseKey = null,}) {
  return _then(_DismissNotificationRequest(
collapseKey: null == collapseKey ? _self.collapseKey : collapseKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
