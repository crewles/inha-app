package uz.inha.inhahub

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.io.File

object UpdateApkCleaner {
    fun clean(context: Context): Int {
        var deleted = 0
        val dirs = listOfNotNull(
            File(context.cacheDir, "updates"),
            context.externalCacheDir?.let { File(it, "updates") }
        )
        for (dir in dirs) {
            if (!dir.exists() || !dir.isDirectory) continue
            val files = dir.listFiles() ?: continue
            for (file in files) {
                val lower = file.name.lowercase()
                if (file.isFile && (lower.endsWith(".apk") || lower.endsWith(".part"))) {
                    try {
                        if (file.delete()) deleted++
                    } catch (_: Exception) {
                    }
                }
            }
        }
        return deleted
    }
}

class UpdateCleanupReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            UpdateApkCleaner.clean(context)
        }
    }
}
