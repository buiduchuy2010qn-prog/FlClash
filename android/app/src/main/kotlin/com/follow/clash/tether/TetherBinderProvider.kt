package com.follow.clash.tether

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.net.Uri
import android.os.Binder
import android.os.Bundle
import android.os.Process

class TetherBinderProvider : ContentProvider() {
    override fun onCreate(): Boolean = true

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle? {
        if (method != METHOD_DELIVER_BINDER) return null
        val uid = Binder.getCallingUid()
        if (!isAuthorizedCallerUid(uid, Process.myUid())) return null
        val ctx = context?.applicationContext ?: return null
        if (!AdbHelperRegistry.matches(ctx, arg)) return null
        val binder = extras?.getBinder(AdbHelperRegistry.KEY_BINDER) ?: return null
        AdbHelperRegistry.accept(binder)
        return Bundle().apply { putBoolean(KEY_OK, true) }
    }

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?,
    ): Cursor? = null

    override fun getType(uri: Uri): String? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?,
    ): Int = 0

    companion object {
        const val METHOD_DELIVER_BINDER = "deliverBinder"
        const val KEY_OK = "ok"

        internal fun isAuthorizedCallerUid(callingUid: Int, myUid: Int): Boolean =
            callingUid == Process.SHELL_UID ||
                callingUid == Process.ROOT_UID ||
                (myUid > 0 && callingUid == myUid)
    }
}
