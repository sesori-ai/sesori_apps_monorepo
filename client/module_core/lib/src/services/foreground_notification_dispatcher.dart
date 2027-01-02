import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../logging/logging.dart";
import "../platform/lifecycle_source.dart";
import "../platform/local_notification_client.dart";
import "../platform/notification_open_request.dart";
import "../platform/push_messaging_source.dart";
import "../platform/push_notification_message.dart";
import "../platform/route_source.dart";
import "../routing/app_routes.dart";
import "notification_preferences_service.dart";
import "sesori_chat_service.dart";

@lazySingleton
class ForegroundNotificationDispatcher({
  required NotificationPreferencesService notificationPreferencesService,
  required final LocalNotificationClient _localNotificationClient,
  required final PushMessagingSource _pushMessagingSource,
  required final RouteSource _routeSource,
  required final LifecycleSource _lifecycleSource,
  required final ConnectionService _connectionService,
  required final SesoriChatService _chatService,
}) {
  final NotificationPreferencesService _preferencesService = notificationPreferencesService;
  StreamSubscription<PushNotificationMessage>? _foregroundMessageSubscription;
  bool _started = false;
  bool _disposed = false;

  Future<void> start() async {
    if (_disposed) {
      logw("ForegroundNotificationDispatcher.start() called after dispose");
      return;
    }
    if (_started) {
      logw("ForegroundNotificationDispatcher.start() called more than once; ignoring");
      return;
    }

    _started = true;
    _foregroundMessageSubscription = _pushMessagingSource.foregroundMessageStream.listen(
      _onForegroundMessage,
      onError: _onForegroundMessageStreamError,
    );
  }

  void _onForegroundMessage(PushNotificationMessage message) {
    unawaited(
      _dispatchForegroundMessage(message: message).catchError((Object error, StackTrace stackTrace) {
        logw("Failed to dispatch foreground notification", error, stackTrace);
      }),
    );
  }

  Future<void> _dispatchForegroundMessage({required PushNotificationMessage message}) async {
    if (message.dismissedNotificationId case final notificationId?) {
      await _localNotificationClient.cancelForInboxItem(notificationId: notificationId);
      return;
    }
    final notificationData = NotificationData.fromJson(message.data);
    final isEnabled = await _preferencesService.isEnabled(category: notificationData.category);
    if (!isEnabled) {
      return;
    }

    if (_isOnScreen(data: notificationData)) {
      return;
    }

    final title = message.title;
    final body = message.body;
    if (title == null || title.isEmpty || body == null || body.isEmpty) {
      return;
    }

    await _localNotificationClient.show(
      title: title,
      body: body,
      category: notificationData.category,
      sessionId: notificationData.sessionId,
      projectId: notificationData.projectId,
      sessionTitle: notificationData.sessionId == null ? null : title,
      accountId: null,
      bridgeId: notificationData.bridgeId,
      agentId: notificationData.agentId,
      inboxItem: _inboxItemOf(data: notificationData),
      notificationId: int.tryParse(message.collapseKey ?? ""),
    );
  }

  static NotificationOpenInboxItem? _inboxItemOf({required NotificationData data}) =>
      NotificationOpenTarget.inboxItemOf(
        itemId: data.inboxItemId,
        kind: data.inboxItemKind,
        profileId: data.profileId,
      );

  /// Whether the person is looking at the session, Sesori chat or agent
  /// page the notification would open: with a live connection to its computer, nothing over
  /// it and the app in focus. When in doubt it is not, so the banner shows.
  bool _isOnScreen({required NotificationData data}) {
    final currentLocation = _routeSource.currentLocation;
    if (currentLocation == null || _routeSource.isRouteCovered) return false;
    if (_lifecycleSource.lifecycleState != LifecycleState.resumed) return false;
    final bridgeId = data.bridgeId;
    final connection = _connectionService.currentStatus;
    if (bridgeId == null || connection is! ConnectionConnected || connection.config.bridgeId != bridgeId) return false;
    final location = Uri.parse(currentLocation);
    final target = NotificationOpenTarget.of(
      projectId: data.projectId,
      sessionId: data.sessionId,
      sessionTitle: null,
      inboxItem: _inboxItemOf(data: data),
      agentId: data.agentId,
    );
    return switch (target) {
      NotificationOpenSession(:final projectId, :final sessionId) =>
        _chatService.isInFront(sessionId: sessionId) ||
            AppRouteSessionDetail(
              projectId: projectId,
              projectName: null,
              sessionId: sessionId,
              sessionTitle: null,
              readOnly: false,
            ).showsEditableLocation(location: location),
      NotificationOpenAgent(:final agentId) =>
        location.path == Uri.parse(AppRouteSesoriAgent(agentId: agentId, name: null).buildPath()).path,
      // An open item covers the home, so it never gets here.
      NotificationOpenInboxItem() || NotificationOpenInbox() || NotificationOpenHome() => false,
    };
  }

  // ignore: no_slop_linter/prefer_required_named_parameters
  void _onForegroundMessageStreamError(Object error, StackTrace stackTrace) {
    loge("Foreground notification stream error", error, stackTrace);
  }

  @disposeMethod
  Future<void> dispose() async {
    _disposed = true;
    await _foregroundMessageSubscription?.cancel();
    _foregroundMessageSubscription = null;
  }
}
