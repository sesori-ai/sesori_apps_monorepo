import "dart:async";
import "dart:convert";
import "dart:io";

import "package:flutter/foundation.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

extension on NotificationImportance {
  Importance toLocalNotificationImportance() {
    return switch (this) {
      .high => .high,
      .max => .max,
      .defaultImportance => .defaultImportance,
      .low => .low,
      .min => .min,
      .none => .none,
      .unspecified => .unspecified,
    };
  }
}

@LazySingleton(as: LocalNotificationClient)
class FlutterLocalNotificationClient({required final FlutterLocalNotificationsPlugin _plugin})
    implements LocalNotificationClient {
  final StreamController<NotificationOpenRequest> _notificationOpenedController =
      StreamController<NotificationOpenRequest>.broadcast();

  NotificationOpenRequest? _initialNotificationOpen;
  Future<void>? _initialization;
  bool _initialNotificationOpenConsumed = false;
  bool _initialized = false;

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
    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    _initialNotificationOpen = _notificationOpenFromPayload(
      payload: launchDetails?.didNotificationLaunchApp ?? false ? launchDetails?.notificationResponse?.payload : null,
    );

    if (Platform.isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      for (final channel in NotificationCategory.values.where((e) => e != .unknown)) {
        await androidPlugin?.createNotificationChannel(
          AndroidNotificationChannel(
            channel.id,
            channel.displayName,
            description: channel.description,
            importance: channel.importance.toLocalNotificationImportance(),
          ),
        );
      }
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings("@drawable/ic_notification"),
        // The home asks for the permission once Sesori's chat is on screen, so
        // starting up must not show the native prompt.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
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
  void handleNotificationResponseForTesting(NotificationResponse response) => _onNotificationResponse(response);

  @visibleForTesting
  NotificationOpenRequest? notificationOpenFromPayloadForTesting({
    required String? payload,
  }) {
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

      return NotificationOpenRequest(target: target, accountId: tapEvent.accountId, bridgeId: tapEvent.bridgeId);
    } catch (error, stackTrace) {
      logw("Failed to parse local notification payload", error, stackTrace);
      return null;
    }
  }

  void _onNotificationResponse(NotificationResponse response) {
    final openRequest = _notificationOpenFromPayload(payload: response.payload);
    if (openRequest != null) {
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
    // An Inbox item's banner has the number its push was sent under, the one a
    // dismissal names. iOS doesn't tell it to the app, so there it is that of
    // the filing, which each Inbox load clears once the item was dealt with.
    final replacingId = switch ((sessionId, inboxItem)) {
      (final sessionId?, _) => sessionNotificationId(sessionId: sessionId),
      (null, final inboxItem?) => notificationId ?? inboxNotificationId(itemId: inboxItem.itemId, announcedAt: null),
      (null, null) => null,
    };
    final id = replacingId ?? DateTime.now().millisecondsSinceEpoch.remainder(2147483647);

    // A new notification for a session or item replaces any older one. On Android a
    // background notification rendered by the OS from an FCM message is posted
    // as (tag, 0); drop it before showing the foreground notification so only
    // the latest remains. iOS replaces automatically because the local
    // notification reuses the same identifier as the FCM apns-collapse-id.
    if (replacingId != null) {
      await _cancelAndroidBackgroundNotification(replacingId);
    }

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
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          category.id,
          category.displayName,
          largeIcon: const DrawableResourceAndroidBitmap("@mipmap/ic_launcher"),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  Future<void> cancel({required int id, required String? tag}) async {
    await _plugin.cancel(id: id, tag: tag);
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> cancelForSession({required String sessionId}) =>
      _cancelNumber(sessionNotificationId(sessionId: sessionId));

  @override
  Future<void> cancelForInboxItem({required int notificationId}) => _cancelNumber(notificationId);

  /// Dismisses the notification of a session or Inbox item, across the surfaces that may
  /// have rendered it:
  ///  - the local plugin (foreground) plus iOS delivered notifications,
  ///    keyed by the integer id: `cancel(id)`.
  ///  - the Android OS notification rendered from an FCM background message,
  ///    posted as `(tag, 0)`: `cancel(0, tag: id)`.
  ///
  /// Each surface is cancelled independently and best-effort, so a failure on
  /// one is logged and never blocks the other or escapes this operation.
  Future<void> _cancelNumber(int id) async {
    try {
      await cancel(id: id, tag: null);
    } on Object catch (error, stackTrace) {
      logw("Failed to cancel foreground notification", error, stackTrace);
    }
    await _cancelAndroidBackgroundNotification(id);
  }

  /// Android renders background FCM notifications via `notify(tag, 0)`, where the
  /// tag is the id string of the session or Inbox item the auth server sets. Removing
  /// `(tag, 0)` clears that notification. No-op elsewhere: on iOS the
  /// shared integer identifier already covers both foreground and background.
  ///
  /// Best-effort: failures are logged, never thrown, so the pre-show cleanup in
  /// [show] always proceeds to post the new notification.
  Future<void> _cancelAndroidBackgroundNotification(int id) async {
    if (!Platform.isAndroid) {
      return;
    }
    try {
      await cancel(id: 0, tag: id.toString());
    } on Object catch (error, stackTrace) {
      logw("Failed to cancel Android background notification", error, stackTrace);
    }
  }

  @override
  @disposeMethod
  Future<void> dispose() => _notificationOpenedController.close();
}
