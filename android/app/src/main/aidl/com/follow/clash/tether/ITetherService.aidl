package com.follow.clash.tether;

import android.os.IBinder;
import android.os.ParcelFileDescriptor;

interface ITetherService {
    void bindParentDeath(IBinder clientToken);
    ParcelFileDescriptor startTetherTun(boolean includeUsb, int mtu);
    void stopTether();
    boolean isTetheringActive();
    boolean isWifiHotspotActive();
    String getLastError();
    int getContractVersion();
    void attachClient(IBinder client);
    void destroyService();
    boolean respawnFromApk(String apkPath, String libPath, String packageName, String secret);
    String getConnectedClientsJson();
    String getClientTrafficStatsJson();
    boolean setBlockedClientMacs(in String[] macs);
    String getBlockedClientMacsJson();
    boolean isClientBlockingSupported();
    String getSoftApConfigJson();
    boolean updateSoftApConfig(String ssid, String passphrase, boolean hidden);
    String getUpstreamStatusJson();
    boolean grantWriteSecureSettings(String packageName);
    boolean applyDeveloperSettings(int devEnabled, int adbEnabled, int adbWifiEnabled);
    String resetCellularNetwork(boolean airplaneMode, int holdMs);
    ParcelFileDescriptor prepareTestTun(int mtu);
    boolean activateTetherHotspot(boolean includeUsb);
    boolean updateSoftApConfigEx(String ssid, String passphrase, boolean hidden, int band, int securityType, int wifi6Mode);
}
