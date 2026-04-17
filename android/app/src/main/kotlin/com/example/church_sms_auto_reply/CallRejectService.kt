package com.example.church_sms_auto_reply

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.telecom.Call
import android.telecom.CallScreeningService
import androidx.annotation.RequiresApi
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@RequiresApi(Build.VERSION_CODES.N)
class CallRejectService : CallScreeningService() {

    override fun onScreenCall(callDetails: Call.Details) {
        // Flutter shared_preferences hutumia jina hili
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

        val callRejectEnabled = prefs.getBoolean("flutter.call_reject_enabled", false)
        val rejectAutoSmsEnabled = prefs.getBoolean("flutter.reject_auto_sms_enabled", false)
        val rejectSmsMessage = prefs.getString(
            "flutter.reject_auto_sms_message",
            "Sorry, we are unavailable right now. Please send SMS."
        ) ?: "Sorry, we are unavailable right now. Please send SMS."

        val incomingNumber = callDetails.handle?.schemeSpecificPart ?: ""

        if (!callRejectEnabled || incomingNumber.isBlank()) {
            allowCall(callDetails)
            return
        }

        val blockedNumbers = readBlockedNumbers(prefs)
        val normalizedIncoming = normalize(incomingNumber)

        val shouldReject = blockedNumbers.any { normalize(it) == normalizedIncoming }

        if (!shouldReject) {
            allowCall(callDetails)
            return
        }

        saveRejectHistory(prefs, incomingNumber)

        val response = CallResponse.Builder()
            .setDisallowCall(true)
            .setRejectCall(true)
            .setSkipCallLog(false)
            .setSkipNotification(false)
            .build()

        respondToCall(callDetails, response)

        if (rejectAutoSmsEnabled) {
            sendRejectSms(incomingNumber, rejectSmsMessage)
        }
    }

    private fun allowCall(callDetails: Call.Details) {
        val response = CallResponse.Builder()
            .setDisallowCall(false)
            .setRejectCall(false)
            .build()

        respondToCall(callDetails, response)
    }

    private fun readBlockedNumbers(prefs: SharedPreferences): List<String> {
        val raw = prefs.getString("flutter.blocked_numbers_json", "[]") ?: "[]"
        return try {
            val arr = JSONArray(raw)
            List(arr.length()) { index -> arr.optString(index) }
        } catch (e: Exception) {
            emptyList()
        }
    }

    private fun saveRejectHistory(prefs: SharedPreferences, phone: String) {
        val raw = prefs.getString("flutter.reject_history_json", "[]") ?: "[]"
        val arr = try {
            JSONArray(raw)
        } catch (e: Exception) {
            JSONArray()
        }

        val item = JSONObject().apply {
            put("phone", phone)
            put(
                "time",
                SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.getDefault()).format(Date())
            )
            put("action", "rejected_call")
        }

        arr.put(item)

        prefs.edit()
            .putString("flutter.reject_history_json", arr.toString())
            .apply()
    }

    private fun normalize(number: String): String {
        var n = number
            .replace(" ", "")
            .replace("-", "")
            .replace("(", "")
            .replace(")", "")

        if (n.startsWith("+255")) {
            n = "0" + n.removePrefix("+255")
        } else if (n.startsWith("255")) {
            n = "0" + n.removePrefix("255")
        }

        return n
    }

    private fun sendRejectSms(phone: String, message: String) {
        try {
            val smsManager = android.telephony.SmsManager.getDefault()
            smsManager.sendTextMessage(phone, null, message, null, null)
        } catch (_: Exception) {
        }
    }
}
