package com.sesori.app

import android.os.StatFs
import io.flutter.plugin.common.MethodChannel

/** Answers the `freeBytes` call with the space the app can still use under a folder. */
internal class DiskSpaceService(private val channel: MethodChannel) {
    companion object {
        const val channelName = "com.sesori.app/disk_space"
    }

    init {
        channel.setMethodCallHandler { call, result ->
            val folder = call.arguments as? String
            if (call.method != "freeBytes" || folder == null) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                result.success(StatFs(folder).availableBytes)
            } catch (error: IllegalArgumentException) {
                result.error("unreadable", error.message, null)
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }
}
