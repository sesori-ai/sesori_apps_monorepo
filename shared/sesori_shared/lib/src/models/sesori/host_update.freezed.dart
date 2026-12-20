// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'host_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
HostUpdateStatus _$HostUpdateStatusFromJson(
  Map<String, dynamic> json
) {
        switch (json['status']) {
                  case 'idle':
          return HostUpdateIdle.fromJson(
            json
          );
                case 'checking':
          return HostUpdateChecking.fromJson(
            json
          );
                case 'up_to_date':
          return HostUpdateUpToDate.fromJson(
            json
          );
                case 'installed':
          return HostUpdateInstalled.fromJson(
            json
          );
                case 'system_managed':
          return HostUpdateSystemManaged.fromJson(
            json
          );
                case 'cannot_update':
          return HostUpdateCannotUpdate.fromJson(
            json
          );
                case 'needs_action_on_computer':
          return HostUpdateNeedsActionOnComputer.fromJson(
            json
          );
                case 'failed':
          return HostUpdateFailed.fromJson(
            json
          );
        
          default:
            return HostUpdateUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$HostUpdateStatus {



  /// Serializes this HostUpdateStatus to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateStatus);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateStatus()';
}


}

/// @nodoc
class $HostUpdateStatusCopyWith<$Res>  {
$HostUpdateStatusCopyWith(HostUpdateStatus _, $Res Function(HostUpdateStatus) __);
}



/// @nodoc
@JsonSerializable()

class HostUpdateIdle implements HostUpdateStatus {
  const HostUpdateIdle({ String? $type}): $type = $type ?? 'idle';
  factory HostUpdateIdle.fromJson(Map<String, dynamic> json) => _$HostUpdateIdleFromJson(json);



@JsonKey(name: 'status')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HostUpdateIdleToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateIdle);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateStatus.idle()';
}


}




/// @nodoc
@JsonSerializable()

class HostUpdateChecking implements HostUpdateStatus {
  const HostUpdateChecking({ String? $type}): $type = $type ?? 'checking';
  factory HostUpdateChecking.fromJson(Map<String, dynamic> json) => _$HostUpdateCheckingFromJson(json);



@JsonKey(name: 'status')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HostUpdateCheckingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateChecking);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateStatus.checking()';
}


}




/// @nodoc
@JsonSerializable()

class HostUpdateUpToDate implements HostUpdateStatus {
  const HostUpdateUpToDate({ String? $type}): $type = $type ?? 'up_to_date';
  factory HostUpdateUpToDate.fromJson(Map<String, dynamic> json) => _$HostUpdateUpToDateFromJson(json);



@JsonKey(name: 'status')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HostUpdateUpToDateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateUpToDate);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateStatus.upToDate()';
}


}




/// @nodoc
@JsonSerializable()

class HostUpdateInstalled implements HostUpdateStatus {
  const HostUpdateInstalled({required this.version, this.restartable = false,  String? $type}): $type = $type ?? 'installed';
  factory HostUpdateInstalled.fromJson(Map<String, dynamic> json) => _$HostUpdateInstalledFromJson(json);

 final  String version;
@JsonKey() final  bool restartable;

@JsonKey(name: 'status')
final String $type;


/// Create a copy of HostUpdateStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostUpdateInstalledCopyWith<HostUpdateInstalled> get copyWith => _$HostUpdateInstalledCopyWithImpl<HostUpdateInstalled>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HostUpdateInstalledToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateInstalled&&(identical(other.version, version) || other.version == version)&&(identical(other.restartable, restartable) || other.restartable == restartable));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,version,restartable);
}

@override
String toString() {
    return 'HostUpdateStatus.installed(version: $version, restartable: $restartable)';
}


}

/// @nodoc
abstract mixin class $HostUpdateInstalledCopyWith<$Res> implements $HostUpdateStatusCopyWith<$Res> {
  factory $HostUpdateInstalledCopyWith(HostUpdateInstalled value, $Res Function(HostUpdateInstalled) _then) = _$HostUpdateInstalledCopyWithImpl;
@useResult
$Res call({
 String version, bool restartable
});




}
/// @nodoc
class _$HostUpdateInstalledCopyWithImpl<$Res>
    implements $HostUpdateInstalledCopyWith<$Res> {
  _$HostUpdateInstalledCopyWithImpl(this._self, this._then);

  final HostUpdateInstalled _self;
  final $Res Function(HostUpdateInstalled) _then;

/// Create a copy of HostUpdateStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? version = null,Object? restartable = null,}) {
  return _then(HostUpdateInstalled(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,restartable: null == restartable ? _self.restartable : restartable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
@JsonSerializable()

class HostUpdateSystemManaged implements HostUpdateStatus {
  const HostUpdateSystemManaged({ String? $type}): $type = $type ?? 'system_managed';
  factory HostUpdateSystemManaged.fromJson(Map<String, dynamic> json) => _$HostUpdateSystemManagedFromJson(json);



@JsonKey(name: 'status')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HostUpdateSystemManagedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateSystemManaged);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateStatus.systemManaged()';
}


}




/// @nodoc
@JsonSerializable()

class HostUpdateCannotUpdate implements HostUpdateStatus {
  const HostUpdateCannotUpdate({@JsonKey(unknownEnumValue: HostUpdateBlocker.unknown) required this.reason,  String? $type}): $type = $type ?? 'cannot_update';
  factory HostUpdateCannotUpdate.fromJson(Map<String, dynamic> json) => _$HostUpdateCannotUpdateFromJson(json);

@JsonKey(unknownEnumValue: HostUpdateBlocker.unknown) final  HostUpdateBlocker reason;

@JsonKey(name: 'status')
final String $type;


/// Create a copy of HostUpdateStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostUpdateCannotUpdateCopyWith<HostUpdateCannotUpdate> get copyWith => _$HostUpdateCannotUpdateCopyWithImpl<HostUpdateCannotUpdate>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HostUpdateCannotUpdateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateCannotUpdate&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'HostUpdateStatus.cannotUpdate(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $HostUpdateCannotUpdateCopyWith<$Res> implements $HostUpdateStatusCopyWith<$Res> {
  factory $HostUpdateCannotUpdateCopyWith(HostUpdateCannotUpdate value, $Res Function(HostUpdateCannotUpdate) _then) = _$HostUpdateCannotUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: HostUpdateBlocker.unknown) HostUpdateBlocker reason
});




}
/// @nodoc
class _$HostUpdateCannotUpdateCopyWithImpl<$Res>
    implements $HostUpdateCannotUpdateCopyWith<$Res> {
  _$HostUpdateCannotUpdateCopyWithImpl(this._self, this._then);

  final HostUpdateCannotUpdate _self;
  final $Res Function(HostUpdateCannotUpdate) _then;

/// Create a copy of HostUpdateStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(HostUpdateCannotUpdate(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as HostUpdateBlocker,
  ));
}


}

/// @nodoc
@JsonSerializable()

class HostUpdateNeedsActionOnComputer implements HostUpdateStatus {
  const HostUpdateNeedsActionOnComputer({ String? $type}): $type = $type ?? 'needs_action_on_computer';
  factory HostUpdateNeedsActionOnComputer.fromJson(Map<String, dynamic> json) => _$HostUpdateNeedsActionOnComputerFromJson(json);



@JsonKey(name: 'status')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HostUpdateNeedsActionOnComputerToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateNeedsActionOnComputer);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateStatus.needsActionOnComputer()';
}


}




/// @nodoc
@JsonSerializable()

class HostUpdateFailed implements HostUpdateStatus {
  const HostUpdateFailed({required this.detail,  String? $type}): $type = $type ?? 'failed';
  factory HostUpdateFailed.fromJson(Map<String, dynamic> json) => _$HostUpdateFailedFromJson(json);

 final  String detail;

@JsonKey(name: 'status')
final String $type;


/// Create a copy of HostUpdateStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostUpdateFailedCopyWith<HostUpdateFailed> get copyWith => _$HostUpdateFailedCopyWithImpl<HostUpdateFailed>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HostUpdateFailedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateFailed&&(identical(other.detail, detail) || other.detail == detail));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,detail);
}

@override
String toString() {
    return 'HostUpdateStatus.failed(detail: $detail)';
}


}

/// @nodoc
abstract mixin class $HostUpdateFailedCopyWith<$Res> implements $HostUpdateStatusCopyWith<$Res> {
  factory $HostUpdateFailedCopyWith(HostUpdateFailed value, $Res Function(HostUpdateFailed) _then) = _$HostUpdateFailedCopyWithImpl;
@useResult
$Res call({
 String detail
});




}
/// @nodoc
class _$HostUpdateFailedCopyWithImpl<$Res>
    implements $HostUpdateFailedCopyWith<$Res> {
  _$HostUpdateFailedCopyWithImpl(this._self, this._then);

  final HostUpdateFailed _self;
  final $Res Function(HostUpdateFailed) _then;

/// Create a copy of HostUpdateStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? detail = null,}) {
  return _then(HostUpdateFailed(
detail: null == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class HostUpdateUnknown implements HostUpdateStatus {
  const HostUpdateUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory HostUpdateUnknown.fromJson(Map<String, dynamic> json) => _$HostUpdateUnknownFromJson(json);



@JsonKey(name: 'status')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HostUpdateUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HostUpdateUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'HostUpdateStatus.unknown()';
}


}




// dart format on
