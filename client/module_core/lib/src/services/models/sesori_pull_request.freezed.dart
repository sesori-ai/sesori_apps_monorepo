// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_pull_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriPullRequest {

 SessionPullRequestWatch get watch; SesoriPullRequestOwner get owner; String get sessionId; List<String> get otherSessionIds;
/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriPullRequestCopyWith<SesoriPullRequest> get copyWith => _$SesoriPullRequestCopyWithImpl<SesoriPullRequest>(this as SesoriPullRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriPullRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequest&&(identical(other.watch, _this.watch) || other.watch == _this.watch)&&(identical(other.owner, _this.owner) || other.owner == _this.owner)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&const DeepCollectionEquality().equals(other.otherSessionIds, _this.otherSessionIds));
}


@override
int get hashCode {
  final _this = this as SesoriPullRequest;
  return Object.hash(runtimeType,_this.watch,_this.owner,_this.sessionId,const DeepCollectionEquality().hash(_this.otherSessionIds));
}

@override
String toString() {
  final _this = this as SesoriPullRequest;
  return 'SesoriPullRequest(watch: ${_this.watch}, owner: ${_this.owner}, sessionId: ${_this.sessionId}, otherSessionIds: ${_this.otherSessionIds})';
}


}

/// @nodoc
abstract mixin class $SesoriPullRequestCopyWith<$Res>  {
  factory $SesoriPullRequestCopyWith(SesoriPullRequest value, $Res Function(SesoriPullRequest) _then) = _$SesoriPullRequestCopyWithImpl;
@useResult
$Res call({
 SessionPullRequestWatch watch, SesoriPullRequestOwner owner, String sessionId, List<String> otherSessionIds
});


$SessionPullRequestWatchCopyWith<$Res> get watch;$SesoriPullRequestOwnerCopyWith<$Res> get owner;

}
/// @nodoc
class _$SesoriPullRequestCopyWithImpl<$Res>
    implements $SesoriPullRequestCopyWith<$Res> {
  _$SesoriPullRequestCopyWithImpl(this._self, this._then);

  final SesoriPullRequest _self;
  final $Res Function(SesoriPullRequest) _then;

/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? watch = null,Object? owner = null,Object? sessionId = null,Object? otherSessionIds = null,}) {
  return _then(SesoriPullRequest(
watch: null == watch ? _self.watch : watch // ignore: cast_nullable_to_non_nullable
as SessionPullRequestWatch,owner: null == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as SesoriPullRequestOwner,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,otherSessionIds: null == otherSessionIds ? _self.otherSessionIds : otherSessionIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionPullRequestWatchCopyWith<$Res> get watch {
  
  return $SessionPullRequestWatchCopyWith<$Res>(_self.watch, (value) {
    return _then(_self.copyWith(watch: value));
  });
}/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriPullRequestOwnerCopyWith<$Res> get owner {
  
  return $SesoriPullRequestOwnerCopyWith<$Res>(_self.owner, (value) {
    return _then(_self.copyWith(owner: value));
  });
}
}



/// @nodoc


class _SesoriPullRequest implements SesoriPullRequest {
  const _SesoriPullRequest({required this.watch, required this.owner, required this.sessionId, required  List<String> otherSessionIds}): _otherSessionIds = otherSessionIds;
  

@override final  SessionPullRequestWatch watch;
@override final  SesoriPullRequestOwner owner;
@override final  String sessionId;
 final  List<String> _otherSessionIds;
@override List<String> get otherSessionIds {
  if (_otherSessionIds is EqualUnmodifiableListView) return _otherSessionIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_otherSessionIds);
}


/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriPullRequestCopyWith<_SesoriPullRequest> get copyWith => __$SesoriPullRequestCopyWithImpl<_SesoriPullRequest>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriPullRequest&&(identical(other.watch, watch) || other.watch == watch)&&(identical(other.owner, owner) || other.owner == owner)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&const DeepCollectionEquality().equals(other.otherSessionIds, _otherSessionIds));
}


@override
int get hashCode {
    return Object.hash(runtimeType,watch,owner,sessionId,const DeepCollectionEquality().hash(_otherSessionIds));
}

@override
String toString() {
    return 'SesoriPullRequest(watch: $watch, owner: $owner, sessionId: $sessionId, otherSessionIds: $otherSessionIds)';
}


}

/// @nodoc
abstract mixin class _$SesoriPullRequestCopyWith<$Res> implements $SesoriPullRequestCopyWith<$Res> {
  factory _$SesoriPullRequestCopyWith(_SesoriPullRequest value, $Res Function(_SesoriPullRequest) _then) = __$SesoriPullRequestCopyWithImpl;
@override @useResult
$Res call({
 SessionPullRequestWatch watch, SesoriPullRequestOwner owner, String sessionId, List<String> otherSessionIds
});


@override $SessionPullRequestWatchCopyWith<$Res> get watch;@override $SesoriPullRequestOwnerCopyWith<$Res> get owner;

}
/// @nodoc
class __$SesoriPullRequestCopyWithImpl<$Res>
    implements _$SesoriPullRequestCopyWith<$Res> {
  __$SesoriPullRequestCopyWithImpl(this._self, this._then);

  final _SesoriPullRequest _self;
  final $Res Function(_SesoriPullRequest) _then;

/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? watch = null,Object? owner = null,Object? sessionId = null,Object? otherSessionIds = null,}) {
  return _then(_SesoriPullRequest(
watch: null == watch ? _self.watch : watch // ignore: cast_nullable_to_non_nullable
as SessionPullRequestWatch,owner: null == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as SesoriPullRequestOwner,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,otherSessionIds: null == otherSessionIds ? _self._otherSessionIds : otherSessionIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionPullRequestWatchCopyWith<$Res> get watch {
  
  return $SessionPullRequestWatchCopyWith<$Res>(_self.watch, (value) {
    return _then(_self.copyWith(watch: value));
  });
}/// Create a copy of SesoriPullRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriPullRequestOwnerCopyWith<$Res> get owner {
  
  return $SesoriPullRequestOwnerCopyWith<$Res>(_self.owner, (value) {
    return _then(_self.copyWith(owner: value));
  });
}
}

/// @nodoc
mixin _$SesoriPullRequestOwner {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequestOwner);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriPullRequestOwner()';
}


}

/// @nodoc
class $SesoriPullRequestOwnerCopyWith<$Res>  {
$SesoriPullRequestOwnerCopyWith(SesoriPullRequestOwner _, $Res Function(SesoriPullRequestOwner) __);
}



/// @nodoc


class SesoriPullRequestOwnerSesori implements SesoriPullRequestOwner {
  const SesoriPullRequestOwnerSesori();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequestOwnerSesori);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriPullRequestOwner.sesori()';
}


}




/// @nodoc


class SesoriPullRequestOwnerAgent implements SesoriPullRequestOwner {
  const SesoriPullRequestOwnerAgent({required this.agentId, required this.name});
  

 final  String agentId;
 final  String name;

/// Create a copy of SesoriPullRequestOwner
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriPullRequestOwnerAgentCopyWith<SesoriPullRequestOwnerAgent> get copyWith => _$SesoriPullRequestOwnerAgentCopyWithImpl<SesoriPullRequestOwnerAgent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequestOwnerAgent&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agentId,name);
}

@override
String toString() {
    return 'SesoriPullRequestOwner.agent(agentId: $agentId, name: $name)';
}


}

/// @nodoc
abstract mixin class $SesoriPullRequestOwnerAgentCopyWith<$Res> implements $SesoriPullRequestOwnerCopyWith<$Res> {
  factory $SesoriPullRequestOwnerAgentCopyWith(SesoriPullRequestOwnerAgent value, $Res Function(SesoriPullRequestOwnerAgent) _then) = _$SesoriPullRequestOwnerAgentCopyWithImpl;
@useResult
$Res call({
 String agentId, String name
});




}
/// @nodoc
class _$SesoriPullRequestOwnerAgentCopyWithImpl<$Res>
    implements $SesoriPullRequestOwnerAgentCopyWith<$Res> {
  _$SesoriPullRequestOwnerAgentCopyWithImpl(this._self, this._then);

  final SesoriPullRequestOwnerAgent _self;
  final $Res Function(SesoriPullRequestOwnerAgent) _then;

/// Create a copy of SesoriPullRequestOwner
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? name = null,}) {
  return _then(SesoriPullRequestOwnerAgent(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
