// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_key_record_storage.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RoomKeyRecord {

 String get bridgeId;/// The bridge's Ed25519 identity key I_b that signed the `ready`.
 String get identityKey;/// The room key, base64url as the bridge sent it.
 String get roomKey;
/// Create a copy of RoomKeyRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoomKeyRecordCopyWith<RoomKeyRecord> get copyWith => _$RoomKeyRecordCopyWithImpl<RoomKeyRecord>(this as RoomKeyRecord, _$identity);

  /// Serializes this RoomKeyRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RoomKeyRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoomKeyRecord&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.identityKey, _this.identityKey) || other.identityKey == _this.identityKey)&&(identical(other.roomKey, _this.roomKey) || other.roomKey == _this.roomKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RoomKeyRecord;
  return Object.hash(runtimeType,_this.bridgeId,_this.identityKey,_this.roomKey);
}

@override
String toString() {
  final _this = this as RoomKeyRecord;
  return 'RoomKeyRecord(bridgeId: ${_this.bridgeId}, identityKey: ${_this.identityKey}, roomKey: ${_this.roomKey})';
}


}

/// @nodoc
abstract mixin class $RoomKeyRecordCopyWith<$Res>  {
  factory $RoomKeyRecordCopyWith(RoomKeyRecord value, $Res Function(RoomKeyRecord) _then) = _$RoomKeyRecordCopyWithImpl;
@useResult
$Res call({
 String bridgeId, String identityKey, String roomKey
});




}
/// @nodoc
class _$RoomKeyRecordCopyWithImpl<$Res>
    implements $RoomKeyRecordCopyWith<$Res> {
  _$RoomKeyRecordCopyWithImpl(this._self, this._then);

  final RoomKeyRecord _self;
  final $Res Function(RoomKeyRecord) _then;

/// Create a copy of RoomKeyRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bridgeId = null,Object? identityKey = null,Object? roomKey = null,}) {
  return _then(RoomKeyRecord(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,identityKey: null == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String,roomKey: null == roomKey ? _self.roomKey : roomKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RoomKeyRecord implements RoomKeyRecord {
  const _RoomKeyRecord({required this.bridgeId, required this.identityKey, required this.roomKey});
  factory _RoomKeyRecord.fromJson(Map<String, dynamic> json) => _$RoomKeyRecordFromJson(json);

@override final  String bridgeId;
/// The bridge's Ed25519 identity key I_b that signed the `ready`.
@override final  String identityKey;
/// The room key, base64url as the bridge sent it.
@override final  String roomKey;

/// Create a copy of RoomKeyRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoomKeyRecordCopyWith<_RoomKeyRecord> get copyWith => __$RoomKeyRecordCopyWithImpl<_RoomKeyRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoomKeyRecordToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoomKeyRecord&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.identityKey, identityKey) || other.identityKey == identityKey)&&(identical(other.roomKey, roomKey) || other.roomKey == roomKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeId,identityKey,roomKey);
}

@override
String toString() {
    return 'RoomKeyRecord(bridgeId: $bridgeId, identityKey: $identityKey, roomKey: $roomKey)';
}


}

/// @nodoc
abstract mixin class _$RoomKeyRecordCopyWith<$Res> implements $RoomKeyRecordCopyWith<$Res> {
  factory _$RoomKeyRecordCopyWith(_RoomKeyRecord value, $Res Function(_RoomKeyRecord) _then) = __$RoomKeyRecordCopyWithImpl;
@override @useResult
$Res call({
 String bridgeId, String identityKey, String roomKey
});




}
/// @nodoc
class __$RoomKeyRecordCopyWithImpl<$Res>
    implements _$RoomKeyRecordCopyWith<$Res> {
  __$RoomKeyRecordCopyWithImpl(this._self, this._then);

  final _RoomKeyRecord _self;
  final $Res Function(_RoomKeyRecord) _then;

/// Create a copy of RoomKeyRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeId = null,Object? identityKey = null,Object? roomKey = null,}) {
  return _then(_RoomKeyRecord(
bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,identityKey: null == identityKey ? _self.identityKey : identityKey // ignore: cast_nullable_to_non_nullable
as String,roomKey: null == roomKey ? _self.roomKey : roomKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$RoomKeyRecordList {

 List<RoomKeyRecord> get records;
/// Create a copy of RoomKeyRecordList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoomKeyRecordListCopyWith<RoomKeyRecordList> get copyWith => _$RoomKeyRecordListCopyWithImpl<RoomKeyRecordList>(this as RoomKeyRecordList, _$identity);

  /// Serializes this RoomKeyRecordList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RoomKeyRecordList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoomKeyRecordList&&const DeepCollectionEquality().equals(other.records, _this.records));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RoomKeyRecordList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.records));
}

@override
String toString() {
  final _this = this as RoomKeyRecordList;
  return 'RoomKeyRecordList(records: ${_this.records})';
}


}

/// @nodoc
abstract mixin class $RoomKeyRecordListCopyWith<$Res>  {
  factory $RoomKeyRecordListCopyWith(RoomKeyRecordList value, $Res Function(RoomKeyRecordList) _then) = _$RoomKeyRecordListCopyWithImpl;
@useResult
$Res call({
 List<RoomKeyRecord> records
});




}
/// @nodoc
class _$RoomKeyRecordListCopyWithImpl<$Res>
    implements $RoomKeyRecordListCopyWith<$Res> {
  _$RoomKeyRecordListCopyWithImpl(this._self, this._then);

  final RoomKeyRecordList _self;
  final $Res Function(RoomKeyRecordList) _then;

/// Create a copy of RoomKeyRecordList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? records = null,}) {
  return _then(RoomKeyRecordList(
records: null == records ? _self.records : records // ignore: cast_nullable_to_non_nullable
as List<RoomKeyRecord>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RoomKeyRecordList implements RoomKeyRecordList {
  const _RoomKeyRecordList({required  List<RoomKeyRecord> records}): _records = records;
  factory _RoomKeyRecordList.fromJson(Map<String, dynamic> json) => _$RoomKeyRecordListFromJson(json);

 final  List<RoomKeyRecord> _records;
@override List<RoomKeyRecord> get records {
  if (_records is EqualUnmodifiableListView) return _records;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_records);
}


/// Create a copy of RoomKeyRecordList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoomKeyRecordListCopyWith<_RoomKeyRecordList> get copyWith => __$RoomKeyRecordListCopyWithImpl<_RoomKeyRecordList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoomKeyRecordListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoomKeyRecordList&&const DeepCollectionEquality().equals(other.records, _records));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_records));
}

@override
String toString() {
    return 'RoomKeyRecordList(records: $records)';
}


}

/// @nodoc
abstract mixin class _$RoomKeyRecordListCopyWith<$Res> implements $RoomKeyRecordListCopyWith<$Res> {
  factory _$RoomKeyRecordListCopyWith(_RoomKeyRecordList value, $Res Function(_RoomKeyRecordList) _then) = __$RoomKeyRecordListCopyWithImpl;
@override @useResult
$Res call({
 List<RoomKeyRecord> records
});




}
/// @nodoc
class __$RoomKeyRecordListCopyWithImpl<$Res>
    implements _$RoomKeyRecordListCopyWith<$Res> {
  __$RoomKeyRecordListCopyWithImpl(this._self, this._then);

  final _RoomKeyRecordList _self;
  final $Res Function(_RoomKeyRecordList) _then;

/// Create a copy of RoomKeyRecordList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? records = null,}) {
  return _then(_RoomKeyRecordList(
records: null == records ? _self._records : records // ignore: cast_nullable_to_non_nullable
as List<RoomKeyRecord>,
  ));
}


}

// dart format on
