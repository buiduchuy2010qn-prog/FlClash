package com.follow.clash

import android.app.Activity
import android.content.pm.PackageInstaller
import com.follow.clash.plugins.AppPackageInstaller
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files

class UpdateInstallerAndCleanerTest {

    @Test
    fun isValidApkFileAcceptsZipHeaderAndRejectsMissingOrCorruptFiles() {
        val tempDir = Files.createTempDirectory("apk_valid_test").toFile()
        try {
            val missing = File(tempDir, "missing.apk")
            assertFalse(AppPackageInstaller.isValidApkFile(missing))

            val empty = File(tempDir, "empty.apk").apply { createNewFile() }
            assertFalse(AppPackageInstaller.isValidApkFile(empty))

            val html = File(tempDir, "error.apk").apply {
                writeText("<html>502 Bad Gateway</html>")
            }
            assertFalse(AppPackageInstaller.isValidApkFile(html))

            val validZip = File(tempDir, "valid.apk").apply {
                writeBytes(byteArrayOf(0x50, 0x4B, 0x03, 0x04, 0x14, 0x00))
            }
            assertTrue(AppPackageInstaller.isValidApkFile(validZip))
        } finally {
            tempDir.deleteRecursively()
        }
    }

    @Test
    fun mapActivityResultMapsOkCanceledAndErrorsCleanly() {
        assertEquals(
            PackageInstaller.STATUS_SUCCESS,
            AppPackageInstaller.mapActivityResultToInstallStatus(Activity.RESULT_OK),
        )
        assertEquals(
            PackageInstaller.STATUS_FAILURE_ABORTED,
            AppPackageInstaller.mapActivityResultToInstallStatus(Activity.RESULT_CANCELED),
        )
        assertEquals(
            PackageInstaller.STATUS_FAILURE,
            AppPackageInstaller.mapActivityResultToInstallStatus(42),
        )
    }

    @Test
    fun cleanDirectoriesRemovesExternalCacheInternalUpdateDirsAndLooseApks() {
        val root = Files.createTempDirectory("cleaner_test").toFile()
        try {
            val extUpdate = File(root, "ext/update").apply { mkdirs() }
            val cacheUpdate = File(root, "cache/update").apply { mkdirs() }
            val filesUpdate = File(root, "files/update").apply { mkdirs() }
            val looseApk = File(root, "ext/FlClash-old.apk")
            val keptFile = File(root, "ext/keep.txt").apply { writeText("keep") }

            File(extUpdate, "a.apk").writeBytes(ByteArray(1024))
            File(cacheUpdate, "b.apk").writeBytes(ByteArray(2048))
            File(filesUpdate, "c.apk").writeBytes(ByteArray(512))
            looseApk.writeBytes(ByteArray(256))

            val freed = UpdateStorageCleaner.cleanDirectories(
                dirsToClean = listOf(extUpdate, cacheUpdate, filesUpdate),
                looseApks = listOf(looseApk),
            )

            assertEquals(1024L + 2048L + 512L + 256L, freed)
            assertFalse(extUpdate.exists())
            assertFalse(cacheUpdate.exists())
            assertFalse(filesUpdate.exists())
            assertFalse(looseApk.exists())
            assertTrue(keptFile.exists())
        } finally {
            root.deleteRecursively()
        }
    }
}
