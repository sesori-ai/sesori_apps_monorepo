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
 List<WorkSubtask> get subtasks; DateTime get createdAt; DateTime get updatedAt;/// Null while the item is open.
 WorkCompletion? get completion;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.details, _this.details) || other.details == _this.details)&&const DeepCollectionEquality().equals(other.subtasks, _this.subtasks)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.completion, _this.completion) || other.completion == _this.completion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkItem;
  return Object.hash(runtimeType,_this.id,_this.name,_this.summary,_this.details,const DeepCollectionEquality().hash(_this.subtasks),_this.createdAt,_this.updatedAt,_this.completion);
}

@override
String toString() {
  final _this = this as WorkItem;
  return 'WorkItem(id: ${_this.id}, name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details}, subtasks: ${_this.subtasks}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, completion: ${_this.completion})';
}


}

/// @nodoc
abstract mixin class $WorkItemCopyWith<$Res>  {
  factory $WorkItemCopyWith(WorkItem value, $Res Function(WorkItem) _then) = _$WorkItemCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? summary, String? details, List<WorkSubtask> subtasks, DateTime createdAt, DateTime updatedAt, WorkCompletion? completion
});


$WorkCompletionCopyWith<$Res>? get completion;

}
/// @nodoc
class _$WorkItemCopyWithImpl<$Res>
    implements $WorkItemCopyWith<$Res> {
  _$WorkItemCopyWithImpl(this._self, this._then);

  final WorkItem _self;
  final $Res Function(WorkItem) _then;

/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? completion = freezed,}) {
  return _then(WorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self.subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<WorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,completion: freezed == completion ? _self.completion : completion // ignore: cast_nullable_to_non_nullable
as WorkCompletion?,
  ));
}
/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkCompletionCopyWith<$Res>? get completion {
    if (_self.completion == null) {
    return null;
  }

  return $WorkCompletionCopyWith<$Res>(_self.completion!, (value) {
    return _then(_self.copyWith(completion: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _WorkItem implements WorkItem {
  const _WorkItem({required this.id, required this.name, required this.summary, required this.details, required  List<WorkSubtask> subtasks, required this.createdAt, required this.updatedAt, required this.completion}): _subtasks = subtasks;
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
/// Null while the item is open.
@override final  WorkCompletion? completion;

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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.details, details) || other.details == details)&&const DeepCollectionEquality().equals(other.subtasks, _subtasks)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.completion, completion) || other.completion == completion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,summary,details,const DeepCollectionEquality().hash(_subtasks),createdAt,updatedAt,completion);
}

@override
String toString() {
    return 'WorkItem(id: $id, name: $name, summary: $summary, details: $details, subtasks: $subtasks, createdAt: $createdAt, updatedAt: $updatedAt, completion: $completion)';
}


}

/// @nodoc
abstract mixin class _$WorkItemCopyWith<$Res> implements $WorkItemCopyWith<$Res> {
  factory _$WorkItemCopyWith(_WorkItem value, $Res Function(_WorkItem) _then) = __$WorkItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? summary, String? details, List<WorkSubtask> subtasks, DateTime createdAt, DateTime updatedAt, WorkCompletion? completion
});


@override $WorkCompletionCopyWith<$Res>? get completion;

}
/// @nodoc
class __$WorkItemCopyWithImpl<$Res>
    implements _$WorkItemCopyWith<$Res> {
  __$WorkItemCopyWithImpl(this._self, this._then);

  final _WorkItem _self;
  final $Res Function(_WorkItem) _then;

/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? completion = freezed,}) {
  return _then(_WorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self._subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<WorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,completion: freezed == completion ? _self.completion : completion // ignore: cast_nullable_to_non_nullable
as WorkCompletion?,
  ));
}

/// Create a copy of WorkItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkCompletionCopyWith<$Res>? get completion {
    if (_self.completion == null) {
    return null;
  }

  return $WorkCompletionCopyWith<$Res>(_self.completion!, (value) {
    return _then(_self.copyWith(completion: value));
  });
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
mixin _$WorkChange {

 String get id; String get itemId;/// The item's name when it changed.
 String get itemName;/// What changed, as the notice says it, such as `added “Audit pricing”`.
 String get text; DateTime get createdAt;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkChange&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.itemName, _this.itemName) || other.itemName == _this.itemName)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WorkChange;
  return Object.hash(runtimeType,_this.id,_this.itemId,_this.itemName,_this.text,_this.createdAt);
}

@override
String toString() {
  final _this = this as WorkChange;
  return 'WorkChange(id: ${_this.id}, itemId: ${_this.itemId}, itemName: ${_this.itemName}, text: ${_this.text}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $WorkChangeCopyWith<$Res>  {
  factory $WorkChangeCopyWith(WorkChange value, $Res Function(WorkChange) _then) = _$WorkChangeCopyWithImpl;
@useResult
$Res call({
 String id, String itemId, String itemName, String text, DateTime createdAt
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
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? itemId = null,Object? itemName = null,Object? text = null,Object? createdAt = null,}) {
  return _then(WorkChange(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _WorkChange implements WorkChange {
  const _WorkChange({required this.id, required this.itemId, required this.itemName, required this.text, required this.createdAt});
  factory _WorkChange.fromJson(Map<String, dynamic> json) => _$WorkChangeFromJson(json);

@override final  String id;
@override final  String itemId;
/// The item's name when it changed.
@override final  String itemName;
/// What changed, as the notice says it, such as `added “Audit pricing”`.
@override final  String text;
@override final  DateTime createdAt;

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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkChange&&(identical(other.id, id) || other.id == id)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.itemName, itemName) || other.itemName == itemName)&&(identical(other.text, text) || other.text == text)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,itemId,itemName,text,createdAt);
}

@override
String toString() {
    return 'WorkChange(id: $id, itemId: $itemId, itemName: $itemName, text: $text, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$WorkChangeCopyWith<$Res> implements $WorkChangeCopyWith<$Res> {
  factory _$WorkChangeCopyWith(_WorkChange value, $Res Function(_WorkChange) _then) = __$WorkChangeCopyWithImpl;
@override @useResult
$Res call({
 String id, String itemId, String itemName, String text, DateTime createdAt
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
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? itemId = null,Object? itemName = null,Object? text = null,Object? createdAt = null,}) {
  return _then(_WorkChange(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,itemName: null == itemName ? _self.itemName : itemName // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
