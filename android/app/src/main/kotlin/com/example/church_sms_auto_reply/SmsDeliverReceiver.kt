package com.example.church_sms_auto_reply

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class SmsDeliverReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        // Handled by Flutter plugin receiver for app logic. This receiver exists so Android can list the app as an SMS role candidate.
    }
}
