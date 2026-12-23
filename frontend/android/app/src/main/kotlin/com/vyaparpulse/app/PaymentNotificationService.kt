package com.vyaparpulse.app

import android.app.Notification
import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Listens to status-bar notifications from UPI payment apps and forwards
 * any that look like payment confirmations to Flutter via [MainActivity.eventSink].
 *
 * This complements [SmsReceiver]: modern UPI apps (GPay, PhonePe, Paytm,
 * BHIM) send notifications rather than SMS for payment events.
 *
 * IMPORTANT: The user must grant "Notification access" permission to this app
 * from Settings → Apps → Special app access → Notification access.
 * The app will prompt them to do so on first launch.
 */
class PaymentNotificationService : NotificationListenerService() {

    companion object {
        /** Package names of known Indian UPI / payment apps. */
        private val PAYMENT_APP_PACKAGES = setOf(
            "com.google.android.apps.nbu.paisa.user",   // Google Pay
            "net.one97.paytm",                           // Paytm
            "com.phonepe.app",                           // PhonePe
            "in.org.npci.upiapp",                        // BHIM
            "com.amazon.mShop.android.shopping",         // Amazon Pay
            "com.freecharge.android",                    // Freecharge
            "com.mobikwik_new",                          // MobiKwik
            "com.ola.money",                             // Ola Money
            "com.jio.jiopay",                            // JioPay
        )

        /** Substrings that confirm this is a payment success/credit notification. */
        private val PAYMENT_KEYWORDS = listOf(
            "paid", "received", "credited", "sent", "Rs", "INR", "₹",
            "payment", "UPI", "transfer", "success"
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        // Only process notifications from known payment apps
        if (sbn.packageName !in PAYMENT_APP_PACKAGES) return

        val extras: Bundle = sbn.notification.extras

        val title = extras.getString(Notification.EXTRA_TITLE) ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        // EXTRA_BIG_TEXT has the full message on expandable notifications
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: text

        // Combine title + body for best keyword matching
        val fullMessage = buildString {
            if (title.isNotBlank()) append(title).append(" ")
            append(bigText.ifBlank { text })
        }.trim()

        if (fullMessage.isBlank()) return

        val looksLikePayment = PAYMENT_KEYWORDS.any { kw ->
            fullMessage.contains(kw, ignoreCase = true)
        }
        if (!looksLikePayment) return

        // Push to Flutter
        MainActivity.eventSink?.success(
            mapOf(
                "message" to fullMessage,
                "sender" to sbn.packageName,
                "source" to "notification"
            )
        )
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        // No-op — we only care about new notifications.
    }
}
