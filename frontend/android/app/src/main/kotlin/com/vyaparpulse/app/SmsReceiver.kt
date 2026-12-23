package com.vyaparpulse.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/**
 * Receives incoming SMS messages and forwards any that look like bank/UPI
 * payment alerts to Flutter via [MainActivity.eventSink].
 *
 * Typical senders: VM-HDFCBK, VM-ICICIB, VM-SBIPSG, VM-AXISBK, etc.
 * Typical keywords: "credited", "debited", "Rs.", "INR", "UPI", "NEFT", "IMPS"
 */
class SmsReceiver : BroadcastReceiver() {

    companion object {
        /** Substrings (case-insensitive) that flag a message as a payment SMS. */
        private val PAYMENT_KEYWORDS = listOf(
            "credited", "debited", "received", "Rs.", "Rs ", "INR", "₹",
            "UPI", "NEFT", "IMPS", "RTGS", "credit", "debit"
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        if (messages.isNullOrEmpty()) return

        val sender = messages[0].originatingAddress ?: "UNKNOWN"
        // Concatenate multi-part SMS back into a single string
        val body = messages.joinToString("") { it.messageBody }

        if (body.isBlank()) return

        // Only forward messages that look like payment notifications
        val looksLikePayment = PAYMENT_KEYWORDS.any { kw ->
            body.contains(kw, ignoreCase = true)
        }
        if (!looksLikePayment) return

        // Push to Flutter — eventSink is null if the app is not running yet;
        // in that case the event is simply dropped (no crash).
        MainActivity.eventSink?.success(
            mapOf(
                "message" to body,
                "sender" to sender,
                "source" to "sms"
            )
        )
    }
}
