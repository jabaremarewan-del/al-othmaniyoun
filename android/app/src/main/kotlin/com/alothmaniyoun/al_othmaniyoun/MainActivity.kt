package com.alothmaniyoun.al_othmaniyoun

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.alothmaniyoun/notifications"
    private val permissionRequestCode = 4091
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NotificationChannelHelper.ensureAllChannels(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ensureChannels" -> {
                        NotificationChannelHelper.ensureAllChannels(applicationContext)
                        result.success(true)
                    }
                    "previewTone" -> {
                        val toneId = call.argument<String>("toneId")
                            ?: NotificationChannelHelper.DEFAULT_TONE_ID
                        NotificationChannelHelper.playTonePreview(applicationContext, toneId)
                        result.success(true)
                    }
                    "stopPreview" -> {
                        NotificationChannelHelper.stopPreview()
                        result.success(true)
                    }
                    "sendTestNotification" -> {
                        val title = call.argument<String>("title") ?: "العثمانيون"
                        val body = call.argument<String>("body") ?: "إشعار تجريبي للتحقق من النغمة"
                        val toneId = call.argument<String>("toneId")
                            ?: NotificationChannelHelper.DEFAULT_TONE_ID
                        val senderId = call.argument<String>("senderId")
                        val channelOverride = call.argument<String>("channelId")
                        NotificationChannelHelper.sendNativeTestNotification(
                            applicationContext,
                            title,
                            body,
                            toneId,
                            senderId,
                            channelOverride
                        )
                        result.success(true)
                    }
                    "openChannelSettings" -> {
                        val id = call.argument<String>("channelId")
                            ?: NotificationChannelHelper.findTone(
                                NotificationChannelHelper.DEFAULT_TONE_ID
                            ).channelId
                        NotificationChannelHelper.openChannelSettings(applicationContext, id)
                        result.success(true)
                    }
                    "openAppNotificationSettings" -> {
                        NotificationChannelHelper.openAppNotificationSettings(applicationContext)
                        result.success(true)
                    }
                    "checkNotificationPermission" -> {
                        val enabled = NotificationManagerCompat.from(applicationContext)
                            .areNotificationsEnabled()
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED && enabled
                        } else {
                            enabled
                        }
                        result.success(granted)
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val already = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                            if (already) {
                                result.success(true)
                            } else {
                                pendingPermissionResult = result
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    permissionRequestCode
                                )
                            }
                        } else {
                            result.success(
                                NotificationManagerCompat.from(applicationContext)
                                    .areNotificationsEnabled()
                            )
                        }
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        result.success(
                            NotificationChannelHelper.isIgnoringBatteryOptimizations(
                                applicationContext
                            )
                        )
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        NotificationChannelHelper.requestIgnoreBatteryOptimizations(
                            applicationContext
                        )
                        result.success(true)
                    }
                    "getChannelsInfo" -> {
                        result.success(NotificationChannelHelper.getChannelsInfo(applicationContext))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequestCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    override fun onDestroy() {
        NotificationChannelHelper.stopPreview()
        super.onDestroy()
    }
}
