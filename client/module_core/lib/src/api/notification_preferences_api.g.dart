// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_preferences_api.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NotificationPreferencesApiRecord _$NotificationPreferencesApiRecordFromJson(
  Map json,
) => _NotificationPreferencesApiRecord(
  deviceId: json['deviceId'] as String,
  notifications: NotificationPreferencesApiNotifications.fromJson(
    Map<String, dynamic>.from(json['notifications'] as Map),
  ),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

_NotificationPreferencesApiNotifications
_$NotificationPreferencesApiNotificationsFromJson(Map json) =>
    _NotificationPreferencesApiNotifications(
      aiInteraction: json['aiInteraction'] as bool,
      connectionStatus: json['connectionStatus'] as bool,
      systemUpdate: json['systemUpdate'] as bool,
      agentRequested: json['agentRequested'] as bool,
      agentUrgent: json['agentUrgent'] as bool,
      inboxThreshold: $enumDecode(
        _$NotificationInboxThresholdEnumMap,
        json['inboxThreshold'],
        unknownValue: NotificationInboxThreshold.unknown,
      ),
    );

const _$NotificationInboxThresholdEnumMap = {
  NotificationInboxThreshold.off: 'off',
  NotificationInboxThreshold.urgent: 'urgent',
  NotificationInboxThreshold.high: 'high',
  NotificationInboxThreshold.normal: 'normal',
  NotificationInboxThreshold.all: 'all',
  NotificationInboxThreshold.unknown: 'unknown',
};
