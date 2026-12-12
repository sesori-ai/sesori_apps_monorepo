// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'gh_branch_pull_request_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GhBranchPullRequestDto {

 GhPullRequestStateDto get state; String get headRefOid;
/// Create a copy of GhBranchPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhBranchPullRequestDtoCopyWith<GhBranchPullRequestDto> get copyWith => _$GhBranchPullRequestDtoCopyWithImpl<GhBranchPullRequestDto>(this as GhBranchPullRequestDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhBranchPullRequestDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhBranchPullRequestDto&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.headRefOid, _this.headRefOid) || other.headRefOid == _this.headRefOid));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhBranchPullRequestDto;
  return Object.hash(runtimeType,_this.state,_this.headRefOid);
}

@override
String toString() {
  final _this = this as GhBranchPullRequestDto;
  return 'GhBranchPullRequestDto(state: ${_this.state}, headRefOid: ${_this.headRefOid})';
}


}

/// @nodoc
abstract mixin class $GhBranchPullRequestDtoCopyWith<$Res>  {
  factory $GhBranchPullRequestDtoCopyWith(GhBranchPullRequestDto value, $Res Function(GhBranchPullRequestDto) _then) = _$GhBranchPullRequestDtoCopyWithImpl;
@useResult
$Res call({
 GhPullRequestStateDto state, String headRefOid
});




}
/// @nodoc
class _$GhBranchPullRequestDtoCopyWithImpl<$Res>
    implements $GhBranchPullRequestDtoCopyWith<$Res> {
  _$GhBranchPullRequestDtoCopyWithImpl(this._self, this._then);

  final GhBranchPullRequestDto _self;
  final $Res Function(GhBranchPullRequestDto) _then;

/// Create a copy of GhBranchPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? state = null,Object? headRefOid = null,}) {
  return _then(GhBranchPullRequestDto(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as GhPullRequestStateDto,headRefOid: null == headRefOid ? _self.headRefOid : headRefOid // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhBranchPullRequestDto implements GhBranchPullRequestDto {
  const _GhBranchPullRequestDto({required this.state, required this.headRefOid});
  factory _GhBranchPullRequestDto.fromJson(Map<String, dynamic> json) => _$GhBranchPullRequestDtoFromJson(json);

@override final  GhPullRequestStateDto state;
@override final  String headRefOid;

/// Create a copy of GhBranchPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhBranchPullRequestDtoCopyWith<_GhBranchPullRequestDto> get copyWith => __$GhBranchPullRequestDtoCopyWithImpl<_GhBranchPullRequestDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhBranchPullRequestDto&&(identical(other.state, state) || other.state == state)&&(identical(other.headRefOid, headRefOid) || other.headRefOid == headRefOid));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,state,headRefOid);
}

@override
String toString() {
    return 'GhBranchPullRequestDto(state: $state, headRefOid: $headRefOid)';
}


}

/// @nodoc
abstract mixin class _$GhBranchPullRequestDtoCopyWith<$Res> implements $GhBranchPullRequestDtoCopyWith<$Res> {
  factory _$GhBranchPullRequestDtoCopyWith(_GhBranchPullRequestDto value, $Res Function(_GhBranchPullRequestDto) _then) = __$GhBranchPullRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 GhPullRequestStateDto state, String headRefOid
});




}
/// @nodoc
class __$GhBranchPullRequestDtoCopyWithImpl<$Res>
    implements _$GhBranchPullRequestDtoCopyWith<$Res> {
  __$GhBranchPullRequestDtoCopyWithImpl(this._self, this._then);

  final _GhBranchPullRequestDto _self;
  final $Res Function(_GhBranchPullRequestDto) _then;

/// Create a copy of GhBranchPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? state = null,Object? headRefOid = null,}) {
  return _then(_GhBranchPullRequestDto(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as GhPullRequestStateDto,headRefOid: null == headRefOid ? _self.headRefOid : headRefOid // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
