package com.deershop.hbg

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.DisplayMetrics
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun attachBaseContext(newBase: Context) {
        super.attachBaseContext(newBase)
        // Keep Flutter's layout at the phone's default display density, even
        // after a display-size change. Font scale and insets stay system-driven.
        applyOverrideConfiguration(Configuration().apply {
            densityDpi = DisplayMetrics.DENSITY_DEVICE_STABLE
        })
    }

    private val letters by lazy { Letters(this) }
    private val letterImages by lazy { LetterImages(this) }
    private var channel: MethodChannel? = null
    private var waiting: MethodChannel.Result? = null
    private var returningFromSettings = false
    private var enableOnReturn = false

    private fun canAskPermission() = Build.VERSION.SDK_INT >= 33 &&
        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
        (!letters.permissionRequested || shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS))

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hbg/letters")
        channel?.setMethodCallHandler { call, reply ->
            when (call.method) {
                "received" -> reply.success(letters.received())
                "saveImage", "shareImage" -> letterImages.export(
                    call.arguments as ByteArray, call.method == "shareImage", reply
                )
                "status" -> reply.success(letters.status() + ("canAsk" to canAskPermission()))
                "permission" -> {
                    if (waiting != null) {
                        reply.error("busy", null, null)
                    } else if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        waiting = reply
                        letters.permissionRequested = true
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 8612)
                    } else reply.success(letters.allowed)
                }
                "settings" -> {
                    val screen = when {
                        Build.VERSION.SDK_INT < 26 ->
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                        getSystemService(NotificationManager::class.java).areNotificationsEnabled() ->
                            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                .putExtra(Settings.EXTRA_CHANNEL_ID, Letters.TOPIC)
                        else -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    }
                    returningFromSettings = true
                    enableOnReturn = call.arguments == true
                    startActivity(screen)
                    reply.success(null)
                }
                "subscribe" -> {
                    letters.setEnabled(call.arguments == true)
                    reply.success(letters.status())
                }
                "preview" -> reply.success(letters.preview(call.arguments as? String ?: ""))
                else -> reply.notImplemented()
            }
        }
        letters.subscribeAgain()
    }

    override fun onResume() {
        super.onResume()
        if (returningFromSettings) {
            returningFromSettings = false
            if (enableOnReturn && letters.allowed) letters.setEnabled(true)
            else letters.subscribeAgain()
            enableOnReturn = false
        }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == 8612) {
            waiting?.success(letters.allowed)
            waiting = null
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == LetterImages.SAVE) {
            letterImages.finish(if (resultCode == RESULT_OK) data?.data else null)
        } else super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        letterImages.finish(null)
        channel?.setMethodCallHandler(null)
        waiting?.success(false)
        waiting = null
        super.onDestroy()
    }
}
