// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'calendar_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CalendarState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CalendarState()';
}


}

/// @nodoc
class $CalendarStateCopyWith<$Res>  {
$CalendarStateCopyWith(CalendarState _, $Res Function(CalendarState) __);
}



/// @nodoc


class CalendarLoading implements CalendarState {
  const CalendarLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CalendarState.loading()';
}


}




/// @nodoc


class CalendarLoadFailed implements CalendarState {
  const CalendarLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CalendarState.loadFailed()';
}


}




/// @nodoc


class CalendarLoaded implements CalendarState {
  const CalendarLoaded({required  List<CalendarDay> days, required  List<SesoriCalendarDuty> checks, required  List<SesoriCalendarDuty> off, required  Map<String, String> agentNames, required this.owner}): _days = days,_checks = checks,_off = off,_agentNames = agentNames;
  

/// The days with fires from now on, soonest first, each listing only the
/// duties of [owner] when one is chosen.
 final  List<CalendarDay> _days;
/// The days with fires from now on, soonest first, each listing only the
/// duties of [owner] when one is chosen.
 List<CalendarDay> get days {
  if (_days is EqualUnmodifiableListView) return _days;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_days);
}

/// The script duties that are on: they fire whenever their script
/// reports something, so they have no times to list.
 final  List<SesoriCalendarDuty> _checks;
/// The script duties that are on: they fire whenever their script
/// reports something, so they have no times to list.
 List<SesoriCalendarDuty> get checks {
  if (_checks is EqualUnmodifiableListView) return _checks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_checks);
}

/// The duties that are off, of any cadence; none of them is in [days] or
/// [checks].
 final  List<SesoriCalendarDuty> _off;
/// The duties that are off, of any cadence; none of them is in [days] or
/// [checks].
 List<SesoriCalendarDuty> get off {
  if (_off is EqualUnmodifiableListView) return _off;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_off);
}

/// The names of the profile's agents, by agent id, oldest first. A duty
/// owned by none of them is Sesori's.
 final  Map<String, String> _agentNames;
/// The names of the profile's agents, by agent id, oldest first. A duty
/// owned by none of them is Sesori's.
 Map<String, String> get agentNames {
  if (_agentNames is EqualUnmodifiableMapView) return _agentNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_agentNames);
}

/// Whose duties are shown; null shows everyone's.
 final  CalendarOwner? owner;

/// Create a copy of CalendarState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CalendarLoadedCopyWith<CalendarLoaded> get copyWith => _$CalendarLoadedCopyWithImpl<CalendarLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarLoaded&&const DeepCollectionEquality().equals(other.days, _days)&&const DeepCollectionEquality().equals(other.checks, _checks)&&const DeepCollectionEquality().equals(other.off, _off)&&const DeepCollectionEquality().equals(other.agentNames, _agentNames)&&(identical(other.owner, owner) || other.owner == owner));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_days),const DeepCollectionEquality().hash(_checks),const DeepCollectionEquality().hash(_off),const DeepCollectionEquality().hash(_agentNames),owner);
}

@override
String toString() {
    return 'CalendarState.loaded(days: $days, checks: $checks, off: $off, agentNames: $agentNames, owner: $owner)';
}


}

/// @nodoc
abstract mixin class $CalendarLoadedCopyWith<$Res> implements $CalendarStateCopyWith<$Res> {
  factory $CalendarLoadedCopyWith(CalendarLoaded value, $Res Function(CalendarLoaded) _then) = _$CalendarLoadedCopyWithImpl;
@useResult
$Res call({
 List<CalendarDay> days, List<SesoriCalendarDuty> checks, List<SesoriCalendarDuty> off, Map<String, String> agentNames, CalendarOwner? owner
});


$CalendarOwnerCopyWith<$Res>? get owner;

}
/// @nodoc
class _$CalendarLoadedCopyWithImpl<$Res>
    implements $CalendarLoadedCopyWith<$Res> {
  _$CalendarLoadedCopyWithImpl(this._self, this._then);

  final CalendarLoaded _self;
  final $Res Function(CalendarLoaded) _then;

/// Create a copy of CalendarState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? days = null,Object? checks = null,Object? off = null,Object? agentNames = null,Object? owner = freezed,}) {
  return _then(CalendarLoaded(
days: null == days ? _self._days : days // ignore: cast_nullable_to_non_nullable
as List<CalendarDay>,checks: null == checks ? _self._checks : checks // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,off: null == off ? _self._off : off // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,agentNames: null == agentNames ? _self._agentNames : agentNames // ignore: cast_nullable_to_non_nullable
as Map<String, String>,owner: freezed == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as CalendarOwner?,
  ));
}

/// Create a copy of CalendarState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CalendarOwnerCopyWith<$Res>? get owner {
    if (_self.owner == null) {
    return null;
  }

  return $CalendarOwnerCopyWith<$Res>(_self.owner!, (value) {
    return _then(_self.copyWith(owner: value));
  });
}
}

/// @nodoc
mixin _$CalendarOwner {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarOwner);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CalendarOwner()';
}


}

/// @nodoc
class $CalendarOwnerCopyWith<$Res>  {
$CalendarOwnerCopyWith(CalendarOwner _, $Res Function(CalendarOwner) __);
}



/// @nodoc


class CalendarOwnerSesori implements CalendarOwner {
  const CalendarOwnerSesori();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarOwnerSesori);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CalendarOwner.sesori()';
}


}




/// @nodoc


class CalendarOwnerAgent implements CalendarOwner {
  const CalendarOwnerAgent({required this.agentId});
  

 final  String agentId;

/// Create a copy of CalendarOwner
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CalendarOwnerAgentCopyWith<CalendarOwnerAgent> get copyWith => _$CalendarOwnerAgentCopyWithImpl<CalendarOwnerAgent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarOwnerAgent&&(identical(other.agentId, agentId) || other.agentId == agentId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agentId);
}

@override
String toString() {
    return 'CalendarOwner.agent(agentId: $agentId)';
}


}

/// @nodoc
abstract mixin class $CalendarOwnerAgentCopyWith<$Res> implements $CalendarOwnerCopyWith<$Res> {
  factory $CalendarOwnerAgentCopyWith(CalendarOwnerAgent value, $Res Function(CalendarOwnerAgent) _then) = _$CalendarOwnerAgentCopyWithImpl;
@useResult
$Res call({
 String agentId
});




}
/// @nodoc
class _$CalendarOwnerAgentCopyWithImpl<$Res>
    implements $CalendarOwnerAgentCopyWith<$Res> {
  _$CalendarOwnerAgentCopyWithImpl(this._self, this._then);

  final CalendarOwnerAgent _self;
  final $Res Function(CalendarOwnerAgent) _then;

/// Create a copy of CalendarOwner
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,}) {
  return _then(CalendarOwnerAgent(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$CalendarDay {

/// Local midnight of the day.
 DateTime get date;/// Soonest first.
 List<CalendarFire> get fires;
/// Create a copy of CalendarDay
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CalendarDayCopyWith<CalendarDay> get copyWith => _$CalendarDayCopyWithImpl<CalendarDay>(this as CalendarDay, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CalendarDay;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarDay&&(identical(other.date, _this.date) || other.date == _this.date)&&const DeepCollectionEquality().equals(other.fires, _this.fires));
}


@override
int get hashCode {
  final _this = this as CalendarDay;
  return Object.hash(runtimeType,_this.date,const DeepCollectionEquality().hash(_this.fires));
}

@override
String toString() {
  final _this = this as CalendarDay;
  return 'CalendarDay(date: ${_this.date}, fires: ${_this.fires})';
}


}

/// @nodoc
abstract mixin class $CalendarDayCopyWith<$Res>  {
  factory $CalendarDayCopyWith(CalendarDay value, $Res Function(CalendarDay) _then) = _$CalendarDayCopyWithImpl;
@useResult
$Res call({
 DateTime date, List<CalendarFire> fires
});




}
/// @nodoc
class _$CalendarDayCopyWithImpl<$Res>
    implements $CalendarDayCopyWith<$Res> {
  _$CalendarDayCopyWithImpl(this._self, this._then);

  final CalendarDay _self;
  final $Res Function(CalendarDay) _then;

/// Create a copy of CalendarDay
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? fires = null,}) {
  return _then(CalendarDay(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,fires: null == fires ? _self.fires : fires // ignore: cast_nullable_to_non_nullable
as List<CalendarFire>,
  ));
}

}



/// @nodoc


class _CalendarDay implements CalendarDay {
  const _CalendarDay({required this.date, required  List<CalendarFire> fires}): _fires = fires;
  

/// Local midnight of the day.
@override final  DateTime date;
/// Soonest first.
 final  List<CalendarFire> _fires;
/// Soonest first.
@override List<CalendarFire> get fires {
  if (_fires is EqualUnmodifiableListView) return _fires;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_fires);
}


/// Create a copy of CalendarDay
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CalendarDayCopyWith<_CalendarDay> get copyWith => __$CalendarDayCopyWithImpl<_CalendarDay>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CalendarDay&&(identical(other.date, date) || other.date == date)&&const DeepCollectionEquality().equals(other.fires, _fires));
}


@override
int get hashCode {
    return Object.hash(runtimeType,date,const DeepCollectionEquality().hash(_fires));
}

@override
String toString() {
    return 'CalendarDay(date: $date, fires: $fires)';
}


}

/// @nodoc
abstract mixin class _$CalendarDayCopyWith<$Res> implements $CalendarDayCopyWith<$Res> {
  factory _$CalendarDayCopyWith(_CalendarDay value, $Res Function(_CalendarDay) _then) = __$CalendarDayCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, List<CalendarFire> fires
});




}
/// @nodoc
class __$CalendarDayCopyWithImpl<$Res>
    implements _$CalendarDayCopyWith<$Res> {
  __$CalendarDayCopyWithImpl(this._self, this._then);

  final _CalendarDay _self;
  final $Res Function(_CalendarDay) _then;

/// Create a copy of CalendarDay
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? fires = null,}) {
  return _then(_CalendarDay(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,fires: null == fires ? _self._fires : fires // ignore: cast_nullable_to_non_nullable
as List<CalendarFire>,
  ));
}


}

/// @nodoc
mixin _$CalendarFire {

 SesoriCalendarDuty get duty; DateTime get at;
/// Create a copy of CalendarFire
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CalendarFireCopyWith<CalendarFire> get copyWith => _$CalendarFireCopyWithImpl<CalendarFire>(this as CalendarFire, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CalendarFire;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CalendarFire&&(identical(other.duty, _this.duty) || other.duty == _this.duty)&&(identical(other.at, _this.at) || other.at == _this.at));
}


@override
int get hashCode {
  final _this = this as CalendarFire;
  return Object.hash(runtimeType,_this.duty,_this.at);
}

@override
String toString() {
  final _this = this as CalendarFire;
  return 'CalendarFire(duty: ${_this.duty}, at: ${_this.at})';
}


}

/// @nodoc
abstract mixin class $CalendarFireCopyWith<$Res>  {
  factory $CalendarFireCopyWith(CalendarFire value, $Res Function(CalendarFire) _then) = _$CalendarFireCopyWithImpl;
@useResult
$Res call({
 SesoriCalendarDuty duty, DateTime at
});


$SesoriCalendarDutyCopyWith<$Res> get duty;

}
/// @nodoc
class _$CalendarFireCopyWithImpl<$Res>
    implements $CalendarFireCopyWith<$Res> {
  _$CalendarFireCopyWithImpl(this._self, this._then);

  final CalendarFire _self;
  final $Res Function(CalendarFire) _then;

/// Create a copy of CalendarFire
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? duty = null,Object? at = null,}) {
  return _then(CalendarFire(
duty: null == duty ? _self.duty : duty // ignore: cast_nullable_to_non_nullable
as SesoriCalendarDuty,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of CalendarFire
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriCalendarDutyCopyWith<$Res> get duty {
  
  return $SesoriCalendarDutyCopyWith<$Res>(_self.duty, (value) {
    return _then(_self.copyWith(duty: value));
  });
}
}



/// @nodoc


class _CalendarFire implements CalendarFire {
  const _CalendarFire({required this.duty, required this.at});
  

@override final  SesoriCalendarDuty duty;
@override final  DateTime at;

/// Create a copy of CalendarFire
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CalendarFireCopyWith<_CalendarFire> get copyWith => __$CalendarFireCopyWithImpl<_CalendarFire>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CalendarFire&&(identical(other.duty, duty) || other.duty == duty)&&(identical(other.at, at) || other.at == at));
}


@override
int get hashCode {
    return Object.hash(runtimeType,duty,at);
}

@override
String toString() {
    return 'CalendarFire(duty: $duty, at: $at)';
}


}

/// @nodoc
abstract mixin class _$CalendarFireCopyWith<$Res> implements $CalendarFireCopyWith<$Res> {
  factory _$CalendarFireCopyWith(_CalendarFire value, $Res Function(_CalendarFire) _then) = __$CalendarFireCopyWithImpl;
@override @useResult
$Res call({
 SesoriCalendarDuty duty, DateTime at
});


@override $SesoriCalendarDutyCopyWith<$Res> get duty;

}
/// @nodoc
class __$CalendarFireCopyWithImpl<$Res>
    implements _$CalendarFireCopyWith<$Res> {
  __$CalendarFireCopyWithImpl(this._self, this._then);

  final _CalendarFire _self;
  final $Res Function(_CalendarFire) _then;

/// Create a copy of CalendarFire
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? duty = null,Object? at = null,}) {
  return _then(_CalendarFire(
duty: null == duty ? _self.duty : duty // ignore: cast_nullable_to_non_nullable
as SesoriCalendarDuty,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of CalendarFire
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriCalendarDutyCopyWith<$Res> get duty {
  
  return $SesoriCalendarDutyCopyWith<$Res>(_self.duty, (value) {
    return _then(_self.copyWith(duty: value));
  });
}
}

// dart format on
