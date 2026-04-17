package com.example.church_sms_auto_reply

import android.app.role.RoleManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Telephony
import android.telecom.TelecomManager
import androidx.annotation.NonNull
import androidx.biometric.BiometricManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val CHANNEL_DEFAULT_SMS = "church_sms/default_sms"
        private const val CHANNEL_SECURITY = "church_sms/security"
        private const val CHANNEL_CALL_SCREENING = "church_sms_autoreply/call_screening"

        private const val REQ_DEFAULT_SMS = 1001
        private const val REQ_BIOMETRIC_SETTINGS = 1002
        private const val REQ_CALL_SCREENING = 1003
    }

    private var defaultSmsResult: MethodChannel.Result? = null
    private var biometricSettingsResult: MethodChannel.Result? = null
    private var callScreeningResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_DEFAULT_SMS)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isDefaultSmsApp" -> result.success(isDefaultSmsApp())
                    "requestDefaultSmsApp" -> requestDefaultSmsApp(result)
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_SECURITY)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isDeviceSecureSupported" -> result.success(isDeviceSecureSupported())
                    "hasEnrolledBiometrics" -> result.success(hasEnrolledBiometrics())
                    "hasFingerprintSupport" -> result.success(hasFingerprintSupport())
                    "getSecurityStatus" -> result.success(getSecurityStatus())
                    "openBiometricSettings" -> openBiometricSettings(result)
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_CALL_SCREENING)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestCallScreeningRole" -> requestCallScreeningRole(result)
                    "isCallScreeningRoleHeld" -> result.success(isCallScreeningRoleHeld())
                    else -> result.notImplemented()
                }
            }
    }

    private fun isDefaultSmsApp(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(Context.ROLE_SERVICE) as RoleManager
            roleManager.isRoleAvailable(RoleManager.ROLE_SMS) && roleManager.isRoleHeld(RoleManager.ROLE_SMS)
        } else {
            Telephony.Sms.getDefaultSmsPackage(this) == packageName
        }
    }

    private fun requestDefaultSmsApp(result: MethodChannel.Result) {
        if (isDefaultSmsApp()) {
            result.success(true)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(Context.ROLE_SERVICE) as RoleManager
            if (!roleManager.isRoleAvailable(RoleManager.ROLE_SMS)) {
                result.success(false)
                return
            }
            defaultSmsResult = result
            startActivityForResult(roleManager.createRequestRoleIntent(RoleManager.ROLE_SMS), REQ_DEFAULT_SMS)
        } else {
            defaultSmsResult = result
            val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT)
            intent.putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName)
            startActivityForResult(intent, REQ_DEFAULT_SMS)
        }
    }

    private fun requestCallScreeningRole(result: MethodChannel.Result) {
        if (isCallScreeningRoleHeld()) {
            result.success(true)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(Context.ROLE_SERVICE) as RoleManager
            if (!roleManager.isRoleAvailable(RoleManager.ROLE_CALL_SCREENING)) {
                result.success(false)
                return
            }
            callScreeningResult = result
            startActivityForResult(roleManager.createRequestRoleIntent(RoleManager.ROLE_CALL_SCREENING), REQ_CALL_SCREENING)
        } else {
            // On Android 7-9 there is no RoleManager flow. User may still need to set a caller ID/spam app manually.
            result.success(false)
        }
    }

    private fun isCallScreeningRoleHeld(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(Context.ROLE_SERVICE) as RoleManager
            roleManager.isRoleAvailable(RoleManager.ROLE_CALL_SCREENING) &&
                roleManager.isRoleHeld(RoleManager.ROLE_CALL_SCREENING)
        } else {
            false
        }
    }

    private fun isDeviceSecureSupported(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val biometricManager = BiometricManager.from(this)
            val authenticators = BiometricManager.Authenticators.BIOMETRIC_WEAK or
                BiometricManager.Authenticators.DEVICE_CREDENTIAL
            val result = biometricManager.canAuthenticate(authenticators)
            result == BiometricManager.BIOMETRIC_SUCCESS || result == BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED
        } else {
            false
        }
    }

    private fun hasEnrolledBiometrics(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val biometricManager = BiometricManager.from(this)
        val result = biometricManager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK)
        return result == BiometricManager.BIOMETRIC_SUCCESS
    }

    private fun hasFingerprintSupport(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val biometricManager = BiometricManager.from(this)
        val result = biometricManager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK)
        return result == BiometricManager.BIOMETRIC_SUCCESS
    }

    private fun getSecurityStatus(): Map<String, Any> {
        val biometricManager = BiometricManager.from(this)
        val biometricOnly = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            biometricManager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK)
        } else {
            BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE
        }
        val biometricOrCredential = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            biometricManager.canAuthenticate(
                BiometricManager.Authenticators.BIOMETRIC_WEAK or BiometricManager.Authenticators.DEVICE_CREDENTIAL
            )
        } else {
            BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE
        }
        return mapOf(
            "supported" to (biometricOrCredential == BiometricManager.BIOMETRIC_SUCCESS || biometricOrCredential == BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED),
            "hasEnrolledBiometrics" to (biometricOnly == BiometricManager.BIOMETRIC_SUCCESS),
            "hasFingerprintSupport" to (biometricOnly == BiometricManager.BIOMETRIC_SUCCESS),
            "biometricOnlyCode" to biometricOnly,
            "biometricOrCredentialCode" to biometricOrCredential
        )
    }

    private fun openBiometricSettings(result: MethodChannel.Result) {
        biometricSettingsResult = result
        try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                Intent(android.provider.Settings.ACTION_BIOMETRIC_ENROLL).apply {
                    putExtra(
                        android.provider.Settings.EXTRA_BIOMETRIC_AUTHENTICATORS_ALLOWED,
                        BiometricManager.Authenticators.BIOMETRIC_WEAK or BiometricManager.Authenticators.DEVICE_CREDENTIAL
                    )
                }
            } else {
                Intent(android.provider.Settings.ACTION_SECURITY_SETTINGS)
            }
            startActivityForResult(intent, REQ_BIOMETRIC_SETTINGS)
        } catch (e: Exception) {
            biometricSettingsResult?.error("SETTINGS_ERROR", e.message, null)
            biometricSettingsResult = null
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        when (requestCode) {
            REQ_DEFAULT_SMS -> {
                defaultSmsResult?.success(isDefaultSmsApp())
                defaultSmsResult = null
            }
            REQ_BIOMETRIC_SETTINGS -> {
                biometricSettingsResult?.success(hasEnrolledBiometrics())
                biometricSettingsResult = null
            }
            REQ_CALL_SCREENING -> {
                callScreeningResult?.success(isCallScreeningRoleHeld())
                callScreeningResult = null
            }
        }
    }
}
