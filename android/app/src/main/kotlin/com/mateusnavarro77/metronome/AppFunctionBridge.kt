package com.mateusnavarro77.metronome

import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper

/**
 * In-process bridge connecting Android AppFunctions with [MainActivity] and
 * the Flutter `MethodChannel` (`com.mateusnavarro77.metronome/app_functions`).
 */
object AppFunctionBridge {
    const val CHANNEL_NAME = "com.mateusnavarro77.metronome/app_functions"
    const val ACTION_COMMAND = "com.mateusnavarro77.metronome.action.APP_FUNCTION_COMMAND"

    const val EXTRA_TYPE = "app_function_type"
    const val EXTRA_BPM = "app_function_bpm"
    const val EXTRA_TIME_SIGNATURE_NUMERATOR = "app_function_time_sig_num"
    const val EXTRA_TIME_SIGNATURE_DENOMINATOR = "app_function_time_sig_den"
    const val EXTRA_SUBDIVISION = "app_function_subdivision"
    const val EXTRA_IS_ACCENT_ENABLED = "app_function_is_accent_enabled"
    const val EXTRA_AUTO_PLAY = "app_function_auto_play"
    const val EXTRA_PRESET_ID = "app_function_preset_id"

    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    var pendingCommand: Map<String, Any?>? = null

    @Volatile
    var activeListener: ((Map<String, Any?>) -> Unit)? = null

    /**
     * Dispatches [payload] to Flutter.
     *
     * When [openActivity] is `false`, delivers directly to an active listener
     * without launching the UI (returns `true` if delivered immediately).
     * When [openActivity] is `true`, launches [MainActivity] with
     * `FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_SINGLE_TOP` so both cold start
     * and warm start are handled reliably.
     */
    fun dispatchCommand(
        context: Context,
        payload: Map<String, Any?>,
        openActivity: Boolean,
    ): Boolean {
        val listener = activeListener
        if (!openActivity) {
            if (listener != null) {
                mainHandler.post { listener(payload) }
                return true
            }
            return false
        }

        val intent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_COMMAND
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            writePayloadToIntent(this, payload)
        }
        context.startActivity(intent)
        return true
    }

    fun consumePendingCommand(): Map<String, Any?>? {
        val command = pendingCommand
        pendingCommand = null
        return command
    }

    fun extractPayloadAndClear(intent: Intent?): Map<String, Any?>? {
        if (intent == null || intent.action != ACTION_COMMAND) return null
        val type = intent.getStringExtra(EXTRA_TYPE) ?: return null

        val payload = mutableMapOf<String, Any?>("type" to type)
        if (intent.hasExtra(EXTRA_BPM)) {
            payload["bpm"] = intent.getIntExtra(EXTRA_BPM, 120)
        }
        if (intent.hasExtra(EXTRA_TIME_SIGNATURE_NUMERATOR)) {
            payload["timeSignatureNumerator"] =
                intent.getIntExtra(EXTRA_TIME_SIGNATURE_NUMERATOR, 4)
        }
        if (intent.hasExtra(EXTRA_TIME_SIGNATURE_DENOMINATOR)) {
            payload["timeSignatureDenominator"] =
                intent.getIntExtra(EXTRA_TIME_SIGNATURE_DENOMINATOR, 4)
        }
        if (intent.hasExtra(EXTRA_SUBDIVISION)) {
            payload["subdivision"] = intent.getStringExtra(EXTRA_SUBDIVISION)
        }
        if (intent.hasExtra(EXTRA_IS_ACCENT_ENABLED)) {
            payload["isAccentEnabled"] =
                intent.getBooleanExtra(EXTRA_IS_ACCENT_ENABLED, true)
        }
        if (intent.hasExtra(EXTRA_AUTO_PLAY)) {
            payload["autoPlay"] = intent.getBooleanExtra(EXTRA_AUTO_PLAY, false)
        }
        if (intent.hasExtra(EXTRA_PRESET_ID)) {
            payload["presetId"] = intent.getStringExtra(EXTRA_PRESET_ID)
        }

        clearExtras(intent)
        return payload
    }

    private fun writePayloadToIntent(intent: Intent, payload: Map<String, Any?>) {
        (payload["type"] as? String)?.let { intent.putExtra(EXTRA_TYPE, it) }
        (payload["bpm"] as? Int)?.let { intent.putExtra(EXTRA_BPM, it) }
        (payload["timeSignatureNumerator"] as? Int)?.let {
            intent.putExtra(EXTRA_TIME_SIGNATURE_NUMERATOR, it)
        }
        (payload["timeSignatureDenominator"] as? Int)?.let {
            intent.putExtra(EXTRA_TIME_SIGNATURE_DENOMINATOR, it)
        }
        (payload["subdivision"] as? String)?.let {
            intent.putExtra(EXTRA_SUBDIVISION, it)
        }
        (payload["isAccentEnabled"] as? Boolean)?.let {
            intent.putExtra(EXTRA_IS_ACCENT_ENABLED, it)
        }
        (payload["autoPlay"] as? Boolean)?.let {
            intent.putExtra(EXTRA_AUTO_PLAY, it)
        }
        (payload["presetId"] as? String)?.let {
            intent.putExtra(EXTRA_PRESET_ID, it)
        }
    }

    private fun clearExtras(intent: Intent) {
        intent.action = Intent.ACTION_MAIN
        intent.removeExtra(EXTRA_TYPE)
        intent.removeExtra(EXTRA_BPM)
        intent.removeExtra(EXTRA_TIME_SIGNATURE_NUMERATOR)
        intent.removeExtra(EXTRA_TIME_SIGNATURE_DENOMINATOR)
        intent.removeExtra(EXTRA_SUBDIVISION)
        intent.removeExtra(EXTRA_IS_ACCENT_ENABLED)
        intent.removeExtra(EXTRA_AUTO_PLAY)
        intent.removeExtra(EXTRA_PRESET_ID)
    }
}
