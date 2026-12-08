// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pull_request_readiness_grant.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PullRequestReadinessGrant {

 String get headSha; String get baseBranch;/// Where the grant's failed merge stands, or null while no merge failed.
/// Until the label changes or a retry merges it, the PR waits for
/// someone rather than for auto-merge.
 PullRequestFailedMerge? get failedMerge;
/// Create a copy of PullRequestReadinessGrant
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestReadinessGrantCopyWith<PullRequestReadinessGrant> get copyWith => _$PullRequestReadinessGrantCopyWithImpl<PullRequestReadinessGrant>(this as PullRequestReadinessGrant, _$identity);

  /// Serializes this PullRequestReadinessGrant to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PullRequestReadinessGrant;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestReadinessGrant&&(identical(other.headSha, _this.headSha) || other.headSha == _this.headSha)&&(identical(other.baseBranch, _this.baseBranch) || other.baseBranch == _this.baseBranch)&&(identical(other.failedMerge, _this.failedMerge) || other.failedMerge == _this.failedMerge));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PullRequestReadinessGrant;
  return Object.hash(runtimeType,_this.headSha,_this.baseBranch,_this.failedMerge);
}

@override
String toString() {
  final _this = this as PullRequestReadinessGrant;
  return 'PullRequestReadinessGrant(headSha: ${_this.headSha}, baseBranch: ${_this.baseBranch}, failedMerge: ${_this.failedMerge})';
}


}

/// @nodoc
abstract mixin class $PullRequestReadinessGrantCopyWith<$Res>  {
  factory $PullRequestReadinessGrantCopyWith(PullRequestReadinessGrant value, $Res Function(PullRequestReadinessGrant) _then) = _$PullRequestReadinessGrantCopyWithImpl;
@useResult
$Res call({
 String headSha, String baseBranch, PullRequestFailedMerge? failedMerge
});




}
/// @nodoc
class _$PullRequestReadinessGrantCopyWithImpl<$Res>
    implements $PullRequestReadinessGrantCopyWith<$Res> {
  _$PullRequestReadinessGrantCopyWithImpl(this._self, this._then);

  final PullRequestReadinessGrant _self;
  final $Res Function(PullRequestReadinessGrant) _then;

/// Create a copy of PullRequestReadinessGrant
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? headSha = null,Object? baseBranch = null,Object? failedMerge = freezed,}) {
  return _then(PullRequestReadinessGrant(
headSha: null == headSha ? _self.headSha : headSha // ignore: cast_nullable_to_non_nullable
as String,baseBranch: null == baseBranch ? _self.baseBranch : baseBranch // ignore: cast_nullable_to_non_nullable
as String,failedMerge: freezed == failedMerge ? _self.failedMerge : failedMerge // ignore: cast_nullable_to_non_nullable
as PullRequestFailedMerge?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _PullRequestReadinessGrant implements PullRequestReadinessGrant {
  const _PullRequestReadinessGrant({required this.headSha, required this.baseBranch, required this.failedMerge});
  factory _PullRequestReadinessGrant.fromJson(Map<String, dynamic> json) => _$PullRequestReadinessGrantFromJson(json);

@override final  String headSha;
@override final  String baseBranch;
/// Where the grant's failed merge stands, or null while no merge failed.
/// Until the label changes or a retry merges it, the PR waits for
/// someone rather than for auto-merge.
@override final  PullRequestFailedMerge? failedMerge;

/// Create a copy of PullRequestReadinessGrant
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestReadinessGrantCopyWith<_PullRequestReadinessGrant> get copyWith => __$PullRequestReadinessGrantCopyWithImpl<_PullRequestReadinessGrant>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PullRequestReadinessGrantToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestReadinessGrant&&(identical(other.headSha, headSha) || other.headSha == headSha)&&(identical(other.baseBranch, baseBranch) || other.baseBranch == baseBranch)&&(identical(other.failedMerge, failedMerge) || other.failedMerge == failedMerge));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,headSha,baseBranch,failedMerge);
}

@override
String toString() {
    return 'PullRequestReadinessGrant(headSha: $headSha, baseBranch: $baseBranch, failedMerge: $failedMerge)';
}


}

/// @nodoc
abstract mixin class _$PullRequestReadinessGrantCopyWith<$Res> implements $PullRequestReadinessGrantCopyWith<$Res> {
  factory _$PullRequestReadinessGrantCopyWith(_PullRequestReadinessGrant value, $Res Function(_PullRequestReadinessGrant) _then) = __$PullRequestReadinessGrantCopyWithImpl;
@override @useResult
$Res call({
 String headSha, String baseBranch, PullRequestFailedMerge? failedMerge
});




}
/// @nodoc
class __$PullRequestReadinessGrantCopyWithImpl<$Res>
    implements _$PullRequestReadinessGrantCopyWith<$Res> {
  __$PullRequestReadinessGrantCopyWithImpl(this._self, this._then);

  final _PullRequestReadinessGrant _self;
  final $Res Function(_PullRequestReadinessGrant) _then;

/// Create a copy of PullRequestReadinessGrant
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? headSha = null,Object? baseBranch = null,Object? failedMerge = freezed,}) {
  return _then(_PullRequestReadinessGrant(
headSha: null == headSha ? _self.headSha : headSha // ignore: cast_nullable_to_non_nullable
as String,baseBranch: null == baseBranch ? _self.baseBranch : baseBranch // ignore: cast_nullable_to_non_nullable
as String,failedMerge: freezed == failedMerge ? _self.failedMerge : failedMerge // ignore: cast_nullable_to_non_nullable
as PullRequestFailedMerge?,
  ));
}


}

// dart format on
