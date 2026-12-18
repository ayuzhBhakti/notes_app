package com.spacewire.evos.smscode

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.util.Log
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Fills in the sign-in code from the SMS with Google's SMS User Consent API, for
 * lib/services/sms_code_service.dart.
 *
 * Android shows its own sheet ("Allow Ghar AI to read this message?") when an SMS with a code
 * arrives; only if the user taps Allow does the app see that one message. No SMS permission, no
 * change to the SMS text, and nothing is read without the user's tap. Every failure is silent:
 * the user can always type the code.
 */
class SmsCodeChannel private constructor(
    private val activity: Activity,
    private val channel: MethodChannel,
) : MethodChannel.MethodCallHandler {

    companion object {
        private const val TAG = "SmsCodeChannel"

        // Must equal the channel name in lib/services/sms_code_service.dart.
        private const val NAME = "com.spacewire.evos/sms_code"

        /** Request code for the consent sheet; any value unused elsewhere in MainActivity. */
        const val CONSENT_REQUEST = 4207

        private const val PLAY_SERVICES = "com.google.android.gms"

        // The sign-in code is the only run of exactly six digits in our SMS.
        private val CODE = Regex("(?<!\\d)\\d{6}(?!\\d)")

        fun register(activity: Activity, messenger: BinaryMessenger): SmsCodeChannel {
            val channel = MethodChannel(messenger, NAME)
            val handler = SmsCodeChannel(activity, channel)
            channel.setMethodCallHandler(handler)
            return handler
        }

        /** The six-digit code in [message], or null. */
        fun codeIn(message: String?): String? = message?.let { CODE.find(it)?.value }
    }

    private var receiver: BroadcastReceiver? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> result.success(runCatching { start() }
                .onFailure { Log.w(TAG, "start failed", it) }
                .isSuccess)
            "stop" -> {
                stop()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    /** Listens for the next SMS for five minutes (Play services' limit). */
    private fun start() {
        stop()
        val listener = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action != SmsRetriever.SMS_RETRIEVED_ACTION) return
                val extras = intent.extras ?: return
                @Suppress("DEPRECATION")
                val status = extras.get(SmsRetriever.EXTRA_STATUS) as? Status ?: return
                if (status.statusCode != CommonStatusCodes.SUCCESS) return
                @Suppress("DEPRECATION")
                val consent = extras.getParcelable<Intent>(SmsRetriever.EXTRA_CONSENT_INTENT) ?: return
                showConsent(consent)
            }
        }
        val filter = IntentFilter(SmsRetriever.SMS_RETRIEVED_ACTION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(listener, filter, SmsRetriever.SEND_PERMISSION, null, Context.RECEIVER_EXPORTED)
        } else {
            activity.registerReceiver(listener, filter, SmsRetriever.SEND_PERMISSION, null)
        }
        receiver = listener
        SmsRetriever.getClient(activity).startSmsUserConsent(null)
    }

    private fun stop() {
        receiver?.let { runCatching { activity.unregisterReceiver(it) } }
        receiver = null
    }

    private fun showConsent(consent: Intent) {
        // Only Play services' own sheet, and never one that would hand out access to a URI: the
        // intent arrives in a broadcast, so check what it opens before starting it.
        val target = consent.resolveActivity(activity.packageManager)
        val grants = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        if (target?.packageName != PLAY_SERVICES || consent.flags and grants != 0) {
            Log.w(TAG, "Ignored a consent intent for ${target?.packageName}")
            return
        }
        runCatching { activity.startActivityForResult(consent, CONSENT_REQUEST) }
            .onFailure { Log.w(TAG, "Consent sheet failed", it) }
    }

    /** From MainActivity.onActivityResult. True when the result was ours. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != CONSENT_REQUEST) return false
        // One SMS per start; Play services stops listening after it.
        stop()
        if (resultCode != Activity.RESULT_OK) return true
        val code = codeIn(data?.getStringExtra(SmsRetriever.EXTRA_SMS_MESSAGE)) ?: return true
        channel.invokeMethod("code", code)
        return true
    }

    fun dispose() {
        stop()
        channel.setMethodCallHandler(null)
    }
}
