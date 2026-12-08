// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_work_list.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriWorkList {

 List<SesoriWorkItem> get items;
/// Create a copy of SesoriWorkList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriWorkListCopyWith<SesoriWorkList> get copyWith => _$SesoriWorkListCopyWithImpl<SesoriWorkList>(this as SesoriWorkList, _$identity);

  /// Serializes this SesoriWorkList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriWorkList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkList&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriWorkList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as SesoriWorkList;
  return 'SesoriWorkList(items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $SesoriWorkListCopyWith<$Res>  {
  factory $SesoriWorkListCopyWith(SesoriWorkList value, $Res Function(SesoriWorkList) _then) = _$SesoriWorkListCopyWithImpl;
@useResult
$Res call({
 List<SesoriWorkItem> items
});




}
/// @nodoc
class _$SesoriWorkListCopyWithImpl<$Res>
    implements $SesoriWorkListCopyWith<$Res> {
  _$SesoriWorkListCopyWithImpl(this._self, this._then);

  final SesoriWorkList _self;
  final $Res Function(SesoriWorkList) _then;

/// Create a copy of SesoriWorkList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,}) {
  return _then(SesoriWorkList(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriWorkList implements SesoriWorkList {
  const _SesoriWorkList({required  List<SesoriWorkItem> items}): _items = items;
  factory _SesoriWorkList.fromJson(Map<String, dynamic> json) => _$SesoriWorkListFromJson(json);

 final  List<SesoriWorkItem> _items;
@override List<SesoriWorkItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of SesoriWorkList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriWorkListCopyWith<_SesoriWorkList> get copyWith => __$SesoriWorkListCopyWithImpl<_SesoriWorkList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriWorkList&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'SesoriWorkList(items: $items)';
}


}

/// @nodoc
abstract mixin class _$SesoriWorkListCopyWith<$Res> implements $SesoriWorkListCopyWith<$Res> {
  factory _$SesoriWorkListCopyWith(_SesoriWorkList value, $Res Function(_SesoriWorkList) _then) = __$SesoriWorkListCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriWorkItem> items
});




}
/// @nodoc
class __$SesoriWorkListCopyWithImpl<$Res>
    implements _$SesoriWorkListCopyWith<$Res> {
  __$SesoriWorkListCopyWithImpl(this._self, this._then);

  final _SesoriWorkList _self;
  final $Res Function(_SesoriWorkList) _then;

/// Create a copy of SesoriWorkList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,}) {
  return _then(_SesoriWorkList(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,
  ));
}


}


/// @nodoc
mixin _$SesoriWorkItem {

 String get id; String get name; String? get summary; String? get details; List<SesoriWorkSubtask> get subtasks;/// UTC milliseconds.
 int get createdAt;/// When anything about the item last changed, in UTC milliseconds.
 int get updatedAt;/// Null while the item is open.
 SesoriWorkCompletion? get completion;
/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriWorkItemCopyWith<SesoriWorkItem> get copyWith => _$SesoriWorkItemCopyWithImpl<SesoriWorkItem>(this as SesoriWorkItem, _$identity);

  /// Serializes this SesoriWorkItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriWorkItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.details, _this.details) || other.details == _this.details)&&const DeepCollectionEquality().equals(other.subtasks, _this.subtasks)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.completion, _this.completion) || other.completion == _this.completion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriWorkItem;
  return Object.hash(runtimeType,_this.id,_this.name,_this.summary,_this.details,const DeepCollectionEquality().hash(_this.subtasks),_this.createdAt,_this.updatedAt,_this.completion);
}

@override
String toString() {
  final _this = this as SesoriWorkItem;
  return 'SesoriWorkItem(id: ${_this.id}, name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details}, subtasks: ${_this.subtasks}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, completion: ${_this.completion})';
}


}

/// @nodoc
abstract mixin class $SesoriWorkItemCopyWith<$Res>  {
  factory $SesoriWorkItemCopyWith(SesoriWorkItem value, $Res Function(SesoriWorkItem) _then) = _$SesoriWorkItemCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? summary, String? details, List<SesoriWorkSubtask> subtasks, int createdAt, int updatedAt, SesoriWorkCompletion? completion
});


$SesoriWorkCompletionCopyWith<$Res>? get completion;

}
/// @nodoc
class _$SesoriWorkItemCopyWithImpl<$Res>
    implements $SesoriWorkItemCopyWith<$Res> {
  _$SesoriWorkItemCopyWithImpl(this._self, this._then);

  final SesoriWorkItem _self;
  final $Res Function(SesoriWorkItem) _then;

/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? completion = freezed,}) {
  return _then(SesoriWorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self.subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int,completion: freezed == completion ? _self.completion : completion // ignore: cast_nullable_to_non_nullable
as SesoriWorkCompletion?,
  ));
}
/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriWorkCompletionCopyWith<$Res>? get completion {
    if (_self.completion == null) {
    return null;
  }

  return $SesoriWorkCompletionCopyWith<$Res>(_self.completion!, (value) {
    return _then(_self.copyWith(completion: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SesoriWorkItem implements SesoriWorkItem {
  const _SesoriWorkItem({required this.id, required this.name, required this.summary, required this.details, required  List<SesoriWorkSubtask> subtasks, required this.createdAt, required this.updatedAt, required this.completion}): _subtasks = subtasks;
  factory _SesoriWorkItem.fromJson(Map<String, dynamic> json) => _$SesoriWorkItemFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? summary;
@override final  String? details;
 final  List<SesoriWorkSubtask> _subtasks;
@override List<SesoriWorkSubtask> get subtasks {
  if (_subtasks is EqualUnmodifiableListView) return _subtasks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_subtasks);
}

/// UTC milliseconds.
@override final  int createdAt;
/// When anything about the item last changed, in UTC milliseconds.
@override final  int updatedAt;
/// Null while the item is open.
@override final  SesoriWorkCompletion? completion;

/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriWorkItemCopyWith<_SesoriWorkItem> get copyWith => __$SesoriWorkItemCopyWithImpl<_SesoriWorkItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriWorkItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.details, details) || other.details == details)&&const DeepCollectionEquality().equals(other.subtasks, _subtasks)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.completion, completion) || other.completion == completion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,summary,details,const DeepCollectionEquality().hash(_subtasks),createdAt,updatedAt,completion);
}

@override
String toString() {
    return 'SesoriWorkItem(id: $id, name: $name, summary: $summary, details: $details, subtasks: $subtasks, createdAt: $createdAt, updatedAt: $updatedAt, completion: $completion)';
}


}

/// @nodoc
abstract mixin class _$SesoriWorkItemCopyWith<$Res> implements $SesoriWorkItemCopyWith<$Res> {
  factory _$SesoriWorkItemCopyWith(_SesoriWorkItem value, $Res Function(_SesoriWorkItem) _then) = __$SesoriWorkItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? summary, String? details, List<SesoriWorkSubtask> subtasks, int createdAt, int updatedAt, SesoriWorkCompletion? completion
});


@override $SesoriWorkCompletionCopyWith<$Res>? get completion;

}
/// @nodoc
class __$SesoriWorkItemCopyWithImpl<$Res>
    implements _$SesoriWorkItemCopyWith<$Res> {
  __$SesoriWorkItemCopyWithImpl(this._self, this._then);

  final _SesoriWorkItem _self;
  final $Res Function(_SesoriWorkItem) _then;

/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? completion = freezed,}) {
  return _then(_SesoriWorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self._subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int,completion: freezed == completion ? _self.completion : completion // ignore: cast_nullable_to_non_nullable
as SesoriWorkCompletion?,
  ));
}

/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriWorkCompletionCopyWith<$Res>? get completion {
    if (_self.completion == null) {
    return null;
  }

  return $SesoriWorkCompletionCopyWith<$Res>(_self.completion!, (value) {
    return _then(_self.copyWith(completion: value));
  });
}
}


/// @nodoc
mixin _$SesoriWorkSubtask {

 String get id; String get text;/// UTC milliseconds; null while the subtask is open.
 int? get completedAt;
/// Create a copy of SesoriWorkSubtask
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriWorkSubtaskCopyWith<SesoriWorkSubtask> get copyWith => _$SesoriWorkSubtaskCopyWithImpl<SesoriWorkSubtask>(this as SesoriWorkSubtask, _$identity);

  /// Serializes this SesoriWorkSubtask to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriWorkSubtask;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkSubtask&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriWorkSubtask;
  return Object.hash(runtimeType,_this.id,_this.text,_this.completedAt);
}

@override
String toString() {
  final _this = this as SesoriWorkSubtask;
  return 'SesoriWorkSubtask(id: ${_this.id}, text: ${_this.text}, completedAt: ${_this.completedAt})';
}


}

/// @nodoc
abstract mixin class $SesoriWorkSubtaskCopyWith<$Res>  {
  factory $SesoriWorkSubtaskCopyWith(SesoriWorkSubtask value, $Res Function(SesoriWorkSubtask) _then) = _$SesoriWorkSubtaskCopyWithImpl;
@useResult
$Res call({
 String id, String text, int? completedAt
});




}
/// @nodoc
class _$SesoriWorkSubtaskCopyWithImpl<$Res>
    implements $SesoriWorkSubtaskCopyWith<$Res> {
  _$SesoriWorkSubtaskCopyWithImpl(this._self, this._then);

  final SesoriWorkSubtask _self;
  final $Res Function(SesoriWorkSubtask) _then;

/// Create a copy of SesoriWorkSubtask
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? text = null,Object? completedAt = freezed,}) {
  return _then(SesoriWorkSubtask(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriWorkSubtask implements SesoriWorkSubtask {
  const _SesoriWorkSubtask({required this.id, required this.text, required this.completedAt});
  factory _SesoriWorkSubtask.fromJson(Map<String, dynamic> json) => _$SesoriWorkSubtaskFromJson(json);

@override final  String id;
@override final  String text;
/// UTC milliseconds; null while the subtask is open.
@override final  int? completedAt;

/// Create a copy of SesoriWorkSubtask
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriWorkSubtaskCopyWith<_SesoriWorkSubtask> get copyWith => __$SesoriWorkSubtaskCopyWithImpl<_SesoriWorkSubtask>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkSubtaskToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriWorkSubtask&&(identical(other.id, id) || other.id == id)&&(identical(other.text, text) || other.text == text)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,text,completedAt);
}

@override
String toString() {
    return 'SesoriWorkSubtask(id: $id, text: $text, completedAt: $completedAt)';
}


}

/// @nodoc
abstract mixin class _$SesoriWorkSubtaskCopyWith<$Res> implements $SesoriWorkSubtaskCopyWith<$Res> {
  factory _$SesoriWorkSubtaskCopyWith(_SesoriWorkSubtask value, $Res Function(_SesoriWorkSubtask) _then) = __$SesoriWorkSubtaskCopyWithImpl;
@override @useResult
$Res call({
 String id, String text, int? completedAt
});




}
/// @nodoc
class __$SesoriWorkSubtaskCopyWithImpl<$Res>
    implements _$SesoriWorkSubtaskCopyWith<$Res> {
  __$SesoriWorkSubtaskCopyWithImpl(this._self, this._then);

  final _SesoriWorkSubtask _self;
  final $Res Function(_SesoriWorkSubtask) _then;

/// Create a copy of SesoriWorkSubtask
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? text = null,Object? completedAt = freezed,}) {
  return _then(_SesoriWorkSubtask(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$SesoriWorkCompletion {

/// UTC milliseconds.
 int get completedAt;/// What the one who completed it said about the outcome, if anything.
 String? get note;
/// Create a copy of SesoriWorkCompletion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriWorkCompletionCopyWith<SesoriWorkCompletion> get copyWith => _$SesoriWorkCompletionCopyWithImpl<SesoriWorkCompletion>(this as SesoriWorkCompletion, _$identity);

  /// Serializes this SesoriWorkCompletion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriWorkCompletion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkCompletion&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriWorkCompletion;
  return Object.hash(runtimeType,_this.completedAt,_this.note);
}

@override
String toString() {
  final _this = this as SesoriWorkCompletion;
  return 'SesoriWorkCompletion(completedAt: ${_this.completedAt}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $SesoriWorkCompletionCopyWith<$Res>  {
  factory $SesoriWorkCompletionCopyWith(SesoriWorkCompletion value, $Res Function(SesoriWorkCompletion) _then) = _$SesoriWorkCompletionCopyWithImpl;
@useResult
$Res call({
 int completedAt, String? note
});




}
/// @nodoc
class _$SesoriWorkCompletionCopyWithImpl<$Res>
    implements $SesoriWorkCompletionCopyWith<$Res> {
  _$SesoriWorkCompletionCopyWithImpl(this._self, this._then);

  final SesoriWorkCompletion _self;
  final $Res Function(SesoriWorkCompletion) _then;

/// Create a copy of SesoriWorkCompletion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? completedAt = null,Object? note = freezed,}) {
  return _then(SesoriWorkCompletion(
completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriWorkCompletion implements SesoriWorkCompletion {
  const _SesoriWorkCompletion({required this.completedAt, required this.note});
  factory _SesoriWorkCompletion.fromJson(Map<String, dynamic> json) => _$SesoriWorkCompletionFromJson(json);

/// UTC milliseconds.
@override final  int completedAt;
/// What the one who completed it said about the outcome, if anything.
@override final  String? note;

/// Create a copy of SesoriWorkCompletion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriWorkCompletionCopyWith<_SesoriWorkCompletion> get copyWith => __$SesoriWorkCompletionCopyWithImpl<_SesoriWorkCompletion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkCompletionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriWorkCompletion&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,completedAt,note);
}

@override
String toString() {
    return 'SesoriWorkCompletion(completedAt: $completedAt, note: $note)';
}


}

/// @nodoc
abstract mixin class _$SesoriWorkCompletionCopyWith<$Res> implements $SesoriWorkCompletionCopyWith<$Res> {
  factory _$SesoriWorkCompletionCopyWith(_SesoriWorkCompletion value, $Res Function(_SesoriWorkCompletion) _then) = __$SesoriWorkCompletionCopyWithImpl;
@override @useResult
$Res call({
 int completedAt, String? note
});




}
/// @nodoc
class __$SesoriWorkCompletionCopyWithImpl<$Res>
    implements _$SesoriWorkCompletionCopyWith<$Res> {
  __$SesoriWorkCompletionCopyWithImpl(this._self, this._then);

  final _SesoriWorkCompletion _self;
  final $Res Function(_SesoriWorkCompletion) _then;

/// Create a copy of SesoriWorkCompletion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? completedAt = null,Object? note = freezed,}) {
  return _then(_SesoriWorkCompletion(
completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SesoriWorkItemRef {

 String get id; String get name;
/// Create a copy of SesoriWorkItemRef
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriWorkItemRefCopyWith<SesoriWorkItemRef> get copyWith => _$SesoriWorkItemRefCopyWithImpl<SesoriWorkItemRef>(this as SesoriWorkItemRef, _$identity);

  /// Serializes this SesoriWorkItemRef to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriWorkItemRef;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkItemRef&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriWorkItemRef;
  return Object.hash(runtimeType,_this.id,_this.name);
}

@override
String toString() {
  final _this = this as SesoriWorkItemRef;
  return 'SesoriWorkItemRef(id: ${_this.id}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $SesoriWorkItemRefCopyWith<$Res>  {
  factory $SesoriWorkItemRefCopyWith(SesoriWorkItemRef value, $Res Function(SesoriWorkItemRef) _then) = _$SesoriWorkItemRefCopyWithImpl;
@useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class _$SesoriWorkItemRefCopyWithImpl<$Res>
    implements $SesoriWorkItemRefCopyWith<$Res> {
  _$SesoriWorkItemRefCopyWithImpl(this._self, this._then);

  final SesoriWorkItemRef _self;
  final $Res Function(SesoriWorkItemRef) _then;

/// Create a copy of SesoriWorkItemRef
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,}) {
  return _then(SesoriWorkItemRef(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriWorkItemRef implements SesoriWorkItemRef {
  const _SesoriWorkItemRef({required this.id, required this.name});
  factory _SesoriWorkItemRef.fromJson(Map<String, dynamic> json) => _$SesoriWorkItemRefFromJson(json);

@override final  String id;
@override final  String name;

/// Create a copy of SesoriWorkItemRef
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriWorkItemRefCopyWith<_SesoriWorkItemRef> get copyWith => __$SesoriWorkItemRefCopyWithImpl<_SesoriWorkItemRef>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkItemRefToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriWorkItemRef&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name);
}

@override
String toString() {
    return 'SesoriWorkItemRef(id: $id, name: $name)';
}


}

/// @nodoc
abstract mixin class _$SesoriWorkItemRefCopyWith<$Res> implements $SesoriWorkItemRefCopyWith<$Res> {
  factory _$SesoriWorkItemRefCopyWith(_SesoriWorkItemRef value, $Res Function(_SesoriWorkItemRef) _then) = __$SesoriWorkItemRefCopyWithImpl;
@override @useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class __$SesoriWorkItemRefCopyWithImpl<$Res>
    implements _$SesoriWorkItemRefCopyWith<$Res> {
  __$SesoriWorkItemRefCopyWithImpl(this._self, this._then);

  final _SesoriWorkItemRef _self;
  final $Res Function(_SesoriWorkItemRef) _then;

/// Create a copy of SesoriWorkItemRef
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,}) {
  return _then(_SesoriWorkItemRef(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
