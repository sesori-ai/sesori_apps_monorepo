// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_data.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NotificationData _$NotificationDataFromJson(Map json) => _NotificationData(
  category: $enumDecode(
    _$NotificationCategoryEnumMap,
    json['category'],
    unknownValue: NotificationCategory.unknown,
  ),
  eventType: $enumDecodeNullable(
    _$NotificationEventTypeEnumMap,
    json['eventType'],
    unknownValue: NotificationEventType.unknown,
  ),
  sessionId: json['sessionId'] as String?,
  projectId: json['projectId'] as String?,
  bridgeId: json['bridgeId'] as String?,
  taskId: json['taskId'] as String?,
  agentId: json['agentId'] as String?,
  inboxItemId: json['inboxItemId'] as String?,
  inboxItemKind: $enumDecodeNullable(
    _$SesoriInboxItemKindEnumMap,
    json['inboxItemKind'],
    unknownValue: SesoriInboxItemKind.unknown,
  ),
  profileId: json['profileId'] as String?,
);

Map<String, dynamic> _$NotificationDataToJson(_NotificationData instance) =>
    <String, dynamic>{
      'category': _$NotificationCategoryEnumMap[instance.category]!,
      'eventType': ?_$NotificationEventTypeEnumMap[instance.eventType],
      'sessionId': ?instance.sessionId,
      'projectId': ?instance.projectId,
      'bridgeId': ?instance.bridgeId,
      'taskId': ?instance.taskId,
      'agentId': ?instance.agentId,
      'inboxItemId': ?instance.inboxItemId,
      'inboxItemKind': ?_$SesoriInboxItemKindEnumMap[instance.inboxItemKind],
      'profileId': ?instance.profileId,
    };

const _$NotificationCategoryEnumMap = {
  NotificationCategory.aiInteraction: 'ai_interaction',
  NotificationCategory.connectionStatus: 'connection_status',
  NotificationCategory.systemUpdate: 'system_update',
  NotificationCategory.sesoriInbox: 'sesori_inbox',
  NotificationCategory.agentRequested: 'agent_requested',
  NotificationCategory.agentUrgent: 'agent_urgent',
  NotificationCategory.unknown: 'unknown',
};

const _$NotificationEventTypeEnumMap = {
  NotificationEventType.questionAsked: 'question_asked',
  NotificationEventType.permissionAsked: 'permission_asked',
  NotificationEventType.installationUpdateAvailable:
      'installation_update_available',
  NotificationEventType.scheduledTaskRunFailed: 'scheduled_task_run_failed',
  NotificationEventType.inboxItem: 'inbox_item',
  NotificationEventType.agentNotification: 'agent_notification',
  NotificationEventType.notificationDismissed: 'notification_dismissed',
  NotificationEventType.unknown: 'unknown',
};

const _$SesoriInboxItemKindEnumMap = {
  SesoriInboxItemKind.page: 'page',
  SesoriInboxItemKind.todo: 'todo',
  SesoriInboxItemKind.unknown: 'unknown',
};
