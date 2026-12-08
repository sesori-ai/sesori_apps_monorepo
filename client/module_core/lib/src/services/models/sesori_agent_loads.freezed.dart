// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_agent_loads.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriAgentRoster {

 List<SesoriAgentSummary> get agents; Map<String, int> get nextDueAt;
/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentRosterCopyWith<SesoriAgentRoster> get copyWith => _$SesoriAgentRosterCopyWithImpl<SesoriAgentRoster>(this as SesoriAgentRoster, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentRoster;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentRoster&&const DeepCollectionEquality().equals(other.agents, _this.agents)&&const DeepCollectionEquality().equals(other.nextDueAt, _this.nextDueAt));
}


@override
int get hashCode {
  final _this = this as SesoriAgentRoster;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.agents),const DeepCollectionEquality().hash(_this.nextDueAt));
}

@override
String toString() {
  final _this = this as SesoriAgentRoster;
  return 'SesoriAgentRoster(agents: ${_this.agents}, nextDueAt: ${_this.nextDueAt})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentRosterCopyWith<$Res>  {
  factory $SesoriAgentRosterCopyWith(SesoriAgentRoster value, $Res Function(SesoriAgentRoster) _then) = _$SesoriAgentRosterCopyWithImpl;
@useResult
$Res call({
 List<SesoriAgentSummary> agents, Map<String, int> nextDueAt
});




}
/// @nodoc
class _$SesoriAgentRosterCopyWithImpl<$Res>
    implements $SesoriAgentRosterCopyWith<$Res> {
  _$SesoriAgentRosterCopyWithImpl(this._self, this._then);

  final SesoriAgentRoster _self;
  final $Res Function(SesoriAgentRoster) _then;

/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agents = null,Object? nextDueAt = null,}) {
  return _then(SesoriAgentRoster(
agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,nextDueAt: null == nextDueAt ? _self.nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as Map<String, int>,
  ));
}

}



/// @nodoc


class _SesoriAgentRoster implements SesoriAgentRoster {
  const _SesoriAgentRoster({required  List<SesoriAgentSummary> agents, required  Map<String, int> nextDueAt}): _agents = agents,_nextDueAt = nextDueAt;
  

 final  List<SesoriAgentSummary> _agents;
@override List<SesoriAgentSummary> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}

 final  Map<String, int> _nextDueAt;
@override Map<String, int> get nextDueAt {
  if (_nextDueAt is EqualUnmodifiableMapView) return _nextDueAt;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_nextDueAt);
}


/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentRosterCopyWith<_SesoriAgentRoster> get copyWith => __$SesoriAgentRosterCopyWithImpl<_SesoriAgentRoster>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentRoster&&const DeepCollectionEquality().equals(other.agents, _agents)&&const DeepCollectionEquality().equals(other.nextDueAt, _nextDueAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_agents),const DeepCollectionEquality().hash(_nextDueAt));
}

@override
String toString() {
    return 'SesoriAgentRoster(agents: $agents, nextDueAt: $nextDueAt)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentRosterCopyWith<$Res> implements $SesoriAgentRosterCopyWith<$Res> {
  factory _$SesoriAgentRosterCopyWith(_SesoriAgentRoster value, $Res Function(_SesoriAgentRoster) _then) = __$SesoriAgentRosterCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriAgentSummary> agents, Map<String, int> nextDueAt
});




}
/// @nodoc
class __$SesoriAgentRosterCopyWithImpl<$Res>
    implements _$SesoriAgentRosterCopyWith<$Res> {
  __$SesoriAgentRosterCopyWithImpl(this._self, this._then);

  final _SesoriAgentRoster _self;
  final $Res Function(_SesoriAgentRoster) _then;

/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agents = null,Object? nextDueAt = null,}) {
  return _then(_SesoriAgentRoster(
agents: null == agents ? _self._agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,nextDueAt: null == nextDueAt ? _self._nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as Map<String, int>,
  ));
}


}

/// @nodoc
mixin _$SesoriAgentPage {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentPage);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentPage()';
}


}

/// @nodoc
class $SesoriAgentPageCopyWith<$Res>  {
$SesoriAgentPageCopyWith(SesoriAgentPage _, $Res Function(SesoriAgentPage) __);
}



/// @nodoc


class SesoriAgentPageFound implements SesoriAgentPage {
  const SesoriAgentPageFound({required this.agent, required  List<SesoriAgentMessage> messages, required  List<SesoriWorkItem> work, required  List<SesoriCalendarDuty> recurring, required this.skills}): _messages = messages,_work = work,_recurring = recurring;
  

 final  SesoriAgentSummary agent;
 final  List<SesoriAgentMessage> _messages;
 List<SesoriAgentMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}

 final  List<SesoriWorkItem> _work;
 List<SesoriWorkItem> get work {
  if (_work is EqualUnmodifiableListView) return _work;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_work);
}

 final  List<SesoriCalendarDuty> _recurring;
 List<SesoriCalendarDuty> get recurring {
  if (_recurring is EqualUnmodifiableListView) return _recurring;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recurring);
}

 final  SesoriAgentSkills skills;

/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentPageFoundCopyWith<SesoriAgentPageFound> get copyWith => _$SesoriAgentPageFoundCopyWithImpl<SesoriAgentPageFound>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentPageFound&&(identical(other.agent, agent) || other.agent == agent)&&const DeepCollectionEquality().equals(other.messages, _messages)&&const DeepCollectionEquality().equals(other.work, _work)&&const DeepCollectionEquality().equals(other.recurring, _recurring)&&(identical(other.skills, skills) || other.skills == skills));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agent,const DeepCollectionEquality().hash(_messages),const DeepCollectionEquality().hash(_work),const DeepCollectionEquality().hash(_recurring),skills);
}

@override
String toString() {
    return 'SesoriAgentPage.found(agent: $agent, messages: $messages, work: $work, recurring: $recurring, skills: $skills)';
}


}

/// @nodoc
abstract mixin class $SesoriAgentPageFoundCopyWith<$Res> implements $SesoriAgentPageCopyWith<$Res> {
  factory $SesoriAgentPageFoundCopyWith(SesoriAgentPageFound value, $Res Function(SesoriAgentPageFound) _then) = _$SesoriAgentPageFoundCopyWithImpl;
@useResult
$Res call({
 SesoriAgentSummary agent, List<SesoriAgentMessage> messages, List<SesoriWorkItem> work, List<SesoriCalendarDuty> recurring, SesoriAgentSkills skills
});


$SesoriAgentSummaryCopyWith<$Res> get agent;$SesoriAgentSkillsCopyWith<$Res> get skills;

}
/// @nodoc
class _$SesoriAgentPageFoundCopyWithImpl<$Res>
    implements $SesoriAgentPageFoundCopyWith<$Res> {
  _$SesoriAgentPageFoundCopyWithImpl(this._self, this._then);

  final SesoriAgentPageFound _self;
  final $Res Function(SesoriAgentPageFound) _then;

/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agent = null,Object? messages = null,Object? work = null,Object? recurring = null,Object? skills = null,}) {
  return _then(SesoriAgentPageFound(
agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as SesoriAgentSummary,messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentMessage>,work: null == work ? _self._work : work // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,recurring: null == recurring ? _self._recurring : recurring // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,skills: null == skills ? _self.skills : skills // ignore: cast_nullable_to_non_nullable
as SesoriAgentSkills,
  ));
}

/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSummaryCopyWith<$Res> get agent {
  
  return $SesoriAgentSummaryCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
  });
}/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSkillsCopyWith<$Res> get skills {
  
  return $SesoriAgentSkillsCopyWith<$Res>(_self.skills, (value) {
    return _then(_self.copyWith(skills: value));
  });
}
}

/// @nodoc


class SesoriAgentPageMissing implements SesoriAgentPage {
  const SesoriAgentPageMissing();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentPageMissing);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentPage.missing()';
}


}




/// @nodoc
mixin _$SesoriProfileCalendar {

 SesoriCalendar get calendar; Map<String, String> get agentNames;
/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriProfileCalendarCopyWith<SesoriProfileCalendar> get copyWith => _$SesoriProfileCalendarCopyWithImpl<SesoriProfileCalendar>(this as SesoriProfileCalendar, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriProfileCalendar;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriProfileCalendar&&(identical(other.calendar, _this.calendar) || other.calendar == _this.calendar)&&const DeepCollectionEquality().equals(other.agentNames, _this.agentNames));
}


@override
int get hashCode {
  final _this = this as SesoriProfileCalendar;
  return Object.hash(runtimeType,_this.calendar,const DeepCollectionEquality().hash(_this.agentNames));
}

@override
String toString() {
  final _this = this as SesoriProfileCalendar;
  return 'SesoriProfileCalendar(calendar: ${_this.calendar}, agentNames: ${_this.agentNames})';
}


}

/// @nodoc
abstract mixin class $SesoriProfileCalendarCopyWith<$Res>  {
  factory $SesoriProfileCalendarCopyWith(SesoriProfileCalendar value, $Res Function(SesoriProfileCalendar) _then) = _$SesoriProfileCalendarCopyWithImpl;
@useResult
$Res call({
 SesoriCalendar calendar, Map<String, String> agentNames
});


$SesoriCalendarCopyWith<$Res> get calendar;

}
/// @nodoc
class _$SesoriProfileCalendarCopyWithImpl<$Res>
    implements $SesoriProfileCalendarCopyWith<$Res> {
  _$SesoriProfileCalendarCopyWithImpl(this._self, this._then);

  final SesoriProfileCalendar _self;
  final $Res Function(SesoriProfileCalendar) _then;

/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? calendar = null,Object? agentNames = null,}) {
  return _then(SesoriProfileCalendar(
calendar: null == calendar ? _self.calendar : calendar // ignore: cast_nullable_to_non_nullable
as SesoriCalendar,agentNames: null == agentNames ? _self.agentNames : agentNames // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}
/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriCalendarCopyWith<$Res> get calendar {
  
  return $SesoriCalendarCopyWith<$Res>(_self.calendar, (value) {
    return _then(_self.copyWith(calendar: value));
  });
}
}



/// @nodoc


class _SesoriProfileCalendar implements SesoriProfileCalendar {
  const _SesoriProfileCalendar({required this.calendar, required  Map<String, String> agentNames}): _agentNames = agentNames;
  

@override final  SesoriCalendar calendar;
 final  Map<String, String> _agentNames;
@override Map<String, String> get agentNames {
  if (_agentNames is EqualUnmodifiableMapView) return _agentNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_agentNames);
}


/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriProfileCalendarCopyWith<_SesoriProfileCalendar> get copyWith => __$SesoriProfileCalendarCopyWithImpl<_SesoriProfileCalendar>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriProfileCalendar&&(identical(other.calendar, calendar) || other.calendar == calendar)&&const DeepCollectionEquality().equals(other.agentNames, _agentNames));
}


@override
int get hashCode {
    return Object.hash(runtimeType,calendar,const DeepCollectionEquality().hash(_agentNames));
}

@override
String toString() {
    return 'SesoriProfileCalendar(calendar: $calendar, agentNames: $agentNames)';
}


}

/// @nodoc
abstract mixin class _$SesoriProfileCalendarCopyWith<$Res> implements $SesoriProfileCalendarCopyWith<$Res> {
  factory _$SesoriProfileCalendarCopyWith(_SesoriProfileCalendar value, $Res Function(_SesoriProfileCalendar) _then) = __$SesoriProfileCalendarCopyWithImpl;
@override @useResult
$Res call({
 SesoriCalendar calendar, Map<String, String> agentNames
});


@override $SesoriCalendarCopyWith<$Res> get calendar;

}
/// @nodoc
class __$SesoriProfileCalendarCopyWithImpl<$Res>
    implements _$SesoriProfileCalendarCopyWith<$Res> {
  __$SesoriProfileCalendarCopyWithImpl(this._self, this._then);

  final _SesoriProfileCalendar _self;
  final $Res Function(_SesoriProfileCalendar) _then;

/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? calendar = null,Object? agentNames = null,}) {
  return _then(_SesoriProfileCalendar(
calendar: null == calendar ? _self.calendar : calendar // ignore: cast_nullable_to_non_nullable
as SesoriCalendar,agentNames: null == agentNames ? _self._agentNames : agentNames // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}

/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriCalendarCopyWith<$Res> get calendar {
  
  return $SesoriCalendarCopyWith<$Res>(_self.calendar, (value) {
    return _then(_self.copyWith(calendar: value));
  });
}
}

// dart format on
