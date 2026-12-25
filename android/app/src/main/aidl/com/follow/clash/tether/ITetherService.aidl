package com.follow.clash.tether;

import android.os.IBinder;
import android.os.ParcelFileDescriptor;

interface ITetherService {
    void bindParentDeath(IBinder clientToken) = 0;
    ParcelFileDescriptor startTetherTun(boolean includeUsb, int mtu) = 1;
    void stopTether() = 2;
    boolean isTetheringActive() = 3;
    boolean isWifiHotspotActive() = 4;
    String getLastError() = 5;
    int getContractVersion() = 6;
    void attachClient(IBinder client) = 7;
    void destroyService() = 8;
    boolean respawnFromApk(String apkPath, String libPath, String packageName, String secret) = 9;
    String getConnectedClientsJson() = 10;
    String getClientTrafficStatsJson() = 11;
    boolean setBlockedClientMacs(in String[] macs) = 12;
    String getBlockedClientMacsJson() = 13;
    boolean isClientBlockingSupported() = 14;
    String getSoftApConfigJson() = 15;
    boolean updateSoftApConfig(String ssid, String passphrase, boolean hidden) = 16;
    String getUpstreamStatusJson() = 17;
    boolean grantWriteSecureSettings(String packageName) = 18;
    boolean applyDeveloperSettings(int devEnabled, int adbEnabled, int adbWifiEnabled) = 19;
    String resetCellularNetwork(boolean airplaneMode, int holdMs) = 20;
    ParcelFileDescriptor prepareTestTun(int mtu) = 21;
    boolean activateTetherHotspot(boolean includeUsb) = 22;
    boolean updateSoftApConfigEx(String ssid, String passphrase, boolean hidden, int band, int securityType, int wifi6Mode) = 23;
    boolean startSystemWifiHotspot() = 24;
    boolean stopSystemWifiHotspot() = 25;
    boolean activateTetherHotspotAttachOnly(boolean includeUsb) = 26;
    void detachTetherKeepHotspot() = 27;
    void destroy() = 16777114;
}
