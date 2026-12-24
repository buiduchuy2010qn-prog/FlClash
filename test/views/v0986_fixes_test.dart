import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/plugins/app_bank_models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/quick_control.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

void main() {
  setUp(() async {
    await mockPreferences({'version': 1});
  });

  test(
    'BankPrivacyStatus treats temporary active stealth session as hidden even when saved mode is keep_hotspot',
    () {
      final status = BankPrivacyStatus.fromMap({
        'supported': true,
        'sdkInt': 34,
        'hasWriteSecureSettings': true,
        'developerOptionsEnabled': true,
        'usbDebuggingEnabled': false,
        'wirelessDebuggingEnabled': false,
        'waitForDebuggerEnabled': false,
        'exposedCount': 1,
        'isBankSafe': false,
        'debugOnlyHidden': true,
        'hotspotSafeHidden': false,
        'stealthMode': 'keep_hotspot',
        'activeStealthMode': 'debug_only',
        'stealthActive': true,
        'grantCommand': defaultBankGrantCommand,
        'adbGrantCommand': defaultBankAdbGrantCommand,
      });

      expect(status.stealthMode, 'keep_hotspot');
      expect(status.activeStealthMode, 'debug_only');
      expect(status.isHiddenForCurrentMode, isTrue);
    },
  );

  test(
    'Applying TLS evasion before SNI override never leaks real VPS server as auto decoy SNI',
    () {
      final rawConfig = <String, dynamic>{
        'proxies': [
          {
            'name': 'VPS-Normal',
            'type': 'vless',
            'server': 'sg1.myvpn.com',
            'port': 443,
            'tls': true,
            'servername': 'sg1.myvpn.com',
          },
          {
            'name': 'SIM-0D-Viettel',
            'type': 'vless',
            'server': 'lq.viettel.vn',
            'port': 443,
            'tls': true,
            'servername': 'real.vps.example.com',
          },
        ],
      };

      final evaded = applyTlsEvasionToRawConfig(
        rawConfig,
        const TlsEvasionSettings(autoDecoySni: true),
      ).config;
      final finalConfig = applySniOverrideToRawConfig(
        evaded,
        'override.viettel.vn',
      ).config;
      final proxies = (finalConfig['proxies'] as List).cast<Map>();

      // Normal VPS must NOT have decoy-opts leaking its real VPS domain.
      expect(proxies[0]['servername'], 'override.viettel.vn');
      expect(proxies[0]['decoy-opts'], isNull);

      // 0d SIM node still preserves its zero-rated bug host as decoy SNI.
      expect(proxies[1]['servername'], 'override.viettel.vn');
      expect((proxies[1]['decoy-opts'] as Map)['sni'], 'lq.viettel.vn');
    },
  );

  test(
    'optimizeAndroid4gConfig honors allowIpv6=true instead of locking domain proxies to ipv4',
    () {
      final rawConfig = <String, dynamic>{
        'proxies': [
          {
            'name': 'Domain-Node',
            'type': 'vless',
            'server': 'dualstack.example.com',
            'port': 443,
          },
        ],
      };

      final ipv6Enabled = optimizeAndroid4gConfig(
        rawConfig,
        isAndroid: true,
        allowIpv6: true,
      );
      final ipv6Proxies = (ipv6Enabled['proxies'] as List).cast<Map>();
      expect(ipv6Enabled['ipv6'], isTrue);
      expect(ipv6Proxies.first['ip-version'], isNull);

      final ipv6Disabled = optimizeAndroid4gConfig(
        rawConfig,
        isAndroid: true,
        allowIpv6: false,
      );
      final ipv4Proxies = (ipv6Disabled['proxies'] as List).cast<Map>();
      expect(ipv4Proxies.first['ip-version'], 'ipv4');
    },
  );

  testWidgets(
    'QuickControlCard and ToolsView reflect customDecoySni and tlsFragment even when autoDecoySni is OFF',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(390, 844);

      await container.read(autoDecoySniProvider.notifier).ensureHydrated();
      await container.read(customDecoySniProvider.notifier).ensureHydrated();
      await container.read(tlsFragmentProvider.notifier).ensureHydrated();

      container.read(autoDecoySniProvider.notifier).value = false;
      container.read(customDecoySniProvider.notifier).value = 'free.viettel.vn';
      container.read(tlsFragmentProvider.notifier).value = false;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: Center(
              child: SizedBox(
                width: 360,
                height: 220,
                child: QuickControlCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Decoy'), findsOneWidget);

      container.read(customDecoySniProvider.notifier).value = '';
      container.read(tlsFragmentProvider.notifier).value = true;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(locale: Locale('en'), child: ToolsView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Fragment ON'), findsOneWidget);
    },
  );
}
