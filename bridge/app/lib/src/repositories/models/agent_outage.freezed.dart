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



  /// Serializes this AgentOutage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentOutage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentOutage()';
}


}

/// @nodoc
class $AgentOutageCopyWith<$Res>  {
$AgentOutageCopyWith(AgentOutage _, $Res Function(AgentOutage) __);
}



/// @nodoc
@JsonSerializable()

class AgentOutageUsedUp implements AgentOutage {
  const AgentOutageUsedUp({required this.resetAt, required this.limitedModel,  String? $type}): $type = $type ?? 'usedUp';
  factory AgentOutageUsedUp.fromJson(Map<String, dynamic> json) => _$AgentOutageUsedUpFromJson(json);

 final  DateTime? resetAt;
 final  String? limitedModel;

@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of AgentOutage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentOutageUsedUpCopyWith<AgentOutageUsedUp> get copyWith => _$AgentOutageUsedUpCopyWithImpl<AgentOutageUsedUp>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AgentOutageUsedUpToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentOutageUsedUp&&(identical(other.resetAt, resetAt) || other.resetAt == resetAt)&&(identical(other.limitedModel, limitedModel) || other.limitedModel == limitedModel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,resetAt,limitedModel);
}

@override
String toString() {
    return 'AgentOutage.usedUp(resetAt: $resetAt, limitedModel: $limitedModel)';
}


}

/// @nodoc
abstract mixin class $AgentOutageUsedUpCopyWith<$Res> implements $AgentOutageCopyWith<$Res> {
  factory $AgentOutageUsedUpCopyWith(AgentOutageUsedUp value, $Res Function(AgentOutageUsedUp) _then) = _$AgentOutageUsedUpCopyWithImpl;
@useResult
$Res call({
 DateTime? resetAt, String? limitedModel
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
@pragma('vm:prefer-inline') $Res call({Object? resetAt = freezed,Object? limitedModel = freezed,}) {
  return _then(AgentOutageUsedUp(
resetAt: freezed == resetAt ? _self.resetAt : resetAt // ignore: cast_nullable_to_non_nullable
as DateTime?,limitedModel: freezed == limitedModel ? _self.limitedModel : limitedModel // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class AgentOutageFailed implements AgentOutage {
  const AgentOutageFailed({ String? $type}): $type = $type ?? 'failed';
  factory AgentOutageFailed.fromJson(Map<String, dynamic> json) => _$AgentOutageFailedFromJson(json);



@JsonKey(name: 'runtimeType')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$AgentOutageFailedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentOutageFailed);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentOutage.failed()';
}


}




// dart format on
