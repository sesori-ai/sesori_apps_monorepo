// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'work_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WorkItem _$WorkItemFromJson(Map json) => _WorkItem(
  id: json['id'] as String,
  name: json['name'] as String,
  summary: json['summary'] as String?,
  details: json['details'] as String?,
  subtasks: (json['subtasks'] as List<dynamic>)
      .map((e) => WorkSubtask.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  state: WorkItemState.fromJson(
    Map<String, dynamic>.from(json['state'] as Map),
  ),
  dutyId: json['dutyId'] as String?,
  outputAddedAt: json['outputAddedAt'] == null
      ? null
      : DateTime.parse(json['outputAddedAt'] as String),
  lastReadAt: json['lastReadAt'] == null
      ? null
      : DateTime.parse(json['lastReadAt'] as String),
);

Map<String, dynamic> _$WorkItemToJson(_WorkItem instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'summary': ?instance.summary,
  'details': ?instance.details,
  'subtasks': instance.subtasks.map((e) => e.toJson()).toList(),
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'state': instance.state.toJson(),
  'dutyId': ?instance.dutyId,
  'outputAddedAt': ?instance.outputAddedAt?.toIso8601String(),
  'lastReadAt': ?instance.lastReadAt?.toIso8601String(),
};

WorkItemOpen _$WorkItemOpenFromJson(Map json) => WorkItemOpen(
  waitedOn:
      (json['waitedOn'] as List<dynamic>?)
          ?.map((e) => WorkLink.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList() ??
      const <WorkLink>[],
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$WorkItemOpenToJson(WorkItemOpen instance) =>
    <String, dynamic>{
      'waitedOn': instance.waitedOn.map((e) => e.toJson()).toList(),
      'kind': instance.$type,
    };

WorkItemBlocked _$WorkItemBlockedFromJson(Map json) => WorkItemBlocked(
  block: WorkBlock.fromJson(Map<String, dynamic>.from(json['block'] as Map)),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$WorkItemBlockedToJson(WorkItemBlocked instance) =>
    <String, dynamic>{'block': instance.block.toJson(), 'kind': instance.$type};

WorkItemCompleted _$WorkItemCompletedFromJson(Map json) => WorkItemCompleted(
  completion: WorkCompletion.fromJson(
    Map<String, dynamic>.from(json['completion'] as Map),
  ),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$WorkItemCompletedToJson(WorkItemCompleted instance) =>
    <String, dynamic>{
      'completion': instance.completion.toJson(),
      'kind': instance.$type,
    };

_WorkSubtask _$WorkSubtaskFromJson(Map json) => _WorkSubtask(
  id: json['id'] as String,
  text: json['text'] as String,
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
);

Map<String, dynamic> _$WorkSubtaskToJson(_WorkSubtask instance) =>
    <String, dynamic>{
      'id': instance.id,
      'text': instance.text,
      'completedAt': ?instance.completedAt?.toIso8601String(),
    };

_WorkCompletion _$WorkCompletionFromJson(Map json) => _WorkCompletion(
  completedAt: DateTime.parse(json['completedAt'] as String),
  note: json['note'] as String?,
);

Map<String, dynamic> _$WorkCompletionToJson(_WorkCompletion instance) =>
    <String, dynamic>{
      'completedAt': instance.completedAt.toIso8601String(),
      'note': ?instance.note,
    };

_WorkBlock _$WorkBlockFromJson(Map json) => _WorkBlock(
  reason: json['reason'] as String,
  blockedAt: DateTime.parse(json['blockedAt'] as String),
  until: WorkUnblock.fromJson(Map<String, dynamic>.from(json['until'] as Map)),
);

Map<String, dynamic> _$WorkBlockToJson(_WorkBlock instance) =>
    <String, dynamic>{
      'reason': instance.reason,
      'blockedAt': instance.blockedAt.toIso8601String(),
      'until': instance.until.toJson(),
    };

WorkUnblockSesoriDecides _$WorkUnblockSesoriDecidesFromJson(Map json) =>
    WorkUnblockSesoriDecides($type: json['kind'] as String?);

Map<String, dynamic> _$WorkUnblockSesoriDecidesToJson(
  WorkUnblockSesoriDecides instance,
) => <String, dynamic>{'kind': instance.$type};

WorkUnblockLinks _$WorkUnblockLinksFromJson(Map json) => WorkUnblockLinks(
  links: (json['links'] as List<dynamic>)
      .map((e) => WorkLink.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$WorkUnblockLinksToJson(WorkUnblockLinks instance) =>
    <String, dynamic>{
      'links': instance.links.map((e) => e.toJson()).toList(),
      'kind': instance.$type,
    };

WorkLinkPullRequest _$WorkLinkPullRequestFromJson(Map json) =>
    WorkLinkPullRequest(
      repo: json['repo'] as String,
      number: (json['number'] as num).toInt(),
      resolution: json['resolution'] == null
          ? null
          : WorkLinkResolution.fromJson(
              Map<String, dynamic>.from(json['resolution'] as Map),
            ),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$WorkLinkPullRequestToJson(
  WorkLinkPullRequest instance,
) => <String, dynamic>{
  'repo': instance.repo,
  'number': instance.number,
  'resolution': ?instance.resolution?.toJson(),
  'kind': instance.$type,
};

WorkLinkWorkItem _$WorkLinkWorkItemFromJson(Map json) => WorkLinkWorkItem(
  agentId: json['agentId'] as String,
  itemId: json['itemId'] as String,
  itemName: json['itemName'] as String,
  resolution: json['resolution'] == null
      ? null
      : WorkLinkResolution.fromJson(
          Map<String, dynamic>.from(json['resolution'] as Map),
        ),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$WorkLinkWorkItemToJson(WorkLinkWorkItem instance) =>
    <String, dynamic>{
      'agentId': instance.agentId,
      'itemId': instance.itemId,
      'itemName': instance.itemName,
      'resolution': ?instance.resolution?.toJson(),
      'kind': instance.$type,
    };

WorkLinkTodo _$WorkLinkTodoFromJson(Map json) => WorkLinkTodo(
  todoId: json['todoId'] as String,
  title: json['title'] as String,
  resolution: json['resolution'] == null
      ? null
      : WorkLinkResolution.fromJson(
          Map<String, dynamic>.from(json['resolution'] as Map),
        ),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$WorkLinkTodoToJson(WorkLinkTodo instance) =>
    <String, dynamic>{
      'todoId': instance.todoId,
      'title': instance.title,
      'resolution': ?instance.resolution?.toJson(),
      'kind': instance.$type,
    };

WorkLinkQuestionPage _$WorkLinkQuestionPageFromJson(Map json) =>
    WorkLinkQuestionPage(
      pageId: json['pageId'] as String,
      title: json['title'] as String,
      resolution: json['resolution'] == null
          ? null
          : WorkLinkResolution.fromJson(
              Map<String, dynamic>.from(json['resolution'] as Map),
            ),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$WorkLinkQuestionPageToJson(
  WorkLinkQuestionPage instance,
) => <String, dynamic>{
  'pageId': instance.pageId,
  'title': instance.title,
  'resolution': ?instance.resolution?.toJson(),
  'kind': instance.$type,
};

WorkLinkTime _$WorkLinkTimeFromJson(Map json) => WorkLinkTime(
  at: DateTime.parse(json['at'] as String),
  resolution: json['resolution'] == null
      ? null
      : WorkLinkResolution.fromJson(
          Map<String, dynamic>.from(json['resolution'] as Map),
        ),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$WorkLinkTimeToJson(WorkLinkTime instance) =>
    <String, dynamic>{
      'at': instance.at.toIso8601String(),
      'resolution': ?instance.resolution?.toJson(),
      'kind': instance.$type,
    };

_WorkLinkResolution _$WorkLinkResolutionFromJson(Map json) =>
    _WorkLinkResolution(
      outcome: $enumDecode(_$WorkLinkOutcomeEnumMap, json['outcome']),
      resolvedAt: DateTime.parse(json['resolvedAt'] as String),
      detail: json['detail'] as String?,
    );

Map<String, dynamic> _$WorkLinkResolutionToJson(_WorkLinkResolution instance) =>
    <String, dynamic>{
      'outcome': _$WorkLinkOutcomeEnumMap[instance.outcome]!,
      'resolvedAt': instance.resolvedAt.toIso8601String(),
      'detail': ?instance.detail,
    };

const _$WorkLinkOutcomeEnumMap = {
  WorkLinkOutcome.approved: 'approved',
  WorkLinkOutcome.merged: 'merged',
  WorkLinkOutcome.closed: 'closed',
  WorkLinkOutcome.completed: 'completed',
  WorkLinkOutcome.deleted: 'deleted',
  WorkLinkOutcome.done: 'done',
  WorkLinkOutcome.cantDo: 'cantDo',
  WorkLinkOutcome.answered: 'answered',
  WorkLinkOutcome.rejected: 'rejected',
  WorkLinkOutcome.reached: 'reached',
};

_WorkChange _$WorkChangeFromJson(Map json) => _WorkChange(
  id: json['id'] as String,
  itemId: json['itemId'] as String,
  itemName: json['itemName'] as String,
  text: json['text'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  waitEnded: json['waitEnded'] as bool? ?? false,
);

Map<String, dynamic> _$WorkChangeToJson(_WorkChange instance) =>
    <String, dynamic>{
      'id': instance.id,
      'itemId': instance.itemId,
      'itemName': instance.itemName,
      'text': instance.text,
      'createdAt': instance.createdAt.toIso8601String(),
      'waitEnded': instance.waitEnded,
    };
