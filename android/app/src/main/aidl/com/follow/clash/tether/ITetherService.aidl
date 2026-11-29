package com.follow.clash.tether;

import android.os.ParcelFileDescriptor;

interface ITetherService {
    void bindParentDeath(IBinder clientToken);
    ParcelFileDescriptor startTetherTun(boolean includeUsb, int mtu);
    void stopTether();
    boolean isTetheringActive();
    boolean isWifiHotspotActive();
    String getLastError();
}
