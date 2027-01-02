package com.sesori.app

import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Answers the app's calls about its [NotificationGroup], off the main thread. */
internal class NotificationGroupService(
    private val group: NotificationGroup,
    private val channel: MethodChannel,
) {
    companion object {
        const val channelName = "com.sesori.app/notification-group"
        private const val TAG = "NotificationGroup"
    }

    private val worker = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "add" -> {
                    val id = call.argument<Int>("id")
                    if (id == null) {
                        result.error("invalid_arguments", "add needs an id", null)
                        return@setMethodCallHandler
                    }
                    val bridgeId = call.argument<String>("bridgeId")
                    val profileId = call.argument<String>("profileId")
                    onWorker(result) { group.add(tag = null, id = id, bridgeId = bridgeId, profileId = profileId) }
                }
                "clear" -> {
                    val number = call.arguments as? Int
                    if (number == null) {
                        result.error("invalid_arguments", "clear needs a number", null)
                        return@setMethodCallHandler
                    }
                    onWorker(result) { group.clear(number = number) }
                }
                "newest" -> result.success(group.newest())
                else -> result.notImplemented()
            }
        }
    }

    fun removeWhenEmpty() = onWorker(result = null) { group.removeWhenEmpty() }

    /** Runs [change] on the worker, where an uncaught error would close the app, and answers [result] either way. */
    private fun onWorker(result: MethodChannel.Result?, change: () -> Unit) = worker.execute {
        val error = try {
            change()
            null
        } catch (e: RuntimeException) {
            // Without its message, which can describe the notification.
            Log.e(TAG, "Failed to change the notification group: ${e.javaClass.name}\n${e.stackTrace.joinToString("\n")}")
            e.javaClass.name
        }
        mainHandler.post {
            if (error == null) result?.success(null) else result?.error("notification_group_failed", error, null)
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }
}
