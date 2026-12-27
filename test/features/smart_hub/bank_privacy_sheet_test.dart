import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

class _MockApp extends Mock implements App {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'selecting mode while stealth inactive only persists preference',
    (tester) async {
      final mockApp = _MockApp();
      const baseStatus = BankPrivacyStatus(
        supported: true,
        sdkInt: 35,
        hasWriteSecureSettings: true,
        developerOptionsEnabled: true,
        usbDebuggingEnabled: false,
        wirelessDebuggingEnabled: false,
        exposedCount: 1,
        isBankSafe: false,
        debugOnlyHidden: true,
        hotspotSafeHidden: false,
        stealthMode: 'debug_only',
        stealthActive: false,
        hasSnapshot: false,
        grantCommand: defaultBankGrantCommand,
        adbGrantCommand: defaultBankAdbGrantCommand,
      );

      when(
        () => mockApp.getBankPrivacyStatus(),
      ).thenAnswer((_) async => baseStatus);
      when(() => mockApp.setBankStealthModePreference('full')).thenAnswer(
        (_) async => const BankPrivacyResult(
          ok: true,
          permissionRequired: false,
          grantCommand: defaultBankGrantCommand,
          adbGrantCommand: defaultBankAdbGrantCommand,
          status: BankPrivacyStatus(
            supported: true,
            sdkInt: 35,
            hasWriteSecureSettings: true,
            developerOptionsEnabled: true,
            usbDebuggingEnabled: false,
            wirelessDebuggingEnabled: false,
            exposedCount: 1,
            isBankSafe: false,
            debugOnlyHidden: true,
            hotspotSafeHidden: false,
            stealthMode: 'full',
            stealthActive: false,
            hasSnapshot: false,
            grantCommand: defaultBankGrantCommand,
            adbGrantCommand: defaultBankAdbGrantCommand,
          ),
        ),
      );
      when(
        () => mockApp.setBankStealthModePreference('keep_hotspot'),
      ).thenAnswer(
        (_) async => const BankPrivacyResult(
          ok: true,
          permissionRequired: false,
          grantCommand: defaultBankGrantCommand,
          adbGrantCommand: defaultBankAdbGrantCommand,
          status: BankPrivacyStatus(
            supported: true,
            sdkInt: 35,
            hasWriteSecureSettings: true,
            developerOptionsEnabled: true,
            usbDebuggingEnabled: false,
            wirelessDebuggingEnabled: false,
            exposedCount: 1,
            isBankSafe: false,
            debugOnlyHidden: true,
            hotspotSafeHidden: false,
            stealthMode: 'keep_hotspot',
            stealthActive: false,
            hasSnapshot: false,
            grantCommand: defaultBankGrantCommand,
            adbGrantCommand: defaultBankAdbGrantCommand,
          ),
        ),
      );

      tester.view
        ..physicalSize = const Size(420, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
      container.read(packagesProvider.notifier).value = const [
        Package(
          packageName: 'com.VCB',
          label: 'VCB',
          system: false,
          internet: true,
          lastUpdateTime: 0,
        ),
      ];

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: BankPrivacySheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );

      await tester.tap(find.text(l.bankAdvancedFlagsSection).last);
      await tester.pumpAndSettle();

      await tester.tap(find.text(l.bankPrivacyModeFullTitle));
      await tester.pumpAndSettle();

      await tester.tap(find.text(l.bankPrivacyModeKeepHotspotTitle));
      await tester.pumpAndSettle();

      verify(() => mockApp.setBankStealthModePreference('full')).called(1);
      verify(
        () => mockApp.setBankStealthModePreference('keep_hotspot'),
      ).called(1);
      verifyNever(
        () => mockApp.enableBankPrivacy(
          mode: any(named: 'mode'),
          persistMode: any(named: 'persistMode'),
        ),
      );
      verifyNever(() => mockApp.disableBankPrivacy());
    },
  );
}
