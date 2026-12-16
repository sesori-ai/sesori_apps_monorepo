// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inbox_counts.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InboxCounts {

 String get profileId; int get questions; int get todos; int? get unread;
/// Create a copy of InboxCounts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxCountsCopyWith<InboxCounts> get copyWith => _$InboxCountsCopyWithImpl<InboxCounts>(this as InboxCounts, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InboxCounts;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxCounts&&(identical(other.profileId, _this.profileId) || other.profileId == _this.profileId)&&(identical(other.questions, _this.questions) || other.questions == _this.questions)&&(identical(other.todos, _this.todos) || other.todos == _this.todos)&&(identical(other.unread, _this.unread) || other.unread == _this.unread));
}


@override
int get hashCode {
  final _this = this as InboxCounts;
  return Object.hash(runtimeType,_this.profileId,_this.questions,_this.todos,_this.unread);
}

@override
String toString() {
  final _this = this as InboxCounts;
  return 'InboxCounts(profileId: ${_this.profileId}, questions: ${_this.questions}, todos: ${_this.todos}, unread: ${_this.unread})';
}


}

/// @nodoc
abstract mixin class $InboxCountsCopyWith<$Res>  {
  factory $InboxCountsCopyWith(InboxCounts value, $Res Function(InboxCounts) _then) = _$InboxCountsCopyWithImpl;
@useResult
$Res call({
 String profileId, int questions, int todos, int? unread
});




}
/// @nodoc
class _$InboxCountsCopyWithImpl<$Res>
    implements $InboxCountsCopyWith<$Res> {
  _$InboxCountsCopyWithImpl(this._self, this._then);

  final InboxCounts _self;
  final $Res Function(InboxCounts) _then;

/// Create a copy of InboxCounts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profileId = null,Object? questions = null,Object? todos = null,Object? unread = freezed,}) {
  return _then(InboxCounts(
profileId: null == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String,questions: null == questions ? _self.questions : questions // ignore: cast_nullable_to_non_nullable
as int,todos: null == todos ? _self.todos : todos // ignore: cast_nullable_to_non_nullable
as int,unread: freezed == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc


class _InboxCounts implements InboxCounts {
  const _InboxCounts({required this.profileId, required this.questions, required this.todos, required this.unread});
  

@override final  String profileId;
@override final  int questions;
@override final  int todos;
@override final  int? unread;

/// Create a copy of InboxCounts
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InboxCountsCopyWith<_InboxCounts> get copyWith => __$InboxCountsCopyWithImpl<_InboxCounts>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _InboxCounts&&(identical(other.profileId, profileId) || other.profileId == profileId)&&(identical(other.questions, questions) || other.questions == questions)&&(identical(other.todos, todos) || other.todos == todos)&&(identical(other.unread, unread) || other.unread == unread));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profileId,questions,todos,unread);
}

@override
String toString() {
    return 'InboxCounts(profileId: $profileId, questions: $questions, todos: $todos, unread: $unread)';
}


}

/// @nodoc
abstract mixin class _$InboxCountsCopyWith<$Res> implements $InboxCountsCopyWith<$Res> {
  factory _$InboxCountsCopyWith(_InboxCounts value, $Res Function(_InboxCounts) _then) = __$InboxCountsCopyWithImpl;
@override @useResult
$Res call({
 String profileId, int questions, int todos, int? unread
});




}
/// @nodoc
class __$InboxCountsCopyWithImpl<$Res>
    implements _$InboxCountsCopyWith<$Res> {
  __$InboxCountsCopyWithImpl(this._self, this._then);

  final _InboxCounts _self;
  final $Res Function(_InboxCounts) _then;

/// Create a copy of InboxCounts
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profileId = null,Object? questions = null,Object? todos = null,Object? unread = freezed,}) {
  return _then(_InboxCounts(
profileId: null == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String,questions: null == questions ? _self.questions : questions // ignore: cast_nullable_to_non_nullable
as int,todos: null == todos ? _self.todos : todos // ignore: cast_nullable_to_non_nullable
as int,unread: freezed == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
