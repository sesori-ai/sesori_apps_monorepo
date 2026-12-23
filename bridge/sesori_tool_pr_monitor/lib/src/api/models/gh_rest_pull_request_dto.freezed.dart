// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'gh_rest_pull_request_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GhRestPullRequestDto {

 GhRestPullRequestStateDto get state; bool get merged; String get title; GhRestHeadDto get head;
/// Create a copy of GhRestPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhRestPullRequestDtoCopyWith<GhRestPullRequestDto> get copyWith => _$GhRestPullRequestDtoCopyWithImpl<GhRestPullRequestDto>(this as GhRestPullRequestDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhRestPullRequestDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhRestPullRequestDto&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.merged, _this.merged) || other.merged == _this.merged)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.head, _this.head) || other.head == _this.head));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhRestPullRequestDto;
  return Object.hash(runtimeType,_this.state,_this.merged,_this.title,_this.head);
}

@override
String toString() {
  final _this = this as GhRestPullRequestDto;
  return 'GhRestPullRequestDto(state: ${_this.state}, merged: ${_this.merged}, title: ${_this.title}, head: ${_this.head})';
}


}

/// @nodoc
abstract mixin class $GhRestPullRequestDtoCopyWith<$Res>  {
  factory $GhRestPullRequestDtoCopyWith(GhRestPullRequestDto value, $Res Function(GhRestPullRequestDto) _then) = _$GhRestPullRequestDtoCopyWithImpl;
@useResult
$Res call({
 GhRestPullRequestStateDto state, bool merged, String title, GhRestHeadDto head
});


$GhRestHeadDtoCopyWith<$Res> get head;

}
/// @nodoc
class _$GhRestPullRequestDtoCopyWithImpl<$Res>
    implements $GhRestPullRequestDtoCopyWith<$Res> {
  _$GhRestPullRequestDtoCopyWithImpl(this._self, this._then);

  final GhRestPullRequestDto _self;
  final $Res Function(GhRestPullRequestDto) _then;

/// Create a copy of GhRestPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? state = null,Object? merged = null,Object? title = null,Object? head = null,}) {
  return _then(GhRestPullRequestDto(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as GhRestPullRequestStateDto,merged: null == merged ? _self.merged : merged // ignore: cast_nullable_to_non_nullable
as bool,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,head: null == head ? _self.head : head // ignore: cast_nullable_to_non_nullable
as GhRestHeadDto,
  ));
}
/// Create a copy of GhRestPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GhRestHeadDtoCopyWith<$Res> get head {
  
  return $GhRestHeadDtoCopyWith<$Res>(_self.head, (value) {
    return _then(_self.copyWith(head: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhRestPullRequestDto implements GhRestPullRequestDto {
  const _GhRestPullRequestDto({required this.state, required this.merged, required this.title, required this.head});
  factory _GhRestPullRequestDto.fromJson(Map<String, dynamic> json) => _$GhRestPullRequestDtoFromJson(json);

@override final  GhRestPullRequestStateDto state;
@override final  bool merged;
@override final  String title;
@override final  GhRestHeadDto head;

/// Create a copy of GhRestPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhRestPullRequestDtoCopyWith<_GhRestPullRequestDto> get copyWith => __$GhRestPullRequestDtoCopyWithImpl<_GhRestPullRequestDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhRestPullRequestDto&&(identical(other.state, state) || other.state == state)&&(identical(other.merged, merged) || other.merged == merged)&&(identical(other.title, title) || other.title == title)&&(identical(other.head, head) || other.head == head));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,state,merged,title,head);
}

@override
String toString() {
    return 'GhRestPullRequestDto(state: $state, merged: $merged, title: $title, head: $head)';
}


}

/// @nodoc
abstract mixin class _$GhRestPullRequestDtoCopyWith<$Res> implements $GhRestPullRequestDtoCopyWith<$Res> {
  factory _$GhRestPullRequestDtoCopyWith(_GhRestPullRequestDto value, $Res Function(_GhRestPullRequestDto) _then) = __$GhRestPullRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 GhRestPullRequestStateDto state, bool merged, String title, GhRestHeadDto head
});


@override $GhRestHeadDtoCopyWith<$Res> get head;

}
/// @nodoc
class __$GhRestPullRequestDtoCopyWithImpl<$Res>
    implements _$GhRestPullRequestDtoCopyWith<$Res> {
  __$GhRestPullRequestDtoCopyWithImpl(this._self, this._then);

  final _GhRestPullRequestDto _self;
  final $Res Function(_GhRestPullRequestDto) _then;

/// Create a copy of GhRestPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? state = null,Object? merged = null,Object? title = null,Object? head = null,}) {
  return _then(_GhRestPullRequestDto(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as GhRestPullRequestStateDto,merged: null == merged ? _self.merged : merged // ignore: cast_nullable_to_non_nullable
as bool,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,head: null == head ? _self.head : head // ignore: cast_nullable_to_non_nullable
as GhRestHeadDto,
  ));
}

/// Create a copy of GhRestPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GhRestHeadDtoCopyWith<$Res> get head {
  
  return $GhRestHeadDtoCopyWith<$Res>(_self.head, (value) {
    return _then(_self.copyWith(head: value));
  });
}
}


/// @nodoc
mixin _$GhRestHeadDto {

 String get sha;
/// Create a copy of GhRestHeadDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhRestHeadDtoCopyWith<GhRestHeadDto> get copyWith => _$GhRestHeadDtoCopyWithImpl<GhRestHeadDto>(this as GhRestHeadDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhRestHeadDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhRestHeadDto&&(identical(other.sha, _this.sha) || other.sha == _this.sha));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhRestHeadDto;
  return Object.hash(runtimeType,_this.sha);
}

@override
String toString() {
  final _this = this as GhRestHeadDto;
  return 'GhRestHeadDto(sha: ${_this.sha})';
}


}

/// @nodoc
abstract mixin class $GhRestHeadDtoCopyWith<$Res>  {
  factory $GhRestHeadDtoCopyWith(GhRestHeadDto value, $Res Function(GhRestHeadDto) _then) = _$GhRestHeadDtoCopyWithImpl;
@useResult
$Res call({
 String sha
});




}
/// @nodoc
class _$GhRestHeadDtoCopyWithImpl<$Res>
    implements $GhRestHeadDtoCopyWith<$Res> {
  _$GhRestHeadDtoCopyWithImpl(this._self, this._then);

  final GhRestHeadDto _self;
  final $Res Function(GhRestHeadDto) _then;

/// Create a copy of GhRestHeadDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sha = null,}) {
  return _then(GhRestHeadDto(
sha: null == sha ? _self.sha : sha // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhRestHeadDto implements GhRestHeadDto {
  const _GhRestHeadDto({required this.sha});
  factory _GhRestHeadDto.fromJson(Map<String, dynamic> json) => _$GhRestHeadDtoFromJson(json);

@override final  String sha;

/// Create a copy of GhRestHeadDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhRestHeadDtoCopyWith<_GhRestHeadDto> get copyWith => __$GhRestHeadDtoCopyWithImpl<_GhRestHeadDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhRestHeadDto&&(identical(other.sha, sha) || other.sha == sha));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sha);
}

@override
String toString() {
    return 'GhRestHeadDto(sha: $sha)';
}


}

/// @nodoc
abstract mixin class _$GhRestHeadDtoCopyWith<$Res> implements $GhRestHeadDtoCopyWith<$Res> {
  factory _$GhRestHeadDtoCopyWith(_GhRestHeadDto value, $Res Function(_GhRestHeadDto) _then) = __$GhRestHeadDtoCopyWithImpl;
@override @useResult
$Res call({
 String sha
});




}
/// @nodoc
class __$GhRestHeadDtoCopyWithImpl<$Res>
    implements _$GhRestHeadDtoCopyWith<$Res> {
  __$GhRestHeadDtoCopyWithImpl(this._self, this._then);

  final _GhRestHeadDto _self;
  final $Res Function(_GhRestHeadDto) _then;

/// Create a copy of GhRestHeadDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sha = null,}) {
  return _then(_GhRestHeadDto(
sha: null == sha ? _self.sha : sha // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$GhMergeResultDto {

 bool? get merged; String? get message;
/// Create a copy of GhMergeResultDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhMergeResultDtoCopyWith<GhMergeResultDto> get copyWith => _$GhMergeResultDtoCopyWithImpl<GhMergeResultDto>(this as GhMergeResultDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhMergeResultDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhMergeResultDto&&(identical(other.merged, _this.merged) || other.merged == _this.merged)&&(identical(other.message, _this.message) || other.message == _this.message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhMergeResultDto;
  return Object.hash(runtimeType,_this.merged,_this.message);
}

@override
String toString() {
  final _this = this as GhMergeResultDto;
  return 'GhMergeResultDto(merged: ${_this.merged}, message: ${_this.message})';
}


}

/// @nodoc
abstract mixin class $GhMergeResultDtoCopyWith<$Res>  {
  factory $GhMergeResultDtoCopyWith(GhMergeResultDto value, $Res Function(GhMergeResultDto) _then) = _$GhMergeResultDtoCopyWithImpl;
@useResult
$Res call({
 bool? merged, String? message
});




}
/// @nodoc
class _$GhMergeResultDtoCopyWithImpl<$Res>
    implements $GhMergeResultDtoCopyWith<$Res> {
  _$GhMergeResultDtoCopyWithImpl(this._self, this._then);

  final GhMergeResultDto _self;
  final $Res Function(GhMergeResultDto) _then;

/// Create a copy of GhMergeResultDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? merged = freezed,Object? message = freezed,}) {
  return _then(GhMergeResultDto(
merged: freezed == merged ? _self.merged : merged // ignore: cast_nullable_to_non_nullable
as bool?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhMergeResultDto implements GhMergeResultDto {
  const _GhMergeResultDto({required this.merged, required this.message});
  factory _GhMergeResultDto.fromJson(Map<String, dynamic> json) => _$GhMergeResultDtoFromJson(json);

@override final  bool? merged;
@override final  String? message;

/// Create a copy of GhMergeResultDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhMergeResultDtoCopyWith<_GhMergeResultDto> get copyWith => __$GhMergeResultDtoCopyWithImpl<_GhMergeResultDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhMergeResultDto&&(identical(other.merged, merged) || other.merged == merged)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,merged,message);
}

@override
String toString() {
    return 'GhMergeResultDto(merged: $merged, message: $message)';
}


}

/// @nodoc
abstract mixin class _$GhMergeResultDtoCopyWith<$Res> implements $GhMergeResultDtoCopyWith<$Res> {
  factory _$GhMergeResultDtoCopyWith(_GhMergeResultDto value, $Res Function(_GhMergeResultDto) _then) = __$GhMergeResultDtoCopyWithImpl;
@override @useResult
$Res call({
 bool? merged, String? message
});




}
/// @nodoc
class __$GhMergeResultDtoCopyWithImpl<$Res>
    implements _$GhMergeResultDtoCopyWith<$Res> {
  __$GhMergeResultDtoCopyWithImpl(this._self, this._then);

  final _GhMergeResultDto _self;
  final $Res Function(_GhMergeResultDto) _then;

/// Create a copy of GhMergeResultDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? merged = freezed,Object? message = freezed,}) {
  return _then(_GhMergeResultDto(
merged: freezed == merged ? _self.merged : merged // ignore: cast_nullable_to_non_nullable
as bool?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$GhStackDto {

@JsonKey(name: "pull_requests") List<GhStackPullRequestDto> get pullRequests;
/// Create a copy of GhStackDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhStackDtoCopyWith<GhStackDto> get copyWith => _$GhStackDtoCopyWithImpl<GhStackDto>(this as GhStackDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhStackDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhStackDto&&const DeepCollectionEquality().equals(other.pullRequests, _this.pullRequests));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhStackDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.pullRequests));
}

@override
String toString() {
  final _this = this as GhStackDto;
  return 'GhStackDto(pullRequests: ${_this.pullRequests})';
}


}

/// @nodoc
abstract mixin class $GhStackDtoCopyWith<$Res>  {
  factory $GhStackDtoCopyWith(GhStackDto value, $Res Function(GhStackDto) _then) = _$GhStackDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "pull_requests") List<GhStackPullRequestDto> pullRequests
});




}
/// @nodoc
class _$GhStackDtoCopyWithImpl<$Res>
    implements $GhStackDtoCopyWith<$Res> {
  _$GhStackDtoCopyWithImpl(this._self, this._then);

  final GhStackDto _self;
  final $Res Function(GhStackDto) _then;

/// Create a copy of GhStackDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pullRequests = null,}) {
  return _then(GhStackDto(
pullRequests: null == pullRequests ? _self.pullRequests : pullRequests // ignore: cast_nullable_to_non_nullable
as List<GhStackPullRequestDto>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhStackDto implements GhStackDto {
  const _GhStackDto({@JsonKey(name: "pull_requests") required  List<GhStackPullRequestDto> pullRequests}): _pullRequests = pullRequests;
  factory _GhStackDto.fromJson(Map<String, dynamic> json) => _$GhStackDtoFromJson(json);

 final  List<GhStackPullRequestDto> _pullRequests;
@override@JsonKey(name: "pull_requests") List<GhStackPullRequestDto> get pullRequests {
  if (_pullRequests is EqualUnmodifiableListView) return _pullRequests;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pullRequests);
}


/// Create a copy of GhStackDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhStackDtoCopyWith<_GhStackDto> get copyWith => __$GhStackDtoCopyWithImpl<_GhStackDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhStackDto&&const DeepCollectionEquality().equals(other.pullRequests, _pullRequests));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_pullRequests));
}

@override
String toString() {
    return 'GhStackDto(pullRequests: $pullRequests)';
}


}

/// @nodoc
abstract mixin class _$GhStackDtoCopyWith<$Res> implements $GhStackDtoCopyWith<$Res> {
  factory _$GhStackDtoCopyWith(_GhStackDto value, $Res Function(_GhStackDto) _then) = __$GhStackDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: "pull_requests") List<GhStackPullRequestDto> pullRequests
});




}
/// @nodoc
class __$GhStackDtoCopyWithImpl<$Res>
    implements _$GhStackDtoCopyWith<$Res> {
  __$GhStackDtoCopyWithImpl(this._self, this._then);

  final _GhStackDto _self;
  final $Res Function(_GhStackDto) _then;

/// Create a copy of GhStackDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pullRequests = null,}) {
  return _then(_GhStackDto(
pullRequests: null == pullRequests ? _self._pullRequests : pullRequests // ignore: cast_nullable_to_non_nullable
as List<GhStackPullRequestDto>,
  ));
}


}


/// @nodoc
mixin _$GhStackPullRequestDto {

 int get number; GhRestPullRequestStateDto get state;
/// Create a copy of GhStackPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhStackPullRequestDtoCopyWith<GhStackPullRequestDto> get copyWith => _$GhStackPullRequestDtoCopyWithImpl<GhStackPullRequestDto>(this as GhStackPullRequestDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhStackPullRequestDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhStackPullRequestDto&&(identical(other.number, _this.number) || other.number == _this.number)&&(identical(other.state, _this.state) || other.state == _this.state));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhStackPullRequestDto;
  return Object.hash(runtimeType,_this.number,_this.state);
}

@override
String toString() {
  final _this = this as GhStackPullRequestDto;
  return 'GhStackPullRequestDto(number: ${_this.number}, state: ${_this.state})';
}


}

/// @nodoc
abstract mixin class $GhStackPullRequestDtoCopyWith<$Res>  {
  factory $GhStackPullRequestDtoCopyWith(GhStackPullRequestDto value, $Res Function(GhStackPullRequestDto) _then) = _$GhStackPullRequestDtoCopyWithImpl;
@useResult
$Res call({
 int number, GhRestPullRequestStateDto state
});




}
/// @nodoc
class _$GhStackPullRequestDtoCopyWithImpl<$Res>
    implements $GhStackPullRequestDtoCopyWith<$Res> {
  _$GhStackPullRequestDtoCopyWithImpl(this._self, this._then);

  final GhStackPullRequestDto _self;
  final $Res Function(GhStackPullRequestDto) _then;

/// Create a copy of GhStackPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? number = null,Object? state = null,}) {
  return _then(GhStackPullRequestDto(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as GhRestPullRequestStateDto,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhStackPullRequestDto implements GhStackPullRequestDto {
  const _GhStackPullRequestDto({required this.number, required this.state});
  factory _GhStackPullRequestDto.fromJson(Map<String, dynamic> json) => _$GhStackPullRequestDtoFromJson(json);

@override final  int number;
@override final  GhRestPullRequestStateDto state;

/// Create a copy of GhStackPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhStackPullRequestDtoCopyWith<_GhStackPullRequestDto> get copyWith => __$GhStackPullRequestDtoCopyWithImpl<_GhStackPullRequestDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhStackPullRequestDto&&(identical(other.number, number) || other.number == number)&&(identical(other.state, state) || other.state == state));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,number,state);
}

@override
String toString() {
    return 'GhStackPullRequestDto(number: $number, state: $state)';
}


}

/// @nodoc
abstract mixin class _$GhStackPullRequestDtoCopyWith<$Res> implements $GhStackPullRequestDtoCopyWith<$Res> {
  factory _$GhStackPullRequestDtoCopyWith(_GhStackPullRequestDto value, $Res Function(_GhStackPullRequestDto) _then) = __$GhStackPullRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 int number, GhRestPullRequestStateDto state
});




}
/// @nodoc
class __$GhStackPullRequestDtoCopyWithImpl<$Res>
    implements _$GhStackPullRequestDtoCopyWith<$Res> {
  __$GhStackPullRequestDtoCopyWithImpl(this._self, this._then);

  final _GhStackPullRequestDto _self;
  final $Res Function(_GhStackPullRequestDto) _then;

/// Create a copy of GhStackPullRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? number = null,Object? state = null,}) {
  return _then(_GhStackPullRequestDto(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as GhRestPullRequestStateDto,
  ));
}


}


/// @nodoc
mixin _$GhAsyncMergeDto {

 GhAsyncMergeStatusDto get status; GhAsyncMergeDetailsDto get details;
/// Create a copy of GhAsyncMergeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhAsyncMergeDtoCopyWith<GhAsyncMergeDto> get copyWith => _$GhAsyncMergeDtoCopyWithImpl<GhAsyncMergeDto>(this as GhAsyncMergeDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhAsyncMergeDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhAsyncMergeDto&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.details, _this.details) || other.details == _this.details));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhAsyncMergeDto;
  return Object.hash(runtimeType,_this.status,_this.details);
}

@override
String toString() {
  final _this = this as GhAsyncMergeDto;
  return 'GhAsyncMergeDto(status: ${_this.status}, details: ${_this.details})';
}


}

/// @nodoc
abstract mixin class $GhAsyncMergeDtoCopyWith<$Res>  {
  factory $GhAsyncMergeDtoCopyWith(GhAsyncMergeDto value, $Res Function(GhAsyncMergeDto) _then) = _$GhAsyncMergeDtoCopyWithImpl;
@useResult
$Res call({
 GhAsyncMergeStatusDto status, GhAsyncMergeDetailsDto details
});


$GhAsyncMergeDetailsDtoCopyWith<$Res> get details;

}
/// @nodoc
class _$GhAsyncMergeDtoCopyWithImpl<$Res>
    implements $GhAsyncMergeDtoCopyWith<$Res> {
  _$GhAsyncMergeDtoCopyWithImpl(this._self, this._then);

  final GhAsyncMergeDto _self;
  final $Res Function(GhAsyncMergeDto) _then;

/// Create a copy of GhAsyncMergeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? details = null,}) {
  return _then(GhAsyncMergeDto(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GhAsyncMergeStatusDto,details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as GhAsyncMergeDetailsDto,
  ));
}
/// Create a copy of GhAsyncMergeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GhAsyncMergeDetailsDtoCopyWith<$Res> get details {
  
  return $GhAsyncMergeDetailsDtoCopyWith<$Res>(_self.details, (value) {
    return _then(_self.copyWith(details: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhAsyncMergeDto implements GhAsyncMergeDto {
  const _GhAsyncMergeDto({required this.status, required this.details});
  factory _GhAsyncMergeDto.fromJson(Map<String, dynamic> json) => _$GhAsyncMergeDtoFromJson(json);

@override final  GhAsyncMergeStatusDto status;
@override final  GhAsyncMergeDetailsDto details;

/// Create a copy of GhAsyncMergeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhAsyncMergeDtoCopyWith<_GhAsyncMergeDto> get copyWith => __$GhAsyncMergeDtoCopyWithImpl<_GhAsyncMergeDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhAsyncMergeDto&&(identical(other.status, status) || other.status == status)&&(identical(other.details, details) || other.details == details));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,status,details);
}

@override
String toString() {
    return 'GhAsyncMergeDto(status: $status, details: $details)';
}


}

/// @nodoc
abstract mixin class _$GhAsyncMergeDtoCopyWith<$Res> implements $GhAsyncMergeDtoCopyWith<$Res> {
  factory _$GhAsyncMergeDtoCopyWith(_GhAsyncMergeDto value, $Res Function(_GhAsyncMergeDto) _then) = __$GhAsyncMergeDtoCopyWithImpl;
@override @useResult
$Res call({
 GhAsyncMergeStatusDto status, GhAsyncMergeDetailsDto details
});


@override $GhAsyncMergeDetailsDtoCopyWith<$Res> get details;

}
/// @nodoc
class __$GhAsyncMergeDtoCopyWithImpl<$Res>
    implements _$GhAsyncMergeDtoCopyWith<$Res> {
  __$GhAsyncMergeDtoCopyWithImpl(this._self, this._then);

  final _GhAsyncMergeDto _self;
  final $Res Function(_GhAsyncMergeDto) _then;

/// Create a copy of GhAsyncMergeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? details = null,}) {
  return _then(_GhAsyncMergeDto(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GhAsyncMergeStatusDto,details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as GhAsyncMergeDetailsDto,
  ));
}

/// Create a copy of GhAsyncMergeDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GhAsyncMergeDetailsDtoCopyWith<$Res> get details {
  
  return $GhAsyncMergeDetailsDtoCopyWith<$Res>(_self.details, (value) {
    return _then(_self.copyWith(details: value));
  });
}
}


/// @nodoc
mixin _$GhAsyncMergeDetailsDto {

 String? get message; String? get uuid;
/// Create a copy of GhAsyncMergeDetailsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GhAsyncMergeDetailsDtoCopyWith<GhAsyncMergeDetailsDto> get copyWith => _$GhAsyncMergeDetailsDtoCopyWithImpl<GhAsyncMergeDetailsDto>(this as GhAsyncMergeDetailsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GhAsyncMergeDetailsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GhAsyncMergeDetailsDto&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.uuid, _this.uuid) || other.uuid == _this.uuid));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GhAsyncMergeDetailsDto;
  return Object.hash(runtimeType,_this.message,_this.uuid);
}

@override
String toString() {
  final _this = this as GhAsyncMergeDetailsDto;
  return 'GhAsyncMergeDetailsDto(message: ${_this.message}, uuid: ${_this.uuid})';
}


}

/// @nodoc
abstract mixin class $GhAsyncMergeDetailsDtoCopyWith<$Res>  {
  factory $GhAsyncMergeDetailsDtoCopyWith(GhAsyncMergeDetailsDto value, $Res Function(GhAsyncMergeDetailsDto) _then) = _$GhAsyncMergeDetailsDtoCopyWithImpl;
@useResult
$Res call({
 String? message, String? uuid
});




}
/// @nodoc
class _$GhAsyncMergeDetailsDtoCopyWithImpl<$Res>
    implements $GhAsyncMergeDetailsDtoCopyWith<$Res> {
  _$GhAsyncMergeDetailsDtoCopyWithImpl(this._self, this._then);

  final GhAsyncMergeDetailsDto _self;
  final $Res Function(GhAsyncMergeDetailsDto) _then;

/// Create a copy of GhAsyncMergeDetailsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? message = freezed,Object? uuid = freezed,}) {
  return _then(GhAsyncMergeDetailsDto(
message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,uuid: freezed == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _GhAsyncMergeDetailsDto implements GhAsyncMergeDetailsDto {
  const _GhAsyncMergeDetailsDto({required this.message, required this.uuid});
  factory _GhAsyncMergeDetailsDto.fromJson(Map<String, dynamic> json) => _$GhAsyncMergeDetailsDtoFromJson(json);

@override final  String? message;
@override final  String? uuid;

/// Create a copy of GhAsyncMergeDetailsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GhAsyncMergeDetailsDtoCopyWith<_GhAsyncMergeDetailsDto> get copyWith => __$GhAsyncMergeDetailsDtoCopyWithImpl<_GhAsyncMergeDetailsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GhAsyncMergeDetailsDto&&(identical(other.message, message) || other.message == message)&&(identical(other.uuid, uuid) || other.uuid == uuid));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,message,uuid);
}

@override
String toString() {
    return 'GhAsyncMergeDetailsDto(message: $message, uuid: $uuid)';
}


}

/// @nodoc
abstract mixin class _$GhAsyncMergeDetailsDtoCopyWith<$Res> implements $GhAsyncMergeDetailsDtoCopyWith<$Res> {
  factory _$GhAsyncMergeDetailsDtoCopyWith(_GhAsyncMergeDetailsDto value, $Res Function(_GhAsyncMergeDetailsDto) _then) = __$GhAsyncMergeDetailsDtoCopyWithImpl;
@override @useResult
$Res call({
 String? message, String? uuid
});




}
/// @nodoc
class __$GhAsyncMergeDetailsDtoCopyWithImpl<$Res>
    implements _$GhAsyncMergeDetailsDtoCopyWith<$Res> {
  __$GhAsyncMergeDetailsDtoCopyWithImpl(this._self, this._then);

  final _GhAsyncMergeDetailsDto _self;
  final $Res Function(_GhAsyncMergeDetailsDto) _then;

/// Create a copy of GhAsyncMergeDetailsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? message = freezed,Object? uuid = freezed,}) {
  return _then(_GhAsyncMergeDetailsDto(
message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,uuid: freezed == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
