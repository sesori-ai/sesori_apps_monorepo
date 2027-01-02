package com.sesori.app

import android.content.Intent
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService

/**
 * Groups the notifications Google's library shows by itself while the app is in the background or closed, and clears
 * those a silent push takes back. It gets one push at a time, so a clearing one always finds the other finished.
 */
class GroupingMessagingService : FlutterFirebaseMessagingService() {
    private companion object {
        /** `NotificationEventType.notificationDismissed` in sesori_shared. */
        const val DISMISSED_EVENT = "notification_dismissed"
    }

    /** The only hook there is after the library posted one: `onMessageReceived` is not called for those. */
    override fun handleIntent(intent: Intent) {
        super.handleIntent(intent)
        val message = RemoteMessage(intent.extras ?: return)
        val group = NotificationGroup(context = this)
        if (message.data["eventType"] == DISMISSED_EVENT) {
            // A key that is no number names nothing an app can clear, as in PushNotificationMessage.
            message.data["collapseKey"]?.toIntOrNull()?.let { group.clear(number = it) }
            return
        }
        // The library posts under the push's tag and id 0.
        val tag = message.notification?.tag ?: return
        group.add(tag = tag, id = 0, bridgeId = message.data["bridgeId"], profileId = message.data["profileId"])
    }
}
