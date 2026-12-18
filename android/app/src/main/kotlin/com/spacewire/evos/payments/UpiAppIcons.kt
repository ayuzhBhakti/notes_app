package com.spacewire.evos.payments

import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.util.Log
import java.io.ByteArrayOutputStream

/**
 * Launcher icons of the UPI apps, as small PNGs for the paywall's "Paying
 * with" row and its sheet. Ported from AutoPay Alert's UpiAppIcons.kt.
 */
internal object UpiAppIcons {
    private const val TAG = "UpiAppIcons"

    /** 48 dp at xxxhdpi: sharp at the paywall's largest icon size (44 dp). */
    private const val SIZE_PX = 192

    /**
     * The icon of [info] as PNG bytes, or null when Android cannot draw it
     * (the paywall then shows a letter).
     */
    fun png(pm: PackageManager, info: ResolveInfo): ByteArray? = try {
        val drawable = info.loadIcon(pm)
        val bitmap = Bitmap.createBitmap(SIZE_PX, SIZE_PX, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, SIZE_PX, SIZE_PX)
        drawable.draw(Canvas(bitmap))
        ByteArrayOutputStream().use { out ->
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            bitmap.recycle()
            out.toByteArray()
        }
    } catch (e: Exception) {
        // The package name only: nothing about the user.
        Log.w(TAG, "icon_failed ${info.activityInfo?.packageName}: ${e.javaClass.simpleName}")
        null
    }
}
