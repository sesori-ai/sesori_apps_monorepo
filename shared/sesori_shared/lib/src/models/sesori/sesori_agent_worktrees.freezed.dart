// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_agent_worktrees.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriAgentWorktreeList {

 List<SesoriAgentWorktree> get worktrees;
/// Create a copy of SesoriAgentWorktreeList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentWorktreeListCopyWith<SesoriAgentWorktreeList> get copyWith => _$SesoriAgentWorktreeListCopyWithImpl<SesoriAgentWorktreeList>(this as SesoriAgentWorktreeList, _$identity);

  /// Serializes this SesoriAgentWorktreeList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentWorktreeList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentWorktreeList&&const DeepCollectionEquality().equals(other.worktrees, _this.worktrees));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentWorktreeList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.worktrees));
}

@override
String toString() {
  final _this = this as SesoriAgentWorktreeList;
  return 'SesoriAgentWorktreeList(worktrees: ${_this.worktrees})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentWorktreeListCopyWith<$Res>  {
  factory $SesoriAgentWorktreeListCopyWith(SesoriAgentWorktreeList value, $Res Function(SesoriAgentWorktreeList) _then) = _$SesoriAgentWorktreeListCopyWithImpl;
@useResult
$Res call({
 List<SesoriAgentWorktree> worktrees
});




}
/// @nodoc
class _$SesoriAgentWorktreeListCopyWithImpl<$Res>
    implements $SesoriAgentWorktreeListCopyWith<$Res> {
  _$SesoriAgentWorktreeListCopyWithImpl(this._self, this._then);

  final SesoriAgentWorktreeList _self;
  final $Res Function(SesoriAgentWorktreeList) _then;

/// Create a copy of SesoriAgentWorktreeList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? worktrees = null,}) {
  return _then(SesoriAgentWorktreeList(
worktrees: null == worktrees ? _self.worktrees : worktrees // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentWorktree>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriAgentWorktreeList implements SesoriAgentWorktreeList {
  const _SesoriAgentWorktreeList({required  List<SesoriAgentWorktree> worktrees}): _worktrees = worktrees;
  factory _SesoriAgentWorktreeList.fromJson(Map<String, dynamic> json) => _$SesoriAgentWorktreeListFromJson(json);

 final  List<SesoriAgentWorktree> _worktrees;
@override List<SesoriAgentWorktree> get worktrees {
  if (_worktrees is EqualUnmodifiableListView) return _worktrees;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_worktrees);
}


/// Create a copy of SesoriAgentWorktreeList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentWorktreeListCopyWith<_SesoriAgentWorktreeList> get copyWith => __$SesoriAgentWorktreeListCopyWithImpl<_SesoriAgentWorktreeList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentWorktreeListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentWorktreeList&&const DeepCollectionEquality().equals(other.worktrees, _worktrees));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_worktrees));
}

@override
String toString() {
    return 'SesoriAgentWorktreeList(worktrees: $worktrees)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentWorktreeListCopyWith<$Res> implements $SesoriAgentWorktreeListCopyWith<$Res> {
  factory _$SesoriAgentWorktreeListCopyWith(_SesoriAgentWorktreeList value, $Res Function(_SesoriAgentWorktreeList) _then) = __$SesoriAgentWorktreeListCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriAgentWorktree> worktrees
});




}
/// @nodoc
class __$SesoriAgentWorktreeListCopyWithImpl<$Res>
    implements _$SesoriAgentWorktreeListCopyWith<$Res> {
  __$SesoriAgentWorktreeListCopyWithImpl(this._self, this._then);

  final _SesoriAgentWorktreeList _self;
  final $Res Function(_SesoriAgentWorktreeList) _then;

/// Create a copy of SesoriAgentWorktreeList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? worktrees = null,}) {
  return _then(_SesoriAgentWorktreeList(
worktrees: null == worktrees ? _self._worktrees : worktrees // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentWorktree>,
  ));
}


}


/// @nodoc
mixin _$SesoriAgentWorktree {

 String get id; String get path; String get branch;@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) SesoriAgentWorktreeVerdict get verdict;
/// Create a copy of SesoriAgentWorktree
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentWorktreeCopyWith<SesoriAgentWorktree> get copyWith => _$SesoriAgentWorktreeCopyWithImpl<SesoriAgentWorktree>(this as SesoriAgentWorktree, _$identity);

  /// Serializes this SesoriAgentWorktree to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentWorktree;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentWorktree&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.branch, _this.branch) || other.branch == _this.branch)&&(identical(other.verdict, _this.verdict) || other.verdict == _this.verdict));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentWorktree;
  return Object.hash(runtimeType,_this.id,_this.path,_this.branch,_this.verdict);
}

@override
String toString() {
  final _this = this as SesoriAgentWorktree;
  return 'SesoriAgentWorktree(id: ${_this.id}, path: ${_this.path}, branch: ${_this.branch}, verdict: ${_this.verdict})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentWorktreeCopyWith<$Res>  {
  factory $SesoriAgentWorktreeCopyWith(SesoriAgentWorktree value, $Res Function(SesoriAgentWorktree) _then) = _$SesoriAgentWorktreeCopyWithImpl;
@useResult
$Res call({
 String id, String path, String branch,@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) SesoriAgentWorktreeVerdict verdict
});




}
/// @nodoc
class _$SesoriAgentWorktreeCopyWithImpl<$Res>
    implements $SesoriAgentWorktreeCopyWith<$Res> {
  _$SesoriAgentWorktreeCopyWithImpl(this._self, this._then);

  final SesoriAgentWorktree _self;
  final $Res Function(SesoriAgentWorktree) _then;

/// Create a copy of SesoriAgentWorktree
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? path = null,Object? branch = null,Object? verdict = null,}) {
  return _then(SesoriAgentWorktree(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,branch: null == branch ? _self.branch : branch // ignore: cast_nullable_to_non_nullable
as String,verdict: null == verdict ? _self.verdict : verdict // ignore: cast_nullable_to_non_nullable
as SesoriAgentWorktreeVerdict,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriAgentWorktree implements SesoriAgentWorktree {
  const _SesoriAgentWorktree({required this.id, required this.path, required this.branch, @JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) required this.verdict});
  factory _SesoriAgentWorktree.fromJson(Map<String, dynamic> json) => _$SesoriAgentWorktreeFromJson(json);

@override final  String id;
@override final  String path;
@override final  String branch;
@override@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) final  SesoriAgentWorktreeVerdict verdict;

/// Create a copy of SesoriAgentWorktree
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentWorktreeCopyWith<_SesoriAgentWorktree> get copyWith => __$SesoriAgentWorktreeCopyWithImpl<_SesoriAgentWorktree>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentWorktreeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentWorktree&&(identical(other.id, id) || other.id == id)&&(identical(other.path, path) || other.path == path)&&(identical(other.branch, branch) || other.branch == branch)&&(identical(other.verdict, verdict) || other.verdict == verdict));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,path,branch,verdict);
}

@override
String toString() {
    return 'SesoriAgentWorktree(id: $id, path: $path, branch: $branch, verdict: $verdict)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentWorktreeCopyWith<$Res> implements $SesoriAgentWorktreeCopyWith<$Res> {
  factory _$SesoriAgentWorktreeCopyWith(_SesoriAgentWorktree value, $Res Function(_SesoriAgentWorktree) _then) = __$SesoriAgentWorktreeCopyWithImpl;
@override @useResult
$Res call({
 String id, String path, String branch,@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) SesoriAgentWorktreeVerdict verdict
});




}
/// @nodoc
class __$SesoriAgentWorktreeCopyWithImpl<$Res>
    implements _$SesoriAgentWorktreeCopyWith<$Res> {
  __$SesoriAgentWorktreeCopyWithImpl(this._self, this._then);

  final _SesoriAgentWorktree _self;
  final $Res Function(_SesoriAgentWorktree) _then;

/// Create a copy of SesoriAgentWorktree
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? path = null,Object? branch = null,Object? verdict = null,}) {
  return _then(_SesoriAgentWorktree(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,branch: null == branch ? _self.branch : branch // ignore: cast_nullable_to_non_nullable
as String,verdict: null == verdict ? _self.verdict : verdict // ignore: cast_nullable_to_non_nullable
as SesoriAgentWorktreeVerdict,
  ));
}


}


/// @nodoc
mixin _$RemoveAgentWorktreeRequest {

 String get worktreeId;
/// Create a copy of RemoveAgentWorktreeRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RemoveAgentWorktreeRequestCopyWith<RemoveAgentWorktreeRequest> get copyWith => _$RemoveAgentWorktreeRequestCopyWithImpl<RemoveAgentWorktreeRequest>(this as RemoveAgentWorktreeRequest, _$identity);

  /// Serializes this RemoveAgentWorktreeRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RemoveAgentWorktreeRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RemoveAgentWorktreeRequest&&(identical(other.worktreeId, _this.worktreeId) || other.worktreeId == _this.worktreeId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RemoveAgentWorktreeRequest;
  return Object.hash(runtimeType,_this.worktreeId);
}

@override
String toString() {
  final _this = this as RemoveAgentWorktreeRequest;
  return 'RemoveAgentWorktreeRequest(worktreeId: ${_this.worktreeId})';
}


}

/// @nodoc
abstract mixin class $RemoveAgentWorktreeRequestCopyWith<$Res>  {
  factory $RemoveAgentWorktreeRequestCopyWith(RemoveAgentWorktreeRequest value, $Res Function(RemoveAgentWorktreeRequest) _then) = _$RemoveAgentWorktreeRequestCopyWithImpl;
@useResult
$Res call({
 String worktreeId
});




}
/// @nodoc
class _$RemoveAgentWorktreeRequestCopyWithImpl<$Res>
    implements $RemoveAgentWorktreeRequestCopyWith<$Res> {
  _$RemoveAgentWorktreeRequestCopyWithImpl(this._self, this._then);

  final RemoveAgentWorktreeRequest _self;
  final $Res Function(RemoveAgentWorktreeRequest) _then;

/// Create a copy of RemoveAgentWorktreeRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? worktreeId = null,}) {
  return _then(RemoveAgentWorktreeRequest(
worktreeId: null == worktreeId ? _self.worktreeId : worktreeId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RemoveAgentWorktreeRequest implements RemoveAgentWorktreeRequest {
  const _RemoveAgentWorktreeRequest({required this.worktreeId});
  factory _RemoveAgentWorktreeRequest.fromJson(Map<String, dynamic> json) => _$RemoveAgentWorktreeRequestFromJson(json);

@override final  String worktreeId;

/// Create a copy of RemoveAgentWorktreeRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RemoveAgentWorktreeRequestCopyWith<_RemoveAgentWorktreeRequest> get copyWith => __$RemoveAgentWorktreeRequestCopyWithImpl<_RemoveAgentWorktreeRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RemoveAgentWorktreeRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RemoveAgentWorktreeRequest&&(identical(other.worktreeId, worktreeId) || other.worktreeId == worktreeId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,worktreeId);
}

@override
String toString() {
    return 'RemoveAgentWorktreeRequest(worktreeId: $worktreeId)';
}


}

/// @nodoc
abstract mixin class _$RemoveAgentWorktreeRequestCopyWith<$Res> implements $RemoveAgentWorktreeRequestCopyWith<$Res> {
  factory _$RemoveAgentWorktreeRequestCopyWith(_RemoveAgentWorktreeRequest value, $Res Function(_RemoveAgentWorktreeRequest) _then) = __$RemoveAgentWorktreeRequestCopyWithImpl;
@override @useResult
$Res call({
 String worktreeId
});




}
/// @nodoc
class __$RemoveAgentWorktreeRequestCopyWithImpl<$Res>
    implements _$RemoveAgentWorktreeRequestCopyWith<$Res> {
  __$RemoveAgentWorktreeRequestCopyWithImpl(this._self, this._then);

  final _RemoveAgentWorktreeRequest _self;
  final $Res Function(_RemoveAgentWorktreeRequest) _then;

/// Create a copy of RemoveAgentWorktreeRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? worktreeId = null,}) {
  return _then(_RemoveAgentWorktreeRequest(
worktreeId: null == worktreeId ? _self.worktreeId : worktreeId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SesoriAgentWorktreeRemoval {

@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) SesoriAgentWorktreeVerdict get verdict; List<SesoriAgentWorktree> get worktrees;
/// Create a copy of SesoriAgentWorktreeRemoval
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentWorktreeRemovalCopyWith<SesoriAgentWorktreeRemoval> get copyWith => _$SesoriAgentWorktreeRemovalCopyWithImpl<SesoriAgentWorktreeRemoval>(this as SesoriAgentWorktreeRemoval, _$identity);

  /// Serializes this SesoriAgentWorktreeRemoval to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentWorktreeRemoval;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentWorktreeRemoval&&(identical(other.verdict, _this.verdict) || other.verdict == _this.verdict)&&const DeepCollectionEquality().equals(other.worktrees, _this.worktrees));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentWorktreeRemoval;
  return Object.hash(runtimeType,_this.verdict,const DeepCollectionEquality().hash(_this.worktrees));
}

@override
String toString() {
  final _this = this as SesoriAgentWorktreeRemoval;
  return 'SesoriAgentWorktreeRemoval(verdict: ${_this.verdict}, worktrees: ${_this.worktrees})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentWorktreeRemovalCopyWith<$Res>  {
  factory $SesoriAgentWorktreeRemovalCopyWith(SesoriAgentWorktreeRemoval value, $Res Function(SesoriAgentWorktreeRemoval) _then) = _$SesoriAgentWorktreeRemovalCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) SesoriAgentWorktreeVerdict verdict, List<SesoriAgentWorktree> worktrees
});




}
/// @nodoc
class _$SesoriAgentWorktreeRemovalCopyWithImpl<$Res>
    implements $SesoriAgentWorktreeRemovalCopyWith<$Res> {
  _$SesoriAgentWorktreeRemovalCopyWithImpl(this._self, this._then);

  final SesoriAgentWorktreeRemoval _self;
  final $Res Function(SesoriAgentWorktreeRemoval) _then;

/// Create a copy of SesoriAgentWorktreeRemoval
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? verdict = null,Object? worktrees = null,}) {
  return _then(SesoriAgentWorktreeRemoval(
verdict: null == verdict ? _self.verdict : verdict // ignore: cast_nullable_to_non_nullable
as SesoriAgentWorktreeVerdict,worktrees: null == worktrees ? _self.worktrees : worktrees // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentWorktree>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriAgentWorktreeRemoval implements SesoriAgentWorktreeRemoval {
  const _SesoriAgentWorktreeRemoval({@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) required this.verdict, required  List<SesoriAgentWorktree> worktrees}): _worktrees = worktrees;
  factory _SesoriAgentWorktreeRemoval.fromJson(Map<String, dynamic> json) => _$SesoriAgentWorktreeRemovalFromJson(json);

@override@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) final  SesoriAgentWorktreeVerdict verdict;
 final  List<SesoriAgentWorktree> _worktrees;
@override List<SesoriAgentWorktree> get worktrees {
  if (_worktrees is EqualUnmodifiableListView) return _worktrees;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_worktrees);
}


/// Create a copy of SesoriAgentWorktreeRemoval
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentWorktreeRemovalCopyWith<_SesoriAgentWorktreeRemoval> get copyWith => __$SesoriAgentWorktreeRemovalCopyWithImpl<_SesoriAgentWorktreeRemoval>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentWorktreeRemovalToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentWorktreeRemoval&&(identical(other.verdict, verdict) || other.verdict == verdict)&&const DeepCollectionEquality().equals(other.worktrees, _worktrees));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,verdict,const DeepCollectionEquality().hash(_worktrees));
}

@override
String toString() {
    return 'SesoriAgentWorktreeRemoval(verdict: $verdict, worktrees: $worktrees)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentWorktreeRemovalCopyWith<$Res> implements $SesoriAgentWorktreeRemovalCopyWith<$Res> {
  factory _$SesoriAgentWorktreeRemovalCopyWith(_SesoriAgentWorktreeRemoval value, $Res Function(_SesoriAgentWorktreeRemoval) _then) = __$SesoriAgentWorktreeRemovalCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriAgentWorktreeVerdict.unknown) SesoriAgentWorktreeVerdict verdict, List<SesoriAgentWorktree> worktrees
});




}
/// @nodoc
class __$SesoriAgentWorktreeRemovalCopyWithImpl<$Res>
    implements _$SesoriAgentWorktreeRemovalCopyWith<$Res> {
  __$SesoriAgentWorktreeRemovalCopyWithImpl(this._self, this._then);

  final _SesoriAgentWorktreeRemoval _self;
  final $Res Function(_SesoriAgentWorktreeRemoval) _then;

/// Create a copy of SesoriAgentWorktreeRemoval
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? verdict = null,Object? worktrees = null,}) {
  return _then(_SesoriAgentWorktreeRemoval(
verdict: null == verdict ? _self.verdict : verdict // ignore: cast_nullable_to_non_nullable
as SesoriAgentWorktreeVerdict,worktrees: null == worktrees ? _self._worktrees : worktrees // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentWorktree>,
  ));
}


}

// dart format on
