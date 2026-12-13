// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'send_notification_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SendNotificationResponse {

/// How many devices the push service accepted the push for.
 int get devicesNotified;@JsonKey(unknownEnumValue: NotificationSendOutcome.unknown) NotificationSendOutcome get outcome;
/// Create a copy of SendNotificationResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SendNotificationResponseCopyWith<SendNotificationResponse> get copyWith => _$SendNotificationResponseCopyWithImpl<SendNotificationResponse>(this as SendNotificationResponse, _$identity);

  /// Serializes this SendNotificationResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SendNotificationResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendNotificationResponse&&(identical(other.devicesNotified, _this.devicesNotified) || other.devicesNotified == _this.devicesNotified)&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SendNotificationResponse;
  return Object.hash(runtimeType,_this.devicesNotified,_this.outcome);
}

@override
String toString() {
  final _this = this as SendNotificationResponse;
  return 'SendNotificationResponse(devicesNotified: ${_this.devicesNotified}, outcome: ${_this.outcome})';
}


}

/// @nodoc
abstract mixin class $SendNotificationResponseCopyWith<$Res>  {
  factory $SendNotificationResponseCopyWith(SendNotificationResponse value, $Res Function(SendNotificationResponse) _then) = _$SendNotificationResponseCopyWithImpl;
@useResult
$Res call({
 int devicesNotified,@JsonKey(unknownEnumValue: NotificationSendOutcome.unknown) NotificationSendOutcome outcome
});




}
/// @nodoc
class _$SendNotificationResponseCopyWithImpl<$Res>
    implements $SendNotificationResponseCopyWith<$Res> {
  _$SendNotificationResponseCopyWithImpl(this._self, this._then);

  final SendNotificationResponse _self;
  final $Res Function(SendNotificationResponse) _then;

/// Create a copy of SendNotificationResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? devicesNotified = null,Object? outcome = null,}) {
  return _then(SendNotificationResponse(
devicesNotified: null == devicesNotified ? _self.devicesNotified : devicesNotified // ignore: cast_nullable_to_non_nullable
as int,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as NotificationSendOutcome,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SendNotificationResponse implements SendNotificationResponse {
  const _SendNotificationResponse({required this.devicesNotified, @JsonKey(unknownEnumValue: NotificationSendOutcome.unknown) required this.outcome});
  factory _SendNotificationResponse.fromJson(Map<String, dynamic> json) => _$SendNotificationResponseFromJson(json);

/// How many devices the push service accepted the push for.
@override final  int devicesNotified;
@override@JsonKey(unknownEnumValue: NotificationSendOutcome.unknown) final  NotificationSendOutcome outcome;

/// Create a copy of SendNotificationResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SendNotificationResponseCopyWith<_SendNotificationResponse> get copyWith => __$SendNotificationResponseCopyWithImpl<_SendNotificationResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SendNotificationResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SendNotificationResponse&&(identical(other.devicesNotified, devicesNotified) || other.devicesNotified == devicesNotified)&&(identical(other.outcome, outcome) || other.outcome == outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,devicesNotified,outcome);
}

@override
String toString() {
    return 'SendNotificationResponse(devicesNotified: $devicesNotified, outcome: $outcome)';
}


}

/// @nodoc
abstract mixin class _$SendNotificationResponseCopyWith<$Res> implements $SendNotificationResponseCopyWith<$Res> {
  factory _$SendNotificationResponseCopyWith(_SendNotificationResponse value, $Res Function(_SendNotificationResponse) _then) = __$SendNotificationResponseCopyWithImpl;
@override @useResult
$Res call({
 int devicesNotified,@JsonKey(unknownEnumValue: NotificationSendOutcome.unknown) NotificationSendOutcome outcome
});




}
/// @nodoc
class __$SendNotificationResponseCopyWithImpl<$Res>
    implements _$SendNotificationResponseCopyWith<$Res> {
  __$SendNotificationResponseCopyWithImpl(this._self, this._then);

  final _SendNotificationResponse _self;
  final $Res Function(_SendNotificationResponse) _then;

/// Create a copy of SendNotificationResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? devicesNotified = null,Object? outcome = null,}) {
  return _then(_SendNotificationResponse(
devicesNotified: null == devicesNotified ? _self.devicesNotified : devicesNotified // ignore: cast_nullable_to_non_nullable
as int,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as NotificationSendOutcome,
  ));
}


}

// dart format on
