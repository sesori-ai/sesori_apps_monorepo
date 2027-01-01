// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hermes_session_update_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HermesSessionUpdateDto {

 String? get sessionUpdate;@JsonKey(name: "_meta") HermesUpdateMetaDto? get meta; HermesTextContentDto? get content;
/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesSessionUpdateDtoCopyWith<HermesSessionUpdateDto> get copyWith => _$HermesSessionUpdateDtoCopyWithImpl<HermesSessionUpdateDto>(this as HermesSessionUpdateDto, _$identity);

  /// Serializes this HermesSessionUpdateDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesSessionUpdateDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesSessionUpdateDto&&(identical(other.sessionUpdate, _this.sessionUpdate) || other.sessionUpdate == _this.sessionUpdate)&&(identical(other.meta, _this.meta) || other.meta == _this.meta)&&(identical(other.content, _this.content) || other.content == _this.content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesSessionUpdateDto;
  return Object.hash(runtimeType,_this.sessionUpdate,_this.meta,_this.content);
}

@override
String toString() {
  final _this = this as HermesSessionUpdateDto;
  return 'HermesSessionUpdateDto(sessionUpdate: ${_this.sessionUpdate}, meta: ${_this.meta}, content: ${_this.content})';
}


}

/// @nodoc
abstract mixin class $HermesSessionUpdateDtoCopyWith<$Res>  {
  factory $HermesSessionUpdateDtoCopyWith(HermesSessionUpdateDto value, $Res Function(HermesSessionUpdateDto) _then) = _$HermesSessionUpdateDtoCopyWithImpl;
@useResult
$Res call({
 String? sessionUpdate,@JsonKey(name: "_meta") HermesUpdateMetaDto? meta, HermesTextContentDto? content
});


$HermesUpdateMetaDtoCopyWith<$Res>? get meta;$HermesTextContentDtoCopyWith<$Res>? get content;

}
/// @nodoc
class _$HermesSessionUpdateDtoCopyWithImpl<$Res>
    implements $HermesSessionUpdateDtoCopyWith<$Res> {
  _$HermesSessionUpdateDtoCopyWithImpl(this._self, this._then);

  final HermesSessionUpdateDto _self;
  final $Res Function(HermesSessionUpdateDto) _then;

/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionUpdate = freezed,Object? meta = freezed,Object? content = freezed,}) {
  return _then(HermesSessionUpdateDto(
sessionUpdate: freezed == sessionUpdate ? _self.sessionUpdate : sessionUpdate // ignore: cast_nullable_to_non_nullable
as String?,meta: freezed == meta ? _self.meta : meta // ignore: cast_nullable_to_non_nullable
as HermesUpdateMetaDto?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as HermesTextContentDto?,
  ));
}
/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesUpdateMetaDtoCopyWith<$Res>? get meta {
    if (_self.meta == null) {
    return null;
  }

  return $HermesUpdateMetaDtoCopyWith<$Res>(_self.meta!, (value) {
    return _then(_self.copyWith(meta: value));
  });
}/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesTextContentDtoCopyWith<$Res>? get content {
    if (_self.content == null) {
    return null;
  }

  return $HermesTextContentDtoCopyWith<$Res>(_self.content!, (value) {
    return _then(_self.copyWith(content: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _HermesSessionUpdateDto implements HermesSessionUpdateDto {
  const _HermesSessionUpdateDto({required this.sessionUpdate, @JsonKey(name: "_meta") required this.meta, required this.content});
  factory _HermesSessionUpdateDto.fromJson(Map<String, dynamic> json) => _$HermesSessionUpdateDtoFromJson(json);

@override final  String? sessionUpdate;
@override@JsonKey(name: "_meta") final  HermesUpdateMetaDto? meta;
@override final  HermesTextContentDto? content;

/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesSessionUpdateDtoCopyWith<_HermesSessionUpdateDto> get copyWith => __$HermesSessionUpdateDtoCopyWithImpl<_HermesSessionUpdateDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesSessionUpdateDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesSessionUpdateDto&&(identical(other.sessionUpdate, sessionUpdate) || other.sessionUpdate == sessionUpdate)&&(identical(other.meta, meta) || other.meta == meta)&&(identical(other.content, content) || other.content == content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionUpdate,meta,content);
}

@override
String toString() {
    return 'HermesSessionUpdateDto(sessionUpdate: $sessionUpdate, meta: $meta, content: $content)';
}


}

/// @nodoc
abstract mixin class _$HermesSessionUpdateDtoCopyWith<$Res> implements $HermesSessionUpdateDtoCopyWith<$Res> {
  factory _$HermesSessionUpdateDtoCopyWith(_HermesSessionUpdateDto value, $Res Function(_HermesSessionUpdateDto) _then) = __$HermesSessionUpdateDtoCopyWithImpl;
@override @useResult
$Res call({
 String? sessionUpdate,@JsonKey(name: "_meta") HermesUpdateMetaDto? meta, HermesTextContentDto? content
});


@override $HermesUpdateMetaDtoCopyWith<$Res>? get meta;@override $HermesTextContentDtoCopyWith<$Res>? get content;

}
/// @nodoc
class __$HermesSessionUpdateDtoCopyWithImpl<$Res>
    implements _$HermesSessionUpdateDtoCopyWith<$Res> {
  __$HermesSessionUpdateDtoCopyWithImpl(this._self, this._then);

  final _HermesSessionUpdateDto _self;
  final $Res Function(_HermesSessionUpdateDto) _then;

/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionUpdate = freezed,Object? meta = freezed,Object? content = freezed,}) {
  return _then(_HermesSessionUpdateDto(
sessionUpdate: freezed == sessionUpdate ? _self.sessionUpdate : sessionUpdate // ignore: cast_nullable_to_non_nullable
as String?,meta: freezed == meta ? _self.meta : meta // ignore: cast_nullable_to_non_nullable
as HermesUpdateMetaDto?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as HermesTextContentDto?,
  ));
}

/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesUpdateMetaDtoCopyWith<$Res>? get meta {
    if (_self.meta == null) {
    return null;
  }

  return $HermesUpdateMetaDtoCopyWith<$Res>(_self.meta!, (value) {
    return _then(_self.copyWith(meta: value));
  });
}/// Create a copy of HermesSessionUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesTextContentDtoCopyWith<$Res>? get content {
    if (_self.content == null) {
    return null;
  }

  return $HermesTextContentDtoCopyWith<$Res>(_self.content!, (value) {
    return _then(_self.copyWith(content: value));
  });
}
}


/// @nodoc
mixin _$HermesUpdateMetaDto {

 HermesMetaDto? get hermes;
/// Create a copy of HermesUpdateMetaDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesUpdateMetaDtoCopyWith<HermesUpdateMetaDto> get copyWith => _$HermesUpdateMetaDtoCopyWithImpl<HermesUpdateMetaDto>(this as HermesUpdateMetaDto, _$identity);

  /// Serializes this HermesUpdateMetaDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesUpdateMetaDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesUpdateMetaDto&&(identical(other.hermes, _this.hermes) || other.hermes == _this.hermes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesUpdateMetaDto;
  return Object.hash(runtimeType,_this.hermes);
}

@override
String toString() {
  final _this = this as HermesUpdateMetaDto;
  return 'HermesUpdateMetaDto(hermes: ${_this.hermes})';
}


}

/// @nodoc
abstract mixin class $HermesUpdateMetaDtoCopyWith<$Res>  {
  factory $HermesUpdateMetaDtoCopyWith(HermesUpdateMetaDto value, $Res Function(HermesUpdateMetaDto) _then) = _$HermesUpdateMetaDtoCopyWithImpl;
@useResult
$Res call({
 HermesMetaDto? hermes
});


$HermesMetaDtoCopyWith<$Res>? get hermes;

}
/// @nodoc
class _$HermesUpdateMetaDtoCopyWithImpl<$Res>
    implements $HermesUpdateMetaDtoCopyWith<$Res> {
  _$HermesUpdateMetaDtoCopyWithImpl(this._self, this._then);

  final HermesUpdateMetaDto _self;
  final $Res Function(HermesUpdateMetaDto) _then;

/// Create a copy of HermesUpdateMetaDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? hermes = freezed,}) {
  return _then(HermesUpdateMetaDto(
hermes: freezed == hermes ? _self.hermes : hermes // ignore: cast_nullable_to_non_nullable
as HermesMetaDto?,
  ));
}
/// Create a copy of HermesUpdateMetaDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesMetaDtoCopyWith<$Res>? get hermes {
    if (_self.hermes == null) {
    return null;
  }

  return $HermesMetaDtoCopyWith<$Res>(_self.hermes!, (value) {
    return _then(_self.copyWith(hermes: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _HermesUpdateMetaDto implements HermesUpdateMetaDto {
  const _HermesUpdateMetaDto({required this.hermes});
  factory _HermesUpdateMetaDto.fromJson(Map<String, dynamic> json) => _$HermesUpdateMetaDtoFromJson(json);

@override final  HermesMetaDto? hermes;

/// Create a copy of HermesUpdateMetaDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesUpdateMetaDtoCopyWith<_HermesUpdateMetaDto> get copyWith => __$HermesUpdateMetaDtoCopyWithImpl<_HermesUpdateMetaDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesUpdateMetaDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesUpdateMetaDto&&(identical(other.hermes, hermes) || other.hermes == hermes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,hermes);
}

@override
String toString() {
    return 'HermesUpdateMetaDto(hermes: $hermes)';
}


}

/// @nodoc
abstract mixin class _$HermesUpdateMetaDtoCopyWith<$Res> implements $HermesUpdateMetaDtoCopyWith<$Res> {
  factory _$HermesUpdateMetaDtoCopyWith(_HermesUpdateMetaDto value, $Res Function(_HermesUpdateMetaDto) _then) = __$HermesUpdateMetaDtoCopyWithImpl;
@override @useResult
$Res call({
 HermesMetaDto? hermes
});


@override $HermesMetaDtoCopyWith<$Res>? get hermes;

}
/// @nodoc
class __$HermesUpdateMetaDtoCopyWithImpl<$Res>
    implements _$HermesUpdateMetaDtoCopyWith<$Res> {
  __$HermesUpdateMetaDtoCopyWithImpl(this._self, this._then);

  final _HermesUpdateMetaDto _self;
  final $Res Function(_HermesUpdateMetaDto) _then;

/// Create a copy of HermesUpdateMetaDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? hermes = freezed,}) {
  return _then(_HermesUpdateMetaDto(
hermes: freezed == hermes ? _self.hermes : hermes // ignore: cast_nullable_to_non_nullable
as HermesMetaDto?,
  ));
}

/// Create a copy of HermesUpdateMetaDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesMetaDtoCopyWith<$Res>? get hermes {
    if (_self.hermes == null) {
    return null;
  }

  return $HermesMetaDtoCopyWith<$Res>(_self.hermes!, (value) {
    return _then(_self.copyWith(hermes: value));
  });
}
}


/// @nodoc
mixin _$HermesMetaDto {

 bool? get compactionSummary; bool? get containsCompactionSummary; HermesSessionProvenanceDto? get sessionProvenance;
/// Create a copy of HermesMetaDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesMetaDtoCopyWith<HermesMetaDto> get copyWith => _$HermesMetaDtoCopyWithImpl<HermesMetaDto>(this as HermesMetaDto, _$identity);

  /// Serializes this HermesMetaDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesMetaDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesMetaDto&&(identical(other.compactionSummary, _this.compactionSummary) || other.compactionSummary == _this.compactionSummary)&&(identical(other.containsCompactionSummary, _this.containsCompactionSummary) || other.containsCompactionSummary == _this.containsCompactionSummary)&&(identical(other.sessionProvenance, _this.sessionProvenance) || other.sessionProvenance == _this.sessionProvenance));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesMetaDto;
  return Object.hash(runtimeType,_this.compactionSummary,_this.containsCompactionSummary,_this.sessionProvenance);
}

@override
String toString() {
  final _this = this as HermesMetaDto;
  return 'HermesMetaDto(compactionSummary: ${_this.compactionSummary}, containsCompactionSummary: ${_this.containsCompactionSummary}, sessionProvenance: ${_this.sessionProvenance})';
}


}

/// @nodoc
abstract mixin class $HermesMetaDtoCopyWith<$Res>  {
  factory $HermesMetaDtoCopyWith(HermesMetaDto value, $Res Function(HermesMetaDto) _then) = _$HermesMetaDtoCopyWithImpl;
@useResult
$Res call({
 bool? compactionSummary, bool? containsCompactionSummary, HermesSessionProvenanceDto? sessionProvenance
});


$HermesSessionProvenanceDtoCopyWith<$Res>? get sessionProvenance;

}
/// @nodoc
class _$HermesMetaDtoCopyWithImpl<$Res>
    implements $HermesMetaDtoCopyWith<$Res> {
  _$HermesMetaDtoCopyWithImpl(this._self, this._then);

  final HermesMetaDto _self;
  final $Res Function(HermesMetaDto) _then;

/// Create a copy of HermesMetaDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? compactionSummary = freezed,Object? containsCompactionSummary = freezed,Object? sessionProvenance = freezed,}) {
  return _then(HermesMetaDto(
compactionSummary: freezed == compactionSummary ? _self.compactionSummary : compactionSummary // ignore: cast_nullable_to_non_nullable
as bool?,containsCompactionSummary: freezed == containsCompactionSummary ? _self.containsCompactionSummary : containsCompactionSummary // ignore: cast_nullable_to_non_nullable
as bool?,sessionProvenance: freezed == sessionProvenance ? _self.sessionProvenance : sessionProvenance // ignore: cast_nullable_to_non_nullable
as HermesSessionProvenanceDto?,
  ));
}
/// Create a copy of HermesMetaDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesSessionProvenanceDtoCopyWith<$Res>? get sessionProvenance {
    if (_self.sessionProvenance == null) {
    return null;
  }

  return $HermesSessionProvenanceDtoCopyWith<$Res>(_self.sessionProvenance!, (value) {
    return _then(_self.copyWith(sessionProvenance: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _HermesMetaDto implements HermesMetaDto {
  const _HermesMetaDto({required this.compactionSummary, required this.containsCompactionSummary, required this.sessionProvenance});
  factory _HermesMetaDto.fromJson(Map<String, dynamic> json) => _$HermesMetaDtoFromJson(json);

@override final  bool? compactionSummary;
@override final  bool? containsCompactionSummary;
@override final  HermesSessionProvenanceDto? sessionProvenance;

/// Create a copy of HermesMetaDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesMetaDtoCopyWith<_HermesMetaDto> get copyWith => __$HermesMetaDtoCopyWithImpl<_HermesMetaDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesMetaDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesMetaDto&&(identical(other.compactionSummary, compactionSummary) || other.compactionSummary == compactionSummary)&&(identical(other.containsCompactionSummary, containsCompactionSummary) || other.containsCompactionSummary == containsCompactionSummary)&&(identical(other.sessionProvenance, sessionProvenance) || other.sessionProvenance == sessionProvenance));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,compactionSummary,containsCompactionSummary,sessionProvenance);
}

@override
String toString() {
    return 'HermesMetaDto(compactionSummary: $compactionSummary, containsCompactionSummary: $containsCompactionSummary, sessionProvenance: $sessionProvenance)';
}


}

/// @nodoc
abstract mixin class _$HermesMetaDtoCopyWith<$Res> implements $HermesMetaDtoCopyWith<$Res> {
  factory _$HermesMetaDtoCopyWith(_HermesMetaDto value, $Res Function(_HermesMetaDto) _then) = __$HermesMetaDtoCopyWithImpl;
@override @useResult
$Res call({
 bool? compactionSummary, bool? containsCompactionSummary, HermesSessionProvenanceDto? sessionProvenance
});


@override $HermesSessionProvenanceDtoCopyWith<$Res>? get sessionProvenance;

}
/// @nodoc
class __$HermesMetaDtoCopyWithImpl<$Res>
    implements _$HermesMetaDtoCopyWith<$Res> {
  __$HermesMetaDtoCopyWithImpl(this._self, this._then);

  final _HermesMetaDto _self;
  final $Res Function(_HermesMetaDto) _then;

/// Create a copy of HermesMetaDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? compactionSummary = freezed,Object? containsCompactionSummary = freezed,Object? sessionProvenance = freezed,}) {
  return _then(_HermesMetaDto(
compactionSummary: freezed == compactionSummary ? _self.compactionSummary : compactionSummary // ignore: cast_nullable_to_non_nullable
as bool?,containsCompactionSummary: freezed == containsCompactionSummary ? _self.containsCompactionSummary : containsCompactionSummary // ignore: cast_nullable_to_non_nullable
as bool?,sessionProvenance: freezed == sessionProvenance ? _self.sessionProvenance : sessionProvenance // ignore: cast_nullable_to_non_nullable
as HermesSessionProvenanceDto?,
  ));
}

/// Create a copy of HermesMetaDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesSessionProvenanceDtoCopyWith<$Res>? get sessionProvenance {
    if (_self.sessionProvenance == null) {
    return null;
  }

  return $HermesSessionProvenanceDtoCopyWith<$Res>(_self.sessionProvenance!, (value) {
    return _then(_self.copyWith(sessionProvenance: value));
  });
}
}


/// @nodoc
mixin _$HermesTextContentDto {

 String? get type; String? get text;
/// Create a copy of HermesTextContentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesTextContentDtoCopyWith<HermesTextContentDto> get copyWith => _$HermesTextContentDtoCopyWithImpl<HermesTextContentDto>(this as HermesTextContentDto, _$identity);

  /// Serializes this HermesTextContentDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesTextContentDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesTextContentDto&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.text, _this.text) || other.text == _this.text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesTextContentDto;
  return Object.hash(runtimeType,_this.type,_this.text);
}

@override
String toString() {
  final _this = this as HermesTextContentDto;
  return 'HermesTextContentDto(type: ${_this.type}, text: ${_this.text})';
}


}

/// @nodoc
abstract mixin class $HermesTextContentDtoCopyWith<$Res>  {
  factory $HermesTextContentDtoCopyWith(HermesTextContentDto value, $Res Function(HermesTextContentDto) _then) = _$HermesTextContentDtoCopyWithImpl;
@useResult
$Res call({
 String? type, String? text
});




}
/// @nodoc
class _$HermesTextContentDtoCopyWithImpl<$Res>
    implements $HermesTextContentDtoCopyWith<$Res> {
  _$HermesTextContentDtoCopyWithImpl(this._self, this._then);

  final HermesTextContentDto _self;
  final $Res Function(HermesTextContentDto) _then;

/// Create a copy of HermesTextContentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = freezed,Object? text = freezed,}) {
  return _then(HermesTextContentDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesTextContentDto implements HermesTextContentDto {
  const _HermesTextContentDto({required this.type, required this.text});
  factory _HermesTextContentDto.fromJson(Map<String, dynamic> json) => _$HermesTextContentDtoFromJson(json);

@override final  String? type;
@override final  String? text;

/// Create a copy of HermesTextContentDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesTextContentDtoCopyWith<_HermesTextContentDto> get copyWith => __$HermesTextContentDtoCopyWithImpl<_HermesTextContentDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesTextContentDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesTextContentDto&&(identical(other.type, type) || other.type == type)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,text);
}

@override
String toString() {
    return 'HermesTextContentDto(type: $type, text: $text)';
}


}

/// @nodoc
abstract mixin class _$HermesTextContentDtoCopyWith<$Res> implements $HermesTextContentDtoCopyWith<$Res> {
  factory _$HermesTextContentDtoCopyWith(_HermesTextContentDto value, $Res Function(_HermesTextContentDto) _then) = __$HermesTextContentDtoCopyWithImpl;
@override @useResult
$Res call({
 String? type, String? text
});




}
/// @nodoc
class __$HermesTextContentDtoCopyWithImpl<$Res>
    implements _$HermesTextContentDtoCopyWith<$Res> {
  __$HermesTextContentDtoCopyWithImpl(this._self, this._then);

  final _HermesTextContentDto _self;
  final $Res Function(_HermesTextContentDto) _then;

/// Create a copy of HermesTextContentDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = freezed,Object? text = freezed,}) {
  return _then(_HermesTextContentDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$HermesSessionProvenanceDto {

 String? get reason;
/// Create a copy of HermesSessionProvenanceDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesSessionProvenanceDtoCopyWith<HermesSessionProvenanceDto> get copyWith => _$HermesSessionProvenanceDtoCopyWithImpl<HermesSessionProvenanceDto>(this as HermesSessionProvenanceDto, _$identity);

  /// Serializes this HermesSessionProvenanceDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesSessionProvenanceDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesSessionProvenanceDto&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesSessionProvenanceDto;
  return Object.hash(runtimeType,_this.reason);
}

@override
String toString() {
  final _this = this as HermesSessionProvenanceDto;
  return 'HermesSessionProvenanceDto(reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $HermesSessionProvenanceDtoCopyWith<$Res>  {
  factory $HermesSessionProvenanceDtoCopyWith(HermesSessionProvenanceDto value, $Res Function(HermesSessionProvenanceDto) _then) = _$HermesSessionProvenanceDtoCopyWithImpl;
@useResult
$Res call({
 String? reason
});




}
/// @nodoc
class _$HermesSessionProvenanceDtoCopyWithImpl<$Res>
    implements $HermesSessionProvenanceDtoCopyWith<$Res> {
  _$HermesSessionProvenanceDtoCopyWithImpl(this._self, this._then);

  final HermesSessionProvenanceDto _self;
  final $Res Function(HermesSessionProvenanceDto) _then;

/// Create a copy of HermesSessionProvenanceDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reason = freezed,}) {
  return _then(HermesSessionProvenanceDto(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesSessionProvenanceDto implements HermesSessionProvenanceDto {
  const _HermesSessionProvenanceDto({required this.reason});
  factory _HermesSessionProvenanceDto.fromJson(Map<String, dynamic> json) => _$HermesSessionProvenanceDtoFromJson(json);

@override final  String? reason;

/// Create a copy of HermesSessionProvenanceDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesSessionProvenanceDtoCopyWith<_HermesSessionProvenanceDto> get copyWith => __$HermesSessionProvenanceDtoCopyWithImpl<_HermesSessionProvenanceDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesSessionProvenanceDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesSessionProvenanceDto&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'HermesSessionProvenanceDto(reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$HermesSessionProvenanceDtoCopyWith<$Res> implements $HermesSessionProvenanceDtoCopyWith<$Res> {
  factory _$HermesSessionProvenanceDtoCopyWith(_HermesSessionProvenanceDto value, $Res Function(_HermesSessionProvenanceDto) _then) = __$HermesSessionProvenanceDtoCopyWithImpl;
@override @useResult
$Res call({
 String? reason
});




}
/// @nodoc
class __$HermesSessionProvenanceDtoCopyWithImpl<$Res>
    implements _$HermesSessionProvenanceDtoCopyWith<$Res> {
  __$HermesSessionProvenanceDtoCopyWithImpl(this._self, this._then);

  final _HermesSessionProvenanceDto _self;
  final $Res Function(_HermesSessionProvenanceDto) _then;

/// Create a copy of HermesSessionProvenanceDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = freezed,}) {
  return _then(_HermesSessionProvenanceDto(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$HermesToolUpdateDto {

 String? get title; Map<String, dynamic>? get rawInput;
/// Create a copy of HermesToolUpdateDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesToolUpdateDtoCopyWith<HermesToolUpdateDto> get copyWith => _$HermesToolUpdateDtoCopyWithImpl<HermesToolUpdateDto>(this as HermesToolUpdateDto, _$identity);

  /// Serializes this HermesToolUpdateDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesToolUpdateDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesToolUpdateDto&&(identical(other.title, _this.title) || other.title == _this.title)&&const DeepCollectionEquality().equals(other.rawInput, _this.rawInput));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesToolUpdateDto;
  return Object.hash(runtimeType,_this.title,const DeepCollectionEquality().hash(_this.rawInput));
}

@override
String toString() {
  final _this = this as HermesToolUpdateDto;
  return 'HermesToolUpdateDto(title: ${_this.title}, rawInput: ${_this.rawInput})';
}


}

/// @nodoc
abstract mixin class $HermesToolUpdateDtoCopyWith<$Res>  {
  factory $HermesToolUpdateDtoCopyWith(HermesToolUpdateDto value, $Res Function(HermesToolUpdateDto) _then) = _$HermesToolUpdateDtoCopyWithImpl;
@useResult
$Res call({
 String? title, Map<String, dynamic>? rawInput
});




}
/// @nodoc
class _$HermesToolUpdateDtoCopyWithImpl<$Res>
    implements $HermesToolUpdateDtoCopyWith<$Res> {
  _$HermesToolUpdateDtoCopyWithImpl(this._self, this._then);

  final HermesToolUpdateDto _self;
  final $Res Function(HermesToolUpdateDto) _then;

/// Create a copy of HermesToolUpdateDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = freezed,Object? rawInput = freezed,}) {
  return _then(HermesToolUpdateDto(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,rawInput: freezed == rawInput ? _self.rawInput : rawInput // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesToolUpdateDto implements HermesToolUpdateDto {
  const _HermesToolUpdateDto({required this.title, required  Map<String, dynamic>? rawInput}): _rawInput = rawInput;
  factory _HermesToolUpdateDto.fromJson(Map<String, dynamic> json) => _$HermesToolUpdateDtoFromJson(json);

@override final  String? title;
 final  Map<String, dynamic>? _rawInput;
@override Map<String, dynamic>? get rawInput {
  final value = _rawInput;
  if (value == null) return null;
  if (_rawInput is EqualUnmodifiableMapView) return _rawInput;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of HermesToolUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesToolUpdateDtoCopyWith<_HermesToolUpdateDto> get copyWith => __$HermesToolUpdateDtoCopyWithImpl<_HermesToolUpdateDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesToolUpdateDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesToolUpdateDto&&(identical(other.title, title) || other.title == title)&&const DeepCollectionEquality().equals(other.rawInput, _rawInput));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,title,const DeepCollectionEquality().hash(_rawInput));
}

@override
String toString() {
    return 'HermesToolUpdateDto(title: $title, rawInput: $rawInput)';
}


}

/// @nodoc
abstract mixin class _$HermesToolUpdateDtoCopyWith<$Res> implements $HermesToolUpdateDtoCopyWith<$Res> {
  factory _$HermesToolUpdateDtoCopyWith(_HermesToolUpdateDto value, $Res Function(_HermesToolUpdateDto) _then) = __$HermesToolUpdateDtoCopyWithImpl;
@override @useResult
$Res call({
 String? title, Map<String, dynamic>? rawInput
});




}
/// @nodoc
class __$HermesToolUpdateDtoCopyWithImpl<$Res>
    implements _$HermesToolUpdateDtoCopyWith<$Res> {
  __$HermesToolUpdateDtoCopyWithImpl(this._self, this._then);

  final _HermesToolUpdateDto _self;
  final $Res Function(_HermesToolUpdateDto) _then;

/// Create a copy of HermesToolUpdateDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = freezed,Object? rawInput = freezed,}) {
  return _then(_HermesToolUpdateDto(
title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,rawInput: freezed == rawInput ? _self._rawInput : rawInput // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}


}


/// @nodoc
mixin _$HermesToolCallInputDto {

 String? get name; Object? get arguments;@JsonKey(fromJson: _callsFromJson) List<HermesToolCallEntryDto>? get calls;
/// Create a copy of HermesToolCallInputDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesToolCallInputDtoCopyWith<HermesToolCallInputDto> get copyWith => _$HermesToolCallInputDtoCopyWithImpl<HermesToolCallInputDto>(this as HermesToolCallInputDto, _$identity);

  /// Serializes this HermesToolCallInputDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesToolCallInputDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesToolCallInputDto&&(identical(other.name, _this.name) || other.name == _this.name)&&const DeepCollectionEquality().equals(other.arguments, _this.arguments)&&const DeepCollectionEquality().equals(other.calls, _this.calls));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesToolCallInputDto;
  return Object.hash(runtimeType,_this.name,const DeepCollectionEquality().hash(_this.arguments),const DeepCollectionEquality().hash(_this.calls));
}

@override
String toString() {
  final _this = this as HermesToolCallInputDto;
  return 'HermesToolCallInputDto(name: ${_this.name}, arguments: ${_this.arguments}, calls: ${_this.calls})';
}


}

/// @nodoc
abstract mixin class $HermesToolCallInputDtoCopyWith<$Res>  {
  factory $HermesToolCallInputDtoCopyWith(HermesToolCallInputDto value, $Res Function(HermesToolCallInputDto) _then) = _$HermesToolCallInputDtoCopyWithImpl;
@useResult
$Res call({
 String? name, Object? arguments,@JsonKey(fromJson: _callsFromJson) List<HermesToolCallEntryDto>? calls
});




}
/// @nodoc
class _$HermesToolCallInputDtoCopyWithImpl<$Res>
    implements $HermesToolCallInputDtoCopyWith<$Res> {
  _$HermesToolCallInputDtoCopyWithImpl(this._self, this._then);

  final HermesToolCallInputDto _self;
  final $Res Function(HermesToolCallInputDto) _then;

/// Create a copy of HermesToolCallInputDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? arguments = freezed,Object? calls = freezed,}) {
  return _then(HermesToolCallInputDto(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,arguments: freezed == arguments ? _self.arguments : arguments ,calls: freezed == calls ? _self.calls : calls // ignore: cast_nullable_to_non_nullable
as List<HermesToolCallEntryDto>?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesToolCallInputDto implements HermesToolCallInputDto {
  const _HermesToolCallInputDto({required this.name, required this.arguments, @JsonKey(fromJson: _callsFromJson) required  List<HermesToolCallEntryDto>? calls}): _calls = calls;
  factory _HermesToolCallInputDto.fromJson(Map<String, dynamic> json) => _$HermesToolCallInputDtoFromJson(json);

@override final  String? name;
@override final  Object? arguments;
 final  List<HermesToolCallEntryDto>? _calls;
@override@JsonKey(fromJson: _callsFromJson) List<HermesToolCallEntryDto>? get calls {
  final value = _calls;
  if (value == null) return null;
  if (_calls is EqualUnmodifiableListView) return _calls;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of HermesToolCallInputDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesToolCallInputDtoCopyWith<_HermesToolCallInputDto> get copyWith => __$HermesToolCallInputDtoCopyWithImpl<_HermesToolCallInputDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesToolCallInputDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesToolCallInputDto&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.arguments, arguments)&&const DeepCollectionEquality().equals(other.calls, _calls));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,const DeepCollectionEquality().hash(arguments),const DeepCollectionEquality().hash(_calls));
}

@override
String toString() {
    return 'HermesToolCallInputDto(name: $name, arguments: $arguments, calls: $calls)';
}


}

/// @nodoc
abstract mixin class _$HermesToolCallInputDtoCopyWith<$Res> implements $HermesToolCallInputDtoCopyWith<$Res> {
  factory _$HermesToolCallInputDtoCopyWith(_HermesToolCallInputDto value, $Res Function(_HermesToolCallInputDto) _then) = __$HermesToolCallInputDtoCopyWithImpl;
@override @useResult
$Res call({
 String? name, Object? arguments,@JsonKey(fromJson: _callsFromJson) List<HermesToolCallEntryDto>? calls
});




}
/// @nodoc
class __$HermesToolCallInputDtoCopyWithImpl<$Res>
    implements _$HermesToolCallInputDtoCopyWith<$Res> {
  __$HermesToolCallInputDtoCopyWithImpl(this._self, this._then);

  final _HermesToolCallInputDto _self;
  final $Res Function(_HermesToolCallInputDto) _then;

/// Create a copy of HermesToolCallInputDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = freezed,Object? arguments = freezed,Object? calls = freezed,}) {
  return _then(_HermesToolCallInputDto(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,arguments: freezed == arguments ? _self.arguments : arguments ,calls: freezed == calls ? _self._calls : calls // ignore: cast_nullable_to_non_nullable
as List<HermesToolCallEntryDto>?,
  ));
}


}


/// @nodoc
mixin _$HermesToolCallEntryDto {

 String? get name; Object? get arguments;
/// Create a copy of HermesToolCallEntryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesToolCallEntryDtoCopyWith<HermesToolCallEntryDto> get copyWith => _$HermesToolCallEntryDtoCopyWithImpl<HermesToolCallEntryDto>(this as HermesToolCallEntryDto, _$identity);

  /// Serializes this HermesToolCallEntryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HermesToolCallEntryDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesToolCallEntryDto&&(identical(other.name, _this.name) || other.name == _this.name)&&const DeepCollectionEquality().equals(other.arguments, _this.arguments));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HermesToolCallEntryDto;
  return Object.hash(runtimeType,_this.name,const DeepCollectionEquality().hash(_this.arguments));
}

@override
String toString() {
  final _this = this as HermesToolCallEntryDto;
  return 'HermesToolCallEntryDto(name: ${_this.name}, arguments: ${_this.arguments})';
}


}

/// @nodoc
abstract mixin class $HermesToolCallEntryDtoCopyWith<$Res>  {
  factory $HermesToolCallEntryDtoCopyWith(HermesToolCallEntryDto value, $Res Function(HermesToolCallEntryDto) _then) = _$HermesToolCallEntryDtoCopyWithImpl;
@useResult
$Res call({
 String? name, Object? arguments
});




}
/// @nodoc
class _$HermesToolCallEntryDtoCopyWithImpl<$Res>
    implements $HermesToolCallEntryDtoCopyWith<$Res> {
  _$HermesToolCallEntryDtoCopyWithImpl(this._self, this._then);

  final HermesToolCallEntryDto _self;
  final $Res Function(HermesToolCallEntryDto) _then;

/// Create a copy of HermesToolCallEntryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? arguments = freezed,}) {
  return _then(HermesToolCallEntryDto(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,arguments: freezed == arguments ? _self.arguments : arguments ,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HermesToolCallEntryDto implements HermesToolCallEntryDto {
  const _HermesToolCallEntryDto({required this.name, required this.arguments});
  factory _HermesToolCallEntryDto.fromJson(Map<String, dynamic> json) => _$HermesToolCallEntryDtoFromJson(json);

@override final  String? name;
@override final  Object? arguments;

/// Create a copy of HermesToolCallEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HermesToolCallEntryDtoCopyWith<_HermesToolCallEntryDto> get copyWith => __$HermesToolCallEntryDtoCopyWithImpl<_HermesToolCallEntryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HermesToolCallEntryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HermesToolCallEntryDto&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.arguments, arguments));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,const DeepCollectionEquality().hash(arguments));
}

@override
String toString() {
    return 'HermesToolCallEntryDto(name: $name, arguments: $arguments)';
}


}

/// @nodoc
abstract mixin class _$HermesToolCallEntryDtoCopyWith<$Res> implements $HermesToolCallEntryDtoCopyWith<$Res> {
  factory _$HermesToolCallEntryDtoCopyWith(_HermesToolCallEntryDto value, $Res Function(_HermesToolCallEntryDto) _then) = __$HermesToolCallEntryDtoCopyWithImpl;
@override @useResult
$Res call({
 String? name, Object? arguments
});




}
/// @nodoc
class __$HermesToolCallEntryDtoCopyWithImpl<$Res>
    implements _$HermesToolCallEntryDtoCopyWith<$Res> {
  __$HermesToolCallEntryDtoCopyWithImpl(this._self, this._then);

  final _HermesToolCallEntryDto _self;
  final $Res Function(_HermesToolCallEntryDto) _then;

/// Create a copy of HermesToolCallEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = freezed,Object? arguments = freezed,}) {
  return _then(_HermesToolCallEntryDto(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,arguments: freezed == arguments ? _self.arguments : arguments ,
  ));
}


}

// dart format on
