package com.sesori.app

import android.content.Context
import android.media.AudioFormat
import android.net.ConnectivityManager
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.util.Log
import androidx.annotation.RequiresApi
import com.google.mlkit.common.MlKit
import com.google.mlkit.genai.common.DownloadStatus
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.common.GenAiException
import com.google.mlkit.genai.common.audio.AudioSource
import com.google.mlkit.genai.speechrecognition.SpeechRecognition
import com.google.mlkit.genai.speechrecognition.SpeechRecognizer
import com.google.mlkit.genai.speechrecognition.SpeechRecognizerOptions
import com.google.mlkit.genai.speechrecognition.SpeechRecognizerResponse
import com.google.mlkit.genai.speechrecognition.speechRecognizerOptions
import com.google.mlkit.genai.speechrecognition.speechRecognizerRequest
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeout

/**
 * ML Kit's GenAI speech recognition, always in its advanced mode. The library is a
 * beta, so nothing else may touch it. It runs only once Dart asks, which the remote
 * switch decides: the manifest removes the library's own start with the app.
 *
 * Logs hold sizes and error codes, never words.
 */
@RequiresApi(Build.VERSION_CODES.TIRAMISU)
internal class AdvancedSpeechModel(private val context: Context) {
    private companion object {
        const val TAG = "AdvancedSpeechModel"

        // Dart gives up on a start after 5 seconds, and the recognizer needs the
        // channel free before that.
        const val STATUS_WAIT_MILLIS = 2000L

        const val BYTES_PER_SAMPLE = 2

        /** Once per process: the library refuses a second initialisation. */
        var initialized = false
    }

    private val scope = MainScope()
    private var preparing = false

    fun dispose() = scope.cancel()

    /** Downloads the model when this phone supports it and is on an unmetered network. */
    fun prepare() {
        if (preparing) return
        preparing = true
        scope.launch {
            try {
                createRecognizer().use { recognizer ->
                    val status = recognizer.checkStatus()
                    Log.i(TAG, "Model status $status")
                    if (status == FeatureStatus.DOWNLOADABLE && !isMetered()) recognizer.download().collect(::logDownload)
                }
            } catch (error: CancellationException) {
                throw error
            } catch (error: Exception) {
                Log.w(TAG, "Could not prepare the model: ${describe(error)}")
            } finally {
                preparing = false
            }
        }
    }

    /** Also true without a network. */
    private fun isMetered(): Boolean =
        context.getSystemService(ConnectivityManager::class.java).isActiveNetworkMetered

    private fun logDownload(status: DownloadStatus) {
        when (status) {
            is DownloadStatus.DownloadStarted -> Log.i(TAG, "Downloading ${status.bytesToDownload} bytes")
            is DownloadStatus.DownloadProgress -> Unit
            is DownloadStatus.DownloadCompleted -> Log.i(TAG, "Download completed")
            is DownloadStatus.DownloadFailed -> Log.w(TAG, "Download failed: ${describe(status.e)}")
        }
    }

    private fun createRecognizer(): SpeechRecognizer {
        if (!initialized) {
            MlKit.initialize(context)
            initialized = true
        }
        return SpeechRecognition.getClient(
            speechRecognizerOptions { preferredMode = SpeechRecognizerOptions.Mode.MODE_ADVANCED },
        )
    }

    private fun describe(error: Exception): String =
        if (error is GenAiException) "model error ${error.errorCode}" else error.javaClass.simpleName

    /**
     * One dictation. Closing the audio pipe tells the model that no more is coming.
     * [emit] carries its events, and [onEnded] comes after the last one.
     */
    inner class Session(
        override val id: Int,
        private val sampleRate: Int,
        private val emit: (Map<String, Any>) -> Unit,
        private val onEnded: () -> Unit,
    ) : SpeechSession {
        private val sessionScope = MainScope()
        private val recognizer = createRecognizer()
        private val writer: ExecutorService = Executors.newSingleThreadExecutor()
        private val pipe = ParcelFileDescriptor.createPipe()
        private val readSide: ParcelFileDescriptor = pipe[0]
        private val output = ParcelFileDescriptor.AutoCloseOutputStream(pipe[1])
        private var pendingStart: MethodChannel.Result? = null

        @Volatile
        private var ended = false

        /** Touched by [writer] only. */
        private var nextWriteAt = 0L

        /** Answers with an error unless the model is ready to use on this phone right now. */
        fun start(result: MethodChannel.Result) {
            pendingStart = result
            sessionScope.launch {
                try {
                    val status = withTimeout(STATUS_WAIT_MILLIS) { recognizer.checkStatus() }
                    if (status == FeatureStatus.AVAILABLE) {
                        recognize()
                    } else {
                        fail(reason = "model status $status", startCode = startCode(status))
                    }
                } catch (error: TimeoutCancellationException) {
                    fail("model status timed out")
                } catch (error: CancellationException) {
                    throw error
                } catch (error: Exception) {
                    fail(describe(error))
                }
            }
        }

        /** Dart tells these apart to say why the model didn't run. */
        private fun startCode(@FeatureStatus status: Int): String = when (status) {
            FeatureStatus.UNAVAILABLE -> "model_not_on_this_phone"
            FeatureStatus.DOWNLOADABLE -> if (isMetered()) "model_needs_unmetered_network" else "model_not_downloaded"
            FeatureStatus.DOWNLOADING -> "model_not_downloaded"
            else -> "start_failed"
        }

        private suspend fun recognize() {
            val format = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(sampleRate)
                .setChannelMask(AudioFormat.CHANNEL_IN_MONO)
                .build()
            val request = speechRecognizerRequest {
                audioSource = AudioSource.fromPfd(readSide, AudioSource.Mode.STREAMING, format)
            }
            pendingStart?.success(null)
            pendingStart = null
            recognizer.startRecognition(request).collect(::onResponse)
            fail("model ended without completing")
        }

        private fun onResponse(response: SpeechRecognizerResponse) {
            when (response) {
                is SpeechRecognizerResponse.PartialTextResponse -> emitWords(confirmed = "", provisional = response.text)
                is SpeechRecognizerResponse.FinalTextResponse -> emitWords(confirmed = response.text, provisional = "")
                is SpeechRecognizerResponse.CompletedResponse -> endWith(mapOf("type" to "completed"))
                is SpeechRecognizerResponse.ErrorResponse -> fail(describe(response.e))
                is SpeechRecognizerResponse.AudioLevelResponse -> Unit
            }
        }

        /**
         * The library takes streamed audio only at the pace it was spoken, or its buffer
         * overflows. The audio that waited for the start comes here all at once.
         */
        override fun append(bytes: ByteArray) = write {
            val now = SystemClock.elapsedRealtime()
            if (nextWriteAt > now) Thread.sleep(nextWriteAt - now)
            output.write(bytes)
            nextWriteAt = maxOf(nextWriteAt, now) + bytes.size * 1000L / (sampleRate * BYTES_PER_SAMPLE)
        }

        override fun finish() = write { output.close() }

        private fun write(action: () -> Unit) {
            if (ended) return
            writer.execute {
                if (ended) return@execute
                try {
                    action()
                } catch (error: IOException) {
                    sessionScope.launch { fail("audio pipe: ${describe(error)}") }
                }
            }
        }

        override fun cancel() {
            if (ended) return
            pendingStart?.success(null)
            pendingStart = null
            release()
        }

        private fun emitWords(confirmed: String, provisional: String) {
            if (ended) return
            emit(mapOf("type" to "words", "confirmedDelta" to confirmed, "provisional" to provisional))
        }

        private fun fail(reason: String, startCode: String = "start_failed") {
            if (ended) return
            Log.i(TAG, "Stopped: $reason")
            val start = pendingStart
            if (start == null) {
                endWith(mapOf("type" to "failed", "reason" to reason))
                return
            }
            pendingStart = null
            release()
            onEnded()
            start.error(startCode, reason, null)
        }

        private fun endWith(event: Map<String, Any>) {
            if (ended) return
            emit(event)
            release()
            onEnded()
        }

        private fun release() {
            ended = true
            sessionScope.cancel()
            recognizer.close()
            // Frees a write that the model no longer reads.
            readSide.close()
            writer.execute {
                try {
                    output.close()
                } catch (error: IOException) {
                    Log.w(TAG, "Could not close the audio pipe: ${describe(error)}")
                }
            }
            writer.shutdown()
        }
    }
}
