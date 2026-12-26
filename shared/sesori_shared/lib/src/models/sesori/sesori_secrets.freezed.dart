// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_secrets.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriSecretList {

 List<SesoriSecretSummary> get secrets;
/// Create a copy of SesoriSecretList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSecretListCopyWith<SesoriSecretList> get copyWith => _$SesoriSecretListCopyWithImpl<SesoriSecretList>(this as SesoriSecretList, _$identity);

  /// Serializes this SesoriSecretList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSecretList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretList&&const DeepCollectionEquality().equals(other.secrets, _this.secrets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSecretList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.secrets));
}

@override
String toString() {
  final _this = this as SesoriSecretList;
  return 'SesoriSecretList(secrets: ${_this.secrets})';
}


}

/// @nodoc
abstract mixin class $SesoriSecretListCopyWith<$Res>  {
  factory $SesoriSecretListCopyWith(SesoriSecretList value, $Res Function(SesoriSecretList) _then) = _$SesoriSecretListCopyWithImpl;
@useResult
$Res call({
 List<SesoriSecretSummary> secrets
});




}
/// @nodoc
class _$SesoriSecretListCopyWithImpl<$Res>
    implements $SesoriSecretListCopyWith<$Res> {
  _$SesoriSecretListCopyWithImpl(this._self, this._then);

  final SesoriSecretList _self;
  final $Res Function(SesoriSecretList) _then;

/// Create a copy of SesoriSecretList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? secrets = null,}) {
  return _then(SesoriSecretList(
secrets: null == secrets ? _self.secrets : secrets // ignore: cast_nullable_to_non_nullable
as List<SesoriSecretSummary>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSecretList implements SesoriSecretList {
  const _SesoriSecretList({required  List<SesoriSecretSummary> secrets}): _secrets = secrets;
  factory _SesoriSecretList.fromJson(Map<String, dynamic> json) => _$SesoriSecretListFromJson(json);

 final  List<SesoriSecretSummary> _secrets;
@override List<SesoriSecretSummary> get secrets {
  if (_secrets is EqualUnmodifiableListView) return _secrets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_secrets);
}


/// Create a copy of SesoriSecretList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSecretListCopyWith<_SesoriSecretList> get copyWith => __$SesoriSecretListCopyWithImpl<_SesoriSecretList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSecretList&&const DeepCollectionEquality().equals(other.secrets, _secrets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_secrets));
}

@override
String toString() {
    return 'SesoriSecretList(secrets: $secrets)';
}


}

/// @nodoc
abstract mixin class _$SesoriSecretListCopyWith<$Res> implements $SesoriSecretListCopyWith<$Res> {
  factory _$SesoriSecretListCopyWith(_SesoriSecretList value, $Res Function(_SesoriSecretList) _then) = __$SesoriSecretListCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriSecretSummary> secrets
});




}
/// @nodoc
class __$SesoriSecretListCopyWithImpl<$Res>
    implements _$SesoriSecretListCopyWith<$Res> {
  __$SesoriSecretListCopyWithImpl(this._self, this._then);

  final _SesoriSecretList _self;
  final $Res Function(_SesoriSecretList) _then;

/// Create a copy of SesoriSecretList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? secrets = null,}) {
  return _then(_SesoriSecretList(
secrets: null == secrets ? _self._secrets : secrets // ignore: cast_nullable_to_non_nullable
as List<SesoriSecretSummary>,
  ));
}


}


/// @nodoc
mixin _$SesoriSecretSummary {

 String get id;/// Its name, as the user sees it.
 String get title;/// What it is for; null when nobody wrote it.
 String? get note;@JsonKey(unknownEnumValue: PageSecretForm.unknown) PageSecretForm get form;@JsonKey(unknownEnumValue: PageSecretRetention.unknown) PageSecretRetention get retention;/// The name of the agent that asked for it; null when that agent is gone.
 String? get askedBy;/// UTC milliseconds.
 int get receivedAt;/// When the bridge deletes it, in UTC milliseconds; null for a secret kept
/// until the user removes it.
 int? get expiresAt;/// When a run with it last started, in UTC milliseconds; null before the
/// first.
 int? get lastUsedAt;/// Whether its runs go ahead without asking the user.
 bool get alwaysAllowed;
/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSecretSummaryCopyWith<SesoriSecretSummary> get copyWith => _$SesoriSecretSummaryCopyWithImpl<SesoriSecretSummary>(this as SesoriSecretSummary, _$identity);

  /// Serializes this SesoriSecretSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSecretSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.form, _this.form) || other.form == _this.form)&&(identical(other.retention, _this.retention) || other.retention == _this.retention)&&(identical(other.askedBy, _this.askedBy) || other.askedBy == _this.askedBy)&&(identical(other.receivedAt, _this.receivedAt) || other.receivedAt == _this.receivedAt)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.lastUsedAt, _this.lastUsedAt) || other.lastUsedAt == _this.lastUsedAt)&&(identical(other.alwaysAllowed, _this.alwaysAllowed) || other.alwaysAllowed == _this.alwaysAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSecretSummary;
  return Object.hash(runtimeType,_this.id,_this.title,_this.note,_this.form,_this.retention,_this.askedBy,_this.receivedAt,_this.expiresAt,_this.lastUsedAt,_this.alwaysAllowed);
}

@override
String toString() {
  final _this = this as SesoriSecretSummary;
  return 'SesoriSecretSummary(id: ${_this.id}, title: ${_this.title}, note: ${_this.note}, form: ${_this.form}, retention: ${_this.retention}, askedBy: ${_this.askedBy}, receivedAt: ${_this.receivedAt}, expiresAt: ${_this.expiresAt}, lastUsedAt: ${_this.lastUsedAt}, alwaysAllowed: ${_this.alwaysAllowed})';
}


}

/// @nodoc
abstract mixin class $SesoriSecretSummaryCopyWith<$Res>  {
  factory $SesoriSecretSummaryCopyWith(SesoriSecretSummary value, $Res Function(SesoriSecretSummary) _then) = _$SesoriSecretSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String title, String? note,@JsonKey(unknownEnumValue: PageSecretForm.unknown) PageSecretForm form,@JsonKey(unknownEnumValue: PageSecretRetention.unknown) PageSecretRetention retention, String? askedBy, int receivedAt, int? expiresAt, int? lastUsedAt, bool alwaysAllowed
});




}
/// @nodoc
class _$SesoriSecretSummaryCopyWithImpl<$Res>
    implements $SesoriSecretSummaryCopyWith<$Res> {
  _$SesoriSecretSummaryCopyWithImpl(this._self, this._then);

  final SesoriSecretSummary _self;
  final $Res Function(SesoriSecretSummary) _then;

/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? note = freezed,Object? form = null,Object? retention = null,Object? askedBy = freezed,Object? receivedAt = null,Object? expiresAt = freezed,Object? lastUsedAt = freezed,Object? alwaysAllowed = null,}) {
  return _then(SesoriSecretSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,form: null == form ? _self.form : form // ignore: cast_nullable_to_non_nullable
as PageSecretForm,retention: null == retention ? _self.retention : retention // ignore: cast_nullable_to_non_nullable
as PageSecretRetention,askedBy: freezed == askedBy ? _self.askedBy : askedBy // ignore: cast_nullable_to_non_nullable
as String?,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int?,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as int?,alwaysAllowed: null == alwaysAllowed ? _self.alwaysAllowed : alwaysAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSecretSummary implements SesoriSecretSummary {
  const _SesoriSecretSummary({required this.id, required this.title, required this.note, @JsonKey(unknownEnumValue: PageSecretForm.unknown) required this.form, @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required this.retention, required this.askedBy, required this.receivedAt, required this.expiresAt, required this.lastUsedAt, required this.alwaysAllowed});
  factory _SesoriSecretSummary.fromJson(Map<String, dynamic> json) => _$SesoriSecretSummaryFromJson(json);

@override final  String id;
/// Its name, as the user sees it.
@override final  String title;
/// What it is for; null when nobody wrote it.
@override final  String? note;
@override@JsonKey(unknownEnumValue: PageSecretForm.unknown) final  PageSecretForm form;
@override@JsonKey(unknownEnumValue: PageSecretRetention.unknown) final  PageSecretRetention retention;
/// The name of the agent that asked for it; null when that agent is gone.
@override final  String? askedBy;
/// UTC milliseconds.
@override final  int receivedAt;
/// When the bridge deletes it, in UTC milliseconds; null for a secret kept
/// until the user removes it.
@override final  int? expiresAt;
/// When a run with it last started, in UTC milliseconds; null before the
/// first.
@override final  int? lastUsedAt;
/// Whether its runs go ahead without asking the user.
@override final  bool alwaysAllowed;

/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSecretSummaryCopyWith<_SesoriSecretSummary> get copyWith => __$SesoriSecretSummaryCopyWithImpl<_SesoriSecretSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSecretSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.note, note) || other.note == note)&&(identical(other.form, form) || other.form == form)&&(identical(other.retention, retention) || other.retention == retention)&&(identical(other.askedBy, askedBy) || other.askedBy == askedBy)&&(identical(other.receivedAt, receivedAt) || other.receivedAt == receivedAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.lastUsedAt, lastUsedAt) || other.lastUsedAt == lastUsedAt)&&(identical(other.alwaysAllowed, alwaysAllowed) || other.alwaysAllowed == alwaysAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,note,form,retention,askedBy,receivedAt,expiresAt,lastUsedAt,alwaysAllowed);
}

@override
String toString() {
    return 'SesoriSecretSummary(id: $id, title: $title, note: $note, form: $form, retention: $retention, askedBy: $askedBy, receivedAt: $receivedAt, expiresAt: $expiresAt, lastUsedAt: $lastUsedAt, alwaysAllowed: $alwaysAllowed)';
}


}

/// @nodoc
abstract mixin class _$SesoriSecretSummaryCopyWith<$Res> implements $SesoriSecretSummaryCopyWith<$Res> {
  factory _$SesoriSecretSummaryCopyWith(_SesoriSecretSummary value, $Res Function(_SesoriSecretSummary) _then) = __$SesoriSecretSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String? note,@JsonKey(unknownEnumValue: PageSecretForm.unknown) PageSecretForm form,@JsonKey(unknownEnumValue: PageSecretRetention.unknown) PageSecretRetention retention, String? askedBy, int receivedAt, int? expiresAt, int? lastUsedAt, bool alwaysAllowed
});




}
/// @nodoc
class __$SesoriSecretSummaryCopyWithImpl<$Res>
    implements _$SesoriSecretSummaryCopyWith<$Res> {
  __$SesoriSecretSummaryCopyWithImpl(this._self, this._then);

  final _SesoriSecretSummary _self;
  final $Res Function(_SesoriSecretSummary) _then;

/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? note = freezed,Object? form = null,Object? retention = null,Object? askedBy = freezed,Object? receivedAt = null,Object? expiresAt = freezed,Object? lastUsedAt = freezed,Object? alwaysAllowed = null,}) {
  return _then(_SesoriSecretSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,form: null == form ? _self.form : form // ignore: cast_nullable_to_non_nullable
as PageSecretForm,retention: null == retention ? _self.retention : retention // ignore: cast_nullable_to_non_nullable
as PageSecretRetention,askedBy: freezed == askedBy ? _self.askedBy : askedBy // ignore: cast_nullable_to_non_nullable
as String?,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int?,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as int?,alwaysAllowed: null == alwaysAllowed ? _self.alwaysAllowed : alwaysAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$RemoveSecretRequest {

 String get secretId;
/// Create a copy of RemoveSecretRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RemoveSecretRequestCopyWith<RemoveSecretRequest> get copyWith => _$RemoveSecretRequestCopyWithImpl<RemoveSecretRequest>(this as RemoveSecretRequest, _$identity);

  /// Serializes this RemoveSecretRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RemoveSecretRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RemoveSecretRequest&&(identical(other.secretId, _this.secretId) || other.secretId == _this.secretId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RemoveSecretRequest;
  return Object.hash(runtimeType,_this.secretId);
}

@override
String toString() {
  final _this = this as RemoveSecretRequest;
  return 'RemoveSecretRequest(secretId: ${_this.secretId})';
}


}

/// @nodoc
abstract mixin class $RemoveSecretRequestCopyWith<$Res>  {
  factory $RemoveSecretRequestCopyWith(RemoveSecretRequest value, $Res Function(RemoveSecretRequest) _then) = _$RemoveSecretRequestCopyWithImpl;
@useResult
$Res call({
 String secretId
});




}
/// @nodoc
class _$RemoveSecretRequestCopyWithImpl<$Res>
    implements $RemoveSecretRequestCopyWith<$Res> {
  _$RemoveSecretRequestCopyWithImpl(this._self, this._then);

  final RemoveSecretRequest _self;
  final $Res Function(RemoveSecretRequest) _then;

/// Create a copy of RemoveSecretRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? secretId = null,}) {
  return _then(RemoveSecretRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RemoveSecretRequest implements RemoveSecretRequest {
  const _RemoveSecretRequest({required this.secretId});
  factory _RemoveSecretRequest.fromJson(Map<String, dynamic> json) => _$RemoveSecretRequestFromJson(json);

@override final  String secretId;

/// Create a copy of RemoveSecretRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RemoveSecretRequestCopyWith<_RemoveSecretRequest> get copyWith => __$RemoveSecretRequestCopyWithImpl<_RemoveSecretRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RemoveSecretRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RemoveSecretRequest&&(identical(other.secretId, secretId) || other.secretId == secretId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,secretId);
}

@override
String toString() {
    return 'RemoveSecretRequest(secretId: $secretId)';
}


}

/// @nodoc
abstract mixin class _$RemoveSecretRequestCopyWith<$Res> implements $RemoveSecretRequestCopyWith<$Res> {
  factory _$RemoveSecretRequestCopyWith(_RemoveSecretRequest value, $Res Function(_RemoveSecretRequest) _then) = __$RemoveSecretRequestCopyWithImpl;
@override @useResult
$Res call({
 String secretId
});




}
/// @nodoc
class __$RemoveSecretRequestCopyWithImpl<$Res>
    implements _$RemoveSecretRequestCopyWith<$Res> {
  __$RemoveSecretRequestCopyWithImpl(this._self, this._then);

  final _RemoveSecretRequest _self;
  final $Res Function(_RemoveSecretRequest) _then;

/// Create a copy of RemoveSecretRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? secretId = null,}) {
  return _then(_RemoveSecretRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$UpdateSecretRequest {

 String get secretId; String? get title; String? get note;
/// Create a copy of UpdateSecretRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateSecretRequestCopyWith<UpdateSecretRequest> get copyWith => _$UpdateSecretRequestCopyWithImpl<UpdateSecretRequest>(this as UpdateSecretRequest, _$identity);

  /// Serializes this UpdateSecretRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UpdateSecretRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateSecretRequest&&(identical(other.secretId, _this.secretId) || other.secretId == _this.secretId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UpdateSecretRequest;
  return Object.hash(runtimeType,_this.secretId,_this.title,_this.note);
}

@override
String toString() {
  final _this = this as UpdateSecretRequest;
  return 'UpdateSecretRequest(secretId: ${_this.secretId}, title: ${_this.title}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $UpdateSecretRequestCopyWith<$Res>  {
  factory $UpdateSecretRequestCopyWith(UpdateSecretRequest value, $Res Function(UpdateSecretRequest) _then) = _$UpdateSecretRequestCopyWithImpl;
@useResult
$Res call({
 String secretId, String? title, String? note
});




}
/// @nodoc
class _$UpdateSecretRequestCopyWithImpl<$Res>
    implements $UpdateSecretRequestCopyWith<$Res> {
  _$UpdateSecretRequestCopyWithImpl(this._self, this._then);

  final UpdateSecretRequest _self;
  final $Res Function(UpdateSecretRequest) _then;

/// Create a copy of UpdateSecretRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? secretId = null,Object? title = freezed,Object? note = freezed,}) {
  return _then(UpdateSecretRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _UpdateSecretRequest implements UpdateSecretRequest {
  const _UpdateSecretRequest({required this.secretId, required this.title, required this.note});
  factory _UpdateSecretRequest.fromJson(Map<String, dynamic> json) => _$UpdateSecretRequestFromJson(json);

@override final  String secretId;
@override final  String? title;
@override final  String? note;

/// Create a copy of UpdateSecretRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdateSecretRequestCopyWith<_UpdateSecretRequest> get copyWith => __$UpdateSecretRequestCopyWithImpl<_UpdateSecretRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UpdateSecretRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdateSecretRequest&&(identical(other.secretId, secretId) || other.secretId == secretId)&&(identical(other.title, title) || other.title == title)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,secretId,title,note);
}

@override
String toString() {
    return 'UpdateSecretRequest(secretId: $secretId, title: $title, note: $note)';
}


}

/// @nodoc
abstract mixin class _$UpdateSecretRequestCopyWith<$Res> implements $UpdateSecretRequestCopyWith<$Res> {
  factory _$UpdateSecretRequestCopyWith(_UpdateSecretRequest value, $Res Function(_UpdateSecretRequest) _then) = __$UpdateSecretRequestCopyWithImpl;
@override @useResult
$Res call({
 String secretId, String? title, String? note
});




}
/// @nodoc
class __$UpdateSecretRequestCopyWithImpl<$Res>
    implements _$UpdateSecretRequestCopyWith<$Res> {
  __$UpdateSecretRequestCopyWithImpl(this._self, this._then);

  final _UpdateSecretRequest _self;
  final $Res Function(_UpdateSecretRequest) _then;

/// Create a copy of UpdateSecretRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? secretId = null,Object? title = freezed,Object? note = freezed,}) {
  return _then(_UpdateSecretRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SetSecretAlwaysAllowedRequest {

 String get secretId; bool get alwaysAllowed;
/// Create a copy of SetSecretAlwaysAllowedRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetSecretAlwaysAllowedRequestCopyWith<SetSecretAlwaysAllowedRequest> get copyWith => _$SetSecretAlwaysAllowedRequestCopyWithImpl<SetSecretAlwaysAllowedRequest>(this as SetSecretAlwaysAllowedRequest, _$identity);

  /// Serializes this SetSecretAlwaysAllowedRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SetSecretAlwaysAllowedRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetSecretAlwaysAllowedRequest&&(identical(other.secretId, _this.secretId) || other.secretId == _this.secretId)&&(identical(other.alwaysAllowed, _this.alwaysAllowed) || other.alwaysAllowed == _this.alwaysAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SetSecretAlwaysAllowedRequest;
  return Object.hash(runtimeType,_this.secretId,_this.alwaysAllowed);
}

@override
String toString() {
  final _this = this as SetSecretAlwaysAllowedRequest;
  return 'SetSecretAlwaysAllowedRequest(secretId: ${_this.secretId}, alwaysAllowed: ${_this.alwaysAllowed})';
}


}

/// @nodoc
abstract mixin class $SetSecretAlwaysAllowedRequestCopyWith<$Res>  {
  factory $SetSecretAlwaysAllowedRequestCopyWith(SetSecretAlwaysAllowedRequest value, $Res Function(SetSecretAlwaysAllowedRequest) _then) = _$SetSecretAlwaysAllowedRequestCopyWithImpl;
@useResult
$Res call({
 String secretId, bool alwaysAllowed
});




}
/// @nodoc
class _$SetSecretAlwaysAllowedRequestCopyWithImpl<$Res>
    implements $SetSecretAlwaysAllowedRequestCopyWith<$Res> {
  _$SetSecretAlwaysAllowedRequestCopyWithImpl(this._self, this._then);

  final SetSecretAlwaysAllowedRequest _self;
  final $Res Function(SetSecretAlwaysAllowedRequest) _then;

/// Create a copy of SetSecretAlwaysAllowedRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? secretId = null,Object? alwaysAllowed = null,}) {
  return _then(SetSecretAlwaysAllowedRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,alwaysAllowed: null == alwaysAllowed ? _self.alwaysAllowed : alwaysAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SetSecretAlwaysAllowedRequest implements SetSecretAlwaysAllowedRequest {
  const _SetSecretAlwaysAllowedRequest({required this.secretId, required this.alwaysAllowed});
  factory _SetSecretAlwaysAllowedRequest.fromJson(Map<String, dynamic> json) => _$SetSecretAlwaysAllowedRequestFromJson(json);

@override final  String secretId;
@override final  bool alwaysAllowed;

/// Create a copy of SetSecretAlwaysAllowedRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetSecretAlwaysAllowedRequestCopyWith<_SetSecretAlwaysAllowedRequest> get copyWith => __$SetSecretAlwaysAllowedRequestCopyWithImpl<_SetSecretAlwaysAllowedRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SetSecretAlwaysAllowedRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetSecretAlwaysAllowedRequest&&(identical(other.secretId, secretId) || other.secretId == secretId)&&(identical(other.alwaysAllowed, alwaysAllowed) || other.alwaysAllowed == alwaysAllowed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,secretId,alwaysAllowed);
}

@override
String toString() {
    return 'SetSecretAlwaysAllowedRequest(secretId: $secretId, alwaysAllowed: $alwaysAllowed)';
}


}

/// @nodoc
abstract mixin class _$SetSecretAlwaysAllowedRequestCopyWith<$Res> implements $SetSecretAlwaysAllowedRequestCopyWith<$Res> {
  factory _$SetSecretAlwaysAllowedRequestCopyWith(_SetSecretAlwaysAllowedRequest value, $Res Function(_SetSecretAlwaysAllowedRequest) _then) = __$SetSecretAlwaysAllowedRequestCopyWithImpl;
@override @useResult
$Res call({
 String secretId, bool alwaysAllowed
});




}
/// @nodoc
class __$SetSecretAlwaysAllowedRequestCopyWithImpl<$Res>
    implements _$SetSecretAlwaysAllowedRequestCopyWith<$Res> {
  __$SetSecretAlwaysAllowedRequestCopyWithImpl(this._self, this._then);

  final _SetSecretAlwaysAllowedRequest _self;
  final $Res Function(_SetSecretAlwaysAllowedRequest) _then;

/// Create a copy of SetSecretAlwaysAllowedRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? secretId = null,Object? alwaysAllowed = null,}) {
  return _then(_SetSecretAlwaysAllowedRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,alwaysAllowed: null == alwaysAllowed ? _self.alwaysAllowed : alwaysAllowed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
