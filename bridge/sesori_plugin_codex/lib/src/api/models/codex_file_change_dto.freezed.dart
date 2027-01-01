// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'codex_file_change_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CodexFileChangeParamsDto {

 String? get threadId; String? get turnId; CodexFileChangeItemDto get item;
/// Create a copy of CodexFileChangeParamsDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexFileChangeParamsDtoCopyWith<CodexFileChangeParamsDto> get copyWith => _$CodexFileChangeParamsDtoCopyWithImpl<CodexFileChangeParamsDto>(this as CodexFileChangeParamsDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexFileChangeParamsDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeParamsDto&&(identical(other.threadId, _this.threadId) || other.threadId == _this.threadId)&&(identical(other.turnId, _this.turnId) || other.turnId == _this.turnId)&&(identical(other.item, _this.item) || other.item == _this.item));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexFileChangeParamsDto;
  return Object.hash(runtimeType,_this.threadId,_this.turnId,_this.item);
}

@override
String toString() {
  final _this = this as CodexFileChangeParamsDto;
  return 'CodexFileChangeParamsDto(threadId: ${_this.threadId}, turnId: ${_this.turnId}, item: ${_this.item})';
}


}

/// @nodoc
abstract mixin class $CodexFileChangeParamsDtoCopyWith<$Res>  {
  factory $CodexFileChangeParamsDtoCopyWith(CodexFileChangeParamsDto value, $Res Function(CodexFileChangeParamsDto) _then) = _$CodexFileChangeParamsDtoCopyWithImpl;
@useResult
$Res call({
 String? threadId, String? turnId, CodexFileChangeItemDto item
});


$CodexFileChangeItemDtoCopyWith<$Res> get item;

}
/// @nodoc
class _$CodexFileChangeParamsDtoCopyWithImpl<$Res>
    implements $CodexFileChangeParamsDtoCopyWith<$Res> {
  _$CodexFileChangeParamsDtoCopyWithImpl(this._self, this._then);

  final CodexFileChangeParamsDto _self;
  final $Res Function(CodexFileChangeParamsDto) _then;

/// Create a copy of CodexFileChangeParamsDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? threadId = freezed,Object? turnId = freezed,Object? item = null,}) {
  return _then(CodexFileChangeParamsDto(
threadId: freezed == threadId ? _self.threadId : threadId // ignore: cast_nullable_to_non_nullable
as String?,turnId: freezed == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String?,item: null == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as CodexFileChangeItemDto,
  ));
}
/// Create a copy of CodexFileChangeParamsDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexFileChangeItemDtoCopyWith<$Res> get item {
  
  return $CodexFileChangeItemDtoCopyWith<$Res>(_self.item, (value) {
    return _then(_self.copyWith(item: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexFileChangeParamsDto implements CodexFileChangeParamsDto {
  const _CodexFileChangeParamsDto({required this.threadId, required this.turnId, required this.item});
  factory _CodexFileChangeParamsDto.fromJson(Map<String, dynamic> json) => _$CodexFileChangeParamsDtoFromJson(json);

@override final  String? threadId;
@override final  String? turnId;
@override final  CodexFileChangeItemDto item;

/// Create a copy of CodexFileChangeParamsDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexFileChangeParamsDtoCopyWith<_CodexFileChangeParamsDto> get copyWith => __$CodexFileChangeParamsDtoCopyWithImpl<_CodexFileChangeParamsDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexFileChangeParamsDto&&(identical(other.threadId, threadId) || other.threadId == threadId)&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.item, item) || other.item == item));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,threadId,turnId,item);
}

@override
String toString() {
    return 'CodexFileChangeParamsDto(threadId: $threadId, turnId: $turnId, item: $item)';
}


}

/// @nodoc
abstract mixin class _$CodexFileChangeParamsDtoCopyWith<$Res> implements $CodexFileChangeParamsDtoCopyWith<$Res> {
  factory _$CodexFileChangeParamsDtoCopyWith(_CodexFileChangeParamsDto value, $Res Function(_CodexFileChangeParamsDto) _then) = __$CodexFileChangeParamsDtoCopyWithImpl;
@override @useResult
$Res call({
 String? threadId, String? turnId, CodexFileChangeItemDto item
});


@override $CodexFileChangeItemDtoCopyWith<$Res> get item;

}
/// @nodoc
class __$CodexFileChangeParamsDtoCopyWithImpl<$Res>
    implements _$CodexFileChangeParamsDtoCopyWith<$Res> {
  __$CodexFileChangeParamsDtoCopyWithImpl(this._self, this._then);

  final _CodexFileChangeParamsDto _self;
  final $Res Function(_CodexFileChangeParamsDto) _then;

/// Create a copy of CodexFileChangeParamsDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? threadId = freezed,Object? turnId = freezed,Object? item = null,}) {
  return _then(_CodexFileChangeParamsDto(
threadId: freezed == threadId ? _self.threadId : threadId // ignore: cast_nullable_to_non_nullable
as String?,turnId: freezed == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String?,item: null == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as CodexFileChangeItemDto,
  ));
}

/// Create a copy of CodexFileChangeParamsDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexFileChangeItemDtoCopyWith<$Res> get item {
  
  return $CodexFileChangeItemDtoCopyWith<$Res>(_self.item, (value) {
    return _then(_self.copyWith(item: value));
  });
}
}


/// @nodoc
mixin _$CodexFileChangeItemDto {

@JsonKey(unknownEnumValue: CodexFileChangeItemType.unknown, defaultValue: CodexFileChangeItemType.unknown) CodexFileChangeItemType get type; String? get id;@JsonKey(fromJson: _fileChangeStatusFromJson) CodexFileChangeStatus get status;@JsonKey(fromJson: _fileChangeEntriesFromJson) List<CodexFileChangeEntryDto> get changes;
/// Create a copy of CodexFileChangeItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexFileChangeItemDtoCopyWith<CodexFileChangeItemDto> get copyWith => _$CodexFileChangeItemDtoCopyWithImpl<CodexFileChangeItemDto>(this as CodexFileChangeItemDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexFileChangeItemDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeItemDto&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.status, _this.status) || other.status == _this.status)&&const DeepCollectionEquality().equals(other.changes, _this.changes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexFileChangeItemDto;
  return Object.hash(runtimeType,_this.type,_this.id,_this.status,const DeepCollectionEquality().hash(_this.changes));
}

@override
String toString() {
  final _this = this as CodexFileChangeItemDto;
  return 'CodexFileChangeItemDto(type: ${_this.type}, id: ${_this.id}, status: ${_this.status}, changes: ${_this.changes})';
}


}

/// @nodoc
abstract mixin class $CodexFileChangeItemDtoCopyWith<$Res>  {
  factory $CodexFileChangeItemDtoCopyWith(CodexFileChangeItemDto value, $Res Function(CodexFileChangeItemDto) _then) = _$CodexFileChangeItemDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: CodexFileChangeItemType.unknown, defaultValue: CodexFileChangeItemType.unknown) CodexFileChangeItemType type, String? id,@JsonKey(fromJson: _fileChangeStatusFromJson) CodexFileChangeStatus status,@JsonKey(fromJson: _fileChangeEntriesFromJson) List<CodexFileChangeEntryDto> changes
});




}
/// @nodoc
class _$CodexFileChangeItemDtoCopyWithImpl<$Res>
    implements $CodexFileChangeItemDtoCopyWith<$Res> {
  _$CodexFileChangeItemDtoCopyWithImpl(this._self, this._then);

  final CodexFileChangeItemDto _self;
  final $Res Function(CodexFileChangeItemDto) _then;

/// Create a copy of CodexFileChangeItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? id = freezed,Object? status = null,Object? changes = null,}) {
  return _then(CodexFileChangeItemDto(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as CodexFileChangeItemType,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexFileChangeStatus,changes: null == changes ? _self.changes : changes // ignore: cast_nullable_to_non_nullable
as List<CodexFileChangeEntryDto>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexFileChangeItemDto implements CodexFileChangeItemDto {
  const _CodexFileChangeItemDto({@JsonKey(unknownEnumValue: CodexFileChangeItemType.unknown, defaultValue: CodexFileChangeItemType.unknown) required this.type, required this.id, @JsonKey(fromJson: _fileChangeStatusFromJson) required this.status, @JsonKey(fromJson: _fileChangeEntriesFromJson) required  List<CodexFileChangeEntryDto> changes}): _changes = changes;
  factory _CodexFileChangeItemDto.fromJson(Map<String, dynamic> json) => _$CodexFileChangeItemDtoFromJson(json);

@override@JsonKey(unknownEnumValue: CodexFileChangeItemType.unknown, defaultValue: CodexFileChangeItemType.unknown) final  CodexFileChangeItemType type;
@override final  String? id;
@override@JsonKey(fromJson: _fileChangeStatusFromJson) final  CodexFileChangeStatus status;
 final  List<CodexFileChangeEntryDto> _changes;
@override@JsonKey(fromJson: _fileChangeEntriesFromJson) List<CodexFileChangeEntryDto> get changes {
  if (_changes is EqualUnmodifiableListView) return _changes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_changes);
}


/// Create a copy of CodexFileChangeItemDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexFileChangeItemDtoCopyWith<_CodexFileChangeItemDto> get copyWith => __$CodexFileChangeItemDtoCopyWithImpl<_CodexFileChangeItemDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexFileChangeItemDto&&(identical(other.type, type) || other.type == type)&&(identical(other.id, id) || other.id == id)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.changes, _changes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,id,status,const DeepCollectionEquality().hash(_changes));
}

@override
String toString() {
    return 'CodexFileChangeItemDto(type: $type, id: $id, status: $status, changes: $changes)';
}


}

/// @nodoc
abstract mixin class _$CodexFileChangeItemDtoCopyWith<$Res> implements $CodexFileChangeItemDtoCopyWith<$Res> {
  factory _$CodexFileChangeItemDtoCopyWith(_CodexFileChangeItemDto value, $Res Function(_CodexFileChangeItemDto) _then) = __$CodexFileChangeItemDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: CodexFileChangeItemType.unknown, defaultValue: CodexFileChangeItemType.unknown) CodexFileChangeItemType type, String? id,@JsonKey(fromJson: _fileChangeStatusFromJson) CodexFileChangeStatus status,@JsonKey(fromJson: _fileChangeEntriesFromJson) List<CodexFileChangeEntryDto> changes
});




}
/// @nodoc
class __$CodexFileChangeItemDtoCopyWithImpl<$Res>
    implements _$CodexFileChangeItemDtoCopyWith<$Res> {
  __$CodexFileChangeItemDtoCopyWithImpl(this._self, this._then);

  final _CodexFileChangeItemDto _self;
  final $Res Function(_CodexFileChangeItemDto) _then;

/// Create a copy of CodexFileChangeItemDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? id = freezed,Object? status = null,Object? changes = null,}) {
  return _then(_CodexFileChangeItemDto(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as CodexFileChangeItemType,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as CodexFileChangeStatus,changes: null == changes ? _self._changes : changes // ignore: cast_nullable_to_non_nullable
as List<CodexFileChangeEntryDto>,
  ));
}


}


/// @nodoc
mixin _$CodexFileChangeEntryDto {

@JsonKey(fromJson: _stringOrNull) String? get path;@JsonKey(fromJson: _stringOrNull) String? get diff;@JsonKey(fromJson: _fileChangeKindFromJson) CodexFileChangeKindDto get kind;
/// Create a copy of CodexFileChangeEntryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexFileChangeEntryDtoCopyWith<CodexFileChangeEntryDto> get copyWith => _$CodexFileChangeEntryDtoCopyWithImpl<CodexFileChangeEntryDto>(this as CodexFileChangeEntryDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CodexFileChangeEntryDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeEntryDto&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.diff, _this.diff) || other.diff == _this.diff)&&(identical(other.kind, _this.kind) || other.kind == _this.kind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CodexFileChangeEntryDto;
  return Object.hash(runtimeType,_this.path,_this.diff,_this.kind);
}

@override
String toString() {
  final _this = this as CodexFileChangeEntryDto;
  return 'CodexFileChangeEntryDto(path: ${_this.path}, diff: ${_this.diff}, kind: ${_this.kind})';
}


}

/// @nodoc
abstract mixin class $CodexFileChangeEntryDtoCopyWith<$Res>  {
  factory $CodexFileChangeEntryDtoCopyWith(CodexFileChangeEntryDto value, $Res Function(CodexFileChangeEntryDto) _then) = _$CodexFileChangeEntryDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? path,@JsonKey(fromJson: _stringOrNull) String? diff,@JsonKey(fromJson: _fileChangeKindFromJson) CodexFileChangeKindDto kind
});


$CodexFileChangeKindDtoCopyWith<$Res> get kind;

}
/// @nodoc
class _$CodexFileChangeEntryDtoCopyWithImpl<$Res>
    implements $CodexFileChangeEntryDtoCopyWith<$Res> {
  _$CodexFileChangeEntryDtoCopyWithImpl(this._self, this._then);

  final CodexFileChangeEntryDto _self;
  final $Res Function(CodexFileChangeEntryDto) _then;

/// Create a copy of CodexFileChangeEntryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? path = freezed,Object? diff = freezed,Object? kind = null,}) {
  return _then(CodexFileChangeEntryDto(
path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,diff: freezed == diff ? _self.diff : diff // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CodexFileChangeKindDto,
  ));
}
/// Create a copy of CodexFileChangeEntryDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexFileChangeKindDtoCopyWith<$Res> get kind {
  
  return $CodexFileChangeKindDtoCopyWith<$Res>(_self.kind, (value) {
    return _then(_self.copyWith(kind: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _CodexFileChangeEntryDto implements CodexFileChangeEntryDto {
  const _CodexFileChangeEntryDto({@JsonKey(fromJson: _stringOrNull) required this.path, @JsonKey(fromJson: _stringOrNull) required this.diff, @JsonKey(fromJson: _fileChangeKindFromJson) required this.kind});
  factory _CodexFileChangeEntryDto.fromJson(Map<String, dynamic> json) => _$CodexFileChangeEntryDtoFromJson(json);

@override@JsonKey(fromJson: _stringOrNull) final  String? path;
@override@JsonKey(fromJson: _stringOrNull) final  String? diff;
@override@JsonKey(fromJson: _fileChangeKindFromJson) final  CodexFileChangeKindDto kind;

/// Create a copy of CodexFileChangeEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodexFileChangeEntryDtoCopyWith<_CodexFileChangeEntryDto> get copyWith => __$CodexFileChangeEntryDtoCopyWithImpl<_CodexFileChangeEntryDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodexFileChangeEntryDto&&(identical(other.path, path) || other.path == path)&&(identical(other.diff, diff) || other.diff == diff)&&(identical(other.kind, kind) || other.kind == kind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,path,diff,kind);
}

@override
String toString() {
    return 'CodexFileChangeEntryDto(path: $path, diff: $diff, kind: $kind)';
}


}

/// @nodoc
abstract mixin class _$CodexFileChangeEntryDtoCopyWith<$Res> implements $CodexFileChangeEntryDtoCopyWith<$Res> {
  factory _$CodexFileChangeEntryDtoCopyWith(_CodexFileChangeEntryDto value, $Res Function(_CodexFileChangeEntryDto) _then) = __$CodexFileChangeEntryDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? path,@JsonKey(fromJson: _stringOrNull) String? diff,@JsonKey(fromJson: _fileChangeKindFromJson) CodexFileChangeKindDto kind
});


@override $CodexFileChangeKindDtoCopyWith<$Res> get kind;

}
/// @nodoc
class __$CodexFileChangeEntryDtoCopyWithImpl<$Res>
    implements _$CodexFileChangeEntryDtoCopyWith<$Res> {
  __$CodexFileChangeEntryDtoCopyWithImpl(this._self, this._then);

  final _CodexFileChangeEntryDto _self;
  final $Res Function(_CodexFileChangeEntryDto) _then;

/// Create a copy of CodexFileChangeEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? path = freezed,Object? diff = freezed,Object? kind = null,}) {
  return _then(_CodexFileChangeEntryDto(
path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,diff: freezed == diff ? _self.diff : diff // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CodexFileChangeKindDto,
  ));
}

/// Create a copy of CodexFileChangeEntryDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodexFileChangeKindDtoCopyWith<$Res> get kind {
  
  return $CodexFileChangeKindDtoCopyWith<$Res>(_self.kind, (value) {
    return _then(_self.copyWith(kind: value));
  });
}
}

CodexFileChangeKindDto _$CodexFileChangeKindDtoFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'add':
          return CodexFileChangeAdd.fromJson(
            json
          );
                case 'delete':
          return CodexFileChangeDelete.fromJson(
            json
          );
                case 'update':
          return CodexFileChangeUpdate.fromJson(
            json
          );
        
          default:
            return CodexFileChangeUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$CodexFileChangeKindDto {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeKindDto);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexFileChangeKindDto()';
}


}

/// @nodoc
class $CodexFileChangeKindDtoCopyWith<$Res>  {
$CodexFileChangeKindDtoCopyWith(CodexFileChangeKindDto _, $Res Function(CodexFileChangeKindDto) __);
}



/// @nodoc
@JsonSerializable(createToJson: false)

class CodexFileChangeAdd implements CodexFileChangeKindDto {
  const CodexFileChangeAdd({ String? $type}): $type = $type ?? 'add';
  factory CodexFileChangeAdd.fromJson(Map<String, dynamic> json) => _$CodexFileChangeAddFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeAdd);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexFileChangeKindDto.add()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class CodexFileChangeDelete implements CodexFileChangeKindDto {
  const CodexFileChangeDelete({ String? $type}): $type = $type ?? 'delete';
  factory CodexFileChangeDelete.fromJson(Map<String, dynamic> json) => _$CodexFileChangeDeleteFromJson(json);



@JsonKey(name: 'type')
final String $type;





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeDelete);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CodexFileChangeKindDto.delete()';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class CodexFileChangeUpdate implements CodexFileChangeKindDto {
  const CodexFileChangeUpdate({@JsonKey(name: "move_path", fromJson: _stringOrNull) required this.movePath,  String? $type}): $type = $type ?? 'update';
  factory CodexFileChangeUpdate.fromJson(Map<String, dynamic> json) => _$CodexFileChangeUpdateFromJson(json);

@JsonKey(name: "move_path", fromJson: _stringOrNull) final  String? movePath;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of CodexFileChangeKindDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexFileChangeUpdateCopyWith<CodexFileChangeUpdate> get copyWith => _$CodexFileChangeUpdateCopyWithImpl<CodexFileChangeUpdate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeUpdate&&(identical(other.movePath, movePath) || other.movePath == movePath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,movePath);
}

@override
String toString() {
    return 'CodexFileChangeKindDto.update(movePath: $movePath)';
}


}

/// @nodoc
abstract mixin class $CodexFileChangeUpdateCopyWith<$Res> implements $CodexFileChangeKindDtoCopyWith<$Res> {
  factory $CodexFileChangeUpdateCopyWith(CodexFileChangeUpdate value, $Res Function(CodexFileChangeUpdate) _then) = _$CodexFileChangeUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "move_path", fromJson: _stringOrNull) String? movePath
});




}
/// @nodoc
class _$CodexFileChangeUpdateCopyWithImpl<$Res>
    implements $CodexFileChangeUpdateCopyWith<$Res> {
  _$CodexFileChangeUpdateCopyWithImpl(this._self, this._then);

  final CodexFileChangeUpdate _self;
  final $Res Function(CodexFileChangeUpdate) _then;

/// Create a copy of CodexFileChangeKindDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? movePath = freezed,}) {
  return _then(CodexFileChangeUpdate(
movePath: freezed == movePath ? _self.movePath : movePath // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable(createToJson: false)

class CodexFileChangeUnknown implements CodexFileChangeKindDto {
  const CodexFileChangeUnknown({@JsonKey(fromJson: _stringOrNull) required this.type});
  factory CodexFileChangeUnknown.fromJson(Map<String, dynamic> json) => _$CodexFileChangeUnknownFromJson(json);

@JsonKey(fromJson: _stringOrNull) final  String? type;

/// Create a copy of CodexFileChangeKindDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodexFileChangeUnknownCopyWith<CodexFileChangeUnknown> get copyWith => _$CodexFileChangeUnknownCopyWithImpl<CodexFileChangeUnknown>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CodexFileChangeUnknown&&(identical(other.type, type) || other.type == type));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type);
}

@override
String toString() {
    return 'CodexFileChangeKindDto.unknown(type: $type)';
}


}

/// @nodoc
abstract mixin class $CodexFileChangeUnknownCopyWith<$Res> implements $CodexFileChangeKindDtoCopyWith<$Res> {
  factory $CodexFileChangeUnknownCopyWith(CodexFileChangeUnknown value, $Res Function(CodexFileChangeUnknown) _then) = _$CodexFileChangeUnknownCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? type
});




}
/// @nodoc
class _$CodexFileChangeUnknownCopyWithImpl<$Res>
    implements $CodexFileChangeUnknownCopyWith<$Res> {
  _$CodexFileChangeUnknownCopyWithImpl(this._self, this._then);

  final CodexFileChangeUnknown _self;
  final $Res Function(CodexFileChangeUnknown) _then;

/// Create a copy of CodexFileChangeKindDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? type = freezed,}) {
  return _then(CodexFileChangeUnknown(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
