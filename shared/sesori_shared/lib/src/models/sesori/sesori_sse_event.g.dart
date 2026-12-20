// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_sse_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SesoriServerConnected _$SesoriServerConnectedFromJson(Map json) =>
    SesoriServerConnected($type: json['type'] as String?);

Map<String, dynamic> _$SesoriServerConnectedToJson(
  SesoriServerConnected instance,
) => <String, dynamic>{'type': instance.$type};

SesoriServerHeartbeat _$SesoriServerHeartbeatFromJson(Map json) =>
    SesoriServerHeartbeat($type: json['type'] as String?);

Map<String, dynamic> _$SesoriServerHeartbeatToJson(
  SesoriServerHeartbeat instance,
) => <String, dynamic>{'type': instance.$type};

SesoriServerInstanceDisposed _$SesoriServerInstanceDisposedFromJson(Map json) =>
    SesoriServerInstanceDisposed(
      directory: json['directory'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriServerInstanceDisposedToJson(
  SesoriServerInstanceDisposed instance,
) => <String, dynamic>{
  'directory': ?instance.directory,
  'type': instance.$type,
};

SesoriGlobalDisposed _$SesoriGlobalDisposedFromJson(Map json) =>
    SesoriGlobalDisposed($type: json['type'] as String?);

Map<String, dynamic> _$SesoriGlobalDisposedToJson(
  SesoriGlobalDisposed instance,
) => <String, dynamic>{'type': instance.$type};

SesoriCatalogImportProgress _$SesoriCatalogImportProgressFromJson(Map json) =>
    SesoriCatalogImportProgress(
      progress: CatalogImportProgress.fromJson(
        Map<String, dynamic>.from(json['progress'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriCatalogImportProgressToJson(
  SesoriCatalogImportProgress instance,
) => <String, dynamic>{
  'progress': instance.progress.toJson(),
  'type': instance.$type,
};

SesoriPluginManagementChanged _$SesoriPluginManagementChangedFromJson(
  Map json,
) => SesoriPluginManagementChanged(
  snapshotToken: json['snapshotToken'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriPluginManagementChangedToJson(
  SesoriPluginManagementChanged instance,
) => <String, dynamic>{
  'snapshotToken': instance.snapshotToken,
  'type': instance.$type,
};

SesoriMcpInventoryChanged _$SesoriMcpInventoryChangedFromJson(Map json) =>
    SesoriMcpInventoryChanged(
      pluginId: json['pluginId'] as String,
      scope: McpScope.fromJson(Map<String, dynamic>.from(json['scope'] as Map)),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriMcpInventoryChangedToJson(
  SesoriMcpInventoryChanged instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'scope': instance.scope.toJson(),
  'type': instance.$type,
};

SesoriMcpAuthenticationChanged _$SesoriMcpAuthenticationChangedFromJson(
  Map json,
) => SesoriMcpAuthenticationChanged($type: json['type'] as String?);

Map<String, dynamic> _$SesoriMcpAuthenticationChangedToJson(
  SesoriMcpAuthenticationChanged instance,
) => <String, dynamic>{'type': instance.$type};

SesoriScheduledTasksChanged _$SesoriScheduledTasksChangedFromJson(Map json) =>
    SesoriScheduledTasksChanged($type: json['type'] as String?);

Map<String, dynamic> _$SesoriScheduledTasksChangedToJson(
  SesoriScheduledTasksChanged instance,
) => <String, dynamic>{'type': instance.$type};

SesoriPullRequestWatchesChanged _$SesoriPullRequestWatchesChangedFromJson(
  Map json,
) => SesoriPullRequestWatchesChanged($type: json['type'] as String?);

Map<String, dynamic> _$SesoriPullRequestWatchesChangedToJson(
  SesoriPullRequestWatchesChanged instance,
) => <String, dynamic>{'type': instance.$type};

SesoriWorkListChanged _$SesoriWorkListChangedFromJson(Map json) =>
    SesoriWorkListChanged(
      agentId: json['agentId'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriWorkListChangedToJson(
  SesoriWorkListChanged instance,
) => <String, dynamic>{'agentId': instance.agentId, 'type': instance.$type};

SesoriInboxCounts _$SesoriInboxCountsFromJson(Map json) => SesoriInboxCounts(
  profileId: json['profileId'] as String,
  questions: (json['questions'] as num).toInt(),
  todos: (json['todos'] as num).toInt(),
  unread: (json['unread'] as num?)?.toInt(),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriInboxCountsToJson(SesoriInboxCounts instance) =>
    <String, dynamic>{
      'profileId': instance.profileId,
      'questions': instance.questions,
      'todos': instance.todos,
      'unread': ?instance.unread,
      'type': instance.$type,
    };

SesoriProfilesChanged _$SesoriProfilesChangedFromJson(Map json) =>
    SesoriProfilesChanged($type: json['type'] as String?);

Map<String, dynamic> _$SesoriProfilesChangedToJson(
  SesoriProfilesChanged instance,
) => <String, dynamic>{'type': instance.$type};

SesoriDesktopUpdateChanged _$SesoriDesktopUpdateChangedFromJson(Map json) =>
    SesoriDesktopUpdateChanged(
      offer: DesktopUpdateOffer.fromJson(
        Map<String, dynamic>.from(json['offer'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriDesktopUpdateChangedToJson(
  SesoriDesktopUpdateChanged instance,
) => <String, dynamic>{
  'offer': instance.offer.toJson(),
  'type': instance.$type,
};

SesoriDesktopUpdateRestartStarted _$SesoriDesktopUpdateRestartStartedFromJson(
  Map json,
) => SesoriDesktopUpdateRestartStarted(
  update: DesktopUpdateVersion.fromJson(
    Map<String, dynamic>.from(json['update'] as Map),
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriDesktopUpdateRestartStartedToJson(
  SesoriDesktopUpdateRestartStarted instance,
) => <String, dynamic>{
  'update': instance.update.toJson(),
  'type': instance.$type,
};

SesoriHostUpdateChanged _$SesoriHostUpdateChangedFromJson(Map json) =>
    SesoriHostUpdateChanged(
      status: HostUpdateStatus.fromJson(
        Map<String, dynamic>.from(json['status'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriHostUpdateChangedToJson(
  SesoriHostUpdateChanged instance,
) => <String, dynamic>{
  'status': instance.status.toJson(),
  'type': instance.$type,
};

SesoriPluginInstallProgress _$SesoriPluginInstallProgressFromJson(Map json) =>
    SesoriPluginInstallProgress(
      pluginId: json['pluginId'] as String,
      phase: $enumDecode(
        _$PluginInstallPhaseEnumMap,
        json['phase'],
        unknownValue: PluginInstallPhase.unknown,
      ),
      percent: (json['percent'] as num?)?.toInt(),
      receivedBytes: (json['receivedBytes'] as num?)?.toInt(),
      totalBytes: (json['totalBytes'] as num?)?.toInt(),
      message: json['message'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriPluginInstallProgressToJson(
  SesoriPluginInstallProgress instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'phase': _$PluginInstallPhaseEnumMap[instance.phase]!,
  'percent': ?instance.percent,
  'receivedBytes': ?instance.receivedBytes,
  'totalBytes': ?instance.totalBytes,
  'message': ?instance.message,
  'type': instance.$type,
};

const _$PluginInstallPhaseEnumMap = {
  PluginInstallPhase.downloading: 'downloading',
  PluginInstallPhase.verifying: 'verifying',
  PluginInstallPhase.extracting: 'extracting',
  PluginInstallPhase.finalizing: 'finalizing',
  PluginInstallPhase.completed: 'completed',
  PluginInstallPhase.failed: 'failed',
  PluginInstallPhase.unknown: 'unknown',
};

SesoriWeeklyAllowanceChanged _$SesoriWeeklyAllowanceChangedFromJson(Map json) =>
    SesoriWeeklyAllowanceChanged(
      allowance: WeeklyAllowance.fromJson(
        Map<String, dynamic>.from(json['allowance'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriWeeklyAllowanceChangedToJson(
  SesoriWeeklyAllowanceChanged instance,
) => <String, dynamic>{
  'allowance': instance.allowance.toJson(),
  'type': instance.$type,
};

SesoriPluginAuthenticationProgress _$SesoriPluginAuthenticationProgressFromJson(
  Map json,
) => SesoriPluginAuthenticationProgress(
  pluginId: json['pluginId'] as String,
  progress: PluginAuthenticationProgress.fromJson(
    Map<String, dynamic>.from(json['progress'] as Map),
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriPluginAuthenticationProgressToJson(
  SesoriPluginAuthenticationProgress instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'progress': instance.progress.toJson(),
  'type': instance.$type,
};

SesoriSessionOptionsUpdated _$SesoriSessionOptionsUpdatedFromJson(Map json) =>
    SesoriSessionOptionsUpdated(
      pluginId: json['pluginId'] as String,
      projectId: json['projectId'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionOptionsUpdatedToJson(
  SesoriSessionOptionsUpdated instance,
) => <String, dynamic>{
  'pluginId': instance.pluginId,
  'projectId': ?instance.projectId,
  'type': instance.$type,
};

SesoriSessionCreated _$SesoriSessionCreatedFromJson(Map json) =>
    SesoriSessionCreated(
      info: Session.fromJson(Map<String, dynamic>.from(json['info'] as Map)),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionCreatedToJson(
  SesoriSessionCreated instance,
) => <String, dynamic>{'info': instance.info.toJson(), 'type': instance.$type};

SesoriSessionUpdated _$SesoriSessionUpdatedFromJson(Map json) =>
    SesoriSessionUpdated(
      info: Session.fromJson(Map<String, dynamic>.from(json['info'] as Map)),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionUpdatedToJson(
  SesoriSessionUpdated instance,
) => <String, dynamic>{'info': instance.info.toJson(), 'type': instance.$type};

SesoriSessionDeleted _$SesoriSessionDeletedFromJson(Map json) =>
    SesoriSessionDeleted(
      info: Session.fromJson(Map<String, dynamic>.from(json['info'] as Map)),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionDeletedToJson(
  SesoriSessionDeleted instance,
) => <String, dynamic>{'info': instance.info.toJson(), 'type': instance.$type};

SesoriSessionError _$SesoriSessionErrorFromJson(Map json) => SesoriSessionError(
  sessionID: json['sessionID'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriSessionErrorToJson(SesoriSessionError instance) =>
    <String, dynamic>{'sessionID': ?instance.sessionID, 'type': instance.$type};

SesoriSessionCompacted _$SesoriSessionCompactedFromJson(Map json) =>
    SesoriSessionCompacted(
      sessionID: json['sessionID'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionCompactedToJson(
  SesoriSessionCompacted instance,
) => <String, dynamic>{'sessionID': instance.sessionID, 'type': instance.$type};

SesoriSessionPromptSettled _$SesoriSessionPromptSettledFromJson(Map json) =>
    SesoriSessionPromptSettled(
      sessionID: json['sessionID'] as String,
      promptID: json['promptID'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionPromptSettledToJson(
  SesoriSessionPromptSettled instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'promptID': instance.promptID,
  'type': instance.$type,
};

SesoriSessionPromptDefaultsChanged _$SesoriSessionPromptDefaultsChangedFromJson(
  Map json,
) => SesoriSessionPromptDefaultsChanged(
  sessionID: json['sessionID'] as String,
  promptDefaults: SessionPromptDefaults.fromJson(
    Map<String, dynamic>.from(json['promptDefaults'] as Map),
  ),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriSessionPromptDefaultsChangedToJson(
  SesoriSessionPromptDefaultsChanged instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'promptDefaults': instance.promptDefaults.toJson(),
  'type': instance.$type,
};

SesoriSessionHistoryRefreshed _$SesoriSessionHistoryRefreshedFromJson(
  Map json,
) => SesoriSessionHistoryRefreshed(
  sessionID: json['sessionID'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriSessionHistoryRefreshedToJson(
  SesoriSessionHistoryRefreshed instance,
) => <String, dynamic>{'sessionID': instance.sessionID, 'type': instance.$type};

SesoriSessionStatus _$SesoriSessionStatusFromJson(Map json) =>
    SesoriSessionStatus(
      sessionID: json['sessionID'] as String,
      status: SessionStatus.fromJson(
        Map<String, dynamic>.from(json['status'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionStatusToJson(
  SesoriSessionStatus instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'status': instance.status.toJson(),
  'type': instance.$type,
};

SesoriCommandExecuted _$SesoriCommandExecutedFromJson(Map json) =>
    SesoriCommandExecuted(
      name: json['name'] as String,
      sessionID: json['sessionID'] as String,
      arguments: json['arguments'] as String,
      messageID: json['messageID'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriCommandExecutedToJson(
  SesoriCommandExecuted instance,
) => <String, dynamic>{
  'name': instance.name,
  'sessionID': instance.sessionID,
  'arguments': instance.arguments,
  'messageID': instance.messageID,
  'type': instance.$type,
};

SesoriSessionQueuedPrompts _$SesoriSessionQueuedPromptsFromJson(Map json) =>
    SesoriSessionQueuedPrompts(
      sessionID: json['sessionID'] as String,
      prompts: (json['prompts'] as List<dynamic>)
          .map(
            (e) => QueuedSessionPrompt.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionQueuedPromptsToJson(
  SesoriSessionQueuedPrompts instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'prompts': instance.prompts.map((e) => e.toJson()).toList(),
  'type': instance.$type,
};

SesoriSessionEditsAutoAccepted _$SesoriSessionEditsAutoAcceptedFromJson(
  Map json,
) => SesoriSessionEditsAutoAccepted(
  sessionID: json['sessionID'] as String,
  editsAutoAccepted: json['editsAutoAccepted'] as bool,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriSessionEditsAutoAcceptedToJson(
  SesoriSessionEditsAutoAccepted instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'editsAutoAccepted': instance.editsAutoAccepted,
  'type': instance.$type,
};

SesoriMessageUpdated _$SesoriMessageUpdatedFromJson(Map json) =>
    SesoriMessageUpdated(
      info: Message.fromJson(Map<String, dynamic>.from(json['info'] as Map)),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriMessageUpdatedToJson(
  SesoriMessageUpdated instance,
) => <String, dynamic>{'info': instance.info.toJson(), 'type': instance.$type};

SesoriMessageRemoved _$SesoriMessageRemovedFromJson(Map json) =>
    SesoriMessageRemoved(
      sessionID: json['sessionID'] as String,
      messageID: json['messageID'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriMessageRemovedToJson(
  SesoriMessageRemoved instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'messageID': instance.messageID,
  'type': instance.$type,
};

SesoriMessagePartUpdated _$SesoriMessagePartUpdatedFromJson(Map json) =>
    SesoriMessagePartUpdated(
      part: MessagePart.fromJson(
        Map<String, dynamic>.from(json['part'] as Map),
      ),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriMessagePartUpdatedToJson(
  SesoriMessagePartUpdated instance,
) => <String, dynamic>{'part': instance.part.toJson(), 'type': instance.$type};

SesoriMessagePartDelta _$SesoriMessagePartDeltaFromJson(Map json) =>
    SesoriMessagePartDelta(
      sessionID: json['sessionID'] as String,
      messageID: json['messageID'] as String,
      partID: json['partID'] as String,
      field: json['field'] as String,
      delta: json['delta'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriMessagePartDeltaToJson(
  SesoriMessagePartDelta instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'messageID': instance.messageID,
  'partID': instance.partID,
  'field': instance.field,
  'delta': instance.delta,
  'type': instance.$type,
};

SesoriMessagePartRemoved _$SesoriMessagePartRemovedFromJson(Map json) =>
    SesoriMessagePartRemoved(
      sessionID: json['sessionID'] as String,
      messageID: json['messageID'] as String,
      partID: json['partID'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriMessagePartRemovedToJson(
  SesoriMessagePartRemoved instance,
) => <String, dynamic>{
  'sessionID': instance.sessionID,
  'messageID': instance.messageID,
  'partID': instance.partID,
  'type': instance.$type,
};

SesoriPermissionAsked _$SesoriPermissionAskedFromJson(Map json) =>
    SesoriPermissionAsked(
      requestID: json['requestID'] as String,
      sessionID: json['sessionID'] as String,
      displaySessionId: json['displaySessionId'] as String?,
      tool: json['tool'] as String,
      description: json['description'] as String,
      allowAlways: json['allowAlways'] as bool? ?? true,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriPermissionAskedToJson(
  SesoriPermissionAsked instance,
) => <String, dynamic>{
  'requestID': instance.requestID,
  'sessionID': instance.sessionID,
  'displaySessionId': ?instance.displaySessionId,
  'tool': instance.tool,
  'description': instance.description,
  'allowAlways': instance.allowAlways,
  'type': instance.$type,
};

SesoriPermissionReplied _$SesoriPermissionRepliedFromJson(Map json) =>
    SesoriPermissionReplied(
      requestID: json['requestID'] as String,
      sessionID: json['sessionID'] as String,
      displaySessionId: json['displaySessionId'] as String?,
      reply: json['reply'] as String,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriPermissionRepliedToJson(
  SesoriPermissionReplied instance,
) => <String, dynamic>{
  'requestID': instance.requestID,
  'sessionID': instance.sessionID,
  'displaySessionId': ?instance.displaySessionId,
  'reply': instance.reply,
  'type': instance.$type,
};

SesoriPermissionUpdated _$SesoriPermissionUpdatedFromJson(Map json) =>
    SesoriPermissionUpdated($type: json['type'] as String?);

Map<String, dynamic> _$SesoriPermissionUpdatedToJson(
  SesoriPermissionUpdated instance,
) => <String, dynamic>{'type': instance.$type};

SesoriQuestionAsked _$SesoriQuestionAskedFromJson(Map json) =>
    SesoriQuestionAsked(
      id: json['id'] as String,
      sessionID: json['sessionID'] as String,
      displaySessionId: json['displaySessionId'] as String?,
      questions: (json['questions'] as List<dynamic>)
          .map(
            (e) => QuestionInfo.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      interactionKind:
          $enumDecodeNullable(
            _$QuestionInteractionKindEnumMap,
            json['interactionKind'],
            unknownValue: QuestionInteractionKind.unknown,
          ) ??
          QuestionInteractionKind.question,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriQuestionAskedToJson(
  SesoriQuestionAsked instance,
) => <String, dynamic>{
  'id': instance.id,
  'sessionID': instance.sessionID,
  'displaySessionId': ?instance.displaySessionId,
  'questions': instance.questions.map((e) => e.toJson()).toList(),
  'interactionKind':
      _$QuestionInteractionKindEnumMap[instance.interactionKind]!,
  'type': instance.$type,
};

const _$QuestionInteractionKindEnumMap = {
  QuestionInteractionKind.question: 'question',
  QuestionInteractionKind.form: 'form',
  QuestionInteractionKind.externalAction: 'externalAction',
  QuestionInteractionKind.page: 'page',
  QuestionInteractionKind.unknown: 'unknown',
};

SesoriQuestionReplied _$SesoriQuestionRepliedFromJson(Map json) =>
    SesoriQuestionReplied(
      requestID: json['requestID'] as String,
      sessionID: json['sessionID'] as String,
      displaySessionId: json['displaySessionId'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriQuestionRepliedToJson(
  SesoriQuestionReplied instance,
) => <String, dynamic>{
  'requestID': instance.requestID,
  'sessionID': instance.sessionID,
  'displaySessionId': ?instance.displaySessionId,
  'type': instance.$type,
};

SesoriQuestionRejected _$SesoriQuestionRejectedFromJson(Map json) =>
    SesoriQuestionRejected(
      requestID: json['requestID'] as String,
      sessionID: json['sessionID'] as String,
      displaySessionId: json['displaySessionId'] as String?,
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriQuestionRejectedToJson(
  SesoriQuestionRejected instance,
) => <String, dynamic>{
  'requestID': instance.requestID,
  'sessionID': instance.sessionID,
  'displaySessionId': ?instance.displaySessionId,
  'type': instance.$type,
};

SesoriTodoUpdated _$SesoriTodoUpdatedFromJson(Map json) => SesoriTodoUpdated(
  sessionID: json['sessionID'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriTodoUpdatedToJson(SesoriTodoUpdated instance) =>
    <String, dynamic>{'sessionID': instance.sessionID, 'type': instance.$type};

SesoriProjectsSummary _$SesoriProjectsSummaryFromJson(Map json) =>
    SesoriProjectsSummary(
      projects: (json['projects'] as List<dynamic>)
          .map(
            (e) => ProjectActivitySummary.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriProjectsSummaryToJson(
  SesoriProjectsSummary instance,
) => <String, dynamic>{
  'projects': instance.projects.map((e) => e.toJson()).toList(),
  'type': instance.$type,
};

SesoriProjectUpdated _$SesoriProjectUpdatedFromJson(Map json) =>
    SesoriProjectUpdated(
      projectID: json['projectID'] as String?,
      updatedAt: (json['updatedAt'] as num?)?.toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriProjectUpdatedToJson(
  SesoriProjectUpdated instance,
) => <String, dynamic>{
  'projectID': ?instance.projectID,
  'updatedAt': ?instance.updatedAt,
  'type': instance.$type,
};

SesoriVcsBranchUpdated _$SesoriVcsBranchUpdatedFromJson(Map json) =>
    SesoriVcsBranchUpdated($type: json['type'] as String?);

Map<String, dynamic> _$SesoriVcsBranchUpdatedToJson(
  SesoriVcsBranchUpdated instance,
) => <String, dynamic>{'type': instance.$type};

SesoriSessionUnseenChanged _$SesoriSessionUnseenChangedFromJson(Map json) =>
    SesoriSessionUnseenChanged(
      projectID: json['projectID'] as String,
      sessionId: json['sessionId'] as String,
      unseen: json['unseen'] as bool,
      projectHasUnseenChanges: json['projectHasUnseenChanges'] as bool,
      lastUserActivityAt: (json['lastUserActivityAt'] as num?)?.toInt(),
      $type: json['type'] as String?,
    );

Map<String, dynamic> _$SesoriSessionUnseenChangedToJson(
  SesoriSessionUnseenChanged instance,
) => <String, dynamic>{
  'projectID': instance.projectID,
  'sessionId': instance.sessionId,
  'unseen': instance.unseen,
  'projectHasUnseenChanges': instance.projectHasUnseenChanges,
  'lastUserActivityAt': ?instance.lastUserActivityAt,
  'type': instance.$type,
};

SesoriFileEdited _$SesoriFileEditedFromJson(Map json) => SesoriFileEdited(
  file: json['file'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriFileEditedToJson(SesoriFileEdited instance) =>
    <String, dynamic>{'file': ?instance.file, 'type': instance.$type};

SesoriInstallationUpdateAvailable _$SesoriInstallationUpdateAvailableFromJson(
  Map json,
) => SesoriInstallationUpdateAvailable(
  version: json['version'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriInstallationUpdateAvailableToJson(
  SesoriInstallationUpdateAvailable instance,
) => <String, dynamic>{'version': ?instance.version, 'type': instance.$type};

SesoriTuiToastShow _$SesoriTuiToastShowFromJson(Map json) => SesoriTuiToastShow(
  sessionID: json['sessionID'] as String?,
  title: json['title'] as String?,
  message: json['message'] as String?,
  variant: json['variant'] as String?,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$SesoriTuiToastShowToJson(SesoriTuiToastShow instance) =>
    <String, dynamic>{
      'sessionID': ?instance.sessionID,
      'title': ?instance.title,
      'message': ?instance.message,
      'variant': ?instance.variant,
      'type': instance.$type,
    };
