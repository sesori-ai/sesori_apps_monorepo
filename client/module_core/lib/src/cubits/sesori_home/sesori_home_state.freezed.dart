// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_home_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriHomeState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriHomeState()';
}


}

/// @nodoc
class $SesoriHomeStateCopyWith<$Res>  {
$SesoriHomeStateCopyWith(SesoriHomeState _, $Res Function(SesoriHomeState) __);
}



/// @nodoc


class SesoriHomeLoading implements SesoriHomeState {
  const SesoriHomeLoading({required this.setupUnconfirmed});
  

 final  bool setupUnconfirmed;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeLoadingCopyWith<SesoriHomeLoading> get copyWith => _$SesoriHomeLoadingCopyWithImpl<SesoriHomeLoading>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeLoading&&(identical(other.setupUnconfirmed, setupUnconfirmed) || other.setupUnconfirmed == setupUnconfirmed));
}


@override
int get hashCode {
    return Object.hash(runtimeType,setupUnconfirmed);
}

@override
String toString() {
    return 'SesoriHomeState.loading(setupUnconfirmed: $setupUnconfirmed)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeLoadingCopyWith<$Res> implements $SesoriHomeStateCopyWith<$Res> {
  factory $SesoriHomeLoadingCopyWith(SesoriHomeLoading value, $Res Function(SesoriHomeLoading) _then) = _$SesoriHomeLoadingCopyWithImpl;
@useResult
$Res call({
 bool setupUnconfirmed
});




}
/// @nodoc
class _$SesoriHomeLoadingCopyWithImpl<$Res>
    implements $SesoriHomeLoadingCopyWith<$Res> {
  _$SesoriHomeLoadingCopyWithImpl(this._self, this._then);

  final SesoriHomeLoading _self;
  final $Res Function(SesoriHomeLoading) _then;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? setupUnconfirmed = null,}) {
  return _then(SesoriHomeLoading(
setupUnconfirmed: null == setupUnconfirmed ? _self.setupUnconfirmed : setupUnconfirmed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class SesoriHomeBridgeUpdateRequired implements SesoriHomeState {
  const SesoriHomeBridgeUpdateRequired({required this.bridgeVersion, required this.bridgeKind});
  

 final  String bridgeVersion;
 final  BridgeKind bridgeKind;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeBridgeUpdateRequiredCopyWith<SesoriHomeBridgeUpdateRequired> get copyWith => _$SesoriHomeBridgeUpdateRequiredCopyWithImpl<SesoriHomeBridgeUpdateRequired>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeBridgeUpdateRequired&&(identical(other.bridgeVersion, bridgeVersion) || other.bridgeVersion == bridgeVersion)&&(identical(other.bridgeKind, bridgeKind) || other.bridgeKind == bridgeKind));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeVersion,bridgeKind);
}

@override
String toString() {
    return 'SesoriHomeState.bridgeUpdateRequired(bridgeVersion: $bridgeVersion, bridgeKind: $bridgeKind)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeBridgeUpdateRequiredCopyWith<$Res> implements $SesoriHomeStateCopyWith<$Res> {
  factory $SesoriHomeBridgeUpdateRequiredCopyWith(SesoriHomeBridgeUpdateRequired value, $Res Function(SesoriHomeBridgeUpdateRequired) _then) = _$SesoriHomeBridgeUpdateRequiredCopyWithImpl;
@useResult
$Res call({
 String bridgeVersion, BridgeKind bridgeKind
});




}
/// @nodoc
class _$SesoriHomeBridgeUpdateRequiredCopyWithImpl<$Res>
    implements $SesoriHomeBridgeUpdateRequiredCopyWith<$Res> {
  _$SesoriHomeBridgeUpdateRequiredCopyWithImpl(this._self, this._then);

  final SesoriHomeBridgeUpdateRequired _self;
  final $Res Function(SesoriHomeBridgeUpdateRequired) _then;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeVersion = null,Object? bridgeKind = null,}) {
  return _then(SesoriHomeBridgeUpdateRequired(
bridgeVersion: null == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String,bridgeKind: null == bridgeKind ? _self.bridgeKind : bridgeKind // ignore: cast_nullable_to_non_nullable
as BridgeKind,
  ));
}


}

/// @nodoc


class SesoriHomeLoadFailed implements SesoriHomeState {
  const SesoriHomeLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriHomeState.loadFailed()';
}


}




/// @nodoc


class SesoriHomeFirstRun implements SesoriHomeState {
  const SesoriHomeFirstRun({required  List<SesoriEligibleHarness> eligibleHarnesses, required this.setup}): _eligibleHarnesses = eligibleHarnesses;
  

 final  List<SesoriEligibleHarness> _eligibleHarnesses;
 List<SesoriEligibleHarness> get eligibleHarnesses {
  if (_eligibleHarnesses is EqualUnmodifiableListView) return _eligibleHarnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleHarnesses);
}

 final  SesoriFirstRunSetup setup;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeFirstRunCopyWith<SesoriHomeFirstRun> get copyWith => _$SesoriHomeFirstRunCopyWithImpl<SesoriHomeFirstRun>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeFirstRun&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _eligibleHarnesses)&&(identical(other.setup, setup) || other.setup == setup));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_eligibleHarnesses),setup);
}

@override
String toString() {
    return 'SesoriHomeState.firstRun(eligibleHarnesses: $eligibleHarnesses, setup: $setup)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeFirstRunCopyWith<$Res> implements $SesoriHomeStateCopyWith<$Res> {
  factory $SesoriHomeFirstRunCopyWith(SesoriHomeFirstRun value, $Res Function(SesoriHomeFirstRun) _then) = _$SesoriHomeFirstRunCopyWithImpl;
@useResult
$Res call({
 List<SesoriEligibleHarness> eligibleHarnesses, SesoriFirstRunSetup setup
});


$SesoriFirstRunSetupCopyWith<$Res> get setup;

}
/// @nodoc
class _$SesoriHomeFirstRunCopyWithImpl<$Res>
    implements $SesoriHomeFirstRunCopyWith<$Res> {
  _$SesoriHomeFirstRunCopyWithImpl(this._self, this._then);

  final SesoriHomeFirstRun _self;
  final $Res Function(SesoriHomeFirstRun) _then;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? eligibleHarnesses = null,Object? setup = null,}) {
  return _then(SesoriHomeFirstRun(
eligibleHarnesses: null == eligibleHarnesses ? _self._eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,setup: null == setup ? _self.setup : setup // ignore: cast_nullable_to_non_nullable
as SesoriFirstRunSetup,
  ));
}

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriFirstRunSetupCopyWith<$Res> get setup {
  
  return $SesoriFirstRunSetupCopyWith<$Res>(_self.setup, (value) {
    return _then(_self.copyWith(setup: value));
  });
}
}

/// @nodoc


class SesoriHomeChat implements SesoriHomeState {
  const SesoriHomeChat({required this.profile, required this.counts});
  

 final  SesoriProfileSummary profile;
 final  InboxCounts? counts;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeChatCopyWith<SesoriHomeChat> get copyWith => _$SesoriHomeChatCopyWithImpl<SesoriHomeChat>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeChat&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.counts, counts) || other.counts == counts));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profile,counts);
}

@override
String toString() {
    return 'SesoriHomeState.chat(profile: $profile, counts: $counts)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeChatCopyWith<$Res> implements $SesoriHomeStateCopyWith<$Res> {
  factory $SesoriHomeChatCopyWith(SesoriHomeChat value, $Res Function(SesoriHomeChat) _then) = _$SesoriHomeChatCopyWithImpl;
@useResult
$Res call({
 SesoriProfileSummary profile, InboxCounts? counts
});


$SesoriProfileSummaryCopyWith<$Res> get profile;$InboxCountsCopyWith<$Res>? get counts;

}
/// @nodoc
class _$SesoriHomeChatCopyWithImpl<$Res>
    implements $SesoriHomeChatCopyWith<$Res> {
  _$SesoriHomeChatCopyWithImpl(this._self, this._then);

  final SesoriHomeChat _self;
  final $Res Function(SesoriHomeChat) _then;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profile = null,Object? counts = freezed,}) {
  return _then(SesoriHomeChat(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as SesoriProfileSummary,counts: freezed == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as InboxCounts?,
  ));
}

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriProfileSummaryCopyWith<$Res> get profile {
  
  return $SesoriProfileSummaryCopyWith<$Res>(_self.profile, (value) {
    return _then(_self.copyWith(profile: value));
  });
}/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InboxCountsCopyWith<$Res>? get counts {
    if (_self.counts == null) {
    return null;
  }

  return $InboxCountsCopyWith<$Res>(_self.counts!, (value) {
    return _then(_self.copyWith(counts: value));
  });
}
}

/// @nodoc
mixin _$SesoriFirstRunSetup {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstRunSetup);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstRunSetup()';
}


}

/// @nodoc
class $SesoriFirstRunSetupCopyWith<$Res>  {
$SesoriFirstRunSetupCopyWith(SesoriFirstRunSetup _, $Res Function(SesoriFirstRunSetup) __);
}



/// @nodoc


class SesoriFirstRunIdle implements SesoriFirstRunSetup {
  const SesoriFirstRunIdle();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstRunIdle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstRunSetup.idle()';
}


}




/// @nodoc


class SesoriFirstRunSettingUp implements SesoriFirstRunSetup {
  const SesoriFirstRunSettingUp({required this.pluginId});
  

 final  String pluginId;

/// Create a copy of SesoriFirstRunSetup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstRunSettingUpCopyWith<SesoriFirstRunSettingUp> get copyWith => _$SesoriFirstRunSettingUpCopyWithImpl<SesoriFirstRunSettingUp>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstRunSettingUp&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pluginId);
}

@override
String toString() {
    return 'SesoriFirstRunSetup.settingUp(pluginId: $pluginId)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstRunSettingUpCopyWith<$Res> implements $SesoriFirstRunSetupCopyWith<$Res> {
  factory $SesoriFirstRunSettingUpCopyWith(SesoriFirstRunSettingUp value, $Res Function(SesoriFirstRunSettingUp) _then) = _$SesoriFirstRunSettingUpCopyWithImpl;
@useResult
$Res call({
 String pluginId
});




}
/// @nodoc
class _$SesoriFirstRunSettingUpCopyWithImpl<$Res>
    implements $SesoriFirstRunSettingUpCopyWith<$Res> {
  _$SesoriFirstRunSettingUpCopyWithImpl(this._self, this._then);

  final SesoriFirstRunSettingUp _self;
  final $Res Function(SesoriFirstRunSettingUp) _then;

/// Create a copy of SesoriFirstRunSetup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,}) {
  return _then(SesoriFirstRunSettingUp(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class SesoriFirstRunFailed implements SesoriFirstRunSetup {
  const SesoriFirstRunFailed({required this.pluginId});
  

 final  String pluginId;

/// Create a copy of SesoriFirstRunSetup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstRunFailedCopyWith<SesoriFirstRunFailed> get copyWith => _$SesoriFirstRunFailedCopyWithImpl<SesoriFirstRunFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstRunFailed&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pluginId);
}

@override
String toString() {
    return 'SesoriFirstRunSetup.failed(pluginId: $pluginId)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstRunFailedCopyWith<$Res> implements $SesoriFirstRunSetupCopyWith<$Res> {
  factory $SesoriFirstRunFailedCopyWith(SesoriFirstRunFailed value, $Res Function(SesoriFirstRunFailed) _then) = _$SesoriFirstRunFailedCopyWithImpl;
@useResult
$Res call({
 String pluginId
});




}
/// @nodoc
class _$SesoriFirstRunFailedCopyWithImpl<$Res>
    implements $SesoriFirstRunFailedCopyWith<$Res> {
  _$SesoriFirstRunFailedCopyWithImpl(this._self, this._then);

  final SesoriFirstRunFailed _self;
  final $Res Function(SesoriFirstRunFailed) _then;

/// Create a copy of SesoriFirstRunSetup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,}) {
  return _then(SesoriFirstRunFailed(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
