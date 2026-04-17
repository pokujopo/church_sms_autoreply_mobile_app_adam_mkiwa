package com.example.church_sms_auto_reply

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        // No-op for now. Flutter side re-processes schedules when the app opens.
    }
}
