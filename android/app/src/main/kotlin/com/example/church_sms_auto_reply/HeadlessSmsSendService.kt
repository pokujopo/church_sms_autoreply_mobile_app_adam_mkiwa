package com.example.church_sms_auto_reply

import android.content.Intent
import android.os.IBinder
import android.service.quicksettings.TileService
import android.telephony.TelephonyManager
import android.app.Service

class HeadlessSmsSendService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null
}
