// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'prompt_pages_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PromptPagesState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PromptPagesState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PromptPagesState()';
}


}

/// @nodoc
class $PromptPagesStateCopyWith<$Res>  {
$PromptPagesStateCopyWith(PromptPagesState _, $Res Function(PromptPagesState) __);
}



/// @nodoc


class PromptPagesLoading implements PromptPagesState {
  const PromptPagesLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PromptPagesLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PromptPagesState.loading()';
}


}




/// @nodoc


class PromptPagesFailed implements PromptPagesState {
  const PromptPagesFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PromptPagesFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PromptPagesState.failed()';
}


}




/// @nodoc


class PromptPagesUnsupported implements PromptPagesState {
  const PromptPagesUnsupported();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PromptPagesUnsupported);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PromptPagesState.unsupported()';
}


}




/// @nodoc


class PromptPagesLoaded implements PromptPagesState {
  const PromptPagesLoaded({required this.jump, required this.targetMessageId, required this.list, required this.total, required this.older, required this.newer, required this.pendingJump});
  

/// Which jump these pages came from. Pages joining them keep it, so a new
/// number means another place in the history.
 final  int jump;
/// The first prompt of the date jumped to; null at the newest prompts.
 final  String? targetMessageId;
/// A gapless stretch of the session's prompts.
 final  TranscriptPromptList list;
/// How many prompts the whole session has.
 final  int total;
 final  PromptPageEdge older;
 final  PromptPageEdge newer;
/// How the latest jump away from here is going.
 final  PromptJump pendingJump;

/// Create a copy of PromptPagesState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PromptPagesLoadedCopyWith<PromptPagesLoaded> get copyWith => _$PromptPagesLoadedCopyWithImpl<PromptPagesLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PromptPagesLoaded&&(identical(other.jump, jump) || other.jump == jump)&&(identical(other.targetMessageId, targetMessageId) || other.targetMessageId == targetMessageId)&&(identical(other.list, list) || other.list == list)&&(identical(other.total, total) || other.total == total)&&(identical(other.older, older) || other.older == older)&&(identical(other.newer, newer) || other.newer == newer)&&(identical(other.pendingJump, pendingJump) || other.pendingJump == pendingJump));
}


@override
int get hashCode {
    return Object.hash(runtimeType,jump,targetMessageId,list,total,older,newer,pendingJump);
}

@override
String toString() {
    return 'PromptPagesState.loaded(jump: $jump, targetMessageId: $targetMessageId, list: $list, total: $total, older: $older, newer: $newer, pendingJump: $pendingJump)';
}


}

/// @nodoc
abstract mixin class $PromptPagesLoadedCopyWith<$Res> implements $PromptPagesStateCopyWith<$Res> {
  factory $PromptPagesLoadedCopyWith(PromptPagesLoaded value, $Res Function(PromptPagesLoaded) _then) = _$PromptPagesLoadedCopyWithImpl;
@useResult
$Res call({
 int jump, String? targetMessageId, TranscriptPromptList list, int total, PromptPageEdge older, PromptPageEdge newer, PromptJump pendingJump
});




}
/// @nodoc
class _$PromptPagesLoadedCopyWithImpl<$Res>
    implements $PromptPagesLoadedCopyWith<$Res> {
  _$PromptPagesLoadedCopyWithImpl(this._self, this._then);

  final PromptPagesLoaded _self;
  final $Res Function(PromptPagesLoaded) _then;

/// Create a copy of PromptPagesState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? jump = null,Object? targetMessageId = freezed,Object? list = null,Object? total = null,Object? older = null,Object? newer = null,Object? pendingJump = null,}) {
  return _then(PromptPagesLoaded(
jump: null == jump ? _self.jump : jump // ignore: cast_nullable_to_non_nullable
as int,targetMessageId: freezed == targetMessageId ? _self.targetMessageId : targetMessageId // ignore: cast_nullable_to_non_nullable
as String?,list: null == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as TranscriptPromptList,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,older: null == older ? _self.older : older // ignore: cast_nullable_to_non_nullable
as PromptPageEdge,newer: null == newer ? _self.newer : newer // ignore: cast_nullable_to_non_nullable
as PromptPageEdge,pendingJump: null == pendingJump ? _self.pendingJump : pendingJump // ignore: cast_nullable_to_non_nullable
as PromptJump,
  ));
}


}

// dart format on
