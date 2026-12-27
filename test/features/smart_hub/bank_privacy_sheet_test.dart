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

BankPrivacyStatus _inactiveManualOffStatus({
  String stealthMode = 'debug_only',
}) {
  return BankPrivacyStatus(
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
    stealthMode: stealthMode,
    stealthActive: false,
    hasSnapshot: false,
    grantCommand: defaultBankGrantCommand,
    adbGrantCommand: defaultBankAdbGrantCommand,
  );
}

BankPrivacyResult _modePrefResult(String mode) {
  return BankPrivacyResult(
    ok: true,
    permissionRequired: false,
    grantCommand: defaultBankGrantCommand,
    adbGrantCommand: defaultBankAdbGrantCommand,
    status: _inactiveManualOffStatus(stealthMode: mode),
  );
}

Future<AppLocalizations> _pumpBankPrivacySheet(
  WidgetTester tester,
  _MockApp mockApp,
) async {
  tester.view
    ..physicalSize = const Size(420, 4200)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(420, 4200);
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
  return AppLocalizations.of(tester.element(find.byType(CustomScrollView)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('selecting mode while stealth inactive only persists pref', (
    tester,
  ) async {
    final mockApp = _MockApp();
    when(
      () => mockApp.getBankPrivacyStatus(),
    ).thenAnswer((_) async => _inactiveManualOffStatus());
    when(
      () => mockApp.setBankStealthModePreference('full'),
    ).thenAnswer((_) async => _modePrefResult('full'));
    when(
      () => mockApp.setBankStealthModePreference('keep_hotspot'),
    ).thenAnswer((_) async => _modePrefResult('keep_hotspot'));

    final l = await _pumpBankPrivacySheet(tester, mockApp);
    final advSection = find.text(l.bankAdvancedFlagsSection).last;
    await tester.ensureVisible(advSection);
    await tester.tap(advSection);
    await tester.pumpAndSettle();
    final fullMode = find.text(l.bankPrivacyModeFullTitle);
    await tester.ensureVisible(fullMode);
    await tester.tap(fullMode);
    await tester.pumpAndSettle();
    final keepHotspotMode = find.text(l.bankPrivacyModeKeepHotspotTitle);
    await tester.ensureVisible(keepHotspotMode);
    await tester.tap(keepHotspotMode);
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
  });
}
