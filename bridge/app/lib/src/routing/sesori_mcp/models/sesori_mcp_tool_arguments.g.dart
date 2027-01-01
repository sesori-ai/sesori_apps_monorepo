// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_mcp_tool_arguments.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ListTasksArguments _$ListTasksArgumentsFromJson(Map json) =>
    $checkedCreate('_ListTasksArguments', json, ($checkedConvert) {
      final val = _ListTasksArguments(
        projectId: $checkedConvert('project_id', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'projectId': 'project_id'});

Map<String, dynamic> _$ListTasksArgumentsToJson(_ListTasksArguments instance) => <String, dynamic>{
  'project_id': ?instance.projectId,
};

_GetTaskArguments _$GetTaskArgumentsFromJson(Map json) => $checkedCreate('_GetTaskArguments', json, ($checkedConvert) {
  final val = _GetTaskArguments(
    taskId: $checkedConvert('task_id', (v) => v as String?),
  );
  return val;
}, fieldKeyMap: const {'taskId': 'task_id'});

Map<String, dynamic> _$GetTaskArgumentsToJson(_GetTaskArguments instance) => <String, dynamic>{
  'task_id': ?instance.taskId,
};

_TaskIdArguments _$TaskIdArgumentsFromJson(Map json) => $checkedCreate('_TaskIdArguments', json, ($checkedConvert) {
  final val = _TaskIdArguments(
    taskId: $checkedConvert('task_id', (v) => v as String),
  );
  return val;
}, fieldKeyMap: const {'taskId': 'task_id'});

Map<String, dynamic> _$TaskIdArgumentsToJson(_TaskIdArguments instance) => <String, dynamic>{
  'task_id': instance.taskId,
};

_GetTaskRunTranscriptArguments _$GetTaskRunTranscriptArgumentsFromJson(
  Map json,
) => $checkedCreate('_GetTaskRunTranscriptArguments', json, ($checkedConvert) {
  final val = _GetTaskRunTranscriptArguments(
    taskId: $checkedConvert('task_id', (v) => v as String),
    runId: $checkedConvert('run_id', (v) => v as String),
    page: $checkedConvert('page', (v) => (v as num?)?.toInt()),
  );
  return val;
}, fieldKeyMap: const {'taskId': 'task_id', 'runId': 'run_id'});

Map<String, dynamic> _$GetTaskRunTranscriptArgumentsToJson(
  _GetTaskRunTranscriptArguments instance,
) => <String, dynamic>{
  'task_id': instance.taskId,
  'run_id': instance.runId,
  'page': ?instance.page,
};

_CreateTaskArguments _$CreateTaskArgumentsFromJson(Map json) => $checkedCreate(
  '_CreateTaskArguments',
  json,
  ($checkedConvert) {
    final val = _CreateTaskArguments(
      name: $checkedConvert('name', (v) => v as String),
      prompt: $checkedConvert('prompt', (v) => v as String),
      schedule: $checkedConvert(
        'schedule',
        (v) => TaskSchedule.fromJson(Map<String, dynamic>.from(v as Map)),
      ),
      timeZone: $checkedConvert('time_zone', (v) => v as String),
      projectId: $checkedConvert('project_id', (v) => v as String?),
      missedRunPolicy: $checkedConvert(
        'missed_run_policy',
        (v) => $enumDecodeNullable(_$TaskMissedRunPolicyEnumMap, v) ?? TaskMissedRunPolicy.runWhenBack,
      ),
      runMode: $checkedConvert(
        'run_mode',
        (v) => v == null ? const TaskRunMode.newSession() : TaskRunMode.fromJson(Map<String, dynamic>.from(v as Map)),
      ),
      model: $checkedConvert('model', (v) => v as String?),
      effort: $checkedConvert('effort', (v) => v as String?),
      approvalMode: $checkedConvert(
        'approval_mode',
        (v) => $enumDecodeNullable(_$TaskApprovalModeEnumMap, v) ?? TaskApprovalMode.ask,
      ),
      command: $checkedConvert('command', (v) => v as String?),
    );
    return val;
  },
  fieldKeyMap: const {
    'timeZone': 'time_zone',
    'projectId': 'project_id',
    'missedRunPolicy': 'missed_run_policy',
    'runMode': 'run_mode',
    'approvalMode': 'approval_mode',
  },
);

Map<String, dynamic> _$CreateTaskArgumentsToJson(
  _CreateTaskArguments instance,
) => <String, dynamic>{
  'name': instance.name,
  'prompt': instance.prompt,
  'schedule': instance.schedule.toJson(),
  'time_zone': instance.timeZone,
  'project_id': ?instance.projectId,
  'missed_run_policy': _$TaskMissedRunPolicyEnumMap[instance.missedRunPolicy]!,
  'run_mode': instance.runMode.toJson(),
  'model': ?instance.model,
  'effort': ?instance.effort,
  'approval_mode': _$TaskApprovalModeEnumMap[instance.approvalMode]!,
  'command': ?instance.command,
};

const _$TaskMissedRunPolicyEnumMap = {
  TaskMissedRunPolicy.runWhenBack: 'runWhenBack',
  TaskMissedRunPolicy.waitForNext: 'waitForNext',
  TaskMissedRunPolicy.unknown: 'unknown',
};

const _$TaskApprovalModeEnumMap = {
  TaskApprovalMode.ask: 'ask',
  TaskApprovalMode.approveAll: 'approveAll',
  TaskApprovalMode.unknown: 'unknown',
};

_UpdateTaskArguments _$UpdateTaskArgumentsFromJson(Map json) => $checkedCreate(
  '_UpdateTaskArguments',
  json,
  ($checkedConvert) {
    final val = _UpdateTaskArguments(
      taskId: $checkedConvert('task_id', (v) => v as String),
      name: $checkedConvert('name', (v) => v as String?),
      prompt: $checkedConvert('prompt', (v) => v as String?),
      commandArguments: $checkedConvert(
        'command_arguments',
        (v) => v as String?,
      ),
      schedule: $checkedConvert(
        'schedule',
        (v) => v == null ? null : TaskSchedule.fromJson(Map<String, dynamic>.from(v as Map)),
      ),
      timeZone: $checkedConvert('time_zone', (v) => v as String?),
      missedRunPolicy: $checkedConvert(
        'missed_run_policy',
        (v) => $enumDecodeNullable(_$TaskMissedRunPolicyEnumMap, v),
      ),
      runMode: $checkedConvert(
        'run_mode',
        (v) => v == null ? null : TaskRunMode.fromJson(Map<String, dynamic>.from(v as Map)),
      ),
      model: $checkedConvert('model', (v) => v as String?),
      effort: $checkedConvert('effort', (v) => v as String?),
      approvalMode: $checkedConvert(
        'approval_mode',
        (v) => $enumDecodeNullable(_$TaskApprovalModeEnumMap, v),
      ),
      command: $checkedConvert('command', (v) => v as String?),
      removeCommand: $checkedConvert(
        'remove_command',
        (v) => v as bool? ?? false,
      ),
    );
    return val;
  },
  fieldKeyMap: const {
    'taskId': 'task_id',
    'commandArguments': 'command_arguments',
    'timeZone': 'time_zone',
    'missedRunPolicy': 'missed_run_policy',
    'runMode': 'run_mode',
    'approvalMode': 'approval_mode',
    'removeCommand': 'remove_command',
  },
);

Map<String, dynamic> _$UpdateTaskArgumentsToJson(
  _UpdateTaskArguments instance,
) => <String, dynamic>{
  'task_id': instance.taskId,
  'name': ?instance.name,
  'prompt': ?instance.prompt,
  'command_arguments': ?instance.commandArguments,
  'schedule': ?instance.schedule?.toJson(),
  'time_zone': ?instance.timeZone,
  'missed_run_policy': ?_$TaskMissedRunPolicyEnumMap[instance.missedRunPolicy],
  'run_mode': ?instance.runMode?.toJson(),
  'model': ?instance.model,
  'effort': ?instance.effort,
  'approval_mode': ?_$TaskApprovalModeEnumMap[instance.approvalMode],
  'command': ?instance.command,
  'remove_command': instance.removeCommand,
};

_SendPageArguments _$SendPageArgumentsFromJson(Map json) =>
    $checkedCreate('_SendPageArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['title', 'intro', 'sections']);
      final val = _SendPageArguments(
        title: $checkedConvert('title', (v) => v as String),
        intro: $checkedConvert('intro', (v) => v as String?),
        sections: $checkedConvert(
          'sections',
          (v) => (v as List<dynamic>)
              .map(
                (e) => PageSectionArgument.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
        ),
      );
      return val;
    });

_PageSectionArgument _$PageSectionArgumentFromJson(Map json) =>
    $checkedCreate('_PageSectionArgument', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const ['heading', 'body', 'images', 'questions'],
      );
      final val = _PageSectionArgument(
        heading: $checkedConvert('heading', (v) => v as String?),
        body: $checkedConvert('body', (v) => v as String?),
        images: $checkedConvert(
          'images',
          (v) => (v as List<dynamic>?)
              ?.map(
                (e) => PageImageArgument.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
        ),
        questions: $checkedConvert(
          'questions',
          (v) => (v as List<dynamic>?)
              ?.map(
                (e) => PageQuestionArgument.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
        ),
      );
      return val;
    });

_PageImageArgument _$PageImageArgumentFromJson(Map json) =>
    $checkedCreate('_PageImageArgument', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['path', 'caption']);
      final val = _PageImageArgument(
        path: $checkedConvert('path', (v) => v as String),
        caption: $checkedConvert('caption', (v) => v as String?),
      );
      return val;
    });

_PageQuestionArgument _$PageQuestionArgumentFromJson(Map json) => $checkedCreate(
  '_PageQuestionArgument',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'id',
        'title',
        'body',
        'images',
        'kind',
        'options',
        'required',
        'secret_name',
        'secret_note',
        'secret_form',
        'secret_retention',
      ],
    );
    final val = _PageQuestionArgument(
      id: $checkedConvert('id', (v) => v as String),
      title: $checkedConvert('title', (v) => v as String),
      body: $checkedConvert('body', (v) => v as String?),
      images: $checkedConvert(
        'images',
        (v) => (v as List<dynamic>?)
            ?.map(
              (e) => PageImageArgument.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList(),
      ),
      kind: $checkedConvert(
        'kind',
        (v) => $enumDecode(_$PageQuestionKindArgumentEnumMap, v),
      ),
      options: $checkedConvert(
        'options',
        (v) => (v as List<dynamic>?)
            ?.map(
              (e) => PageOptionArgument.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList(),
      ),
      required: $checkedConvert('required', (v) => v as bool? ?? false),
      secretName: $checkedConvert('secret_name', (v) => v as String?),
      secretNote: $checkedConvert('secret_note', (v) => v as String?),
      secretForm: $checkedConvert(
        'secret_form',
        (v) => $enumDecodeNullable(_$PageSecretFormArgumentEnumMap, v),
      ),
      secretRetention: $checkedConvert(
        'secret_retention',
        (v) => $enumDecodeNullable(_$PageSecretRetentionArgumentEnumMap, v),
      ),
    );
    return val;
  },
  fieldKeyMap: const {
    'secretName': 'secret_name',
    'secretNote': 'secret_note',
    'secretForm': 'secret_form',
    'secretRetention': 'secret_retention',
  },
);

const _$PageQuestionKindArgumentEnumMap = {
  PageQuestionKindArgument.single: 'single',
  PageQuestionKindArgument.multiple: 'multiple',
  PageQuestionKindArgument.text: 'text',
  PageQuestionKindArgument.secret: 'secret',
};

const _$PageSecretFormArgumentEnumMap = {
  PageSecretFormArgument.key: 'key',
  PageSecretFormArgument.usernamePassword: 'username_password',
};

const _$PageSecretRetentionArgumentEnumMap = {
  PageSecretRetentionArgument.ephemeral: 'ephemeral',
  PageSecretRetentionArgument.persistent: 'persistent',
};

_PageOptionArgument _$PageOptionArgumentFromJson(Map json) => $checkedCreate(
  '_PageOptionArgument',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const ['id', 'label', 'description', 'image', 'recommended'],
    );
    final val = _PageOptionArgument(
      id: $checkedConvert('id', (v) => v as String),
      label: $checkedConvert('label', (v) => v as String),
      description: $checkedConvert('description', (v) => v as String?),
      image: $checkedConvert(
        'image',
        (v) => v == null ? null : PageImageArgument.fromJson(Map<String, dynamic>.from(v as Map)),
      ),
      recommended: $checkedConvert('recommended', (v) => v as bool? ?? false),
    );
    return val;
  },
);

_ScheduleWakeUpArguments _$ScheduleWakeUpArgumentsFromJson(Map json) =>
    $checkedCreate('_ScheduleWakeUpArguments', json, ($checkedConvert) {
      final val = _ScheduleWakeUpArguments(
        label: $checkedConvert('label', (v) => v as String),
        prompt: $checkedConvert('prompt', (v) => v as String),
        when: $checkedConvert(
          'when',
          (v) => WakeUpWhenArgument.fromJson(Map<String, dynamic>.from(v as Map)),
        ),
        timeZone: $checkedConvert('time_zone', (v) => v as String?),
        command: $checkedConvert('command', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'timeZone': 'time_zone'});

WakeUpWhenAfterArgument _$WakeUpWhenAfterArgumentFromJson(Map json) => WakeUpWhenAfterArgument(
  minutes: (json['minutes'] as num).toInt(),
  $type: json['kind'] as String?,
);

WakeUpWhenEveryArgument _$WakeUpWhenEveryArgumentFromJson(Map json) => WakeUpWhenEveryArgument(
  minutes: (json['minutes'] as num).toInt(),
  $type: json['kind'] as String?,
);

WakeUpWhenDailyArgument _$WakeUpWhenDailyArgumentFromJson(Map json) => WakeUpWhenDailyArgument(
  time: json['time'] as String,
  $type: json['kind'] as String?,
);

WakeUpWhenWeekdaysArgument _$WakeUpWhenWeekdaysArgumentFromJson(Map json) => WakeUpWhenWeekdaysArgument(
  time: json['time'] as String,
  $type: json['kind'] as String?,
);

WakeUpWhenWeeklyArgument _$WakeUpWhenWeeklyArgumentFromJson(Map json) => WakeUpWhenWeeklyArgument(
  days: (json['days'] as List<dynamic>).map((e) => $enumDecode(_$TaskWeekdayEnumMap, e)).toSet(),
  time: json['time'] as String,
  $type: json['kind'] as String?,
);

const _$TaskWeekdayEnumMap = {
  TaskWeekday.monday: 'monday',
  TaskWeekday.tuesday: 'tuesday',
  TaskWeekday.wednesday: 'wednesday',
  TaskWeekday.thursday: 'thursday',
  TaskWeekday.friday: 'friday',
  TaskWeekday.saturday: 'saturday',
  TaskWeekday.sunday: 'sunday',
};

_CancelWakeUpArguments _$CancelWakeUpArgumentsFromJson(Map json) =>
    $checkedCreate('_CancelWakeUpArguments', json, ($checkedConvert) {
      final val = _CancelWakeUpArguments(
        wakeUpId: $checkedConvert('wakeup_id', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'wakeUpId': 'wakeup_id'});

Map<String, dynamic> _$CancelWakeUpArgumentsToJson(
  _CancelWakeUpArguments instance,
) => <String, dynamic>{'wakeup_id': instance.wakeUpId};

_ListHarnessesArguments _$ListHarnessesArgumentsFromJson(Map json) =>
    $checkedCreate('_ListHarnessesArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['harness']);
      final val = _ListHarnessesArguments(
        harness: $checkedConvert('harness', (v) => v as String?),
      );
      return val;
    });

_CreateAgentArguments _$CreateAgentArgumentsFromJson(Map json) =>
    $checkedCreate('_CreateAgentArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const [
          'name',
          'role',
          'harness',
          'model',
          'effort',
          'folder',
          'label',
          'account',
        ],
      );
      final val = _CreateAgentArguments(
        name: $checkedConvert('name', (v) => v as String),
        role: $checkedConvert('role', (v) => v as String),
        harness: $checkedConvert('harness', (v) => v as String),
        model: $checkedConvert('model', (v) => v as String?),
        effort: $checkedConvert('effort', (v) => v as String?),
        folder: $checkedConvert('folder', (v) => v as String?),
        label: $checkedConvert('label', (v) => v as String?),
        account: $checkedConvert('account', (v) => v as String?),
      );
      return val;
    });

_StartOneOffTaskArguments _$StartOneOffTaskArgumentsFromJson(Map json) =>
    $checkedCreate('_StartOneOffTaskArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const [
          'name',
          'prompt',
          'harness',
          'model',
          'effort',
          'folder',
          'account',
        ],
      );
      final val = _StartOneOffTaskArguments(
        name: $checkedConvert('name', (v) => v as String),
        prompt: $checkedConvert('prompt', (v) => v as String),
        harness: $checkedConvert('harness', (v) => v as String),
        model: $checkedConvert('model', (v) => v as String?),
        effort: $checkedConvert('effort', (v) => v as String?),
        folder: $checkedConvert('folder', (v) => v as String?),
        account: $checkedConvert('account', (v) => v as String?),
      );
      return val;
    });

_SetAgentModelArguments _$SetAgentModelArgumentsFromJson(Map json) => $checkedCreate(
  '_SetAgentModelArguments',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'agent_id',
        'model',
        'effort',
        'harness',
        'account',
        'computer_login',
      ],
    );
    final val = _SetAgentModelArguments(
      agentId: $checkedConvert('agent_id', (v) => v as String),
      model: $checkedConvert('model', (v) => v as String?),
      effort: $checkedConvert('effort', (v) => v as String?),
      harness: $checkedConvert('harness', (v) => v as String?),
      account: $checkedConvert('account', (v) => v as String?),
      computerLogin: $checkedConvert('computer_login', (v) => v as bool?),
    );
    return val;
  },
  fieldKeyMap: const {
    'agentId': 'agent_id',
    'computerLogin': 'computer_login',
  },
);

_ListOutsideSessionsArguments _$ListOutsideSessionsArgumentsFromJson(
  Map json,
) => $checkedCreate('_ListOutsideSessionsArguments', json, ($checkedConvert) {
  $checkKeys(json, allowedKeys: const ['harness', 'folder', 'limit', 'rescan']);
  final val = _ListOutsideSessionsArguments(
    harness: $checkedConvert('harness', (v) => v as String?),
    folder: $checkedConvert('folder', (v) => v as String?),
    limit: $checkedConvert('limit', (v) => (v as num?)?.toInt()),
    rescan: $checkedConvert('rescan', (v) => v as bool?),
  );
  return val;
});

_CreateAgentFromSessionArguments _$CreateAgentFromSessionArgumentsFromJson(
  Map json,
) => $checkedCreate('_CreateAgentFromSessionArguments', json, (
  $checkedConvert,
) {
  $checkKeys(json, allowedKeys: const ['session_id', 'name', 'role', 'label']);
  final val = _CreateAgentFromSessionArguments(
    sessionId: $checkedConvert('session_id', (v) => v as String),
    name: $checkedConvert('name', (v) => v as String),
    role: $checkedConvert('role', (v) => v as String),
    label: $checkedConvert('label', (v) => v as String?),
  );
  return val;
}, fieldKeyMap: const {'sessionId': 'session_id'});

_AgentIdArguments _$AgentIdArgumentsFromJson(Map json) => $checkedCreate('_AgentIdArguments', json, ($checkedConvert) {
  $checkKeys(json, allowedKeys: const ['agent_id']);
  final val = _AgentIdArguments(
    agentId: $checkedConvert('agent_id', (v) => v as String),
  );
  return val;
}, fieldKeyMap: const {'agentId': 'agent_id'});

_UpdateAgentArguments _$UpdateAgentArgumentsFromJson(Map json) =>
    $checkedCreate('_UpdateAgentArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id', 'name', 'label']);
      final val = _UpdateAgentArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String),
        name: $checkedConvert('name', (v) => v as String?),
        label: $checkedConvert('label', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id'});

_CreateWorktreeArguments _$CreateWorktreeArgumentsFromJson(Map json) =>
    $checkedCreate('_CreateWorktreeArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['folder', 'branch', 'base']);
      final val = _CreateWorktreeArguments(
        folder: $checkedConvert('folder', (v) => v as String?),
        branch: $checkedConvert('branch', (v) => v as String),
        base: $checkedConvert('base', (v) => v as String?),
      );
      return val;
    });

_ListWorktreesArguments _$ListWorktreesArgumentsFromJson(Map json) =>
    $checkedCreate('_ListWorktreesArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id']);
      final val = _ListWorktreesArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id'});

_RemoveWorktreeArguments _$RemoveWorktreeArgumentsFromJson(Map json) =>
    $checkedCreate('_RemoveWorktreeArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['path']);
      final val = _RemoveWorktreeArguments(
        path: $checkedConvert('path', (v) => v as String),
      );
      return val;
    });

_MergeAgentArguments _$MergeAgentArgumentsFromJson(Map json) => $checkedCreate(
  '_MergeAgentArguments',
  json,
  ($checkedConvert) {
    $checkKeys(json, allowedKeys: const ['agent_id', 'into_agent_id']);
    final val = _MergeAgentArguments(
      agentId: $checkedConvert('agent_id', (v) => v as String),
      intoAgentId: $checkedConvert('into_agent_id', (v) => v as String),
    );
    return val;
  },
  fieldKeyMap: const {'agentId': 'agent_id', 'intoAgentId': 'into_agent_id'},
);

_MoveAgentArguments _$MoveAgentArgumentsFromJson(Map json) => $checkedCreate(
  '_MoveAgentArguments',
  json,
  ($checkedConvert) {
    $checkKeys(json, allowedKeys: const ['agent_id', 'to_profile_id']);
    final val = _MoveAgentArguments(
      agentId: $checkedConvert('agent_id', (v) => v as String),
      toProfileId: $checkedConvert('to_profile_id', (v) => v as String),
    );
    return val;
  },
  fieldKeyMap: const {'agentId': 'agent_id', 'toProfileId': 'to_profile_id'},
);

_PauseSelfArguments _$PauseSelfArgumentsFromJson(Map json) =>
    $checkedCreate('_PauseSelfArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['reason']);
      final val = _PauseSelfArguments(
        reason: $checkedConvert('reason', (v) => v as String),
      );
      return val;
    });

_PauseAgentArguments _$PauseAgentArgumentsFromJson(Map json) =>
    $checkedCreate('_PauseAgentArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id', 'reason']);
      final val = _PauseAgentArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String),
        reason: $checkedConvert('reason', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id'});

_MessageAgentArguments _$MessageAgentArgumentsFromJson(Map json) =>
    $checkedCreate('_MessageAgentArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['agent_id', 'text', 'work_item']);
      final val = _MessageAgentArguments(
        agentId: $checkedConvert('agent_id', (v) => v as String),
        text: $checkedConvert('text', (v) => v as String),
        workItem: $checkedConvert(
          'work_item',
          (v) => v == null
              ? null
              : MessageWorkItemArgument.fromJson(
                  Map<String, dynamic>.from(v as Map),
                ),
        ),
      );
      return val;
    }, fieldKeyMap: const {'agentId': 'agent_id', 'workItem': 'work_item'});

_MessageWorkItemArgument _$MessageWorkItemArgumentFromJson(Map json) =>
    $checkedCreate('_MessageWorkItemArgument', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const ['name', 'summary', 'details', 'subtasks'],
      );
      final val = _MessageWorkItemArgument(
        name: $checkedConvert('name', (v) => v as String),
        summary: $checkedConvert('summary', (v) => v as String?),
        details: $checkedConvert('details', (v) => v as String?),
        subtasks: $checkedConvert(
          'subtasks',
          (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
        ),
      );
      return val;
    });

_MessageSesoriArguments _$MessageSesoriArgumentsFromJson(Map json) =>
    $checkedCreate('_MessageSesoriArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['text']);
      final val = _MessageSesoriArguments(
        text: $checkedConvert('text', (v) => v as String),
      );
      return val;
    });

_FileQuestionPageArguments _$FileQuestionPageArgumentsFromJson(Map json) =>
    $checkedCreate('_FileQuestionPageArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const [
          'title',
          'intro',
          'sections',
          'priority',
          'for_agent',
          'opening',
        ],
      );
      final val = _FileQuestionPageArguments(
        title: $checkedConvert('title', (v) => v as String),
        intro: $checkedConvert('intro', (v) => v as String?),
        sections: $checkedConvert(
          'sections',
          (v) => (v as List<dynamic>)
              .map(
                (e) => PageSectionArgument.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
        ),
        priority: $checkedConvert(
          'priority',
          (v) => $enumDecodeNullable(_$SesoriInboxPriorityEnumMap, v) ?? SesoriInboxPriority.normal,
        ),
        forAgent: $checkedConvert('for_agent', (v) => v as String?),
        opening: $checkedConvert(
          'opening',
          (v) => $enumDecodeNullable(_$QuestionPageOpeningArgumentEnumMap, v),
        ),
      );
      return val;
    }, fieldKeyMap: const {'forAgent': 'for_agent'});

const _$SesoriInboxPriorityEnumMap = {
  SesoriInboxPriority.urgent: 'urgent',
  SesoriInboxPriority.high: 'high',
  SesoriInboxPriority.normal: 'normal',
  SesoriInboxPriority.whenever: 'whenever',
  SesoriInboxPriority.unknown: 'unknown',
};

const _$QuestionPageOpeningArgumentEnumMap = {
  QuestionPageOpeningArgument.pastSessions: 'past_sessions',
  QuestionPageOpeningArgument.offer: 'offer',
};

_ListQuestionPagesArguments _$ListQuestionPagesArgumentsFromJson(Map json) =>
    $checkedCreate('_ListQuestionPagesArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['status', 'query']);
      final val = _ListQuestionPagesArguments(
        status: $checkedConvert(
          'status',
          (v) =>
              $enumDecodeNullable(_$QuestionPageListStatusArgumentEnumMap, v) ?? QuestionPageListStatusArgument.waiting,
        ),
        query: $checkedConvert('query', (v) => v as String?),
      );
      return val;
    });

const _$QuestionPageListStatusArgumentEnumMap = {
  QuestionPageListStatusArgument.waiting: 'waiting',
  QuestionPageListStatusArgument.settled: 'settled',
  QuestionPageListStatusArgument.all: 'all',
};

_AddToQuestionPageArguments _$AddToQuestionPageArgumentsFromJson(Map json) =>
    $checkedCreate('_AddToQuestionPageArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['page_id', 'sections']);
      final val = _AddToQuestionPageArguments(
        pageId: $checkedConvert('page_id', (v) => v as String),
        sections: $checkedConvert(
          'sections',
          (v) => (v as List<dynamic>)
              .map(
                (e) => PageSectionArgument.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
        ),
      );
      return val;
    }, fieldKeyMap: const {'pageId': 'page_id'});

_UpdateQuestionPageArguments _$UpdateQuestionPageArgumentsFromJson(Map json) =>
    $checkedCreate('_UpdateQuestionPageArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const [
          'page_id',
          'title',
          'intro',
          'sections',
          'what_changed',
        ],
      );
      final val = _UpdateQuestionPageArguments(
        pageId: $checkedConvert('page_id', (v) => v as String),
        title: $checkedConvert('title', (v) => v as String),
        intro: $checkedConvert('intro', (v) => v as String?),
        sections: $checkedConvert(
          'sections',
          (v) => (v as List<dynamic>)
              .map(
                (e) => PageSectionArgument.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
        ),
        whatChanged: $checkedConvert('what_changed', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'pageId': 'page_id', 'whatChanged': 'what_changed'});

_DismissQuestionPageArguments _$DismissQuestionPageArgumentsFromJson(
  Map json,
) => $checkedCreate('_DismissQuestionPageArguments', json, ($checkedConvert) {
  $checkKeys(json, allowedKeys: const ['page_id', 'reason']);
  final val = _DismissQuestionPageArguments(
    pageId: $checkedConvert('page_id', (v) => v as String),
    reason: $checkedConvert('reason', (v) => v as String),
  );
  return val;
}, fieldKeyMap: const {'pageId': 'page_id'});

_FileTodoArguments _$FileTodoArgumentsFromJson(Map json) =>
    $checkedCreate('_FileTodoArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const [
          'title',
          'details',
          'summary',
          'priority',
          'for_agent',
          'mcp_server',
        ],
      );
      final val = _FileTodoArguments(
        title: $checkedConvert('title', (v) => v as String),
        details: $checkedConvert('details', (v) => v as String),
        summary: $checkedConvert('summary', (v) => v as String?),
        priority: $checkedConvert(
          'priority',
          (v) => $enumDecodeNullable(_$SesoriInboxPriorityEnumMap, v) ?? SesoriInboxPriority.normal,
        ),
        forAgent: $checkedConvert('for_agent', (v) => v as String?),
        mcpServer: $checkedConvert('mcp_server', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'forAgent': 'for_agent', 'mcpServer': 'mcp_server'});

_ReportIssueArguments _$ReportIssueArgumentsFromJson(Map json) =>
    $checkedCreate('_ReportIssueArguments', json, ($checkedConvert) {
      $checkKeys(
        json,
        allowedKeys: const ['title', 'description', 'excerpt', 'priority'],
      );
      final val = _ReportIssueArguments(
        title: $checkedConvert('title', (v) => v as String),
        description: $checkedConvert('description', (v) => v as String),
        excerpt: $checkedConvert('excerpt', (v) => v as String?),
        priority: $checkedConvert(
          'priority',
          (v) => $enumDecodeNullable(_$SesoriInboxPriorityEnumMap, v) ?? SesoriInboxPriority.normal,
        ),
      );
      return val;
    });

_NotifyUserArguments _$NotifyUserArgumentsFromJson(Map json) =>
    $checkedCreate('_NotifyUserArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['kind', 'title', 'body', 'reason']);
      final val = _NotifyUserArguments(
        kind: $checkedConvert(
          'kind',
          (v) => $enumDecode(_$SesoriNotificationKindEnumMap, v),
        ),
        title: $checkedConvert('title', (v) => v as String),
        body: $checkedConvert('body', (v) => v as String),
        reason: $checkedConvert('reason', (v) => v as String),
      );
      return val;
    });

const _$SesoriNotificationKindEnumMap = {
  SesoriNotificationKind.requested: 'requested',
  SesoriNotificationKind.urgent: 'urgent',
  SesoriNotificationKind.unknown: 'unknown',
};

_UpdateTodoArguments _$UpdateTodoArgumentsFromJson(Map json) => $checkedCreate(
  '_UpdateTodoArguments',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'todo_id',
        'title',
        'details',
        'append_details',
        'summary',
        'reply',
        'question_revision',
      ],
    );
    final val = _UpdateTodoArguments(
      todoId: $checkedConvert('todo_id', (v) => v as String),
      title: $checkedConvert('title', (v) => v as String?),
      details: $checkedConvert('details', (v) => v as String?),
      appendDetails: $checkedConvert('append_details', (v) => v as String?),
      summary: $checkedConvert('summary', (v) => v as String?),
      reply: $checkedConvert('reply', (v) => v as String?),
      questionRevision: $checkedConvert(
        'question_revision',
        (v) => (v as num?)?.toInt(),
      ),
    );
    return val;
  },
  fieldKeyMap: const {
    'todoId': 'todo_id',
    'appendDetails': 'append_details',
    'questionRevision': 'question_revision',
  },
);

_WithdrawTodoArguments _$WithdrawTodoArgumentsFromJson(Map json) =>
    $checkedCreate('_WithdrawTodoArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['todo_id', 'reason']);
      final val = _WithdrawTodoArguments(
        todoId: $checkedConvert('todo_id', (v) => v as String),
        reason: $checkedConvert('reason', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'todoId': 'todo_id'});

_RunWithSecretArguments _$RunWithSecretArgumentsFromJson(Map json) => $checkedCreate(
  '_RunWithSecretArguments',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'secret_id',
        'command',
        'allow_for_minutes',
        'reason',
      ],
    );
    final val = _RunWithSecretArguments(
      secretId: $checkedConvert('secret_id', (v) => v as String),
      command: $checkedConvert('command', (v) => v as String),
      allowForMinutes: $checkedConvert(
        'allow_for_minutes',
        (v) => (v as num?)?.toInt(),
      ),
      reason: $checkedConvert('reason', (v) => v as String?),
    );
    return val;
  },
  fieldKeyMap: const {
    'secretId': 'secret_id',
    'allowForMinutes': 'allow_for_minutes',
  },
);

_SaveSecretFromCommandArguments _$SaveSecretFromCommandArgumentsFromJson(
  Map json,
) => $checkedCreate('_SaveSecretFromCommandArguments', json, ($checkedConvert) {
  $checkKeys(json, allowedKeys: const ['command', 'name', 'note', 'retention']);
  final val = _SaveSecretFromCommandArguments(
    command: $checkedConvert('command', (v) => v as String),
    name: $checkedConvert('name', (v) => v as String),
    note: $checkedConvert('note', (v) => v as String?),
    retention: $checkedConvert(
      'retention',
      (v) => $enumDecode(_$PageSecretRetentionArgumentEnumMap, v),
    ),
  );
  return val;
});

_UpdateSecretArguments _$UpdateSecretArgumentsFromJson(Map json) =>
    $checkedCreate('_UpdateSecretArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['secret_id', 'name', 'note']);
      final val = _UpdateSecretArguments(
        secretId: $checkedConvert('secret_id', (v) => v as String),
        name: $checkedConvert('name', (v) => v as String?),
        note: $checkedConvert('note', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'secretId': 'secret_id'});

_ForgetSecretArguments _$ForgetSecretArgumentsFromJson(Map json) =>
    $checkedCreate('_ForgetSecretArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['secret_id']);
      final val = _ForgetSecretArguments(
        secretId: $checkedConvert('secret_id', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'secretId': 'secret_id'});

_ListAddedToolsArguments _$ListAddedToolsArgumentsFromJson(Map json) =>
    $checkedCreate('_ListAddedToolsArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['server', 'tool']);
      final val = _ListAddedToolsArguments(
        server: $checkedConvert('server', (v) => v as String?),
        tool: $checkedConvert('tool', (v) => v as String?),
      );
      return val;
    });

_CallAddedToolArguments _$CallAddedToolArgumentsFromJson(Map json) =>
    $checkedCreate('_CallAddedToolArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['server', 'tool', 'arguments']);
      final val = _CallAddedToolArguments(
        server: $checkedConvert('server', (v) => v as String),
        tool: $checkedConvert('tool', (v) => v as String),
        arguments: $checkedConvert(
          'arguments',
          (v) => (v as Map?)?.map((k, e) => MapEntry(k as String, e)),
        ),
      );
      return val;
    });

_RequestAddedServerArguments _$RequestAddedServerArgumentsFromJson(Map json) => $checkedCreate(
  '_RequestAddedServerArguments',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'name',
        'address',
        'sign_in',
        'all_agents',
        'agent_ids',
        'purpose',
        'why',
        'change_address',
      ],
    );
    final val = _RequestAddedServerArguments(
      name: $checkedConvert('name', (v) => v as String),
      address: $checkedConvert('address', (v) => v as String),
      signIn: $checkedConvert(
        'sign_in',
        (v) => $enumDecode(_$AddedServerSignInArgumentEnumMap, v),
      ),
      allAgents: $checkedConvert('all_agents', (v) => v as bool?),
      agentIds: $checkedConvert(
        'agent_ids',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      purpose: $checkedConvert('purpose', (v) => v as String?),
      why: $checkedConvert('why', (v) => v as String),
      changeAddress: $checkedConvert('change_address', (v) => v as bool?),
    );
    return val;
  },
  fieldKeyMap: const {
    'signIn': 'sign_in',
    'allAgents': 'all_agents',
    'agentIds': 'agent_ids',
    'changeAddress': 'change_address',
  },
);

const _$AddedServerSignInArgumentEnumMap = {
  AddedServerSignInArgument.none: 'none',
  AddedServerSignInArgument.key: 'key',
  AddedServerSignInArgument.browser: 'browser',
};

_UpdateAddedServerArguments _$UpdateAddedServerArgumentsFromJson(Map json) => $checkedCreate(
  '_UpdateAddedServerArguments',
  json,
  ($checkedConvert) {
    $checkKeys(
      json,
      allowedKeys: const [
        'server',
        'all_agents',
        'give_to',
        'take_from',
        'purpose',
      ],
    );
    final val = _UpdateAddedServerArguments(
      server: $checkedConvert('server', (v) => v as String),
      allAgents: $checkedConvert('all_agents', (v) => v as bool?),
      giveTo: $checkedConvert(
        'give_to',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      takeFrom: $checkedConvert(
        'take_from',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      purpose: $checkedConvert('purpose', (v) => v as String?),
    );
    return val;
  },
  fieldKeyMap: const {
    'allAgents': 'all_agents',
    'giveTo': 'give_to',
    'takeFrom': 'take_from',
  },
);

_WithdrawSecretRunArguments _$WithdrawSecretRunArgumentsFromJson(Map json) =>
    $checkedCreate('_WithdrawSecretRunArguments', json, ($checkedConvert) {
      $checkKeys(json, allowedKeys: const ['run_id']);
      final val = _WithdrawSecretRunArguments(
        runId: $checkedConvert('run_id', (v) => v as String),
      );
      return val;
    }, fieldKeyMap: const {'runId': 'run_id'});
