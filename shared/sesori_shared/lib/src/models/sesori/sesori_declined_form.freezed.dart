// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_declined_form.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriDeclinedForm {

/// The MCP server that asked, or null when the harness doesn't name it.
 String? get serverName;@JsonKey(unknownEnumValue: SesoriFormDeclineReason.unknown) SesoriFormDeclineReason get reason;
/// Create a copy of SesoriDeclinedForm
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriDeclinedFormCopyWith<SesoriDeclinedForm> get copyWith => _$SesoriDeclinedFormCopyWithImpl<SesoriDeclinedForm>(this as SesoriDeclinedForm, _$identity);

  /// Serializes this SesoriDeclinedForm to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriDeclinedForm;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriDeclinedForm&&(identical(other.serverName, _this.serverName) || other.serverName == _this.serverName)&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriDeclinedForm;
  return Object.hash(runtimeType,_this.serverName,_this.reason);
}

@override
String toString() {
  final _this = this as SesoriDeclinedForm;
  return 'SesoriDeclinedForm(serverName: ${_this.serverName}, reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $SesoriDeclinedFormCopyWith<$Res>  {
  factory $SesoriDeclinedFormCopyWith(SesoriDeclinedForm value, $Res Function(SesoriDeclinedForm) _then) = _$SesoriDeclinedFormCopyWithImpl;
@useResult
$Res call({
 String? serverName,@JsonKey(unknownEnumValue: SesoriFormDeclineReason.unknown) SesoriFormDeclineReason reason
});




}
/// @nodoc
class _$SesoriDeclinedFormCopyWithImpl<$Res>
    implements $SesoriDeclinedFormCopyWith<$Res> {
  _$SesoriDeclinedFormCopyWithImpl(this._self, this._then);

  final SesoriDeclinedForm _self;
  final $Res Function(SesoriDeclinedForm) _then;

/// Create a copy of SesoriDeclinedForm
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? serverName = freezed,Object? reason = null,}) {
  return _then(SesoriDeclinedForm(
serverName: freezed == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String?,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SesoriFormDeclineReason,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriDeclinedForm implements SesoriDeclinedForm {
  const _SesoriDeclinedForm({required this.serverName, @JsonKey(unknownEnumValue: SesoriFormDeclineReason.unknown) required this.reason});
  factory _SesoriDeclinedForm.fromJson(Map<String, dynamic> json) => _$SesoriDeclinedFormFromJson(json);

/// The MCP server that asked, or null when the harness doesn't name it.
@override final  String? serverName;
@override@JsonKey(unknownEnumValue: SesoriFormDeclineReason.unknown) final  SesoriFormDeclineReason reason;

/// Create a copy of SesoriDeclinedForm
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriDeclinedFormCopyWith<_SesoriDeclinedForm> get copyWith => __$SesoriDeclinedFormCopyWithImpl<_SesoriDeclinedForm>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriDeclinedFormToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriDeclinedForm&&(identical(other.serverName, serverName) || other.serverName == serverName)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,serverName,reason);
}

@override
String toString() {
    return 'SesoriDeclinedForm(serverName: $serverName, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$SesoriDeclinedFormCopyWith<$Res> implements $SesoriDeclinedFormCopyWith<$Res> {
  factory _$SesoriDeclinedFormCopyWith(_SesoriDeclinedForm value, $Res Function(_SesoriDeclinedForm) _then) = __$SesoriDeclinedFormCopyWithImpl;
@override @useResult
$Res call({
 String? serverName,@JsonKey(unknownEnumValue: SesoriFormDeclineReason.unknown) SesoriFormDeclineReason reason
});




}
/// @nodoc
class __$SesoriDeclinedFormCopyWithImpl<$Res>
    implements _$SesoriDeclinedFormCopyWith<$Res> {
  __$SesoriDeclinedFormCopyWithImpl(this._self, this._then);

  final _SesoriDeclinedForm _self;
  final $Res Function(_SesoriDeclinedForm) _then;

/// Create a copy of SesoriDeclinedForm
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? serverName = freezed,Object? reason = null,}) {
  return _then(_SesoriDeclinedForm(
serverName: freezed == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String?,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SesoriFormDeclineReason,
  ));
}


}

// dart format on
