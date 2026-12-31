package com.deershop.hbg

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File

class LetterImageProvider : FileProvider()

internal class LetterImages(private val activity: Activity) {
    companion object { const val SAVE = 8613 }
    private var pending: Pair<ByteArray, MethodChannel.Result>? = null

    fun export(bytes: ByteArray, share: Boolean, reply: MethodChannel.Result) {
        if (pending != null) return reply.error("busy", null, null)
        val name = "haebom-${System.currentTimeMillis()}.png"
        if (!share) {
            pending = Pair(bytes, reply)
            try {
                activity.startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    type = "image/png"
                    addCategory(Intent.CATEGORY_OPENABLE)
                    putExtra(Intent.EXTRA_TITLE, name)
                }, SAVE)
            } catch (_: Exception) {
                pending = null
                reply.error("save", null, null)
            }
            return
        }
        Thread {
            try {
                val dir = File(activity.cacheDir, "letter-images").apply { mkdirs() }
                dir.listFiles()?.filter { it.lastModified() < System.currentTimeMillis() - 86400000L }
                    ?.forEach { it.delete() }
                val file = File(dir, name).apply { writeBytes(bytes) }
                val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.letterimages", file)
                val send = Intent(Intent.ACTION_SEND).apply {
                    type = "image/png"
                    putExtra(Intent.EXTRA_STREAM, uri)
                    clipData = ClipData.newUri(activity.contentResolver, "해봄이의 편지", uri)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                activity.runOnUiThread {
                    try {
                        activity.startActivity(Intent.createChooser(send, "편지 공유하기"))
                        reply.success(true)
                    } catch (_: Exception) { reply.error("share", null, null) }
                }
            } catch (_: Exception) { reply.error("image", null, null) }
        }.start()
    }

    fun finish(uri: Uri?) {
        val (bytes, reply) = pending ?: return
        pending = null
        if (uri == null) return reply.success(false)
        Thread {
            try {
                checkNotNull(activity.contentResolver.openOutputStream(uri)).use { it.write(bytes) }
                reply.success(true)
            } catch (_: Exception) { reply.error("write", null, null) }
        }.start()
    }
}
