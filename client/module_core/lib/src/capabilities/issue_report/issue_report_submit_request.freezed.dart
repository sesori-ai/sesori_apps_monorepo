// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'issue_report_submit_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$IssueReportSubmitRequest {

/// Stable for one report across resends, so the server can deduplicate.
 String get submissionId; String get title; String get description; IssueReportSource get source; DevicePlatform get platform; bool get contactAllowed;/// What the user typed because their account has no address. It stays with
/// the report on the auth server, and out of its GitHub copy and all logs.
 String? get contactEmail; IssueReportVersionsAttachment? get versions; String? get excerpt;
/// Create a copy of IssueReportSubmitRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IssueReportSubmitRequestCopyWith<IssueReportSubmitRequest> get copyWith => _$IssueReportSubmitRequestCopyWithImpl<IssueReportSubmitRequest>(this as IssueReportSubmitRequest, _$identity);

  /// Serializes this IssueReportSubmitRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as IssueReportSubmitRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IssueReportSubmitRequest&&(identical(other.submissionId, _this.submissionId) || other.submissionId == _this.submissionId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.contactAllowed, _this.contactAllowed) || other.contactAllowed == _this.contactAllowed)&&(identical(other.contactEmail, _this.contactEmail) || other.contactEmail == _this.contactEmail)&&(identical(other.versions, _this.versions) || other.versions == _this.versions)&&(identical(other.excerpt, _this.excerpt) || other.excerpt == _this.excerpt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as IssueReportSubmitRequest;
  return Object.hash(runtimeType,_this.submissionId,_this.title,_this.description,_this.source,_this.platform,_this.contactAllowed,_this.contactEmail,_this.versions,_this.excerpt);
}

@override
String toString() {
  final _this = this as IssueReportSubmitRequest;
  return 'IssueReportSubmitRequest(submissionId: ${_this.submissionId}, title: ${_this.title}, description: ${_this.description}, source: ${_this.source}, platform: ${_this.platform}, contactAllowed: ${_this.contactAllowed}, contactEmail: ${_this.contactEmail}, versions: ${_this.versions}, excerpt: ${_this.excerpt})';
}


}

/// @nodoc
abstract mixin class $IssueReportSubmitRequestCopyWith<$Res>  {
  factory $IssueReportSubmitRequestCopyWith(IssueReportSubmitRequest value, $Res Function(IssueReportSubmitRequest) _then) = _$IssueReportSubmitRequestCopyWithImpl;
@useResult
$Res call({
 String submissionId, String title, String description, IssueReportSource source, DevicePlatform platform, bool contactAllowed, String? contactEmail, IssueReportVersionsAttachment? versions, String? excerpt
});


$IssueReportVersionsAttachmentCopyWith<$Res>? get versions;

}
/// @nodoc
class _$IssueReportSubmitRequestCopyWithImpl<$Res>
    implements $IssueReportSubmitRequestCopyWith<$Res> {
  _$IssueReportSubmitRequestCopyWithImpl(this._self, this._then);

  final IssueReportSubmitRequest _self;
  final $Res Function(IssueReportSubmitRequest) _then;

/// Create a copy of IssueReportSubmitRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? submissionId = null,Object? title = null,Object? description = null,Object? source = null,Object? platform = null,Object? contactAllowed = null,Object? contactEmail = freezed,Object? versions = freezed,Object? excerpt = freezed,}) {
  return _then(IssueReportSubmitRequest(
submissionId: null == submissionId ? _self.submissionId : submissionId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IssueReportSource,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as DevicePlatform,contactAllowed: null == contactAllowed ? _self.contactAllowed : contactAllowed // ignore: cast_nullable_to_non_nullable
as bool,contactEmail: freezed == contactEmail ? _self.contactEmail : contactEmail // ignore: cast_nullable_to_non_nullable
as String?,versions: freezed == versions ? _self.versions : versions // ignore: cast_nullable_to_non_nullable
as IssueReportVersionsAttachment?,excerpt: freezed == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of IssueReportSubmitRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IssueReportVersionsAttachmentCopyWith<$Res>? get versions {
    if (_self.versions == null) {
    return null;
  }

  return $IssueReportVersionsAttachmentCopyWith<$Res>(_self.versions!, (value) {
    return _then(_self.copyWith(versions: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _IssueReportSubmitRequest implements IssueReportSubmitRequest {
  const _IssueReportSubmitRequest({required this.submissionId, required this.title, required this.description, required this.source, required this.platform, required this.contactAllowed, required this.contactEmail, required this.versions, required this.excerpt});
  factory _IssueReportSubmitRequest.fromJson(Map<String, dynamic> json) => _$IssueReportSubmitRequestFromJson(json);

/// Stable for one report across resends, so the server can deduplicate.
@override final  String submissionId;
@override final  String title;
@override final  String description;
@override final  IssueReportSource source;
@override final  DevicePlatform platform;
@override final  bool contactAllowed;
/// What the user typed because their account has no address. It stays with
/// the report on the auth server, and out of its GitHub copy and all logs.
@override final  String? contactEmail;
@override final  IssueReportVersionsAttachment? versions;
@override final  String? excerpt;

/// Create a copy of IssueReportSubmitRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IssueReportSubmitRequestCopyWith<_IssueReportSubmitRequest> get copyWith => __$IssueReportSubmitRequestCopyWithImpl<_IssueReportSubmitRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IssueReportSubmitRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IssueReportSubmitRequest&&(identical(other.submissionId, submissionId) || other.submissionId == submissionId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.source, source) || other.source == source)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.contactAllowed, contactAllowed) || other.contactAllowed == contactAllowed)&&(identical(other.contactEmail, contactEmail) || other.contactEmail == contactEmail)&&(identical(other.versions, versions) || other.versions == versions)&&(identical(other.excerpt, excerpt) || other.excerpt == excerpt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,submissionId,title,description,source,platform,contactAllowed,contactEmail,versions,excerpt);
}

@override
String toString() {
    return 'IssueReportSubmitRequest(submissionId: $submissionId, title: $title, description: $description, source: $source, platform: $platform, contactAllowed: $contactAllowed, contactEmail: $contactEmail, versions: $versions, excerpt: $excerpt)';
}


}

/// @nodoc
abstract mixin class _$IssueReportSubmitRequestCopyWith<$Res> implements $IssueReportSubmitRequestCopyWith<$Res> {
  factory _$IssueReportSubmitRequestCopyWith(_IssueReportSubmitRequest value, $Res Function(_IssueReportSubmitRequest) _then) = __$IssueReportSubmitRequestCopyWithImpl;
@override @useResult
$Res call({
 String submissionId, String title, String description, IssueReportSource source, DevicePlatform platform, bool contactAllowed, String? contactEmail, IssueReportVersionsAttachment? versions, String? excerpt
});


@override $IssueReportVersionsAttachmentCopyWith<$Res>? get versions;

}
/// @nodoc
class __$IssueReportSubmitRequestCopyWithImpl<$Res>
    implements _$IssueReportSubmitRequestCopyWith<$Res> {
  __$IssueReportSubmitRequestCopyWithImpl(this._self, this._then);

  final _IssueReportSubmitRequest _self;
  final $Res Function(_IssueReportSubmitRequest) _then;

/// Create a copy of IssueReportSubmitRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? submissionId = null,Object? title = null,Object? description = null,Object? source = null,Object? platform = null,Object? contactAllowed = null,Object? contactEmail = freezed,Object? versions = freezed,Object? excerpt = freezed,}) {
  return _then(_IssueReportSubmitRequest(
submissionId: null == submissionId ? _self.submissionId : submissionId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as IssueReportSource,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as DevicePlatform,contactAllowed: null == contactAllowed ? _self.contactAllowed : contactAllowed // ignore: cast_nullable_to_non_nullable
as bool,contactEmail: freezed == contactEmail ? _self.contactEmail : contactEmail // ignore: cast_nullable_to_non_nullable
as String?,versions: freezed == versions ? _self.versions : versions // ignore: cast_nullable_to_non_nullable
as IssueReportVersionsAttachment?,excerpt: freezed == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of IssueReportSubmitRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IssueReportVersionsAttachmentCopyWith<$Res>? get versions {
    if (_self.versions == null) {
    return null;
  }

  return $IssueReportVersionsAttachmentCopyWith<$Res>(_self.versions!, (value) {
    return _then(_self.copyWith(versions: value));
  });
}
}


/// @nodoc
mixin _$IssueReportVersionsAttachment {

 String get appVersion; String get os; String? get bridgeVersion; String? get harness; String? get harnessVersion;
/// Create a copy of IssueReportVersionsAttachment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IssueReportVersionsAttachmentCopyWith<IssueReportVersionsAttachment> get copyWith => _$IssueReportVersionsAttachmentCopyWithImpl<IssueReportVersionsAttachment>(this as IssueReportVersionsAttachment, _$identity);

  /// Serializes this IssueReportVersionsAttachment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as IssueReportVersionsAttachment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IssueReportVersionsAttachment&&(identical(other.appVersion, _this.appVersion) || other.appVersion == _this.appVersion)&&(identical(other.os, _this.os) || other.os == _this.os)&&(identical(other.bridgeVersion, _this.bridgeVersion) || other.bridgeVersion == _this.bridgeVersion)&&(identical(other.harness, _this.harness) || other.harness == _this.harness)&&(identical(other.harnessVersion, _this.harnessVersion) || other.harnessVersion == _this.harnessVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as IssueReportVersionsAttachment;
  return Object.hash(runtimeType,_this.appVersion,_this.os,_this.bridgeVersion,_this.harness,_this.harnessVersion);
}

@override
String toString() {
  final _this = this as IssueReportVersionsAttachment;
  return 'IssueReportVersionsAttachment(appVersion: ${_this.appVersion}, os: ${_this.os}, bridgeVersion: ${_this.bridgeVersion}, harness: ${_this.harness}, harnessVersion: ${_this.harnessVersion})';
}


}

/// @nodoc
abstract mixin class $IssueReportVersionsAttachmentCopyWith<$Res>  {
  factory $IssueReportVersionsAttachmentCopyWith(IssueReportVersionsAttachment value, $Res Function(IssueReportVersionsAttachment) _then) = _$IssueReportVersionsAttachmentCopyWithImpl;
@useResult
$Res call({
 String appVersion, String os, String? bridgeVersion, String? harness, String? harnessVersion
});




}
/// @nodoc
class _$IssueReportVersionsAttachmentCopyWithImpl<$Res>
    implements $IssueReportVersionsAttachmentCopyWith<$Res> {
  _$IssueReportVersionsAttachmentCopyWithImpl(this._self, this._then);

  final IssueReportVersionsAttachment _self;
  final $Res Function(IssueReportVersionsAttachment) _then;

/// Create a copy of IssueReportVersionsAttachment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? appVersion = null,Object? os = null,Object? bridgeVersion = freezed,Object? harness = freezed,Object? harnessVersion = freezed,}) {
  return _then(IssueReportVersionsAttachment(
appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,os: null == os ? _self.os : os // ignore: cast_nullable_to_non_nullable
as String,bridgeVersion: freezed == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String?,harness: freezed == harness ? _self.harness : harness // ignore: cast_nullable_to_non_nullable
as String?,harnessVersion: freezed == harnessVersion ? _self.harnessVersion : harnessVersion // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _IssueReportVersionsAttachment implements IssueReportVersionsAttachment {
  const _IssueReportVersionsAttachment({required this.appVersion, required this.os, required this.bridgeVersion, required this.harness, required this.harnessVersion});
  factory _IssueReportVersionsAttachment.fromJson(Map<String, dynamic> json) => _$IssueReportVersionsAttachmentFromJson(json);

@override final  String appVersion;
@override final  String os;
@override final  String? bridgeVersion;
@override final  String? harness;
@override final  String? harnessVersion;

/// Create a copy of IssueReportVersionsAttachment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IssueReportVersionsAttachmentCopyWith<_IssueReportVersionsAttachment> get copyWith => __$IssueReportVersionsAttachmentCopyWithImpl<_IssueReportVersionsAttachment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IssueReportVersionsAttachmentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IssueReportVersionsAttachment&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.os, os) || other.os == os)&&(identical(other.bridgeVersion, bridgeVersion) || other.bridgeVersion == bridgeVersion)&&(identical(other.harness, harness) || other.harness == harness)&&(identical(other.harnessVersion, harnessVersion) || other.harnessVersion == harnessVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,appVersion,os,bridgeVersion,harness,harnessVersion);
}

@override
String toString() {
    return 'IssueReportVersionsAttachment(appVersion: $appVersion, os: $os, bridgeVersion: $bridgeVersion, harness: $harness, harnessVersion: $harnessVersion)';
}


}

/// @nodoc
abstract mixin class _$IssueReportVersionsAttachmentCopyWith<$Res> implements $IssueReportVersionsAttachmentCopyWith<$Res> {
  factory _$IssueReportVersionsAttachmentCopyWith(_IssueReportVersionsAttachment value, $Res Function(_IssueReportVersionsAttachment) _then) = __$IssueReportVersionsAttachmentCopyWithImpl;
@override @useResult
$Res call({
 String appVersion, String os, String? bridgeVersion, String? harness, String? harnessVersion
});




}
/// @nodoc
class __$IssueReportVersionsAttachmentCopyWithImpl<$Res>
    implements _$IssueReportVersionsAttachmentCopyWith<$Res> {
  __$IssueReportVersionsAttachmentCopyWithImpl(this._self, this._then);

  final _IssueReportVersionsAttachment _self;
  final $Res Function(_IssueReportVersionsAttachment) _then;

/// Create a copy of IssueReportVersionsAttachment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? appVersion = null,Object? os = null,Object? bridgeVersion = freezed,Object? harness = freezed,Object? harnessVersion = freezed,}) {
  return _then(_IssueReportVersionsAttachment(
appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,os: null == os ? _self.os : os // ignore: cast_nullable_to_non_nullable
as String,bridgeVersion: freezed == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String?,harness: freezed == harness ? _self.harness : harness // ignore: cast_nullable_to_non_nullable
as String?,harnessVersion: freezed == harnessVersion ? _self.harnessVersion : harnessVersion // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$IssueReportSubmitResponse {

 bool get duplicate;
/// Create a copy of IssueReportSubmitResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IssueReportSubmitResponseCopyWith<IssueReportSubmitResponse> get copyWith => _$IssueReportSubmitResponseCopyWithImpl<IssueReportSubmitResponse>(this as IssueReportSubmitResponse, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as IssueReportSubmitResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IssueReportSubmitResponse&&(identical(other.duplicate, _this.duplicate) || other.duplicate == _this.duplicate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as IssueReportSubmitResponse;
  return Object.hash(runtimeType,_this.duplicate);
}

@override
String toString() {
  final _this = this as IssueReportSubmitResponse;
  return 'IssueReportSubmitResponse(duplicate: ${_this.duplicate})';
}


}

/// @nodoc
abstract mixin class $IssueReportSubmitResponseCopyWith<$Res>  {
  factory $IssueReportSubmitResponseCopyWith(IssueReportSubmitResponse value, $Res Function(IssueReportSubmitResponse) _then) = _$IssueReportSubmitResponseCopyWithImpl;
@useResult
$Res call({
 bool duplicate
});




}
/// @nodoc
class _$IssueReportSubmitResponseCopyWithImpl<$Res>
    implements $IssueReportSubmitResponseCopyWith<$Res> {
  _$IssueReportSubmitResponseCopyWithImpl(this._self, this._then);

  final IssueReportSubmitResponse _self;
  final $Res Function(IssueReportSubmitResponse) _then;

/// Create a copy of IssueReportSubmitResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? duplicate = null,}) {
  return _then(IssueReportSubmitResponse(
duplicate: null == duplicate ? _self.duplicate : duplicate // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _IssueReportSubmitResponse implements IssueReportSubmitResponse {
  const _IssueReportSubmitResponse({required this.duplicate});
  factory _IssueReportSubmitResponse.fromJson(Map<String, dynamic> json) => _$IssueReportSubmitResponseFromJson(json);

@override final  bool duplicate;

/// Create a copy of IssueReportSubmitResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IssueReportSubmitResponseCopyWith<_IssueReportSubmitResponse> get copyWith => __$IssueReportSubmitResponseCopyWithImpl<_IssueReportSubmitResponse>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IssueReportSubmitResponse&&(identical(other.duplicate, duplicate) || other.duplicate == duplicate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,duplicate);
}

@override
String toString() {
    return 'IssueReportSubmitResponse(duplicate: $duplicate)';
}


}

/// @nodoc
abstract mixin class _$IssueReportSubmitResponseCopyWith<$Res> implements $IssueReportSubmitResponseCopyWith<$Res> {
  factory _$IssueReportSubmitResponseCopyWith(_IssueReportSubmitResponse value, $Res Function(_IssueReportSubmitResponse) _then) = __$IssueReportSubmitResponseCopyWithImpl;
@override @useResult
$Res call({
 bool duplicate
});




}
/// @nodoc
class __$IssueReportSubmitResponseCopyWithImpl<$Res>
    implements _$IssueReportSubmitResponseCopyWith<$Res> {
  __$IssueReportSubmitResponseCopyWithImpl(this._self, this._then);

  final _IssueReportSubmitResponse _self;
  final $Res Function(_IssueReportSubmitResponse) _then;

/// Create a copy of IssueReportSubmitResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? duplicate = null,}) {
  return _then(_IssueReportSubmitResponse(
duplicate: null == duplicate ? _self.duplicate : duplicate // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
