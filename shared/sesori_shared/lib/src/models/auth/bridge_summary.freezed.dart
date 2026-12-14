// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bridge_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BridgeSummary {

 String get id;/// The display name: the user's nickname when set, otherwise [hostname].
 String get name;/// The name the computer registered with.
 String get hostname;@JsonKey(unknownEnumValue: BridgePlatform.unknown) BridgePlatform get platform; BridgeRegistrationStatus get status; DateTime get addedAt; DateTime? get lastSeenAt;/// How the bridge was installed, which decides how the user starts it.
/// Null when unknown: the bridge registered before kind existed, the
/// server predates the field, or it reports a kind this client does not
/// know yet.
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BridgeKind? get kind;/// The bridge's Ed25519 identity public key (standard base64 of the raw 32
/// bytes) from the auth server's key directory. Null when the bridge has
/// not registered one yet, or the server predates the key directory.
 String? get identityKey;/// Whether an app may accept an unsigned legacy `ready` from this bridge.
/// The server sets it only for a keyless record created before the key
/// directory existed, and it only ever goes from true to false.
 bool get legacyHandshakeAllowed;
/// Create a copy of BridgeSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeSummaryCopyWith<BridgeSummary> get copyWith => _$BridgeSummaryCopyWithImpl<BridgeSummary>(this as BridgeSummary, _$identity);

  /// Serializes this BridgeSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BridgeSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.hostname, _this.hostname) || other.hostname == _this.hostname)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.addedAt, _this.addedAt) || other.addedAt == _this.addedAt)&&(identical(other.lastSeenAt, _this.lastSeenAt) || other.lastSeenAt == _this.lastSeenAt)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.identityKey, _this.identityKey) || other.identityKey == _this.identityKey)&&(identical(other.legacyHandshakeAllowed, _this.legacyHandshakeAllowed) || other.legacyHandshakeAllowed == _this.legacyHandshakeAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BridgeSummary;
  return Object.hash(runtimeType,_this.id,_this.name,_this.hostname,_this.platform,_this.status,_this.addedAt,_this.lastSeenAt,_this.kind,_this.identityKey,_this.legacyHandshakeAllowed);
}

@override
String toString() {
  final _this = this as BridgeSummary;
  return 'BridgeSummary(id: ${_this.id}, name: ${_this.name}, hostname: ${_this.hostname}, platform: ${_this.platform}, status: ${_this.status}, addedAt: ${_this.addedAt}, lastSeenAt: ${_this.lastSeenAt}, kind: ${_this.kind}, identityKey: ${_this.identityKey}, legacyHandshakeAllowed: ${_this.legacyHandshakeAllowed})';
}


}

/// @nodoc
abstract mixin class $BridgeSummaryCopyWith<$Res>  {
  factory $BridgeSummaryCopyWith(BridgeSummary value, $Res Function(BridgeSummary) _then) = _$BridgeSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String hostname,@JsonKey(unknownEnumValue: BridgePlatform.unknown) BridgePlatform platform, BridgeRegistrationStatus status, DateTime addedAt, DateTime? lastSeenAt,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BridgeKind? kind, String? identityKey, bool legacyHandshakeAllowed
});




}
/// @nodoc
class _$BridgeSummaryCopyWithImpl<$Res>
    implements $BridgeSummaryCopyWith<$Res> {
  _$BridgeSummaryCopyWithImpl(this._self, this._then);

  final BridgeSummary _self;
  final $Res Function(BridgeSummary) _then;

/// Create a copy of BridgeSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? hostname = null,Object? platform = null,Object? status = null,Object? addedAt = null,Object? lastSeenAt = freezed,Object? kind = freezed,Object? identityKey = freezed,Object? legacyHandshakeAllowed = null,}) {
  return _then(BridgeSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hostname: null == hostname ? _self.hostname : hostname // ignore: cast_nullable_to_non_nullable
as String,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as BridgePlatform,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BridgeRegistrationStatus,addedAt: null == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastSeenAt: freezed == lastSeenAt ? _self.lastSeenAt : lastSeenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as BridgeKind?,identityKey: freezed == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String?,legacyHandshakeAllowed: null == legacyHandshakeAllowed ? _self.legacyHandshakeAllowed : legacyHandshakeAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _BridgeSummary implements BridgeSummary {
  const _BridgeSummary({required this.id, required this.name, required this.hostname, @JsonKey(unknownEnumValue: BridgePlatform.unknown) required this.platform, required this.status, required this.addedAt, required this.lastSeenAt, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) required this.kind, required this.identityKey, this.legacyHandshakeAllowed = true});
  factory _BridgeSummary.fromJson(Map<String, dynamic> json) => _$BridgeSummaryFromJson(json);

@override final  String id;
/// The display name: the user's nickname when set, otherwise [hostname].
@override final  String name;
/// The name the computer registered with.
@override final  String hostname;
@override@JsonKey(unknownEnumValue: BridgePlatform.unknown) final  BridgePlatform platform;
@override final  BridgeRegistrationStatus status;
@override final  DateTime addedAt;
@override final  DateTime? lastSeenAt;
/// How the bridge was installed, which decides how the user starts it.
/// Null when unknown: the bridge registered before kind existed, the
/// server predates the field, or it reports a kind this client does not
/// know yet.
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  BridgeKind? kind;
/// The bridge's Ed25519 identity public key (standard base64 of the raw 32
/// bytes) from the auth server's key directory. Null when the bridge has
/// not registered one yet, or the server predates the key directory.
@override final  String? identityKey;
/// Whether an app may accept an unsigned legacy `ready` from this bridge.
/// The server sets it only for a keyless record created before the key
/// directory existed, and it only ever goes from true to false.
@override@JsonKey() final  bool legacyHandshakeAllowed;

/// Create a copy of BridgeSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BridgeSummaryCopyWith<_BridgeSummary> get copyWith => __$BridgeSummaryCopyWithImpl<_BridgeSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BridgeSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BridgeSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.hostname, hostname) || other.hostname == hostname)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.status, status) || other.status == status)&&(identical(other.addedAt, addedAt) || other.addedAt == addedAt)&&(identical(other.lastSeenAt, lastSeenAt) || other.lastSeenAt == lastSeenAt)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.identityKey, identityKey) || other.identityKey == identityKey)&&(identical(other.legacyHandshakeAllowed, legacyHandshakeAllowed) || other.legacyHandshakeAllowed == legacyHandshakeAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,hostname,platform,status,addedAt,lastSeenAt,kind,identityKey,legacyHandshakeAllowed);
}

@override
String toString() {
    return 'BridgeSummary(id: $id, name: $name, hostname: $hostname, platform: $platform, status: $status, addedAt: $addedAt, lastSeenAt: $lastSeenAt, kind: $kind, identityKey: $identityKey, legacyHandshakeAllowed: $legacyHandshakeAllowed)';
}


}

/// @nodoc
abstract mixin class _$BridgeSummaryCopyWith<$Res> implements $BridgeSummaryCopyWith<$Res> {
  factory _$BridgeSummaryCopyWith(_BridgeSummary value, $Res Function(_BridgeSummary) _then) = __$BridgeSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String hostname,@JsonKey(unknownEnumValue: BridgePlatform.unknown) BridgePlatform platform, BridgeRegistrationStatus status, DateTime addedAt, DateTime? lastSeenAt,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BridgeKind? kind, String? identityKey, bool legacyHandshakeAllowed
});




}
/// @nodoc
class __$BridgeSummaryCopyWithImpl<$Res>
    implements _$BridgeSummaryCopyWith<$Res> {
  __$BridgeSummaryCopyWithImpl(this._self, this._then);

  final _BridgeSummary _self;
  final $Res Function(_BridgeSummary) _then;

/// Create a copy of BridgeSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? hostname = null,Object? platform = null,Object? status = null,Object? addedAt = null,Object? lastSeenAt = freezed,Object? kind = freezed,Object? identityKey = freezed,Object? legacyHandshakeAllowed = null,}) {
  return _then(_BridgeSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hostname: null == hostname ? _self.hostname : hostname // ignore: cast_nullable_to_non_nullable
as String,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as BridgePlatform,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BridgeRegistrationStatus,addedAt: null == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastSeenAt: freezed == lastSeenAt ? _self.lastSeenAt : lastSeenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as BridgeKind?,identityKey: freezed == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String?,legacyHandshakeAllowed: null == legacyHandshakeAllowed ? _self.legacyHandshakeAllowed : legacyHandshakeAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
