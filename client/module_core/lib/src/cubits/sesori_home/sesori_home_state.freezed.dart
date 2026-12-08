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
  const SesoriHomeLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriHomeState.loading()';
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
  const SesoriHomeFirstRun({required  List<SesoriEligibleHarness> eligibleHarnesses}): _eligibleHarnesses = eligibleHarnesses;
  

 final  List<SesoriEligibleHarness> _eligibleHarnesses;
 List<SesoriEligibleHarness> get eligibleHarnesses {
  if (_eligibleHarnesses is EqualUnmodifiableListView) return _eligibleHarnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleHarnesses);
}


/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeFirstRunCopyWith<SesoriHomeFirstRun> get copyWith => _$SesoriHomeFirstRunCopyWithImpl<SesoriHomeFirstRun>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeFirstRun&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _eligibleHarnesses));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_eligibleHarnesses));
}

@override
String toString() {
    return 'SesoriHomeState.firstRun(eligibleHarnesses: $eligibleHarnesses)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeFirstRunCopyWith<$Res> implements $SesoriHomeStateCopyWith<$Res> {
  factory $SesoriHomeFirstRunCopyWith(SesoriHomeFirstRun value, $Res Function(SesoriHomeFirstRun) _then) = _$SesoriHomeFirstRunCopyWithImpl;
@useResult
$Res call({
 List<SesoriEligibleHarness> eligibleHarnesses
});




}
/// @nodoc
class _$SesoriHomeFirstRunCopyWithImpl<$Res>
    implements $SesoriHomeFirstRunCopyWith<$Res> {
  _$SesoriHomeFirstRunCopyWithImpl(this._self, this._then);

  final SesoriHomeFirstRun _self;
  final $Res Function(SesoriHomeFirstRun) _then;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? eligibleHarnesses = null,}) {
  return _then(SesoriHomeFirstRun(
eligibleHarnesses: null == eligibleHarnesses ? _self._eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,
  ));
}


}

/// @nodoc


class SesoriHomeChat implements SesoriHomeState {
  const SesoriHomeChat({required this.profile});
  

 final  SesoriProfileSummary profile;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeChatCopyWith<SesoriHomeChat> get copyWith => _$SesoriHomeChatCopyWithImpl<SesoriHomeChat>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeChat&&(identical(other.profile, profile) || other.profile == profile));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profile);
}

@override
String toString() {
    return 'SesoriHomeState.chat(profile: $profile)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeChatCopyWith<$Res> implements $SesoriHomeStateCopyWith<$Res> {
  factory $SesoriHomeChatCopyWith(SesoriHomeChat value, $Res Function(SesoriHomeChat) _then) = _$SesoriHomeChatCopyWithImpl;
@useResult
$Res call({
 SesoriProfileSummary profile
});


$SesoriProfileSummaryCopyWith<$Res> get profile;

}
/// @nodoc
class _$SesoriHomeChatCopyWithImpl<$Res>
    implements $SesoriHomeChatCopyWith<$Res> {
  _$SesoriHomeChatCopyWithImpl(this._self, this._then);

  final SesoriHomeChat _self;
  final $Res Function(SesoriHomeChat) _then;

/// Create a copy of SesoriHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profile = null,}) {
  return _then(SesoriHomeChat(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as SesoriProfileSummary,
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
}
}

// dart format on
