// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'file_access_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FileAccessState {

 FileAccessStatus get status; bool get dismissed;/// Whether the user went to System Settings from the first setup's screen,
/// which now waits for access and moves on by itself once it is on.
 bool get waiting;/// Whether access just turned on after a denial, so the first setup says so
/// for a moment before it moves on. Access that was always on never sets it.
 bool get justGranted;
/// Create a copy of FileAccessState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FileAccessStateCopyWith<FileAccessState> get copyWith => _$FileAccessStateCopyWithImpl<FileAccessState>(this as FileAccessState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FileAccessState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FileAccessState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.dismissed, _this.dismissed) || other.dismissed == _this.dismissed)&&(identical(other.waiting, _this.waiting) || other.waiting == _this.waiting)&&(identical(other.justGranted, _this.justGranted) || other.justGranted == _this.justGranted));
}


@override
int get hashCode {
  final _this = this as FileAccessState;
  return Object.hash(runtimeType,_this.status,_this.dismissed,_this.waiting,_this.justGranted);
}

@override
String toString() {
  final _this = this as FileAccessState;
  return 'FileAccessState(status: ${_this.status}, dismissed: ${_this.dismissed}, waiting: ${_this.waiting}, justGranted: ${_this.justGranted})';
}


}

/// @nodoc
abstract mixin class $FileAccessStateCopyWith<$Res>  {
  factory $FileAccessStateCopyWith(FileAccessState value, $Res Function(FileAccessState) _then) = _$FileAccessStateCopyWithImpl;
@useResult
$Res call({
 FileAccessStatus status, bool dismissed, bool waiting, bool justGranted
});




}
/// @nodoc
class _$FileAccessStateCopyWithImpl<$Res>
    implements $FileAccessStateCopyWith<$Res> {
  _$FileAccessStateCopyWithImpl(this._self, this._then);

  final FileAccessState _self;
  final $Res Function(FileAccessState) _then;

/// Create a copy of FileAccessState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? dismissed = null,Object? waiting = null,Object? justGranted = null,}) {
  return _then(FileAccessState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as FileAccessStatus,dismissed: null == dismissed ? _self.dismissed : dismissed // ignore: cast_nullable_to_non_nullable
as bool,waiting: null == waiting ? _self.waiting : waiting // ignore: cast_nullable_to_non_nullable
as bool,justGranted: null == justGranted ? _self.justGranted : justGranted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc


class _FileAccessState extends FileAccessState {
  const _FileAccessState({required this.status, required this.dismissed, required this.waiting, required this.justGranted}): super._();
  

@override final  FileAccessStatus status;
@override final  bool dismissed;
/// Whether the user went to System Settings from the first setup's screen,
/// which now waits for access and moves on by itself once it is on.
@override final  bool waiting;
/// Whether access just turned on after a denial, so the first setup says so
/// for a moment before it moves on. Access that was always on never sets it.
@override final  bool justGranted;

/// Create a copy of FileAccessState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FileAccessStateCopyWith<_FileAccessState> get copyWith => __$FileAccessStateCopyWithImpl<_FileAccessState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FileAccessState&&(identical(other.status, status) || other.status == status)&&(identical(other.dismissed, dismissed) || other.dismissed == dismissed)&&(identical(other.waiting, waiting) || other.waiting == waiting)&&(identical(other.justGranted, justGranted) || other.justGranted == justGranted));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,dismissed,waiting,justGranted);
}

@override
String toString() {
    return 'FileAccessState(status: $status, dismissed: $dismissed, waiting: $waiting, justGranted: $justGranted)';
}


}

/// @nodoc
abstract mixin class _$FileAccessStateCopyWith<$Res> implements $FileAccessStateCopyWith<$Res> {
  factory _$FileAccessStateCopyWith(_FileAccessState value, $Res Function(_FileAccessState) _then) = __$FileAccessStateCopyWithImpl;
@override @useResult
$Res call({
 FileAccessStatus status, bool dismissed, bool waiting, bool justGranted
});




}
/// @nodoc
class __$FileAccessStateCopyWithImpl<$Res>
    implements _$FileAccessStateCopyWith<$Res> {
  __$FileAccessStateCopyWithImpl(this._self, this._then);

  final _FileAccessState _self;
  final $Res Function(_FileAccessState) _then;

/// Create a copy of FileAccessState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? dismissed = null,Object? waiting = null,Object? justGranted = null,}) {
  return _then(_FileAccessState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as FileAccessStatus,dismissed: null == dismissed ? _self.dismissed : dismissed // ignore: cast_nullable_to_non_nullable
as bool,waiting: null == waiting ? _self.waiting : waiting // ignore: cast_nullable_to_non_nullable
as bool,justGranted: null == justGranted ? _self.justGranted : justGranted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
