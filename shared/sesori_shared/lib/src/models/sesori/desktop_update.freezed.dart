// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'desktop_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DesktopUpdateVersion {

 String get version;/// The internal build number, shown beside [version] on internal builds.
 int? get internalBuildNumber;
/// Create a copy of DesktopUpdateVersion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<DesktopUpdateVersion> get copyWith => _$DesktopUpdateVersionCopyWithImpl<DesktopUpdateVersion>(this as DesktopUpdateVersion, _$identity);

  /// Serializes this DesktopUpdateVersion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DesktopUpdateVersion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopUpdateVersion&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.internalBuildNumber, _this.internalBuildNumber) || other.internalBuildNumber == _this.internalBuildNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DesktopUpdateVersion;
  return Object.hash(runtimeType,_this.version,_this.internalBuildNumber);
}

@override
String toString() {
  final _this = this as DesktopUpdateVersion;
  return 'DesktopUpdateVersion(version: ${_this.version}, internalBuildNumber: ${_this.internalBuildNumber})';
}


}

/// @nodoc
abstract mixin class $DesktopUpdateVersionCopyWith<$Res>  {
  factory $DesktopUpdateVersionCopyWith(DesktopUpdateVersion value, $Res Function(DesktopUpdateVersion) _then) = _$DesktopUpdateVersionCopyWithImpl;
@useResult
$Res call({
 String version, int? internalBuildNumber
});




}
/// @nodoc
class _$DesktopUpdateVersionCopyWithImpl<$Res>
    implements $DesktopUpdateVersionCopyWith<$Res> {
  _$DesktopUpdateVersionCopyWithImpl(this._self, this._then);

  final DesktopUpdateVersion _self;
  final $Res Function(DesktopUpdateVersion) _then;

/// Create a copy of DesktopUpdateVersion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? version = null,Object? internalBuildNumber = freezed,}) {
  return _then(DesktopUpdateVersion(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,internalBuildNumber: freezed == internalBuildNumber ? _self.internalBuildNumber : internalBuildNumber // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _DesktopUpdateVersion implements DesktopUpdateVersion {
  const _DesktopUpdateVersion({required this.version, required this.internalBuildNumber});
  factory _DesktopUpdateVersion.fromJson(Map<String, dynamic> json) => _$DesktopUpdateVersionFromJson(json);

@override final  String version;
/// The internal build number, shown beside [version] on internal builds.
@override final  int? internalBuildNumber;

/// Create a copy of DesktopUpdateVersion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DesktopUpdateVersionCopyWith<_DesktopUpdateVersion> get copyWith => __$DesktopUpdateVersionCopyWithImpl<_DesktopUpdateVersion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DesktopUpdateVersionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DesktopUpdateVersion&&(identical(other.version, version) || other.version == version)&&(identical(other.internalBuildNumber, internalBuildNumber) || other.internalBuildNumber == internalBuildNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,version,internalBuildNumber);
}

@override
String toString() {
    return 'DesktopUpdateVersion(version: $version, internalBuildNumber: $internalBuildNumber)';
}


}

/// @nodoc
abstract mixin class _$DesktopUpdateVersionCopyWith<$Res> implements $DesktopUpdateVersionCopyWith<$Res> {
  factory _$DesktopUpdateVersionCopyWith(_DesktopUpdateVersion value, $Res Function(_DesktopUpdateVersion) _then) = __$DesktopUpdateVersionCopyWithImpl;
@override @useResult
$Res call({
 String version, int? internalBuildNumber
});




}
/// @nodoc
class __$DesktopUpdateVersionCopyWithImpl<$Res>
    implements _$DesktopUpdateVersionCopyWith<$Res> {
  __$DesktopUpdateVersionCopyWithImpl(this._self, this._then);

  final _DesktopUpdateVersion _self;
  final $Res Function(_DesktopUpdateVersion) _then;

/// Create a copy of DesktopUpdateVersion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? version = null,Object? internalBuildNumber = freezed,}) {
  return _then(_DesktopUpdateVersion(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,internalBuildNumber: freezed == internalBuildNumber ? _self.internalBuildNumber : internalBuildNumber // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

DesktopUpdateOffer _$DesktopUpdateOfferFromJson(
  Map<String, dynamic> json
) {
        switch (json['status']) {
                  case 'ready':
          return DesktopUpdateOfferReady.fromJson(
            json
          );
                case 'restart_when_idle':
          return DesktopUpdateOfferRestartWhenIdle.fromJson(
            json
          );
        
          default:
            return DesktopUpdateOfferNone.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$DesktopUpdateOffer {



  /// Serializes this DesktopUpdateOffer to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopUpdateOffer);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopUpdateOffer()';
}


}

/// @nodoc
class $DesktopUpdateOfferCopyWith<$Res>  {
$DesktopUpdateOfferCopyWith(DesktopUpdateOffer _, $Res Function(DesktopUpdateOffer) __);
}



/// @nodoc
@JsonSerializable()

class DesktopUpdateOfferNone implements DesktopUpdateOffer {
  const DesktopUpdateOfferNone({ String? $type}): $type = $type ?? 'none';
  factory DesktopUpdateOfferNone.fromJson(Map<String, dynamic> json) => _$DesktopUpdateOfferNoneFromJson(json);



@JsonKey(name: 'status')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$DesktopUpdateOfferNoneToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopUpdateOfferNone);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DesktopUpdateOffer.none()';
}


}




/// @nodoc
@JsonSerializable()

class DesktopUpdateOfferReady implements DesktopUpdateOffer {
  const DesktopUpdateOfferReady({required this.update,  String? $type}): $type = $type ?? 'ready';
  factory DesktopUpdateOfferReady.fromJson(Map<String, dynamic> json) => _$DesktopUpdateOfferReadyFromJson(json);

 final  DesktopUpdateVersion update;

@JsonKey(name: 'status')
final String $type;


/// Create a copy of DesktopUpdateOffer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopUpdateOfferReadyCopyWith<DesktopUpdateOfferReady> get copyWith => _$DesktopUpdateOfferReadyCopyWithImpl<DesktopUpdateOfferReady>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DesktopUpdateOfferReadyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopUpdateOfferReady&&(identical(other.update, update) || other.update == update));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,update);
}

@override
String toString() {
    return 'DesktopUpdateOffer.ready(update: $update)';
}


}

/// @nodoc
abstract mixin class $DesktopUpdateOfferReadyCopyWith<$Res> implements $DesktopUpdateOfferCopyWith<$Res> {
  factory $DesktopUpdateOfferReadyCopyWith(DesktopUpdateOfferReady value, $Res Function(DesktopUpdateOfferReady) _then) = _$DesktopUpdateOfferReadyCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update
});


$DesktopUpdateVersionCopyWith<$Res> get update;

}
/// @nodoc
class _$DesktopUpdateOfferReadyCopyWithImpl<$Res>
    implements $DesktopUpdateOfferReadyCopyWith<$Res> {
  _$DesktopUpdateOfferReadyCopyWithImpl(this._self, this._then);

  final DesktopUpdateOfferReady _self;
  final $Res Function(DesktopUpdateOfferReady) _then;

/// Create a copy of DesktopUpdateOffer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,}) {
  return _then(DesktopUpdateOfferReady(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,
  ));
}

/// Create a copy of DesktopUpdateOffer
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<$Res> get update {
  
  return $DesktopUpdateVersionCopyWith<$Res>(_self.update, (value) {
    return _then(_self.copyWith(update: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class DesktopUpdateOfferRestartWhenIdle implements DesktopUpdateOffer {
  const DesktopUpdateOfferRestartWhenIdle({required this.update, required this.waitingFor,  String? $type}): $type = $type ?? 'restart_when_idle';
  factory DesktopUpdateOfferRestartWhenIdle.fromJson(Map<String, dynamic> json) => _$DesktopUpdateOfferRestartWhenIdleFromJson(json);

 final  DesktopUpdateVersion update;
 final  RestartWait? waitingFor;

@JsonKey(name: 'status')
final String $type;


/// Create a copy of DesktopUpdateOffer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DesktopUpdateOfferRestartWhenIdleCopyWith<DesktopUpdateOfferRestartWhenIdle> get copyWith => _$DesktopUpdateOfferRestartWhenIdleCopyWithImpl<DesktopUpdateOfferRestartWhenIdle>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DesktopUpdateOfferRestartWhenIdleToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DesktopUpdateOfferRestartWhenIdle&&(identical(other.update, update) || other.update == update)&&(identical(other.waitingFor, waitingFor) || other.waitingFor == waitingFor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,update,waitingFor);
}

@override
String toString() {
    return 'DesktopUpdateOffer.restartWhenIdle(update: $update, waitingFor: $waitingFor)';
}


}

/// @nodoc
abstract mixin class $DesktopUpdateOfferRestartWhenIdleCopyWith<$Res> implements $DesktopUpdateOfferCopyWith<$Res> {
  factory $DesktopUpdateOfferRestartWhenIdleCopyWith(DesktopUpdateOfferRestartWhenIdle value, $Res Function(DesktopUpdateOfferRestartWhenIdle) _then) = _$DesktopUpdateOfferRestartWhenIdleCopyWithImpl;
@useResult
$Res call({
 DesktopUpdateVersion update, RestartWait? waitingFor
});


$DesktopUpdateVersionCopyWith<$Res> get update;$RestartWaitCopyWith<$Res>? get waitingFor;

}
/// @nodoc
class _$DesktopUpdateOfferRestartWhenIdleCopyWithImpl<$Res>
    implements $DesktopUpdateOfferRestartWhenIdleCopyWith<$Res> {
  _$DesktopUpdateOfferRestartWhenIdleCopyWithImpl(this._self, this._then);

  final DesktopUpdateOfferRestartWhenIdle _self;
  final $Res Function(DesktopUpdateOfferRestartWhenIdle) _then;

/// Create a copy of DesktopUpdateOffer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,Object? waitingFor = freezed,}) {
  return _then(DesktopUpdateOfferRestartWhenIdle(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as DesktopUpdateVersion,waitingFor: freezed == waitingFor ? _self.waitingFor : waitingFor // ignore: cast_nullable_to_non_nullable
as RestartWait?,
  ));
}

/// Create a copy of DesktopUpdateOffer
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateVersionCopyWith<$Res> get update {
  
  return $DesktopUpdateVersionCopyWith<$Res>(_self.update, (value) {
    return _then(_self.copyWith(update: value));
  });
}/// Create a copy of DesktopUpdateOffer
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestartWaitCopyWith<$Res>? get waitingFor {
    if (_self.waitingFor == null) {
    return null;
  }

  return $RestartWaitCopyWith<$Res>(_self.waitingFor!, (value) {
    return _then(_self.copyWith(waitingFor: value));
  });
}
}


/// @nodoc
mixin _$RestartWait {

/// What the restart would stop now. Its secrets and agent turn don't hold
/// it up.
 RestartImpact get impact;/// The sessions in the middle of a turn that aren't Sesori's or an agent's,
/// so nobody goes on with them after the restart.
 int get sessionCount;/// The harnesses that can't tell about their commands and haven't been
/// quiet for 15 minutes yet.
 List<String> get quietPluginIds;/// True when a plugin's activity could not be read, so the snapshot may be
/// missing a running turn. The wait then depends on the read recovering,
/// not on any of the fields above, which can all be empty in this case.
 bool get activityUnavailable;
/// Create a copy of RestartWait
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestartWaitCopyWith<RestartWait> get copyWith => _$RestartWaitCopyWithImpl<RestartWait>(this as RestartWait, _$identity);

  /// Serializes this RestartWait to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RestartWait;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RestartWait&&(identical(other.impact, _this.impact) || other.impact == _this.impact)&&(identical(other.sessionCount, _this.sessionCount) || other.sessionCount == _this.sessionCount)&&const DeepCollectionEquality().equals(other.quietPluginIds, _this.quietPluginIds)&&(identical(other.activityUnavailable, _this.activityUnavailable) || other.activityUnavailable == _this.activityUnavailable));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RestartWait;
  return Object.hash(runtimeType,_this.impact,_this.sessionCount,const DeepCollectionEquality().hash(_this.quietPluginIds),_this.activityUnavailable);
}

@override
String toString() {
  final _this = this as RestartWait;
  return 'RestartWait(impact: ${_this.impact}, sessionCount: ${_this.sessionCount}, quietPluginIds: ${_this.quietPluginIds}, activityUnavailable: ${_this.activityUnavailable})';
}


}

/// @nodoc
abstract mixin class $RestartWaitCopyWith<$Res>  {
  factory $RestartWaitCopyWith(RestartWait value, $Res Function(RestartWait) _then) = _$RestartWaitCopyWithImpl;
@useResult
$Res call({
 RestartImpact impact, int sessionCount, List<String> quietPluginIds, bool activityUnavailable
});


$RestartImpactCopyWith<$Res> get impact;

}
/// @nodoc
class _$RestartWaitCopyWithImpl<$Res>
    implements $RestartWaitCopyWith<$Res> {
  _$RestartWaitCopyWithImpl(this._self, this._then);

  final RestartWait _self;
  final $Res Function(RestartWait) _then;

/// Create a copy of RestartWait
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? impact = null,Object? sessionCount = null,Object? quietPluginIds = null,Object? activityUnavailable = null,}) {
  return _then(RestartWait(
impact: null == impact ? _self.impact : impact // ignore: cast_nullable_to_non_nullable
as RestartImpact,sessionCount: null == sessionCount ? _self.sessionCount : sessionCount // ignore: cast_nullable_to_non_nullable
as int,quietPluginIds: null == quietPluginIds ? _self.quietPluginIds : quietPluginIds // ignore: cast_nullable_to_non_nullable
as List<String>,activityUnavailable: null == activityUnavailable ? _self.activityUnavailable : activityUnavailable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of RestartWait
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestartImpactCopyWith<$Res> get impact {
  
  return $RestartImpactCopyWith<$Res>(_self.impact, (value) {
    return _then(_self.copyWith(impact: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _RestartWait implements RestartWait {
  const _RestartWait({required this.impact, required this.sessionCount, required  List<String> quietPluginIds, required this.activityUnavailable}): _quietPluginIds = quietPluginIds;
  factory _RestartWait.fromJson(Map<String, dynamic> json) => _$RestartWaitFromJson(json);

/// What the restart would stop now. Its secrets and agent turn don't hold
/// it up.
@override final  RestartImpact impact;
/// The sessions in the middle of a turn that aren't Sesori's or an agent's,
/// so nobody goes on with them after the restart.
@override final  int sessionCount;
/// The harnesses that can't tell about their commands and haven't been
/// quiet for 15 minutes yet.
 final  List<String> _quietPluginIds;
/// The harnesses that can't tell about their commands and haven't been
/// quiet for 15 minutes yet.
@override List<String> get quietPluginIds {
  if (_quietPluginIds is EqualUnmodifiableListView) return _quietPluginIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_quietPluginIds);
}

/// True when a plugin's activity could not be read, so the snapshot may be
/// missing a running turn. The wait then depends on the read recovering,
/// not on any of the fields above, which can all be empty in this case.
@override final  bool activityUnavailable;

/// Create a copy of RestartWait
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestartWaitCopyWith<_RestartWait> get copyWith => __$RestartWaitCopyWithImpl<_RestartWait>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RestartWaitToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestartWait&&(identical(other.impact, impact) || other.impact == impact)&&(identical(other.sessionCount, sessionCount) || other.sessionCount == sessionCount)&&const DeepCollectionEquality().equals(other.quietPluginIds, _quietPluginIds)&&(identical(other.activityUnavailable, activityUnavailable) || other.activityUnavailable == activityUnavailable));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,impact,sessionCount,const DeepCollectionEquality().hash(_quietPluginIds),activityUnavailable);
}

@override
String toString() {
    return 'RestartWait(impact: $impact, sessionCount: $sessionCount, quietPluginIds: $quietPluginIds, activityUnavailable: $activityUnavailable)';
}


}

/// @nodoc
abstract mixin class _$RestartWaitCopyWith<$Res> implements $RestartWaitCopyWith<$Res> {
  factory _$RestartWaitCopyWith(_RestartWait value, $Res Function(_RestartWait) _then) = __$RestartWaitCopyWithImpl;
@override @useResult
$Res call({
 RestartImpact impact, int sessionCount, List<String> quietPluginIds, bool activityUnavailable
});


@override $RestartImpactCopyWith<$Res> get impact;

}
/// @nodoc
class __$RestartWaitCopyWithImpl<$Res>
    implements _$RestartWaitCopyWith<$Res> {
  __$RestartWaitCopyWithImpl(this._self, this._then);

  final _RestartWait _self;
  final $Res Function(_RestartWait) _then;

/// Create a copy of RestartWait
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? impact = null,Object? sessionCount = null,Object? quietPluginIds = null,Object? activityUnavailable = null,}) {
  return _then(_RestartWait(
impact: null == impact ? _self.impact : impact // ignore: cast_nullable_to_non_nullable
as RestartImpact,sessionCount: null == sessionCount ? _self.sessionCount : sessionCount // ignore: cast_nullable_to_non_nullable
as int,quietPluginIds: null == quietPluginIds ? _self._quietPluginIds : quietPluginIds // ignore: cast_nullable_to_non_nullable
as List<String>,activityUnavailable: null == activityUnavailable ? _self.activityUnavailable : activityUnavailable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of RestartWait
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestartImpactCopyWith<$Res> get impact {
  
  return $RestartImpactCopyWith<$Res>(_self.impact, (value) {
    return _then(_self.copyWith(impact: value));
  });
}
}


/// @nodoc
mixin _$RestartToUpdateRequest {

 DesktopRestartTiming get timing;
/// Create a copy of RestartToUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestartToUpdateRequestCopyWith<RestartToUpdateRequest> get copyWith => _$RestartToUpdateRequestCopyWithImpl<RestartToUpdateRequest>(this as RestartToUpdateRequest, _$identity);

  /// Serializes this RestartToUpdateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RestartToUpdateRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RestartToUpdateRequest&&(identical(other.timing, _this.timing) || other.timing == _this.timing));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RestartToUpdateRequest;
  return Object.hash(runtimeType,_this.timing);
}

@override
String toString() {
  final _this = this as RestartToUpdateRequest;
  return 'RestartToUpdateRequest(timing: ${_this.timing})';
}


}

/// @nodoc
abstract mixin class $RestartToUpdateRequestCopyWith<$Res>  {
  factory $RestartToUpdateRequestCopyWith(RestartToUpdateRequest value, $Res Function(RestartToUpdateRequest) _then) = _$RestartToUpdateRequestCopyWithImpl;
@useResult
$Res call({
 DesktopRestartTiming timing
});




}
/// @nodoc
class _$RestartToUpdateRequestCopyWithImpl<$Res>
    implements $RestartToUpdateRequestCopyWith<$Res> {
  _$RestartToUpdateRequestCopyWithImpl(this._self, this._then);

  final RestartToUpdateRequest _self;
  final $Res Function(RestartToUpdateRequest) _then;

/// Create a copy of RestartToUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? timing = null,}) {
  return _then(RestartToUpdateRequest(
timing: null == timing ? _self.timing : timing // ignore: cast_nullable_to_non_nullable
as DesktopRestartTiming,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RestartToUpdateRequest implements RestartToUpdateRequest {
  const _RestartToUpdateRequest({required this.timing});
  factory _RestartToUpdateRequest.fromJson(Map<String, dynamic> json) => _$RestartToUpdateRequestFromJson(json);

@override final  DesktopRestartTiming timing;

/// Create a copy of RestartToUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestartToUpdateRequestCopyWith<_RestartToUpdateRequest> get copyWith => __$RestartToUpdateRequestCopyWithImpl<_RestartToUpdateRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RestartToUpdateRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestartToUpdateRequest&&(identical(other.timing, timing) || other.timing == timing));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,timing);
}

@override
String toString() {
    return 'RestartToUpdateRequest(timing: $timing)';
}


}

/// @nodoc
abstract mixin class _$RestartToUpdateRequestCopyWith<$Res> implements $RestartToUpdateRequestCopyWith<$Res> {
  factory _$RestartToUpdateRequestCopyWith(_RestartToUpdateRequest value, $Res Function(_RestartToUpdateRequest) _then) = __$RestartToUpdateRequestCopyWithImpl;
@override @useResult
$Res call({
 DesktopRestartTiming timing
});




}
/// @nodoc
class __$RestartToUpdateRequestCopyWithImpl<$Res>
    implements _$RestartToUpdateRequestCopyWith<$Res> {
  __$RestartToUpdateRequestCopyWithImpl(this._self, this._then);

  final _RestartToUpdateRequest _self;
  final $Res Function(_RestartToUpdateRequest) _then;

/// Create a copy of RestartToUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? timing = null,}) {
  return _then(_RestartToUpdateRequest(
timing: null == timing ? _self.timing : timing // ignore: cast_nullable_to_non_nullable
as DesktopRestartTiming,
  ));
}


}

// dart format on
