// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'gh_codex_review_state_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GhCodexReviewStateDto {

@JsonKey(name: "code_review") GhCodexCodeReviewDto? get codeReview;
/// Create a copy of GhCodexReviewStateDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhCodexReviewStateDtoCopyWith<GhCodexReviewStateDto> get copyWith => _$GhCodexReviewStateDtoCopyWithImpl<GhCodexReviewStateDto>(this as GhCodexReviewStateDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhCodexReviewStateDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhCodexReviewStateDto&&(identical(other.codeReview, _this.codeReview) || other.codeReview == _this.codeReview));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhCodexReviewStateDto;
  return Object.hash(runtimeType,_this.codeReview);
}

@override
String toString() {
  final _this = this as GhCodexReviewStateDto;
  return 'GhCodexReviewStateDto(codeReview: ${_this.codeReview})';
}


}

/// @nodoc
abstract mixin class $GhCodexReviewStateDtoCopyWith<$Res>  {
  factory $GhCodexReviewStateDtoCopyWith(GhCodexReviewStateDto value, $Res Function(GhCodexReviewStateDto) _then) = _$GhCodexReviewStateDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "code_review") GhCodexCodeReviewDto? codeReview
});


$GhCodexCodeReviewDtoCopyWith<$Res>? get codeReview;

}
/// @nodoc
class _$GhCodexReviewStateDtoCopyWithImpl<$Res>
    implements $GhCodexReviewStateDtoCopyWith<$Res> {
  _$GhCodexReviewStateDtoCopyWithImpl(this._self, this._then);

  final GhCodexReviewStateDto _self;
  final $Res Function(GhCodexReviewStateDto) _then;

/// Create a copy of GhCodexReviewStateDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? codeReview = freezed,}) {
  return _then(GhCodexReviewStateDto(
codeReview: freezed == codeReview ? _self.codeReview : codeReview // ignore: cast_nullable_to_non_nullable
as GhCodexCodeReviewDto?,
  ));
}
/// Create a copy of GhCodexReviewStateDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GhCodexCodeReviewDtoCopyWith<$Res>? get codeReview {
    if (_self.codeReview == null) {
    return null;
  }

  return $GhCodexCodeReviewDtoCopyWith<$Res>(_self.codeReview!, (value) {
    return _then(_self.copyWith(codeReview: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhCodexReviewStateDto implements GhCodexReviewStateDto {
  const _GhCodexReviewStateDto({@JsonKey(name: "code_review") required this.codeReview});
  factory _GhCodexReviewStateDto.fromJson(Map<String, dynamic> json) => _$GhCodexReviewStateDtoFromJson(json);

@override@JsonKey(name: "code_review") final  GhCodexCodeReviewDto? codeReview;

/// Create a copy of GhCodexReviewStateDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhCodexReviewStateDtoCopyWith<_GhCodexReviewStateDto> get copyWith => __$GhCodexReviewStateDtoCopyWithImpl<_GhCodexReviewStateDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhCodexReviewStateDto&&(identical(other.codeReview, codeReview) || other.codeReview == codeReview));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,codeReview);
}

@override
String toString() {
    return 'GhCodexReviewStateDto(codeReview: $codeReview)';
}


}

/// @nodoc
abstract mixin class _$GhCodexReviewStateDtoCopyWith<$Res> implements $GhCodexReviewStateDtoCopyWith<$Res> {
  factory _$GhCodexReviewStateDtoCopyWith(_GhCodexReviewStateDto value, $Res Function(_GhCodexReviewStateDto) _then) = __$GhCodexReviewStateDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "code_review") GhCodexCodeReviewDto? codeReview
});


@override $GhCodexCodeReviewDtoCopyWith<$Res>? get codeReview;

}
/// @nodoc
class __$GhCodexReviewStateDtoCopyWithImpl<$Res>
    implements _$GhCodexReviewStateDtoCopyWith<$Res> {
  __$GhCodexReviewStateDtoCopyWithImpl(this._self, this._then);

  final _GhCodexReviewStateDto _self;
  final $Res Function(_GhCodexReviewStateDto) _then;

/// Create a copy of GhCodexReviewStateDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? codeReview = freezed,}) {
  return _then(_GhCodexReviewStateDto(
codeReview: freezed == codeReview ? _self.codeReview : codeReview // ignore: cast_nullable_to_non_nullable
as GhCodexCodeReviewDto?,
  ));
}

/// Create a copy of GhCodexReviewStateDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GhCodexCodeReviewDtoCopyWith<$Res>? get codeReview {
    if (_self.codeReview == null) {
    return null;
  }

  return $GhCodexCodeReviewDtoCopyWith<$Res>(_self.codeReview!, (value) {
    return _then(_self.copyWith(codeReview: value));
  });
}
}


/// @nodoc
mixin _$GhCodexCodeReviewDto {

/// The commit the review ran, or runs, on.
@JsonKey(name: "commit_sha") String? get commitSha;@JsonKey(unknownEnumValue: GhCodexReviewStatusDto.unknown) GhCodexReviewStatusDto? get status;
/// Create a copy of GhCodexCodeReviewDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhCodexCodeReviewDtoCopyWith<GhCodexCodeReviewDto> get copyWith => _$GhCodexCodeReviewDtoCopyWithImpl<GhCodexCodeReviewDto>(this as GhCodexCodeReviewDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhCodexCodeReviewDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhCodexCodeReviewDto&&(identical(other.commitSha, _this.commitSha) || other.commitSha == _this.commitSha)&&(identical(other.status, _this.status) || other.status == _this.status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhCodexCodeReviewDto;
  return Object.hash(runtimeType,_this.commitSha,_this.status);
}

@override
String toString() {
  final _this = this as GhCodexCodeReviewDto;
  return 'GhCodexCodeReviewDto(commitSha: ${_this.commitSha}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $GhCodexCodeReviewDtoCopyWith<$Res>  {
  factory $GhCodexCodeReviewDtoCopyWith(GhCodexCodeReviewDto value, $Res Function(GhCodexCodeReviewDto) _then) = _$GhCodexCodeReviewDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "commit_sha") String? commitSha,@JsonKey(unknownEnumValue: GhCodexReviewStatusDto.unknown) GhCodexReviewStatusDto? status
});




}
/// @nodoc
class _$GhCodexCodeReviewDtoCopyWithImpl<$Res>
    implements $GhCodexCodeReviewDtoCopyWith<$Res> {
  _$GhCodexCodeReviewDtoCopyWithImpl(this._self, this._then);

  final GhCodexCodeReviewDto _self;
  final $Res Function(GhCodexCodeReviewDto) _then;

/// Create a copy of GhCodexCodeReviewDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? commitSha = freezed,Object? status = freezed,}) {
  return _then(GhCodexCodeReviewDto(
commitSha: freezed == commitSha ? _self.commitSha : commitSha // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GhCodexReviewStatusDto?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhCodexCodeReviewDto implements GhCodexCodeReviewDto {
  const _GhCodexCodeReviewDto({@JsonKey(name: "commit_sha") required this.commitSha, @JsonKey(unknownEnumValue: GhCodexReviewStatusDto.unknown) required this.status});
  factory _GhCodexCodeReviewDto.fromJson(Map<String, dynamic> json) => _$GhCodexCodeReviewDtoFromJson(json);

/// The commit the review ran, or runs, on.
@override@JsonKey(name: "commit_sha") final  String? commitSha;
@override@JsonKey(unknownEnumValue: GhCodexReviewStatusDto.unknown) final  GhCodexReviewStatusDto? status;

/// Create a copy of GhCodexCodeReviewDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhCodexCodeReviewDtoCopyWith<_GhCodexCodeReviewDto> get copyWith => __$GhCodexCodeReviewDtoCopyWithImpl<_GhCodexCodeReviewDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhCodexCodeReviewDto&&(identical(other.commitSha, commitSha) || other.commitSha == commitSha)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,commitSha,status);
}

@override
String toString() {
    return 'GhCodexCodeReviewDto(commitSha: $commitSha, status: $status)';
}


}

/// @nodoc
abstract mixin class _$GhCodexCodeReviewDtoCopyWith<$Res> implements $GhCodexCodeReviewDtoCopyWith<$Res> {
  factory _$GhCodexCodeReviewDtoCopyWith(_GhCodexCodeReviewDto value, $Res Function(_GhCodexCodeReviewDto) _then) = __$GhCodexCodeReviewDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "commit_sha") String? commitSha,@JsonKey(unknownEnumValue: GhCodexReviewStatusDto.unknown) GhCodexReviewStatusDto? status
});




}
/// @nodoc
class __$GhCodexCodeReviewDtoCopyWithImpl<$Res>
    implements _$GhCodexCodeReviewDtoCopyWith<$Res> {
  __$GhCodexCodeReviewDtoCopyWithImpl(this._self, this._then);

  final _GhCodexCodeReviewDto _self;
  final $Res Function(_GhCodexCodeReviewDto) _then;

/// Create a copy of GhCodexCodeReviewDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? commitSha = freezed,Object? status = freezed,}) {
  return _then(_GhCodexCodeReviewDto(
commitSha: freezed == commitSha ? _self.commitSha : commitSha // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GhCodexReviewStatusDto?,
  ));
}


}

// dart format on
