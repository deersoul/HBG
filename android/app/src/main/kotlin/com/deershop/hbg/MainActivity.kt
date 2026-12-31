package com.deershop.hbg

import android.content.Context
import android.content.res.Configuration
import android.util.DisplayMetrics
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun attachBaseContext(newBase: Context) {
        super.attachBaseContext(newBase)
        // Keep Flutter's layout at the phone's default display density, even
        // after a display-size change. Font scale and insets stay system-driven.
        applyOverrideConfiguration(Configuration().apply {
            densityDpi = DisplayMetrics.DENSITY_DEVICE_STABLE
        })
    }
}

