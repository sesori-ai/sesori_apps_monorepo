import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../auth/bridge_id_provider.dart";
import "../auth/token_refresh_exception.dart";
import "push_notification_client.dart";
import "push_notification_content_builder.dart";
import "push_rate_limiter.dart";
import "push_send_exception.dart";
import "push_session_state_tracker.dart";

class PushDispatcher({
  required final PushNotificationClient _client,
  required final PushRateLimiter _rateLimiter,
  required final PushSessionStateTracker _tracker,
  required final PushNotificationContentBuilder _contentBuilder,
  required final BridgeIdProvider _bridgeIdProvider,
}) {
  void dispatchImmediateIfApplicable({required SesoriSseEvent event}) {
    _sendImmediateNotificationIfApplicable(event);
  }

  void dispatchCompletion({
    required String rootSessionId,
    required String title,
    required String body,
    required String? projectId,
  }) {
    _sendNotification(
      category: NotificationCategory.sessionMessage,
      eventType: NotificationEventType.agentTurnCompleted,
      title: title,
      body: body,
      sessionId: rootSessionId,
      projectId: projectId,
      taskId: null,
      scope: null,
    );
  }

  /// A scheduled task run that could not start. It names no session, so it
  /// is rate-limited and collapsed per task.
  void dispatchScheduledTaskFailure({required String taskId, required String title, required String body}) {
    _sendNotification(
      category: NotificationCategory.sessionMessage,
      eventType: NotificationEventType.scheduledTaskRunFailed,
      title: title,
      body: body,
      sessionId: null,
      projectId: null,
      taskId: taskId,
      scope: "task-$taskId",
    );
  }

  /// An urgent question page or To-do Sesori filed. It names no session, so
  /// it is collapsed per item: two urgent items both stay on screen. The
  /// item id is the whole scope: it is already prefixed by kind, and APNs
  /// rejects collapse ids over 64 bytes.
  void dispatchInboxUrgent({required String itemId, required String title, required String body}) {
    _sendNotification(
      category: NotificationCategory.aiInteraction,
      eventType: NotificationEventType.inboxUrgent,
      title: title,
      body: body,
      sessionId: null,
      projectId: null,
      taskId: null,
      scope: itemId,
    );
  }

  void _sendImmediateNotificationIfApplicable(SesoriSseEvent event) {
    final notificationData = _contentBuilder.extractNotificationData(event: event);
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

    _sendNotification(
      category: notificationData.category,
      eventType: notificationData.eventType,
      title: notificationData.title,
      body: notificationData.body,
      sessionId: sessionId,
      projectId: projectId,
      taskId: null,
      scope: null,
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

    /// What a push without a session is about, such as its task, so two
    /// tasks failing at the same time are neither throttled nor collapsed
    /// into one. Null for a push about nothing narrower than its category.
    required String? scope,
  }) {
    // Completion cooldowns stay per category + session. Blocking questions and
    // permissions bypass cooldowns in the limiter.
    final rateLimitKey = "${category.id}-${sessionId ?? scope ?? "global"}";
    if (!_rateLimiter.shouldSend(category: category, rateLimitKey: rateLimitKey)) {
      return;
    }

    // Session-scoped identity: every notification for a session collapses to one
    // (replace + dismiss key), independent of category. The auth server maps this
    // collapseKey to the Android notification.tag and the iOS apns-collapse-id, and
    // mobile derives the same value via sessionNotificationId for local rendering.
    final collapseKey = sessionId != null
        ? sessionNotificationId(sessionId: sessionId).toString()
        : "${category.id}-${scope ?? "global"}";

    final payload = _contentBuilder.buildNotificationPayload(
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
    );

    unawaited(
      _client.sendNotification(payload: payload).catchError((Object e, StackTrace stackTrace) {
        if (e is TokenRefreshException || (e is PushSendException && e.statusCode == 401)) {
          Log.e("[push] auth failure, credentials may need re-authentication", e, stackTrace);
        } else {
          Log.w("[push] send error", e, stackTrace);
        }
      }),
    );
  }
}
