// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'work_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WorkItem {

 String get id; String get name; String? get summary; String? get details;/// In the order they were added.
 List<WorkSubtask> get subtasks; DateTime get createdAt; DateTime get updatedAt; WorkItemState get state;/// The duty that added it; null for one added by hand, or by a duty
/// before items kept it.
 String? get dutyId;/// The question page or To-do whose answer from the user this item is
/// about; null for any other item. That inbox row is the truth: the item
/// copies nothing of it but its title.
 String? get inboxItemId;/// When a script duty last added output to it; null when none did.
 DateTime? get outputAddedAt;/// When get_work_item last showed it in full to its owner after output
/// was added; null when never.
 DateTime? get lastReadAt;
/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkItemCopyWith<WorkItem> get copyWith => _$WorkItemCopyWithImpl<WorkItem>(this as WorkItem, _$identity);

  /// Serializes this WorkItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.details, _this.details) || other.details == _this.details)&&const DeepCollectionEquality().equals(other.subtasks, _this.subtasks)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.dutyId, _this.dutyId) || other.dutyId == _this.dutyId)&&(identical(other.inboxItemId, _this.inboxItemId) || other.inboxItemId == _this.inboxItemId)&&(identical(other.outputAddedAt, _this.outputAddedAt) || other.outputAddedAt == _this.outputAddedAt)&&(identical(other.lastReadAt, _this.lastReadAt) || other.lastReadAt == _this.lastReadAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkItem;
  return Object.hash(runtimeType,_this.id,_this.name,_this.summary,_this.details,const DeepCollectionEquality().hash(_this.subtasks),_this.createdAt,_this.updatedAt,_this.state,_this.dutyId,_this.inboxItemId,_this.outputAddedAt,_this.lastReadAt);
}

@override
String toString() {
  final _this = this as WorkItem;
  return 'WorkItem(id: ${_this.id}, name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details}, subtasks: ${_this.subtasks}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, state: ${_this.state}, dutyId: ${_this.dutyId}, inboxItemId: ${_this.inboxItemId}, outputAddedAt: ${_this.outputAddedAt}, lastReadAt: ${_this.lastReadAt})';
}


}

/// @nodoc
abstract mixin class $WorkItemCopyWith<$Res>  {
  factory $WorkItemCopyWith(WorkItem value, $Res Function(WorkItem) _then) = _$WorkItemCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? summary, String? details, List<WorkSubtask> subtasks, DateTime createdAt, DateTime updatedAt, WorkItemState state, String? dutyId, String? inboxItemId, DateTime? outputAddedAt, DateTime? lastReadAt
});




}
/// @nodoc
class _$WorkItemCopyWithImpl<$Res>
    implements $WorkItemCopyWith<$Res> {
  _$WorkItemCopyWithImpl(this._self, this._then);

  final WorkItem _self;
  final $Res Function(WorkItem) _then;

/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? state = null,Object? dutyId = freezed,Object? inboxItemId = freezed,Object? outputAddedAt = freezed,Object? lastReadAt = freezed,}) {
  return _then(WorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self.subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<WorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as WorkItemState,dutyId: freezed == dutyId ? _self.dutyId : dutyId // ignore: cast_nullable_to_non_nullable
as String?,inboxItemId: freezed == inboxItemId ? _self.inboxItemId : inboxItemId // ignore: cast_nullable_to_non_nullable
as String?,outputAddedAt: freezed == outputAddedAt ? _self.outputAddedAt : outputAddedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkItem extends WorkItem {
  const _WorkItem({required this.id, required this.name, required this.summary, required this.details, required  List<WorkSubtask> subtasks, required this.createdAt, required this.updatedAt, required this.state, required this.dutyId, required this.inboxItemId, required this.outputAddedAt, required this.lastReadAt}): _subtasks = subtasks,super._();
  factory _WorkItem.fromJson(Map<String, dynamic> json) => _$WorkItemFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? summary;
@override final  String? details;
/// In the order they were added.
 final  List<WorkSubtask> _subtasks;
/// In the order they were added.
@override List<WorkSubtask> get subtasks {
  if (_subtasks is EqualUnmodifiableListView) return _subtasks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_subtasks);
}

@override final  DateTime createdAt;
@override final  DateTime updatedAt;
@override final  WorkItemState state;
/// The duty that added it; null for one added by hand, or by a duty
/// before items kept it.
@override final  String? dutyId;
/// The question page or To-do whose answer from the user this item is
/// about; null for any other item. That inbox row is the truth: the item
/// copies nothing of it but its title.
@override final  String? inboxItemId;
/// When a script duty last added output to it; null when none did.
@override final  DateTime? outputAddedAt;
/// When get_work_item last showed it in full to its owner after output
/// was added; null when never.
@override final  DateTime? lastReadAt;

/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkItemCopyWith<_WorkItem> get copyWith => __$WorkItemCopyWithImpl<_WorkItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.details, details) || other.details == details)&&const DeepCollectionEquality().equals(other.subtasks, _subtasks)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.state, state) || other.state == state)&&(identical(other.dutyId, dutyId) || other.dutyId == dutyId)&&(identical(other.inboxItemId, inboxItemId) || other.inboxItemId == inboxItemId)&&(identical(other.outputAddedAt, outputAddedAt) || other.outputAddedAt == outputAddedAt)&&(identical(other.lastReadAt, lastReadAt) || other.lastReadAt == lastReadAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,summary,details,const DeepCollectionEquality().hash(_subtasks),createdAt,updatedAt,state,dutyId,inboxItemId,outputAddedAt,lastReadAt);
}

@override
String toString() {
    return 'WorkItem(id: $id, name: $name, summary: $summary, details: $details, subtasks: $subtasks, createdAt: $createdAt, updatedAt: $updatedAt, state: $state, dutyId: $dutyId, inboxItemId: $inboxItemId, outputAddedAt: $outputAddedAt, lastReadAt: $lastReadAt)';
}


}

/// @nodoc
abstract mixin class _$WorkItemCopyWith<$Res> implements $WorkItemCopyWith<$Res> {
  factory _$WorkItemCopyWith(_WorkItem value, $Res Function(_WorkItem) _then) = __$WorkItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? summary, String? details, List<WorkSubtask> subtasks, DateTime createdAt, DateTime updatedAt, WorkItemState state, String? dutyId, String? inboxItemId, DateTime? outputAddedAt, DateTime? lastReadAt
});




}
/// @nodoc
class __$WorkItemCopyWithImpl<$Res>
    implements _$WorkItemCopyWith<$Res> {
  __$WorkItemCopyWithImpl(this._self, this._then);

  final _WorkItem _self;
  final $Res Function(_WorkItem) _then;

/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? state = null,Object? dutyId = freezed,Object? inboxItemId = freezed,Object? outputAddedAt = freezed,Object? lastReadAt = freezed,}) {
  return _then(_WorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self._subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<WorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as WorkItemState,dutyId: freezed == dutyId ? _self.dutyId : dutyId // ignore: cast_nullable_to_non_nullable
as String?,inboxItemId: freezed == inboxItemId ? _self.inboxItemId : inboxItemId // ignore: cast_nullable_to_non_nullable
as String?,outputAddedAt: freezed == outputAddedAt ? _self.outputAddedAt : outputAddedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

WorkItemState _$WorkItemStateFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'open':
          return WorkItemOpen.fromJson(
            json
          );
                case 'blocked':
          return WorkItemBlocked.fromJson(
            json
          );
                case 'completed':
          return WorkItemCompleted.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'WorkItemState',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$WorkItemState {



  /// Serializes this WorkItemState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkItemState);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WorkItemState()';
}


}





/// @nodoc
@JsonSerializable()

class WorkItemOpen implements WorkItemState {
  const WorkItemOpen({ List<WorkLink> waitedOn = const <WorkLink>[],  String? $type}): _waitedOn = waitedOn,$type = $type ?? 'open';
  factory WorkItemOpen.fromJson(Map<String, dynamic> json) => _$WorkItemOpenFromJson(json);

 final  List<WorkLink> _waitedOn;
@JsonKey() List<WorkLink> get waitedOn {
  if (_waitedOn is EqualUnmodifiableListView) return _waitedOn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_waitedOn);
}


@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$WorkItemOpenToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkItemOpen&&const DeepCollectionEquality().equals(other.waitedOn, _waitedOn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_waitedOn));
}

@override
String toString() {
    return 'WorkItemState.open(waitedOn: $waitedOn)';
}


}




/// @nodoc
@JsonSerializable()

class WorkItemBlocked implements WorkItemState {
  const WorkItemBlocked({required this.block,  String? $type}): $type = $type ?? 'blocked';
  factory WorkItemBlocked.fromJson(Map<String, dynamic> json) => _$WorkItemBlockedFromJson(json);

 final  WorkBlock block;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$WorkItemBlockedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkItemBlocked&&(identical(other.block, block) || other.block == block));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,block);
}

@override
String toString() {
    return 'WorkItemState.blocked(block: $block)';
}


}




/// @nodoc
@JsonSerializable()

class WorkItemCompleted implements WorkItemState {
  const WorkItemCompleted({required this.completion,  String? $type}): $type = $type ?? 'completed';
  factory WorkItemCompleted.fromJson(Map<String, dynamic> json) => _$WorkItemCompletedFromJson(json);

 final  WorkCompletion completion;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$WorkItemCompletedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkItemCompleted&&(identical(other.completion, completion) || other.completion == completion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,completion);
}

@override
String toString() {
    return 'WorkItemState.completed(completion: $completion)';
}


}





/// @nodoc
mixin _$WorkSubtask {

 String get id; String get text;/// Null while the subtask is open.
 DateTime? get completedAt;
/// Create a copy of WorkSubtask
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkSubtaskCopyWith<WorkSubtask> get copyWith => _$WorkSubtaskCopyWithImpl<WorkSubtask>(this as WorkSubtask, _$identity);

  /// Serializes this WorkSubtask to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkSubtask;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkSubtask&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkSubtask;
  return Object.hash(runtimeType,_this.id,_this.text,_this.completedAt);
}

@override
String toString() {
  final _this = this as WorkSubtask;
  return 'WorkSubtask(id: ${_this.id}, text: ${_this.text}, completedAt: ${_this.completedAt})';
}


}

/// @nodoc
abstract mixin class $WorkSubtaskCopyWith<$Res>  {
  factory $WorkSubtaskCopyWith(WorkSubtask value, $Res Function(WorkSubtask) _then) = _$WorkSubtaskCopyWithImpl;
@useResult
$Res call({
 String id, String text, DateTime? completedAt
});




}
/// @nodoc
class _$WorkSubtaskCopyWithImpl<$Res>
    implements $WorkSubtaskCopyWith<$Res> {
  _$WorkSubtaskCopyWithImpl(this._self, this._then);

  final WorkSubtask _self;
  final $Res Function(WorkSubtask) _then;

/// Create a copy of WorkSubtask
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? text = null,Object? completedAt = freezed,}) {
  return _then(WorkSubtask(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkSubtask implements WorkSubtask {
  const _WorkSubtask({required this.id, required this.text, required this.completedAt});
  factory _WorkSubtask.fromJson(Map<String, dynamic> json) => _$WorkSubtaskFromJson(json);

@override final  String id;
@override final  String text;
/// Null while the subtask is open.
@override final  DateTime? completedAt;

/// Create a copy of WorkSubtask
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkSubtaskCopyWith<_WorkSubtask> get copyWith => __$WorkSubtaskCopyWithImpl<_WorkSubtask>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkSubtaskToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkSubtask&&(identical(other.id, id) || other.id == id)&&(identical(other.text, text) || other.text == text)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,text,completedAt);
}

@override
String toString() {
    return 'WorkSubtask(id: $id, text: $text, completedAt: $completedAt)';
}


}

/// @nodoc
abstract mixin class _$WorkSubtaskCopyWith<$Res> implements $WorkSubtaskCopyWith<$Res> {
  factory _$WorkSubtaskCopyWith(_WorkSubtask value, $Res Function(_WorkSubtask) _then) = __$WorkSubtaskCopyWithImpl;
@override @useResult
$Res call({
 String id, String text, DateTime? completedAt
});




}
/// @nodoc
class __$WorkSubtaskCopyWithImpl<$Res>
    implements _$WorkSubtaskCopyWith<$Res> {
  __$WorkSubtaskCopyWithImpl(this._self, this._then);

  final _WorkSubtask _self;
  final $Res Function(_WorkSubtask) _then;

/// Create a copy of WorkSubtask
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? text = null,Object? completedAt = freezed,}) {
  return _then(_WorkSubtask(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$WorkCompletion {

 DateTime get completedAt;/// What the one who completed it said about the outcome, if anything.
 String? get note;
/// Create a copy of WorkCompletion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkCompletionCopyWith<WorkCompletion> get copyWith => _$WorkCompletionCopyWithImpl<WorkCompletion>(this as WorkCompletion, _$identity);

  /// Serializes this WorkCompletion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkCompletion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkCompletion&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkCompletion;
  return Object.hash(runtimeType,_this.completedAt,_this.note);
}

@override
String toString() {
  final _this = this as WorkCompletion;
  return 'WorkCompletion(completedAt: ${_this.completedAt}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $WorkCompletionCopyWith<$Res>  {
  factory $WorkCompletionCopyWith(WorkCompletion value, $Res Function(WorkCompletion) _then) = _$WorkCompletionCopyWithImpl;
@useResult
$Res call({
 DateTime completedAt, String? note
});




}
/// @nodoc
class _$WorkCompletionCopyWithImpl<$Res>
    implements $WorkCompletionCopyWith<$Res> {
  _$WorkCompletionCopyWithImpl(this._self, this._then);

  final WorkCompletion _self;
  final $Res Function(WorkCompletion) _then;

/// Create a copy of WorkCompletion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? completedAt = null,Object? note = freezed,}) {
  return _then(WorkCompletion(
completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkCompletion implements WorkCompletion {
  const _WorkCompletion({required this.completedAt, required this.note});
  factory _WorkCompletion.fromJson(Map<String, dynamic> json) => _$WorkCompletionFromJson(json);

@override final  DateTime completedAt;
/// What the one who completed it said about the outcome, if anything.
@override final  String? note;

/// Create a copy of WorkCompletion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkCompletionCopyWith<_WorkCompletion> get copyWith => __$WorkCompletionCopyWithImpl<_WorkCompletion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkCompletionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkCompletion&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,completedAt,note);
}

@override
String toString() {
    return 'WorkCompletion(completedAt: $completedAt, note: $note)';
}


}

/// @nodoc
abstract mixin class _$WorkCompletionCopyWith<$Res> implements $WorkCompletionCopyWith<$Res> {
  factory _$WorkCompletionCopyWith(_WorkCompletion value, $Res Function(_WorkCompletion) _then) = __$WorkCompletionCopyWithImpl;
@override @useResult
$Res call({
 DateTime completedAt, String? note
});




}
/// @nodoc
class __$WorkCompletionCopyWithImpl<$Res>
    implements _$WorkCompletionCopyWith<$Res> {
  __$WorkCompletionCopyWithImpl(this._self, this._then);

  final _WorkCompletion _self;
  final $Res Function(_WorkCompletion) _then;

/// Create a copy of WorkCompletion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? completedAt = null,Object? note = freezed,}) {
  return _then(_WorkCompletion(
completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$WorkBlock {

 String get reason; DateTime get blockedAt; WorkUnblock get until;
/// Create a copy of WorkBlock
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkBlockCopyWith<WorkBlock> get copyWith => _$WorkBlockCopyWithImpl<WorkBlock>(this as WorkBlock, _$identity);

  /// Serializes this WorkBlock to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkBlock;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkBlock&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.blockedAt, _this.blockedAt) || other.blockedAt == _this.blockedAt)&&(identical(other.until, _this.until) || other.until == _this.until));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkBlock;
  return Object.hash(runtimeType,_this.reason,_this.blockedAt,_this.until);
}

@override
String toString() {
  final _this = this as WorkBlock;
  return 'WorkBlock(reason: ${_this.reason}, blockedAt: ${_this.blockedAt}, until: ${_this.until})';
}


}

/// @nodoc
abstract mixin class $WorkBlockCopyWith<$Res>  {
  factory $WorkBlockCopyWith(WorkBlock value, $Res Function(WorkBlock) _then) = _$WorkBlockCopyWithImpl;
@useResult
$Res call({
 String reason, DateTime blockedAt, WorkUnblock until
});




}
/// @nodoc
class _$WorkBlockCopyWithImpl<$Res>
    implements $WorkBlockCopyWith<$Res> {
  _$WorkBlockCopyWithImpl(this._self, this._then);

  final WorkBlock _self;
  final $Res Function(WorkBlock) _then;

/// Create a copy of WorkBlock
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reason = null,Object? blockedAt = null,Object? until = null,}) {
  return _then(WorkBlock(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,blockedAt: null == blockedAt ? _self.blockedAt : blockedAt // ignore: cast_nullable_to_non_nullable
as DateTime,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as WorkUnblock,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkBlock extends WorkBlock {
  const _WorkBlock({required this.reason, required this.blockedAt, required this.until}): super._();
  factory _WorkBlock.fromJson(Map<String, dynamic> json) => _$WorkBlockFromJson(json);

@override final  String reason;
@override final  DateTime blockedAt;
@override final  WorkUnblock until;

/// Create a copy of WorkBlock
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkBlockCopyWith<_WorkBlock> get copyWith => __$WorkBlockCopyWithImpl<_WorkBlock>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkBlockToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkBlock&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.blockedAt, blockedAt) || other.blockedAt == blockedAt)&&(identical(other.until, until) || other.until == until));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,blockedAt,until);
}

@override
String toString() {
    return 'WorkBlock(reason: $reason, blockedAt: $blockedAt, until: $until)';
}


}

/// @nodoc
abstract mixin class _$WorkBlockCopyWith<$Res> implements $WorkBlockCopyWith<$Res> {
  factory _$WorkBlockCopyWith(_WorkBlock value, $Res Function(_WorkBlock) _then) = __$WorkBlockCopyWithImpl;
@override @useResult
$Res call({
 String reason, DateTime blockedAt, WorkUnblock until
});




}
/// @nodoc
class __$WorkBlockCopyWithImpl<$Res>
    implements _$WorkBlockCopyWith<$Res> {
  __$WorkBlockCopyWithImpl(this._self, this._then);

  final _WorkBlock _self;
  final $Res Function(_WorkBlock) _then;

/// Create a copy of WorkBlock
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? blockedAt = null,Object? until = null,}) {
  return _then(_WorkBlock(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,blockedAt: null == blockedAt ? _self.blockedAt : blockedAt // ignore: cast_nullable_to_non_nullable
as DateTime,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as WorkUnblock,
  ));
}


}

WorkUnblock _$WorkUnblockFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'sesoriDecides':
          return WorkUnblockSesoriDecides.fromJson(
            json
          );
                case 'links':
          return WorkUnblockLinks.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'WorkUnblock',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$WorkUnblock {



  /// Serializes this WorkUnblock to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkUnblock);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WorkUnblock()';
}


}





/// @nodoc
@JsonSerializable()

class WorkUnblockSesoriDecides implements WorkUnblock {
  const WorkUnblockSesoriDecides({ String? $type}): $type = $type ?? 'sesoriDecides';
  factory WorkUnblockSesoriDecides.fromJson(Map<String, dynamic> json) => _$WorkUnblockSesoriDecidesFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$WorkUnblockSesoriDecidesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkUnblockSesoriDecides);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WorkUnblock.sesoriDecides()';
}


}




/// @nodoc
@JsonSerializable()

class WorkUnblockLinks implements WorkUnblock {
  const WorkUnblockLinks({required  List<WorkLink> links,  String? $type}): _links = links,$type = $type ?? 'links';
  factory WorkUnblockLinks.fromJson(Map<String, dynamic> json) => _$WorkUnblockLinksFromJson(json);

 final  List<WorkLink> _links;
 List<WorkLink> get links {
  if (_links is EqualUnmodifiableListView) return _links;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_links);
}


@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$WorkUnblockLinksToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkUnblockLinks&&const DeepCollectionEquality().equals(other.links, _links));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_links));
}

@override
String toString() {
    return 'WorkUnblock.links(links: $links)';
}


}




WorkLink _$WorkLinkFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'pullRequest':
          return WorkLinkPullRequest.fromJson(
            json
          );
                case 'workItem':
          return WorkLinkWorkItem.fromJson(
            json
          );
                case 'todo':
          return WorkLinkTodo.fromJson(
            json
          );
                case 'questionPage':
          return WorkLinkQuestionPage.fromJson(
            json
          );
                case 'time':
          return WorkLinkTime.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'WorkLink',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$WorkLink {

 WorkLinkResolution? get resolution;
/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkCopyWith<WorkLink> get copyWith => _$WorkLinkCopyWithImpl<WorkLink>(this as WorkLink, _$identity);

  /// Serializes this WorkLink to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkLink;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLink&&(identical(other.resolution, _this.resolution) || other.resolution == _this.resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkLink;
  return Object.hash(runtimeType,_this.resolution);
}

@override
String toString() {
  final _this = this as WorkLink;
  return 'WorkLink(resolution: ${_this.resolution})';
}


}

/// @nodoc
abstract mixin class $WorkLinkCopyWith<$Res>  {
  factory $WorkLinkCopyWith(WorkLink value, $Res Function(WorkLink) _then) = _$WorkLinkCopyWithImpl;
@useResult
$Res call({
 WorkLinkResolution? resolution
});


$WorkLinkResolutionCopyWith<$Res>? get resolution;

}
/// @nodoc
class _$WorkLinkCopyWithImpl<$Res>
    implements $WorkLinkCopyWith<$Res> {
  _$WorkLinkCopyWithImpl(this._self, this._then);

  final WorkLink _self;
  final $Res Function(WorkLink) _then;

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? resolution = freezed,}) {
  return _then(_self.copyWith(
resolution: freezed == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as WorkLinkResolution?,
  ));
}
/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLinkResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
    return null;
  }

  return $WorkLinkResolutionCopyWith<$Res>(_self.resolution!, (value) {
    return _then(_self.copyWith(resolution: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class WorkLinkPullRequest extends WorkLink {
  const WorkLinkPullRequest({required this.repo, required this.number, required this.resolution,  String? $type}): $type = $type ?? 'pullRequest',super._();
  factory WorkLinkPullRequest.fromJson(Map<String, dynamic> json) => _$WorkLinkPullRequestFromJson(json);

 final  String repo;
 final  int number;
@override final  WorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkPullRequestCopyWith<WorkLinkPullRequest> get copyWith => _$WorkLinkPullRequestCopyWithImpl<WorkLinkPullRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkLinkPullRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkPullRequest&&(identical(other.repo, repo) || other.repo == repo)&&(identical(other.number, number) || other.number == number)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,repo,number,resolution);
}

@override
String toString() {
    return 'WorkLink.pullRequest(repo: $repo, number: $number, resolution: $resolution)';
}


}

/// @nodoc
abstract mixin class $WorkLinkPullRequestCopyWith<$Res> implements $WorkLinkCopyWith<$Res> {
  factory $WorkLinkPullRequestCopyWith(WorkLinkPullRequest value, $Res Function(WorkLinkPullRequest) _then) = _$WorkLinkPullRequestCopyWithImpl;
@override @useResult
$Res call({
 String repo, int number, WorkLinkResolution? resolution
});


@override $WorkLinkResolutionCopyWith<$Res>? get resolution;

}
/// @nodoc
class _$WorkLinkPullRequestCopyWithImpl<$Res>
    implements $WorkLinkPullRequestCopyWith<$Res> {
  _$WorkLinkPullRequestCopyWithImpl(this._self, this._then);

  final WorkLinkPullRequest _self;
  final $Res Function(WorkLinkPullRequest) _then;

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? repo = null,Object? number = null,Object? resolution = freezed,}) {
  return _then(WorkLinkPullRequest(
repo: null == repo ? _self.repo : repo // ignore: cast_nullable_to_non_nullable
as String,number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,resolution: freezed == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as WorkLinkResolution?,
  ));
}

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLinkResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
    return null;
  }

  return $WorkLinkResolutionCopyWith<$Res>(_self.resolution!, (value) {
    return _then(_self.copyWith(resolution: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class WorkLinkWorkItem extends WorkLink {
  const WorkLinkWorkItem({required this.agentId, required this.itemId, required this.itemName, required this.resolution,  String? $type}): $type = $type ?? 'workItem',super._();
  factory WorkLinkWorkItem.fromJson(Map<String, dynamic> json) => _$WorkLinkWorkItemFromJson(json);

 final  String agentId;
 final  String itemId;
 final  String itemName;
@override final  WorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkWorkItemCopyWith<WorkLinkWorkItem> get copyWith => _$WorkLinkWorkItemCopyWithImpl<WorkLinkWorkItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkLinkWorkItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkWorkItem&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.itemName, itemName) || other.itemName == itemName)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,itemId,itemName,resolution);
}

@override
String toString() {
    return 'WorkLink.workItem(agentId: $agentId, itemId: $itemId, itemName: $itemName, resolution: $resolution)';
}


}

/// @nodoc
abstract mixin class $WorkLinkWorkItemCopyWith<$Res> implements $WorkLinkCopyWith<$Res> {
  factory $WorkLinkWorkItemCopyWith(WorkLinkWorkItem value, $Res Function(WorkLinkWorkItem) _then) = _$WorkLinkWorkItemCopyWithImpl;
@override @useResult
$Res call({
 String agentId, String itemId, String itemName, WorkLinkResolution? resolution
});


@override $WorkLinkResolutionCopyWith<$Res>? get resolution;

}
/// @nodoc
class _$WorkLinkWorkItemCopyWithImpl<$Res>
    implements $WorkLinkWorkItemCopyWith<$Res> {
  _$WorkLinkWorkItemCopyWithImpl(this._self, this._then);

  final WorkLinkWorkItem _self;
  final $Res Function(WorkLinkWorkItem) _then;

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? itemId = null,Object? itemName = null,Object? resolution = freezed,}) {
  return _then(WorkLinkWorkItem(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,resolution: freezed == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as WorkLinkResolution?,
  ));
}

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLinkResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
    return null;
  }

  return $WorkLinkResolutionCopyWith<$Res>(_self.resolution!, (value) {
    return _then(_self.copyWith(resolution: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class WorkLinkTodo extends WorkLink {
  const WorkLinkTodo({required this.todoId, required this.title, required this.resolution,  String? $type}): $type = $type ?? 'todo',super._();
  factory WorkLinkTodo.fromJson(Map<String, dynamic> json) => _$WorkLinkTodoFromJson(json);

 final  String todoId;
 final  String title;
@override final  WorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkTodoCopyWith<WorkLinkTodo> get copyWith => _$WorkLinkTodoCopyWithImpl<WorkLinkTodo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkLinkTodoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkTodo&&(identical(other.todoId, todoId) || other.todoId == todoId)&&(identical(other.title, title) || other.title == title)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,todoId,title,resolution);
}

@override
String toString() {
    return 'WorkLink.todo(todoId: $todoId, title: $title, resolution: $resolution)';
}


}

/// @nodoc
abstract mixin class $WorkLinkTodoCopyWith<$Res> implements $WorkLinkCopyWith<$Res> {
  factory $WorkLinkTodoCopyWith(WorkLinkTodo value, $Res Function(WorkLinkTodo) _then) = _$WorkLinkTodoCopyWithImpl;
@override @useResult
$Res call({
 String todoId, String title, WorkLinkResolution? resolution
});


@override $WorkLinkResolutionCopyWith<$Res>? get resolution;

}
/// @nodoc
class _$WorkLinkTodoCopyWithImpl<$Res>
    implements $WorkLinkTodoCopyWith<$Res> {
  _$WorkLinkTodoCopyWithImpl(this._self, this._then);

  final WorkLinkTodo _self;
  final $Res Function(WorkLinkTodo) _then;

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? todoId = null,Object? title = null,Object? resolution = freezed,}) {
  return _then(WorkLinkTodo(
todoId: null == todoId ? _self.todoId : todoId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,resolution: freezed == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as WorkLinkResolution?,
  ));
}

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLinkResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
    return null;
  }

  return $WorkLinkResolutionCopyWith<$Res>(_self.resolution!, (value) {
    return _then(_self.copyWith(resolution: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class WorkLinkQuestionPage extends WorkLink {
  const WorkLinkQuestionPage({required this.pageId, required this.title, required this.resolution,  String? $type}): $type = $type ?? 'questionPage',super._();
  factory WorkLinkQuestionPage.fromJson(Map<String, dynamic> json) => _$WorkLinkQuestionPageFromJson(json);

 final  String pageId;
 final  String title;
@override final  WorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkQuestionPageCopyWith<WorkLinkQuestionPage> get copyWith => _$WorkLinkQuestionPageCopyWithImpl<WorkLinkQuestionPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkLinkQuestionPageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkQuestionPage&&(identical(other.pageId, pageId) || other.pageId == pageId)&&(identical(other.title, title) || other.title == title)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pageId,title,resolution);
}

@override
String toString() {
    return 'WorkLink.questionPage(pageId: $pageId, title: $title, resolution: $resolution)';
}


}

/// @nodoc
abstract mixin class $WorkLinkQuestionPageCopyWith<$Res> implements $WorkLinkCopyWith<$Res> {
  factory $WorkLinkQuestionPageCopyWith(WorkLinkQuestionPage value, $Res Function(WorkLinkQuestionPage) _then) = _$WorkLinkQuestionPageCopyWithImpl;
@override @useResult
$Res call({
 String pageId, String title, WorkLinkResolution? resolution
});


@override $WorkLinkResolutionCopyWith<$Res>? get resolution;

}
/// @nodoc
class _$WorkLinkQuestionPageCopyWithImpl<$Res>
    implements $WorkLinkQuestionPageCopyWith<$Res> {
  _$WorkLinkQuestionPageCopyWithImpl(this._self, this._then);

  final WorkLinkQuestionPage _self;
  final $Res Function(WorkLinkQuestionPage) _then;

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pageId = null,Object? title = null,Object? resolution = freezed,}) {
  return _then(WorkLinkQuestionPage(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,resolution: freezed == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as WorkLinkResolution?,
  ));
}

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLinkResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
    return null;
  }

  return $WorkLinkResolutionCopyWith<$Res>(_self.resolution!, (value) {
    return _then(_self.copyWith(resolution: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class WorkLinkTime extends WorkLink {
  const WorkLinkTime({required this.at, required this.resolution,  String? $type}): $type = $type ?? 'time',super._();
  factory WorkLinkTime.fromJson(Map<String, dynamic> json) => _$WorkLinkTimeFromJson(json);

 final  DateTime at;
@override final  WorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkTimeCopyWith<WorkLinkTime> get copyWith => _$WorkLinkTimeCopyWithImpl<WorkLinkTime>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkLinkTimeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkTime&&(identical(other.at, at) || other.at == at)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,at,resolution);
}

@override
String toString() {
    return 'WorkLink.time(at: $at, resolution: $resolution)';
}


}

/// @nodoc
abstract mixin class $WorkLinkTimeCopyWith<$Res> implements $WorkLinkCopyWith<$Res> {
  factory $WorkLinkTimeCopyWith(WorkLinkTime value, $Res Function(WorkLinkTime) _then) = _$WorkLinkTimeCopyWithImpl;
@override @useResult
$Res call({
 DateTime at, WorkLinkResolution? resolution
});


@override $WorkLinkResolutionCopyWith<$Res>? get resolution;

}
/// @nodoc
class _$WorkLinkTimeCopyWithImpl<$Res>
    implements $WorkLinkTimeCopyWith<$Res> {
  _$WorkLinkTimeCopyWithImpl(this._self, this._then);

  final WorkLinkTime _self;
  final $Res Function(WorkLinkTime) _then;

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? at = null,Object? resolution = freezed,}) {
  return _then(WorkLinkTime(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,resolution: freezed == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as WorkLinkResolution?,
  ));
}

/// Create a copy of WorkLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLinkResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
    return null;
  }

  return $WorkLinkResolutionCopyWith<$Res>(_self.resolution!, (value) {
    return _then(_self.copyWith(resolution: value));
  });
}
}


/// @nodoc
mixin _$WorkLinkResolution {

 WorkLinkOutcome get outcome; DateTime get resolvedAt;/// More on the outcome, such as the user's note on a To-do they can't do.
 String? get detail;
/// Create a copy of WorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkResolutionCopyWith<WorkLinkResolution> get copyWith => _$WorkLinkResolutionCopyWithImpl<WorkLinkResolution>(this as WorkLinkResolution, _$identity);

  /// Serializes this WorkLinkResolution to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkLinkResolution;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkResolution&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome)&&(identical(other.resolvedAt, _this.resolvedAt) || other.resolvedAt == _this.resolvedAt)&&(identical(other.detail, _this.detail) || other.detail == _this.detail));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkLinkResolution;
  return Object.hash(runtimeType,_this.outcome,_this.resolvedAt,_this.detail);
}

@override
String toString() {
  final _this = this as WorkLinkResolution;
  return 'WorkLinkResolution(outcome: ${_this.outcome}, resolvedAt: ${_this.resolvedAt}, detail: ${_this.detail})';
}


}

/// @nodoc
abstract mixin class $WorkLinkResolutionCopyWith<$Res>  {
  factory $WorkLinkResolutionCopyWith(WorkLinkResolution value, $Res Function(WorkLinkResolution) _then) = _$WorkLinkResolutionCopyWithImpl;
@useResult
$Res call({
 WorkLinkOutcome outcome, DateTime resolvedAt, String? detail
});




}
/// @nodoc
class _$WorkLinkResolutionCopyWithImpl<$Res>
    implements $WorkLinkResolutionCopyWith<$Res> {
  _$WorkLinkResolutionCopyWithImpl(this._self, this._then);

  final WorkLinkResolution _self;
  final $Res Function(WorkLinkResolution) _then;

/// Create a copy of WorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? outcome = null,Object? resolvedAt = null,Object? detail = freezed,}) {
  return _then(WorkLinkResolution(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as WorkLinkOutcome,resolvedAt: null == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as DateTime,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkLinkResolution implements WorkLinkResolution {
  const _WorkLinkResolution({required this.outcome, required this.resolvedAt, required this.detail});
  factory _WorkLinkResolution.fromJson(Map<String, dynamic> json) => _$WorkLinkResolutionFromJson(json);

@override final  WorkLinkOutcome outcome;
@override final  DateTime resolvedAt;
/// More on the outcome, such as the user's note on a To-do they can't do.
@override final  String? detail;

/// Create a copy of WorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkLinkResolutionCopyWith<_WorkLinkResolution> get copyWith => __$WorkLinkResolutionCopyWithImpl<_WorkLinkResolution>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkLinkResolutionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkLinkResolution&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.resolvedAt, resolvedAt) || other.resolvedAt == resolvedAt)&&(identical(other.detail, detail) || other.detail == detail));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outcome,resolvedAt,detail);
}

@override
String toString() {
    return 'WorkLinkResolution(outcome: $outcome, resolvedAt: $resolvedAt, detail: $detail)';
}


}

/// @nodoc
abstract mixin class _$WorkLinkResolutionCopyWith<$Res> implements $WorkLinkResolutionCopyWith<$Res> {
  factory _$WorkLinkResolutionCopyWith(_WorkLinkResolution value, $Res Function(_WorkLinkResolution) _then) = __$WorkLinkResolutionCopyWithImpl;
@override @useResult
$Res call({
 WorkLinkOutcome outcome, DateTime resolvedAt, String? detail
});




}
/// @nodoc
class __$WorkLinkResolutionCopyWithImpl<$Res>
    implements _$WorkLinkResolutionCopyWith<$Res> {
  __$WorkLinkResolutionCopyWithImpl(this._self, this._then);

  final _WorkLinkResolution _self;
  final $Res Function(_WorkLinkResolution) _then;

/// Create a copy of WorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? outcome = null,Object? resolvedAt = null,Object? detail = freezed,}) {
  return _then(_WorkLinkResolution(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as WorkLinkOutcome,resolvedAt: null == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as DateTime,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$WorkLinkTarget {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkTarget);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WorkLinkTarget()';
}


}

/// @nodoc
class $WorkLinkTargetCopyWith<$Res>  {
$WorkLinkTargetCopyWith(WorkLinkTarget _, $Res Function(WorkLinkTarget) __);
}



/// @nodoc


class WorkLinkTargetPullRequest implements WorkLinkTarget {
  const WorkLinkTargetPullRequest({required this.repo, required this.number});
  

 final  String repo;
 final  int number;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkTargetPullRequestCopyWith<WorkLinkTargetPullRequest> get copyWith => _$WorkLinkTargetPullRequestCopyWithImpl<WorkLinkTargetPullRequest>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkTargetPullRequest&&(identical(other.repo, repo) || other.repo == repo)&&(identical(other.number, number) || other.number == number));
}


@override
int get hashCode {
    return Object.hash(runtimeType,repo,number);
}

@override
String toString() {
    return 'WorkLinkTarget.pullRequest(repo: $repo, number: $number)';
}


}

/// @nodoc
abstract mixin class $WorkLinkTargetPullRequestCopyWith<$Res> implements $WorkLinkTargetCopyWith<$Res> {
  factory $WorkLinkTargetPullRequestCopyWith(WorkLinkTargetPullRequest value, $Res Function(WorkLinkTargetPullRequest) _then) = _$WorkLinkTargetPullRequestCopyWithImpl;
@useResult
$Res call({
 String repo, int number
});




}
/// @nodoc
class _$WorkLinkTargetPullRequestCopyWithImpl<$Res>
    implements $WorkLinkTargetPullRequestCopyWith<$Res> {
  _$WorkLinkTargetPullRequestCopyWithImpl(this._self, this._then);

  final WorkLinkTargetPullRequest _self;
  final $Res Function(WorkLinkTargetPullRequest) _then;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? repo = null,Object? number = null,}) {
  return _then(WorkLinkTargetPullRequest(
repo: null == repo ? _self.repo : repo // ignore: cast_nullable_to_non_nullable
as String,number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class WorkLinkTargetWorkItem implements WorkLinkTarget {
  const WorkLinkTargetWorkItem({required this.agentId, required this.itemId});
  

 final  String agentId;
 final  String itemId;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkTargetWorkItemCopyWith<WorkLinkTargetWorkItem> get copyWith => _$WorkLinkTargetWorkItemCopyWithImpl<WorkLinkTargetWorkItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkTargetWorkItem&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.itemId, itemId) || other.itemId == itemId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agentId,itemId);
}

@override
String toString() {
    return 'WorkLinkTarget.workItem(agentId: $agentId, itemId: $itemId)';
}


}

/// @nodoc
abstract mixin class $WorkLinkTargetWorkItemCopyWith<$Res> implements $WorkLinkTargetCopyWith<$Res> {
  factory $WorkLinkTargetWorkItemCopyWith(WorkLinkTargetWorkItem value, $Res Function(WorkLinkTargetWorkItem) _then) = _$WorkLinkTargetWorkItemCopyWithImpl;
@useResult
$Res call({
 String agentId, String itemId
});




}
/// @nodoc
class _$WorkLinkTargetWorkItemCopyWithImpl<$Res>
    implements $WorkLinkTargetWorkItemCopyWith<$Res> {
  _$WorkLinkTargetWorkItemCopyWithImpl(this._self, this._then);

  final WorkLinkTargetWorkItem _self;
  final $Res Function(WorkLinkTargetWorkItem) _then;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? itemId = null,}) {
  return _then(WorkLinkTargetWorkItem(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class WorkLinkTargetTodo implements WorkLinkTarget {
  const WorkLinkTargetTodo({required this.todoId});
  

 final  String todoId;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkTargetTodoCopyWith<WorkLinkTargetTodo> get copyWith => _$WorkLinkTargetTodoCopyWithImpl<WorkLinkTargetTodo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkTargetTodo&&(identical(other.todoId, todoId) || other.todoId == todoId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,todoId);
}

@override
String toString() {
    return 'WorkLinkTarget.todo(todoId: $todoId)';
}


}

/// @nodoc
abstract mixin class $WorkLinkTargetTodoCopyWith<$Res> implements $WorkLinkTargetCopyWith<$Res> {
  factory $WorkLinkTargetTodoCopyWith(WorkLinkTargetTodo value, $Res Function(WorkLinkTargetTodo) _then) = _$WorkLinkTargetTodoCopyWithImpl;
@useResult
$Res call({
 String todoId
});




}
/// @nodoc
class _$WorkLinkTargetTodoCopyWithImpl<$Res>
    implements $WorkLinkTargetTodoCopyWith<$Res> {
  _$WorkLinkTargetTodoCopyWithImpl(this._self, this._then);

  final WorkLinkTargetTodo _self;
  final $Res Function(WorkLinkTargetTodo) _then;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? todoId = null,}) {
  return _then(WorkLinkTargetTodo(
todoId: null == todoId ? _self.todoId : todoId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class WorkLinkTargetQuestionPage implements WorkLinkTarget {
  const WorkLinkTargetQuestionPage({required this.pageId});
  

 final  String pageId;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkLinkTargetQuestionPageCopyWith<WorkLinkTargetQuestionPage> get copyWith => _$WorkLinkTargetQuestionPageCopyWithImpl<WorkLinkTargetQuestionPage>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkLinkTargetQuestionPage&&(identical(other.pageId, pageId) || other.pageId == pageId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pageId);
}

@override
String toString() {
    return 'WorkLinkTarget.questionPage(pageId: $pageId)';
}


}

/// @nodoc
abstract mixin class $WorkLinkTargetQuestionPageCopyWith<$Res> implements $WorkLinkTargetCopyWith<$Res> {
  factory $WorkLinkTargetQuestionPageCopyWith(WorkLinkTargetQuestionPage value, $Res Function(WorkLinkTargetQuestionPage) _then) = _$WorkLinkTargetQuestionPageCopyWithImpl;
@useResult
$Res call({
 String pageId
});




}
/// @nodoc
class _$WorkLinkTargetQuestionPageCopyWithImpl<$Res>
    implements $WorkLinkTargetQuestionPageCopyWith<$Res> {
  _$WorkLinkTargetQuestionPageCopyWithImpl(this._self, this._then);

  final WorkLinkTargetQuestionPage _self;
  final $Res Function(WorkLinkTargetQuestionPage) _then;

/// Create a copy of WorkLinkTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pageId = null,}) {
  return _then(WorkLinkTargetQuestionPage(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$WorkChange {

 String get id; String get itemId;/// The item's name when it changed.
 String get itemName;/// What changed, as the notice says it, such as `added “Audit pricing”`.
 String get text; DateTime get createdAt;/// True when a wait on the item ended on its own rather than someone
/// editing the list: the notice tells it as what happened, not as an edit.
/// Absent in changes stored before it existed, which were all edits or
/// told as such.
 bool get waitEnded;
/// Create a copy of WorkChange
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkChangeCopyWith<WorkChange> get copyWith => _$WorkChangeCopyWithImpl<WorkChange>(this as WorkChange, _$identity);

  /// Serializes this WorkChange to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WorkChange;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkChange&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.itemName, _this.itemName) || other.itemName == _this.itemName)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.waitEnded, _this.waitEnded) || other.waitEnded == _this.waitEnded));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkChange;
  return Object.hash(runtimeType,_this.id,_this.itemId,_this.itemName,_this.text,_this.createdAt,_this.waitEnded);
}

@override
String toString() {
  final _this = this as WorkChange;
  return 'WorkChange(id: ${_this.id}, itemId: ${_this.itemId}, itemName: ${_this.itemName}, text: ${_this.text}, createdAt: ${_this.createdAt}, waitEnded: ${_this.waitEnded})';
}


}

/// @nodoc
abstract mixin class $WorkChangeCopyWith<$Res>  {
  factory $WorkChangeCopyWith(WorkChange value, $Res Function(WorkChange) _then) = _$WorkChangeCopyWithImpl;
@useResult
$Res call({
 String id, String itemId, String itemName, String text, DateTime createdAt, bool waitEnded
});




}
/// @nodoc
class _$WorkChangeCopyWithImpl<$Res>
    implements $WorkChangeCopyWith<$Res> {
  _$WorkChangeCopyWithImpl(this._self, this._then);

  final WorkChange _self;
  final $Res Function(WorkChange) _then;

/// Create a copy of WorkChange
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? itemId = null,Object? itemName = null,Object? text = null,Object? createdAt = null,Object? waitEnded = null,}) {
  return _then(WorkChange(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,waitEnded: null == waitEnded ? _self.waitEnded : waitEnded // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkChange implements WorkChange {
  const _WorkChange({required this.id, required this.itemId, required this.itemName, required this.text, required this.createdAt, this.waitEnded = false});
  factory _WorkChange.fromJson(Map<String, dynamic> json) => _$WorkChangeFromJson(json);

@override final  String id;
@override final  String itemId;
/// The item's name when it changed.
@override final  String itemName;
/// What changed, as the notice says it, such as `added “Audit pricing”`.
@override final  String text;
@override final  DateTime createdAt;
/// True when a wait on the item ended on its own rather than someone
/// editing the list: the notice tells it as what happened, not as an edit.
/// Absent in changes stored before it existed, which were all edits or
/// told as such.
@override@JsonKey() final  bool waitEnded;

/// Create a copy of WorkChange
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkChangeCopyWith<_WorkChange> get copyWith => __$WorkChangeCopyWithImpl<_WorkChange>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkChangeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkChange&&(identical(other.id, id) || other.id == id)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.itemName, itemName) || other.itemName == itemName)&&(identical(other.text, text) || other.text == text)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.waitEnded, waitEnded) || other.waitEnded == waitEnded));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,itemId,itemName,text,createdAt,waitEnded);
}

@override
String toString() {
    return 'WorkChange(id: $id, itemId: $itemId, itemName: $itemName, text: $text, createdAt: $createdAt, waitEnded: $waitEnded)';
}


}

/// @nodoc
abstract mixin class _$WorkChangeCopyWith<$Res> implements $WorkChangeCopyWith<$Res> {
  factory _$WorkChangeCopyWith(_WorkChange value, $Res Function(_WorkChange) _then) = __$WorkChangeCopyWithImpl;
@override @useResult
$Res call({
 String id, String itemId, String itemName, String text, DateTime createdAt, bool waitEnded
});




}
/// @nodoc
class __$WorkChangeCopyWithImpl<$Res>
    implements _$WorkChangeCopyWith<$Res> {
  __$WorkChangeCopyWithImpl(this._self, this._then);

  final _WorkChange _self;
  final $Res Function(_WorkChange) _then;

/// Create a copy of WorkChange
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? itemId = null,Object? itemName = null,Object? text = null,Object? createdAt = null,Object? waitEnded = null,}) {
  return _then(_WorkChange(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,waitEnded: null == waitEnded ? _self.waitEnded : waitEnded // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
