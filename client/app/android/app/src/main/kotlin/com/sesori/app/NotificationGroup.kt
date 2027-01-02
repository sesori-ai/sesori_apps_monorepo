package com.sesori.app

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.service.notification.StatusBarNotification
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * Keeps the app's notifications in one group of its own, whose folded entry opens the Inbox.
 *
 * Without it Android folds them by itself, and a tap on its entry only brings the app to the front and removes them all.
 */
internal class NotificationGroup(private val context: Context) {
    companion object {
        private const val TAG = "NotificationGroup"
        private const val KEY = "com.sesori.app.notifications"

        /** Same as `AndroidNotificationGroupClient.summaryId`; every other notification's id is positive or zero. */
        private const val SUMMARY_ID = -1

        private const val BRIDGE_ID = "com.sesori.app.bridgeId"
        private const val PROFILE_ID = "com.sesori.app.profileId"

        private const val LISTED_CHECKS = 20
        private const val LISTED_CHECK_DELAY_MS = 25L

        /**
         * Held by [add] and [clear], so neither runs inside the other. Otherwise [add] could bring back a notification
         * cleared while it posts it again, and the folded entry [clear] removes could take one just added with it.
         */
        private val lock = Any()
    }

    private val manager = context.getSystemService(NotificationManager::class.java)

    /**
     * Moves the notification just posted as ([tag], [id]) into the group. Firebase and flutter_local_notifications build
     * their own, and neither can store what [newest] needs, so it is posted again with that added, without a second alert.
     *
     * Blocks while Android still takes the notification in, so never call it on the main thread.
     */
    fun add(tag: String?, id: Int, bridgeId: String?, profileId: String?): Unit = synchronized(lock) {
        val posted = awaitPosted(tag = tag, id = id) ?: return
        val builder = Notification.Builder.recoverBuilder(context, posted.notification)
            .setGroup(KEY)
            .setOnlyAlertOnce(true)
        builder.extras.putString(BRIDGE_ID, bridgeId)
        builder.extras.putString(PROFILE_ID, profileId)
        manager.notify(tag, id, builder.build())
        postSummary(channelId = NotificationCompat.getChannelId(posted.notification))
    }

    /**
     * Removes the notification sent or shown under [number], and the group's folded entry with the last one: Android
     * leaves it behind. Google's library posts as (tag [number], id 0), flutter_local_notifications as id [number].
     *
     * Blocks as [add] does.
     */
    fun clear(number: Int): Unit = synchronized(lock) {
        fun isCleared(shown: StatusBarNotification) =
            (shown.tag == number.toString() && shown.id == 0) || (shown.tag == null && shown.id == number)
        manager.cancel(number.toString(), 0)
        manager.cancel(number)
        val gone = awaitListed { manager.activeNotifications.none(::isCleared).takeIf { it } }
        if (gone == null) Log.w(TAG, "Android still lists a notification cleared")
        if (manager.activeNotifications.none { it.id != SUMMARY_ID && !isCleared(it) }) manager.cancel(SUMMARY_ID)
    }

    /**
     * Removes the folded entry when a tap or swipe took the last notification: before Android 12 it can stay behind.
     *
     * Android opens the app before it removes the one tapped, so this blocks until that is gone, as [add] does.
     */
    fun removeWhenEmpty() {
        fun isEmpty() = manager.activeNotifications.none { it.id != SUMMARY_ID }
        awaitListed { isEmpty().takeIf { it } } ?: return
        synchronized(lock) {
            if (isEmpty()) manager.cancel(SUMMARY_ID)
        }
    }

    /** The newest notification that names a profile, or the newest one when none does. */
    fun newest(): Map<String, String?> {
        val members = manager.activeNotifications.filter { it.id != SUMMARY_ID && it.notification.group == KEY }
        val newest = members.filter { it.notification.extras.getString(PROFILE_ID) != null }
            .ifEmpty { members }
            .maxByOrNull { it.postTime }
        val extras = newest?.notification?.extras
        return mapOf("bridgeId" to extras?.getString(BRIDGE_ID), "profileId" to extras?.getString(PROFILE_ID))
    }

    /** The one just posted, null when there is none. One already in the group is the older one it replaces. */
    private fun awaitPosted(tag: String?, id: Int): StatusBarNotification? = awaitListed {
        manager.activeNotifications.firstOrNull { it.tag == tag && it.id == id && it.notification.group != KEY }
    }

    /** Android lists a change shortly after `notify` or `cancel` returned. Null when [find] finds nothing in time. */
    private fun <T : Any> awaitListed(find: () -> T?): T? {
        repeat(LISTED_CHECKS) {
            find()?.let { return it }
            Thread.sleep(LISTED_CHECK_DELAY_MS)
        }
        return null
    }

    private fun postSummary(channelId: String?) {
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        if (launch == null) {
            Log.e(TAG, "The app has no launch intent, so its notifications get no group entry")
            return
        }
        // What flutter_local_notifications puts on its own notifications, so a tap arrives in Dart as theirs do.
        launch.setAction("SELECT_NOTIFICATION").putExtra("notificationId", SUMMARY_ID)
        val open = PendingIntent.getActivity(
            context,
            SUMMARY_ID,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val summary = NotificationCompat.Builder(context, channelId.orEmpty())
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(context.getString(R.string.app_name))
            .setContentIntent(open)
            .setGroup(KEY)
            .setGroupSummary(true)
            .setGroupAlertBehavior(NotificationCompat.GROUP_ALERT_CHILDREN)
            // Removing it would remove the whole group, also when the Inbox then doesn't open.
            .setAutoCancel(false)
            .build()
        manager.notify(SUMMARY_ID, summary)
    }
}
