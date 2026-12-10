// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_calendar.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriCalendar {

/// The window [occurrences] cover, from `from` (inclusive) to `until`
/// (exclusive), in UTC milliseconds.
 int get from; int get until;/// Every duty of the profile, oldest first, including those turned off.
 List<SesoriCalendarDuty> get duties;/// Soonest first. A duty overdue by a few seconds, before the bridge's
/// next pass fires it, lists its due time even though it is before
/// `from`.
 List<SesoriDutyOccurrence> get occurrences;
/// Create a copy of SesoriCalendar
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriCalendarCopyWith<SesoriCalendar> get copyWith => _$SesoriCalendarCopyWithImpl<SesoriCalendar>(this as SesoriCalendar, _$identity);

  /// Serializes this SesoriCalendar to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriCalendar;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriCalendar&&(identical(other.from, _this.from) || other.from == _this.from)&&(identical(other.until, _this.until) || other.until == _this.until)&&const DeepCollectionEquality().equals(other.duties, _this.duties)&&const DeepCollectionEquality().equals(other.occurrences, _this.occurrences));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriCalendar;
  return Object.hash(runtimeType,_this.from,_this.until,const DeepCollectionEquality().hash(_this.duties),const DeepCollectionEquality().hash(_this.occurrences));
}

@override
String toString() {
  final _this = this as SesoriCalendar;
  return 'SesoriCalendar(from: ${_this.from}, until: ${_this.until}, duties: ${_this.duties}, occurrences: ${_this.occurrences})';
}


}

/// @nodoc
abstract mixin class $SesoriCalendarCopyWith<$Res>  {
  factory $SesoriCalendarCopyWith(SesoriCalendar value, $Res Function(SesoriCalendar) _then) = _$SesoriCalendarCopyWithImpl;
@useResult
$Res call({
 int from, int until, List<SesoriCalendarDuty> duties, List<SesoriDutyOccurrence> occurrences
});




}
/// @nodoc
class _$SesoriCalendarCopyWithImpl<$Res>
    implements $SesoriCalendarCopyWith<$Res> {
  _$SesoriCalendarCopyWithImpl(this._self, this._then);

  final SesoriCalendar _self;
  final $Res Function(SesoriCalendar) _then;

/// Create a copy of SesoriCalendar
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? from = null,Object? until = null,Object? duties = null,Object? occurrences = null,}) {
  return _then(SesoriCalendar(
from: null == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as int,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,duties: null == duties ? _self.duties : duties // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,occurrences: null == occurrences ? _self.occurrences : occurrences // ignore: cast_nullable_to_non_nullable
as List<SesoriDutyOccurrence>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriCalendar implements SesoriCalendar {
  const _SesoriCalendar({required this.from, required this.until, required  List<SesoriCalendarDuty> duties, required  List<SesoriDutyOccurrence> occurrences}): _duties = duties,_occurrences = occurrences;
  factory _SesoriCalendar.fromJson(Map<String, dynamic> json) => _$SesoriCalendarFromJson(json);

/// The window [occurrences] cover, from `from` (inclusive) to `until`
/// (exclusive), in UTC milliseconds.
@override final  int from;
@override final  int until;
/// Every duty of the profile, oldest first, including those turned off.
 final  List<SesoriCalendarDuty> _duties;
/// Every duty of the profile, oldest first, including those turned off.
@override List<SesoriCalendarDuty> get duties {
  if (_duties is EqualUnmodifiableListView) return _duties;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_duties);
}

/// Soonest first. A duty overdue by a few seconds, before the bridge's
/// next pass fires it, lists its due time even though it is before
/// `from`.
 final  List<SesoriDutyOccurrence> _occurrences;
/// Soonest first. A duty overdue by a few seconds, before the bridge's
/// next pass fires it, lists its due time even though it is before
/// `from`.
@override List<SesoriDutyOccurrence> get occurrences {
  if (_occurrences is EqualUnmodifiableListView) return _occurrences;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_occurrences);
}


/// Create a copy of SesoriCalendar
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriCalendarCopyWith<_SesoriCalendar> get copyWith => __$SesoriCalendarCopyWithImpl<_SesoriCalendar>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriCalendarToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriCalendar&&(identical(other.from, from) || other.from == from)&&(identical(other.until, until) || other.until == until)&&const DeepCollectionEquality().equals(other.duties, _duties)&&const DeepCollectionEquality().equals(other.occurrences, _occurrences));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,from,until,const DeepCollectionEquality().hash(_duties),const DeepCollectionEquality().hash(_occurrences));
}

@override
String toString() {
    return 'SesoriCalendar(from: $from, until: $until, duties: $duties, occurrences: $occurrences)';
}


}

/// @nodoc
abstract mixin class _$SesoriCalendarCopyWith<$Res> implements $SesoriCalendarCopyWith<$Res> {
  factory _$SesoriCalendarCopyWith(_SesoriCalendar value, $Res Function(_SesoriCalendar) _then) = __$SesoriCalendarCopyWithImpl;
@override @useResult
$Res call({
 int from, int until, List<SesoriCalendarDuty> duties, List<SesoriDutyOccurrence> occurrences
});




}
/// @nodoc
class __$SesoriCalendarCopyWithImpl<$Res>
    implements _$SesoriCalendarCopyWith<$Res> {
  __$SesoriCalendarCopyWithImpl(this._self, this._then);

  final _SesoriCalendar _self;
  final $Res Function(_SesoriCalendar) _then;

/// Create a copy of SesoriCalendar
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? from = null,Object? until = null,Object? duties = null,Object? occurrences = null,}) {
  return _then(_SesoriCalendar(
from: null == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as int,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,duties: null == duties ? _self._duties : duties // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,occurrences: null == occurrences ? _self._occurrences : occurrences // ignore: cast_nullable_to_non_nullable
as List<SesoriDutyOccurrence>,
  ));
}


}


/// @nodoc
mixin _$SesoriCalendarDuty {

 String get id; String get name;/// The generic kind of work the duty is, such as Maintenance or SEO.
 String? get category;/// The project folders the duty targets; possibly empty.
 List<String> get projects;/// The agent the duty's work goes to; null for Sesori, the profile's
/// orchestrator.
 String? get ownerAgentId; SesoriDutyCadence get cadence;/// The name of the work item each fire adds.
 String get itemName; bool get enabled;/// UTC milliseconds; null once a one-off duty has fired or while the
/// duty is off.
 int? get nextDueAt;
/// Create a copy of SesoriCalendarDuty
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriCalendarDutyCopyWith<SesoriCalendarDuty> get copyWith => _$SesoriCalendarDutyCopyWithImpl<SesoriCalendarDuty>(this as SesoriCalendarDuty, _$identity);

  /// Serializes this SesoriCalendarDuty to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriCalendarDuty;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriCalendarDuty&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.category, _this.category) || other.category == _this.category)&&const DeepCollectionEquality().equals(other.projects, _this.projects)&&(identical(other.ownerAgentId, _this.ownerAgentId) || other.ownerAgentId == _this.ownerAgentId)&&(identical(other.cadence, _this.cadence) || other.cadence == _this.cadence)&&(identical(other.itemName, _this.itemName) || other.itemName == _this.itemName)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.nextDueAt, _this.nextDueAt) || other.nextDueAt == _this.nextDueAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriCalendarDuty;
  return Object.hash(runtimeType,_this.id,_this.name,_this.category,const DeepCollectionEquality().hash(_this.projects),_this.ownerAgentId,_this.cadence,_this.itemName,_this.enabled,_this.nextDueAt);
}

@override
String toString() {
  final _this = this as SesoriCalendarDuty;
  return 'SesoriCalendarDuty(id: ${_this.id}, name: ${_this.name}, category: ${_this.category}, projects: ${_this.projects}, ownerAgentId: ${_this.ownerAgentId}, cadence: ${_this.cadence}, itemName: ${_this.itemName}, enabled: ${_this.enabled}, nextDueAt: ${_this.nextDueAt})';
}


}

/// @nodoc
abstract mixin class $SesoriCalendarDutyCopyWith<$Res>  {
  factory $SesoriCalendarDutyCopyWith(SesoriCalendarDuty value, $Res Function(SesoriCalendarDuty) _then) = _$SesoriCalendarDutyCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? category, List<String> projects, String? ownerAgentId, SesoriDutyCadence cadence, String itemName, bool enabled, int? nextDueAt
});




}
/// @nodoc
class _$SesoriCalendarDutyCopyWithImpl<$Res>
    implements $SesoriCalendarDutyCopyWith<$Res> {
  _$SesoriCalendarDutyCopyWithImpl(this._self, this._then);

  final SesoriCalendarDuty _self;
  final $Res Function(SesoriCalendarDuty) _then;

/// Create a copy of SesoriCalendarDuty
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? category = freezed,Object? projects = null,Object? ownerAgentId = freezed,Object? cadence = null,Object? itemName = null,Object? enabled = null,Object? nextDueAt = freezed,}) {
  return _then(SesoriCalendarDuty(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,projects: null == projects ? _self.projects : projects // ignore: cast_nullable_to_non_nullable
as List<String>,ownerAgentId: freezed == ownerAgentId ? _self.ownerAgentId : ownerAgentId // ignore: cast_nullable_to_non_nullable
as String?,cadence: null == cadence ? _self.cadence : cadence // ignore: cast_nullable_to_non_nullable
as SesoriDutyCadence,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,nextDueAt: freezed == nextDueAt ? _self.nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriCalendarDuty implements SesoriCalendarDuty {
  const _SesoriCalendarDuty({required this.id, required this.name, required this.category, required  List<String> projects, required this.ownerAgentId, required this.cadence, required this.itemName, required this.enabled, required this.nextDueAt}): _projects = projects;
  factory _SesoriCalendarDuty.fromJson(Map<String, dynamic> json) => _$SesoriCalendarDutyFromJson(json);

@override final  String id;
@override final  String name;
/// The generic kind of work the duty is, such as Maintenance or SEO.
@override final  String? category;
/// The project folders the duty targets; possibly empty.
 final  List<String> _projects;
/// The project folders the duty targets; possibly empty.
@override List<String> get projects {
  if (_projects is EqualUnmodifiableListView) return _projects;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_projects);
}

/// The agent the duty's work goes to; null for Sesori, the profile's
/// orchestrator.
@override final  String? ownerAgentId;
@override final  SesoriDutyCadence cadence;
/// The name of the work item each fire adds.
@override final  String itemName;
@override final  bool enabled;
/// UTC milliseconds; null once a one-off duty has fired or while the
/// duty is off.
@override final  int? nextDueAt;

/// Create a copy of SesoriCalendarDuty
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriCalendarDutyCopyWith<_SesoriCalendarDuty> get copyWith => __$SesoriCalendarDutyCopyWithImpl<_SesoriCalendarDuty>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriCalendarDutyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriCalendarDuty&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.category, category) || other.category == category)&&const DeepCollectionEquality().equals(other.projects, _projects)&&(identical(other.ownerAgentId, ownerAgentId) || other.ownerAgentId == ownerAgentId)&&(identical(other.cadence, cadence) || other.cadence == cadence)&&(identical(other.itemName, itemName) || other.itemName == itemName)&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.nextDueAt, nextDueAt) || other.nextDueAt == nextDueAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,category,const DeepCollectionEquality().hash(_projects),ownerAgentId,cadence,itemName,enabled,nextDueAt);
}

@override
String toString() {
    return 'SesoriCalendarDuty(id: $id, name: $name, category: $category, projects: $projects, ownerAgentId: $ownerAgentId, cadence: $cadence, itemName: $itemName, enabled: $enabled, nextDueAt: $nextDueAt)';
}


}

/// @nodoc
abstract mixin class _$SesoriCalendarDutyCopyWith<$Res> implements $SesoriCalendarDutyCopyWith<$Res> {
  factory _$SesoriCalendarDutyCopyWith(_SesoriCalendarDuty value, $Res Function(_SesoriCalendarDuty) _then) = __$SesoriCalendarDutyCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? category, List<String> projects, String? ownerAgentId, SesoriDutyCadence cadence, String itemName, bool enabled, int? nextDueAt
});




}
/// @nodoc
class __$SesoriCalendarDutyCopyWithImpl<$Res>
    implements _$SesoriCalendarDutyCopyWith<$Res> {
  __$SesoriCalendarDutyCopyWithImpl(this._self, this._then);

  final _SesoriCalendarDuty _self;
  final $Res Function(_SesoriCalendarDuty) _then;

/// Create a copy of SesoriCalendarDuty
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? category = freezed,Object? projects = null,Object? ownerAgentId = freezed,Object? cadence = null,Object? itemName = null,Object? enabled = null,Object? nextDueAt = freezed,}) {
  return _then(_SesoriCalendarDuty(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,projects: null == projects ? _self._projects : projects // ignore: cast_nullable_to_non_nullable
as List<String>,ownerAgentId: freezed == ownerAgentId ? _self.ownerAgentId : ownerAgentId // ignore: cast_nullable_to_non_nullable
as String?,cadence: null == cadence ? _self.cadence : cadence // ignore: cast_nullable_to_non_nullable
as SesoriDutyCadence,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,nextDueAt: freezed == nextDueAt ? _self.nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

SesoriDutyCadence _$SesoriDutyCadenceFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'scheduled':
          return SesoriDutyCadenceScheduled.fromJson(
            json
          );
                case 'script':
          return SesoriDutyCadenceScript.fromJson(
            json
          );
        
          default:
            return SesoriDutyCadenceUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriDutyCadence {



  /// Serializes this SesoriDutyCadence to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriDutyCadence);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriDutyCadence()';
}


}





/// @nodoc
@JsonSerializable()

class SesoriDutyCadenceScheduled implements SesoriDutyCadence {
  const SesoriDutyCadenceScheduled({required this.schedule, required this.timeZone,  String? $type}): $type = $type ?? 'scheduled';
  factory SesoriDutyCadenceScheduled.fromJson(Map<String, dynamic> json) => _$SesoriDutyCadenceScheduledFromJson(json);

 final  TaskSchedule schedule;
 final  String timeZone;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriDutyCadenceScheduledToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriDutyCadenceScheduled&&(identical(other.schedule, schedule) || other.schedule == schedule)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,schedule,timeZone);
}

@override
String toString() {
    return 'SesoriDutyCadence.scheduled(schedule: $schedule, timeZone: $timeZone)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriDutyCadenceScript implements SesoriDutyCadence {
  const SesoriDutyCadenceScript({required this.everyMinutes,  String? $type}): $type = $type ?? 'script';
  factory SesoriDutyCadenceScript.fromJson(Map<String, dynamic> json) => _$SesoriDutyCadenceScriptFromJson(json);

 final  int everyMinutes;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriDutyCadenceScriptToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriDutyCadenceScript&&(identical(other.everyMinutes, everyMinutes) || other.everyMinutes == everyMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,everyMinutes);
}

@override
String toString() {
    return 'SesoriDutyCadence.script(everyMinutes: $everyMinutes)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriDutyCadenceUnknown implements SesoriDutyCadence {
  const SesoriDutyCadenceUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriDutyCadenceUnknown.fromJson(Map<String, dynamic> json) => _$SesoriDutyCadenceUnknownFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriDutyCadenceUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriDutyCadenceUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriDutyCadence.unknown()';
}


}





/// @nodoc
mixin _$SesoriDutyOccurrence {

 String get dutyId;/// UTC milliseconds.
 int get at;
/// Create a copy of SesoriDutyOccurrence
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriDutyOccurrenceCopyWith<SesoriDutyOccurrence> get copyWith => _$SesoriDutyOccurrenceCopyWithImpl<SesoriDutyOccurrence>(this as SesoriDutyOccurrence, _$identity);

  /// Serializes this SesoriDutyOccurrence to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriDutyOccurrence;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriDutyOccurrence&&(identical(other.dutyId, _this.dutyId) || other.dutyId == _this.dutyId)&&(identical(other.at, _this.at) || other.at == _this.at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriDutyOccurrence;
  return Object.hash(runtimeType,_this.dutyId,_this.at);
}

@override
String toString() {
  final _this = this as SesoriDutyOccurrence;
  return 'SesoriDutyOccurrence(dutyId: ${_this.dutyId}, at: ${_this.at})';
}


}

/// @nodoc
abstract mixin class $SesoriDutyOccurrenceCopyWith<$Res>  {
  factory $SesoriDutyOccurrenceCopyWith(SesoriDutyOccurrence value, $Res Function(SesoriDutyOccurrence) _then) = _$SesoriDutyOccurrenceCopyWithImpl;
@useResult
$Res call({
 String dutyId, int at
});




}
/// @nodoc
class _$SesoriDutyOccurrenceCopyWithImpl<$Res>
    implements $SesoriDutyOccurrenceCopyWith<$Res> {
  _$SesoriDutyOccurrenceCopyWithImpl(this._self, this._then);

  final SesoriDutyOccurrence _self;
  final $Res Function(SesoriDutyOccurrence) _then;

/// Create a copy of SesoriDutyOccurrence
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? dutyId = null,Object? at = null,}) {
  return _then(SesoriDutyOccurrence(
dutyId: null == dutyId ? _self.dutyId : dutyId // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriDutyOccurrence implements SesoriDutyOccurrence {
  const _SesoriDutyOccurrence({required this.dutyId, required this.at});
  factory _SesoriDutyOccurrence.fromJson(Map<String, dynamic> json) => _$SesoriDutyOccurrenceFromJson(json);

@override final  String dutyId;
/// UTC milliseconds.
@override final  int at;

/// Create a copy of SesoriDutyOccurrence
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriDutyOccurrenceCopyWith<_SesoriDutyOccurrence> get copyWith => __$SesoriDutyOccurrenceCopyWithImpl<_SesoriDutyOccurrence>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriDutyOccurrenceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriDutyOccurrence&&(identical(other.dutyId, dutyId) || other.dutyId == dutyId)&&(identical(other.at, at) || other.at == at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,dutyId,at);
}

@override
String toString() {
    return 'SesoriDutyOccurrence(dutyId: $dutyId, at: $at)';
}


}

/// @nodoc
abstract mixin class _$SesoriDutyOccurrenceCopyWith<$Res> implements $SesoriDutyOccurrenceCopyWith<$Res> {
  factory _$SesoriDutyOccurrenceCopyWith(_SesoriDutyOccurrence value, $Res Function(_SesoriDutyOccurrence) _then) = __$SesoriDutyOccurrenceCopyWithImpl;
@override @useResult
$Res call({
 String dutyId, int at
});




}
/// @nodoc
class __$SesoriDutyOccurrenceCopyWithImpl<$Res>
    implements _$SesoriDutyOccurrenceCopyWith<$Res> {
  __$SesoriDutyOccurrenceCopyWithImpl(this._self, this._then);

  final _SesoriDutyOccurrence _self;
  final $Res Function(_SesoriDutyOccurrence) _then;

/// Create a copy of SesoriDutyOccurrence
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dutyId = null,Object? at = null,}) {
  return _then(_SesoriDutyOccurrence(
dutyId: null == dutyId ? _self.dutyId : dutyId // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
