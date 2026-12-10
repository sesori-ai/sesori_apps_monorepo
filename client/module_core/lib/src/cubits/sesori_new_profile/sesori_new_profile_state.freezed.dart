// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_new_profile_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriNewProfileState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNewProfileState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNewProfileState()';
}


}

/// @nodoc
class $SesoriNewProfileStateCopyWith<$Res>  {
$SesoriNewProfileStateCopyWith(SesoriNewProfileState _, $Res Function(SesoriNewProfileState) __);
}



/// @nodoc


class SesoriNewProfileUnavailable implements SesoriNewProfileState {
  const SesoriNewProfileUnavailable();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNewProfileUnavailable);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNewProfileState.unavailable()';
}


}




/// @nodoc


class SesoriNewProfilePicking implements SesoriNewProfileState {
  const SesoriNewProfilePicking({required  List<SesoriEligibleHarness> eligibleHarnesses, required this.setup}): _eligibleHarnesses = eligibleHarnesses;
  

 final  List<SesoriEligibleHarness> _eligibleHarnesses;
 List<SesoriEligibleHarness> get eligibleHarnesses {
  if (_eligibleHarnesses is EqualUnmodifiableListView) return _eligibleHarnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleHarnesses);
}

 final  SesoriFirstRunSetup setup;

/// Create a copy of SesoriNewProfileState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNewProfilePickingCopyWith<SesoriNewProfilePicking> get copyWith => _$SesoriNewProfilePickingCopyWithImpl<SesoriNewProfilePicking>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNewProfilePicking&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _eligibleHarnesses)&&(identical(other.setup, setup) || other.setup == setup));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_eligibleHarnesses),setup);
}

@override
String toString() {
    return 'SesoriNewProfileState.picking(eligibleHarnesses: $eligibleHarnesses, setup: $setup)';
}


}

/// @nodoc
abstract mixin class $SesoriNewProfilePickingCopyWith<$Res> implements $SesoriNewProfileStateCopyWith<$Res> {
  factory $SesoriNewProfilePickingCopyWith(SesoriNewProfilePicking value, $Res Function(SesoriNewProfilePicking) _then) = _$SesoriNewProfilePickingCopyWithImpl;
@useResult
$Res call({
 List<SesoriEligibleHarness> eligibleHarnesses, SesoriFirstRunSetup setup
});


$SesoriFirstRunSetupCopyWith<$Res> get setup;

}
/// @nodoc
class _$SesoriNewProfilePickingCopyWithImpl<$Res>
    implements $SesoriNewProfilePickingCopyWith<$Res> {
  _$SesoriNewProfilePickingCopyWithImpl(this._self, this._then);

  final SesoriNewProfilePicking _self;
  final $Res Function(SesoriNewProfilePicking) _then;

/// Create a copy of SesoriNewProfileState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? eligibleHarnesses = null,Object? setup = null,}) {
  return _then(SesoriNewProfilePicking(
eligibleHarnesses: null == eligibleHarnesses ? _self._eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,setup: null == setup ? _self.setup : setup // ignore: cast_nullable_to_non_nullable
as SesoriFirstRunSetup,
  ));
}

/// Create a copy of SesoriNewProfileState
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


class SesoriNewProfileAdded implements SesoriNewProfileState {
  const SesoriNewProfileAdded({required  List<SesoriEligibleHarness> eligibleHarnesses, required this.pluginId}): _eligibleHarnesses = eligibleHarnesses;
  

 final  List<SesoriEligibleHarness> _eligibleHarnesses;
 List<SesoriEligibleHarness> get eligibleHarnesses {
  if (_eligibleHarnesses is EqualUnmodifiableListView) return _eligibleHarnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleHarnesses);
}

 final  String pluginId;

/// Create a copy of SesoriNewProfileState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNewProfileAddedCopyWith<SesoriNewProfileAdded> get copyWith => _$SesoriNewProfileAddedCopyWithImpl<SesoriNewProfileAdded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNewProfileAdded&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _eligibleHarnesses)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_eligibleHarnesses),pluginId);
}

@override
String toString() {
    return 'SesoriNewProfileState.added(eligibleHarnesses: $eligibleHarnesses, pluginId: $pluginId)';
}


}

/// @nodoc
abstract mixin class $SesoriNewProfileAddedCopyWith<$Res> implements $SesoriNewProfileStateCopyWith<$Res> {
  factory $SesoriNewProfileAddedCopyWith(SesoriNewProfileAdded value, $Res Function(SesoriNewProfileAdded) _then) = _$SesoriNewProfileAddedCopyWithImpl;
@useResult
$Res call({
 List<SesoriEligibleHarness> eligibleHarnesses, String pluginId
});




}
/// @nodoc
class _$SesoriNewProfileAddedCopyWithImpl<$Res>
    implements $SesoriNewProfileAddedCopyWith<$Res> {
  _$SesoriNewProfileAddedCopyWithImpl(this._self, this._then);

  final SesoriNewProfileAdded _self;
  final $Res Function(SesoriNewProfileAdded) _then;

/// Create a copy of SesoriNewProfileState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? eligibleHarnesses = null,Object? pluginId = null,}) {
  return _then(SesoriNewProfileAdded(
eligibleHarnesses: null == eligibleHarnesses ? _self._eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
