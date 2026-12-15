// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'send_notification_payload.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SendNotificationPayload _$SendNotificationPayloadFromJson(Map json) =>
    _SendNotificationPayload(
      category: $enumDecode(_$NotificationCategoryEnumMap, json['category']),
      title: json['title'] as String,
      body: json['body'] as String,
      collapseKey: json['collapseKey'] as String?,
      data: json['data'] == null
          ? null
          : NotificationData.fromJson(
              Map<String, dynamic>.from(json['data'] as Map),
            ),
      priority: $enumDecodeNullable(
        _$SesoriInboxPriorityEnumMap,
        json['priority'],
      ),
    );

Map<String, dynamic> _$SendNotificationPayloadToJson(
  _SendNotificationPayload instance,
) => <String, dynamic>{
  'category': _$NotificationCategoryEnumMap[instance.category]!,
  'title': instance.title,
  'body': instance.body,
  'collapseKey': ?instance.collapseKey,
  'data': ?instance.data?.toJson(),
  'priority': ?_$SesoriInboxPriorityEnumMap[instance.priority],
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

const _$SesoriInboxPriorityEnumMap = {
  SesoriInboxPriority.urgent: 'urgent',
  SesoriInboxPriority.high: 'high',
  SesoriInboxPriority.normal: 'normal',
  SesoriInboxPriority.whenever: 'whenever',
  SesoriInboxPriority.unknown: 'unknown',
};
