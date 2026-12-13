import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sections.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

const _appChannel = MethodChannel('$packageName/app');
const _grantCmd =
    'pm grant $packageName android.permission.WRITE_SECURE_SETTINGS';
const _adbGrantCmd = 'adb shell $_grantCmd';

Map<String, Object?> _statusMap({
  required bool hasPermission,
  required bool hidden,
}) {
  return <String, Object?>{
    'supported': true,
    'sdkInt': 34,
    'hasWriteSecureSettings': hasPermission,
    'developerOptionsEnabled': true,
    'usbDebuggingEnabled': !hidden,
    'wirelessDebuggingEnabled': false,
    'exposedCount': hidden ? 0 : 2,
    'isBankSafe': hidden,
    'debugOnlyHidden': hidden,
    'stealthMode': 'debug_only',
    'stealthActive': hidden,
    'grantCommand': _grantCmd,
    'adbGrantCommand': _adbGrantCmd,
  };
}

Future<ProviderContainer> _pumpBankSheet(
  WidgetTester tester, {
  required Widget child,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [mobileAppPluginProvider.overrideWithValue(App())],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(390, 844);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        locale: const Locale('en'),
        child: SheetProvider(type: SheetType.bottomSheet, child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUp(() async {
    await mockPreferences();
    loadAppLocalizations(const Locale('en'));
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('BankPrivacySheet shows one-time setup, copies commands, '
      'respects bottom insets and 44dp targets, and rechecks permission', (
    tester,
  ) async {
    var hasPermission = false;
    var statusCalls = 0;
    var enableAttempts = 0;
    var openDevSettingsCalls = 0;
    final copied = <String>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<Object?, Object?>;
            copied.add(args['text']?.toString() ?? '');
          }
          return null;
        });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, (call) async {
          switch (call.method) {
            case 'getBankPrivacyStatus':
              statusCalls++;
              return _statusMap(hasPermission: hasPermission, hidden: false);
            case 'enableBankPrivacy':
              enableAttempts++;
              return <String, Object?>{
                'ok': false,
                'permissionRequired': true,
                'grantCommand': _grantCmd,
                'adbGrantCommand': _adbGrantCmd,
                'error': 'One-time permission required',
                'message': '',
                'status': _statusMap(hasPermission: false, hidden: false),
              };
            case 'openDeveloperOptions':
              openDevSettingsCalls++;
              return true;
            default:
              return null;
          }
        });

    await _pumpBankSheet(tester, child: const BankPrivacySheet());

    final scrollFinder = find.byType(CustomScrollView);
    final bodyContext = tester.element(scrollFinder);
    final l10n = AppLocalizations.of(bodyContext);
    final sliverPadding = tester.widget<SliverPadding>(
      find.byType(SliverPadding),
    );
    expect(bodyContext.bottomInset, 16);
    expect(sliverPadding.padding.resolve(TextDirection.ltr).bottom, 36);

    expect(find.text(l10n.bankPrivacyPermissionMissing), findsWidgets);
    expect(find.text(_adbGrantCmd), findsOneWidget);

    await tester.tap(find.text(l10n.bankPrivacyToggleTitle));
    await tester.pumpAndSettle();
    expect(enableAttempts, 1);
    expect(find.text(l10n.bankPrivacyStatusExposed(2)), findsOneWidget);
    expect(find.text(l10n.bankPrivacySetupSection), findsOneWidget);

    final copyAdbButton = find.widgetWithText(
      FilledButton,
      l10n.bankPrivacyCopyAdbCommand,
    );
    await tester.scrollUntilVisible(
      copyAdbButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(copyAdbButton),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(copyAdbButton).height, greaterThanOrEqualTo(44));
    await tester.tap(copyAdbButton);
    await tester.pumpAndSettle();
    expect(copied, contains(_adbGrantCmd));

    final copyShellButton = find.widgetWithText(
      OutlinedButton,
      l10n.bankPrivacyCopyShellCommand,
    );
    await Scrollable.ensureVisible(
      tester.element(copyShellButton),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(copyShellButton).height, greaterThanOrEqualTo(44));
    await tester.tap(copyShellButton);
    await tester.pumpAndSettle();
    expect(copied, contains(_grantCmd));

    final recheckButton = find.widgetWithText(
      OutlinedButton,
      l10n.bankPrivacyRecheckPermission,
    );
    await Scrollable.ensureVisible(
      tester.element(recheckButton),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(recheckButton).height, greaterThanOrEqualTo(44));
    hasPermission = true;
    await tester.tap(recheckButton);
    await tester.pumpAndSettle();

    expect(statusCalls, greaterThanOrEqualTo(2));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text(l10n.bankPrivacyPermissionGranted), findsOneWidget);
    expect(find.text(l10n.bankPrivacySetupSection), findsNothing);

    final devSettingsRow = find.text(l10n.bankPrivacyOpenDevSettings);
    await tester.scrollUntilVisible(
      devSettingsRow,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(devSettingsRow),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(devSettingsRow);
    await tester.pumpAndSettle();
    expect(openDevSettingsCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('BankPrivacySheet toggles Bank Privacy on and off when '
      'permission is granted', (tester) async {
    var hidden = false;
    final methods = <String>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, (call) async {
          methods.add(call.method);
          switch (call.method) {
            case 'getBankPrivacyStatus':
              return _statusMap(hasPermission: true, hidden: hidden);
            case 'enableBankPrivacy':
              hidden = true;
              return <String, Object?>{
                'ok': true,
                'permissionRequired': false,
                'grantCommand': _grantCmd,
                'adbGrantCommand': _adbGrantCmd,
                'message': 'Debugging hidden for banking',
                'error': '',
                'status': _statusMap(hasPermission: true, hidden: true),
              };
            case 'disableBankPrivacy':
              hidden = false;
              return <String, Object?>{
                'ok': true,
                'permissionRequired': false,
                'grantCommand': _grantCmd,
                'adbGrantCommand': _adbGrantCmd,
                'message': 'Developer Options restored',
                'error': '',
                'status': _statusMap(hasPermission: true, hidden: false),
              };
            default:
              return null;
          }
        });

    await _pumpBankSheet(tester, child: const BankPrivacySheet());
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    expect(find.text(l10n.bankPrivacyStatusExposed(2)), findsOneWidget);
    expect(find.text(l10n.bankPrivacySetupSection), findsNothing);

    await tester.tap(find.text(l10n.bankPrivacyToggleTitle));
    await tester.pumpAndSettle();
    expect(hidden, isTrue);
    expect(find.text(l10n.bankPrivacyStatusSafe), findsOneWidget);

    await tester.tap(find.text(l10n.bankPrivacyToggleTitle));
    await tester.pumpAndSettle();
    expect(hidden, isFalse);
    expect(find.text(l10n.bankPrivacyStatusExposed(2)), findsOneWidget);
    expect(methods, containsAll(['enableBankPrivacy', 'disableBankPrivacy']));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SmartHubQuickActionsSection opens BankPrivacySheet', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, (call) async {
          if (call.method == 'getBankPrivacyStatus') {
            return _statusMap(hasPermission: true, hidden: false);
          }
          return null;
        });

    await _pumpBankSheet(
      tester,
      child: const Scaffold(
        title: 'Smart Hub',
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SmartHubQuickActionsSection(
                profile: null,
                showBankPrivacy: true,
              ),
            ),
          ],
        ),
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(SmartHubQuickActionsSection)),
    );

    await tester.scrollUntilVisible(
      find.text(l10n.bankPrivacyTitle),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(l10n.bankPrivacyTitle));
    await tester.pumpAndSettle();

    expect(find.byType(BankPrivacySheet), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'BankPrivacyGuardSection prompts to turn on guard when Usage Access granted without Persistent Guard',
    (tester) async {
      final toggled = <bool>[];
      var guardEnabled = false;

      Widget buildHarness() => Scaffold(
        title: 'Guard Test',
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: StatefulBuilder(
                builder: (context, setState) {
                  final status = BankPrivacyStatus(
                    supported: true,
                    sdkInt: 34,
                    hasWriteSecureSettings: true,
                    developerOptionsEnabled: true,
                    usbDebuggingEnabled: true,
                    wirelessDebuggingEnabled: false,
                    exposedCount: 2,
                    isBankSafe: false,
                    debugOnlyHidden: false,
                    stealthMode: 'debug_only',
                    stealthActive: false,
                    grantCommand: _grantCmd,
                    adbGrantCommand: _adbGrantCmd,
                    hasUsageStatsPermission: true,
                    persistentGuardEnabled: guardEnabled,
                    hasNotificationPermission: true,
                  );
                  return BankPrivacyGuardSection(
                    status: status,
                    loading: false,
                    busy: false,
                    onToggleGuard: (value) {
                      toggled.add(value);
                      setState(() => guardEnabled = value);
                    },
                    onOpenAppSettings: () {},
                    onGrantUsageAccess: () {},
                  );
                },
              ),
            ),
          ],
        ),
      );

      await _pumpBankSheet(tester, child: buildHarness());
      final l10n = AppLocalizations.of(
        tester.element(find.byType(BankPrivacyGuardSection)),
      );

      expect(find.text(l10n.bankPrivacyGuardUsageNeedGuard), findsOneWidget);
      expect(find.text(l10n.bankPrivacyGuardUsageReady), findsNothing);

      await tester.tap(find.text(l10n.bankPrivacyGuardUsageTitle));
      await tester.pumpAndSettle();

      expect(toggled, [true]);
      expect(find.text(l10n.bankPrivacyGuardUsageReady), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    },
  );
}
