// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_analytics_preference_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProductAnalyticsPreferenceResponse {

@JsonKey(unknownEnumValue: ProductAnalyticsPreference.unknown) ProductAnalyticsPreference get preference;
/// Create a copy of ProductAnalyticsPreferenceResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductAnalyticsPreferenceResponseCopyWith<ProductAnalyticsPreferenceResponse> get copyWith => _$ProductAnalyticsPreferenceResponseCopyWithImpl<ProductAnalyticsPreferenceResponse>(this as ProductAnalyticsPreferenceResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProductAnalyticsPreferenceResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductAnalyticsPreferenceResponse&&(identical(other.preference, _this.preference) || other.preference == _this.preference));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ProductAnalyticsPreferenceResponse;
  return Object.hash(runtimeType,_this.preference);
}

@override
String toString() {
  final _this = this as ProductAnalyticsPreferenceResponse;
  return 'ProductAnalyticsPreferenceResponse(preference: ${_this.preference})';
}


}

/// @nodoc
abstract mixin class $ProductAnalyticsPreferenceResponseCopyWith<$Res>  {
  factory $ProductAnalyticsPreferenceResponseCopyWith(ProductAnalyticsPreferenceResponse value, $Res Function(ProductAnalyticsPreferenceResponse) _then) = _$ProductAnalyticsPreferenceResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: ProductAnalyticsPreference.unknown) ProductAnalyticsPreference preference
});




}
/// @nodoc
class _$ProductAnalyticsPreferenceResponseCopyWithImpl<$Res>
    implements $ProductAnalyticsPreferenceResponseCopyWith<$Res> {
  _$ProductAnalyticsPreferenceResponseCopyWithImpl(this._self, this._then);

  final ProductAnalyticsPreferenceResponse _self;
  final $Res Function(ProductAnalyticsPreferenceResponse) _then;

/// Create a copy of ProductAnalyticsPreferenceResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? preference = null,}) {
  return _then(ProductAnalyticsPreferenceResponse(
preference: null == preference ? _self.preference : preference // ignore: cast_nullable_to_non_nullable
as ProductAnalyticsPreference,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ProductAnalyticsPreferenceResponse implements ProductAnalyticsPreferenceResponse {
  const _ProductAnalyticsPreferenceResponse({@JsonKey(unknownEnumValue: ProductAnalyticsPreference.unknown) required this.preference});
  factory _ProductAnalyticsPreferenceResponse.fromJson(Map<String, dynamic> json) => _$ProductAnalyticsPreferenceResponseFromJson(json);

@override@JsonKey(unknownEnumValue: ProductAnalyticsPreference.unknown) final  ProductAnalyticsPreference preference;

/// Create a copy of ProductAnalyticsPreferenceResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductAnalyticsPreferenceResponseCopyWith<_ProductAnalyticsPreferenceResponse> get copyWith => __$ProductAnalyticsPreferenceResponseCopyWithImpl<_ProductAnalyticsPreferenceResponse>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductAnalyticsPreferenceResponse&&(identical(other.preference, preference) || other.preference == preference));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,preference);
}

@override
String toString() {
    return 'ProductAnalyticsPreferenceResponse(preference: $preference)';
}


}

/// @nodoc
abstract mixin class _$ProductAnalyticsPreferenceResponseCopyWith<$Res> implements $ProductAnalyticsPreferenceResponseCopyWith<$Res> {
  factory _$ProductAnalyticsPreferenceResponseCopyWith(_ProductAnalyticsPreferenceResponse value, $Res Function(_ProductAnalyticsPreferenceResponse) _then) = __$ProductAnalyticsPreferenceResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: ProductAnalyticsPreference.unknown) ProductAnalyticsPreference preference
});




}
/// @nodoc
class __$ProductAnalyticsPreferenceResponseCopyWithImpl<$Res>
    implements _$ProductAnalyticsPreferenceResponseCopyWith<$Res> {
  __$ProductAnalyticsPreferenceResponseCopyWithImpl(this._self, this._then);

  final _ProductAnalyticsPreferenceResponse _self;
  final $Res Function(_ProductAnalyticsPreferenceResponse) _then;

/// Create a copy of ProductAnalyticsPreferenceResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? preference = null,}) {
  return _then(_ProductAnalyticsPreferenceResponse(
preference: null == preference ? _self.preference : preference // ignore: cast_nullable_to_non_nullable
as ProductAnalyticsPreference,
  ));
}


}

// dart format on
