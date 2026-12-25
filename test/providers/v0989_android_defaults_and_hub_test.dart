import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

void main() {
  setUp(() async {
    await mockPreferences({'version': 1});
    loadAppLocalizations(const Locale('en'));
  });

  group('Android smart defaults (Way A)', () {
    test(
      'enables all 5 zero-risk features by default on Android when unset',
      () async {
        final container = ProviderContainer(
          overrides: [androidSmartDefaultsProvider.overrideWithValue(true)],
        );
        addTearDown(container.dispose);

        expect(container.read(autoDecoySniProvider), isTrue);
        expect(container.read(autoSwitchNodeByNetworkProvider), isTrue);
        expect(container.read(autoFailoverProvider), isTrue);
        expect(container.read(autoTestAfterSubUpdateProvider), isTrue);
        expect(container.read(autoSortAfterDelayTestProvider), isTrue);

        expect(
          await container.read(autoDecoySniProvider.notifier).ensureHydrated(),
          isTrue,
        );
        expect(
          await container
              .read(autoSwitchNodeByNetworkProvider.notifier)
              .ensureHydrated(),
          isTrue,
        );
        expect(
          await container.read(autoFailoverProvider.notifier).ensureHydrated(),
          isTrue,
        );
        expect(
          await container
              .read(autoTestAfterSubUpdateProvider.notifier)
              .ensureHydrated(),
          isTrue,
        );
        expect(
          await container
              .read(autoSortAfterDelayTestProvider.notifier)
              .ensureHydrated(),
          isTrue,
        );
      },
    );

    test('respects explicit user OFF preferences on Android', () async {
      await mockPreferences({
        'version': 1,
        'auto_decoy_sni_v1': false,
        'auto_switch_node_by_network_v1': false,
        'smart_auto_failover_v2': false,
        'auto_test_after_sub_update_v1': false,
        'auto_sort_after_delay_test_v1': false,
      });

      final container = ProviderContainer(
        overrides: [androidSmartDefaultsProvider.overrideWithValue(true)],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(autoDecoySniProvider.notifier).ensureHydrated(),
        isFalse,
      );
      expect(
        await container
            .read(autoSwitchNodeByNetworkProvider.notifier)
            .ensureHydrated(),
        isFalse,
      );
      expect(
        await container.read(autoFailoverProvider.notifier).ensureHydrated(),
        isFalse,
      );
      expect(
        await container
            .read(autoTestAfterSubUpdateProvider.notifier)
            .ensureHydrated(),
        isFalse,
      );
      expect(
        await container
            .read(autoSortAfterDelayTestProvider.notifier)
            .ensureHydrated(),
        isFalse,
      );
    });

    test('single-device guard keeps autoFailover OFF on Android', () async {
      await mockPreferences({'version': 1, 'single_device_guard_v1': true});

      final container = ProviderContainer(
        overrides: [androidSmartDefaultsProvider.overrideWithValue(true)],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(autoFailoverProvider.notifier).ensureHydrated(),
        isFalse,
      );
    });

    test('keeps all 5 defaults OFF on Desktop', () async {
      final container = ProviderContainer(
        overrides: [androidSmartDefaultsProvider.overrideWithValue(false)],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(autoDecoySniProvider.notifier).ensureHydrated(),
        isFalse,
      );
      expect(
        await container
            .read(autoSwitchNodeByNetworkProvider.notifier)
            .ensureHydrated(),
        isFalse,
      );
      expect(
        await container.read(autoFailoverProvider.notifier).ensureHydrated(),
        isFalse,
      );
      expect(
        await container
            .read(autoTestAfterSubUpdateProvider.notifier)
            .ensureHydrated(),
        isFalse,
      );
      expect(
        await container
            .read(autoSortAfterDelayTestProvider.notifier)
            .ensureHydrated(),
        isFalse,
      );
    });
  });

  group('Privilege tier and TetherShareMode resolution', () {
    test(
      'resolveActivePrivilegeTier prioritizes root > adb > shizuku > basic',
      () {
        expect(
          resolveActivePrivilegeTier(
            const ShizukuTetherStatus(
              state: ShizukuState.ready,
              active: false,
              wifiHotspotActive: false,
              autoShareOnVpn: false,
              includeUsb: false,
              lastError: '',
              rootAvailable: true,
              adbDaemonAlive: true,
            ),
          ),
          ActivePrivilegeTier.root,
        );
        expect(
          resolveActivePrivilegeTier(
            const ShizukuTetherStatus.unsupported(),
            rootConfirmed: true,
          ),
          ActivePrivilegeTier.root,
        );
        expect(
          resolveActivePrivilegeTier(
            const ShizukuTetherStatus(
              state: ShizukuState.ready,
              active: false,
              wifiHotspotActive: false,
              autoShareOnVpn: false,
              includeUsb: false,
              lastError: '',
              privilegeMode: 'adb',
              adbDaemonAlive: true,
            ),
          ),
          ActivePrivilegeTier.adb,
        );
        expect(
          resolveActivePrivilegeTier(
            const ShizukuTetherStatus(
              state: ShizukuState.ready,
              active: false,
              wifiHotspotActive: false,
              autoShareOnVpn: false,
              includeUsb: false,
              lastError: '',
              privilegeMode: 'shizuku',
            ),
          ),
          ActivePrivilegeTier.shizuku,
        );
        expect(
          resolveActivePrivilegeTier(const ShizukuTetherStatus.unsupported()),
          ActivePrivilegeTier.basic,
        );
      },
    );

    test(
      'availableTetherShareModes always lists all 3 modes & default matches SDK/Root',
      () {
        const allThree = [
          TetherShareMode.autoTesttun,
          TetherShareMode.rootIptables,
          TetherShareMode.proxyLan,
        ];
        expect(availableTetherShareModes(hasRoot: true, sdkInt: 29), allThree);
        expect(
          resolveDefaultTetherShareMode(
            hasRoot: true,
            sdkInt: 29,
            testtunActive: false,
            rootIptablesActive: false,
          ),
          TetherShareMode.rootIptables,
        );

        expect(availableTetherShareModes(hasRoot: false, sdkInt: 29), allThree);
        expect(
          resolveDefaultTetherShareMode(
            hasRoot: false,
            sdkInt: 29,
            testtunActive: false,
            rootIptablesActive: false,
          ),
          TetherShareMode.proxyLan,
        );

        expect(availableTetherShareModes(hasRoot: true, sdkInt: 34), allThree);
        expect(
          resolveDefaultTetherShareMode(
            hasRoot: true,
            sdkInt: 34,
            testtunActive: false,
            rootIptablesActive: false,
          ),
          TetherShareMode.autoTesttun,
        );
        expect(
          resolveDefaultTetherShareMode(
            hasRoot: true,
            sdkInt: 34,
            testtunActive: false,
            rootIptablesActive: true,
          ),
          TetherShareMode.rootIptables,
        );

        expect(availableTetherShareModes(hasRoot: false, sdkInt: 34), allThree);
        expect(
          resolveTetherModeAccess(
            TetherShareMode.rootIptables,
            status: const ShizukuTetherStatus.unsupported(),
            hasRoot: false,
          ).readiness,
          TetherModeReadiness.needsPermission,
        );
        expect(
          resolveTetherModeAccess(
            TetherShareMode.autoTesttun,
            status: const ShizukuTetherStatus(
              state: ShizukuState.notInstalled,
              active: false,
              wifiHotspotActive: false,
              autoShareOnVpn: false,
              includeUsb: false,
              lastError: '',
              sdkInt: 29,
            ),
            hasRoot: false,
          ).readiness,
          TetherModeReadiness.unsupportedSdk,
        );
        expect(
          resolveTetherModeAccess(
            TetherShareMode.proxyLan,
            status: const ShizukuTetherStatus.unsupported(),
            hasRoot: false,
          ).isReady,
          isTrue,
        );
      },
    );

    testWidgets(
      'SystemPrivilegeOverviewSection renders active tier and fires Root check',
      (tester) async {
        var checks = 0;
        var autoGrants = 0;
        await tester.pumpWidget(
          TestApp(
            locale: const Locale('en'),
            child: SingleChildScrollView(
              child: SystemPrivilegeOverviewSection(
                tetherStatus: const ShizukuTetherStatus(
                  state: ShizukuState.ready,
                  active: false,
                  wifiHotspotActive: false,
                  autoShareOnVpn: false,
                  includeUsb: false,
                  lastError: '',
                  privilegeMode: 'root',
                  rootAvailable: true,
                  sdkInt: 29,
                  batteryUnrestricted: true,
                ),
                bankStatus: const BankPrivacyStatus.unsupported(),
                rootConfirmed: true,
                checkingRoot: false,
                hasLocationPermission: false,
                canInstallOta: true,
                onCheckRoot: () => checks++,
                onAutoGrantSpecial: () => autoGrants++,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Root (su) · Full access'), findsOneWidget);
        expect(find.text('Transparent Hotspot VPN'), findsOneWidget);
        expect(
          find.text('Hotspot SSID, 2.4/5GHz Band & Wi-Fi 6'),
          findsOneWidget,
        );
        expect(find.text('Hotspot MAC Block & Quotas'), findsOneWidget);
        expect(find.text('Auto 4G/5G IP Reset'), findsOneWidget);
        expect(find.text('Auto Bank Privacy Stealth'), findsOneWidget);
        expect(find.text('Install MITM System CA Certificate'), findsOneWidget);
        expect(find.text('Android system permissions'), findsOneWidget);
        expect(find.text('Unrestricted battery'), findsOneWidget);
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.text('Usage access (Bank alerts)'), findsOneWidget);
        expect(find.text('Location (Wi-Fi SSID)'), findsOneWidget);
        expect(find.text('Install unknown apps (OTA)'), findsOneWidget);

        await tester.tap(find.text('Check / Request Root (su)'));
        await tester.tap(find.text('Auto-grant special permissions (1-tap)'));
        await tester.pump();
        expect(checks, 1);
        expect(autoGrants, 1);
      },
    );
  });
}
