// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'desktop_link_email_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DesktopLinkEmailState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopLinkEmailState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopLinkEmailState()';
}


}

/// @nodoc
class $DesktopLinkEmailStateCopyWith<$Res>  {
$DesktopLinkEmailStateCopyWith(DesktopLinkEmailState _, $Res Function(DesktopLinkEmailState) __);
}



/// @nodoc


class DesktopLinkEmailIdle implements DesktopLinkEmailState {
  const DesktopLinkEmailIdle();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopLinkEmailIdle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopLinkEmailState.idle()';
}


}




/// @nodoc


class DesktopLinkEmailSending implements DesktopLinkEmailState {
  const DesktopLinkEmailSending();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopLinkEmailSending);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopLinkEmailState.sending()';
}


}




/// @nodoc


class DesktopLinkEmailSentState implements DesktopLinkEmailState {
  const DesktopLinkEmailSentState({required this.email});
  

 final  String email;

/// Create a copy of DesktopLinkEmailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopLinkEmailSentStateCopyWith<DesktopLinkEmailSentState> get copyWith => _$DesktopLinkEmailSentStateCopyWithImpl<DesktopLinkEmailSentState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopLinkEmailSentState&&(identical(other.email, email) || other.email == email));
}


@override
int get hashCode {
    return Object.hash(runtimeType,email);
}

@override
String toString() {
    return 'DesktopLinkEmailState.sent(email: $email)';
}


}

/// @nodoc
abstract mixin class $DesktopLinkEmailSentStateCopyWith<$Res> implements $DesktopLinkEmailStateCopyWith<$Res> {
  factory $DesktopLinkEmailSentStateCopyWith(DesktopLinkEmailSentState value, $Res Function(DesktopLinkEmailSentState) _then) = _$DesktopLinkEmailSentStateCopyWithImpl;
@useResult
$Res call({
 String email
});




}
/// @nodoc
class _$DesktopLinkEmailSentStateCopyWithImpl<$Res>
    implements $DesktopLinkEmailSentStateCopyWith<$Res> {
  _$DesktopLinkEmailSentStateCopyWithImpl(this._self, this._then);

  final DesktopLinkEmailSentState _self;
  final $Res Function(DesktopLinkEmailSentState) _then;

/// Create a copy of DesktopLinkEmailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? email = null,}) {
  return _then(DesktopLinkEmailSentState(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class DesktopLinkEmailNotSentState implements DesktopLinkEmailState {
  const DesktopLinkEmailNotSentState({required this.reason});
  

 final  DesktopLinkEmailNotSentReason reason;

/// Create a copy of DesktopLinkEmailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopLinkEmailNotSentStateCopyWith<DesktopLinkEmailNotSentState> get copyWith => _$DesktopLinkEmailNotSentStateCopyWithImpl<DesktopLinkEmailNotSentState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopLinkEmailNotSentState&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'DesktopLinkEmailState.notSent(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $DesktopLinkEmailNotSentStateCopyWith<$Res> implements $DesktopLinkEmailStateCopyWith<$Res> {
  factory $DesktopLinkEmailNotSentStateCopyWith(DesktopLinkEmailNotSentState value, $Res Function(DesktopLinkEmailNotSentState) _then) = _$DesktopLinkEmailNotSentStateCopyWithImpl;
@useResult
$Res call({
 DesktopLinkEmailNotSentReason reason
});




}
/// @nodoc
class _$DesktopLinkEmailNotSentStateCopyWithImpl<$Res>
    implements $DesktopLinkEmailNotSentStateCopyWith<$Res> {
  _$DesktopLinkEmailNotSentStateCopyWithImpl(this._self, this._then);

  final DesktopLinkEmailNotSentState _self;
  final $Res Function(DesktopLinkEmailNotSentState) _then;

/// Create a copy of DesktopLinkEmailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(DesktopLinkEmailNotSentState(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as DesktopLinkEmailNotSentReason,
  ));
}


}

// dart format on
