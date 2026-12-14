// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SessionListResponse _$SessionListResponseFromJson(Map json) =>
    _SessionListResponse(
      items: (json['items'] as List<dynamic>)
          .map((e) => Session.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );

Map<String, dynamic> _$SessionListResponseToJson(
  _SessionListResponse instance,
) => <String, dynamic>{'items': instance.items.map((e) => e.toJson()).toList()};

_SessionListRequest _$SessionListRequestFromJson(Map json) =>
    _SessionListRequest(
      projectId: json['projectId'] as String,
      start: (json['start'] as num?)?.toInt(),
      limit: (json['limit'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SessionListRequestToJson(_SessionListRequest instance) =>
    <String, dynamic>{
      'projectId': instance.projectId,
      'start': ?instance.start,
      'limit': ?instance.limit,
    };

_Session _$SessionFromJson(Map json) => _Session(
  id: json['id'] as String,
  pluginId: json['pluginId'] as String? ?? legacyMissingPluginId,
  projectID: json['projectID'] as String,
  directory: json['directory'] as String,
  parentID: json['parentID'] as String?,
  title: json['title'] as String?,
  time: json['time'] == null
      ? null
      : SessionTime.fromJson(Map<String, dynamic>.from(json['time'] as Map)),
  promptDefaults: json['promptDefaults'] == null
      ? null
      : SessionPromptDefaults.fromJson(
          Map<String, dynamic>.from(json['promptDefaults'] as Map),
        ),
  branchName: json['branchName'] as String?,
  hasWorktree: json['hasWorktree'] as bool? ?? false,
  unseen: json['unseen'] as bool? ?? false,
  lastUserActivityAt: (json['lastUserActivityAt'] as num?)?.toInt(),
  autoContinuation: json['autoContinuation'] == null
      ? null
      : SessionAutoContinuationView.fromJson(
          Map<String, dynamic>.from(json['autoContinuation'] as Map),
        ),
  approvalOverride: $enumDecodeNullable(
    _$SessionApprovalModeEnumMap,
    json['approvalOverride'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  pinOrder: (json['pinOrder'] as num?)?.toInt(),
  scheduledTask: json['scheduledTask'] == null
      ? null
      : SessionScheduledTaskMark.fromJson(
          Map<String, dynamic>.from(json['scheduledTask'] as Map),
        ),
  interruption: json['interruption'] == null
      ? null
      : SessionInterruption.fromJson(
          Map<String, dynamic>.from(json['interruption'] as Map),
        ),
  forkedFrom: json['forkedFrom'] == null
      ? null
      : SessionForkOrigin.fromJson(
          Map<String, dynamic>.from(json['forkedFrom'] as Map),
        ),
  wakeUps:
      (json['wakeUps'] as List<dynamic>?)
          ?.map(
            (e) => SessionWakeUp.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList() ??
      const <SessionWakeUp>[],
  arming: json['arming'] == null
      ? const SessionArming.unreported()
      : SessionArming.fromJson(
          Map<String, dynamic>.from(json['arming'] as Map),
        ),
  pullRequestWatches:
      (json['pullRequestWatches'] as List<dynamic>?)
          ?.map(
            (e) => SessionPullRequestWatch.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList() ??
      const <SessionPullRequestWatch>[],
  accountId: json['accountId'] as String?,
);

Map<String, dynamic> _$SessionToJson(_Session instance) => <String, dynamic>{
  'id': instance.id,
  'pluginId': instance.pluginId,
  'projectID': instance.projectID,
  'directory': instance.directory,
  'parentID': ?instance.parentID,
  'title': ?instance.title,
  'time': ?instance.time?.toJson(),
  'promptDefaults': ?instance.promptDefaults?.toJson(),
  'branchName': ?instance.branchName,
  'hasWorktree': instance.hasWorktree,
  'unseen': instance.unseen,
  'lastUserActivityAt': ?instance.lastUserActivityAt,
  'autoContinuation': ?instance.autoContinuation?.toJson(),
  'approvalOverride': ?_$SessionApprovalModeEnumMap[instance.approvalOverride],
  'pinOrder': ?instance.pinOrder,
  'scheduledTask': ?instance.scheduledTask?.toJson(),
  'interruption': ?instance.interruption?.toJson(),
  'forkedFrom': ?instance.forkedFrom?.toJson(),
  'wakeUps': instance.wakeUps.map((e) => e.toJson()).toList(),
  'arming': instance.arming.toJson(),
  'pullRequestWatches': instance.pullRequestWatches
      .map((e) => e.toJson())
      .toList(),
  'accountId': ?instance.accountId,
};

const _$SessionApprovalModeEnumMap = {
  SessionApprovalMode.ask: 'ask',
  SessionApprovalMode.yolo: 'yolo',
};

_SessionForkOrigin _$SessionForkOriginFromJson(Map json) => _SessionForkOrigin(
  sessionId: json['sessionId'] as String?,
  title: json['title'] as String?,
);

Map<String, dynamic> _$SessionForkOriginToJson(_SessionForkOrigin instance) =>
    <String, dynamic>{
      'sessionId': ?instance.sessionId,
      'title': ?instance.title,
    };

_SessionPromptDefaults _$SessionPromptDefaultsFromJson(Map json) =>
    _SessionPromptDefaults(
      agent: json['agent'] as String?,
      model: json['model'] == null
          ? null
          : AgentModel.fromJson(
              Map<String, dynamic>.from(json['model'] as Map),
            ),
      fastMode: json['fastMode'] as bool? ?? false,
    );

Map<String, dynamic> _$SessionPromptDefaultsToJson(
  _SessionPromptDefaults instance,
) => <String, dynamic>{
  'agent': ?instance.agent,
  'model': ?instance.model?.toJson(),
  'fastMode': instance.fastMode,
};

_SessionTime _$SessionTimeFromJson(Map json) => _SessionTime(
  created: (json['created'] as num).toInt(),
  updated: (json['updated'] as num).toInt(),
  archived: (json['archived'] as num?)?.toInt(),
);

Map<String, dynamic> _$SessionTimeToJson(_SessionTime instance) =>
    <String, dynamic>{
      'created': instance.created,
      'updated': instance.updated,
      'archived': ?instance.archived,
    };

_SessionIdRequest _$SessionIdRequestFromJson(Map json) =>
    _SessionIdRequest(sessionId: json['sessionId'] as String);

Map<String, dynamic> _$SessionIdRequestToJson(_SessionIdRequest instance) =>
    <String, dynamic>{'sessionId': instance.sessionId};

_SessionMessagesRequest _$SessionMessagesRequestFromJson(Map json) =>
    _SessionMessagesRequest(
      sessionId: json['sessionId'] as String,
      limit: (json['limit'] as num?)?.toInt(),
      before: (json['before'] as num?)?.toInt(),
      attachmentDelivery:
          $enumDecodeNullable(
            _$MessageAttachmentDeliveryEnumMap,
            json['attachmentDelivery'],
          ) ??
          MessageAttachmentDelivery.inline,
      storedOnly: json['storedOnly'] as bool? ?? false,
      toolOutputDelivery:
          $enumDecodeNullable(
            _$ToolOutputDeliveryEnumMap,
            json['toolOutputDelivery'],
          ) ??
          ToolOutputDelivery.inline,
      backgroundRefresh: json['backgroundRefresh'] as bool? ?? false,
    );

Map<String, dynamic> _$SessionMessagesRequestToJson(
  _SessionMessagesRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'limit': ?instance.limit,
  'before': ?instance.before,
  'attachmentDelivery':
      _$MessageAttachmentDeliveryEnumMap[instance.attachmentDelivery]!,
  'storedOnly': instance.storedOnly,
  'toolOutputDelivery':
      _$ToolOutputDeliveryEnumMap[instance.toolOutputDelivery]!,
  'backgroundRefresh': instance.backgroundRefresh,
};

const _$MessageAttachmentDeliveryEnumMap = {
  MessageAttachmentDelivery.inline: 'inline',
  MessageAttachmentDelivery.storedReference: 'storedReference',
};

const _$ToolOutputDeliveryEnumMap = {
  ToolOutputDelivery.inline: 'inline',
  ToolOutputDelivery.onExpand: 'onExpand',
};

_SessionMessagesThroughRequest _$SessionMessagesThroughRequestFromJson(
  Map json,
) => _SessionMessagesThroughRequest(
  sessionId: json['sessionId'] as String,
  throughSeq: (json['throughSeq'] as num).toInt(),
  before: (json['before'] as num).toInt(),
  attachmentDelivery: $enumDecode(
    _$MessageAttachmentDeliveryEnumMap,
    json['attachmentDelivery'],
  ),
  storedOnly: json['storedOnly'] as bool,
  toolOutputDelivery: $enumDecode(
    _$ToolOutputDeliveryEnumMap,
    json['toolOutputDelivery'],
  ),
);

Map<String, dynamic> _$SessionMessagesThroughRequestToJson(
  _SessionMessagesThroughRequest instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'throughSeq': instance.throughSeq,
  'before': instance.before,
  'attachmentDelivery':
      _$MessageAttachmentDeliveryEnumMap[instance.attachmentDelivery]!,
  'storedOnly': instance.storedOnly,
  'toolOutputDelivery':
      _$ToolOutputDeliveryEnumMap[instance.toolOutputDelivery]!,
};
