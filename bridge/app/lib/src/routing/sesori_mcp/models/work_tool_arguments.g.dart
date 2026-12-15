// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'work_tool_arguments.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ListWorkArguments _$ListWorkArgumentsFromJson(Map json) => $checkedCreate(
  '_ListWorkArguments',
  json,
  ($checkedConvert) {
    $checkKeys(json, allowedKeys: const ['agent_id', 'include_completed']);
    final val = _ListWorkArguments(
      agentId: $checkedConvert('agent_id', (v) => v as String?),
      includeCompleted: $checkedConvert(
        'include_completed',
        (v) => v as bool? ?? false,
      ),
    );
    return val;
  },
  fieldKeyMap: const {
    'agentId': 'agent_id',
    'includeCompleted': 'include_completed',
  },
);

_WorkItemArguments _$WorkItemArgumentsFromJson(Map json) =>
    $checkedCreate('_WorkItemArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id', 'item_id']);
      final val = _WorkItemArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String?),
        itemId: $checkedConvert('item_id', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id', 'itemId': 'item_id'});

_AddWorkItemArguments _$AddWorkItemArgumentsFromJson(Map json) =>
    $checkedCreate('_AddWorkItemArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const [
          'agent_id',
          'name',
          'summary',
          'details',
          'subtasks',
        ],
      );
      final val = _AddWorkItemArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String?),
        name: $checkedConvert('name', (v) => v as String),
        summary: $checkedConvert('summary', (v) => v as String?),
        details: $checkedConvert('details', (v) => v as String?),
        subtasks: $checkedConvert(
          'subtasks',
          (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
        ),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id'});

_UpdateWorkItemArguments _$UpdateWorkItemArgumentsFromJson(Map json) =>
    $checkedCreate('_UpdateWorkItemArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const [
          'agent_id',
          'item_id',
          'name',
          'summary',
          'details',
        ],
      );
      final val = _UpdateWorkItemArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String?),
        itemId: $checkedConvert('item_id', (v) => v as String),
        name: $checkedConvert('name', (v) => v as String?),
        summary: $checkedConvert('summary', (v) => v as String?),
        details: $checkedConvert('details', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id', 'itemId': 'item_id'});

_CompleteWorkItemArguments _$CompleteWorkItemArgumentsFromJson(Map json) =>
    $checkedCreate('_CompleteWorkItemArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id', 'item_id', 'note']);
      final val = _CompleteWorkItemArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String?),
        itemId: $checkedConvert('item_id', (v) => v as String),
        note: $checkedConvert('note', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id', 'itemId': 'item_id'});

_AddSubtaskArguments _$AddSubtaskArgumentsFromJson(Map json) =>
    $checkedCreate('_AddSubtaskArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id', 'item_id', 'text']);
      final val = _AddSubtaskArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String?),
        itemId: $checkedConvert('item_id', (v) => v as String),
        text: $checkedConvert('text', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id', 'itemId': 'item_id'});

_SubtaskArguments _$SubtaskArgumentsFromJson(Map json) => $checkedCreate(
  '_SubtaskArguments',
  json,
  ($checkedConvert) {
    $checkKeys(json, allowedKeys: const ['agent_id', 'item_id', 'subtask_id']);
    final val = _SubtaskArguments(
      agentId: $checkedConvert('agent_id', (v) => v as String?),
      itemId: $checkedConvert('item_id', (v) => v as String),
      subtaskId: $checkedConvert('subtask_id', (v) => v as String),
    );
    return val;
  },
  fieldKeyMap: const {
    'agentId': 'agent_id',
    'itemId': 'item_id',
    'subtaskId': 'subtask_id',
  },
);

_UpdateSubtaskArguments _$UpdateSubtaskArgumentsFromJson(Map json) =>
    $checkedCreate(
      '_UpdateSubtaskArguments',
      json,
      ($checkedConvert) {
        $checkKeys(
          json,
          allowedKeys: const ['agent_id', 'item_id', 'subtask_id', 'text'],
        );
        final val = _UpdateSubtaskArguments(
          agentId: $checkedConvert('agent_id', (v) => v as String?),
          itemId: $checkedConvert('item_id', (v) => v as String),
          subtaskId: $checkedConvert('subtask_id', (v) => v as String),
          text: $checkedConvert('text', (v) => v as String),
        );
        return val;
      },
      fieldKeyMap: const {
        'agentId': 'agent_id',
        'itemId': 'item_id',
        'subtaskId': 'subtask_id',
      },
    );

_BlockWorkItemArguments _$BlockWorkItemArgumentsFromJson(Map json) =>
    $checkedCreate(
      '_BlockWorkItemArguments',
      json,
      ($checkedConvert) {
        $checkKeys(
          json,
          allowedKeys: const ['agent_id', 'item_id', 'reason', 'waiting_on'],
        );
        final val = _BlockWorkItemArguments(
          agentId: $checkedConvert('agent_id', (v) => v as String?),
          itemId: $checkedConvert('item_id', (v) => v as String),
          reason: $checkedConvert('reason', (v) => v as String),
          waitingOn: $checkedConvert(
            'waiting_on',
            (v) => (v as List<dynamic>?)
                ?.map(
                  (e) => WorkLinkArgument.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList(),
          ),
        );
        return val;
      },
      fieldKeyMap: const {
        'agentId': 'agent_id',
        'itemId': 'item_id',
        'waitingOn': 'waiting_on',
      },
    );

WorkItemLinkArgument _$WorkItemLinkArgumentFromJson(Map json) =>
    WorkItemLinkArgument(
      agentId: json['agent_id'] as String?,
      itemId: json['item_id'] as String,
      $type: json['kind'] as String?,
    );

TodoLinkArgument _$TodoLinkArgumentFromJson(Map json) => TodoLinkArgument(
  todoId: json['todo_id'] as String,
  $type: json['kind'] as String?,
);

QuestionPageLinkArgument _$QuestionPageLinkArgumentFromJson(Map json) =>
    QuestionPageLinkArgument(
      pageId: json['page_id'] as String,
      $type: json['kind'] as String?,
    );

TimeLinkArgument _$TimeLinkArgumentFromJson(Map json) =>
    TimeLinkArgument(at: json['at'] as String, $type: json['kind'] as String?);

PullRequestLinkArgument _$PullRequestLinkArgumentFromJson(Map json) =>
    PullRequestLinkArgument(
      pr: json['pr'] as String,
      $type: json['kind'] as String?,
    );

_UnblockWorkItemArguments _$UnblockWorkItemArgumentsFromJson(Map json) =>
    $checkedCreate('_UnblockWorkItemArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id', 'item_id', 'note']);
      final val = _UnblockWorkItemArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String?),
        itemId: $checkedConvert('item_id', (v) => v as String),
        note: $checkedConvert('note', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id', 'itemId': 'item_id'});
