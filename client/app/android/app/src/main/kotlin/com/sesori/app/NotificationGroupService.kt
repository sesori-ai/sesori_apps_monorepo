package com.sesori.app

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Answers the app's calls about its [NotificationGroup], off the main thread. */
internal class NotificationGroupService(
    private val group: NotificationGroup,
    private val channel: MethodChannel,
) {
    companion object {
        const val channelName = "com.sesori.app/notification-group"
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
                    worker.execute {
                        group.add(tag = null, id = id, bridgeId = bridgeId, profileId = profileId)
                        mainHandler.post { result.success(null) }
                    }
                }
                "clear" -> {
                    val number = call.arguments as? Int
                    if (number == null) {
                        result.error("invalid_arguments", "clear needs a number", null)
                        return@setMethodCallHandler
                    }
                    worker.execute {
                        group.clear(number = number)
                        mainHandler.post { result.success(null) }
                    }
                }
                "newest" -> result.success(group.newest())
                else -> result.notImplemented()
            }
        }
    }

    fun removeWhenEmpty() = worker.execute { group.removeWhenEmpty() }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }
}
