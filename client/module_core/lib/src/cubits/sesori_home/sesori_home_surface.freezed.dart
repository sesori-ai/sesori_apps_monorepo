// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_home_surface.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriHomeSurface {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeSurface);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriHomeSurface()';
}


}

/// @nodoc
class $SesoriHomeSurfaceCopyWith<$Res>  {
$SesoriHomeSurfaceCopyWith(SesoriHomeSurface _, $Res Function(SesoriHomeSurface) __);
}



/// @nodoc


class SesoriHomeSurfaceChat implements SesoriHomeSurface {
  const SesoriHomeSurfaceChat({required this.profile, required this.counts});
  

 final  SesoriProfileSummary profile;
 final  InboxCounts? counts;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeSurfaceChatCopyWith<SesoriHomeSurfaceChat> get copyWith => _$SesoriHomeSurfaceChatCopyWithImpl<SesoriHomeSurfaceChat>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeSurfaceChat&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.counts, counts) || other.counts == counts));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profile,counts);
}

@override
String toString() {
    return 'SesoriHomeSurface.chat(profile: $profile, counts: $counts)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeSurfaceChatCopyWith<$Res> implements $SesoriHomeSurfaceCopyWith<$Res> {
  factory $SesoriHomeSurfaceChatCopyWith(SesoriHomeSurfaceChat value, $Res Function(SesoriHomeSurfaceChat) _then) = _$SesoriHomeSurfaceChatCopyWithImpl;
@useResult
$Res call({
 SesoriProfileSummary profile, InboxCounts? counts
});


$SesoriProfileSummaryCopyWith<$Res> get profile;$InboxCountsCopyWith<$Res>? get counts;

}
/// @nodoc
class _$SesoriHomeSurfaceChatCopyWithImpl<$Res>
    implements $SesoriHomeSurfaceChatCopyWith<$Res> {
  _$SesoriHomeSurfaceChatCopyWithImpl(this._self, this._then);

  final SesoriHomeSurfaceChat _self;
  final $Res Function(SesoriHomeSurfaceChat) _then;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profile = null,Object? counts = freezed,}) {
  return _then(SesoriHomeSurfaceChat(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as SesoriProfileSummary,counts: freezed == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as InboxCounts?,
  ));
}

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriProfileSummaryCopyWith<$Res> get profile {
  
  return $SesoriProfileSummaryCopyWith<$Res>(_self.profile, (value) {
    return _then(_self.copyWith(profile: value));
  });
}/// Create a copy of SesoriHomeSurface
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


class SesoriHomeSurfacePendingChat implements SesoriHomeSurface {
  const SesoriHomeSurfacePendingChat({required this.reason});
  

 final  SesoriChatPendingReason reason;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeSurfacePendingChatCopyWith<SesoriHomeSurfacePendingChat> get copyWith => _$SesoriHomeSurfacePendingChatCopyWithImpl<SesoriHomeSurfacePendingChat>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeSurfacePendingChat&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'SesoriHomeSurface.pendingChat(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeSurfacePendingChatCopyWith<$Res> implements $SesoriHomeSurfaceCopyWith<$Res> {
  factory $SesoriHomeSurfacePendingChatCopyWith(SesoriHomeSurfacePendingChat value, $Res Function(SesoriHomeSurfacePendingChat) _then) = _$SesoriHomeSurfacePendingChatCopyWithImpl;
@useResult
$Res call({
 SesoriChatPendingReason reason
});




}
/// @nodoc
class _$SesoriHomeSurfacePendingChatCopyWithImpl<$Res>
    implements $SesoriHomeSurfacePendingChatCopyWith<$Res> {
  _$SesoriHomeSurfacePendingChatCopyWithImpl(this._self, this._then);

  final SesoriHomeSurfacePendingChat _self;
  final $Res Function(SesoriHomeSurfacePendingChat) _then;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(SesoriHomeSurfacePendingChat(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SesoriChatPendingReason,
  ));
}


}

/// @nodoc


class SesoriHomeSurfaceCheckingSetup implements SesoriHomeSurface {
  const SesoriHomeSurfaceCheckingSetup();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeSurfaceCheckingSetup);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriHomeSurface.checkingSetup()';
}


}




/// @nodoc


class SesoriHomeSurfaceConnectSetup implements SesoriHomeSurface {
  const SesoriHomeSurfaceConnectSetup();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeSurfaceConnectSetup);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriHomeSurface.connectSetup()';
}


}




/// @nodoc


class SesoriHomeSurfaceFirstRun implements SesoriHomeSurface {
  const SesoriHomeSurfaceFirstRun({required  List<SesoriEligibleHarness> eligibleHarnesses, required this.setup}): _eligibleHarnesses = eligibleHarnesses;
  

 final  List<SesoriEligibleHarness> _eligibleHarnesses;
 List<SesoriEligibleHarness> get eligibleHarnesses {
  if (_eligibleHarnesses is EqualUnmodifiableListView) return _eligibleHarnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleHarnesses);
}

 final  SesoriFirstRunSetup setup;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeSurfaceFirstRunCopyWith<SesoriHomeSurfaceFirstRun> get copyWith => _$SesoriHomeSurfaceFirstRunCopyWithImpl<SesoriHomeSurfaceFirstRun>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeSurfaceFirstRun&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _eligibleHarnesses)&&(identical(other.setup, setup) || other.setup == setup));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_eligibleHarnesses),setup);
}

@override
String toString() {
    return 'SesoriHomeSurface.firstRun(eligibleHarnesses: $eligibleHarnesses, setup: $setup)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeSurfaceFirstRunCopyWith<$Res> implements $SesoriHomeSurfaceCopyWith<$Res> {
  factory $SesoriHomeSurfaceFirstRunCopyWith(SesoriHomeSurfaceFirstRun value, $Res Function(SesoriHomeSurfaceFirstRun) _then) = _$SesoriHomeSurfaceFirstRunCopyWithImpl;
@useResult
$Res call({
 List<SesoriEligibleHarness> eligibleHarnesses, SesoriFirstRunSetup setup
});


$SesoriFirstRunSetupCopyWith<$Res> get setup;

}
/// @nodoc
class _$SesoriHomeSurfaceFirstRunCopyWithImpl<$Res>
    implements $SesoriHomeSurfaceFirstRunCopyWith<$Res> {
  _$SesoriHomeSurfaceFirstRunCopyWithImpl(this._self, this._then);

  final SesoriHomeSurfaceFirstRun _self;
  final $Res Function(SesoriHomeSurfaceFirstRun) _then;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? eligibleHarnesses = null,Object? setup = null,}) {
  return _then(SesoriHomeSurfaceFirstRun(
eligibleHarnesses: null == eligibleHarnesses ? _self._eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,setup: null == setup ? _self.setup : setup // ignore: cast_nullable_to_non_nullable
as SesoriFirstRunSetup,
  ));
}

/// Create a copy of SesoriHomeSurface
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


class SesoriHomeSurfaceBridgeUpdate implements SesoriHomeSurface {
  const SesoriHomeSurfaceBridgeUpdate({required this.bridgeVersion});
  

 final  String bridgeVersion;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriHomeSurfaceBridgeUpdateCopyWith<SesoriHomeSurfaceBridgeUpdate> get copyWith => _$SesoriHomeSurfaceBridgeUpdateCopyWithImpl<SesoriHomeSurfaceBridgeUpdate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriHomeSurfaceBridgeUpdate&&(identical(other.bridgeVersion, bridgeVersion) || other.bridgeVersion == bridgeVersion));
}


@override
int get hashCode {
    return Object.hash(runtimeType,bridgeVersion);
}

@override
String toString() {
    return 'SesoriHomeSurface.bridgeUpdate(bridgeVersion: $bridgeVersion)';
}


}

/// @nodoc
abstract mixin class $SesoriHomeSurfaceBridgeUpdateCopyWith<$Res> implements $SesoriHomeSurfaceCopyWith<$Res> {
  factory $SesoriHomeSurfaceBridgeUpdateCopyWith(SesoriHomeSurfaceBridgeUpdate value, $Res Function(SesoriHomeSurfaceBridgeUpdate) _then) = _$SesoriHomeSurfaceBridgeUpdateCopyWithImpl;
@useResult
$Res call({
 String bridgeVersion
});




}
/// @nodoc
class _$SesoriHomeSurfaceBridgeUpdateCopyWithImpl<$Res>
    implements $SesoriHomeSurfaceBridgeUpdateCopyWith<$Res> {
  _$SesoriHomeSurfaceBridgeUpdateCopyWithImpl(this._self, this._then);

  final SesoriHomeSurfaceBridgeUpdate _self;
  final $Res Function(SesoriHomeSurfaceBridgeUpdate) _then;

/// Create a copy of SesoriHomeSurface
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? bridgeVersion = null,}) {
  return _then(SesoriHomeSurfaceBridgeUpdate(
bridgeVersion: null == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
