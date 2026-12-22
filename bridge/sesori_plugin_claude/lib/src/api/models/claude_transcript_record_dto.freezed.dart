// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'claude_transcript_record_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClaudeTranscriptRecordDto {

@JsonKey(fromJson: _stringOrNull) String? get type;@JsonKey(fromJson: _stringOrNull) String? get sessionId;@JsonKey(fromJson: _stringOrNull) String? get cwd;@JsonKey(fromJson: _timestampOrNull) DateTime? get timestamp;@JsonKey(fromJson: _boolOrNull) bool? get isSidechain;/// The sub-agent that wrote the record; null on a root session's records.
@JsonKey(fromJson: _stringOrNull) String? get agentId;@JsonKey(fromJson: _stringOrNull) String? get aiTitle;/// The name a user gave the session with `/rename`.
@JsonKey(fromJson: _stringOrNull) String? get customTitle;@JsonKey(fromJson: _stringOrNull) String? get uuid;/// The record this one continues; null on a conversation's first record
/// and on a `compact_boundary`. A transcript is a tree: a rewind appends a
/// new branch beside the old one instead of rewriting the file.
@JsonKey(fromJson: _stringOrNull) String? get parentUuid;/// The record before a `compact_boundary`, which has no [parentUuid].
@JsonKey(fromJson: _stringOrNull) String? get logicalParentUuid;/// On a tool result, the assistant record holding its `tool_use`, which is
/// also its [parentUuid]. Parallel tool calls therefore hang their results
/// off different records of the same assistant message.
@JsonKey(name: "sourceToolAssistantUUID", fromJson: _stringOrNull) String? get sourceToolAssistantUuid;/// The conversation's newest record, on a `last-prompt` record.
@JsonKey(fromJson: _stringOrNull) String? get leafUuid;/// The uuid of the stdin message a record answers to. The CLI stamps it on
/// a turn the host submitted, never on a record it writes on its own.
@JsonKey(fromJson: _stringOrNull) String? get turnAttributionKey;/// The uuids of the prompts the CLI joined into this one, oldest first. They
/// have no record of their own; this record's [uuid] is the last prompt's.
@JsonKey(fromJson: _stringList) List<String> get mergedSendUuids;/// How the writing CLI ran: `sdk-cli` in SDK mode, `cli` in the terminal UI.
@JsonKey(fromJson: _stringOrNull) String? get entrypoint;@JsonKey(fromJson: _boolOrNull) bool? get isMeta;@JsonKey(fromJson: _boolOrNull) bool? get isVisibleInTranscriptOnly;/// Marks the continuation summary the CLI injects after a compaction.
@JsonKey(fromJson: _boolOrNull) bool? get isCompactSummary;@JsonKey(fromJson: _boolOrNull) bool? get isApiErrorMessage;@JsonKey(fromJson: _intOrNull) int? get apiErrorStatus;@JsonKey(fromJson: _stringOrNull) String? get effort;@JsonKey(fromJson: _messageOrNull) ClaudeTranscriptMessageDto? get message;/// The typed result persisted beside a `user` record's tool result.
@JsonKey(fromJson: ClaudeToolUseResult.parse) ClaudeToolUseResult get toolUseResult;/// Host-stamped provenance, independent of the record's `user` role.
/// Unknown provenance never promotes ordinary user input to automation.
@JsonKey(name: "origin", fromJson: _originKind) ClaudeMessageOriginKind get originKind;/// `host_synthetic` on the record of a message sent with `isSynthetic`.
@JsonKey(fromJson: _stringOrNull) String? get turnOrigin;/// The payload of an `attachment` record.
@JsonKey(fromJson: _attachmentOrNull) ClaudeTranscriptAttachmentDto? get attachment;/// Distinguishes `system` records, such as `compact_boundary`.
@JsonKey(fromJson: _stringOrNull) String? get subtype;/// The details of a `compact_boundary` record.
@JsonKey(fromJson: _compactMetadataOrNull) ClaudeCompactMetadata? get compactMetadata;
/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeTranscriptRecordDtoCopyWith<ClaudeTranscriptRecordDto> get copyWith => _$ClaudeTranscriptRecordDtoCopyWithImpl<ClaudeTranscriptRecordDto>(this as ClaudeTranscriptRecordDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeTranscriptRecordDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeTranscriptRecordDto&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.cwd, _this.cwd) || other.cwd == _this.cwd)&&(identical(other.timestamp, _this.timestamp) || other.timestamp == _this.timestamp)&&(identical(other.isSidechain, _this.isSidechain) || other.isSidechain == _this.isSidechain)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.aiTitle, _this.aiTitle) || other.aiTitle == _this.aiTitle)&&(identical(other.customTitle, _this.customTitle) || other.customTitle == _this.customTitle)&&(identical(other.uuid, _this.uuid) || other.uuid == _this.uuid)&&(identical(other.parentUuid, _this.parentUuid) || other.parentUuid == _this.parentUuid)&&(identical(other.logicalParentUuid, _this.logicalParentUuid) || other.logicalParentUuid == _this.logicalParentUuid)&&(identical(other.sourceToolAssistantUuid, _this.sourceToolAssistantUuid) || other.sourceToolAssistantUuid == _this.sourceToolAssistantUuid)&&(identical(other.leafUuid, _this.leafUuid) || other.leafUuid == _this.leafUuid)&&(identical(other.turnAttributionKey, _this.turnAttributionKey) || other.turnAttributionKey == _this.turnAttributionKey)&&const DeepCollectionEquality().equals(other.mergedSendUuids, _this.mergedSendUuids)&&(identical(other.entrypoint, _this.entrypoint) || other.entrypoint == _this.entrypoint)&&(identical(other.isMeta, _this.isMeta) || other.isMeta == _this.isMeta)&&(identical(other.isVisibleInTranscriptOnly, _this.isVisibleInTranscriptOnly) || other.isVisibleInTranscriptOnly == _this.isVisibleInTranscriptOnly)&&(identical(other.isCompactSummary, _this.isCompactSummary) || other.isCompactSummary == _this.isCompactSummary)&&(identical(other.isApiErrorMessage, _this.isApiErrorMessage) || other.isApiErrorMessage == _this.isApiErrorMessage)&&(identical(other.apiErrorStatus, _this.apiErrorStatus) || other.apiErrorStatus == _this.apiErrorStatus)&&(identical(other.effort, _this.effort) || other.effort == _this.effort)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.toolUseResult, _this.toolUseResult) || other.toolUseResult == _this.toolUseResult)&&(identical(other.originKind, _this.originKind) || other.originKind == _this.originKind)&&(identical(other.turnOrigin, _this.turnOrigin) || other.turnOrigin == _this.turnOrigin)&&(identical(other.attachment, _this.attachment) || other.attachment == _this.attachment)&&(identical(other.subtype, _this.subtype) || other.subtype == _this.subtype)&&(identical(other.compactMetadata, _this.compactMetadata) || other.compactMetadata == _this.compactMetadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeTranscriptRecordDto;
  return Object.hashAll([runtimeType,_this.type,_this.sessionId,_this.cwd,_this.timestamp,_this.isSidechain,_this.agentId,_this.aiTitle,_this.customTitle,_this.uuid,_this.parentUuid,_this.logicalParentUuid,_this.sourceToolAssistantUuid,_this.leafUuid,_this.turnAttributionKey,const DeepCollectionEquality().hash(_this.mergedSendUuids),_this.entrypoint,_this.isMeta,_this.isVisibleInTranscriptOnly,_this.isCompactSummary,_this.isApiErrorMessage,_this.apiErrorStatus,_this.effort,_this.message,_this.toolUseResult,_this.originKind,_this.turnOrigin,_this.attachment,_this.subtype,_this.compactMetadata]);
}



}

/// @nodoc
abstract mixin class $ClaudeTranscriptRecordDtoCopyWith<$Res>  {
  factory $ClaudeTranscriptRecordDtoCopyWith(ClaudeTranscriptRecordDto value, $Res Function(ClaudeTranscriptRecordDto) _then) = _$ClaudeTranscriptRecordDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? type,@JsonKey(fromJson: _stringOrNull) String? sessionId,@JsonKey(fromJson: _stringOrNull) String? cwd,@JsonKey(fromJson: _timestampOrNull) DateTime? timestamp,@JsonKey(fromJson: _boolOrNull) bool? isSidechain,@JsonKey(fromJson: _stringOrNull) String? agentId,@JsonKey(fromJson: _stringOrNull) String? aiTitle,@JsonKey(fromJson: _stringOrNull) String? customTitle,@JsonKey(fromJson: _stringOrNull) String? uuid,@JsonKey(fromJson: _stringOrNull) String? parentUuid,@JsonKey(fromJson: _stringOrNull) String? logicalParentUuid,@JsonKey(name: "sourceToolAssistantUUID", fromJson: _stringOrNull) String? sourceToolAssistantUuid,@JsonKey(fromJson: _stringOrNull) String? leafUuid,@JsonKey(fromJson: _stringOrNull) String? turnAttributionKey,@JsonKey(fromJson: _stringList) List<String> mergedSendUuids,@JsonKey(fromJson: _stringOrNull) String? entrypoint,@JsonKey(fromJson: _boolOrNull) bool? isMeta,@JsonKey(fromJson: _boolOrNull) bool? isVisibleInTranscriptOnly,@JsonKey(fromJson: _boolOrNull) bool? isCompactSummary,@JsonKey(fromJson: _boolOrNull) bool? isApiErrorMessage,@JsonKey(fromJson: _intOrNull) int? apiErrorStatus,@JsonKey(fromJson: _stringOrNull) String? effort,@JsonKey(fromJson: _messageOrNull) ClaudeTranscriptMessageDto? message,@JsonKey(fromJson: ClaudeToolUseResult.parse) ClaudeToolUseResult toolUseResult,@JsonKey(name: "origin", fromJson: _originKind) ClaudeMessageOriginKind originKind,@JsonKey(fromJson: _stringOrNull) String? turnOrigin,@JsonKey(fromJson: _attachmentOrNull) ClaudeTranscriptAttachmentDto? attachment,@JsonKey(fromJson: _stringOrNull) String? subtype,@JsonKey(fromJson: _compactMetadataOrNull) ClaudeCompactMetadata? compactMetadata
});


$ClaudeTranscriptMessageDtoCopyWith<$Res>? get message;$ClaudeTranscriptAttachmentDtoCopyWith<$Res>? get attachment;$ClaudeCompactMetadataCopyWith<$Res>? get compactMetadata;

}
/// @nodoc
class _$ClaudeTranscriptRecordDtoCopyWithImpl<$Res>
    implements $ClaudeTranscriptRecordDtoCopyWith<$Res> {
  _$ClaudeTranscriptRecordDtoCopyWithImpl(this._self, this._then);

  final ClaudeTranscriptRecordDto _self;
  final $Res Function(ClaudeTranscriptRecordDto) _then;

/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = freezed,Object? sessionId = freezed,Object? cwd = freezed,Object? timestamp = freezed,Object? isSidechain = freezed,Object? agentId = freezed,Object? aiTitle = freezed,Object? customTitle = freezed,Object? uuid = freezed,Object? parentUuid = freezed,Object? logicalParentUuid = freezed,Object? sourceToolAssistantUuid = freezed,Object? leafUuid = freezed,Object? turnAttributionKey = freezed,Object? mergedSendUuids = null,Object? entrypoint = freezed,Object? isMeta = freezed,Object? isVisibleInTranscriptOnly = freezed,Object? isCompactSummary = freezed,Object? isApiErrorMessage = freezed,Object? apiErrorStatus = freezed,Object? effort = freezed,Object? message = freezed,Object? toolUseResult = null,Object? originKind = null,Object? turnOrigin = freezed,Object? attachment = freezed,Object? subtype = freezed,Object? compactMetadata = freezed,}) {
  return _then(ClaudeTranscriptRecordDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,cwd: freezed == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String?,timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as DateTime?,isSidechain: freezed == isSidechain ? _self.isSidechain : isSidechain // ignore: cast_nullable_to_non_nullable
as bool?,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,aiTitle: freezed == aiTitle ? _self.aiTitle : aiTitle // ignore: cast_nullable_to_non_nullable
as String?,customTitle: freezed == customTitle ? _self.customTitle : customTitle // ignore: cast_nullable_to_non_nullable
as String?,uuid: freezed == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String?,parentUuid: freezed == parentUuid ? _self.parentUuid : parentUuid // ignore: cast_nullable_to_non_nullable
as String?,logicalParentUuid: freezed == logicalParentUuid ? _self.logicalParentUuid : logicalParentUuid // ignore: cast_nullable_to_non_nullable
as String?,sourceToolAssistantUuid: freezed == sourceToolAssistantUuid ? _self.sourceToolAssistantUuid : sourceToolAssistantUuid // ignore: cast_nullable_to_non_nullable
as String?,leafUuid: freezed == leafUuid ? _self.leafUuid : leafUuid // ignore: cast_nullable_to_non_nullable
as String?,turnAttributionKey: freezed == turnAttributionKey ? _self.turnAttributionKey : turnAttributionKey // ignore: cast_nullable_to_non_nullable
as String?,mergedSendUuids: null == mergedSendUuids ? _self.mergedSendUuids : mergedSendUuids // ignore: cast_nullable_to_non_nullable
as List<String>,entrypoint: freezed == entrypoint ? _self.entrypoint : entrypoint // ignore: cast_nullable_to_non_nullable
as String?,isMeta: freezed == isMeta ? _self.isMeta : isMeta // ignore: cast_nullable_to_non_nullable
as bool?,isVisibleInTranscriptOnly: freezed == isVisibleInTranscriptOnly ? _self.isVisibleInTranscriptOnly : isVisibleInTranscriptOnly // ignore: cast_nullable_to_non_nullable
as bool?,isCompactSummary: freezed == isCompactSummary ? _self.isCompactSummary : isCompactSummary // ignore: cast_nullable_to_non_nullable
as bool?,isApiErrorMessage: freezed == isApiErrorMessage ? _self.isApiErrorMessage : isApiErrorMessage // ignore: cast_nullable_to_non_nullable
as bool?,apiErrorStatus: freezed == apiErrorStatus ? _self.apiErrorStatus : apiErrorStatus // ignore: cast_nullable_to_non_nullable
as int?,effort: freezed == effort ? _self.effort : effort // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as ClaudeTranscriptMessageDto?,toolUseResult: null == toolUseResult ? _self.toolUseResult : toolUseResult // ignore: cast_nullable_to_non_nullable
as ClaudeToolUseResult,originKind: null == originKind ? _self.originKind : originKind // ignore: cast_nullable_to_non_nullable
as ClaudeMessageOriginKind,turnOrigin: freezed == turnOrigin ? _self.turnOrigin : turnOrigin // ignore: cast_nullable_to_non_nullable
as String?,attachment: freezed == attachment ? _self.attachment : attachment // ignore: cast_nullable_to_non_nullable
as ClaudeTranscriptAttachmentDto?,subtype: freezed == subtype ? _self.subtype : subtype // ignore: cast_nullable_to_non_nullable
as String?,compactMetadata: freezed == compactMetadata ? _self.compactMetadata : compactMetadata // ignore: cast_nullable_to_non_nullable
as ClaudeCompactMetadata?,
  ));
}
/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeTranscriptMessageDtoCopyWith<$Res>? get message {
    if (_self.message == null) {
    return null;
  }

  return $ClaudeTranscriptMessageDtoCopyWith<$Res>(_self.message!, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeTranscriptAttachmentDtoCopyWith<$Res>? get attachment {
    if (_self.attachment == null) {
    return null;
  }

  return $ClaudeTranscriptAttachmentDtoCopyWith<$Res>(_self.attachment!, (value) {
    return _then(_self.copyWith(attachment: value));
  });
}/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeCompactMetadataCopyWith<$Res>? get compactMetadata {
    if (_self.compactMetadata == null) {
    return null;
  }

  return $ClaudeCompactMetadataCopyWith<$Res>(_self.compactMetadata!, (value) {
    return _then(_self.copyWith(compactMetadata: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeTranscriptRecordDto implements ClaudeTranscriptRecordDto {
  const _ClaudeTranscriptRecordDto({@JsonKey(fromJson: _stringOrNull) required this.type, @JsonKey(fromJson: _stringOrNull) required this.sessionId, @JsonKey(fromJson: _stringOrNull) required this.cwd, @JsonKey(fromJson: _timestampOrNull) required this.timestamp, @JsonKey(fromJson: _boolOrNull) required this.isSidechain, @JsonKey(fromJson: _stringOrNull) required this.agentId, @JsonKey(fromJson: _stringOrNull) required this.aiTitle, @JsonKey(fromJson: _stringOrNull) required this.customTitle, @JsonKey(fromJson: _stringOrNull) required this.uuid, @JsonKey(fromJson: _stringOrNull) required this.parentUuid, @JsonKey(fromJson: _stringOrNull) required this.logicalParentUuid, @JsonKey(name: "sourceToolAssistantUUID", fromJson: _stringOrNull) required this.sourceToolAssistantUuid, @JsonKey(fromJson: _stringOrNull) required this.leafUuid, @JsonKey(fromJson: _stringOrNull) required this.turnAttributionKey, @JsonKey(fromJson: _stringList) required  List<String> mergedSendUuids, @JsonKey(fromJson: _stringOrNull) required this.entrypoint, @JsonKey(fromJson: _boolOrNull) required this.isMeta, @JsonKey(fromJson: _boolOrNull) required this.isVisibleInTranscriptOnly, @JsonKey(fromJson: _boolOrNull) required this.isCompactSummary, @JsonKey(fromJson: _boolOrNull) required this.isApiErrorMessage, @JsonKey(fromJson: _intOrNull) required this.apiErrorStatus, @JsonKey(fromJson: _stringOrNull) required this.effort, @JsonKey(fromJson: _messageOrNull) required this.message, @JsonKey(fromJson: ClaudeToolUseResult.parse) required this.toolUseResult, @JsonKey(name: "origin", fromJson: _originKind) required this.originKind, @JsonKey(fromJson: _stringOrNull) required this.turnOrigin, @JsonKey(fromJson: _attachmentOrNull) required this.attachment, @JsonKey(fromJson: _stringOrNull) required this.subtype, @JsonKey(fromJson: _compactMetadataOrNull) required this.compactMetadata}): _mergedSendUuids = mergedSendUuids;
  factory _ClaudeTranscriptRecordDto.fromJson(Map<String, dynamic> json) => _$ClaudeTranscriptRecordDtoFromJson(json);

@override@JsonKey(fromJson: _stringOrNull) final  String? type;
@override@JsonKey(fromJson: _stringOrNull) final  String? sessionId;
@override@JsonKey(fromJson: _stringOrNull) final  String? cwd;
@override@JsonKey(fromJson: _timestampOrNull) final  DateTime? timestamp;
@override@JsonKey(fromJson: _boolOrNull) final  bool? isSidechain;
/// The sub-agent that wrote the record; null on a root session's records.
@override@JsonKey(fromJson: _stringOrNull) final  String? agentId;
@override@JsonKey(fromJson: _stringOrNull) final  String? aiTitle;
/// The name a user gave the session with `/rename`.
@override@JsonKey(fromJson: _stringOrNull) final  String? customTitle;
@override@JsonKey(fromJson: _stringOrNull) final  String? uuid;
/// The record this one continues; null on a conversation's first record
/// and on a `compact_boundary`. A transcript is a tree: a rewind appends a
/// new branch beside the old one instead of rewriting the file.
@override@JsonKey(fromJson: _stringOrNull) final  String? parentUuid;
/// The record before a `compact_boundary`, which has no [parentUuid].
@override@JsonKey(fromJson: _stringOrNull) final  String? logicalParentUuid;
/// On a tool result, the assistant record holding its `tool_use`, which is
/// also its [parentUuid]. Parallel tool calls therefore hang their results
/// off different records of the same assistant message.
@override@JsonKey(name: "sourceToolAssistantUUID", fromJson: _stringOrNull) final  String? sourceToolAssistantUuid;
/// The conversation's newest record, on a `last-prompt` record.
@override@JsonKey(fromJson: _stringOrNull) final  String? leafUuid;
/// The uuid of the stdin message a record answers to. The CLI stamps it on
/// a turn the host submitted, never on a record it writes on its own.
@override@JsonKey(fromJson: _stringOrNull) final  String? turnAttributionKey;
/// The uuids of the prompts the CLI joined into this one, oldest first. They
/// have no record of their own; this record's [uuid] is the last prompt's.
 final  List<String> _mergedSendUuids;
/// The uuids of the prompts the CLI joined into this one, oldest first. They
/// have no record of their own; this record's [uuid] is the last prompt's.
@override@JsonKey(fromJson: _stringList) List<String> get mergedSendUuids {
  if (_mergedSendUuids is EqualUnmodifiableListView) return _mergedSendUuids;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_mergedSendUuids);
}

/// How the writing CLI ran: `sdk-cli` in SDK mode, `cli` in the terminal UI.
@override@JsonKey(fromJson: _stringOrNull) final  String? entrypoint;
@override@JsonKey(fromJson: _boolOrNull) final  bool? isMeta;
@override@JsonKey(fromJson: _boolOrNull) final  bool? isVisibleInTranscriptOnly;
/// Marks the continuation summary the CLI injects after a compaction.
@override@JsonKey(fromJson: _boolOrNull) final  bool? isCompactSummary;
@override@JsonKey(fromJson: _boolOrNull) final  bool? isApiErrorMessage;
@override@JsonKey(fromJson: _intOrNull) final  int? apiErrorStatus;
@override@JsonKey(fromJson: _stringOrNull) final  String? effort;
@override@JsonKey(fromJson: _messageOrNull) final  ClaudeTranscriptMessageDto? message;
/// The typed result persisted beside a `user` record's tool result.
@override@JsonKey(fromJson: ClaudeToolUseResult.parse) final  ClaudeToolUseResult toolUseResult;
/// Host-stamped provenance, independent of the record's `user` role.
/// Unknown provenance never promotes ordinary user input to automation.
@override@JsonKey(name: "origin", fromJson: _originKind) final  ClaudeMessageOriginKind originKind;
/// `host_synthetic` on the record of a message sent with `isSynthetic`.
@override@JsonKey(fromJson: _stringOrNull) final  String? turnOrigin;
/// The payload of an `attachment` record.
@override@JsonKey(fromJson: _attachmentOrNull) final  ClaudeTranscriptAttachmentDto? attachment;
/// Distinguishes `system` records, such as `compact_boundary`.
@override@JsonKey(fromJson: _stringOrNull) final  String? subtype;
/// The details of a `compact_boundary` record.
@override@JsonKey(fromJson: _compactMetadataOrNull) final  ClaudeCompactMetadata? compactMetadata;

/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeTranscriptRecordDtoCopyWith<_ClaudeTranscriptRecordDto> get copyWith => __$ClaudeTranscriptRecordDtoCopyWithImpl<_ClaudeTranscriptRecordDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeTranscriptRecordDto&&(identical(other.type, type) || other.type == type)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.cwd, cwd) || other.cwd == cwd)&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.isSidechain, isSidechain) || other.isSidechain == isSidechain)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.aiTitle, aiTitle) || other.aiTitle == aiTitle)&&(identical(other.customTitle, customTitle) || other.customTitle == customTitle)&&(identical(other.uuid, uuid) || other.uuid == uuid)&&(identical(other.parentUuid, parentUuid) || other.parentUuid == parentUuid)&&(identical(other.logicalParentUuid, logicalParentUuid) || other.logicalParentUuid == logicalParentUuid)&&(identical(other.sourceToolAssistantUuid, sourceToolAssistantUuid) || other.sourceToolAssistantUuid == sourceToolAssistantUuid)&&(identical(other.leafUuid, leafUuid) || other.leafUuid == leafUuid)&&(identical(other.turnAttributionKey, turnAttributionKey) || other.turnAttributionKey == turnAttributionKey)&&const DeepCollectionEquality().equals(other.mergedSendUuids, _mergedSendUuids)&&(identical(other.entrypoint, entrypoint) || other.entrypoint == entrypoint)&&(identical(other.isMeta, isMeta) || other.isMeta == isMeta)&&(identical(other.isVisibleInTranscriptOnly, isVisibleInTranscriptOnly) || other.isVisibleInTranscriptOnly == isVisibleInTranscriptOnly)&&(identical(other.isCompactSummary, isCompactSummary) || other.isCompactSummary == isCompactSummary)&&(identical(other.isApiErrorMessage, isApiErrorMessage) || other.isApiErrorMessage == isApiErrorMessage)&&(identical(other.apiErrorStatus, apiErrorStatus) || other.apiErrorStatus == apiErrorStatus)&&(identical(other.effort, effort) || other.effort == effort)&&(identical(other.message, message) || other.message == message)&&(identical(other.toolUseResult, toolUseResult) || other.toolUseResult == toolUseResult)&&(identical(other.originKind, originKind) || other.originKind == originKind)&&(identical(other.turnOrigin, turnOrigin) || other.turnOrigin == turnOrigin)&&(identical(other.attachment, attachment) || other.attachment == attachment)&&(identical(other.subtype, subtype) || other.subtype == subtype)&&(identical(other.compactMetadata, compactMetadata) || other.compactMetadata == compactMetadata));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,type,sessionId,cwd,timestamp,isSidechain,agentId,aiTitle,customTitle,uuid,parentUuid,logicalParentUuid,sourceToolAssistantUuid,leafUuid,turnAttributionKey,const DeepCollectionEquality().hash(_mergedSendUuids),entrypoint,isMeta,isVisibleInTranscriptOnly,isCompactSummary,isApiErrorMessage,apiErrorStatus,effort,message,toolUseResult,originKind,turnOrigin,attachment,subtype,compactMetadata]);
}



}

/// @nodoc
abstract mixin class _$ClaudeTranscriptRecordDtoCopyWith<$Res> implements $ClaudeTranscriptRecordDtoCopyWith<$Res> {
  factory _$ClaudeTranscriptRecordDtoCopyWith(_ClaudeTranscriptRecordDto value, $Res Function(_ClaudeTranscriptRecordDto) _then) = __$ClaudeTranscriptRecordDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? type,@JsonKey(fromJson: _stringOrNull) String? sessionId,@JsonKey(fromJson: _stringOrNull) String? cwd,@JsonKey(fromJson: _timestampOrNull) DateTime? timestamp,@JsonKey(fromJson: _boolOrNull) bool? isSidechain,@JsonKey(fromJson: _stringOrNull) String? agentId,@JsonKey(fromJson: _stringOrNull) String? aiTitle,@JsonKey(fromJson: _stringOrNull) String? customTitle,@JsonKey(fromJson: _stringOrNull) String? uuid,@JsonKey(fromJson: _stringOrNull) String? parentUuid,@JsonKey(fromJson: _stringOrNull) String? logicalParentUuid,@JsonKey(name: "sourceToolAssistantUUID", fromJson: _stringOrNull) String? sourceToolAssistantUuid,@JsonKey(fromJson: _stringOrNull) String? leafUuid,@JsonKey(fromJson: _stringOrNull) String? turnAttributionKey,@JsonKey(fromJson: _stringList) List<String> mergedSendUuids,@JsonKey(fromJson: _stringOrNull) String? entrypoint,@JsonKey(fromJson: _boolOrNull) bool? isMeta,@JsonKey(fromJson: _boolOrNull) bool? isVisibleInTranscriptOnly,@JsonKey(fromJson: _boolOrNull) bool? isCompactSummary,@JsonKey(fromJson: _boolOrNull) bool? isApiErrorMessage,@JsonKey(fromJson: _intOrNull) int? apiErrorStatus,@JsonKey(fromJson: _stringOrNull) String? effort,@JsonKey(fromJson: _messageOrNull) ClaudeTranscriptMessageDto? message,@JsonKey(fromJson: ClaudeToolUseResult.parse) ClaudeToolUseResult toolUseResult,@JsonKey(name: "origin", fromJson: _originKind) ClaudeMessageOriginKind originKind,@JsonKey(fromJson: _stringOrNull) String? turnOrigin,@JsonKey(fromJson: _attachmentOrNull) ClaudeTranscriptAttachmentDto? attachment,@JsonKey(fromJson: _stringOrNull) String? subtype,@JsonKey(fromJson: _compactMetadataOrNull) ClaudeCompactMetadata? compactMetadata
});


@override $ClaudeTranscriptMessageDtoCopyWith<$Res>? get message;@override $ClaudeTranscriptAttachmentDtoCopyWith<$Res>? get attachment;@override $ClaudeCompactMetadataCopyWith<$Res>? get compactMetadata;

}
/// @nodoc
class __$ClaudeTranscriptRecordDtoCopyWithImpl<$Res>
    implements _$ClaudeTranscriptRecordDtoCopyWith<$Res> {
  __$ClaudeTranscriptRecordDtoCopyWithImpl(this._self, this._then);

  final _ClaudeTranscriptRecordDto _self;
  final $Res Function(_ClaudeTranscriptRecordDto) _then;

/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = freezed,Object? sessionId = freezed,Object? cwd = freezed,Object? timestamp = freezed,Object? isSidechain = freezed,Object? agentId = freezed,Object? aiTitle = freezed,Object? customTitle = freezed,Object? uuid = freezed,Object? parentUuid = freezed,Object? logicalParentUuid = freezed,Object? sourceToolAssistantUuid = freezed,Object? leafUuid = freezed,Object? turnAttributionKey = freezed,Object? mergedSendUuids = null,Object? entrypoint = freezed,Object? isMeta = freezed,Object? isVisibleInTranscriptOnly = freezed,Object? isCompactSummary = freezed,Object? isApiErrorMessage = freezed,Object? apiErrorStatus = freezed,Object? effort = freezed,Object? message = freezed,Object? toolUseResult = null,Object? originKind = null,Object? turnOrigin = freezed,Object? attachment = freezed,Object? subtype = freezed,Object? compactMetadata = freezed,}) {
  return _then(_ClaudeTranscriptRecordDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,cwd: freezed == cwd ? _self.cwd : cwd // ignore: cast_nullable_to_non_nullable
as String?,timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as DateTime?,isSidechain: freezed == isSidechain ? _self.isSidechain : isSidechain // ignore: cast_nullable_to_non_nullable
as bool?,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,aiTitle: freezed == aiTitle ? _self.aiTitle : aiTitle // ignore: cast_nullable_to_non_nullable
as String?,customTitle: freezed == customTitle ? _self.customTitle : customTitle // ignore: cast_nullable_to_non_nullable
as String?,uuid: freezed == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String?,parentUuid: freezed == parentUuid ? _self.parentUuid : parentUuid // ignore: cast_nullable_to_non_nullable
as String?,logicalParentUuid: freezed == logicalParentUuid ? _self.logicalParentUuid : logicalParentUuid // ignore: cast_nullable_to_non_nullable
as String?,sourceToolAssistantUuid: freezed == sourceToolAssistantUuid ? _self.sourceToolAssistantUuid : sourceToolAssistantUuid // ignore: cast_nullable_to_non_nullable
as String?,leafUuid: freezed == leafUuid ? _self.leafUuid : leafUuid // ignore: cast_nullable_to_non_nullable
as String?,turnAttributionKey: freezed == turnAttributionKey ? _self.turnAttributionKey : turnAttributionKey // ignore: cast_nullable_to_non_nullable
as String?,mergedSendUuids: null == mergedSendUuids ? _self._mergedSendUuids : mergedSendUuids // ignore: cast_nullable_to_non_nullable
as List<String>,entrypoint: freezed == entrypoint ? _self.entrypoint : entrypoint // ignore: cast_nullable_to_non_nullable
as String?,isMeta: freezed == isMeta ? _self.isMeta : isMeta // ignore: cast_nullable_to_non_nullable
as bool?,isVisibleInTranscriptOnly: freezed == isVisibleInTranscriptOnly ? _self.isVisibleInTranscriptOnly : isVisibleInTranscriptOnly // ignore: cast_nullable_to_non_nullable
as bool?,isCompactSummary: freezed == isCompactSummary ? _self.isCompactSummary : isCompactSummary // ignore: cast_nullable_to_non_nullable
as bool?,isApiErrorMessage: freezed == isApiErrorMessage ? _self.isApiErrorMessage : isApiErrorMessage // ignore: cast_nullable_to_non_nullable
as bool?,apiErrorStatus: freezed == apiErrorStatus ? _self.apiErrorStatus : apiErrorStatus // ignore: cast_nullable_to_non_nullable
as int?,effort: freezed == effort ? _self.effort : effort // ignore: cast_nullable_to_non_nullable
as String?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as ClaudeTranscriptMessageDto?,toolUseResult: null == toolUseResult ? _self.toolUseResult : toolUseResult // ignore: cast_nullable_to_non_nullable
as ClaudeToolUseResult,originKind: null == originKind ? _self.originKind : originKind // ignore: cast_nullable_to_non_nullable
as ClaudeMessageOriginKind,turnOrigin: freezed == turnOrigin ? _self.turnOrigin : turnOrigin // ignore: cast_nullable_to_non_nullable
as String?,attachment: freezed == attachment ? _self.attachment : attachment // ignore: cast_nullable_to_non_nullable
as ClaudeTranscriptAttachmentDto?,subtype: freezed == subtype ? _self.subtype : subtype // ignore: cast_nullable_to_non_nullable
as String?,compactMetadata: freezed == compactMetadata ? _self.compactMetadata : compactMetadata // ignore: cast_nullable_to_non_nullable
as ClaudeCompactMetadata?,
  ));
}

/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeTranscriptMessageDtoCopyWith<$Res>? get message {
    if (_self.message == null) {
    return null;
  }

  return $ClaudeTranscriptMessageDtoCopyWith<$Res>(_self.message!, (value) {
    return _then(_self.copyWith(message: value));
  });
}/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeTranscriptAttachmentDtoCopyWith<$Res>? get attachment {
    if (_self.attachment == null) {
    return null;
  }

  return $ClaudeTranscriptAttachmentDtoCopyWith<$Res>(_self.attachment!, (value) {
    return _then(_self.copyWith(attachment: value));
  });
}/// Create a copy of ClaudeTranscriptRecordDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClaudeCompactMetadataCopyWith<$Res>? get compactMetadata {
    if (_self.compactMetadata == null) {
    return null;
  }

  return $ClaudeCompactMetadataCopyWith<$Res>(_self.compactMetadata!, (value) {
    return _then(_self.copyWith(compactMetadata: value));
  });
}
}


/// @nodoc
mixin _$ClaudeTranscriptAttachmentDto {

@JsonKey(fromJson: _stringOrNull) String? get type;/// The queued content: a string or content blocks, like a user message's.
 Object? get prompt;@JsonKey(fromJson: _stringOrNull) String? get commandMode;/// The id the live stream gave the command; older CLIs omit it.
@JsonKey(name: "source_uuid", fromJson: _stringOrNull) String? get sourceUuid;@JsonKey(fromJson: _boolOrNull) bool? get isMeta;@JsonKey(name: "origin", fromJson: _originKind) ClaudeMessageOriginKind get originKind;
/// Create a copy of ClaudeTranscriptAttachmentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeTranscriptAttachmentDtoCopyWith<ClaudeTranscriptAttachmentDto> get copyWith => _$ClaudeTranscriptAttachmentDtoCopyWithImpl<ClaudeTranscriptAttachmentDto>(this as ClaudeTranscriptAttachmentDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeTranscriptAttachmentDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeTranscriptAttachmentDto&&(identical(other.type, _this.type) || other.type == _this.type)&&const DeepCollectionEquality().equals(other.prompt, _this.prompt)&&(identical(other.commandMode, _this.commandMode) || other.commandMode == _this.commandMode)&&(identical(other.sourceUuid, _this.sourceUuid) || other.sourceUuid == _this.sourceUuid)&&(identical(other.isMeta, _this.isMeta) || other.isMeta == _this.isMeta)&&(identical(other.originKind, _this.originKind) || other.originKind == _this.originKind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeTranscriptAttachmentDto;
  return Object.hash(runtimeType,_this.type,const DeepCollectionEquality().hash(_this.prompt),_this.commandMode,_this.sourceUuid,_this.isMeta,_this.originKind);
}



}

/// @nodoc
abstract mixin class $ClaudeTranscriptAttachmentDtoCopyWith<$Res>  {
  factory $ClaudeTranscriptAttachmentDtoCopyWith(ClaudeTranscriptAttachmentDto value, $Res Function(ClaudeTranscriptAttachmentDto) _then) = _$ClaudeTranscriptAttachmentDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? type, Object? prompt,@JsonKey(fromJson: _stringOrNull) String? commandMode,@JsonKey(name: "source_uuid", fromJson: _stringOrNull) String? sourceUuid,@JsonKey(fromJson: _boolOrNull) bool? isMeta,@JsonKey(name: "origin", fromJson: _originKind) ClaudeMessageOriginKind originKind
});




}
/// @nodoc
class _$ClaudeTranscriptAttachmentDtoCopyWithImpl<$Res>
    implements $ClaudeTranscriptAttachmentDtoCopyWith<$Res> {
  _$ClaudeTranscriptAttachmentDtoCopyWithImpl(this._self, this._then);

  final ClaudeTranscriptAttachmentDto _self;
  final $Res Function(ClaudeTranscriptAttachmentDto) _then;

/// Create a copy of ClaudeTranscriptAttachmentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = freezed,Object? prompt = freezed,Object? commandMode = freezed,Object? sourceUuid = freezed,Object? isMeta = freezed,Object? originKind = null,}) {
  return _then(ClaudeTranscriptAttachmentDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,prompt: freezed == prompt ? _self.prompt : prompt ,commandMode: freezed == commandMode ? _self.commandMode : commandMode // ignore: cast_nullable_to_non_nullable
as String?,sourceUuid: freezed == sourceUuid ? _self.sourceUuid : sourceUuid // ignore: cast_nullable_to_non_nullable
as String?,isMeta: freezed == isMeta ? _self.isMeta : isMeta // ignore: cast_nullable_to_non_nullable
as bool?,originKind: null == originKind ? _self.originKind : originKind // ignore: cast_nullable_to_non_nullable
as ClaudeMessageOriginKind,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeTranscriptAttachmentDto implements ClaudeTranscriptAttachmentDto {
  const _ClaudeTranscriptAttachmentDto({@JsonKey(fromJson: _stringOrNull) required this.type, required this.prompt, @JsonKey(fromJson: _stringOrNull) required this.commandMode, @JsonKey(name: "source_uuid", fromJson: _stringOrNull) required this.sourceUuid, @JsonKey(fromJson: _boolOrNull) required this.isMeta, @JsonKey(name: "origin", fromJson: _originKind) required this.originKind});
  factory _ClaudeTranscriptAttachmentDto.fromJson(Map<String, dynamic> json) => _$ClaudeTranscriptAttachmentDtoFromJson(json);

@override@JsonKey(fromJson: _stringOrNull) final  String? type;
/// The queued content: a string or content blocks, like a user message's.
@override final  Object? prompt;
@override@JsonKey(fromJson: _stringOrNull) final  String? commandMode;
/// The id the live stream gave the command; older CLIs omit it.
@override@JsonKey(name: "source_uuid", fromJson: _stringOrNull) final  String? sourceUuid;
@override@JsonKey(fromJson: _boolOrNull) final  bool? isMeta;
@override@JsonKey(name: "origin", fromJson: _originKind) final  ClaudeMessageOriginKind originKind;

/// Create a copy of ClaudeTranscriptAttachmentDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeTranscriptAttachmentDtoCopyWith<_ClaudeTranscriptAttachmentDto> get copyWith => __$ClaudeTranscriptAttachmentDtoCopyWithImpl<_ClaudeTranscriptAttachmentDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeTranscriptAttachmentDto&&(identical(other.type, type) || other.type == type)&&const DeepCollectionEquality().equals(other.prompt, prompt)&&(identical(other.commandMode, commandMode) || other.commandMode == commandMode)&&(identical(other.sourceUuid, sourceUuid) || other.sourceUuid == sourceUuid)&&(identical(other.isMeta, isMeta) || other.isMeta == isMeta)&&(identical(other.originKind, originKind) || other.originKind == originKind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,const DeepCollectionEquality().hash(prompt),commandMode,sourceUuid,isMeta,originKind);
}



}

/// @nodoc
abstract mixin class _$ClaudeTranscriptAttachmentDtoCopyWith<$Res> implements $ClaudeTranscriptAttachmentDtoCopyWith<$Res> {
  factory _$ClaudeTranscriptAttachmentDtoCopyWith(_ClaudeTranscriptAttachmentDto value, $Res Function(_ClaudeTranscriptAttachmentDto) _then) = __$ClaudeTranscriptAttachmentDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? type, Object? prompt,@JsonKey(fromJson: _stringOrNull) String? commandMode,@JsonKey(name: "source_uuid", fromJson: _stringOrNull) String? sourceUuid,@JsonKey(fromJson: _boolOrNull) bool? isMeta,@JsonKey(name: "origin", fromJson: _originKind) ClaudeMessageOriginKind originKind
});




}
/// @nodoc
class __$ClaudeTranscriptAttachmentDtoCopyWithImpl<$Res>
    implements _$ClaudeTranscriptAttachmentDtoCopyWith<$Res> {
  __$ClaudeTranscriptAttachmentDtoCopyWithImpl(this._self, this._then);

  final _ClaudeTranscriptAttachmentDto _self;
  final $Res Function(_ClaudeTranscriptAttachmentDto) _then;

/// Create a copy of ClaudeTranscriptAttachmentDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = freezed,Object? prompt = freezed,Object? commandMode = freezed,Object? sourceUuid = freezed,Object? isMeta = freezed,Object? originKind = null,}) {
  return _then(_ClaudeTranscriptAttachmentDto(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,prompt: freezed == prompt ? _self.prompt : prompt ,commandMode: freezed == commandMode ? _self.commandMode : commandMode // ignore: cast_nullable_to_non_nullable
as String?,sourceUuid: freezed == sourceUuid ? _self.sourceUuid : sourceUuid // ignore: cast_nullable_to_non_nullable
as String?,isMeta: freezed == isMeta ? _self.isMeta : isMeta // ignore: cast_nullable_to_non_nullable
as bool?,originKind: null == originKind ? _self.originKind : originKind // ignore: cast_nullable_to_non_nullable
as ClaudeMessageOriginKind,
  ));
}


}


/// @nodoc
mixin _$ClaudeTranscriptMessageDto {

@JsonKey(fromJson: _stringOrNull) String? get id;@JsonKey(fromJson: _stringOrNull) String? get model; Object? get content;
/// Create a copy of ClaudeTranscriptMessageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClaudeTranscriptMessageDtoCopyWith<ClaudeTranscriptMessageDto> get copyWith => _$ClaudeTranscriptMessageDtoCopyWithImpl<ClaudeTranscriptMessageDto>(this as ClaudeTranscriptMessageDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ClaudeTranscriptMessageDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeTranscriptMessageDto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.model, _this.model) || other.model == _this.model)&&const DeepCollectionEquality().equals(other.content, _this.content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeTranscriptMessageDto;
  return Object.hash(runtimeType,_this.id,_this.model,const DeepCollectionEquality().hash(_this.content));
}



}

/// @nodoc
abstract mixin class $ClaudeTranscriptMessageDtoCopyWith<$Res>  {
  factory $ClaudeTranscriptMessageDtoCopyWith(ClaudeTranscriptMessageDto value, $Res Function(ClaudeTranscriptMessageDto) _then) = _$ClaudeTranscriptMessageDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? id,@JsonKey(fromJson: _stringOrNull) String? model, Object? content
});




}
/// @nodoc
class _$ClaudeTranscriptMessageDtoCopyWithImpl<$Res>
    implements $ClaudeTranscriptMessageDtoCopyWith<$Res> {
  _$ClaudeTranscriptMessageDtoCopyWithImpl(this._self, this._then);

  final ClaudeTranscriptMessageDto _self;
  final $Res Function(ClaudeTranscriptMessageDto) _then;

/// Create a copy of ClaudeTranscriptMessageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? model = freezed,Object? content = freezed,}) {
  return _then(ClaudeTranscriptMessageDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content ,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeTranscriptMessageDto implements ClaudeTranscriptMessageDto {
  const _ClaudeTranscriptMessageDto({@JsonKey(fromJson: _stringOrNull) required this.id, @JsonKey(fromJson: _stringOrNull) required this.model, required this.content});
  factory _ClaudeTranscriptMessageDto.fromJson(Map<String, dynamic> json) => _$ClaudeTranscriptMessageDtoFromJson(json);

@override@JsonKey(fromJson: _stringOrNull) final  String? id;
@override@JsonKey(fromJson: _stringOrNull) final  String? model;
@override final  Object? content;

/// Create a copy of ClaudeTranscriptMessageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClaudeTranscriptMessageDtoCopyWith<_ClaudeTranscriptMessageDto> get copyWith => __$ClaudeTranscriptMessageDtoCopyWithImpl<_ClaudeTranscriptMessageDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeTranscriptMessageDto&&(identical(other.id, id) || other.id == id)&&(identical(other.model, model) || other.model == model)&&const DeepCollectionEquality().equals(other.content, content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,model,const DeepCollectionEquality().hash(content));
}



}

/// @nodoc
abstract mixin class _$ClaudeTranscriptMessageDtoCopyWith<$Res> implements $ClaudeTranscriptMessageDtoCopyWith<$Res> {
  factory _$ClaudeTranscriptMessageDtoCopyWith(_ClaudeTranscriptMessageDto value, $Res Function(_ClaudeTranscriptMessageDto) _then) = __$ClaudeTranscriptMessageDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _stringOrNull) String? id,@JsonKey(fromJson: _stringOrNull) String? model, Object? content
});




}
/// @nodoc
class __$ClaudeTranscriptMessageDtoCopyWithImpl<$Res>
    implements _$ClaudeTranscriptMessageDtoCopyWith<$Res> {
  __$ClaudeTranscriptMessageDtoCopyWithImpl(this._self, this._then);

  final _ClaudeTranscriptMessageDto _self;
  final $Res Function(_ClaudeTranscriptMessageDto) _then;

/// Create a copy of ClaudeTranscriptMessageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? model = freezed,Object? content = freezed,}) {
  return _then(_ClaudeTranscriptMessageDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content ,
  ));
}


}

// dart format on
