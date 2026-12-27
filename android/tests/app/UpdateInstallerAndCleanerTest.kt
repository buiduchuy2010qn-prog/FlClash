package com.follow.clash

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Intent
import android.content.pm.PackageInstaller
import com.follow.clash.common.Components
import com.follow.clash.plugins.AppPackageInstaller
import com.follow.clash.plugins.AppPermissionBridge
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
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

    @Test
    fun installerRequestCodesAvoidBatteryAndPermissionCollisionsAndIncludeLaunchFlags() {
        val batteryPluginRequestCode = 1005
        assertEquals(100, AppPackageInstaller.STATUS_HANDED_OFF)
        assertEquals(1007, AppPackageInstaller.INSTALL_PACKAGES_PERMISSION_REQUEST_CODE)
        assertEquals(1008, AppPackageInstaller.INSTALL_APK_REQUEST_CODE)
        assertNotEquals(batteryPluginRequestCode, AppPackageInstaller.INSTALL_PACKAGES_PERMISSION_REQUEST_CODE)
        assertNotEquals(batteryPluginRequestCode, AppPackageInstaller.INSTALL_APK_REQUEST_CODE)
        assertFalse(AppPackageInstaller.INSTALL_PACKAGES_PERMISSION_REQUEST_CODE in com.follow.clash.plugins.VpnConsent.REQUEST_CODES)
        assertFalse(AppPackageInstaller.INSTALL_APK_REQUEST_CODE in com.follow.clash.plugins.VpnConsent.REQUEST_CODES)
        assertNotEquals(AppPermissionBridge.LOCAL_NETWORK_PERMISSION_REQUEST_CODE, AppPackageInstaller.INSTALL_PACKAGES_PERMISSION_REQUEST_CODE)

        val flags = AppPackageInstaller.INSTALLER_LAUNCH_FLAGS
        assertTrue((flags and Intent.FLAG_GRANT_READ_URI_PERMISSION) != 0)
        assertTrue((flags and Intent.FLAG_ACTIVITY_NEW_TASK) != 0)
    }

    @Test
    fun cleanerMeasuresAndDeduplicatesBytesBeforeDownloadManagerRemovalDeletesFiles() {
        val root = Files.createTempDirectory("cleaner_dm_test").toFile()
        try {
            val extUpdate = File(root, "ext/update").apply { mkdirs() }
            val looseApk = File(root, "ext/FlClash-loose.apk")
            val dmOnlyApk = File(root, "dm/FlClash-dm.apk").apply { parentFile?.mkdirs() }
            val overlapInUpdateDir = File(extUpdate, "FlClash-overlap.apk")

            overlapInUpdateDir.writeBytes(ByteArray(4096))
            looseApk.writeBytes(ByteArray(1024))
            dmOnlyApk.writeBytes(ByteArray(2048))

            val resolvedDmFile = UpdateStorageCleaner.resolveDownloadLocalFile(dmOnlyApk.toURI().toString())
            val resolvedOverlap = UpdateStorageCleaner.resolveDownloadLocalFile(overlapInUpdateDir.toURI().toString())
            assertEquals(dmOnlyApk.canonicalPath, resolvedDmFile?.canonicalPath)
            assertNull(UpdateStorageCleaner.resolveDownloadLocalFile("content://downloads/public_downloads/1"))
            assertNull(UpdateStorageCleaner.resolveDownloadLocalFile(""))

            val freed = UpdateStorageCleaner.cleanDirectories(
                dirsToClean = listOf(extUpdate),
                looseApks = listOf(looseApk, File(extUpdate, "../update/FlClash-overlap.apk")),
                downloadFiles = listOfNotNull(resolvedDmFile, resolvedOverlap),
                beforeDelete = {
                    // Simulate DownloadManager.remove(...) deleting tracked files on disk first!
                    overlapInUpdateDir.delete()
                    dmOnlyApk.delete()
                },
            )

            assertEquals(4096L + 1024L + 2048L, freed)
            assertFalse(extUpdate.exists())
            assertFalse(looseApk.exists())
            assertFalse(dmOnlyApk.exists())
        } finally {
            root.deleteRecursively()
        }
    }

    @Test
    fun confirmationAbandonmentAndExplicitInstallStatusReceiverAreConsistent() {
        assertTrue(AppPackageInstaller.shouldResolveAsAbandonedOnResume(sessionExists = false))
        assertFalse(AppPackageInstaller.shouldResolveAsAbandonedOnResume(sessionExists = true))

        assertTrue(AppPackageInstaller.canLaunchConfirmationImmediately(hasLiveActivity = true, isUiVisible = true))
        assertFalse(AppPackageInstaller.canLaunchConfirmationImmediately(hasLiveActivity = true, isUiVisible = false))
        assertFalse(AppPackageInstaller.canLaunchConfirmationImmediately(hasLiveActivity = false, isUiVisible = true))
        assertFalse(AppPackageInstaller.canLaunchConfirmationImmediately(hasLiveActivity = false, isUiVisible = false))

        assertTrue(BroadcastReceiver::class.java.isAssignableFrom(UpdateInstallStatusReceiver::class.java))
        assertEquals(
            "${Components.PACKAGE_NAME}.action.INSTALL_STATUS",
            AppPackageInstaller.INSTALL_STATUS_ACTION,
        )

        assertTrue(
            AppPackageInstaller.shouldAbandonSessionOnUnregister(
                sessionId = 42,
                committed = false,
                awaitingConfirmation = false,
            ),
        )
        assertFalse(
            AppPackageInstaller.shouldAbandonSessionOnUnregister(
                sessionId = 42,
                committed = true,
                awaitingConfirmation = false,
            ),
        )
        assertFalse(
            AppPackageInstaller.shouldAbandonSessionOnUnregister(
                sessionId = 42,
                committed = false,
                awaitingConfirmation = true,
            ),
        )
        assertFalse(
            AppPackageInstaller.shouldAbandonSessionOnUnregister(
                sessionId = null,
                committed = false,
                awaitingConfirmation = false,
            ),
        )
    }

    @Test
    fun resolveAbandonedOnResumeRunsClearAndResolveOnMainThreadOnly() {
        val events = mutableListOf<String>()
        val mainQueue = mutableListOf<() -> Unit>()

        // Session still exists -> nothing dispatched.
        AppPackageInstaller.resolveAbandonedOnResume(
            sessionExists = true,
            onMainThread = { mainQueue += it },
            isStillMatching = { true },
            onClearState = { events += "clear" },
            onResolve = { events += "resolve" },
        )
        assertTrue(mainQueue.isEmpty())
        assertTrue(events.isEmpty())

        // Session vanished -> callback MUST wait for onMainThread, never fire on IO thread.
        AppPackageInstaller.resolveAbandonedOnResume(
            sessionExists = false,
            onMainThread = { mainQueue += it },
            isStillMatching = { true },
            onClearState = { events += "clear" },
            onResolve = { events += "resolve" },
        )
        assertEquals(1, mainQueue.size)
        assertTrue("Must not resolve before main thread runs", events.isEmpty())
        mainQueue.removeAt(0).invoke()
        assertEquals(listOf("clear", "resolve"), events)

        // If session changed before main thread ran -> skip clear/resolve cleanly.
        events.clear()
        AppPackageInstaller.resolveAbandonedOnResume(
            sessionExists = false,
            onMainThread = { mainQueue += it },
            isStillMatching = { false },
            onClearState = { events += "clear" },
            onResolve = { events += "resolve" },
        )
        mainQueue.removeAt(0).invoke()
        assertTrue(events.isEmpty())
    }
}
