// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'voice_round.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$VoiceRound {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VoiceRound);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'VoiceRound()';
}


}

/// @nodoc
class $VoiceRoundCopyWith<$Res>  {
$VoiceRoundCopyWith(VoiceRound _, $Res Function(VoiceRound) __);
}



/// @nodoc


class VoicePageRound implements VoiceRound {
  const VoicePageRound({required this.page, required this.whatChanged, required this.partsSent});
  

 final  PendingPage page;
 final  String? whatChanged;
 final  int partsSent;

/// Create a copy of VoiceRound
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VoicePageRoundCopyWith<VoicePageRound> get copyWith => _$VoicePageRoundCopyWithImpl<VoicePageRound>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VoicePageRound&&(identical(other.page, page) || other.page == page)&&(identical(other.whatChanged, whatChanged) || other.whatChanged == whatChanged)&&(identical(other.partsSent, partsSent) || other.partsSent == partsSent));
}


@override
int get hashCode {
    return Object.hash(runtimeType,page,whatChanged,partsSent);
}

@override
String toString() {
    return 'VoiceRound.page(page: $page, whatChanged: $whatChanged, partsSent: $partsSent)';
}


}

/// @nodoc
abstract mixin class $VoicePageRoundCopyWith<$Res> implements $VoiceRoundCopyWith<$Res> {
  factory $VoicePageRoundCopyWith(VoicePageRound value, $Res Function(VoicePageRound) _then) = _$VoicePageRoundCopyWithImpl;
@useResult
$Res call({
 PendingPage page, String? whatChanged, int partsSent
});




}
/// @nodoc
class _$VoicePageRoundCopyWithImpl<$Res>
    implements $VoicePageRoundCopyWith<$Res> {
  _$VoicePageRoundCopyWithImpl(this._self, this._then);

  final VoicePageRound _self;
  final $Res Function(VoicePageRound) _then;

/// Create a copy of VoiceRound
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = null,Object? whatChanged = freezed,Object? partsSent = null,}) {
  return _then(VoicePageRound(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as PendingPage,whatChanged: freezed == whatChanged ? _self.whatChanged : whatChanged // ignore: cast_nullable_to_non_nullable
as String?,partsSent: null == partsSent ? _self.partsSent : partsSent // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class VoiceTodoRound implements VoiceRound {
  const VoiceTodoRound({required this.updatedAt});
  

 final  int? updatedAt;

/// Create a copy of VoiceRound
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VoiceTodoRoundCopyWith<VoiceTodoRound> get copyWith => _$VoiceTodoRoundCopyWithImpl<VoiceTodoRound>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VoiceTodoRound&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,updatedAt);
}

@override
String toString() {
    return 'VoiceRound.todo(updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $VoiceTodoRoundCopyWith<$Res> implements $VoiceRoundCopyWith<$Res> {
  factory $VoiceTodoRoundCopyWith(VoiceTodoRound value, $Res Function(VoiceTodoRound) _then) = _$VoiceTodoRoundCopyWithImpl;
@useResult
$Res call({
 int? updatedAt
});




}
/// @nodoc
class _$VoiceTodoRoundCopyWithImpl<$Res>
    implements $VoiceTodoRoundCopyWith<$Res> {
  _$VoiceTodoRoundCopyWithImpl(this._self, this._then);

  final VoiceTodoRound _self;
  final $Res Function(VoiceTodoRound) _then;

/// Create a copy of VoiceRound
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? updatedAt = freezed,}) {
  return _then(VoiceTodoRound(
updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
