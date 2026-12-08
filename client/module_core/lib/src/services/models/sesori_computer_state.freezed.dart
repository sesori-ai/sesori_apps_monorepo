// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_computer_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriComputerState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriComputerState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriComputerState()';
}


}

/// @nodoc
class $SesoriComputerStateCopyWith<$Res>  {
$SesoriComputerStateCopyWith(SesoriComputerState _, $Res Function(SesoriComputerState) __);
}



/// @nodoc


class SesoriComputerPending extends SesoriComputerState {
  const SesoriComputerPending(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriComputerPending);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriComputerState.pending()';
}


}




/// @nodoc


class SesoriComputerBridgeOutdated extends SesoriComputerState {
  const SesoriComputerBridgeOutdated({required this.bridgeId, required this.bridgeVersion, required this.bridgeKind}): super._();
  

 final  String bridgeId;
 final  String bridgeVersion;
 final  BridgeKind bridgeKind;

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriComputerBridgeOutdatedCopyWith<SesoriComputerBridgeOutdated> get copyWith => _$SesoriComputerBridgeOutdatedCopyWithImpl<SesoriComputerBridgeOutdated>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriComputerBridgeOutdated&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.bridgeVersion, bridgeVersion) || other.bridgeVersion == bridgeVersion)&&(identical(other.bridgeKind, bridgeKind) || other.bridgeKind == bridgeKind));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,bridgeVersion,bridgeKind);
}

@override
String toString() {
    return 'SesoriComputerState.bridgeOutdated(bridgeId: $bridgeId, bridgeVersion: $bridgeVersion, bridgeKind: $bridgeKind)';
}


}

/// @nodoc
abstract mixin class $SesoriComputerBridgeOutdatedCopyWith<$Res> implements $SesoriComputerStateCopyWith<$Res> {
  factory $SesoriComputerBridgeOutdatedCopyWith(SesoriComputerBridgeOutdated value, $Res Function(SesoriComputerBridgeOutdated) _then) = _$SesoriComputerBridgeOutdatedCopyWithImpl;
@useResult
$Res call({
 String bridgeId, String bridgeVersion, BridgeKind bridgeKind
});




}
/// @nodoc
class _$SesoriComputerBridgeOutdatedCopyWithImpl<$Res>
    implements $SesoriComputerBridgeOutdatedCopyWith<$Res> {
  _$SesoriComputerBridgeOutdatedCopyWithImpl(this._self, this._then);

  final SesoriComputerBridgeOutdated _self;
  final $Res Function(SesoriComputerBridgeOutdated) _then;

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? bridgeVersion = null,Object? bridgeKind = null,}) {
  return _then(SesoriComputerBridgeOutdated(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,bridgeVersion: null == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String,bridgeKind: null == bridgeKind ? _self.bridgeKind : bridgeKind // ignore: cast_nullable_to_non_nullable
as BridgeKind,
  ));
}


}

/// @nodoc


class SesoriComputerLoadFailed extends SesoriComputerState {
  const SesoriComputerLoadFailed({required this.bridgeId}): super._();
  

 final  String bridgeId;

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriComputerLoadFailedCopyWith<SesoriComputerLoadFailed> get copyWith => _$SesoriComputerLoadFailedCopyWithImpl<SesoriComputerLoadFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriComputerLoadFailed&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId);
}

@override
String toString() {
    return 'SesoriComputerState.loadFailed(bridgeId: $bridgeId)';
}


}

/// @nodoc
abstract mixin class $SesoriComputerLoadFailedCopyWith<$Res> implements $SesoriComputerStateCopyWith<$Res> {
  factory $SesoriComputerLoadFailedCopyWith(SesoriComputerLoadFailed value, $Res Function(SesoriComputerLoadFailed) _then) = _$SesoriComputerLoadFailedCopyWithImpl;
@useResult
$Res call({
 String bridgeId
});




}
/// @nodoc
class _$SesoriComputerLoadFailedCopyWithImpl<$Res>
    implements $SesoriComputerLoadFailedCopyWith<$Res> {
  _$SesoriComputerLoadFailedCopyWithImpl(this._self, this._then);

  final SesoriComputerLoadFailed _self;
  final $Res Function(SesoriComputerLoadFailed) _then;

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,}) {
  return _then(SesoriComputerLoadFailed(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class SesoriComputerNotSetUp extends SesoriComputerState {
  const SesoriComputerNotSetUp({required this.bridgeId, required  List<SesoriEligibleHarness> eligibleHarnesses}): _eligibleHarnesses = eligibleHarnesses,super._();
  

 final  String bridgeId;
 final  List<SesoriEligibleHarness> _eligibleHarnesses;
 List<SesoriEligibleHarness> get eligibleHarnesses {
  if (_eligibleHarnesses is EqualUnmodifiableListView) return _eligibleHarnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleHarnesses);
}


/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriComputerNotSetUpCopyWith<SesoriComputerNotSetUp> get copyWith => _$SesoriComputerNotSetUpCopyWithImpl<SesoriComputerNotSetUp>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriComputerNotSetUp&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _eligibleHarnesses));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,const DeepCollectionEquality().hash(_eligibleHarnesses));
}

@override
String toString() {
    return 'SesoriComputerState.notSetUp(bridgeId: $bridgeId, eligibleHarnesses: $eligibleHarnesses)';
}


}

/// @nodoc
abstract mixin class $SesoriComputerNotSetUpCopyWith<$Res> implements $SesoriComputerStateCopyWith<$Res> {
  factory $SesoriComputerNotSetUpCopyWith(SesoriComputerNotSetUp value, $Res Function(SesoriComputerNotSetUp) _then) = _$SesoriComputerNotSetUpCopyWithImpl;
@useResult
$Res call({
 String bridgeId, List<SesoriEligibleHarness> eligibleHarnesses
});




}
/// @nodoc
class _$SesoriComputerNotSetUpCopyWithImpl<$Res>
    implements $SesoriComputerNotSetUpCopyWith<$Res> {
  _$SesoriComputerNotSetUpCopyWithImpl(this._self, this._then);

  final SesoriComputerNotSetUp _self;
  final $Res Function(SesoriComputerNotSetUp) _then;

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? eligibleHarnesses = null,}) {
  return _then(SesoriComputerNotSetUp(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,eligibleHarnesses: null == eligibleHarnesses ? _self._eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,
  ));
}


}

/// @nodoc


class SesoriComputerReady extends SesoriComputerState {
  const SesoriComputerReady({required this.bridgeId, required this.sesori, required this.openProfile}): super._();
  

 final  String bridgeId;
 final  SesoriState sesori;
 final  SesoriProfileSummary openProfile;

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriComputerReadyCopyWith<SesoriComputerReady> get copyWith => _$SesoriComputerReadyCopyWithImpl<SesoriComputerReady>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriComputerReady&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.sesori, sesori) || other.sesori == sesori)&&(identical(other.openProfile, openProfile) || other.openProfile == openProfile));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,sesori,openProfile);
}

@override
String toString() {
    return 'SesoriComputerState.ready(bridgeId: $bridgeId, sesori: $sesori, openProfile: $openProfile)';
}


}

/// @nodoc
abstract mixin class $SesoriComputerReadyCopyWith<$Res> implements $SesoriComputerStateCopyWith<$Res> {
  factory $SesoriComputerReadyCopyWith(SesoriComputerReady value, $Res Function(SesoriComputerReady) _then) = _$SesoriComputerReadyCopyWithImpl;
@useResult
$Res call({
 String bridgeId, SesoriState sesori, SesoriProfileSummary openProfile
});


$SesoriStateCopyWith<$Res> get sesori;$SesoriProfileSummaryCopyWith<$Res> get openProfile;

}
/// @nodoc
class _$SesoriComputerReadyCopyWithImpl<$Res>
    implements $SesoriComputerReadyCopyWith<$Res> {
  _$SesoriComputerReadyCopyWithImpl(this._self, this._then);

  final SesoriComputerReady _self;
  final $Res Function(SesoriComputerReady) _then;

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? sesori = null,Object? openProfile = null,}) {
  return _then(SesoriComputerReady(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,sesori: null == sesori ? _self.sesori : sesori // ignore: cast_nullable_to_non_nullable
as SesoriState,openProfile: null == openProfile ? _self.openProfile : openProfile // ignore: cast_nullable_to_non_nullable
as SesoriProfileSummary,
  ));
}

/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriStateCopyWith<$Res> get sesori {
  
  return $SesoriStateCopyWith<$Res>(_self.sesori, (value) {
    return _then(_self.copyWith(sesori: value));
  });
}/// Create a copy of SesoriComputerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriProfileSummaryCopyWith<$Res> get openProfile {
  
  return $SesoriProfileSummaryCopyWith<$Res>(_self.openProfile, (value) {
    return _then(_self.copyWith(openProfile: value));
  });
}
}

/// @nodoc
mixin _$SesoriProfileSelection {

 String get bridgeId; String get profileId;
/// Create a copy of SesoriProfileSelection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriProfileSelectionCopyWith<SesoriProfileSelection> get copyWith => _$SesoriProfileSelectionCopyWithImpl<SesoriProfileSelection>(this as SesoriProfileSelection, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriProfileSelection;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriProfileSelection&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.profileId, _this.profileId) || other.profileId == _this.profileId));
}


@override
int get hashCode {
  final _this = this as SesoriProfileSelection;
  return Object.hash(runtimeType,_this.bridgeId,_this.profileId);
}

@override
String toString() {
  final _this = this as SesoriProfileSelection;
  return 'SesoriProfileSelection(bridgeId: ${_this.bridgeId}, profileId: ${_this.profileId})';
}


}

/// @nodoc
abstract mixin class $SesoriProfileSelectionCopyWith<$Res>  {
  factory $SesoriProfileSelectionCopyWith(SesoriProfileSelection value, $Res Function(SesoriProfileSelection) _then) = _$SesoriProfileSelectionCopyWithImpl;
@useResult
$Res call({
 String bridgeId, String profileId
});




}
/// @nodoc
class _$SesoriProfileSelectionCopyWithImpl<$Res>
    implements $SesoriProfileSelectionCopyWith<$Res> {
  _$SesoriProfileSelectionCopyWithImpl(this._self, this._then);

  final SesoriProfileSelection _self;
  final $Res Function(SesoriProfileSelection) _then;

/// Create a copy of SesoriProfileSelection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bridgeId = null,Object? profileId = null,}) {
  return _then(SesoriProfileSelection(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,profileId: null == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc


class _SesoriProfileSelection implements SesoriProfileSelection {
  const _SesoriProfileSelection({required this.bridgeId, required this.profileId});
  

@override final  String bridgeId;
@override final  String profileId;

/// Create a copy of SesoriProfileSelection
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriProfileSelectionCopyWith<_SesoriProfileSelection> get copyWith => __$SesoriProfileSelectionCopyWithImpl<_SesoriProfileSelection>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriProfileSelection&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.profileId, profileId) || other.profileId == profileId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,profileId);
}

@override
String toString() {
    return 'SesoriProfileSelection(bridgeId: $bridgeId, profileId: $profileId)';
}


}

/// @nodoc
abstract mixin class _$SesoriProfileSelectionCopyWith<$Res> implements $SesoriProfileSelectionCopyWith<$Res> {
  factory _$SesoriProfileSelectionCopyWith(_SesoriProfileSelection value, $Res Function(_SesoriProfileSelection) _then) = __$SesoriProfileSelectionCopyWithImpl;
@override @useResult
$Res call({
 String bridgeId, String profileId
});




}
/// @nodoc
class __$SesoriProfileSelectionCopyWithImpl<$Res>
    implements _$SesoriProfileSelectionCopyWith<$Res> {
  __$SesoriProfileSelectionCopyWithImpl(this._self, this._then);

  final _SesoriProfileSelection _self;
  final $Res Function(_SesoriProfileSelection) _then;

/// Create a copy of SesoriProfileSelection
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? profileId = null,}) {
  return _then(_SesoriProfileSelection(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,profileId: null == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
