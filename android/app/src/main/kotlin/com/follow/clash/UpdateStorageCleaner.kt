package com.follow.clash

import android.app.DownloadManager
import android.content.Context
import android.os.Environment
import java.io.File
import java.net.URI

object UpdateStorageCleaner {
    private const val CLEANED_MARKER = "cleaned_update_apk_bytes"
    private const val UPDATE_DIR = "update"

    internal fun resolveDownloadLocalFile(localUri: String?): File? {
        val raw = localUri?.trim().orEmpty()
        if (raw.isEmpty()) return null
        if (raw.startsWith("/")) {
            return File(raw)
        }
        return runCatching {
            val uri = URI(raw)
            if (uri.scheme.equals("file", ignoreCase = true) && !uri.path.isNullOrBlank()) {
                File(uri.path)
            } else {
                null
            }
        }.getOrNull()
    }

    internal fun measureUniqueFilesBytes(
        dirsToClean: List<File>,
        looseApks: List<File>,
        downloadFiles: List<File> = emptyList(),
    ): Long {
        val seenCanonicalPaths = HashSet<String>()
        var freedBytes = 0L

        fun accountFile(file: File) {
            if (!file.exists() || !file.isFile) return
            val key = runCatching { file.canonicalPath }.getOrElse { file.absolutePath }
            if (seenCanonicalPaths.add(key)) {
                freedBytes += runCatching { file.length().coerceAtLeast(0L) }.getOrDefault(0L)
            }
        }

        for (dir in dirsToClean) {
            if (!dir.exists()) continue
            runCatching {
                dir.walkTopDown().filter { it.isFile }.forEach(::accountFile)
            }
        }
        for (apk in looseApks) {
            accountFile(apk)
        }
        for (file in downloadFiles) {
            accountFile(file)
        }
        return freedBytes
    }

    internal fun cleanDirectories(
        dirsToClean: List<File>,
        looseApks: List<File>,
        downloadFiles: List<File> = emptyList(),
        beforeDelete: () -> Unit = {},
    ): Long {
        val freedBytes = measureUniqueFilesBytes(dirsToClean, looseApks, downloadFiles)
        runCatching { beforeDelete() }
        for (dir in dirsToClean) {
            runCatching { dir.deleteRecursively() }
        }
        for (apk in looseApks) {
            runCatching { apk.delete() }
        }
        return freedBytes
    }

    fun clean(context: Context): Long {
        val dirsToClean = buildList {
            context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)?.let { extDownloads ->
                add(File(extDownloads, UPDATE_DIR))
            }
            context.externalCacheDir?.let { extCache ->
                add(File(extCache, UPDATE_DIR))
            }
            add(File(context.cacheDir, UPDATE_DIR))
            add(File(context.filesDir, UPDATE_DIR))
        }
        val looseApks = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            ?.listFiles { file -> file.isFile && file.extension.equals("apk", ignoreCase = true) }
            ?.toList()
            .orEmpty()

        val downloadManager = runCatching {
            context.getSystemService(DownloadManager::class.java)
        }.getOrNull()
        val ids = mutableListOf<Long>()
        val dmFiles = mutableListOf<File>()
        runCatching {
            downloadManager?.query(DownloadManager.Query())?.use { cursor ->
                val idCol = cursor.getColumnIndex(DownloadManager.COLUMN_ID)
                val uriCol = cursor.getColumnIndex(DownloadManager.COLUMN_LOCAL_URI)
                while (cursor.moveToNext()) {
                    if (idCol >= 0) {
                        ids += cursor.getLong(idCol)
                    }
                    if (uriCol >= 0) {
                        resolveDownloadLocalFile(cursor.getString(uriCol))?.let(dmFiles::add)
                    }
                }
            }
        }

        return cleanDirectories(
            dirsToClean = dirsToClean,
            looseApks = looseApks,
            downloadFiles = dmFiles,
            beforeDelete = {
                if (ids.isNotEmpty()) {
                    downloadManager?.remove(*ids.toLongArray())
                }
            },
        )
    }

    fun recordCleanedBytes(context: Context, bytes: Long) {
        if (bytes <= 0L) return
        runCatching {
            File(context.filesDir, CLEANED_MARKER).writeText(bytes.toString())
        }
    }

    fun consumeCleanedBytes(context: Context): Long {
        val marker = File(context.filesDir, CLEANED_MARKER)
        if (!marker.exists()) return 0L
        val value = runCatching { marker.readText().trim().toLong() }.getOrDefault(0L)
        runCatching { marker.delete() }
        return value
    }
}
