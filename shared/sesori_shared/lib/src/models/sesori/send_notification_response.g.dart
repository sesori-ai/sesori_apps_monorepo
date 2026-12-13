// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'send_notification_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SendNotificationResponse _$SendNotificationResponseFromJson(Map json) =>
    _SendNotificationResponse(
      devicesNotified: (json['devicesNotified'] as num).toInt(),
      outcome: $enumDecode(
        _$NotificationSendOutcomeEnumMap,
        json['outcome'],
        unknownValue: NotificationSendOutcome.unknown,
      ),
    );

Map<String, dynamic> _$SendNotificationResponseToJson(
  _SendNotificationResponse instance,
) => <String, dynamic>{
  'devicesNotified': instance.devicesNotified,
  'outcome': _$NotificationSendOutcomeEnumMap[instance.outcome]!,
};

const _$NotificationSendOutcomeEnumMap = {
  NotificationSendOutcome.sent: 'sent',
  NotificationSendOutcome.noDevice: 'no_device',
  NotificationSendOutcome.turnedOff: 'turned_off',
  NotificationSendOutcome.pushError: 'push_error',
  NotificationSendOutcome.permissionDenied: 'permission_denied',
  NotificationSendOutcome.inactiveDevices: 'inactive_devices',
  NotificationSendOutcome.unknown: 'unknown',
};
