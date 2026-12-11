package com.follow.clash.common

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class QuickActionAuthTest {

    @Test
    fun flutterUiVisibilityHookTracksForegroundStateAtomically() {
        try {
            assertFalse(ServiceRuntimeHooks.isFlutterUiVisible())
            ServiceRuntimeHooks.setFlutterUiVisible(true)
            assertTrue(ServiceRuntimeHooks.isFlutterUiVisible())
            ServiceRuntimeHooks.setFlutterUiVisible(false)
            assertFalse(ServiceRuntimeHooks.isFlutterUiVisible())
        } finally {
            ServiceRuntimeHooks.setFlutterUiVisible(false)
        }
    }

    @Test
    fun getOrCreateTokenPersists128BitHexAndRegeneratesCorruptValues() {
        var stored: String? = null
        val created = QuickActionAuth.getOrCreateToken(
            readStored = { stored },
            writeStored = { stored = it },
        )
        assertEquals(32, created.length)
        assertTrue(QuickActionAuth.isValidTokenFormat(created))
        assertEquals(created, stored)

        val reused = QuickActionAuth.getOrCreateToken(
            readStored = { stored },
            writeStored = { stored = it },
        )
        assertEquals(created, reused)

        stored = "too-short"
        val regenerated = QuickActionAuth.getOrCreateToken(
            readStored = { stored },
            writeStored = { stored = it },
        )
        assertEquals(32, regenerated.length)
        assertTrue(QuickActionAuth.isValidTokenFormat(regenerated))
        assertTrue(QuickActionAuth.constantTimeTokenEquals(regenerated, stored))
        assertFalse(QuickActionAuth.constantTimeTokenEquals(regenerated, "00000000000000000000000000000000"))
        assertFalse(QuickActionAuth.constantTimeTokenEquals(regenerated, null))
    }

    @Test
    fun isCallerAuthorizedEnforcesUidTokenOrDefaultHomeLauncherOnly() {
        val validToken = "0123456789abcdef0123456789abcdef"

        // Same UID on API 34+ is authorized even without token
        assertTrue(
            QuickActionAuth.isCallerAuthorized(
                sdkInt = 34,
                myUid = 10250,
                launchedFromUid = 10250,
                expectedToken = validToken,
                intentToken = null,
                launchedFromPackage = null,
                defaultHomePackage = "com.sec.android.app.launcher",
            ),
        )

        // Same UID on API 33 is NOT trusted via launchedFromUid fallback
        assertFalse(
            QuickActionAuth.isCallerAuthorized(
                sdkInt = 33,
                myUid = 10250,
                launchedFromUid = 10250,
                expectedToken = validToken,
                intentToken = null,
                launchedFromPackage = "com.evil.app",
                defaultHomePackage = "com.sec.android.app.launcher",
            ),
        )

        // Matching secret token is authorized on all API levels
        assertTrue(
            QuickActionAuth.isCallerAuthorized(
                sdkInt = 31,
                myUid = 10250,
                launchedFromUid = -1,
                expectedToken = validToken,
                intentToken = validToken,
                launchedFromPackage = null,
                defaultHomePackage = "com.sec.android.app.launcher",
            ),
        )

        // Legacy pinned shortcut from the device's default Home Launcher is authorized
        assertTrue(
            QuickActionAuth.isCallerAuthorized(
                sdkInt = 34,
                myUid = 10250,
                launchedFromUid = 10111,
                expectedToken = validToken,
                intentToken = null,
                launchedFromPackage = "com.sec.android.app.launcher",
                defaultHomePackage = "com.sec.android.app.launcher",
            ),
        )

        // ResolverActivity ("android") and third-party apps without token are rejected
        assertFalse(
            QuickActionAuth.isCallerAuthorized(
                sdkInt = 34,
                myUid = 10250,
                launchedFromUid = 10333,
                expectedToken = validToken,
                intentToken = "deadbeef",
                launchedFromPackage = "android",
                defaultHomePackage = "android",
            ),
        )
        assertFalse(
            QuickActionAuth.isCallerAuthorized(
                sdkInt = 34,
                myUid = 10250,
                launchedFromUid = 10333,
                expectedToken = validToken,
                intentToken = null,
                launchedFromPackage = "com.thirdparty.untrusted",
                defaultHomePackage = "com.google.android.apps.nexuslauncher",
            ),
        )
    }
}
