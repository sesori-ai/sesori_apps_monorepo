// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_preferences_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NotificationPreferencesState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencesState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NotificationPreferencesState()';
}


}

/// @nodoc
class $NotificationPreferencesStateCopyWith<$Res>  {
$NotificationPreferencesStateCopyWith(NotificationPreferencesState _, $Res Function(NotificationPreferencesState) __);
}



/// @nodoc


class NotificationPreferencesLoading implements NotificationPreferencesState {
  const NotificationPreferencesLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencesLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NotificationPreferencesState.loading()';
}


}




/// @nodoc


class NotificationPreferencesAccountUnavailable implements NotificationPreferencesState {
  const NotificationPreferencesAccountUnavailable();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencesAccountUnavailable);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NotificationPreferencesState.accountUnavailable()';
}


}




/// @nodoc


class NotificationPreferencesLoadFailed implements NotificationPreferencesState {
  const NotificationPreferencesLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencesLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NotificationPreferencesState.loadFailed()';
}


}




/// @nodoc


class NotificationPreferencesLoaded implements NotificationPreferencesState {
  const NotificationPreferencesLoaded({required  Map<NotificationCategory, bool> preferences, required  Set<NotificationCategory> updatingCategories, required this.inboxThreshold, required this.updatingInboxThreshold}): _preferences = preferences,_updatingCategories = updatingCategories;
  

 final  Map<NotificationCategory, bool> _preferences;
 Map<NotificationCategory, bool> get preferences {
  if (_preferences is EqualUnmodifiableMapView) return _preferences;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_preferences);
}

 final  Set<NotificationCategory> _updatingCategories;
 Set<NotificationCategory> get updatingCategories {
  if (_updatingCategories is EqualUnmodifiableSetView) return _updatingCategories;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_updatingCategories);
}

 final  NotificationInboxThreshold inboxThreshold;
 final  bool updatingInboxThreshold;

/// Create a copy of NotificationPreferencesState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencesLoadedCopyWith<NotificationPreferencesLoaded> get copyWith => _$NotificationPreferencesLoadedCopyWithImpl<NotificationPreferencesLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencesLoaded&&const DeepCollectionEquality().equals(other.preferences, _preferences)&&const DeepCollectionEquality().equals(other.updatingCategories, _updatingCategories)&&(identical(other.inboxThreshold, inboxThreshold) || other.inboxThreshold == inboxThreshold)&&(identical(other.updatingInboxThreshold, updatingInboxThreshold) || other.updatingInboxThreshold == updatingInboxThreshold));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_preferences),const DeepCollectionEquality().hash(_updatingCategories),inboxThreshold,updatingInboxThreshold);
}

@override
String toString() {
    return 'NotificationPreferencesState.loaded(preferences: $preferences, updatingCategories: $updatingCategories, inboxThreshold: $inboxThreshold, updatingInboxThreshold: $updatingInboxThreshold)';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencesLoadedCopyWith<$Res> implements $NotificationPreferencesStateCopyWith<$Res> {
  factory $NotificationPreferencesLoadedCopyWith(NotificationPreferencesLoaded value, $Res Function(NotificationPreferencesLoaded) _then) = _$NotificationPreferencesLoadedCopyWithImpl;
@useResult
$Res call({
 Map<NotificationCategory, bool> preferences, Set<NotificationCategory> updatingCategories, NotificationInboxThreshold inboxThreshold, bool updatingInboxThreshold
});




}
/// @nodoc
class _$NotificationPreferencesLoadedCopyWithImpl<$Res>
    implements $NotificationPreferencesLoadedCopyWith<$Res> {
  _$NotificationPreferencesLoadedCopyWithImpl(this._self, this._then);

  final NotificationPreferencesLoaded _self;
  final $Res Function(NotificationPreferencesLoaded) _then;

/// Create a copy of NotificationPreferencesState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? preferences = null,Object? updatingCategories = null,Object? inboxThreshold = null,Object? updatingInboxThreshold = null,}) {
  return _then(NotificationPreferencesLoaded(
preferences: null == preferences ? _self._preferences : preferences // ignore: cast_nullable_to_non_nullable
as Map<NotificationCategory, bool>,updatingCategories: null == updatingCategories ? _self._updatingCategories : updatingCategories // ignore: cast_nullable_to_non_nullable
as Set<NotificationCategory>,inboxThreshold: null == inboxThreshold ? _self.inboxThreshold : inboxThreshold // ignore: cast_nullable_to_non_nullable
as NotificationInboxThreshold,updatingInboxThreshold: null == updatingInboxThreshold ? _self.updatingInboxThreshold : updatingInboxThreshold // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
