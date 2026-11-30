package com.sdk.ussd_call_sdk

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import android.util.Log
import androidx.annotation.NonNull
import androidx.annotation.RequiresApi
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

class UssdCallSdkPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware,
    PluginRegistry.RequestPermissionsResultListener {

    private lateinit var channel: MethodChannel
    private var context: Context? = null
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null

    private var pendingPermissionResult: MethodChannel.Result? = null

    companion object {
        private const val TAG = "UssdCallSdk"
        private const val CHANNEL_NAME = "com.sdk.ussd_call_sdk/ussd"
        private const val PERMISSION_REQUEST_CODE = 4421
    }

    override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        context = flutterPluginBinding.applicationContext
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, CHANNEL_NAME)
        channel.setMethodCallHandler(this)
        Log.i(TAG, "UssdCallSdkPlugin attached to engine.")
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
        Log.i(TAG, "UssdCallSdkPlugin attached to activity: ${binding.activity}")
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activity = null
        activityBinding = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activity = null
        activityBinding = null
    }

    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: MethodChannel.Result) {
        Log.i(TAG, "onMethodCall: ${call.method}")
        when (call.method) {
            "isSupported" -> {
                val isSupported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                result.success(isSupported)
            }
            "hasPermission" -> {
                result.success(checkCallPhonePermission())
            }
            "requestPermission" -> {
                requestCallPhonePermission(result)
            }
            "getSimCards" -> {
                result.success(getSimCards())
            }
            "sendUssd" -> {
                val code = call.argument<String>("code")
                val subscriptionId = call.argument<Int>("subscriptionId")

                if (code.isNullOrEmpty()) {
                    result.error("INVALID_ARGUMENT", "USSD code cannot be empty", null)
                    return
                }

                if (!checkCallPhonePermission()) {
                    Log.w(TAG, "CALL_PHONE permission is not granted.")
                    result.success(
                        mapOf(
                            "status" to "failed",
                            "reason" to "PERMISSION_DENIED",
                            "message" to "CALL_PHONE permission is required for in-app USSD execution."
                        )
                    )
                    return
                }

                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                    Log.w(TAG, "Android version < 8.0 (API 26). sendUssdRequest unsupported.")
                    result.success(
                        mapOf(
                            "status" to "failed",
                            "reason" to "UNSUPPORTED_VERSION",
                            "message" to "Direct in-app USSD execution requires Android 8.0 (API 26) or higher."
                        )
                    )
                    return
                }

                executeUssdInApp(code, subscriptionId, result)
            }
            "makeDirectCall" -> {
                val code = call.argument<String>("code")
                val subscriptionId = call.argument<Int>("subscriptionId")

                if (code.isNullOrEmpty()) {
                    result.error("INVALID_ARGUMENT", "USSD code cannot be empty", null)
                    return
                }

                makeDirectCall(code, subscriptionId, result)
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun checkCallPhonePermission(): Boolean {
        val ctx = context ?: return false
        val granted = ContextCompat.checkSelfPermission(
            ctx,
            Manifest.permission.CALL_PHONE
        ) == PackageManager.PERMISSION_GRANTED
        Log.i(TAG, "checkCallPhonePermission: $granted")
        return granted
    }

    private fun requestCallPhonePermission(result: MethodChannel.Result) {
        val act = activity
        if (act == null) {
            Log.e(TAG, "Cannot request permission without foreground Activity.")
            result.error("NO_ACTIVITY", "Cannot request permissions without foreground Activity", null)
            return
        }

        if (checkCallPhonePermission()) {
            result.success(true)
            return
        }

        pendingPermissionResult = result
        Log.i(TAG, "Requesting CALL_PHONE and READ_PHONE_STATE permissions...")
        ActivityCompat.requestPermissions(
            act,
            arrayOf(Manifest.permission.CALL_PHONE, Manifest.permission.READ_PHONE_STATE),
            PERMISSION_REQUEST_CODE
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            Log.i(TAG, "onRequestPermissionsResult: granted=$granted")
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            return true
        }
        return false
    }

    private fun getSimCards(): List<Map<String, Any?>> {
        val ctx = context ?: return emptyList()
        val list = mutableListOf<Map<String, Any?>>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
            try {
                val subscriptionManager =
                    ctx.getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
                val subList = subscriptionManager?.activeSubscriptionInfoList
                if (subList != null) {
                    for (info in subList) {
                        list.add(
                            mapOf(
                                "subscriptionId" to info.subscriptionId,
                                "simSlotIndex" to info.simSlotIndex,
                                "displayName" to (info.displayName?.toString() ?: "SIM ${info.simSlotIndex + 1}"),
                                "carrierName" to (info.carrierName?.toString() ?: "")
                            )
                        )
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Unable to read SIM cards: ${e.message}")
            }
        }
        Log.i(TAG, "Found ${list.size} active SIM cards.")
        return list
    }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun executeUssdInApp(
        code: String,
        subscriptionId: Int?,
        result: MethodChannel.Result
    ) {
        val ctx = context ?: run {
            result.error("NO_CONTEXT", "Application context is null", null)
            return
        }

        try {
            Log.i(TAG, "executeUssdInApp: starting sendUssdRequest for code: $code, subId: $subscriptionId")
            val baseTelephony = ctx.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            val telephonyManager = if (subscriptionId != null && subscriptionId >= 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                baseTelephony.createForSubscriptionId(subscriptionId)
            } else {
                baseTelephony
            }

            val callback = object : TelephonyManager.UssdResponseCallback() {
                override fun onReceiveUssdResponse(
                    telephonyManager: TelephonyManager?,
                    request: String?,
                    response: CharSequence?
                ) {
                    val respStr = response?.toString() ?: ""
                    Log.i(TAG, "onReceiveUssdResponse SUCCESS: $respStr")
                    result.success(
                        mapOf(
                            "status" to "success",
                            "response" to respStr
                        )
                    )
                }

                override fun onReceiveUssdResponseFailed(
                    telephonyManager: TelephonyManager?,
                    request: String?,
                    failureCode: Int
                ) {
                    Log.w(TAG, "onReceiveUssdResponseFailed: code=$failureCode")
                    val failureMessage = when (failureCode) {
                        TelephonyManager.USSD_RETURN_FAILURE -> "Carrier USSD request returned a failure code (-1)."
                        TelephonyManager.USSD_ERROR_SERVICE_UNAVAIL -> "USSD service is currently unavailable on this carrier (-2)."
                        else -> "USSD execution failed with error code $failureCode."
                    }
                    result.success(
                        mapOf(
                            "status" to "failed",
                            "failureCode" to failureCode,
                            "reason" to "USSD_EXECUTION_FAILED",
                            "message" to failureMessage
                        )
                    )
                }
            }

            telephonyManager.sendUssdRequest(code, callback, Handler(Looper.getMainLooper()))
        } catch (e: SecurityException) {
            Log.e(TAG, "SecurityException in executeUssdInApp", e)
            result.success(
                mapOf(
                    "status" to "failed",
                    "reason" to "PERMISSION_DENIED",
                    "message" to "Permission denied when attempting to send USSD request: ${e.message}"
                )
            )
        } catch (e: Exception) {
            Log.e(TAG, "Exception in executeUssdInApp", e)
            result.success(
                mapOf(
                    "status" to "failed",
                    "reason" to "UNEXPECTED_ERROR",
                    "message" to "Failed to execute USSD request: ${e.message}"
                )
            )
        }
    }

    private fun makeDirectCall(
        code: String,
        subscriptionId: Int?,
        result: MethodChannel.Result
    ) {
        val ctx = context ?: run {
            result.error("NO_CONTEXT", "Application context is null", null)
            return
        }

        if (!checkCallPhonePermission()) {
            result.success(
                mapOf(
                    "status" to "failed",
                    "reason" to "PERMISSION_DENIED",
                    "message" to "CALL_PHONE permission is required for direct calling."
                )
            )
            return
        }

        try {
            Log.i(TAG, "makeDirectCall: Placing direct call via Intent.ACTION_CALL for code: $code")
            val encodedCode = Uri.encode(code)
            val callIntent = Intent(Intent.ACTION_CALL).apply {
                data = Uri.parse("tel:$encodedCode")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                if (subscriptionId != null && subscriptionId >= 0) {
                    putExtra("subscription", subscriptionId)
                    putExtra("subscription_id", subscriptionId)
                    putExtra("com.android.phone.extra.slot", subscriptionId)
                }
            }
            ctx.startActivity(callIntent)
            result.success(
                mapOf(
                    "status" to "success",
                    "directCall" to true,
                    "message" to "Direct call initiated successfully on Android device."
                )
            )
        } catch (e: Exception) {
            Log.e(TAG, "makeDirectCall failed", e)
            result.success(
                mapOf(
                    "status" to "failed",
                    "reason" to "DIRECT_CALL_FAILED",
                    "message" to (e.message ?: "Failed to initiate direct call")
                )
            )
        }
    }
}
