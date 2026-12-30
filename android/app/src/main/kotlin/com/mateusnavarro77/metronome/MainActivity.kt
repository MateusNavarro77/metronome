package com.mateusnavarro77.metronome

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var notificationsChannel: MethodChannel? = null
    private var appFunctionsChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        )
        notificationsChannel = channel

        val afChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            AppFunctionBridge.CHANNEL_NAME,
        )
        appFunctionsChannel = afChannel
        AppFunctionBridge.activeListener = { payload ->
            mainHandler.post {
                appFunctionsChannel?.invokeMethod("onCommand", payload)
            }
        }
        AppFunctionBridge.extractPayloadAndClear(intent)?.let { payload ->
            AppFunctionBridge.pendingCommand = payload
        }
        afChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumePendingCommand" -> {
                    result.success(AppFunctionBridge.consumePendingCommand())
                }

                else -> result.notImplemented()
            }
        }

        MetronomeNotificationService.actionListener = { command ->
            mainHandler.post {
                notificationsChannel?.invokeMethod("onNotificationCommand", command)
            }
        }
        MetronomeNotificationService.closeAppHandler = {
            mainHandler.postDelayed({
                finishAndRemoveTask()
            }, 120L)
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getNotificationPermissionStatus" -> {
                    result.success(currentNotificationPermissionStatus())
                }

                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                        ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS,
                        ) == PackageManager.PERMISSION_GRANTED
                    ) {
                        result.success(PERMISSION_GRANTED)
                        return@setMethodCallHandler
                    }

                    if (pendingPermissionResult != null) {
                        result.success(currentNotificationPermissionStatus())
                        return@setMethodCallHandler
                    }

                    markNotificationPermissionRequested()
                    pendingPermissionResult = result
                    requestPermissions(
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                        REQUEST_POST_NOTIFICATIONS,
                    )
                }

                "openNotificationSettings" -> {
                    openAppNotificationSettings()
                    result.success(null)
                }

                "syncNotification" -> {
                    val bpm = call.argument<Int>("bpm") ?: 120
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                    val intent = Intent(this, MetronomeNotificationService::class.java).apply {
                        action = MetronomeNotificationService.ACTION_UPDATE
                        putExtra(MetronomeNotificationService.EXTRA_BPM, bpm)
                        putExtra(MetronomeNotificationService.EXTRA_IS_PLAYING, isPlaying)
                    }
                    if (isPlaying && !MetronomeNotificationService.isRunningInForeground) {
                        ContextCompat.startForegroundService(this, intent)
                    } else {
                        startService(intent)
                    }
                    result.success(null)
                }

                "dismissNotification" -> {
                    val intent = Intent(this, MetronomeNotificationService::class.java).apply {
                        action = MetronomeNotificationService.ACTION_DISMISS
                    }
                    startService(intent)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_POST_NOTIFICATIONS) {
            val callback = pendingPermissionResult
            pendingPermissionResult = null
            callback?.success(currentNotificationPermissionStatus())
        }
    }

    private fun currentNotificationPermissionStatus(): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return PERMISSION_GRANTED
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            return PERMISSION_GRANTED
        }
        val canShowRationale = ActivityCompat.shouldShowRequestPermissionRationale(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        )
        if (hasRequestedNotificationPermission() && !canShowRationale) {
            return PERMISSION_PERMANENTLY_DENIED
        }
        return PERMISSION_DENIED
    }

    private fun hasRequestedNotificationPermission(): Boolean {
        val prefs = getSharedPreferences(NOTIFICATION_PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_PERMISSION_REQUESTED, false)
    }

    private fun markNotificationPermissionRequested() {
        val prefs = getSharedPreferences(NOTIFICATION_PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY_PERMISSION_REQUESTED, true).apply()
    }

    private fun openAppNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        AppFunctionBridge.extractPayloadAndClear(intent)?.let { payload ->
            val channel = appFunctionsChannel
            if (channel != null) {
                mainHandler.post {
                    channel.invokeMethod("onCommand", payload)
                }
            } else {
                AppFunctionBridge.pendingCommand = payload
            }
        }
    }

    override fun onDestroy() {
        MetronomeNotificationService.actionListener = null
        MetronomeNotificationService.closeAppHandler = null
        AppFunctionBridge.activeListener = null
        notificationsChannel?.setMethodCallHandler(null)
        notificationsChannel = null
        appFunctionsChannel?.setMethodCallHandler(null)
        appFunctionsChannel = null
        pendingPermissionResult = null
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL_NAME = "com.mateusnavarro77.metronome/notifications"
        private const val REQUEST_POST_NOTIFICATIONS = 1001
        private const val NOTIFICATION_PREFS_NAME = "metronome_notification_prefs"
        private const val KEY_PERMISSION_REQUESTED = "notification_permission_requested"
        private const val PERMISSION_GRANTED = "granted"
        private const val PERMISSION_DENIED = "denied"
        private const val PERMISSION_PERMANENTLY_DENIED = "permanentlyDenied"
    }
}
