import "dart:convert";

import "package:freezed_annotation/freezed_annotation.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonCastMap;

import "../foundation/models/notification_inbox_threshold.dart";

part "notification_preferences_api.freezed.dart";
part "notification_preferences_api.g.dart";

@Freezed(fromJson: true, toJson: false)
sealed class NotificationPreferencesApiRecord with _$NotificationPreferencesApiRecord {
  const factory({
    required String deviceId,
    required NotificationPreferencesApiNotifications notifications,
    required DateTime? updatedAt,
  }) = _NotificationPreferencesApiRecord;

  factory fromJson(Map<String, dynamic> json) => _$NotificationPreferencesApiRecordFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class NotificationPreferencesApiNotifications with _$NotificationPreferencesApiNotifications {
  const factory({
    required bool aiInteraction,
    required bool connectionStatus,
    required bool systemUpdate,
    required bool agentRequested,
    required bool agentUrgent,
    @JsonKey(unknownEnumValue: NotificationInboxThreshold.unknown) required NotificationInboxThreshold inboxThreshold,
  }) = _NotificationPreferencesApiNotifications;

  factory fromJson(Map<String, dynamic> json) => _$NotificationPreferencesApiNotificationsFromJson(json);
}

@Freezed(fromJson: false, toJson: false)
sealed class const NotificationPreferencePatchApiRequest._() with _$NotificationPreferencePatchApiRequest {
  const factory aiInteraction({required bool enabled}) = NotificationPreferencePatchAiInteraction;
  const factory connectionStatus({required bool enabled}) = NotificationPreferencePatchConnectionStatus;
  const factory systemUpdate({required bool enabled}) = NotificationPreferencePatchSystemUpdate;
  const factory agentRequested({required bool enabled}) = NotificationPreferencePatchAgentRequested;
  const factory agentUrgent({required bool enabled}) = NotificationPreferencePatchAgentUrgent;
  const factory inboxThreshold({required NotificationInboxThreshold threshold}) =
      NotificationPreferencePatchInboxThreshold;

  Map<String, Map<String, Object?>> toJson() => {
    "notifications": switch (this) {
      NotificationPreferencePatchAiInteraction(:final enabled) => {"aiInteraction": enabled},
      NotificationPreferencePatchConnectionStatus(:final enabled) => {"connectionStatus": enabled},
      NotificationPreferencePatchSystemUpdate(:final enabled) => {"systemUpdate": enabled},
      NotificationPreferencePatchAgentRequested(:final enabled) => {"agentRequested": enabled},
      NotificationPreferencePatchAgentUrgent(:final enabled) => {"agentUrgent": enabled},
      NotificationPreferencePatchInboxThreshold(:final threshold) => {"inboxThreshold": threshold.wireValue},
    },
  };
}

@lazySingleton
class NotificationPreferencesApi({required final AuthenticatedHttpApiClient _client}) {
  Future<NotificationPreferencesApiRecord> getPreferences({
    required String userId,
    required String deviceId,
  }) async {
    final response = await _client.getForUser<NotificationPreferencesApiRecord>(
      url: _settingsUrl(deviceId: deviceId),
      userId: userId,
      fromJson: (dynamic json) => NotificationPreferencesApiRecord.fromJson(jsonCastMap(json)),
    );
    return _dataOrThrow(response: response);
  }

  Future<NotificationPreferencesApiRecord> updatePreference({
    required String userId,
    required String deviceId,
    required NotificationPreferencePatchApiRequest request,
  }) async {
    final response = await _client.patchForUser<NotificationPreferencesApiRecord>(
      url: _settingsUrl(deviceId: deviceId),
      userId: userId,
      fromJson: (dynamic json) => NotificationPreferencesApiRecord.fromJson(jsonCastMap(json)),
      body: jsonEncode(request.toJson()),
    );
    return _dataOrThrow(response: response);
  }

  Uri _settingsUrl({required String deviceId}) => Uri.parse("$authBaseUrl/auth/settings/$deviceId");

  NotificationPreferencesApiRecord _dataOrThrow({
    required ApiResponse<NotificationPreferencesApiRecord> response,
  }) => switch (response) {
    SuccessResponse(:final data) => data,
    ErrorResponse(:final error) => throw error,
  };
}
