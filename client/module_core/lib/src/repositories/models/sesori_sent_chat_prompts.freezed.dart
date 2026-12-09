// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_sent_chat_prompts.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriSentChatPrompts {

 Map<String, List<String>> get promptIdsByProfile;
/// Create a copy of SesoriSentChatPrompts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSentChatPromptsCopyWith<SesoriSentChatPrompts> get copyWith => _$SesoriSentChatPromptsCopyWithImpl<SesoriSentChatPrompts>(this as SesoriSentChatPrompts, _$identity);

  /// Serializes this SesoriSentChatPrompts to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSentChatPrompts;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSentChatPrompts&&const DeepCollectionEquality().equals(other.promptIdsByProfile, _this.promptIdsByProfile));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSentChatPrompts;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.promptIdsByProfile));
}

@override
String toString() {
  final _this = this as SesoriSentChatPrompts;
  return 'SesoriSentChatPrompts(promptIdsByProfile: ${_this.promptIdsByProfile})';
}


}

/// @nodoc
abstract mixin class $SesoriSentChatPromptsCopyWith<$Res>  {
  factory $SesoriSentChatPromptsCopyWith(SesoriSentChatPrompts value, $Res Function(SesoriSentChatPrompts) _then) = _$SesoriSentChatPromptsCopyWithImpl;
@useResult
$Res call({
 Map<String, List<String>> promptIdsByProfile
});




}
/// @nodoc
class _$SesoriSentChatPromptsCopyWithImpl<$Res>
    implements $SesoriSentChatPromptsCopyWith<$Res> {
  _$SesoriSentChatPromptsCopyWithImpl(this._self, this._then);

  final SesoriSentChatPrompts _self;
  final $Res Function(SesoriSentChatPrompts) _then;

/// Create a copy of SesoriSentChatPrompts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? promptIdsByProfile = null,}) {
  return _then(SesoriSentChatPrompts(
promptIdsByProfile: null == promptIdsByProfile ? _self.promptIdsByProfile : promptIdsByProfile // ignore: cast_nullable_to_non_nullable
as Map<String, List<String>>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSentChatPrompts implements SesoriSentChatPrompts {
  const _SesoriSentChatPrompts({required  Map<String, List<String>> promptIdsByProfile}): _promptIdsByProfile = promptIdsByProfile;
  factory _SesoriSentChatPrompts.fromJson(Map<String, dynamic> json) => _$SesoriSentChatPromptsFromJson(json);

 final  Map<String, List<String>> _promptIdsByProfile;
@override Map<String, List<String>> get promptIdsByProfile {
  if (_promptIdsByProfile is EqualUnmodifiableMapView) return _promptIdsByProfile;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_promptIdsByProfile);
}


/// Create a copy of SesoriSentChatPrompts
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSentChatPromptsCopyWith<_SesoriSentChatPrompts> get copyWith => __$SesoriSentChatPromptsCopyWithImpl<_SesoriSentChatPrompts>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSentChatPromptsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSentChatPrompts&&const DeepCollectionEquality().equals(other.promptIdsByProfile, _promptIdsByProfile));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_promptIdsByProfile));
}

@override
String toString() {
    return 'SesoriSentChatPrompts(promptIdsByProfile: $promptIdsByProfile)';
}


}

/// @nodoc
abstract mixin class _$SesoriSentChatPromptsCopyWith<$Res> implements $SesoriSentChatPromptsCopyWith<$Res> {
  factory _$SesoriSentChatPromptsCopyWith(_SesoriSentChatPrompts value, $Res Function(_SesoriSentChatPrompts) _then) = __$SesoriSentChatPromptsCopyWithImpl;
@override @useResult
$Res call({
 Map<String, List<String>> promptIdsByProfile
});




}
/// @nodoc
class __$SesoriSentChatPromptsCopyWithImpl<$Res>
    implements _$SesoriSentChatPromptsCopyWith<$Res> {
  __$SesoriSentChatPromptsCopyWithImpl(this._self, this._then);

  final _SesoriSentChatPrompts _self;
  final $Res Function(_SesoriSentChatPrompts) _then;

/// Create a copy of SesoriSentChatPrompts
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? promptIdsByProfile = null,}) {
  return _then(_SesoriSentChatPrompts(
promptIdsByProfile: null == promptIdsByProfile ? _self._promptIdsByProfile : promptIdsByProfile // ignore: cast_nullable_to_non_nullable
as Map<String, List<String>>,
  ));
}


}

// dart format on
