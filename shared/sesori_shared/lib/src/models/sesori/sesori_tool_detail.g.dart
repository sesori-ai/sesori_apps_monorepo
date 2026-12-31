// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_tool_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SesoriToolDetailMessageAgent _$SesoriToolDetailMessageAgentFromJson(Map json) => SesoriToolDetailMessageAgent(
  agentId: json['agentId'] as String,
  agentName: json['agentName'] as String,
  preview: json['preview'] as String,
  workItem: json['workItem'] == null
      ? null
      : SesoriWorkItemRef.fromJson(
          Map<String, dynamic>.from(json['workItem'] as Map),
        ),
  truncated: json['truncated'] as bool? ?? false,
  messageId: json['messageId'] as String?,
  text: json['text'] as String?,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriToolDetailMessageAgentToJson(
  SesoriToolDetailMessageAgent instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'agentName': instance.agentName,
  'preview': instance.preview,
  'workItem': ?instance.workItem?.toJson(),
  'truncated': instance.truncated,
  'messageId': ?instance.messageId,
  'text': ?instance.text,
  'kind': instance.$type,
};

SesoriToolDetailShareSkill _$SesoriToolDetailShareSkillFromJson(Map json) => SesoriToolDetailShareSkill(
  skillId: json['skillId'] as String,
  name: json['name'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriToolDetailShareSkillToJson(
  SesoriToolDetailShareSkill instance,
) => <String, dynamic>{
  'skillId': instance.skillId,
  'name': instance.name,
  'kind': instance.$type,
};

SesoriToolDetailWatchPr _$SesoriToolDetailWatchPrFromJson(Map json) => SesoriToolDetailWatchPr(
  pr: (json['pr'] as num).toInt(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriToolDetailWatchPrToJson(
  SesoriToolDetailWatchPr instance,
) => <String, dynamic>{'pr': instance.pr, 'kind': instance.$type};

SesoriToolDetailFiledQuestionPage _$SesoriToolDetailFiledQuestionPageFromJson(
  Map json,
) => SesoriToolDetailFiledQuestionPage(
  title: json['title'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriToolDetailFiledQuestionPageToJson(
  SesoriToolDetailFiledQuestionPage instance,
) => <String, dynamic>{'title': instance.title, 'kind': instance.$type};

SesoriToolDetailCreatedDuty _$SesoriToolDetailCreatedDutyFromJson(Map json) => SesoriToolDetailCreatedDuty(
  name: json['name'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriToolDetailCreatedDutyToJson(
  SesoriToolDetailCreatedDuty instance,
) => <String, dynamic>{'name': instance.name, 'kind': instance.$type};

SesoriToolDetailStartedOneOffTask _$SesoriToolDetailStartedOneOffTaskFromJson(
  Map json,
) => SesoriToolDetailStartedOneOffTask(
  sessionId: json['sessionId'] as String,
  projectId: json['projectId'] as String,
  name: json['name'] as String,
  harnessName: json['harnessName'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriToolDetailStartedOneOffTaskToJson(
  SesoriToolDetailStartedOneOffTask instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'projectId': instance.projectId,
  'name': instance.name,
  'harnessName': instance.harnessName,
  'kind': instance.$type,
};

SesoriToolDetailUnknown _$SesoriToolDetailUnknownFromJson(Map json) =>
    SesoriToolDetailUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriToolDetailUnknownToJson(
  SesoriToolDetailUnknown instance,
) => <String, dynamic>{'kind': instance.$type};
