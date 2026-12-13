import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

const _deviceId = "123e4567-e89b-42d3-a456-426614174000";
const _userId = "user-a";

final class _RecordingAuthenticatedClient() extends Mock implements AuthenticatedHttpApiClient {
  Object? getJson;
  Object? patchJson;
  ApiError? getError;
  Uri? lastUrl;
  String? lastUserId;
  String? lastBody;

  @override
  Future<ApiResponse<T>> getForUser<T>({
    required Uri url,
    required String userId,
    required T Function(dynamic json) fromJson,
  }) async {
    lastUrl = url;
    lastUserId = userId;
    final error = getError;
    if (error != null) return ApiResponse.error(error);
    return ApiResponse.success(fromJson(getJson));
  }

  @override
  Future<ApiResponse<T>> patchForUser<T>({
    required Uri url,
    required String userId,
    required T Function(dynamic json) fromJson,
    required String body,
  }) async {
    lastUrl = url;
    lastUserId = userId;
    lastBody = body;
    return ApiResponse.success(fromJson(patchJson));
  }
}

void main() {
  late _RecordingAuthenticatedClient client;
  late NotificationPreferencesApi api;

  setUp(() {
    client = _RecordingAuthenticatedClient();
    api = NotificationPreferencesApi(client: client);
  });

  test("GET uses the device settings endpoint, parses all known preferences and ignores retired ones", () async {
    client.getJson = _response(
      preferences: {
        "aiInteraction": false,
        "sessionMessage": true,
        "connectionStatus": false,
        "systemUpdate": true,
        "agentRequested": false,
        "agentUrgent": true,
        "inboxThreshold": "normal",
        "futureCategory": false,
      },
    );

    final record = await api.getPreferences(userId: _userId, deviceId: _deviceId);

    expect(client.lastUrl?.path, "/auth/settings/$_deviceId");
    expect(client.lastUserId, _userId);
    expect(record.deviceId, _deviceId);
    expect(record.notifications.aiInteraction, isFalse);
    expect(record.notifications.connectionStatus, isFalse);
    expect(record.notifications.systemUpdate, isTrue);
    expect(record.notifications.agentRequested, isFalse);
    expect(record.notifications.agentUrgent, isTrue);
    expect(record.notifications.inboxThreshold, NotificationInboxThreshold.normal);
  });

  test("an inbox threshold from a newer server parses as unknown", () {
    final record = NotificationPreferencesApiRecord.fromJson(
      _response(preferences: {..._defaultPreferences, "inboxThreshold": "critical"}),
    );

    expect(record.notifications.inboxThreshold, NotificationInboxThreshold.unknown);
  });

  test("PATCH sends the inbox threshold as its wire value", () async {
    client.patchJson = _response(preferences: {..._defaultPreferences, "inboxThreshold": "all"});

    final record = await api.updatePreference(
      userId: _userId,
      deviceId: _deviceId,
      request: const NotificationPreferencePatchApiRequest.inboxThreshold(threshold: NotificationInboxThreshold.all),
    );

    expect(jsonDecode(client.lastBody ?? fail("no request body")), {
      "notifications": {"inboxThreshold": "all"},
    });
    expect(record.notifications.inboxThreshold, NotificationInboxThreshold.all);
  });

  test("PATCH sends only the changed preference and returns server-confirmed state", () async {
    client.patchJson = _response(
      preferences: {..._defaultPreferences, "connectionStatus": false},
    );

    final record = await api.updatePreference(
      userId: _userId,
      deviceId: _deviceId,
      request: const NotificationPreferencePatchApiRequest.connectionStatus(enabled: false),
    );

    expect(client.lastUrl?.path, "/auth/settings/$_deviceId");
    expect(client.lastUserId, _userId);
    expect(jsonDecode(client.lastBody ?? fail("no request body")), {
      "notifications": {"connectionStatus": false},
    });
    expect(record.notifications.connectionStatus, isFalse);
  });

  test("PATCH names each agent notification toggle by its own key", () {
    expect(const NotificationPreferencePatchApiRequest.agentRequested(enabled: false).toJson(), {
      "notifications": {"agentRequested": false},
    });
    expect(const NotificationPreferencePatchApiRequest.agentUrgent(enabled: true).toJson(), {
      "notifications": {"agentUrgent": true},
    });
  });

  test("response parsing requires every known preference", () {
    expect(
      () => NotificationPreferencesApiRecord.fromJson(
        _response(
          preferences: {
            "aiInteraction": true,
            "connectionStatus": true,
          },
        ),
      ),
      throwsA(anything),
    );
  });

  test("GET propagates authenticated API errors", () async {
    client.getError = ApiError.notAuthenticated();

    await expectLater(
      api.getPreferences(userId: _userId, deviceId: _deviceId),
      throwsA(isA<NotAuthenticatedError>()),
    );
  });
}

const _defaultPreferences = <String, Object>{
  "aiInteraction": true,
  "connectionStatus": true,
  "systemUpdate": true,
  "agentRequested": true,
  "agentUrgent": true,
  "inboxThreshold": "high",
};

Map<String, dynamic> _response({
  String deviceId = _deviceId,
  Map<String, Object> preferences = _defaultPreferences,
}) => {
  "deviceId": deviceId,
  "notifications": preferences,
  "updatedAt": null,
};
