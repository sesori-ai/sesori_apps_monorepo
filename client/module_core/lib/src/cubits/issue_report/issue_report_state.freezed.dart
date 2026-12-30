// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'issue_report_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$IssueReportState {

/// Created once per editor and kept for every retry, so the server
/// answers a resend as a duplicate.
 String get submissionId; String get title; String get description;/// The agent's error excerpt; null when the draft has none, so the editor
/// shows no excerpt attachment.
 String? get excerpt; bool get includeVersions; bool get includeExcerpt;/// Whether the team may email the user about this report.
 bool get contactAllowed;/// Whether the auth server said the account has no address, so the editor
/// asks for one beside the permission.
 bool get accountHasNoEmail; String get contactEmail;/// The versions attachment's preview; null until read.
 IssueReportVersionsAttachment? get versions; IssueReportSendStatus get send;
/// Create a copy of IssueReportState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IssueReportStateCopyWith<IssueReportState> get copyWith => _$IssueReportStateCopyWithImpl<IssueReportState>(this as IssueReportState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as IssueReportState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IssueReportState&&(identical(other.submissionId, _this.submissionId) || other.submissionId == _this.submissionId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.excerpt, _this.excerpt) || other.excerpt == _this.excerpt)&&(identical(other.includeVersions, _this.includeVersions) || other.includeVersions == _this.includeVersions)&&(identical(other.includeExcerpt, _this.includeExcerpt) || other.includeExcerpt == _this.includeExcerpt)&&(identical(other.contactAllowed, _this.contactAllowed) || other.contactAllowed == _this.contactAllowed)&&(identical(other.accountHasNoEmail, _this.accountHasNoEmail) || other.accountHasNoEmail == _this.accountHasNoEmail)&&(identical(other.contactEmail, _this.contactEmail) || other.contactEmail == _this.contactEmail)&&(identical(other.versions, _this.versions) || other.versions == _this.versions)&&(identical(other.send, _this.send) || other.send == _this.send));
}


@override
int get hashCode {
  final _this = this as IssueReportState;
  return Object.hash(runtimeType,_this.submissionId,_this.title,_this.description,_this.excerpt,_this.includeVersions,_this.includeExcerpt,_this.contactAllowed,_this.accountHasNoEmail,_this.contactEmail,_this.versions,_this.send);
}

@override
String toString() {
  final _this = this as IssueReportState;
  return 'IssueReportState(submissionId: ${_this.submissionId}, title: ${_this.title}, description: ${_this.description}, excerpt: ${_this.excerpt}, includeVersions: ${_this.includeVersions}, includeExcerpt: ${_this.includeExcerpt}, contactAllowed: ${_this.contactAllowed}, accountHasNoEmail: ${_this.accountHasNoEmail}, contactEmail: ${_this.contactEmail}, versions: ${_this.versions}, send: ${_this.send})';
}


}

/// @nodoc
abstract mixin class $IssueReportStateCopyWith<$Res>  {
  factory $IssueReportStateCopyWith(IssueReportState value, $Res Function(IssueReportState) _then) = _$IssueReportStateCopyWithImpl;
@useResult
$Res call({
 String submissionId, String title, String description, String? excerpt, bool includeVersions, bool includeExcerpt, bool contactAllowed, bool accountHasNoEmail, String contactEmail, IssueReportVersionsAttachment? versions, IssueReportSendStatus send
});


$IssueReportVersionsAttachmentCopyWith<$Res>? get versions;

}
/// @nodoc
class _$IssueReportStateCopyWithImpl<$Res>
    implements $IssueReportStateCopyWith<$Res> {
  _$IssueReportStateCopyWithImpl(this._self, this._then);

  final IssueReportState _self;
  final $Res Function(IssueReportState) _then;

/// Create a copy of IssueReportState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? submissionId = null,Object? title = null,Object? description = null,Object? excerpt = freezed,Object? includeVersions = null,Object? includeExcerpt = null,Object? contactAllowed = null,Object? accountHasNoEmail = null,Object? contactEmail = null,Object? versions = freezed,Object? send = null,}) {
  return _then(IssueReportState(
submissionId: null == submissionId ? _self.submissionId : submissionId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,excerpt: freezed == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String?,includeVersions: null == includeVersions ? _self.includeVersions : includeVersions // ignore: cast_nullable_to_non_nullable
as bool,includeExcerpt: null == includeExcerpt ? _self.includeExcerpt : includeExcerpt // ignore: cast_nullable_to_non_nullable
as bool,contactAllowed: null == contactAllowed ? _self.contactAllowed : contactAllowed // ignore: cast_nullable_to_non_nullable
as bool,accountHasNoEmail: null == accountHasNoEmail ? _self.accountHasNoEmail : accountHasNoEmail // ignore: cast_nullable_to_non_nullable
as bool,contactEmail: null == contactEmail ? _self.contactEmail : contactEmail // ignore: cast_nullable_to_non_nullable
as String,versions: freezed == versions ? _self.versions : versions // ignore: cast_nullable_to_non_nullable
as IssueReportVersionsAttachment?,send: null == send ? _self.send : send // ignore: cast_nullable_to_non_nullable
as IssueReportSendStatus,
  ));
}
/// Create a copy of IssueReportState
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


class _IssueReportState implements IssueReportState {
  const _IssueReportState({required this.submissionId, required this.title, required this.description, required this.excerpt, required this.includeVersions, required this.includeExcerpt, required this.contactAllowed, required this.accountHasNoEmail, required this.contactEmail, required this.versions, required this.send});
  

/// Created once per editor and kept for every retry, so the server
/// answers a resend as a duplicate.
@override final  String submissionId;
@override final  String title;
@override final  String description;
/// The agent's error excerpt; null when the draft has none, so the editor
/// shows no excerpt attachment.
@override final  String? excerpt;
@override final  bool includeVersions;
@override final  bool includeExcerpt;
/// Whether the team may email the user about this report.
@override final  bool contactAllowed;
/// Whether the auth server said the account has no address, so the editor
/// asks for one beside the permission.
@override final  bool accountHasNoEmail;
@override final  String contactEmail;
/// The versions attachment's preview; null until read.
@override final  IssueReportVersionsAttachment? versions;
@override final  IssueReportSendStatus send;

/// Create a copy of IssueReportState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IssueReportStateCopyWith<_IssueReportState> get copyWith => __$IssueReportStateCopyWithImpl<_IssueReportState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IssueReportState&&(identical(other.submissionId, submissionId) || other.submissionId == submissionId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.excerpt, excerpt) || other.excerpt == excerpt)&&(identical(other.includeVersions, includeVersions) || other.includeVersions == includeVersions)&&(identical(other.includeExcerpt, includeExcerpt) || other.includeExcerpt == includeExcerpt)&&(identical(other.contactAllowed, contactAllowed) || other.contactAllowed == contactAllowed)&&(identical(other.accountHasNoEmail, accountHasNoEmail) || other.accountHasNoEmail == accountHasNoEmail)&&(identical(other.contactEmail, contactEmail) || other.contactEmail == contactEmail)&&(identical(other.versions, versions) || other.versions == versions)&&(identical(other.send, send) || other.send == send));
}


@override
int get hashCode {
    return Object.hash(runtimeType,submissionId,title,description,excerpt,includeVersions,includeExcerpt,contactAllowed,accountHasNoEmail,contactEmail,versions,send);
}

@override
String toString() {
    return 'IssueReportState(submissionId: $submissionId, title: $title, description: $description, excerpt: $excerpt, includeVersions: $includeVersions, includeExcerpt: $includeExcerpt, contactAllowed: $contactAllowed, accountHasNoEmail: $accountHasNoEmail, contactEmail: $contactEmail, versions: $versions, send: $send)';
}


}

/// @nodoc
abstract mixin class _$IssueReportStateCopyWith<$Res> implements $IssueReportStateCopyWith<$Res> {
  factory _$IssueReportStateCopyWith(_IssueReportState value, $Res Function(_IssueReportState) _then) = __$IssueReportStateCopyWithImpl;
@override @useResult
$Res call({
 String submissionId, String title, String description, String? excerpt, bool includeVersions, bool includeExcerpt, bool contactAllowed, bool accountHasNoEmail, String contactEmail, IssueReportVersionsAttachment? versions, IssueReportSendStatus send
});


@override $IssueReportVersionsAttachmentCopyWith<$Res>? get versions;

}
/// @nodoc
class __$IssueReportStateCopyWithImpl<$Res>
    implements _$IssueReportStateCopyWith<$Res> {
  __$IssueReportStateCopyWithImpl(this._self, this._then);

  final _IssueReportState _self;
  final $Res Function(_IssueReportState) _then;

/// Create a copy of IssueReportState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? submissionId = null,Object? title = null,Object? description = null,Object? excerpt = freezed,Object? includeVersions = null,Object? includeExcerpt = null,Object? contactAllowed = null,Object? accountHasNoEmail = null,Object? contactEmail = null,Object? versions = freezed,Object? send = null,}) {
  return _then(_IssueReportState(
submissionId: null == submissionId ? _self.submissionId : submissionId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,excerpt: freezed == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String?,includeVersions: null == includeVersions ? _self.includeVersions : includeVersions // ignore: cast_nullable_to_non_nullable
as bool,includeExcerpt: null == includeExcerpt ? _self.includeExcerpt : includeExcerpt // ignore: cast_nullable_to_non_nullable
as bool,contactAllowed: null == contactAllowed ? _self.contactAllowed : contactAllowed // ignore: cast_nullable_to_non_nullable
as bool,accountHasNoEmail: null == accountHasNoEmail ? _self.accountHasNoEmail : accountHasNoEmail // ignore: cast_nullable_to_non_nullable
as bool,contactEmail: null == contactEmail ? _self.contactEmail : contactEmail // ignore: cast_nullable_to_non_nullable
as String,versions: freezed == versions ? _self.versions : versions // ignore: cast_nullable_to_non_nullable
as IssueReportVersionsAttachment?,send: null == send ? _self.send : send // ignore: cast_nullable_to_non_nullable
as IssueReportSendStatus,
  ));
}

/// Create a copy of IssueReportState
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

// dart format on
