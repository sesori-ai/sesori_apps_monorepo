// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_notice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SesoriNoticeHarnessSet _$SesoriNoticeHarnessSetFromJson(Map json) => SesoriNoticeHarnessSet(
  pluginId: json['pluginId'] as String,
  harnessName: json['harnessName'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeHarnessSetToJson(
  SesoriNoticeHarnessSet instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'harnessName': instance.harnessName,
  'kind': instance.$type,
};

SesoriNoticeAgentMessage _$SesoriNoticeAgentMessageFromJson(Map json) => SesoriNoticeAgentMessage(
  messageIds: (json['messageIds'] as List<dynamic>).map((e) => e as String).toList(),
  agentId: json['agentId'] as String,
  agentName: json['agentName'] as String,
  direction: $enumDecode(
    _$SesoriMessageDirectionEnumMap,
    json['direction'],
  ),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeAgentMessageToJson(
  SesoriNoticeAgentMessage instance,
) => <String, dynamic>{
  'messageIds': instance.messageIds,
  'agentId': instance.agentId,
  'agentName': instance.agentName,
  'direction': _$SesoriMessageDirectionEnumMap[instance.direction]!,
  'kind': instance.$type,
};

const _$SesoriMessageDirectionEnumMap = {
  SesoriMessageDirection.toAgent: 'toAgent',
  SesoriMessageDirection.toSesori: 'toSesori',
};

SesoriNoticeWorkChanged _$SesoriNoticeWorkChangedFromJson(Map json) => SesoriNoticeWorkChanged(
  agentId: json['agentId'] as String,
  agentName: json['agentName'] as String,
  items: (json['items'] as List<dynamic>)
      .map(
        (e) => SesoriWorkItemRef.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeWorkChangedToJson(
  SesoriNoticeWorkChanged instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'agentName': instance.agentName,
  'items': instance.items.map((e) => e.toJson()).toList(),
  'kind': instance.$type,
};

SesoriNoticeDutyFired _$SesoriNoticeDutyFiredFromJson(Map json) => SesoriNoticeDutyFired(
  dutyName: json['dutyName'] as String,
  itemName: json['itemName'] as String,
  subtaskCount: (json['subtaskCount'] as num).toInt(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeDutyFiredToJson(
  SesoriNoticeDutyFired instance,
) => <String, dynamic>{
  'dutyName': instance.dutyName,
  'itemName': instance.itemName,
  'subtaskCount': instance.subtaskCount,
  'kind': instance.$type,
};

SesoriNoticeDutyOutputAdded _$SesoriNoticeDutyOutputAddedFromJson(Map json) => SesoriNoticeDutyOutputAdded(
  dutyName: json['dutyName'] as String,
  itemName: json['itemName'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeDutyOutputAddedToJson(
  SesoriNoticeDutyOutputAdded instance,
) => <String, dynamic>{
  'dutyName': instance.dutyName,
  'itemName': instance.itemName,
  'kind': instance.$type,
};

SesoriNoticeSkillLearned _$SesoriNoticeSkillLearnedFromJson(Map json) => SesoriNoticeSkillLearned(
  skillId: json['skillId'] as String,
  name: json['name'] as String,
  agentId: json['agentId'] as String,
  agentName: json['agentName'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeSkillLearnedToJson(
  SesoriNoticeSkillLearned instance,
) => <String, dynamic>{
  'skillId': instance.skillId,
  'name': instance.name,
  'agentId': instance.agentId,
  'agentName': instance.agentName,
  'kind': instance.$type,
};

SesoriNoticeReassignDuties _$SesoriNoticeReassignDutiesFromJson(Map json) => SesoriNoticeReassignDuties(
  dutyIds: (json['dutyIds'] as List<dynamic>).map((e) => e as String).toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeReassignDutiesToJson(
  SesoriNoticeReassignDuties instance,
) => <String, dynamic>{'dutyIds': instance.dutyIds, 'kind': instance.$type};

SesoriNoticeDutyScriptFailing _$SesoriNoticeDutyScriptFailingFromJson(
  Map json,
) => SesoriNoticeDutyScriptFailing(
  dutyId: json['dutyId'] as String,
  lastLines: (json['lastLines'] as List<dynamic>).map((e) => e as String).toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeDutyScriptFailingToJson(
  SesoriNoticeDutyScriptFailing instance,
) => <String, dynamic>{
  'dutyId': instance.dutyId,
  'lastLines': instance.lastLines,
  'kind': instance.$type,
};

SesoriNoticeSesoriRestarted _$SesoriNoticeSesoriRestartedFromJson(Map json) => SesoriNoticeSesoriRestarted(
  pluginId: json['pluginId'] as String,
  harnessName: json['harnessName'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeSesoriRestartedToJson(
  SesoriNoticeSesoriRestarted instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'harnessName': instance.harnessName,
  'kind': instance.$type,
};

SesoriNoticeHarnessChanged _$SesoriNoticeHarnessChangedFromJson(Map json) => SesoriNoticeHarnessChanged(
  pluginId: json['pluginId'] as String,
  harnessName: json['harnessName'] as String,
  previousSessionId: json['previousSessionId'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeHarnessChangedToJson(
  SesoriNoticeHarnessChanged instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'harnessName': instance.harnessName,
  'previousSessionId': instance.previousSessionId,
  'kind': instance.$type,
};

SesoriNoticeQuestionGuidance _$SesoriNoticeQuestionGuidanceFromJson(Map json) =>
    SesoriNoticeQuestionGuidance($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriNoticeQuestionGuidanceToJson(
  SesoriNoticeQuestionGuidance instance,
) => <String, dynamic>{'kind': instance.$type};

SesoriNoticeCheckIn _$SesoriNoticeCheckInFromJson(Map json) => SesoriNoticeCheckIn($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriNoticeCheckInToJson(
  SesoriNoticeCheckIn instance,
) => <String, dynamic>{'kind': instance.$type};

SesoriNoticePagesAnswered _$SesoriNoticePagesAnsweredFromJson(
  Map json,
) => SesoriNoticePagesAnswered(
  pageIds: (json['pageIds'] as List<dynamic>).map((e) => e as String).toList(),
  todoIds: (json['todoIds'] as List<dynamic>).map((e) => e as String).toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticePagesAnsweredToJson(
  SesoriNoticePagesAnswered instance,
) => <String, dynamic>{
  'pageIds': instance.pageIds,
  'todoIds': instance.todoIds,
  'kind': instance.$type,
};

SesoriNoticeTodoQuestion _$SesoriNoticeTodoQuestionFromJson(Map json) => SesoriNoticeTodoQuestion(
  todoId: json['todoId'] as String,
  todoTitle: json['todoTitle'] as String,
  question: json['question'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeTodoQuestionToJson(
  SesoriNoticeTodoQuestion instance,
) => <String, dynamic>{
  'todoId': instance.todoId,
  'todoTitle': instance.todoTitle,
  'question': instance.question,
  'kind': instance.$type,
};

SesoriNoticeBridgeRestarted _$SesoriNoticeBridgeRestartedFromJson(Map json) =>
    SesoriNoticeBridgeRestarted($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriNoticeBridgeRestartedToJson(
  SesoriNoticeBridgeRestarted instance,
) => <String, dynamic>{'kind': instance.$type};

SesoriNoticeContinueWork _$SesoriNoticeContinueWorkFromJson(Map json) => SesoriNoticeContinueWork(
  agentId: json['agentId'] as String,
  agentName: json['agentName'] as String,
  items: (json['items'] as List<dynamic>)
      .map(
        (e) => SesoriWorkItemRef.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeContinueWorkToJson(
  SesoriNoticeContinueWork instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'agentName': instance.agentName,
  'items': instance.items.map((e) => e.toJson()).toList(),
  'kind': instance.$type,
};

SesoriNoticeAgentStalled _$SesoriNoticeAgentStalledFromJson(Map json) => SesoriNoticeAgentStalled(
  agentId: json['agentId'] as String,
  agentName: json['agentName'] as String,
  items: (json['items'] as List<dynamic>)
      .map(
        (e) => SesoriWorkItemRef.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeAgentStalledToJson(
  SesoriNoticeAgentStalled instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'agentName': instance.agentName,
  'items': instance.items.map((e) => e.toJson()).toList(),
  'kind': instance.$type,
};

SesoriNoticeFailure _$SesoriNoticeFailureFromJson(Map json) => SesoriNoticeFailure($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriNoticeFailureToJson(
  SesoriNoticeFailure instance,
) => <String, dynamic>{'kind': instance.$type};

SesoriNoticeOneOffTaskEnded _$SesoriNoticeOneOffTaskEndedFromJson(Map json) => SesoriNoticeOneOffTaskEnded(
  sessionId: json['sessionId'] as String,
  projectId: json['projectId'] as String,
  name: json['name'] as String,
  harnessName: json['harnessName'] as String,
  done: json['done'] as bool,
  preview: json['preview'] as String,
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeOneOffTaskEndedToJson(
  SesoriNoticeOneOffTaskEnded instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'projectId': instance.projectId,
  'name': instance.name,
  'harnessName': instance.harnessName,
  'done': instance.done,
  'preview': instance.preview,
  'kind': instance.$type,
};

SesoriNoticeFormsDeclined _$SesoriNoticeFormsDeclinedFromJson(Map json) => SesoriNoticeFormsDeclined(
  forms: (json['forms'] as List<dynamic>)
      .map(
        (e) => SesoriDeclinedForm.fromJson(
          Map<String, dynamic>.from(e as Map),
        ),
      )
      .toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriNoticeFormsDeclinedToJson(
  SesoriNoticeFormsDeclined instance,
) => <String, dynamic>{
  'forms': instance.forms.map((e) => e.toJson()).toList(),
  'kind': instance.$type,
};

SesoriNoticeUnknown _$SesoriNoticeUnknownFromJson(Map json) => SesoriNoticeUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriNoticeUnknownToJson(
  SesoriNoticeUnknown instance,
) => <String, dynamic>{'kind': instance.$type};
