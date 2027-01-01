// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_notice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
SesoriNotice _$SesoriNoticeFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'harnessSet':
          return SesoriNoticeHarnessSet.fromJson(
            json
          );
                case 'agentMessage':
          return SesoriNoticeAgentMessage.fromJson(
            json
          );
                case 'workChanged':
          return SesoriNoticeWorkChanged.fromJson(
            json
          );
                case 'dutyFired':
          return SesoriNoticeDutyFired.fromJson(
            json
          );
                case 'dutyOutputAdded':
          return SesoriNoticeDutyOutputAdded.fromJson(
            json
          );
                case 'skillLearned':
          return SesoriNoticeSkillLearned.fromJson(
            json
          );
                case 'reassignDuties':
          return SesoriNoticeReassignDuties.fromJson(
            json
          );
                case 'dutyScriptFailing':
          return SesoriNoticeDutyScriptFailing.fromJson(
            json
          );
                case 'sesoriRestarted':
          return SesoriNoticeSesoriRestarted.fromJson(
            json
          );
                case 'harnessChanged':
          return SesoriNoticeHarnessChanged.fromJson(
            json
          );
                case 'questionGuidance':
          return SesoriNoticeQuestionGuidance.fromJson(
            json
          );
                case 'checkIn':
          return SesoriNoticeCheckIn.fromJson(
            json
          );
                case 'pagesAnswered':
          return SesoriNoticePagesAnswered.fromJson(
            json
          );
                case 'todoQuestion':
          return SesoriNoticeTodoQuestion.fromJson(
            json
          );
                case 'bridgeRestarted':
          return SesoriNoticeBridgeRestarted.fromJson(
            json
          );
                case 'continueWork':
          return SesoriNoticeContinueWork.fromJson(
            json
          );
                case 'agentStalled':
          return SesoriNoticeAgentStalled.fromJson(
            json
          );
                case 'failure':
          return SesoriNoticeFailure.fromJson(
            json
          );
                case 'oneOffTaskEnded':
          return SesoriNoticeOneOffTaskEnded.fromJson(
            json
          );
                case 'formsDeclined':
          return SesoriNoticeFormsDeclined.fromJson(
            json
          );
        
          default:
            return SesoriNoticeUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriNotice {



  /// Serializes this SesoriNotice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNotice);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice()';
}


}

/// @nodoc
class $SesoriNoticeCopyWith<$Res>  {
$SesoriNoticeCopyWith(SesoriNotice _, $Res Function(SesoriNotice) __);
}



/// @nodoc
@JsonSerializable()

class SesoriNoticeHarnessSet implements SesoriNotice {
  const SesoriNoticeHarnessSet({required this.pluginId, required this.harnessName,  String? $type}): $type = $type ?? 'harnessSet';
  factory SesoriNoticeHarnessSet.fromJson(Map<String, dynamic> json) => _$SesoriNoticeHarnessSetFromJson(json);

 final  String pluginId;
 final  String harnessName;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeHarnessSetCopyWith<SesoriNoticeHarnessSet> get copyWith => _$SesoriNoticeHarnessSetCopyWithImpl<SesoriNoticeHarnessSet>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeHarnessSetToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeHarnessSet&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.harnessName, harnessName) || other.harnessName == harnessName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,harnessName);
}

@override
String toString() {
    return 'SesoriNotice.harnessSet(pluginId: $pluginId, harnessName: $harnessName)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeHarnessSetCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeHarnessSetCopyWith(SesoriNoticeHarnessSet value, $Res Function(SesoriNoticeHarnessSet) _then) = _$SesoriNoticeHarnessSetCopyWithImpl;
@useResult
$Res call({
 String pluginId, String harnessName
});




}
/// @nodoc
class _$SesoriNoticeHarnessSetCopyWithImpl<$Res>
    implements $SesoriNoticeHarnessSetCopyWith<$Res> {
  _$SesoriNoticeHarnessSetCopyWithImpl(this._self, this._then);

  final SesoriNoticeHarnessSet _self;
  final $Res Function(SesoriNoticeHarnessSet) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? harnessName = null,}) {
  return _then(SesoriNoticeHarnessSet(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,harnessName: null == harnessName ? _self.harnessName : harnessName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeAgentMessage implements SesoriNotice {
  const SesoriNoticeAgentMessage({required  List<String> messageIds, required this.agentId, required this.agentName, required this.direction,  String? $type}): _messageIds = messageIds,$type = $type ?? 'agentMessage';
  factory SesoriNoticeAgentMessage.fromJson(Map<String, dynamic> json) => _$SesoriNoticeAgentMessageFromJson(json);

 final  List<String> _messageIds;
 List<String> get messageIds {
  if (_messageIds is EqualUnmodifiableListView) return _messageIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messageIds);
}

 final  String agentId;
 final  String agentName;
 final  SesoriMessageDirection direction;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeAgentMessageCopyWith<SesoriNoticeAgentMessage> get copyWith => _$SesoriNoticeAgentMessageCopyWithImpl<SesoriNoticeAgentMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeAgentMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeAgentMessage&&const DeepCollectionEquality().equals(other.messageIds, _messageIds)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&(identical(other.direction, direction) || other.direction == direction));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_messageIds),agentId,agentName,direction);
}

@override
String toString() {
    return 'SesoriNotice.agentMessage(messageIds: $messageIds, agentId: $agentId, agentName: $agentName, direction: $direction)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeAgentMessageCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeAgentMessageCopyWith(SesoriNoticeAgentMessage value, $Res Function(SesoriNoticeAgentMessage) _then) = _$SesoriNoticeAgentMessageCopyWithImpl;
@useResult
$Res call({
 List<String> messageIds, String agentId, String agentName, SesoriMessageDirection direction
});




}
/// @nodoc
class _$SesoriNoticeAgentMessageCopyWithImpl<$Res>
    implements $SesoriNoticeAgentMessageCopyWith<$Res> {
  _$SesoriNoticeAgentMessageCopyWithImpl(this._self, this._then);

  final SesoriNoticeAgentMessage _self;
  final $Res Function(SesoriNoticeAgentMessage) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? messageIds = null,Object? agentId = null,Object? agentName = null,Object? direction = null,}) {
  return _then(SesoriNoticeAgentMessage(
messageIds: null == messageIds ? _self._messageIds : messageIds // ignore: cast_nullable_to_non_nullable
as List<String>,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as SesoriMessageDirection,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeWorkChanged implements SesoriNotice {
  const SesoriNoticeWorkChanged({required this.agentId, required this.agentName, required  List<SesoriWorkItemRef> items,  String? $type}): _items = items,$type = $type ?? 'workChanged';
  factory SesoriNoticeWorkChanged.fromJson(Map<String, dynamic> json) => _$SesoriNoticeWorkChangedFromJson(json);

 final  String agentId;
 final  String agentName;
 final  List<SesoriWorkItemRef> _items;
 List<SesoriWorkItemRef> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeWorkChangedCopyWith<SesoriNoticeWorkChanged> get copyWith => _$SesoriNoticeWorkChangedCopyWithImpl<SesoriNoticeWorkChanged>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeWorkChangedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeWorkChanged&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,agentName,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'SesoriNotice.workChanged(agentId: $agentId, agentName: $agentName, items: $items)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeWorkChangedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeWorkChangedCopyWith(SesoriNoticeWorkChanged value, $Res Function(SesoriNoticeWorkChanged) _then) = _$SesoriNoticeWorkChangedCopyWithImpl;
@useResult
$Res call({
 String agentId, String agentName, List<SesoriWorkItemRef> items
});




}
/// @nodoc
class _$SesoriNoticeWorkChangedCopyWithImpl<$Res>
    implements $SesoriNoticeWorkChangedCopyWith<$Res> {
  _$SesoriNoticeWorkChangedCopyWithImpl(this._self, this._then);

  final SesoriNoticeWorkChanged _self;
  final $Res Function(SesoriNoticeWorkChanged) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? agentName = null,Object? items = null,}) {
  return _then(SesoriNoticeWorkChanged(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItemRef>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeDutyFired implements SesoriNotice {
  const SesoriNoticeDutyFired({required this.dutyName, required this.itemName, required this.subtaskCount,  String? $type}): $type = $type ?? 'dutyFired';
  factory SesoriNoticeDutyFired.fromJson(Map<String, dynamic> json) => _$SesoriNoticeDutyFiredFromJson(json);

 final  String dutyName;
 final  String itemName;
 final  int subtaskCount;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeDutyFiredCopyWith<SesoriNoticeDutyFired> get copyWith => _$SesoriNoticeDutyFiredCopyWithImpl<SesoriNoticeDutyFired>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeDutyFiredToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeDutyFired&&(identical(other.dutyName, dutyName) || other.dutyName == dutyName)&&(identical(other.itemName, itemName) || other.itemName == itemName)&&(identical(other.subtaskCount, subtaskCount) || other.subtaskCount == subtaskCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,dutyName,itemName,subtaskCount);
}

@override
String toString() {
    return 'SesoriNotice.dutyFired(dutyName: $dutyName, itemName: $itemName, subtaskCount: $subtaskCount)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeDutyFiredCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeDutyFiredCopyWith(SesoriNoticeDutyFired value, $Res Function(SesoriNoticeDutyFired) _then) = _$SesoriNoticeDutyFiredCopyWithImpl;
@useResult
$Res call({
 String dutyName, String itemName, int subtaskCount
});




}
/// @nodoc
class _$SesoriNoticeDutyFiredCopyWithImpl<$Res>
    implements $SesoriNoticeDutyFiredCopyWith<$Res> {
  _$SesoriNoticeDutyFiredCopyWithImpl(this._self, this._then);

  final SesoriNoticeDutyFired _self;
  final $Res Function(SesoriNoticeDutyFired) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? dutyName = null,Object? itemName = null,Object? subtaskCount = null,}) {
  return _then(SesoriNoticeDutyFired(
dutyName: null == dutyName ? _self.dutyName : dutyName // ignore: cast_nullable_to_non_nullable
as String,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,subtaskCount: null == subtaskCount ? _self.subtaskCount : subtaskCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeDutyOutputAdded implements SesoriNotice {
  const SesoriNoticeDutyOutputAdded({required this.dutyName, required this.itemName,  String? $type}): $type = $type ?? 'dutyOutputAdded';
  factory SesoriNoticeDutyOutputAdded.fromJson(Map<String, dynamic> json) => _$SesoriNoticeDutyOutputAddedFromJson(json);

 final  String dutyName;
 final  String itemName;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeDutyOutputAddedCopyWith<SesoriNoticeDutyOutputAdded> get copyWith => _$SesoriNoticeDutyOutputAddedCopyWithImpl<SesoriNoticeDutyOutputAdded>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeDutyOutputAddedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeDutyOutputAdded&&(identical(other.dutyName, dutyName) || other.dutyName == dutyName)&&(identical(other.itemName, itemName) || other.itemName == itemName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,dutyName,itemName);
}

@override
String toString() {
    return 'SesoriNotice.dutyOutputAdded(dutyName: $dutyName, itemName: $itemName)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeDutyOutputAddedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeDutyOutputAddedCopyWith(SesoriNoticeDutyOutputAdded value, $Res Function(SesoriNoticeDutyOutputAdded) _then) = _$SesoriNoticeDutyOutputAddedCopyWithImpl;
@useResult
$Res call({
 String dutyName, String itemName
});




}
/// @nodoc
class _$SesoriNoticeDutyOutputAddedCopyWithImpl<$Res>
    implements $SesoriNoticeDutyOutputAddedCopyWith<$Res> {
  _$SesoriNoticeDutyOutputAddedCopyWithImpl(this._self, this._then);

  final SesoriNoticeDutyOutputAdded _self;
  final $Res Function(SesoriNoticeDutyOutputAdded) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? dutyName = null,Object? itemName = null,}) {
  return _then(SesoriNoticeDutyOutputAdded(
dutyName: null == dutyName ? _self.dutyName : dutyName // ignore: cast_nullable_to_non_nullable
as String,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeSkillLearned implements SesoriNotice {
  const SesoriNoticeSkillLearned({required this.skillId, required this.name, required this.agentId, required this.agentName,  String? $type}): $type = $type ?? 'skillLearned';
  factory SesoriNoticeSkillLearned.fromJson(Map<String, dynamic> json) => _$SesoriNoticeSkillLearnedFromJson(json);

 final  String skillId;
 final  String name;
 final  String agentId;
 final  String agentName;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeSkillLearnedCopyWith<SesoriNoticeSkillLearned> get copyWith => _$SesoriNoticeSkillLearnedCopyWithImpl<SesoriNoticeSkillLearned>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeSkillLearnedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeSkillLearned&&(identical(other.skillId, skillId) || other.skillId == skillId)&&(identical(other.name, name) || other.name == name)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,skillId,name,agentId,agentName);
}

@override
String toString() {
    return 'SesoriNotice.skillLearned(skillId: $skillId, name: $name, agentId: $agentId, agentName: $agentName)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeSkillLearnedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeSkillLearnedCopyWith(SesoriNoticeSkillLearned value, $Res Function(SesoriNoticeSkillLearned) _then) = _$SesoriNoticeSkillLearnedCopyWithImpl;
@useResult
$Res call({
 String skillId, String name, String agentId, String agentName
});




}
/// @nodoc
class _$SesoriNoticeSkillLearnedCopyWithImpl<$Res>
    implements $SesoriNoticeSkillLearnedCopyWith<$Res> {
  _$SesoriNoticeSkillLearnedCopyWithImpl(this._self, this._then);

  final SesoriNoticeSkillLearned _self;
  final $Res Function(SesoriNoticeSkillLearned) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? skillId = null,Object? name = null,Object? agentId = null,Object? agentName = null,}) {
  return _then(SesoriNoticeSkillLearned(
skillId: null == skillId ? _self.skillId : skillId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeReassignDuties implements SesoriNotice {
  const SesoriNoticeReassignDuties({required  List<String> dutyIds,  String? $type}): _dutyIds = dutyIds,$type = $type ?? 'reassignDuties';
  factory SesoriNoticeReassignDuties.fromJson(Map<String, dynamic> json) => _$SesoriNoticeReassignDutiesFromJson(json);

 final  List<String> _dutyIds;
 List<String> get dutyIds {
  if (_dutyIds is EqualUnmodifiableListView) return _dutyIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dutyIds);
}


@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeReassignDutiesCopyWith<SesoriNoticeReassignDuties> get copyWith => _$SesoriNoticeReassignDutiesCopyWithImpl<SesoriNoticeReassignDuties>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeReassignDutiesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeReassignDuties&&const DeepCollectionEquality().equals(other.dutyIds, _dutyIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_dutyIds));
}

@override
String toString() {
    return 'SesoriNotice.reassignDuties(dutyIds: $dutyIds)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeReassignDutiesCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeReassignDutiesCopyWith(SesoriNoticeReassignDuties value, $Res Function(SesoriNoticeReassignDuties) _then) = _$SesoriNoticeReassignDutiesCopyWithImpl;
@useResult
$Res call({
 List<String> dutyIds
});




}
/// @nodoc
class _$SesoriNoticeReassignDutiesCopyWithImpl<$Res>
    implements $SesoriNoticeReassignDutiesCopyWith<$Res> {
  _$SesoriNoticeReassignDutiesCopyWithImpl(this._self, this._then);

  final SesoriNoticeReassignDuties _self;
  final $Res Function(SesoriNoticeReassignDuties) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? dutyIds = null,}) {
  return _then(SesoriNoticeReassignDuties(
dutyIds: null == dutyIds ? _self._dutyIds : dutyIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeDutyScriptFailing implements SesoriNotice {
  const SesoriNoticeDutyScriptFailing({required this.dutyId, required  List<String> lastLines,  String? $type}): _lastLines = lastLines,$type = $type ?? 'dutyScriptFailing';
  factory SesoriNoticeDutyScriptFailing.fromJson(Map<String, dynamic> json) => _$SesoriNoticeDutyScriptFailingFromJson(json);

 final  String dutyId;
 final  List<String> _lastLines;
 List<String> get lastLines {
  if (_lastLines is EqualUnmodifiableListView) return _lastLines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lastLines);
}


@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeDutyScriptFailingCopyWith<SesoriNoticeDutyScriptFailing> get copyWith => _$SesoriNoticeDutyScriptFailingCopyWithImpl<SesoriNoticeDutyScriptFailing>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeDutyScriptFailingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeDutyScriptFailing&&(identical(other.dutyId, dutyId) || other.dutyId == dutyId)&&const DeepCollectionEquality().equals(other.lastLines, _lastLines));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,dutyId,const DeepCollectionEquality().hash(_lastLines));
}

@override
String toString() {
    return 'SesoriNotice.dutyScriptFailing(dutyId: $dutyId, lastLines: $lastLines)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeDutyScriptFailingCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeDutyScriptFailingCopyWith(SesoriNoticeDutyScriptFailing value, $Res Function(SesoriNoticeDutyScriptFailing) _then) = _$SesoriNoticeDutyScriptFailingCopyWithImpl;
@useResult
$Res call({
 String dutyId, List<String> lastLines
});




}
/// @nodoc
class _$SesoriNoticeDutyScriptFailingCopyWithImpl<$Res>
    implements $SesoriNoticeDutyScriptFailingCopyWith<$Res> {
  _$SesoriNoticeDutyScriptFailingCopyWithImpl(this._self, this._then);

  final SesoriNoticeDutyScriptFailing _self;
  final $Res Function(SesoriNoticeDutyScriptFailing) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? dutyId = null,Object? lastLines = null,}) {
  return _then(SesoriNoticeDutyScriptFailing(
dutyId: null == dutyId ? _self.dutyId : dutyId // ignore: cast_nullable_to_non_nullable
as String,lastLines: null == lastLines ? _self._lastLines : lastLines // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeSesoriRestarted implements SesoriNotice {
  const SesoriNoticeSesoriRestarted({required this.pluginId, required this.harnessName,  String? $type}): $type = $type ?? 'sesoriRestarted';
  factory SesoriNoticeSesoriRestarted.fromJson(Map<String, dynamic> json) => _$SesoriNoticeSesoriRestartedFromJson(json);

 final  String pluginId;
 final  String harnessName;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeSesoriRestartedCopyWith<SesoriNoticeSesoriRestarted> get copyWith => _$SesoriNoticeSesoriRestartedCopyWithImpl<SesoriNoticeSesoriRestarted>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeSesoriRestartedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeSesoriRestarted&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.harnessName, harnessName) || other.harnessName == harnessName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,harnessName);
}

@override
String toString() {
    return 'SesoriNotice.sesoriRestarted(pluginId: $pluginId, harnessName: $harnessName)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeSesoriRestartedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeSesoriRestartedCopyWith(SesoriNoticeSesoriRestarted value, $Res Function(SesoriNoticeSesoriRestarted) _then) = _$SesoriNoticeSesoriRestartedCopyWithImpl;
@useResult
$Res call({
 String pluginId, String harnessName
});




}
/// @nodoc
class _$SesoriNoticeSesoriRestartedCopyWithImpl<$Res>
    implements $SesoriNoticeSesoriRestartedCopyWith<$Res> {
  _$SesoriNoticeSesoriRestartedCopyWithImpl(this._self, this._then);

  final SesoriNoticeSesoriRestarted _self;
  final $Res Function(SesoriNoticeSesoriRestarted) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? harnessName = null,}) {
  return _then(SesoriNoticeSesoriRestarted(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,harnessName: null == harnessName ? _self.harnessName : harnessName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeHarnessChanged implements SesoriNotice {
  const SesoriNoticeHarnessChanged({required this.pluginId, required this.harnessName, required this.previousSessionId,  String? $type}): $type = $type ?? 'harnessChanged';
  factory SesoriNoticeHarnessChanged.fromJson(Map<String, dynamic> json) => _$SesoriNoticeHarnessChangedFromJson(json);

 final  String pluginId;
 final  String harnessName;
 final  String previousSessionId;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeHarnessChangedCopyWith<SesoriNoticeHarnessChanged> get copyWith => _$SesoriNoticeHarnessChangedCopyWithImpl<SesoriNoticeHarnessChanged>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeHarnessChangedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeHarnessChanged&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.harnessName, harnessName) || other.harnessName == harnessName)&&(identical(other.previousSessionId, previousSessionId) || other.previousSessionId == previousSessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,harnessName,previousSessionId);
}

@override
String toString() {
    return 'SesoriNotice.harnessChanged(pluginId: $pluginId, harnessName: $harnessName, previousSessionId: $previousSessionId)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeHarnessChangedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeHarnessChangedCopyWith(SesoriNoticeHarnessChanged value, $Res Function(SesoriNoticeHarnessChanged) _then) = _$SesoriNoticeHarnessChangedCopyWithImpl;
@useResult
$Res call({
 String pluginId, String harnessName, String previousSessionId
});




}
/// @nodoc
class _$SesoriNoticeHarnessChangedCopyWithImpl<$Res>
    implements $SesoriNoticeHarnessChangedCopyWith<$Res> {
  _$SesoriNoticeHarnessChangedCopyWithImpl(this._self, this._then);

  final SesoriNoticeHarnessChanged _self;
  final $Res Function(SesoriNoticeHarnessChanged) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? harnessName = null,Object? previousSessionId = null,}) {
  return _then(SesoriNoticeHarnessChanged(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,harnessName: null == harnessName ? _self.harnessName : harnessName // ignore: cast_nullable_to_non_nullable
as String,previousSessionId: null == previousSessionId ? _self.previousSessionId : previousSessionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeQuestionGuidance implements SesoriNotice {
  const SesoriNoticeQuestionGuidance({ String? $type}): $type = $type ?? 'questionGuidance';
  factory SesoriNoticeQuestionGuidance.fromJson(Map<String, dynamic> json) => _$SesoriNoticeQuestionGuidanceFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeQuestionGuidanceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeQuestionGuidance);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice.questionGuidance()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriNoticeCheckIn implements SesoriNotice {
  const SesoriNoticeCheckIn({ String? $type}): $type = $type ?? 'checkIn';
  factory SesoriNoticeCheckIn.fromJson(Map<String, dynamic> json) => _$SesoriNoticeCheckInFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeCheckInToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeCheckIn);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice.checkIn()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriNoticePagesAnswered implements SesoriNotice {
  const SesoriNoticePagesAnswered({required  List<String> pageIds, required  List<String> todoIds,  String? $type}): _pageIds = pageIds,_todoIds = todoIds,$type = $type ?? 'pagesAnswered';
  factory SesoriNoticePagesAnswered.fromJson(Map<String, dynamic> json) => _$SesoriNoticePagesAnsweredFromJson(json);

 final  List<String> _pageIds;
 List<String> get pageIds {
  if (_pageIds is EqualUnmodifiableListView) return _pageIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pageIds);
}

 final  List<String> _todoIds;
 List<String> get todoIds {
  if (_todoIds is EqualUnmodifiableListView) return _todoIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_todoIds);
}


@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticePagesAnsweredCopyWith<SesoriNoticePagesAnswered> get copyWith => _$SesoriNoticePagesAnsweredCopyWithImpl<SesoriNoticePagesAnswered>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticePagesAnsweredToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticePagesAnswered&&const DeepCollectionEquality().equals(other.pageIds, _pageIds)&&const DeepCollectionEquality().equals(other.todoIds, _todoIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_pageIds),const DeepCollectionEquality().hash(_todoIds));
}

@override
String toString() {
    return 'SesoriNotice.pagesAnswered(pageIds: $pageIds, todoIds: $todoIds)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticePagesAnsweredCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticePagesAnsweredCopyWith(SesoriNoticePagesAnswered value, $Res Function(SesoriNoticePagesAnswered) _then) = _$SesoriNoticePagesAnsweredCopyWithImpl;
@useResult
$Res call({
 List<String> pageIds, List<String> todoIds
});




}
/// @nodoc
class _$SesoriNoticePagesAnsweredCopyWithImpl<$Res>
    implements $SesoriNoticePagesAnsweredCopyWith<$Res> {
  _$SesoriNoticePagesAnsweredCopyWithImpl(this._self, this._then);

  final SesoriNoticePagesAnswered _self;
  final $Res Function(SesoriNoticePagesAnswered) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pageIds = null,Object? todoIds = null,}) {
  return _then(SesoriNoticePagesAnswered(
pageIds: null == pageIds ? _self._pageIds : pageIds // ignore: cast_nullable_to_non_nullable
as List<String>,todoIds: null == todoIds ? _self._todoIds : todoIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeTodoQuestion implements SesoriNotice {
  const SesoriNoticeTodoQuestion({required this.todoId, required this.todoTitle, required this.question,  String? $type}): $type = $type ?? 'todoQuestion';
  factory SesoriNoticeTodoQuestion.fromJson(Map<String, dynamic> json) => _$SesoriNoticeTodoQuestionFromJson(json);

 final  String todoId;
 final  String todoTitle;
 final  String question;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeTodoQuestionCopyWith<SesoriNoticeTodoQuestion> get copyWith => _$SesoriNoticeTodoQuestionCopyWithImpl<SesoriNoticeTodoQuestion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeTodoQuestionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeTodoQuestion&&(identical(other.todoId, todoId) || other.todoId == todoId)&&(identical(other.todoTitle, todoTitle) || other.todoTitle == todoTitle)&&(identical(other.question, question) || other.question == question));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,todoId,todoTitle,question);
}

@override
String toString() {
    return 'SesoriNotice.todoQuestion(todoId: $todoId, todoTitle: $todoTitle, question: $question)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeTodoQuestionCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeTodoQuestionCopyWith(SesoriNoticeTodoQuestion value, $Res Function(SesoriNoticeTodoQuestion) _then) = _$SesoriNoticeTodoQuestionCopyWithImpl;
@useResult
$Res call({
 String todoId, String todoTitle, String question
});




}
/// @nodoc
class _$SesoriNoticeTodoQuestionCopyWithImpl<$Res>
    implements $SesoriNoticeTodoQuestionCopyWith<$Res> {
  _$SesoriNoticeTodoQuestionCopyWithImpl(this._self, this._then);

  final SesoriNoticeTodoQuestion _self;
  final $Res Function(SesoriNoticeTodoQuestion) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? todoId = null,Object? todoTitle = null,Object? question = null,}) {
  return _then(SesoriNoticeTodoQuestion(
todoId: null == todoId ? _self.todoId : todoId // ignore: cast_nullable_to_non_nullable
as String,todoTitle: null == todoTitle ? _self.todoTitle : todoTitle // ignore: cast_nullable_to_non_nullable
as String,question: null == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeBridgeRestarted implements SesoriNotice {
  const SesoriNoticeBridgeRestarted({ String? $type}): $type = $type ?? 'bridgeRestarted';
  factory SesoriNoticeBridgeRestarted.fromJson(Map<String, dynamic> json) => _$SesoriNoticeBridgeRestartedFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeBridgeRestartedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeBridgeRestarted);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice.bridgeRestarted()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriNoticeContinueWork implements SesoriNotice {
  const SesoriNoticeContinueWork({required this.agentId, required this.agentName, required  List<SesoriWorkItemRef> items,  String? $type}): _items = items,$type = $type ?? 'continueWork';
  factory SesoriNoticeContinueWork.fromJson(Map<String, dynamic> json) => _$SesoriNoticeContinueWorkFromJson(json);

 final  String agentId;
 final  String agentName;
 final  List<SesoriWorkItemRef> _items;
 List<SesoriWorkItemRef> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeContinueWorkCopyWith<SesoriNoticeContinueWork> get copyWith => _$SesoriNoticeContinueWorkCopyWithImpl<SesoriNoticeContinueWork>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeContinueWorkToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeContinueWork&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,agentName,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'SesoriNotice.continueWork(agentId: $agentId, agentName: $agentName, items: $items)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeContinueWorkCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeContinueWorkCopyWith(SesoriNoticeContinueWork value, $Res Function(SesoriNoticeContinueWork) _then) = _$SesoriNoticeContinueWorkCopyWithImpl;
@useResult
$Res call({
 String agentId, String agentName, List<SesoriWorkItemRef> items
});




}
/// @nodoc
class _$SesoriNoticeContinueWorkCopyWithImpl<$Res>
    implements $SesoriNoticeContinueWorkCopyWith<$Res> {
  _$SesoriNoticeContinueWorkCopyWithImpl(this._self, this._then);

  final SesoriNoticeContinueWork _self;
  final $Res Function(SesoriNoticeContinueWork) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? agentName = null,Object? items = null,}) {
  return _then(SesoriNoticeContinueWork(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItemRef>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeAgentStalled implements SesoriNotice {
  const SesoriNoticeAgentStalled({required this.agentId, required this.agentName, required  List<SesoriWorkItemRef> items,  String? $type}): _items = items,$type = $type ?? 'agentStalled';
  factory SesoriNoticeAgentStalled.fromJson(Map<String, dynamic> json) => _$SesoriNoticeAgentStalledFromJson(json);

 final  String agentId;
 final  String agentName;
 final  List<SesoriWorkItemRef> _items;
 List<SesoriWorkItemRef> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeAgentStalledCopyWith<SesoriNoticeAgentStalled> get copyWith => _$SesoriNoticeAgentStalledCopyWithImpl<SesoriNoticeAgentStalled>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeAgentStalledToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeAgentStalled&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,agentName,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'SesoriNotice.agentStalled(agentId: $agentId, agentName: $agentName, items: $items)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeAgentStalledCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeAgentStalledCopyWith(SesoriNoticeAgentStalled value, $Res Function(SesoriNoticeAgentStalled) _then) = _$SesoriNoticeAgentStalledCopyWithImpl;
@useResult
$Res call({
 String agentId, String agentName, List<SesoriWorkItemRef> items
});




}
/// @nodoc
class _$SesoriNoticeAgentStalledCopyWithImpl<$Res>
    implements $SesoriNoticeAgentStalledCopyWith<$Res> {
  _$SesoriNoticeAgentStalledCopyWithImpl(this._self, this._then);

  final SesoriNoticeAgentStalled _self;
  final $Res Function(SesoriNoticeAgentStalled) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? agentName = null,Object? items = null,}) {
  return _then(SesoriNoticeAgentStalled(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItemRef>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeFailure implements SesoriNotice {
  const SesoriNoticeFailure({ String? $type}): $type = $type ?? 'failure';
  factory SesoriNoticeFailure.fromJson(Map<String, dynamic> json) => _$SesoriNoticeFailureFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeFailureToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeFailure);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice.failure()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriNoticeOneOffTaskEnded implements SesoriNotice {
  const SesoriNoticeOneOffTaskEnded({required this.sessionId, required this.projectId, required this.name, required this.harnessName, required this.done, required this.preview,  String? $type}): $type = $type ?? 'oneOffTaskEnded';
  factory SesoriNoticeOneOffTaskEnded.fromJson(Map<String, dynamic> json) => _$SesoriNoticeOneOffTaskEndedFromJson(json);

 final  String sessionId;
 final  String projectId;
 final  String name;
 final  String harnessName;
 final  bool done;
 final  String preview;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeOneOffTaskEndedCopyWith<SesoriNoticeOneOffTaskEnded> get copyWith => _$SesoriNoticeOneOffTaskEndedCopyWithImpl<SesoriNoticeOneOffTaskEnded>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeOneOffTaskEndedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeOneOffTaskEnded&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.name, name) || other.name == name)&&(identical(other.harnessName, harnessName) || other.harnessName == harnessName)&&(identical(other.done, done) || other.done == done)&&(identical(other.preview, preview) || other.preview == preview));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,projectId,name,harnessName,done,preview);
}

@override
String toString() {
    return 'SesoriNotice.oneOffTaskEnded(sessionId: $sessionId, projectId: $projectId, name: $name, harnessName: $harnessName, done: $done, preview: $preview)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeOneOffTaskEndedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeOneOffTaskEndedCopyWith(SesoriNoticeOneOffTaskEnded value, $Res Function(SesoriNoticeOneOffTaskEnded) _then) = _$SesoriNoticeOneOffTaskEndedCopyWithImpl;
@useResult
$Res call({
 String sessionId, String projectId, String name, String harnessName, bool done, String preview
});




}
/// @nodoc
class _$SesoriNoticeOneOffTaskEndedCopyWithImpl<$Res>
    implements $SesoriNoticeOneOffTaskEndedCopyWith<$Res> {
  _$SesoriNoticeOneOffTaskEndedCopyWithImpl(this._self, this._then);

  final SesoriNoticeOneOffTaskEnded _self;
  final $Res Function(SesoriNoticeOneOffTaskEnded) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? projectId = null,Object? name = null,Object? harnessName = null,Object? done = null,Object? preview = null,}) {
  return _then(SesoriNoticeOneOffTaskEnded(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,harnessName: null == harnessName ? _self.harnessName : harnessName // ignore: cast_nullable_to_non_nullable
as String,done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as bool,preview: null == preview ? _self.preview : preview // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeFormsDeclined implements SesoriNotice {
  const SesoriNoticeFormsDeclined({required  List<SesoriDeclinedForm> forms,  String? $type}): _forms = forms,$type = $type ?? 'formsDeclined';
  factory SesoriNoticeFormsDeclined.fromJson(Map<String, dynamic> json) => _$SesoriNoticeFormsDeclinedFromJson(json);

 final  List<SesoriDeclinedForm> _forms;
 List<SesoriDeclinedForm> get forms {
  if (_forms is EqualUnmodifiableListView) return _forms;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_forms);
}


@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeFormsDeclinedCopyWith<SesoriNoticeFormsDeclined> get copyWith => _$SesoriNoticeFormsDeclinedCopyWithImpl<SesoriNoticeFormsDeclined>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeFormsDeclinedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeFormsDeclined&&const DeepCollectionEquality().equals(other.forms, _forms));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_forms));
}

@override
String toString() {
    return 'SesoriNotice.formsDeclined(forms: $forms)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeFormsDeclinedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeFormsDeclinedCopyWith(SesoriNoticeFormsDeclined value, $Res Function(SesoriNoticeFormsDeclined) _then) = _$SesoriNoticeFormsDeclinedCopyWithImpl;
@useResult
$Res call({
 List<SesoriDeclinedForm> forms
});




}
/// @nodoc
class _$SesoriNoticeFormsDeclinedCopyWithImpl<$Res>
    implements $SesoriNoticeFormsDeclinedCopyWith<$Res> {
  _$SesoriNoticeFormsDeclinedCopyWithImpl(this._self, this._then);

  final SesoriNoticeFormsDeclined _self;
  final $Res Function(SesoriNoticeFormsDeclined) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? forms = null,}) {
  return _then(SesoriNoticeFormsDeclined(
forms: null == forms ? _self._forms : forms // ignore: cast_nullable_to_non_nullable
as List<SesoriDeclinedForm>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeUnknown implements SesoriNotice {
  const SesoriNoticeUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriNoticeUnknown.fromJson(Map<String, dynamic> json) => _$SesoriNoticeUnknownFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice.unknown()';
}


}




// dart format on
