// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'added_mcp_servers.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AddedMcpServerList {

 List<AddedMcpServerSummary> get servers;
/// Create a copy of AddedMcpServerList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddedMcpServerListCopyWith<AddedMcpServerList> get copyWith => _$AddedMcpServerListCopyWithImpl<AddedMcpServerList>(this as AddedMcpServerList, _$identity);

  /// Serializes this AddedMcpServerList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AddedMcpServerList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddedMcpServerList&&const DeepCollectionEquality().equals(other.servers, _this.servers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AddedMcpServerList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.servers));
}

@override
String toString() {
  final _this = this as AddedMcpServerList;
  return 'AddedMcpServerList(servers: ${_this.servers})';
}


}

/// @nodoc
abstract mixin class $AddedMcpServerListCopyWith<$Res>  {
  factory $AddedMcpServerListCopyWith(AddedMcpServerList value, $Res Function(AddedMcpServerList) _then) = _$AddedMcpServerListCopyWithImpl;
@useResult
$Res call({
 List<AddedMcpServerSummary> servers
});




}
/// @nodoc
class _$AddedMcpServerListCopyWithImpl<$Res>
    implements $AddedMcpServerListCopyWith<$Res> {
  _$AddedMcpServerListCopyWithImpl(this._self, this._then);

  final AddedMcpServerList _self;
  final $Res Function(AddedMcpServerList) _then;

/// Create a copy of AddedMcpServerList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? servers = null,}) {
  return _then(AddedMcpServerList(
servers: null == servers ? _self.servers : servers // ignore: cast_nullable_to_non_nullable
as List<AddedMcpServerSummary>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _AddedMcpServerList implements AddedMcpServerList {
  const _AddedMcpServerList({required  List<AddedMcpServerSummary> servers}): _servers = servers;
  factory _AddedMcpServerList.fromJson(Map<String, dynamic> json) => _$AddedMcpServerListFromJson(json);

 final  List<AddedMcpServerSummary> _servers;
@override List<AddedMcpServerSummary> get servers {
  if (_servers is EqualUnmodifiableListView) return _servers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_servers);
}


/// Create a copy of AddedMcpServerList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddedMcpServerListCopyWith<_AddedMcpServerList> get copyWith => __$AddedMcpServerListCopyWithImpl<_AddedMcpServerList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddedMcpServerListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddedMcpServerList&&const DeepCollectionEquality().equals(other.servers, _servers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_servers));
}

@override
String toString() {
    return 'AddedMcpServerList(servers: $servers)';
}


}

/// @nodoc
abstract mixin class _$AddedMcpServerListCopyWith<$Res> implements $AddedMcpServerListCopyWith<$Res> {
  factory _$AddedMcpServerListCopyWith(_AddedMcpServerList value, $Res Function(_AddedMcpServerList) _then) = __$AddedMcpServerListCopyWithImpl;
@override @useResult
$Res call({
 List<AddedMcpServerSummary> servers
});




}
/// @nodoc
class __$AddedMcpServerListCopyWithImpl<$Res>
    implements _$AddedMcpServerListCopyWith<$Res> {
  __$AddedMcpServerListCopyWithImpl(this._self, this._then);

  final _AddedMcpServerList _self;
  final $Res Function(_AddedMcpServerList) _then;

/// Create a copy of AddedMcpServerList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? servers = null,}) {
  return _then(_AddedMcpServerList(
servers: null == servers ? _self._servers : servers // ignore: cast_nullable_to_non_nullable
as List<AddedMcpServerSummary>,
  ));
}


}


/// @nodoc
mixin _$AddedMcpServerSummary {

 String get id; String get name;@JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) AddedMcpServerSignIn get signIn;@JsonKey(unknownEnumValue: AddedMcpServerStatus.unknown) AddedMcpServerStatus get status;@JsonKey(unknownEnumValue: AddedMcpServerUsers.unknown) AddedMcpServerUsers get users;/// How many tools it offered when the bridge last asked; null when that is
/// not known.
 int? get toolCount;
/// Create a copy of AddedMcpServerSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddedMcpServerSummaryCopyWith<AddedMcpServerSummary> get copyWith => _$AddedMcpServerSummaryCopyWithImpl<AddedMcpServerSummary>(this as AddedMcpServerSummary, _$identity);

  /// Serializes this AddedMcpServerSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AddedMcpServerSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddedMcpServerSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.signIn, _this.signIn) || other.signIn == _this.signIn)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.users, _this.users) || other.users == _this.users)&&(identical(other.toolCount, _this.toolCount) || other.toolCount == _this.toolCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AddedMcpServerSummary;
  return Object.hash(runtimeType,_this.id,_this.name,_this.signIn,_this.status,_this.users,_this.toolCount);
}

@override
String toString() {
  final _this = this as AddedMcpServerSummary;
  return 'AddedMcpServerSummary(id: ${_this.id}, name: ${_this.name}, signIn: ${_this.signIn}, status: ${_this.status}, users: ${_this.users}, toolCount: ${_this.toolCount})';
}


}

/// @nodoc
abstract mixin class $AddedMcpServerSummaryCopyWith<$Res>  {
  factory $AddedMcpServerSummaryCopyWith(AddedMcpServerSummary value, $Res Function(AddedMcpServerSummary) _then) = _$AddedMcpServerSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name,@JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) AddedMcpServerSignIn signIn,@JsonKey(unknownEnumValue: AddedMcpServerStatus.unknown) AddedMcpServerStatus status,@JsonKey(unknownEnumValue: AddedMcpServerUsers.unknown) AddedMcpServerUsers users, int? toolCount
});




}
/// @nodoc
class _$AddedMcpServerSummaryCopyWithImpl<$Res>
    implements $AddedMcpServerSummaryCopyWith<$Res> {
  _$AddedMcpServerSummaryCopyWithImpl(this._self, this._then);

  final AddedMcpServerSummary _self;
  final $Res Function(AddedMcpServerSummary) _then;

/// Create a copy of AddedMcpServerSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? signIn = null,Object? status = null,Object? users = null,Object? toolCount = freezed,}) {
  return _then(AddedMcpServerSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,signIn: null == signIn ? _self.signIn : signIn // ignore: cast_nullable_to_non_nullable
as AddedMcpServerSignIn,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AddedMcpServerStatus,users: null == users ? _self.users : users // ignore: cast_nullable_to_non_nullable
as AddedMcpServerUsers,toolCount: freezed == toolCount ? _self.toolCount : toolCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _AddedMcpServerSummary implements AddedMcpServerSummary {
  const _AddedMcpServerSummary({required this.id, required this.name, @JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) required this.signIn, @JsonKey(unknownEnumValue: AddedMcpServerStatus.unknown) required this.status, @JsonKey(unknownEnumValue: AddedMcpServerUsers.unknown) required this.users, required this.toolCount});
  factory _AddedMcpServerSummary.fromJson(Map<String, dynamic> json) => _$AddedMcpServerSummaryFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) final  AddedMcpServerSignIn signIn;
@override@JsonKey(unknownEnumValue: AddedMcpServerStatus.unknown) final  AddedMcpServerStatus status;
@override@JsonKey(unknownEnumValue: AddedMcpServerUsers.unknown) final  AddedMcpServerUsers users;
/// How many tools it offered when the bridge last asked; null when that is
/// not known.
@override final  int? toolCount;

/// Create a copy of AddedMcpServerSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddedMcpServerSummaryCopyWith<_AddedMcpServerSummary> get copyWith => __$AddedMcpServerSummaryCopyWithImpl<_AddedMcpServerSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddedMcpServerSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddedMcpServerSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.signIn, signIn) || other.signIn == signIn)&&(identical(other.status, status) || other.status == status)&&(identical(other.users, users) || other.users == users)&&(identical(other.toolCount, toolCount) || other.toolCount == toolCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,signIn,status,users,toolCount);
}

@override
String toString() {
    return 'AddedMcpServerSummary(id: $id, name: $name, signIn: $signIn, status: $status, users: $users, toolCount: $toolCount)';
}


}

/// @nodoc
abstract mixin class _$AddedMcpServerSummaryCopyWith<$Res> implements $AddedMcpServerSummaryCopyWith<$Res> {
  factory _$AddedMcpServerSummaryCopyWith(_AddedMcpServerSummary value, $Res Function(_AddedMcpServerSummary) _then) = __$AddedMcpServerSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name,@JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) AddedMcpServerSignIn signIn,@JsonKey(unknownEnumValue: AddedMcpServerStatus.unknown) AddedMcpServerStatus status,@JsonKey(unknownEnumValue: AddedMcpServerUsers.unknown) AddedMcpServerUsers users, int? toolCount
});




}
/// @nodoc
class __$AddedMcpServerSummaryCopyWithImpl<$Res>
    implements _$AddedMcpServerSummaryCopyWith<$Res> {
  __$AddedMcpServerSummaryCopyWithImpl(this._self, this._then);

  final _AddedMcpServerSummary _self;
  final $Res Function(_AddedMcpServerSummary) _then;

/// Create a copy of AddedMcpServerSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? signIn = null,Object? status = null,Object? users = null,Object? toolCount = freezed,}) {
  return _then(_AddedMcpServerSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,signIn: null == signIn ? _self.signIn : signIn // ignore: cast_nullable_to_non_nullable
as AddedMcpServerSignIn,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AddedMcpServerStatus,users: null == users ? _self.users : users // ignore: cast_nullable_to_non_nullable
as AddedMcpServerUsers,toolCount: freezed == toolCount ? _self.toolCount : toolCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$AddAddedMcpServerRequest {

/// The app's own id for this try, which [CancelAddedMcpServerAddRequest]
/// names.
 String get attemptId; String get profileId; String get name; String get address;/// Sent to the server as `Authorization: Bearer <key>`; null for a server
/// without a sign-in.
 String? get key;

  /// Serializes this AddAddedMcpServerRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AddAddedMcpServerRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddAddedMcpServerRequest&&(identical(other.attemptId, _this.attemptId) || other.attemptId == _this.attemptId)&&(identical(other.profileId, _this.profileId) || other.profileId == _this.profileId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.key, _this.key) || other.key == _this.key));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AddAddedMcpServerRequest;
  return Object.hash(runtimeType,_this.attemptId,_this.profileId,_this.name,_this.address,_this.key);
}



}





/// @nodoc
@JsonSerializable()

class _AddAddedMcpServerRequest implements AddAddedMcpServerRequest {
  const _AddAddedMcpServerRequest({required this.attemptId, required this.profileId, required this.name, required this.address, required this.key});
  factory _AddAddedMcpServerRequest.fromJson(Map<String, dynamic> json) => _$AddAddedMcpServerRequestFromJson(json);

/// The app's own id for this try, which [CancelAddedMcpServerAddRequest]
/// names.
@override final  String attemptId;
@override final  String profileId;
@override final  String name;
@override final  String address;
/// Sent to the server as `Authorization: Bearer <key>`; null for a server
/// without a sign-in.
@override final  String? key;


@override
Map<String, dynamic> toJson() {
  return _$AddAddedMcpServerRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddAddedMcpServerRequest&&(identical(other.attemptId, attemptId) || other.attemptId == attemptId)&&(identical(other.profileId, profileId) || other.profileId == profileId)&&(identical(other.name, name) || other.name == name)&&(identical(other.address, address) || other.address == address)&&(identical(other.key, key) || other.key == key));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,attemptId,profileId,name,address,key);
}



}




AddAddedMcpServerResult _$AddAddedMcpServerResultFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'added':
          return AddAddedMcpServerAdded.fromJson(
            json
          );
                case 'notAdded':
          return AddAddedMcpServerNotAdded.fromJson(
            json
          );
        
          default:
            return AddAddedMcpServerUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$AddAddedMcpServerResult {



  /// Serializes this AddAddedMcpServerResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddAddedMcpServerResult);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AddAddedMcpServerResult()';
}


}





/// @nodoc
@JsonSerializable()

class AddAddedMcpServerUnknown implements AddAddedMcpServerResult {
  const AddAddedMcpServerUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory AddAddedMcpServerUnknown.fromJson(Map<String, dynamic> json) => _$AddAddedMcpServerUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AddAddedMcpServerUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddAddedMcpServerUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AddAddedMcpServerResult.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class AddAddedMcpServerAdded implements AddAddedMcpServerResult {
  const AddAddedMcpServerAdded({required this.server,  String? $type}): $type = $type ?? 'added';
  factory AddAddedMcpServerAdded.fromJson(Map<String, dynamic> json) => _$AddAddedMcpServerAddedFromJson(json);

 final  AddedMcpServerSummary server;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AddAddedMcpServerAddedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddAddedMcpServerAdded&&(identical(other.server, server) || other.server == server));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,server);
}

@override
String toString() {
    return 'AddAddedMcpServerResult.added(server: $server)';
}


}




/// @nodoc
@JsonSerializable()

class AddAddedMcpServerNotAdded implements AddAddedMcpServerResult {
  const AddAddedMcpServerNotAdded({@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) required this.problem,  String? $type}): $type = $type ?? 'notAdded';
  factory AddAddedMcpServerNotAdded.fromJson(Map<String, dynamic> json) => _$AddAddedMcpServerNotAddedFromJson(json);

@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) final  AddedMcpServerProblem problem;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AddAddedMcpServerNotAddedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddAddedMcpServerNotAdded&&(identical(other.problem, problem) || other.problem == problem));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,problem);
}

@override
String toString() {
    return 'AddAddedMcpServerResult.notAdded(problem: $problem)';
}


}





/// @nodoc
mixin _$CancelAddedMcpServerAddRequest {

 String get attemptId;

  /// Serializes this CancelAddedMcpServerAddRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CancelAddedMcpServerAddRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CancelAddedMcpServerAddRequest&&(identical(other.attemptId, _this.attemptId) || other.attemptId == _this.attemptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CancelAddedMcpServerAddRequest;
  return Object.hash(runtimeType,_this.attemptId);
}

@override
String toString() {
  final _this = this as CancelAddedMcpServerAddRequest;
  return 'CancelAddedMcpServerAddRequest(attemptId: ${_this.attemptId})';
}


}





/// @nodoc
@JsonSerializable()

class _CancelAddedMcpServerAddRequest implements CancelAddedMcpServerAddRequest {
  const _CancelAddedMcpServerAddRequest({required this.attemptId});
  factory _CancelAddedMcpServerAddRequest.fromJson(Map<String, dynamic> json) => _$CancelAddedMcpServerAddRequestFromJson(json);

@override final  String attemptId;


@override
Map<String, dynamic> toJson() {
  return _$CancelAddedMcpServerAddRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CancelAddedMcpServerAddRequest&&(identical(other.attemptId, attemptId) || other.attemptId == attemptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,attemptId);
}

@override
String toString() {
    return 'CancelAddedMcpServerAddRequest(attemptId: $attemptId)';
}


}





/// @nodoc
mixin _$RemoveAddedMcpServerRequest {

 String get serverId;

  /// Serializes this RemoveAddedMcpServerRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RemoveAddedMcpServerRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RemoveAddedMcpServerRequest&&(identical(other.serverId, _this.serverId) || other.serverId == _this.serverId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RemoveAddedMcpServerRequest;
  return Object.hash(runtimeType,_this.serverId);
}

@override
String toString() {
  final _this = this as RemoveAddedMcpServerRequest;
  return 'RemoveAddedMcpServerRequest(serverId: ${_this.serverId})';
}


}





/// @nodoc
@JsonSerializable()

class _RemoveAddedMcpServerRequest implements RemoveAddedMcpServerRequest {
  const _RemoveAddedMcpServerRequest({required this.serverId});
  factory _RemoveAddedMcpServerRequest.fromJson(Map<String, dynamic> json) => _$RemoveAddedMcpServerRequestFromJson(json);

@override final  String serverId;


@override
Map<String, dynamic> toJson() {
  return _$RemoveAddedMcpServerRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RemoveAddedMcpServerRequest&&(identical(other.serverId, serverId) || other.serverId == serverId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,serverId);
}

@override
String toString() {
    return 'RemoveAddedMcpServerRequest(serverId: $serverId)';
}


}





/// @nodoc
mixin _$StartAddedMcpSignInRequest {

/// The app's own id for this sign-in, which the other two requests name.
 String get attemptId; AddedMcpSignInTarget get target;

  /// Serializes this StartAddedMcpSignInRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StartAddedMcpSignInRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartAddedMcpSignInRequest&&(identical(other.attemptId, _this.attemptId) || other.attemptId == _this.attemptId)&&(identical(other.target, _this.target) || other.target == _this.target));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StartAddedMcpSignInRequest;
  return Object.hash(runtimeType,_this.attemptId,_this.target);
}

@override
String toString() {
  final _this = this as StartAddedMcpSignInRequest;
  return 'StartAddedMcpSignInRequest(attemptId: ${_this.attemptId}, target: ${_this.target})';
}


}





/// @nodoc
@JsonSerializable()

class _StartAddedMcpSignInRequest implements StartAddedMcpSignInRequest {
  const _StartAddedMcpSignInRequest({required this.attemptId, required this.target});
  factory _StartAddedMcpSignInRequest.fromJson(Map<String, dynamic> json) => _$StartAddedMcpSignInRequestFromJson(json);

/// The app's own id for this sign-in, which the other two requests name.
@override final  String attemptId;
@override final  AddedMcpSignInTarget target;


@override
Map<String, dynamic> toJson() {
  return _$StartAddedMcpSignInRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StartAddedMcpSignInRequest&&(identical(other.attemptId, attemptId) || other.attemptId == attemptId)&&(identical(other.target, target) || other.target == target));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,attemptId,target);
}

@override
String toString() {
    return 'StartAddedMcpSignInRequest(attemptId: $attemptId, target: $target)';
}


}




AddedMcpSignInTarget _$AddedMcpSignInTargetFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'newServer':
          return AddedMcpSignInNewServer.fromJson(
            json
          );
                case 'addedServer':
          return AddedMcpSignInAddedServer.fromJson(
            json
          );
                case 'setupRequest':
          return AddedMcpSignInSetupRequest.fromJson(
            json
          );
        
          default:
            return AddedMcpSignInTargetUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$AddedMcpSignInTarget {



  /// Serializes this AddedMcpSignInTarget to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddedMcpSignInTarget);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AddedMcpSignInTarget()';
}


}





/// @nodoc
@JsonSerializable()

class AddedMcpSignInTargetUnknown implements AddedMcpSignInTarget {
  const AddedMcpSignInTargetUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory AddedMcpSignInTargetUnknown.fromJson(Map<String, dynamic> json) => _$AddedMcpSignInTargetUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AddedMcpSignInTargetUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddedMcpSignInTargetUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AddedMcpSignInTarget.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class AddedMcpSignInNewServer implements AddedMcpSignInTarget {
  const AddedMcpSignInNewServer({required this.profileId, required this.name, required this.address,  String? $type}): $type = $type ?? 'newServer';
  factory AddedMcpSignInNewServer.fromJson(Map<String, dynamic> json) => _$AddedMcpSignInNewServerFromJson(json);

 final  String profileId;
 final  String name;
 final  String address;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AddedMcpSignInNewServerToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddedMcpSignInNewServer&&(identical(other.profileId, profileId) || other.profileId == profileId)&&(identical(other.name, name) || other.name == name)&&(identical(other.address, address) || other.address == address));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,profileId,name,address);
}

@override
String toString() {
    return 'AddedMcpSignInTarget.newServer(profileId: $profileId, name: $name, address: $address)';
}


}




/// @nodoc
@JsonSerializable()

class AddedMcpSignInAddedServer implements AddedMcpSignInTarget {
  const AddedMcpSignInAddedServer({required this.serverId,  String? $type}): $type = $type ?? 'addedServer';
  factory AddedMcpSignInAddedServer.fromJson(Map<String, dynamic> json) => _$AddedMcpSignInAddedServerFromJson(json);

 final  String serverId;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AddedMcpSignInAddedServerToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddedMcpSignInAddedServer&&(identical(other.serverId, serverId) || other.serverId == serverId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,serverId);
}

@override
String toString() {
    return 'AddedMcpSignInTarget.addedServer(serverId: $serverId)';
}


}




/// @nodoc
@JsonSerializable()

class AddedMcpSignInSetupRequest implements AddedMcpSignInTarget {
  const AddedMcpSignInSetupRequest({required this.todoId, required this.note,  String? $type}): $type = $type ?? 'setupRequest';
  factory AddedMcpSignInSetupRequest.fromJson(Map<String, dynamic> json) => _$AddedMcpSignInSetupRequestFromJson(json);

 final  String todoId;
 final  String? note;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AddedMcpSignInSetupRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AddedMcpSignInSetupRequest&&(identical(other.todoId, todoId) || other.todoId == todoId)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,todoId,note);
}

@override
String toString() {
    return 'AddedMcpSignInTarget.setupRequest(todoId: $todoId, note: $note)';
}


}




StartAddedMcpSignInResult _$StartAddedMcpSignInResultFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'started':
          return StartAddedMcpSignInStarted.fromJson(
            json
          );
                case 'notStarted':
          return StartAddedMcpSignInNotStarted.fromJson(
            json
          );
        
          default:
            return StartAddedMcpSignInUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$StartAddedMcpSignInResult {



  /// Serializes this StartAddedMcpSignInResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartAddedMcpSignInResult);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;



}





/// @nodoc
@JsonSerializable()

class StartAddedMcpSignInUnknown implements StartAddedMcpSignInResult {
  const StartAddedMcpSignInUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory StartAddedMcpSignInUnknown.fromJson(Map<String, dynamic> json) => _$StartAddedMcpSignInUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StartAddedMcpSignInUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartAddedMcpSignInUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;



}




/// @nodoc
@JsonSerializable()

class StartAddedMcpSignInStarted implements StartAddedMcpSignInResult {
  const StartAddedMcpSignInStarted({required this.serverHost, required this.authorizationUrl, required this.expectedCallbackUrl,  String? $type}): $type = $type ?? 'started';
  factory StartAddedMcpSignInStarted.fromJson(Map<String, dynamic> json) => _$StartAddedMcpSignInStartedFromJson(json);

 final  String serverHost;
 final  String authorizationUrl;
 final  String expectedCallbackUrl;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StartAddedMcpSignInStartedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartAddedMcpSignInStarted&&(identical(other.serverHost, serverHost) || other.serverHost == serverHost)&&(identical(other.authorizationUrl, authorizationUrl) || other.authorizationUrl == authorizationUrl)&&(identical(other.expectedCallbackUrl, expectedCallbackUrl) || other.expectedCallbackUrl == expectedCallbackUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,serverHost,authorizationUrl,expectedCallbackUrl);
}



}




/// @nodoc
@JsonSerializable()

class StartAddedMcpSignInNotStarted implements StartAddedMcpSignInResult {
  const StartAddedMcpSignInNotStarted({@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) required this.problem,  String? $type}): $type = $type ?? 'notStarted';
  factory StartAddedMcpSignInNotStarted.fromJson(Map<String, dynamic> json) => _$StartAddedMcpSignInNotStartedFromJson(json);

@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) final  AddedMcpServerProblem problem;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StartAddedMcpSignInNotStartedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartAddedMcpSignInNotStarted&&(identical(other.problem, problem) || other.problem == problem));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,problem);
}



}





/// @nodoc
mixin _$FinishAddedMcpSignInRequest {

 String get attemptId; String get callbackUrl;

  /// Serializes this FinishAddedMcpSignInRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FinishAddedMcpSignInRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FinishAddedMcpSignInRequest&&(identical(other.attemptId, _this.attemptId) || other.attemptId == _this.attemptId)&&(identical(other.callbackUrl, _this.callbackUrl) || other.callbackUrl == _this.callbackUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FinishAddedMcpSignInRequest;
  return Object.hash(runtimeType,_this.attemptId,_this.callbackUrl);
}



}





/// @nodoc
@JsonSerializable()

class _FinishAddedMcpSignInRequest implements FinishAddedMcpSignInRequest {
  const _FinishAddedMcpSignInRequest({required this.attemptId, required this.callbackUrl});
  factory _FinishAddedMcpSignInRequest.fromJson(Map<String, dynamic> json) => _$FinishAddedMcpSignInRequestFromJson(json);

@override final  String attemptId;
@override final  String callbackUrl;


@override
Map<String, dynamic> toJson() {
  return _$FinishAddedMcpSignInRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FinishAddedMcpSignInRequest&&(identical(other.attemptId, attemptId) || other.attemptId == attemptId)&&(identical(other.callbackUrl, callbackUrl) || other.callbackUrl == callbackUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,attemptId,callbackUrl);
}



}




FinishAddedMcpSignInResult _$FinishAddedMcpSignInResultFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'signedIn':
          return FinishAddedMcpSignInSignedIn.fromJson(
            json
          );
                case 'notSignedIn':
          return FinishAddedMcpSignInNotSignedIn.fromJson(
            json
          );
        
          default:
            return FinishAddedMcpSignInUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$FinishAddedMcpSignInResult {



  /// Serializes this FinishAddedMcpSignInResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FinishAddedMcpSignInResult);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FinishAddedMcpSignInResult()';
}


}





/// @nodoc
@JsonSerializable()

class FinishAddedMcpSignInUnknown implements FinishAddedMcpSignInResult {
  const FinishAddedMcpSignInUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory FinishAddedMcpSignInUnknown.fromJson(Map<String, dynamic> json) => _$FinishAddedMcpSignInUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FinishAddedMcpSignInUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FinishAddedMcpSignInUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FinishAddedMcpSignInResult.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class FinishAddedMcpSignInSignedIn implements FinishAddedMcpSignInResult {
  const FinishAddedMcpSignInSignedIn({required this.server,  String? $type}): $type = $type ?? 'signedIn';
  factory FinishAddedMcpSignInSignedIn.fromJson(Map<String, dynamic> json) => _$FinishAddedMcpSignInSignedInFromJson(json);

 final  AddedMcpServerSummary server;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FinishAddedMcpSignInSignedInToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FinishAddedMcpSignInSignedIn&&(identical(other.server, server) || other.server == server));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,server);
}

@override
String toString() {
    return 'FinishAddedMcpSignInResult.signedIn(server: $server)';
}


}




/// @nodoc
@JsonSerializable()

class FinishAddedMcpSignInNotSignedIn implements FinishAddedMcpSignInResult {
  const FinishAddedMcpSignInNotSignedIn({@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) required this.problem,  String? $type}): $type = $type ?? 'notSignedIn';
  factory FinishAddedMcpSignInNotSignedIn.fromJson(Map<String, dynamic> json) => _$FinishAddedMcpSignInNotSignedInFromJson(json);

@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) final  AddedMcpServerProblem problem;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$FinishAddedMcpSignInNotSignedInToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FinishAddedMcpSignInNotSignedIn&&(identical(other.problem, problem) || other.problem == problem));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,problem);
}

@override
String toString() {
    return 'FinishAddedMcpSignInResult.notSignedIn(problem: $problem)';
}


}





/// @nodoc
mixin _$CancelAddedMcpSignInRequest {

 String get attemptId;

  /// Serializes this CancelAddedMcpSignInRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CancelAddedMcpSignInRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CancelAddedMcpSignInRequest&&(identical(other.attemptId, _this.attemptId) || other.attemptId == _this.attemptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CancelAddedMcpSignInRequest;
  return Object.hash(runtimeType,_this.attemptId);
}

@override
String toString() {
  final _this = this as CancelAddedMcpSignInRequest;
  return 'CancelAddedMcpSignInRequest(attemptId: ${_this.attemptId})';
}


}





/// @nodoc
@JsonSerializable()

class _CancelAddedMcpSignInRequest implements CancelAddedMcpSignInRequest {
  const _CancelAddedMcpSignInRequest({required this.attemptId});
  factory _CancelAddedMcpSignInRequest.fromJson(Map<String, dynamic> json) => _$CancelAddedMcpSignInRequestFromJson(json);

@override final  String attemptId;


@override
Map<String, dynamic> toJson() {
  return _$CancelAddedMcpSignInRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CancelAddedMcpSignInRequest&&(identical(other.attemptId, attemptId) || other.attemptId == attemptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,attemptId);
}

@override
String toString() {
    return 'CancelAddedMcpSignInRequest(attemptId: $attemptId)';
}


}




// dart format on
