// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_preferences.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NotificationPreferences {

 Map<NotificationCategory, bool> get toggles; NotificationInboxThreshold get inboxThreshold;
/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencesCopyWith<NotificationPreferences> get copyWith => _$NotificationPreferencesCopyWithImpl<NotificationPreferences>(this as NotificationPreferences, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NotificationPreferences;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferences&&const DeepCollectionEquality().equals(other.toggles, _this.toggles)&&(identical(other.inboxThreshold, _this.inboxThreshold) || other.inboxThreshold == _this.inboxThreshold));
}


@override
int get hashCode {
  final _this = this as NotificationPreferences;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.toggles),_this.inboxThreshold);
}

@override
String toString() {
  final _this = this as NotificationPreferences;
  return 'NotificationPreferences(toggles: ${_this.toggles}, inboxThreshold: ${_this.inboxThreshold})';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencesCopyWith<$Res>  {
  factory $NotificationPreferencesCopyWith(NotificationPreferences value, $Res Function(NotificationPreferences) _then) = _$NotificationPreferencesCopyWithImpl;
@useResult
$Res call({
 Map<NotificationCategory, bool> toggles, NotificationInboxThreshold inboxThreshold
});




}
/// @nodoc
class _$NotificationPreferencesCopyWithImpl<$Res>
    implements $NotificationPreferencesCopyWith<$Res> {
  _$NotificationPreferencesCopyWithImpl(this._self, this._then);

  final NotificationPreferences _self;
  final $Res Function(NotificationPreferences) _then;

/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? toggles = null,Object? inboxThreshold = null,}) {
  return _then(NotificationPreferences(
toggles: null == toggles ? _self.toggles : toggles // ignore: cast_nullable_to_non_nullable
as Map<NotificationCategory, bool>,inboxThreshold: null == inboxThreshold ? _self.inboxThreshold : inboxThreshold // ignore: cast_nullable_to_non_nullable
as NotificationInboxThreshold,
  ));
}

}



/// @nodoc


class _NotificationPreferences implements NotificationPreferences {
  const _NotificationPreferences({required  Map<NotificationCategory, bool> toggles, required this.inboxThreshold}): _toggles = toggles;
  

 final  Map<NotificationCategory, bool> _toggles;
@override Map<NotificationCategory, bool> get toggles {
  if (_toggles is EqualUnmodifiableMapView) return _toggles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_toggles);
}

@override final  NotificationInboxThreshold inboxThreshold;

/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationPreferencesCopyWith<_NotificationPreferences> get copyWith => __$NotificationPreferencesCopyWithImpl<_NotificationPreferences>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationPreferences&&const DeepCollectionEquality().equals(other.toggles, _toggles)&&(identical(other.inboxThreshold, inboxThreshold) || other.inboxThreshold == inboxThreshold));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_toggles),inboxThreshold);
}

@override
String toString() {
    return 'NotificationPreferences(toggles: $toggles, inboxThreshold: $inboxThreshold)';
}


}

/// @nodoc
abstract mixin class _$NotificationPreferencesCopyWith<$Res> implements $NotificationPreferencesCopyWith<$Res> {
  factory _$NotificationPreferencesCopyWith(_NotificationPreferences value, $Res Function(_NotificationPreferences) _then) = __$NotificationPreferencesCopyWithImpl;
@override @useResult
$Res call({
 Map<NotificationCategory, bool> toggles, NotificationInboxThreshold inboxThreshold
});




}
/// @nodoc
class __$NotificationPreferencesCopyWithImpl<$Res>
    implements _$NotificationPreferencesCopyWith<$Res> {
  __$NotificationPreferencesCopyWithImpl(this._self, this._then);

  final _NotificationPreferences _self;
  final $Res Function(_NotificationPreferences) _then;

/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? toggles = null,Object? inboxThreshold = null,}) {
  return _then(_NotificationPreferences(
toggles: null == toggles ? _self._toggles : toggles // ignore: cast_nullable_to_non_nullable
as Map<NotificationCategory, bool>,inboxThreshold: null == inboxThreshold ? _self.inboxThreshold : inboxThreshold // ignore: cast_nullable_to_non_nullable
as NotificationInboxThreshold,
  ));
}


}

// dart format on
