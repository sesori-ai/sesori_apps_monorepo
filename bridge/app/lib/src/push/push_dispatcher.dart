import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../auth/bridge_id_provider.dart";
import "../auth/token_refresh_exception.dart";
import "push_notification_client.dart";
import "push_notification_content_builder.dart";
import "push_send_exception.dart";
import "push_send_outcome.dart";
import "push_session_state_tracker.dart";

class PushDispatcher({
  required final PushNotificationClient _client,
  required final PushSessionStateTracker _tracker,
  required final PushNotificationContentBuilder _contentBuilder,
  required final BridgeIdProvider _bridgeIdProvider,
}) {
  /// Whether it was logged that the auth server can't take pushes back yet.
  bool _loggedMissingDismiss = false;

  /// [ownChat] when [event] is a request of Sesori's own chat, whose push is
  /// titled by its profile.
  void dispatchImmediateIfApplicable({
    required SesoriSseEvent event,
    required PushPermissionAsker? permissionAsker,
    required PushOwnChat? ownChat,
  }) {
    _sendImmediateNotificationIfApplicable(event: event, permissionAsker: permissionAsker, ownChat: ownChat);
  }

  /// A scheduled task run that could not start. It names no session, so it
  /// is collapsed per task.
  void dispatchScheduledTaskFailure({required String taskId, required String title, required String body}) {
    _sendNotification(
      category: NotificationCategory.aiInteraction,
      eventType: NotificationEventType.scheduledTaskRunFailed,
      title: title,
      body: body,
      sessionId: null,
      projectId: null,
      taskId: taskId,
      collapseKey: "${NotificationCategory.aiInteraction.id}-task-$taskId",
      inboxItem: null,
      priority: null,
    );
  }

  /// A question page or To-do Sesori filed, at any [priority]: the auth
  /// server drops it on each device whose threshold is above it. It names no
  /// session, so it is collapsed per announcement of the item: two items both
  /// stay on screen, and so do two announcements of one, which
  /// [announcedAt] tells apart.
  void dispatchInboxItem({
    required InboxPushTarget item,
    required DateTime? announcedAt,
    required SesoriInboxPriority priority,
    required String title,
    required String body,
  }) {
    _sendNotification(
      category: NotificationCategory.sesoriInbox,
      eventType: NotificationEventType.inboxItem,
      title: title,
      body: body,
      sessionId: null,
      projectId: null,
      taskId: null,
      collapseKey: _inboxCollapseKey(itemId: item.itemId, announcedAt: announcedAt),
      inboxItem: item,
      priority: priority,
    );
  }

  /// Takes the last announcement of the question page or To-do [itemId], made
  /// at [announcedAt] or as it was filed, back on every device, because the
  /// user dealt with it. Best effort: a failure is only logged, and for an auth
  /// server that predates the route only once.
  void dispatchInboxItemHandled({required String itemId, required DateTime? announcedAt}) {
    final request = DismissNotificationRequest(
      collapseKey: _inboxCollapseKey(itemId: itemId, announcedAt: announcedAt),
    );
    unawaited(
      _client
          .dismissNotification(request: request)
          .then<void>(
            (_) {},
            onError: (Object error, StackTrace stackTrace) {
              if (error is! PushSendException || error.statusCode != 404) {
                _logSendError(error: error, stackTrace: stackTrace);
              } else if (!_loggedMissingDismiss) {
                _loggedMissingDismiss = true;
                Log.i("[push] the auth server can't take notifications back yet");
              }
            },
          ),
    );
  }

  static String _inboxCollapseKey({required String itemId, required DateTime? announcedAt}) =>
      inboxNotificationId(itemId: itemId, announcedAt: announcedAt).toString();

  /// How long [sendAgentNotification] waits for the auth server.
  static const Duration agentNotificationTimeout = Duration(seconds: 15);

  /// A notification an agent ([agentId]) or Sesori (null), named
  /// [senderName], sent the user through notify_user, kept as the To-do
  /// [todoId]. Unlike every other push
  /// it waits for the auth server, so the sender learns whether it reached a
  /// device. Never throws: a failed send, or one with no answer within
  /// [agentNotificationTimeout], is a [PushUndeliveredReason.pushError].
  Future<PushSendOutcome> sendAgentNotification({
    required String todoId,
    required SesoriNotificationKind kind,
    required String? agentId,
    required String senderName,
    required String title,
    required String body,
  }) async {
    final content = _contentBuilder.agentNotification(senderName: senderName, title: title, body: body);
    final category = switch (kind) {
      SesoriNotificationKind.urgent => NotificationCategory.agentUrgent,
      SesoriNotificationKind.requested || SesoriNotificationKind.unknown => NotificationCategory.agentRequested,
    };
    final payload = _payload(
      category: category,
      eventType: NotificationEventType.agentNotification,
      title: content.title,
      body: content.body,
      sessionId: null,
      projectId: null,
      taskId: null,
      agentId: agentId,
      collapseKey: _inboxCollapseKey(itemId: todoId, announcedAt: null),
      inboxItem: null,
      priority: null,
    );
    try {
      final response = await _client.sendNotification(payload: payload).timeout(agentNotificationTimeout);
      return switch (response.outcome) {
        NotificationSendOutcome.sent => PushSent(devices: response.devicesNotified),
        NotificationSendOutcome.noDevice => const PushNotDelivered(reason: PushUndeliveredReason.noDevice),
        NotificationSendOutcome.turnedOff => const PushNotDelivered(reason: PushUndeliveredReason.turnedOff),
        NotificationSendOutcome.pushError => const PushNotDelivered(reason: PushUndeliveredReason.pushError),
        NotificationSendOutcome.permissionDenied => const PushNotDelivered(
          reason: PushUndeliveredReason.permissionDenied,
        ),
        NotificationSendOutcome.inactiveDevices => const PushNotDelivered(
          reason: PushUndeliveredReason.inactiveDevices,
        ),
        NotificationSendOutcome.unknown when response.devicesNotified > 0 => PushSent(
          devices: response.devicesNotified,
        ),
        NotificationSendOutcome.unknown => const PushNotDelivered(reason: PushUndeliveredReason.pushError),
      };
    } on Object catch (error, stackTrace) {
      _logSendError(error: error, stackTrace: stackTrace);
      return const PushNotDelivered(reason: PushUndeliveredReason.pushError);
    }
  }

  void _sendImmediateNotificationIfApplicable({
    required SesoriSseEvent event,
    required PushPermissionAsker? permissionAsker,
    required PushOwnChat? ownChat,
  }) {
    final notificationData = _contentBuilder.extractNotificationData(event: event, permissionAsker: permissionAsker);
    if (notificationData == null) {
      return;
    }

    // The notification targets the display (root) session, but its project is
    // resolved from the display session first and then the owning session: a
    // child request surfaced on its root may arrive before the root's project is
    // known to the tracker, while the owner (which just triggered the event)
    // shares the same project and is reliably tracked.
    final (String? sessionId, String? projectId) = switch (notificationData.session) {
      (:final displaySessionId, :final ownerSessionId) => (
        displaySessionId,
        _tracker.getSessionProjectId(sessionId: displaySessionId) ??
            _tracker.getSessionProjectId(sessionId: ownerSessionId),
      ),
      null => (null, null),
    };

    // Session-scoped identity: every notification for a session collapses to one
    // (replace + dismiss key), independent of category. The auth server maps this
    // collapseKey to the Android notification.tag and the iOS apns-collapse-id, and
    // mobile derives the same value via sessionNotificationId for local rendering.
    final collapseKey = sessionId != null
        ? sessionNotificationId(sessionId: sessionId).toString()
        : "${notificationData.category.id}-global";

    _sendNotification(
      category: notificationData.category,
      eventType: notificationData.eventType,
      title: ownChat == null ? notificationData.title : _contentBuilder.sesoriTitle(profileName: ownChat.profileName),
      body: notificationData.body,
      sessionId: sessionId,
      projectId: projectId,
      taskId: null,
      collapseKey: collapseKey,
      inboxItem: null,
      priority: null,
    );
  }

  void _sendNotification({
    required NotificationCategory category,
    required NotificationEventType eventType,
    required String title,
    required String body,
    required String? sessionId,
    required String? projectId,
    required String? taskId,
    required String collapseKey,
    required InboxPushTarget? inboxItem,
    required SesoriInboxPriority? priority,
  }) {
    final payload = _payload(
      category: category,
      eventType: eventType,
      title: title,
      body: body,
      sessionId: sessionId,
      projectId: projectId,
      taskId: taskId,
      agentId: null,
      collapseKey: collapseKey,
      inboxItem: inboxItem,
      priority: priority,
    );
    unawaited(
      _client
          .sendNotification(payload: payload)
          .then<void>(
            (_) {},
            onError: (Object error, StackTrace stackTrace) => _logSendError(error: error, stackTrace: stackTrace),
          ),
    );
  }

  SendNotificationPayload _payload({
    required NotificationCategory category,
    required NotificationEventType eventType,
    required String title,
    required String body,
    required String? sessionId,
    required String? projectId,
    required String? taskId,
    required String? agentId,

    /// What a newer push replaces an older one by.
    required String collapseKey,
    required InboxPushTarget? inboxItem,

    /// The inbox item's priority; set only for [NotificationCategory.sesoriInbox].
    required SesoriInboxPriority? priority,
  }) {
    return _contentBuilder.buildNotificationPayload(
      category: category,
      eventType: eventType,
      title: title,
      body: body,
      sessionId: sessionId,
      collapseKey: collapseKey,
      projectId: projectId,
      // Names this computer, so tapping the push opens it on the phone.
      bridgeId: _bridgeIdProvider.bridgeId,
      taskId: taskId,
      agentId: agentId,
      inboxItem: inboxItem,
      priority: priority,
    );
  }

  static void _logSendError({required Object error, required StackTrace stackTrace}) {
    if (error is TokenRefreshException || (error is PushSendException && error.statusCode == 401)) {
      Log.e("[push] auth failure, credentials may need re-authentication", error, stackTrace);
    } else {
      Log.w("[push] send error", error, stackTrace);
    }
  }
}
