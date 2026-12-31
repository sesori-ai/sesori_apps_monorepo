import "dart:async";
import "dart:convert";

import "package:flutter/foundation.dart" show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import "package:flutter_local_notifications/flutter_local_notifications.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Desktop-shell implementation of the shared local-notification seam.
@LazySingleton(as: LocalNotificationClient)
class DesktopLocalNotificationClient({required final FlutterLocalNotificationsPlugin plugin})
    implements LocalNotificationClient {
  final FlutterLocalNotificationsPlugin _plugin = plugin;
  final StreamController<NotificationOpenRequest> _notificationOpenedController =
      StreamController<NotificationOpenRequest>.broadcast();

  NotificationOpenRequest? _initialNotificationOpen;
  Future<void>? _initialization;
  bool _initialNotificationOpenConsumed = false;
  bool _initialized = false;

  static const WindowsInitializationSettings _windowsInitializationSettings = WindowsInitializationSettings(
    appName: "Sesori",
    appUserModelId: "com.sesori.desktop",
    guid: "a89e49d2-6318-49df-9147-f46c003d2b56",
  );

  @override
  Stream<NotificationOpenRequest> get notificationOpenedStream => _notificationOpenedController.stream;

  @override
  Future<void> initialize() {
    if (_initialized) {
      return Future<void>.value();
    }
    final existing = _initialization;
    if (existing != null) {
      return existing;
    }
    final operation = _initialize();
    _initialization = operation;
    return operation.whenComplete(() {
      if (identical(_initialization, operation)) {
        _initialization = null;
      }
    });
  }

  Future<void> _initialize() async {
    // The Linux implementation does not expose application-launch details.
    // Notification clicks still arrive through the initialized response stream.
    final launchDetails = defaultTargetPlatform == TargetPlatform.linux
        ? null
        : await _plugin.getNotificationAppLaunchDetails();
    _initialNotificationOpen = _notificationOpenFromPayload(
      payload: launchDetails?.didNotificationLaunchApp ?? false ? launchDetails?.notificationResponse?.payload : null,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        macOS: DarwinInitializationSettings(),
        linux: LinuxInitializationSettings(defaultActionName: "Open Sesori"),
        windows: _windowsInitializationSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );
    _initialized = true;
  }

  @override
  Future<NotificationOpenRequest?> getInitialNotificationOpen() async {
    if (_initialNotificationOpenConsumed) {
      return null;
    }
    _initialNotificationOpenConsumed = true;
    return _initialNotificationOpen;
  }

  @visibleForTesting
  void handleNotificationResponseForTesting({required NotificationResponse response}) {
    _onNotificationResponse(response);
  }

  @visibleForTesting
  NotificationOpenRequest? notificationOpenFromPayloadForTesting({required String? payload}) {
    return _notificationOpenFromPayload(payload: payload);
  }

  NotificationOpenRequest? _notificationOpenFromPayload({required String? payload}) {
    if (payload == null || payload.isEmpty) {
      return null;
    }
    try {
      final tapEvent = LocalNotificationPayload.fromJson(jsonDecodeMap(payload));
      final target = NotificationOpenTarget.of(
        projectId: tapEvent.projectId,
        sessionId: tapEvent.sessionId,
        sessionTitle: tapEvent.sessionTitle,
        inboxItem: NotificationOpenTarget.inboxItemOf(
          itemId: tapEvent.inboxItemId,
          kind: tapEvent.inboxItemKind,
          profileId: tapEvent.profileId,
        ),
        agentId: tapEvent.agentId,
      );
      final accountId = tapEvent.accountId;
      if (accountId == null) {
        return null;
      }
      return NotificationOpenRequest(target: target, accountId: accountId, bridgeId: tapEvent.bridgeId);
    } on Object catch (error, stackTrace) {
      logw("Failed to parse desktop local-notification payload", error, stackTrace);
      return null;
    }
  }

  void _onNotificationResponse(NotificationResponse response) {
    final openRequest = _notificationOpenFromPayload(payload: response.payload);
    if (openRequest != null && !_notificationOpenedController.isClosed) {
      _notificationOpenedController.add(openRequest);
    }
  }

  @override
  Future<void> show({
    required String title,
    required String body,
    required NotificationCategory category,
    required String? sessionId,
    required String? projectId,
    required String? sessionTitle,
    required String? accountId,
    required String? bridgeId,
    required String? agentId,
    required NotificationOpenInboxItem? inboxItem,
    required int? notificationId,
  }) async {
    final id = sessionId == null
        ? DateTime.now().millisecondsSinceEpoch.remainder(2147483647)
        : sessionNotificationId(sessionId: sessionId);
    final payload = jsonEncode(
      LocalNotificationPayload(
        sessionId: sessionId,
        projectId: projectId,
        sessionTitle: sessionTitle,
        accountId: accountId,
        bridgeId: bridgeId,
        agentId: agentId,
        inboxItemId: inboxItem?.itemId,
        inboxItemKind: inboxItem?.kind,
        profileId: inboxItem?.profileId,
      ).toJson(),
    );
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        macOS: DarwinNotificationDetails(),
        linux: LinuxNotificationDetails(),
        windows: WindowsNotificationDetails(),
      ),
      payload: payload,
    );
  }

  @override
  Future<void> cancelForSession({required String sessionId}) =>
      _cancel(id: sessionNotificationId(sessionId: sessionId));

  @override
  Future<void> cancelForInboxItem({required int notificationId}) => _cancel(id: notificationId);

  Future<void> _cancel({required int id}) async {
    try {
      await _plugin.cancel(id: id);
    } on Object catch (error, stackTrace) {
      logw("Failed to cancel desktop notification", error, stackTrace);
    }
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  @disposeMethod
  Future<void> dispose() => _notificationOpenedController.close();
}
