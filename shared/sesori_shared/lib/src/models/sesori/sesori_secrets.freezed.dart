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
 String? get askedBy;/// The names of the agents that may use it, the one that asked first.
 List<String>? get usableBy;/// UTC milliseconds.
 int get receivedAt;/// When the bridge deletes it, in UTC milliseconds; null for a secret kept
/// until the user removes it.
 int? get expiresAt;/// When a run with it last started, in UTC milliseconds; null before the
/// first.
 int? get lastUsedAt;/// Whether its runs always go ahead without asking the user; false while
/// they do so only for a time.
 bool get alwaysAllowed;/// Which of its runs go ahead without asking.
 SesoriSecretPermission? get permission;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.form, _this.form) || other.form == _this.form)&&(identical(other.retention, _this.retention) || other.retention == _this.retention)&&(identical(other.askedBy, _this.askedBy) || other.askedBy == _this.askedBy)&&const DeepCollectionEquality().equals(other.usableBy, _this.usableBy)&&(identical(other.receivedAt, _this.receivedAt) || other.receivedAt == _this.receivedAt)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.lastUsedAt, _this.lastUsedAt) || other.lastUsedAt == _this.lastUsedAt)&&(identical(other.alwaysAllowed, _this.alwaysAllowed) || other.alwaysAllowed == _this.alwaysAllowed)&&(identical(other.permission, _this.permission) || other.permission == _this.permission));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSecretSummary;
  return Object.hash(runtimeType,_this.id,_this.title,_this.note,_this.form,_this.retention,_this.askedBy,const DeepCollectionEquality().hash(_this.usableBy),_this.receivedAt,_this.expiresAt,_this.lastUsedAt,_this.alwaysAllowed,_this.permission);
}

@override
String toString() {
  final _this = this as SesoriSecretSummary;
  return 'SesoriSecretSummary(id: ${_this.id}, title: ${_this.title}, note: ${_this.note}, form: ${_this.form}, retention: ${_this.retention}, askedBy: ${_this.askedBy}, usableBy: ${_this.usableBy}, receivedAt: ${_this.receivedAt}, expiresAt: ${_this.expiresAt}, lastUsedAt: ${_this.lastUsedAt}, alwaysAllowed: ${_this.alwaysAllowed}, permission: ${_this.permission})';
}


}

/// @nodoc
abstract mixin class $SesoriSecretSummaryCopyWith<$Res>  {
  factory $SesoriSecretSummaryCopyWith(SesoriSecretSummary value, $Res Function(SesoriSecretSummary) _then) = _$SesoriSecretSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String title, String? note,@JsonKey(unknownEnumValue: PageSecretForm.unknown) PageSecretForm form,@JsonKey(unknownEnumValue: PageSecretRetention.unknown) PageSecretRetention retention, String? askedBy, List<String>? usableBy, int receivedAt, int? expiresAt, int? lastUsedAt, bool alwaysAllowed, SesoriSecretPermission? permission
});


$SesoriSecretPermissionCopyWith<$Res>? get permission;

}
/// @nodoc
class _$SesoriSecretSummaryCopyWithImpl<$Res>
    implements $SesoriSecretSummaryCopyWith<$Res> {
  _$SesoriSecretSummaryCopyWithImpl(this._self, this._then);

  final SesoriSecretSummary _self;
  final $Res Function(SesoriSecretSummary) _then;

/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? note = freezed,Object? form = null,Object? retention = null,Object? askedBy = freezed,Object? usableBy = freezed,Object? receivedAt = null,Object? expiresAt = freezed,Object? lastUsedAt = freezed,Object? alwaysAllowed = null,Object? permission = freezed,}) {
  return _then(SesoriSecretSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,form: null == form ? _self.form : form // ignore: cast_nullable_to_non_nullable
as PageSecretForm,retention: null == retention ? _self.retention : retention // ignore: cast_nullable_to_non_nullable
as PageSecretRetention,askedBy: freezed == askedBy ? _self.askedBy : askedBy // ignore: cast_nullable_to_non_nullable
as String?,usableBy: freezed == usableBy ? _self.usableBy : usableBy // ignore: cast_nullable_to_non_nullable
as List<String>?,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int?,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as int?,alwaysAllowed: null == alwaysAllowed ? _self.alwaysAllowed : alwaysAllowed // ignore: cast_nullable_to_non_nullable
as bool,permission: freezed == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as SesoriSecretPermission?,
  ));
}
/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriSecretPermissionCopyWith<$Res>? get permission {
    if (_self.permission == null) {
    return null;
  }

  return $SesoriSecretPermissionCopyWith<$Res>(_self.permission!, (value) {
    return _then(_self.copyWith(permission: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SesoriSecretSummary implements SesoriSecretSummary {
  const _SesoriSecretSummary({required this.id, required this.title, required this.note, @JsonKey(unknownEnumValue: PageSecretForm.unknown) required this.form, @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required this.retention, required this.askedBy, required  List<String>? usableBy, required this.receivedAt, required this.expiresAt, required this.lastUsedAt, required this.alwaysAllowed, required this.permission}): _usableBy = usableBy;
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
/// The names of the agents that may use it, the one that asked first.
 final  List<String>? _usableBy;
/// The names of the agents that may use it, the one that asked first.
@override List<String>? get usableBy {
  final value = _usableBy;
  if (value == null) return null;
  if (_usableBy is EqualUnmodifiableListView) return _usableBy;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// UTC milliseconds.
@override final  int receivedAt;
/// When the bridge deletes it, in UTC milliseconds; null for a secret kept
/// until the user removes it.
@override final  int? expiresAt;
/// When a run with it last started, in UTC milliseconds; null before the
/// first.
@override final  int? lastUsedAt;
/// Whether its runs always go ahead without asking the user; false while
/// they do so only for a time.
@override final  bool alwaysAllowed;
/// Which of its runs go ahead without asking.
@override final  SesoriSecretPermission? permission;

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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSecretSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.note, note) || other.note == note)&&(identical(other.form, form) || other.form == form)&&(identical(other.retention, retention) || other.retention == retention)&&(identical(other.askedBy, askedBy) || other.askedBy == askedBy)&&const DeepCollectionEquality().equals(other.usableBy, _usableBy)&&(identical(other.receivedAt, receivedAt) || other.receivedAt == receivedAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.lastUsedAt, lastUsedAt) || other.lastUsedAt == lastUsedAt)&&(identical(other.alwaysAllowed, alwaysAllowed) || other.alwaysAllowed == alwaysAllowed)&&(identical(other.permission, permission) || other.permission == permission));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,note,form,retention,askedBy,const DeepCollectionEquality().hash(_usableBy),receivedAt,expiresAt,lastUsedAt,alwaysAllowed,permission);
}

@override
String toString() {
    return 'SesoriSecretSummary(id: $id, title: $title, note: $note, form: $form, retention: $retention, askedBy: $askedBy, usableBy: $usableBy, receivedAt: $receivedAt, expiresAt: $expiresAt, lastUsedAt: $lastUsedAt, alwaysAllowed: $alwaysAllowed, permission: $permission)';
}


}

/// @nodoc
abstract mixin class _$SesoriSecretSummaryCopyWith<$Res> implements $SesoriSecretSummaryCopyWith<$Res> {
  factory _$SesoriSecretSummaryCopyWith(_SesoriSecretSummary value, $Res Function(_SesoriSecretSummary) _then) = __$SesoriSecretSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String? note,@JsonKey(unknownEnumValue: PageSecretForm.unknown) PageSecretForm form,@JsonKey(unknownEnumValue: PageSecretRetention.unknown) PageSecretRetention retention, String? askedBy, List<String>? usableBy, int receivedAt, int? expiresAt, int? lastUsedAt, bool alwaysAllowed, SesoriSecretPermission? permission
});


@override $SesoriSecretPermissionCopyWith<$Res>? get permission;

}
/// @nodoc
class __$SesoriSecretSummaryCopyWithImpl<$Res>
    implements _$SesoriSecretSummaryCopyWith<$Res> {
  __$SesoriSecretSummaryCopyWithImpl(this._self, this._then);

  final _SesoriSecretSummary _self;
  final $Res Function(_SesoriSecretSummary) _then;

/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? note = freezed,Object? form = null,Object? retention = null,Object? askedBy = freezed,Object? usableBy = freezed,Object? receivedAt = null,Object? expiresAt = freezed,Object? lastUsedAt = freezed,Object? alwaysAllowed = null,Object? permission = freezed,}) {
  return _then(_SesoriSecretSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,form: null == form ? _self.form : form // ignore: cast_nullable_to_non_nullable
as PageSecretForm,retention: null == retention ? _self.retention : retention // ignore: cast_nullable_to_non_nullable
as PageSecretRetention,askedBy: freezed == askedBy ? _self.askedBy : askedBy // ignore: cast_nullable_to_non_nullable
as String?,usableBy: freezed == usableBy ? _self._usableBy : usableBy // ignore: cast_nullable_to_non_nullable
as List<String>?,receivedAt: null == receivedAt ? _self.receivedAt : receivedAt // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int?,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as int?,alwaysAllowed: null == alwaysAllowed ? _self.alwaysAllowed : alwaysAllowed // ignore: cast_nullable_to_non_nullable
as bool,permission: freezed == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as SesoriSecretPermission?,
  ));
}

/// Create a copy of SesoriSecretSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriSecretPermissionCopyWith<$Res>? get permission {
    if (_self.permission == null) {
    return null;
  }

  return $SesoriSecretPermissionCopyWith<$Res>(_self.permission!, (value) {
    return _then(_self.copyWith(permission: value));
  });
}
}

SesoriSecretPermission _$SesoriSecretPermissionFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'ask':
          return SesoriSecretAsks.fromJson(
            json
          );
                case 'forTime':
          return SesoriSecretAllowedForTime.fromJson(
            json
          );
                case 'always':
          return SesoriSecretAlwaysAllowed.fromJson(
            json
          );
        
          default:
            return SesoriSecretPermissionUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriSecretPermission {



  /// Serializes this SesoriSecretPermission to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretPermission);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSecretPermission()';
}


}

/// @nodoc
class $SesoriSecretPermissionCopyWith<$Res>  {
$SesoriSecretPermissionCopyWith(SesoriSecretPermission _, $Res Function(SesoriSecretPermission) __);
}



/// @nodoc
@JsonSerializable()

class SesoriSecretPermissionUnknown implements SesoriSecretPermission {
  const SesoriSecretPermissionUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriSecretPermissionUnknown.fromJson(Map<String, dynamic> json) => _$SesoriSecretPermissionUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretPermissionUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretPermissionUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSecretPermission.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriSecretAsks implements SesoriSecretPermission {
  const SesoriSecretAsks({required this.endedAt,  String? $type}): $type = $type ?? 'ask';
  factory SesoriSecretAsks.fromJson(Map<String, dynamic> json) => _$SesoriSecretAsksFromJson(json);

 final  int? endedAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriSecretPermission
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSecretAsksCopyWith<SesoriSecretAsks> get copyWith => _$SesoriSecretAsksCopyWithImpl<SesoriSecretAsks>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretAsksToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretAsks&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,endedAt);
}

@override
String toString() {
    return 'SesoriSecretPermission.ask(endedAt: $endedAt)';
}


}

/// @nodoc
abstract mixin class $SesoriSecretAsksCopyWith<$Res> implements $SesoriSecretPermissionCopyWith<$Res> {
  factory $SesoriSecretAsksCopyWith(SesoriSecretAsks value, $Res Function(SesoriSecretAsks) _then) = _$SesoriSecretAsksCopyWithImpl;
@useResult
$Res call({
 int? endedAt
});




}
/// @nodoc
class _$SesoriSecretAsksCopyWithImpl<$Res>
    implements $SesoriSecretAsksCopyWith<$Res> {
  _$SesoriSecretAsksCopyWithImpl(this._self, this._then);

  final SesoriSecretAsks _self;
  final $Res Function(SesoriSecretAsks) _then;

/// Create a copy of SesoriSecretPermission
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? endedAt = freezed,}) {
  return _then(SesoriSecretAsks(
endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriSecretAllowedForTime implements SesoriSecretPermission {
  const SesoriSecretAllowedForTime({required  List<SesoriSecretTime> times,  String? $type}): _times = times,$type = $type ?? 'forTime';
  factory SesoriSecretAllowedForTime.fromJson(Map<String, dynamic> json) => _$SesoriSecretAllowedForTimeFromJson(json);

 final  List<SesoriSecretTime> _times;
 List<SesoriSecretTime> get times {
  if (_times is EqualUnmodifiableListView) return _times;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_times);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriSecretPermission
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSecretAllowedForTimeCopyWith<SesoriSecretAllowedForTime> get copyWith => _$SesoriSecretAllowedForTimeCopyWithImpl<SesoriSecretAllowedForTime>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretAllowedForTimeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretAllowedForTime&&const DeepCollectionEquality().equals(other.times, _times));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_times));
}

@override
String toString() {
    return 'SesoriSecretPermission.forTime(times: $times)';
}


}

/// @nodoc
abstract mixin class $SesoriSecretAllowedForTimeCopyWith<$Res> implements $SesoriSecretPermissionCopyWith<$Res> {
  factory $SesoriSecretAllowedForTimeCopyWith(SesoriSecretAllowedForTime value, $Res Function(SesoriSecretAllowedForTime) _then) = _$SesoriSecretAllowedForTimeCopyWithImpl;
@useResult
$Res call({
 List<SesoriSecretTime> times
});




}
/// @nodoc
class _$SesoriSecretAllowedForTimeCopyWithImpl<$Res>
    implements $SesoriSecretAllowedForTimeCopyWith<$Res> {
  _$SesoriSecretAllowedForTimeCopyWithImpl(this._self, this._then);

  final SesoriSecretAllowedForTime _self;
  final $Res Function(SesoriSecretAllowedForTime) _then;

/// Create a copy of SesoriSecretPermission
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? times = null,}) {
  return _then(SesoriSecretAllowedForTime(
times: null == times ? _self._times : times // ignore: cast_nullable_to_non_nullable
as List<SesoriSecretTime>,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriSecretAlwaysAllowed implements SesoriSecretPermission {
  const SesoriSecretAlwaysAllowed({ String? $type}): $type = $type ?? 'always';
  factory SesoriSecretAlwaysAllowed.fromJson(Map<String, dynamic> json) => _$SesoriSecretAlwaysAllowedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretAlwaysAllowedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretAlwaysAllowed);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSecretPermission.always()';
}


}





/// @nodoc
mixin _$SesoriSecretTime {

 String get agentName; int get until;
/// Create a copy of SesoriSecretTime
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSecretTimeCopyWith<SesoriSecretTime> get copyWith => _$SesoriSecretTimeCopyWithImpl<SesoriSecretTime>(this as SesoriSecretTime, _$identity);

  /// Serializes this SesoriSecretTime to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSecretTime;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretTime&&(identical(other.agentName, _this.agentName) || other.agentName == _this.agentName)&&(identical(other.until, _this.until) || other.until == _this.until));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSecretTime;
  return Object.hash(runtimeType,_this.agentName,_this.until);
}

@override
String toString() {
  final _this = this as SesoriSecretTime;
  return 'SesoriSecretTime(agentName: ${_this.agentName}, until: ${_this.until})';
}


}

/// @nodoc
abstract mixin class $SesoriSecretTimeCopyWith<$Res>  {
  factory $SesoriSecretTimeCopyWith(SesoriSecretTime value, $Res Function(SesoriSecretTime) _then) = _$SesoriSecretTimeCopyWithImpl;
@useResult
$Res call({
 String agentName, int until
});




}
/// @nodoc
class _$SesoriSecretTimeCopyWithImpl<$Res>
    implements $SesoriSecretTimeCopyWith<$Res> {
  _$SesoriSecretTimeCopyWithImpl(this._self, this._then);

  final SesoriSecretTime _self;
  final $Res Function(SesoriSecretTime) _then;

/// Create a copy of SesoriSecretTime
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agentName = null,Object? until = null,}) {
  return _then(SesoriSecretTime(
agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSecretTime implements SesoriSecretTime {
  const _SesoriSecretTime({required this.agentName, required this.until});
  factory _SesoriSecretTime.fromJson(Map<String, dynamic> json) => _$SesoriSecretTimeFromJson(json);

@override final  String agentName;
@override final  int until;

/// Create a copy of SesoriSecretTime
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSecretTimeCopyWith<_SesoriSecretTime> get copyWith => __$SesoriSecretTimeCopyWithImpl<_SesoriSecretTime>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretTimeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSecretTime&&(identical(other.agentName, agentName) || other.agentName == agentName)&&(identical(other.until, until) || other.until == until));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentName,until);
}

@override
String toString() {
    return 'SesoriSecretTime(agentName: $agentName, until: $until)';
}


}

/// @nodoc
abstract mixin class _$SesoriSecretTimeCopyWith<$Res> implements $SesoriSecretTimeCopyWith<$Res> {
  factory _$SesoriSecretTimeCopyWith(_SesoriSecretTime value, $Res Function(_SesoriSecretTime) _then) = __$SesoriSecretTimeCopyWithImpl;
@override @useResult
$Res call({
 String agentName, int until
});




}
/// @nodoc
class __$SesoriSecretTimeCopyWithImpl<$Res>
    implements _$SesoriSecretTimeCopyWith<$Res> {
  __$SesoriSecretTimeCopyWithImpl(this._self, this._then);

  final _SesoriSecretTime _self;
  final $Res Function(_SesoriSecretTime) _then;

/// Create a copy of SesoriSecretTime
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agentName = null,Object? until = null,}) {
  return _then(_SesoriSecretTime(
agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,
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


/// @nodoc
mixin _$AllowSecretForTimeRequest {

 String get secretId; int get seconds;
/// Create a copy of AllowSecretForTimeRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AllowSecretForTimeRequestCopyWith<AllowSecretForTimeRequest> get copyWith => _$AllowSecretForTimeRequestCopyWithImpl<AllowSecretForTimeRequest>(this as AllowSecretForTimeRequest, _$identity);

  /// Serializes this AllowSecretForTimeRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AllowSecretForTimeRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AllowSecretForTimeRequest&&(identical(other.secretId, _this.secretId) || other.secretId == _this.secretId)&&(identical(other.seconds, _this.seconds) || other.seconds == _this.seconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AllowSecretForTimeRequest;
  return Object.hash(runtimeType,_this.secretId,_this.seconds);
}

@override
String toString() {
  final _this = this as AllowSecretForTimeRequest;
  return 'AllowSecretForTimeRequest(secretId: ${_this.secretId}, seconds: ${_this.seconds})';
}


}

/// @nodoc
abstract mixin class $AllowSecretForTimeRequestCopyWith<$Res>  {
  factory $AllowSecretForTimeRequestCopyWith(AllowSecretForTimeRequest value, $Res Function(AllowSecretForTimeRequest) _then) = _$AllowSecretForTimeRequestCopyWithImpl;
@useResult
$Res call({
 String secretId, int seconds
});




}
/// @nodoc
class _$AllowSecretForTimeRequestCopyWithImpl<$Res>
    implements $AllowSecretForTimeRequestCopyWith<$Res> {
  _$AllowSecretForTimeRequestCopyWithImpl(this._self, this._then);

  final AllowSecretForTimeRequest _self;
  final $Res Function(AllowSecretForTimeRequest) _then;

/// Create a copy of AllowSecretForTimeRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? secretId = null,Object? seconds = null,}) {
  return _then(AllowSecretForTimeRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,seconds: null == seconds ? _self.seconds : seconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _AllowSecretForTimeRequest implements AllowSecretForTimeRequest {
  const _AllowSecretForTimeRequest({required this.secretId, required this.seconds});
  factory _AllowSecretForTimeRequest.fromJson(Map<String, dynamic> json) => _$AllowSecretForTimeRequestFromJson(json);

@override final  String secretId;
@override final  int seconds;

/// Create a copy of AllowSecretForTimeRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AllowSecretForTimeRequestCopyWith<_AllowSecretForTimeRequest> get copyWith => __$AllowSecretForTimeRequestCopyWithImpl<_AllowSecretForTimeRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AllowSecretForTimeRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AllowSecretForTimeRequest&&(identical(other.secretId, secretId) || other.secretId == secretId)&&(identical(other.seconds, seconds) || other.seconds == seconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,secretId,seconds);
}

@override
String toString() {
    return 'AllowSecretForTimeRequest(secretId: $secretId, seconds: $seconds)';
}


}

/// @nodoc
abstract mixin class _$AllowSecretForTimeRequestCopyWith<$Res> implements $AllowSecretForTimeRequestCopyWith<$Res> {
  factory _$AllowSecretForTimeRequestCopyWith(_AllowSecretForTimeRequest value, $Res Function(_AllowSecretForTimeRequest) _then) = __$AllowSecretForTimeRequestCopyWithImpl;
@override @useResult
$Res call({
 String secretId, int seconds
});




}
/// @nodoc
class __$AllowSecretForTimeRequestCopyWithImpl<$Res>
    implements _$AllowSecretForTimeRequestCopyWith<$Res> {
  __$AllowSecretForTimeRequestCopyWithImpl(this._self, this._then);

  final _AllowSecretForTimeRequest _self;
  final $Res Function(_AllowSecretForTimeRequest) _then;

/// Create a copy of AllowSecretForTimeRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? secretId = null,Object? seconds = null,}) {
  return _then(_AllowSecretForTimeRequest(
secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,seconds: null == seconds ? _self.seconds : seconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
