// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'agent_outage.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
AgentOutage _$AgentOutageFromJson(
  Map<String, dynamic> json
) {
        switch (json['runtimeType']) {
                  case 'usedUp':
          return AgentOutageUsedUp.fromJson(
            json
          );
                case 'failed':
          return AgentOutageFailed.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'runtimeType',
  'AgentOutage',
  'Invalid union type "${json['runtimeType']}"!'
);
        }
      
}

/// @nodoc
mixin _$AgentOutage {

 String get pluginId; String? get accountId; bool get told;
/// Create a copy of AgentOutage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentOutageCopyWith<AgentOutage> get copyWith => _$AgentOutageCopyWithImpl<AgentOutage>(this as AgentOutage, _$identity);

  /// Serializes this AgentOutage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AgentOutage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentOutage&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.told, _this.told) || other.told == _this.told));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AgentOutage;
  return Object.hash(runtimeType,_this.pluginId,_this.accountId,_this.told);
}

@override
String toString() {
  final _this = this as AgentOutage;
  return 'AgentOutage(pluginId: ${_this.pluginId}, accountId: ${_this.accountId}, told: ${_this.told})';
}


}

/// @nodoc
abstract mixin class $AgentOutageCopyWith<$Res>  {
  factory $AgentOutageCopyWith(AgentOutage value, $Res Function(AgentOutage) _then) = _$AgentOutageCopyWithImpl;
@useResult
$Res call({
 String pluginId, String? accountId, bool told
});




}
/// @nodoc
class _$AgentOutageCopyWithImpl<$Res>
    implements $AgentOutageCopyWith<$Res> {
  _$AgentOutageCopyWithImpl(this._self, this._then);

  final AgentOutage _self;
  final $Res Function(AgentOutage) _then;

/// Create a copy of AgentOutage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pluginId = null,Object? accountId = freezed,Object? told = null,}) {
  return _then(_self.copyWith(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,told: null == told ? _self.told : told // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class AgentOutageUsedUp implements AgentOutage {
  const AgentOutageUsedUp({required this.pluginId, required this.accountId, required this.resetAt, required this.told,  String? $type}): $type = $type ?? 'usedUp';
  factory AgentOutageUsedUp.fromJson(Map<String, dynamic> json) => _$AgentOutageUsedUpFromJson(json);

@override final  String pluginId;
@override final  String? accountId;
 final  DateTime? resetAt;
@override final  bool told;

@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of AgentOutage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentOutageUsedUpCopyWith<AgentOutageUsedUp> get copyWith => _$AgentOutageUsedUpCopyWithImpl<AgentOutageUsedUp>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AgentOutageUsedUpToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentOutageUsedUp&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.resetAt, resetAt) || other.resetAt == resetAt)&&(identical(other.told, told) || other.told == told));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,accountId,resetAt,told);
}

@override
String toString() {
    return 'AgentOutage.usedUp(pluginId: $pluginId, accountId: $accountId, resetAt: $resetAt, told: $told)';
}


}

/// @nodoc
abstract mixin class $AgentOutageUsedUpCopyWith<$Res> implements $AgentOutageCopyWith<$Res> {
  factory $AgentOutageUsedUpCopyWith(AgentOutageUsedUp value, $Res Function(AgentOutageUsedUp) _then) = _$AgentOutageUsedUpCopyWithImpl;
@override @useResult
$Res call({
 String pluginId, String? accountId, DateTime? resetAt, bool told
});




}
/// @nodoc
class _$AgentOutageUsedUpCopyWithImpl<$Res>
    implements $AgentOutageUsedUpCopyWith<$Res> {
  _$AgentOutageUsedUpCopyWithImpl(this._self, this._then);

  final AgentOutageUsedUp _self;
  final $Res Function(AgentOutageUsedUp) _then;

/// Create a copy of AgentOutage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? accountId = freezed,Object? resetAt = freezed,Object? told = null,}) {
  return _then(AgentOutageUsedUp(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,resetAt: freezed == resetAt ? _self.resetAt : resetAt // ignore: cast_nullable_to_non_nullable
as DateTime?,told: null == told ? _self.told : told // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable()

class AgentOutageFailed implements AgentOutage {
  const AgentOutageFailed({required this.pluginId, required this.accountId, required this.told,  String? $type}): $type = $type ?? 'failed';
  factory AgentOutageFailed.fromJson(Map<String, dynamic> json) => _$AgentOutageFailedFromJson(json);

@override final  String pluginId;
@override final  String? accountId;
@override final  bool told;

@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of AgentOutage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentOutageFailedCopyWith<AgentOutageFailed> get copyWith => _$AgentOutageFailedCopyWithImpl<AgentOutageFailed>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AgentOutageFailedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentOutageFailed&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.told, told) || other.told == told));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,accountId,told);
}

@override
String toString() {
    return 'AgentOutage.failed(pluginId: $pluginId, accountId: $accountId, told: $told)';
}


}

/// @nodoc
abstract mixin class $AgentOutageFailedCopyWith<$Res> implements $AgentOutageCopyWith<$Res> {
  factory $AgentOutageFailedCopyWith(AgentOutageFailed value, $Res Function(AgentOutageFailed) _then) = _$AgentOutageFailedCopyWithImpl;
@override @useResult
$Res call({
 String pluginId, String? accountId, bool told
});




}
/// @nodoc
class _$AgentOutageFailedCopyWithImpl<$Res>
    implements $AgentOutageFailedCopyWith<$Res> {
  _$AgentOutageFailedCopyWithImpl(this._self, this._then);

  final AgentOutageFailed _self;
  final $Res Function(AgentOutageFailed) _then;

/// Create a copy of AgentOutage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? accountId = freezed,Object? told = null,}) {
  return _then(AgentOutageFailed(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,told: null == told ? _self.told : told // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
