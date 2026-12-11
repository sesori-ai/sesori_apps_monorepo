// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_work_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriWorkList _$SesoriWorkListFromJson(Map json) => _SesoriWorkList(
  items: (json['items'] as List<dynamic>)
      .map((e) => SesoriWorkItem.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
);

Map<String, dynamic> _$SesoriWorkListToJson(_SesoriWorkList instance) =>
    <String, dynamic>{'items': instance.items.map((e) => e.toJson()).toList()};

_SesoriWorkItem _$SesoriWorkItemFromJson(Map json) => _SesoriWorkItem(
  id: json['id'] as String,
  name: json['name'] as String,
  summary: json['summary'] as String?,
  details: json['details'] as String?,
  subtasks: (json['subtasks'] as List<dynamic>)
      .map(
        (e) => SesoriWorkSubtask.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  createdAt: (json['createdAt'] as num).toInt(),
  updatedAt: (json['updatedAt'] as num).toInt(),
  state: SesoriWorkItemState.fromJson(
    Map<String, dynamic>.from(json['state'] as Map),
  ),
);

Map<String, dynamic> _$SesoriWorkItemToJson(_SesoriWorkItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'summary': ?instance.summary,
      'details': ?instance.details,
      'subtasks': instance.subtasks.map((e) => e.toJson()).toList(),
      'createdAt': instance.createdAt,
      'updatedAt': instance.updatedAt,
      'state': instance.state.toJson(),
    };

_SesoriWorkSubtask _$SesoriWorkSubtaskFromJson(Map json) => _SesoriWorkSubtask(
  id: json['id'] as String,
  text: json['text'] as String,
  completedAt: (json['completedAt'] as num?)?.toInt(),
);

Map<String, dynamic> _$SesoriWorkSubtaskToJson(_SesoriWorkSubtask instance) =>
    <String, dynamic>{
      'id': instance.id,
      'text': instance.text,
      'completedAt': ?instance.completedAt,
    };

SesoriWorkItemOpen _$SesoriWorkItemOpenFromJson(Map json) =>
    SesoriWorkItemOpen($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriWorkItemOpenToJson(SesoriWorkItemOpen instance) =>
    <String, dynamic>{'kind': instance.$type};

SesoriWorkItemBlocked _$SesoriWorkItemBlockedFromJson(Map json) =>
    SesoriWorkItemBlocked(
      reason: json['reason'] as String,
      blockedAt: (json['blockedAt'] as num).toInt(),
      until: SesoriWorkUnblock.fromJson(
        Map<String, dynamic>.from(json['until'] as Map),
      ),
      waitsOnSesori: json['waitsOnSesori'] as bool,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriWorkItemBlockedToJson(
  SesoriWorkItemBlocked instance,
) => <String, dynamic>{
  'reason': instance.reason,
  'blockedAt': instance.blockedAt,
  'until': instance.until.toJson(),
  'waitsOnSesori': instance.waitsOnSesori,
  'kind': instance.$type,
};

SesoriWorkItemCompleted _$SesoriWorkItemCompletedFromJson(Map json) =>
    SesoriWorkItemCompleted(
      completedAt: (json['completedAt'] as num).toInt(),
      note: json['note'] as String?,
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriWorkItemCompletedToJson(
  SesoriWorkItemCompleted instance,
) => <String, dynamic>{
  'completedAt': instance.completedAt,
  'note': ?instance.note,
  'kind': instance.$type,
};

SesoriWorkUnblockSesoriDecides _$SesoriWorkUnblockSesoriDecidesFromJson(
  Map json,
) => SesoriWorkUnblockSesoriDecides($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriWorkUnblockSesoriDecidesToJson(
  SesoriWorkUnblockSesoriDecides instance,
) => <String, dynamic>{'kind': instance.$type};

SesoriWorkUnblockLinks _$SesoriWorkUnblockLinksFromJson(Map json) =>
    SesoriWorkUnblockLinks(
      links: (json['links'] as List<dynamic>)
          .map(
            (e) => SesoriWorkLink.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriWorkUnblockLinksToJson(
  SesoriWorkUnblockLinks instance,
) => <String, dynamic>{
  'links': instance.links.map((e) => e.toJson()).toList(),
  'kind': instance.$type,
};

SesoriWorkLinkPullRequest _$SesoriWorkLinkPullRequestFromJson(Map json) =>
    SesoriWorkLinkPullRequest(
      repo: json['repo'] as String,
      number: (json['number'] as num).toInt(),
      resolution: json['resolution'] == null
          ? null
          : SesoriWorkLinkResolution.fromJson(
              Map<String, dynamic>.from(json['resolution'] as Map),
            ),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriWorkLinkPullRequestToJson(
  SesoriWorkLinkPullRequest instance,
) => <String, dynamic>{
  'repo': instance.repo,
  'number': instance.number,
  'resolution': ?instance.resolution?.toJson(),
  'kind': instance.$type,
};

SesoriWorkLinkWorkItem _$SesoriWorkLinkWorkItemFromJson(Map json) =>
    SesoriWorkLinkWorkItem(
      agentId: json['agentId'] as String,
      agentName: json['agentName'] as String?,
      itemId: json['itemId'] as String,
      itemName: json['itemName'] as String,
      resolution: json['resolution'] == null
          ? null
          : SesoriWorkLinkResolution.fromJson(
              Map<String, dynamic>.from(json['resolution'] as Map),
            ),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriWorkLinkWorkItemToJson(
  SesoriWorkLinkWorkItem instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'agentName': ?instance.agentName,
  'itemId': instance.itemId,
  'itemName': instance.itemName,
  'resolution': ?instance.resolution?.toJson(),
  'kind': instance.$type,
};

SesoriWorkLinkTodo _$SesoriWorkLinkTodoFromJson(Map json) => SesoriWorkLinkTodo(
  todoId: json['todoId'] as String,
  title: json['title'] as String,
  resolution: json['resolution'] == null
      ? null
      : SesoriWorkLinkResolution.fromJson(
          Map<String, dynamic>.from(json['resolution'] as Map),
        ),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriWorkLinkTodoToJson(SesoriWorkLinkTodo instance) =>
    <String, dynamic>{
      'todoId': instance.todoId,
      'title': instance.title,
      'resolution': ?instance.resolution?.toJson(),
      'kind': instance.$type,
    };

SesoriWorkLinkQuestionPage _$SesoriWorkLinkQuestionPageFromJson(Map json) =>
    SesoriWorkLinkQuestionPage(
      pageId: json['pageId'] as String,
      title: json['title'] as String,
      resolution: json['resolution'] == null
          ? null
          : SesoriWorkLinkResolution.fromJson(
              Map<String, dynamic>.from(json['resolution'] as Map),
            ),
      $type: json['kind'] as String?,
    );

Map<String, dynamic> _$SesoriWorkLinkQuestionPageToJson(
  SesoriWorkLinkQuestionPage instance,
) => <String, dynamic>{
  'pageId': instance.pageId,
  'title': instance.title,
  'resolution': ?instance.resolution?.toJson(),
  'kind': instance.$type,
};

SesoriWorkLinkTime _$SesoriWorkLinkTimeFromJson(Map json) => SesoriWorkLinkTime(
  at: (json['at'] as num).toInt(),
  resolution: json['resolution'] == null
      ? null
      : SesoriWorkLinkResolution.fromJson(
          Map<String, dynamic>.from(json['resolution'] as Map),
        ),
  $type: json['kind'] as String?,
);

Map<String, dynamic> _$SesoriWorkLinkTimeToJson(SesoriWorkLinkTime instance) =>
    <String, dynamic>{
      'at': instance.at,
      'resolution': ?instance.resolution?.toJson(),
      'kind': instance.$type,
    };

SesoriWorkLinkUnknown _$SesoriWorkLinkUnknownFromJson(Map json) =>
    SesoriWorkLinkUnknown($type: json['kind'] as String?);

Map<String, dynamic> _$SesoriWorkLinkUnknownToJson(
  SesoriWorkLinkUnknown instance,
) => <String, dynamic>{'kind': instance.$type};

_SesoriWorkLinkResolution _$SesoriWorkLinkResolutionFromJson(Map json) =>
    _SesoriWorkLinkResolution(
      outcome: $enumDecode(
        _$SesoriWorkLinkOutcomeEnumMap,
        json['outcome'],
        unknownValue: SesoriWorkLinkOutcome.unknown,
      ),
      resolvedAt: (json['resolvedAt'] as num).toInt(),
      detail: json['detail'] as String?,
    );

Map<String, dynamic> _$SesoriWorkLinkResolutionToJson(
  _SesoriWorkLinkResolution instance,
) => <String, dynamic>{
  'outcome': _$SesoriWorkLinkOutcomeEnumMap[instance.outcome]!,
  'resolvedAt': instance.resolvedAt,
  'detail': ?instance.detail,
};

const _$SesoriWorkLinkOutcomeEnumMap = {
  SesoriWorkLinkOutcome.approved: 'approved',
  SesoriWorkLinkOutcome.merged: 'merged',
  SesoriWorkLinkOutcome.closed: 'closed',
  SesoriWorkLinkOutcome.completed: 'completed',
  SesoriWorkLinkOutcome.deleted: 'deleted',
  SesoriWorkLinkOutcome.done: 'done',
  SesoriWorkLinkOutcome.cantDo: 'cantDo',
  SesoriWorkLinkOutcome.answered: 'answered',
  SesoriWorkLinkOutcome.rejected: 'rejected',
  SesoriWorkLinkOutcome.reached: 'reached',
  SesoriWorkLinkOutcome.unknown: 'unknown',
};

_SesoriWorkItemRef _$SesoriWorkItemRefFromJson(Map json) =>
    _SesoriWorkItemRef(id: json['id'] as String, name: json['name'] as String);

Map<String, dynamic> _$SesoriWorkItemRefToJson(_SesoriWorkItemRef instance) =>
    <String, dynamic>{'id': instance.id, 'name': instance.name};
