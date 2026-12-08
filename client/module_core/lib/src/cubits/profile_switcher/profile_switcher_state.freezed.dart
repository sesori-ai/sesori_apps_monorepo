// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'profile_switcher_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProfileSwitcherState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ProfileSwitcherState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ProfileSwitcherState()';
}


}

/// @nodoc
class $ProfileSwitcherStateCopyWith<$Res>  {
$ProfileSwitcherStateCopyWith(ProfileSwitcherState _, $Res Function(ProfileSwitcherState) __);
}



/// @nodoc


class ProfileSwitcherUnavailable extends ProfileSwitcherState {
  const ProfileSwitcherUnavailable(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ProfileSwitcherUnavailable);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ProfileSwitcherState.unavailable()';
}


}




/// @nodoc


class ProfileSwitcherReady extends ProfileSwitcherState {
  const ProfileSwitcherReady({required  List<SesoriProfileSummary> profiles, required this.openProfileId}): _profiles = profiles,super._();
  

 final  List<SesoriProfileSummary> _profiles;
 List<SesoriProfileSummary> get profiles {
  if (_profiles is EqualUnmodifiableListView) return _profiles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_profiles);
}

 final  String openProfileId;

/// Create a copy of ProfileSwitcherState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileSwitcherReadyCopyWith<ProfileSwitcherReady> get copyWith => _$ProfileSwitcherReadyCopyWithImpl<ProfileSwitcherReady>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ProfileSwitcherReady&&const DeepCollectionEquality().equals(other.profiles, _profiles)&&(identical(other.openProfileId, openProfileId) || other.openProfileId == openProfileId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_profiles),openProfileId);
}

@override
String toString() {
    return 'ProfileSwitcherState.ready(profiles: $profiles, openProfileId: $openProfileId)';
}


}

/// @nodoc
abstract mixin class $ProfileSwitcherReadyCopyWith<$Res> implements $ProfileSwitcherStateCopyWith<$Res> {
  factory $ProfileSwitcherReadyCopyWith(ProfileSwitcherReady value, $Res Function(ProfileSwitcherReady) _then) = _$ProfileSwitcherReadyCopyWithImpl;
@useResult
$Res call({
 List<SesoriProfileSummary> profiles, String openProfileId
});




}
/// @nodoc
class _$ProfileSwitcherReadyCopyWithImpl<$Res>
    implements $ProfileSwitcherReadyCopyWith<$Res> {
  _$ProfileSwitcherReadyCopyWithImpl(this._self, this._then);

  final ProfileSwitcherReady _self;
  final $Res Function(ProfileSwitcherReady) _then;

/// Create a copy of ProfileSwitcherState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profiles = null,Object? openProfileId = null,}) {
  return _then(ProfileSwitcherReady(
profiles: null == profiles ? _self._profiles : profiles // ignore: cast_nullable_to_non_nullable
as List<SesoriProfileSummary>,openProfileId: null == openProfileId ? _self.openProfileId : openProfileId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
