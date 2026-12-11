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
 int get updatedAt; SesoriWorkItemState get state;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.details, _this.details) || other.details == _this.details)&&const DeepCollectionEquality().equals(other.subtasks, _this.subtasks)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.state, _this.state) || other.state == _this.state));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriWorkItem;
  return Object.hash(runtimeType,_this.id,_this.name,_this.summary,_this.details,const DeepCollectionEquality().hash(_this.subtasks),_this.createdAt,_this.updatedAt,_this.state);
}

@override
String toString() {
  final _this = this as SesoriWorkItem;
  return 'SesoriWorkItem(id: ${_this.id}, name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details}, subtasks: ${_this.subtasks}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, state: ${_this.state})';
}


}

/// @nodoc
abstract mixin class $SesoriWorkItemCopyWith<$Res>  {
  factory $SesoriWorkItemCopyWith(SesoriWorkItem value, $Res Function(SesoriWorkItem) _then) = _$SesoriWorkItemCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? summary, String? details, List<SesoriWorkSubtask> subtasks, int createdAt, int updatedAt, SesoriWorkItemState state
});




}
/// @nodoc
class _$SesoriWorkItemCopyWithImpl<$Res>
    implements $SesoriWorkItemCopyWith<$Res> {
  _$SesoriWorkItemCopyWithImpl(this._self, this._then);

  final SesoriWorkItem _self;
  final $Res Function(SesoriWorkItem) _then;

/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? state = null,}) {
  return _then(SesoriWorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self.subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as SesoriWorkItemState,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriWorkItem implements SesoriWorkItem {
  const _SesoriWorkItem({required this.id, required this.name, required this.summary, required this.details, required  List<SesoriWorkSubtask> subtasks, required this.createdAt, required this.updatedAt, required this.state}): _subtasks = subtasks;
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
@override final  SesoriWorkItemState state;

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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriWorkItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.details, details) || other.details == details)&&const DeepCollectionEquality().equals(other.subtasks, _subtasks)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.state, state) || other.state == state));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,summary,details,const DeepCollectionEquality().hash(_subtasks),createdAt,updatedAt,state);
}

@override
String toString() {
    return 'SesoriWorkItem(id: $id, name: $name, summary: $summary, details: $details, subtasks: $subtasks, createdAt: $createdAt, updatedAt: $updatedAt, state: $state)';
}


}

/// @nodoc
abstract mixin class _$SesoriWorkItemCopyWith<$Res> implements $SesoriWorkItemCopyWith<$Res> {
  factory _$SesoriWorkItemCopyWith(_SesoriWorkItem value, $Res Function(_SesoriWorkItem) _then) = __$SesoriWorkItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? summary, String? details, List<SesoriWorkSubtask> subtasks, int createdAt, int updatedAt, SesoriWorkItemState state
});




}
/// @nodoc
class __$SesoriWorkItemCopyWithImpl<$Res>
    implements _$SesoriWorkItemCopyWith<$Res> {
  __$SesoriWorkItemCopyWithImpl(this._self, this._then);

  final _SesoriWorkItem _self;
  final $Res Function(_SesoriWorkItem) _then;

/// Create a copy of SesoriWorkItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? summary = freezed,Object? details = freezed,Object? subtasks = null,Object? createdAt = null,Object? updatedAt = null,Object? state = null,}) {
  return _then(_SesoriWorkItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,details: freezed == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String?,subtasks: null == subtasks ? _self._subtasks : subtasks // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkSubtask>,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as SesoriWorkItemState,
  ));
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

SesoriWorkItemState _$SesoriWorkItemStateFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'open':
          return SesoriWorkItemOpen.fromJson(
            json
          );
                case 'blocked':
          return SesoriWorkItemBlocked.fromJson(
            json
          );
                case 'completed':
          return SesoriWorkItemCompleted.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'SesoriWorkItemState',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$SesoriWorkItemState {



  /// Serializes this SesoriWorkItemState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkItemState);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkItemState()';
}


}





/// @nodoc
@JsonSerializable()

class SesoriWorkItemOpen implements SesoriWorkItemState {
  const SesoriWorkItemOpen({ String? $type}): $type = $type ?? 'open';
  factory SesoriWorkItemOpen.fromJson(Map<String, dynamic> json) => _$SesoriWorkItemOpenFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkItemOpenToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkItemOpen);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkItemState.open()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkItemBlocked implements SesoriWorkItemState {
  const SesoriWorkItemBlocked({required this.reason, required this.blockedAt, required this.until, required this.waitsOnSesori,  String? $type}): $type = $type ?? 'blocked';
  factory SesoriWorkItemBlocked.fromJson(Map<String, dynamic> json) => _$SesoriWorkItemBlockedFromJson(json);

 final  String reason;
/// UTC milliseconds.
 final  int blockedAt;
 final  SesoriWorkUnblock until;
/// Whether only Sesori can move the item on: it set no waits, or a wait
/// ended in a refusal, which keeps the block.
 final  bool waitsOnSesori;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkItemBlockedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkItemBlocked&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.blockedAt, blockedAt) || other.blockedAt == blockedAt)&&(identical(other.until, until) || other.until == until)&&(identical(other.waitsOnSesori, waitsOnSesori) || other.waitsOnSesori == waitsOnSesori));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,blockedAt,until,waitsOnSesori);
}

@override
String toString() {
    return 'SesoriWorkItemState.blocked(reason: $reason, blockedAt: $blockedAt, until: $until, waitsOnSesori: $waitsOnSesori)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkItemCompleted implements SesoriWorkItemState {
  const SesoriWorkItemCompleted({required this.completedAt, required this.note,  String? $type}): $type = $type ?? 'completed';
  factory SesoriWorkItemCompleted.fromJson(Map<String, dynamic> json) => _$SesoriWorkItemCompletedFromJson(json);

/// UTC milliseconds.
 final  int completedAt;
/// What the one who completed it said about the outcome, if anything.
 final  String? note;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkItemCompletedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkItemCompleted&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,completedAt,note);
}

@override
String toString() {
    return 'SesoriWorkItemState.completed(completedAt: $completedAt, note: $note)';
}


}




SesoriWorkUnblock _$SesoriWorkUnblockFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'sesoriDecides':
          return SesoriWorkUnblockSesoriDecides.fromJson(
            json
          );
                case 'links':
          return SesoriWorkUnblockLinks.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'SesoriWorkUnblock',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$SesoriWorkUnblock {



  /// Serializes this SesoriWorkUnblock to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkUnblock);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkUnblock()';
}


}





/// @nodoc
@JsonSerializable()

class SesoriWorkUnblockSesoriDecides implements SesoriWorkUnblock {
  const SesoriWorkUnblockSesoriDecides({ String? $type}): $type = $type ?? 'sesoriDecides';
  factory SesoriWorkUnblockSesoriDecides.fromJson(Map<String, dynamic> json) => _$SesoriWorkUnblockSesoriDecidesFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkUnblockSesoriDecidesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkUnblockSesoriDecides);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkUnblock.sesoriDecides()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkUnblockLinks implements SesoriWorkUnblock {
  const SesoriWorkUnblockLinks({required  List<SesoriWorkLink> links,  String? $type}): _links = links,$type = $type ?? 'links';
  factory SesoriWorkUnblockLinks.fromJson(Map<String, dynamic> json) => _$SesoriWorkUnblockLinksFromJson(json);

 final  List<SesoriWorkLink> _links;
 List<SesoriWorkLink> get links {
  if (_links is EqualUnmodifiableListView) return _links;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_links);
}


@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkUnblockLinksToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkUnblockLinks&&const DeepCollectionEquality().equals(other.links, _links));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_links));
}

@override
String toString() {
    return 'SesoriWorkUnblock.links(links: $links)';
}


}




SesoriWorkLink _$SesoriWorkLinkFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'pullRequest':
          return SesoriWorkLinkPullRequest.fromJson(
            json
          );
                case 'workItem':
          return SesoriWorkLinkWorkItem.fromJson(
            json
          );
                case 'todo':
          return SesoriWorkLinkTodo.fromJson(
            json
          );
                case 'questionPage':
          return SesoriWorkLinkQuestionPage.fromJson(
            json
          );
                case 'time':
          return SesoriWorkLinkTime.fromJson(
            json
          );
        
          default:
            return SesoriWorkLinkUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriWorkLink {



  /// Serializes this SesoriWorkLink to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLink);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkLink()';
}


}





/// @nodoc
@JsonSerializable()

class SesoriWorkLinkPullRequest extends SesoriWorkLink {
  const SesoriWorkLinkPullRequest({required this.repo, required this.number, required this.resolution,  String? $type}): $type = $type ?? 'pullRequest',super._();
  factory SesoriWorkLinkPullRequest.fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkPullRequestFromJson(json);

/// `owner/name`.
 final  String repo;
 final  int number;
 final  SesoriWorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkLinkPullRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLinkPullRequest&&(identical(other.repo, repo) || other.repo == repo)&&(identical(other.number, number) || other.number == number)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,repo,number,resolution);
}

@override
String toString() {
    return 'SesoriWorkLink.pullRequest(repo: $repo, number: $number, resolution: $resolution)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkLinkWorkItem extends SesoriWorkLink {
  const SesoriWorkLinkWorkItem({required this.agentId, required this.agentName, required this.itemId, required this.itemName, required this.resolution,  String? $type}): $type = $type ?? 'workItem',super._();
  factory SesoriWorkLinkWorkItem.fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkWorkItemFromJson(json);

 final  String agentId;
/// The member's name; null when the bridge no longer knows it.
 final  String? agentName;
 final  String itemId;
 final  String itemName;
 final  SesoriWorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkLinkWorkItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLinkWorkItem&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.itemName, itemName) || other.itemName == itemName)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,agentName,itemId,itemName,resolution);
}

@override
String toString() {
    return 'SesoriWorkLink.workItem(agentId: $agentId, agentName: $agentName, itemId: $itemId, itemName: $itemName, resolution: $resolution)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkLinkTodo extends SesoriWorkLink {
  const SesoriWorkLinkTodo({required this.todoId, required this.title, required this.resolution,  String? $type}): $type = $type ?? 'todo',super._();
  factory SesoriWorkLinkTodo.fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkTodoFromJson(json);

 final  String todoId;
 final  String title;
 final  SesoriWorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkLinkTodoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLinkTodo&&(identical(other.todoId, todoId) || other.todoId == todoId)&&(identical(other.title, title) || other.title == title)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,todoId,title,resolution);
}

@override
String toString() {
    return 'SesoriWorkLink.todo(todoId: $todoId, title: $title, resolution: $resolution)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkLinkQuestionPage extends SesoriWorkLink {
  const SesoriWorkLinkQuestionPage({required this.pageId, required this.title, required this.resolution,  String? $type}): $type = $type ?? 'questionPage',super._();
  factory SesoriWorkLinkQuestionPage.fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkQuestionPageFromJson(json);

 final  String pageId;
 final  String title;
 final  SesoriWorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkLinkQuestionPageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLinkQuestionPage&&(identical(other.pageId, pageId) || other.pageId == pageId)&&(identical(other.title, title) || other.title == title)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pageId,title,resolution);
}

@override
String toString() {
    return 'SesoriWorkLink.questionPage(pageId: $pageId, title: $title, resolution: $resolution)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkLinkTime extends SesoriWorkLink {
  const SesoriWorkLinkTime({required this.at, required this.resolution,  String? $type}): $type = $type ?? 'time',super._();
  factory SesoriWorkLinkTime.fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkTimeFromJson(json);

/// UTC milliseconds.
 final  int at;
 final  SesoriWorkLinkResolution? resolution;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkLinkTimeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLinkTime&&(identical(other.at, at) || other.at == at)&&(identical(other.resolution, resolution) || other.resolution == resolution));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,at,resolution);
}

@override
String toString() {
    return 'SesoriWorkLink.time(at: $at, resolution: $resolution)';
}


}




/// @nodoc
@JsonSerializable()

class SesoriWorkLinkUnknown extends SesoriWorkLink {
  const SesoriWorkLinkUnknown({ String? $type}): $type = $type ?? 'unknown',super._();
  factory SesoriWorkLinkUnknown.fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkUnknownFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkLinkUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLinkUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkLink.unknown()';
}


}





/// @nodoc
mixin _$SesoriWorkLinkResolution {

@JsonKey(unknownEnumValue: SesoriWorkLinkOutcome.unknown) SesoriWorkLinkOutcome get outcome;/// UTC milliseconds.
 int get resolvedAt;/// More on the outcome, such as the user's note on a To-do they can't do.
 String? get detail;
/// Create a copy of SesoriWorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriWorkLinkResolutionCopyWith<SesoriWorkLinkResolution> get copyWith => _$SesoriWorkLinkResolutionCopyWithImpl<SesoriWorkLinkResolution>(this as SesoriWorkLinkResolution, _$identity);

  /// Serializes this SesoriWorkLinkResolution to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriWorkLinkResolution;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLinkResolution&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome)&&(identical(other.resolvedAt, _this.resolvedAt) || other.resolvedAt == _this.resolvedAt)&&(identical(other.detail, _this.detail) || other.detail == _this.detail));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriWorkLinkResolution;
  return Object.hash(runtimeType,_this.outcome,_this.resolvedAt,_this.detail);
}

@override
String toString() {
  final _this = this as SesoriWorkLinkResolution;
  return 'SesoriWorkLinkResolution(outcome: ${_this.outcome}, resolvedAt: ${_this.resolvedAt}, detail: ${_this.detail})';
}


}

/// @nodoc
abstract mixin class $SesoriWorkLinkResolutionCopyWith<$Res>  {
  factory $SesoriWorkLinkResolutionCopyWith(SesoriWorkLinkResolution value, $Res Function(SesoriWorkLinkResolution) _then) = _$SesoriWorkLinkResolutionCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriWorkLinkOutcome.unknown) SesoriWorkLinkOutcome outcome, int resolvedAt, String? detail
});




}
/// @nodoc
class _$SesoriWorkLinkResolutionCopyWithImpl<$Res>
    implements $SesoriWorkLinkResolutionCopyWith<$Res> {
  _$SesoriWorkLinkResolutionCopyWithImpl(this._self, this._then);

  final SesoriWorkLinkResolution _self;
  final $Res Function(SesoriWorkLinkResolution) _then;

/// Create a copy of SesoriWorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? outcome = null,Object? resolvedAt = null,Object? detail = freezed,}) {
  return _then(SesoriWorkLinkResolution(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as SesoriWorkLinkOutcome,resolvedAt: null == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as int,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriWorkLinkResolution implements SesoriWorkLinkResolution {
  const _SesoriWorkLinkResolution({@JsonKey(unknownEnumValue: SesoriWorkLinkOutcome.unknown) required this.outcome, required this.resolvedAt, required this.detail});
  factory _SesoriWorkLinkResolution.fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkResolutionFromJson(json);

@override@JsonKey(unknownEnumValue: SesoriWorkLinkOutcome.unknown) final  SesoriWorkLinkOutcome outcome;
/// UTC milliseconds.
@override final  int resolvedAt;
/// More on the outcome, such as the user's note on a To-do they can't do.
@override final  String? detail;

/// Create a copy of SesoriWorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriWorkLinkResolutionCopyWith<_SesoriWorkLinkResolution> get copyWith => __$SesoriWorkLinkResolutionCopyWithImpl<_SesoriWorkLinkResolution>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriWorkLinkResolutionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriWorkLinkResolution&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.resolvedAt, resolvedAt) || other.resolvedAt == resolvedAt)&&(identical(other.detail, detail) || other.detail == detail));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,outcome,resolvedAt,detail);
}

@override
String toString() {
    return 'SesoriWorkLinkResolution(outcome: $outcome, resolvedAt: $resolvedAt, detail: $detail)';
}


}

/// @nodoc
abstract mixin class _$SesoriWorkLinkResolutionCopyWith<$Res> implements $SesoriWorkLinkResolutionCopyWith<$Res> {
  factory _$SesoriWorkLinkResolutionCopyWith(_SesoriWorkLinkResolution value, $Res Function(_SesoriWorkLinkResolution) _then) = __$SesoriWorkLinkResolutionCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriWorkLinkOutcome.unknown) SesoriWorkLinkOutcome outcome, int resolvedAt, String? detail
});




}
/// @nodoc
class __$SesoriWorkLinkResolutionCopyWithImpl<$Res>
    implements _$SesoriWorkLinkResolutionCopyWith<$Res> {
  __$SesoriWorkLinkResolutionCopyWithImpl(this._self, this._then);

  final _SesoriWorkLinkResolution _self;
  final $Res Function(_SesoriWorkLinkResolution) _then;

/// Create a copy of SesoriWorkLinkResolution
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? outcome = null,Object? resolvedAt = null,Object? detail = freezed,}) {
  return _then(_SesoriWorkLinkResolution(
outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as SesoriWorkLinkOutcome,resolvedAt: null == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as int,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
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
