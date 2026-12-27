import 'dart:async';

import 'package:fl_clash/common/common.dart';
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
import 'package:mocktail/mocktail.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

class _MockApp extends Mock implements App {}

class _StubSetupAction extends SetupAction {
  var applyCalls = 0;
  var startCalls = 0;
  var nextResult = true;
  Object? nextError;
  Completer<bool>? pendingApply;

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    startCalls++;
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return true;
  }

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    applyCalls++;
    final pending = pendingApply;
    if (pending != null) {
      return pending.future;
    }
    final error = nextError;
    if (error != null) {
      Error.throwWithStackTrace(error, StackTrace.current);
    }
    return nextResult;
  }
}

Future<ProviderContainer> _pumpTetherSheet(
  WidgetTester tester, {
  required Widget child,
  _StubSetupAction? setupAction,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      if (setupAction != null)
        setupActionProvider.overrideWith(() => setupAction),
    ],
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
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test(
    'formatLanProxyEndpoint & formatProxyLanUrl handle IPv6, encoded auth & masking',
    () {
      expect(
        formatLanProxyEndpoint(' 192.168.43.1 ', 7890),
        'http://192.168.43.1:7890',
      );
      expect(
        formatLanProxyEndpoint(
          '192.168.43.1',
          7890,
          scheme: LanProxyScheme.socks5,
        ),
        'socks5://192.168.43.1:7890',
      );
      expect(
        formatProxyLanUrl(
          scheme: 'http',
          host: 'fd00::1',
          port: 7890,
          authEnabled: true,
          username: 'user@lan',
          password: 'p@ss:w/rd#1',
        ),
        'http://user%40lan:p%40ss%3Aw%2Frd%231@[fd00::1]:7890',
      );
      expect(
        formatProxyLanUrl(
          scheme: 'socks5',
          host: '192.168.43.1',
          port: 7890,
          authEnabled: true,
          username: 'admin',
          password: 'secret',
          masked: true,
        ),
        'socks5://admin:$maskedSensitiveValue@$maskedSensitiveValue:7890',
      );
    },
  );

  test(
    'mergeAndroidProxyAddresses filters polluted/link-local IPs and avoids fabricating gateway',
    () {
      expect(
        mergeAndroidProxyAddresses(
          lanGatewayIp: '',
          localIp: '172.19.0.1',
          addresses: const [
            'fe80::1%wlan0',
            '::1',
            'fd00::1',
            '127.0.0.1',
            '169.254.10.2',
            '198.18.0.1',
            '198.19.0.2',
            '100.64.1.2',
          ],
        ),
        isEmpty,
      );
      expect(
        mergeAndroidProxyAddresses(
          lanGatewayIp: '192.168.43.1',
          localIp: '10.22.0.5',
          addresses: const ['10.0.0.5', '192.168.1.40', 'fe80::1'],
        ),
        ['192.168.43.1', '192.168.1.40', '10.0.0.5'],
      );
    },
  );

  test(
    'TetherClientClockTracker keeps monotonic floor while root iptables is active',
    () {
      final tracker = TetherClientClockTracker();
      const client = TetherConnectedClient(
        ip: '192.168.43.10',
        mac: 'aa:bb:cc:dd:ee:01',
        hostname: 'Phone',
        onlineSeconds: 10,
      );
      const rootOnlyStatus = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: true,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        connectedClients: [client],
      );
      expect(tracker.extraSecondsFor(client, 3), 3);
      tracker.syncWithStatus(rootOnlyStatus, rootActive: true);
      expect(tracker.extraSecondsFor(client, 0), 3);
      tracker.syncWithStatus(rootOnlyStatus, rootActive: false);
      expect(tracker.extraSecondsFor(client, 0), 0);
    },
  );

  test(
    'resolveTetherPermissionHint prioritizes Android 11+ on rooted Android 10 SoftAP',
    () {
      final l = lookupAppLocalizations(const Locale('en'));
      expect(
        resolveTetherPermissionHint(
          l,
          mode: TetherShareMode.rootIptables,
          sdkInt: 29,
          hasRoot: true,
          requiresAndroid11: true,
        ),
        l.tetherGuideLegacyTitle,
      );
      expect(
        resolveTetherPermissionHint(
          l,
          mode: TetherShareMode.rootIptables,
          sdkInt: 29,
          hasRoot: false,
          requiresAndroid11: false,
        ),
        l.tetherGuideRootLockedTitle,
      );
    },
  );

  testWidgets('TetherHubSheet toggles allowLan, checks insets and targets, '
      'copies values, and opens QR sheet', (tester) async {
    final copied = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<Object?, Object?>;
            copied.add(args['text']?.toString() ?? '');
          }
          return null;
        });

    final setupAction = _StubSetupAction();
    final container = await _pumpTetherSheet(
      tester,
      setupAction: setupAction,
      child: TetherHubSheet(
        loadLanAddresses: () async => const ['192.168.43.1'],
      ),
    );

    final scrollFinder = find.byType(CustomScrollView);
    final bodyContext = tester.element(scrollFinder);
    final l10n = AppLocalizations.of(bodyContext);
    final sliverPadding = tester.widget<SliverPadding>(
      find.byType(SliverPadding),
    );
    expect(bodyContext.bottomInset, 16);
    expect(sliverPadding.padding.resolve(TextDirection.ltr).bottom, 36);

    expect(find.text('192.168.43.1'), findsOneWidget);
    expect(find.text('7890'), findsOneWidget);
    expect(find.text('http://192.168.43.1:7890'), findsOneWidget);

    final allowLanTile = find.ancestor(
      of: find.text(l10n.allowLan),
      matching: find.byType(ListItem),
    );
    expect(tester.getSize(allowLanTile).height, greaterThanOrEqualTo(44));

    await tester.tap(find.text(l10n.allowLan));
    await tester.pumpAndSettle();
    expect(container.read(patchClashConfigProvider).allowLan, isTrue);
    expect(setupAction.applyCalls, 1);
    expect(setupAction.startCalls, 1);
    expect(find.text(l10n.tetherStatusReady), findsOneWidget);

    await tester.tap(find.text('192.168.43.1'));
    await tester.pumpAndSettle();
    expect(copied, contains('192.168.43.1'));

    await tester.tap(find.text('7890'));
    await tester.pumpAndSettle();
    expect(copied, contains('7890'));

    final copyButton = find.widgetWithText(
      OutlinedButton,
      l10n.tetherCopyEndpoint,
    );
    await tester.ensureVisible(copyButton);
    expect(tester.getSize(copyButton).height, greaterThanOrEqualTo(44));
    await tester.tap(copyButton);
    await tester.pumpAndSettle();
    expect(copied, contains('http://192.168.43.1:7890'));

    final qrButton = find.widgetWithText(FilledButton, l10n.tetherShowQrButton);
    await tester.ensureVisible(qrButton);
    expect(tester.getSize(qrButton).height, greaterThanOrEqualTo(44));
    await tester.tap(qrButton);
    await tester.pumpAndSettle();

    expect(find.byType(HotspotQrSheet), findsOneWidget);
    final qrFinder = find.byType(QrCodeView);
    expect(qrFinder, findsOneWidget);
    expect(
      tester.widget<QrCodeView>(qrFinder).data,
      'http://192.168.43.1:7890',
    );

    final schemeBar = find.descendant(
      of: find.byType(HotspotQrSheet),
      matching: find.byType(ConnectedButtonBar<LanProxyScheme>),
    );
    expect(tester.getSize(schemeBar).height, greaterThanOrEqualTo(44));

    await tester.tap(
      find.descendant(
        of: find.byType(HotspotQrSheet),
        matching: find.text('SOCKS5'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<QrCodeView>(qrFinder).data,
      'socks5://192.168.43.1:7890',
    );

    final qrCopyButton = find.descendant(
      of: find.byType(HotspotQrSheet),
      matching: find.widgetWithText(FilledButton, l10n.tetherCopyEndpoint),
    );
    final qrScrollable = find
        .descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      qrCopyButton,
      200,
      scrollable: qrScrollable,
    );
    await Scrollable.ensureVisible(
      tester.element(qrCopyButton),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(qrCopyButton).height, greaterThanOrEqualTo(44));
    await tester.tap(qrCopyButton);
    await tester.pumpAndSettle();
    expect(copied, contains('socks5://192.168.43.1:7890'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TetherHubSheet rolls back and shows inline error banner '
      'when applying allowLan fails or throws', (tester) async {
    final setupAction = _StubSetupAction()..nextResult = false;
    final container = await _pumpTetherSheet(
      tester,
      setupAction: setupAction,
      child: TetherHubSheet(
        loadLanAddresses: () async => const ['192.168.1.25'],
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    await tester.tap(find.text(l10n.allowLan));
    await tester.pumpAndSettle();
    expect(container.read(patchClashConfigProvider).allowLan, isFalse);
    expect(find.text(l10n.tetherAllowLanApplyErrorTitle), findsOneWidget);
    expect(find.text(l10n.tetherAllowLanApplyError), findsOneWidget);

    setupAction
      ..nextResult = true
      ..nextError = StateError('core apply refused');
    await tester.tap(find.text(l10n.allowLan));
    await tester.pumpAndSettle();
    expect(container.read(patchClashConfigProvider).allowLan, isFalse);
    expect(find.textContaining('core apply refused'), findsOneWidget);

    setupAction.nextError = null;
    await tester.tap(find.text(l10n.allowLan));
    await tester.pumpAndSettle();
    expect(container.read(patchClashConfigProvider).allowLan, isTrue);
    expect(find.text(l10n.tetherAllowLanApplyErrorTitle), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TetherHubSheet rolls back allowLan cleanly if unmounted while '
      'applyProfile fails or throws', (tester) async {
    final falseGate = Completer<bool>();
    final falseAction = _StubSetupAction()..pendingApply = falseGate;
    final falseContainer = await _pumpTetherSheet(
      tester,
      setupAction: falseAction,
      child: TetherHubSheet(
        loadLanAddresses: () async => const ['192.168.1.30'],
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    await tester.tap(find.text(l10n.allowLan));
    await tester.pump();
    expect(falseContainer.read(patchClashConfigProvider).allowLan, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    falseGate.complete(false);
    await tester.pumpAndSettle();
    expect(falseContainer.read(patchClashConfigProvider).allowLan, isFalse);
    expect(tester.takeException(), isNull);

    final errorGate = Completer<bool>();
    final errorAction = _StubSetupAction()..pendingApply = errorGate;
    final errorContainer = await _pumpTetherSheet(
      tester,
      setupAction: errorAction,
      child: TetherHubSheet(
        loadLanAddresses: () async => const ['192.168.1.31'],
      ),
    );

    await tester.tap(find.text(l10n.allowLan));
    await tester.pump();
    expect(errorContainer.read(patchClashConfigProvider).allowLan, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    errorGate.completeError(StateError('aborted apply'));
    await tester.pumpAndSettle();
    expect(errorContainer.read(patchClashConfigProvider).allowLan, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TetherHubSheet handles empty LAN interface list cleanly', (
    tester,
  ) async {
    await _pumpTetherSheet(
      tester,
      child: TetherHubSheet(loadLanAddresses: () async => const []),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    expect(find.text(l10n.tetherNoLanAddressTitle), findsOneWidget);
    expect(find.text(l10n.tetherShowQrButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TetherHubSheet renders Android mode cleanly', (tester) async {
    final previousLister = listNetworkInterfaces;
    listNetworkInterfaces = ({bool includeLoopback = false}) async => const [];
    addTearDown(() => listNetworkInterfaces = previousLister);

    await _pumpTetherSheet(
      tester,
      child: const TetherHubSheet(showAndroidControls: false),
    );

    expect(find.byType(TetherHubSheet), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TetherHubSheet surfaces 1-tap ADB setup prompt when Android '
      'privilege is not ready', (tester) async {
    final mockApp = _MockApp();
    when(
      () => mockApp.getShizukuTetherStatus(),
    ).thenAnswer((_) async => const ShizukuTetherStatus.unsupported());
    when(
      () => mockApp.getBankPrivacyStatus(),
    ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
    when(() => mockApp.getHotspotLanGatewayIp()).thenAnswer((_) async => '');
    when(() => mockApp.isRootHotspotActive()).thenAnswer((_) async => false);
    when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) async => false);
    when(
      () => mockApp.setPreferredShareMode(any()),
    ).thenAnswer((_) async => true);
    when(
      () => mockApp.hasLocalNetworkPermission(),
    ).thenAnswer((_) async => true);
    when(
      () => mockApp.syncAutoShareOnVpn(
        autoShareOnVpn: any(named: 'autoShareOnVpn'),
        includeUsb: any(named: 'includeUsb'),
      ),
    ).thenAnswer((_) async => const ShizukuTetherStatus.unsupported());

    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
    );
    container.listen(configProvider, (_, _) {});
    addTearDown(container.dispose);
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(390, 844);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          locale: Locale('en'),
          child: SheetProvider(
            type: SheetType.bottomSheet,
            child: TetherHubSheet(showAndroidControls: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );
    expect(find.text(l10n.tetherModeSelectorTitle), findsOneWidget);
    expect(find.text(l10n.tetherModeWifiTransparentTitle), findsOneWidget);
    expect(find.text(l10n.tetherModeWifiRootTitle), findsOneWidget);
    expect(find.text(l10n.tetherModeProxyTitle), findsOneWidget);
    expect(find.text(l10n.tetherGuideAdbLockedTitle), findsOneWidget);
    expect(find.text(l10n.adbPairShowNotification), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'TetherHubSheet on Android 10 Root defaults to Root mode and shows Root ready card',
    (tester) async {
      final mockApp = _MockApp();
      const rootStatus = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'root',
        rootAvailable: true,
        sdkInt: 29,
      );
      when(
        () => mockApp.getShizukuTetherStatus(),
      ).thenAnswer((_) async => rootStatus);
      when(
        () => mockApp.getBankPrivacyStatus(),
      ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
      when(() => mockApp.getHotspotLanGatewayIp()).thenAnswer((_) async => '');
      when(() => mockApp.isRootHotspotActive()).thenAnswer((_) async => false);
      when(
        () => mockApp.syncAutoShareOnVpn(
          autoShareOnVpn: any(named: 'autoShareOnVpn'),
          includeUsb: any(named: 'includeUsb'),
        ),
      ).thenAnswer((_) async => rootStatus);

      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(390, 844);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(showAndroidControls: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      expect(find.text(l10n.tetherModeWifiRootTitle), findsOneWidget);
      expect(find.text(l10n.tetherGuideRootReadyTitle), findsOneWidget);
      expect(find.text(l10n.tetherGuideAdbLockedTitle), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdbSetupSheet shows Root privilege tier, collapses ADB setup, and invokes requestTetherRootAccess',
    (tester) async {
      final mockApp = _MockApp();
      const rootStatus = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'root',
        rootAvailable: true,
        sdkInt: 29,
      );
      when(
        () => mockApp.getShizukuTetherStatus(),
      ).thenAnswer((_) async => rootStatus);
      when(
        () => mockApp.getAdbPairingStatus(),
      ).thenAnswer((_) async => const {'supported': true, 'paired': false});
      when(
        () => mockApp.getBankPrivacyStatus(),
      ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
      when(
        () => mockApp.requestTetherRootAccess(),
      ).thenAnswer((_) async => true);

      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(390, 844);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: AdbSetupSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      expect(find.text(l10n.privilegeModeRoot), findsOneWidget);
      expect(find.text(l10n.privilegeCheckRootTitle), findsOneWidget);

      await tester.tap(find.text(l10n.privilegeCheckRootTitle));
      await tester.pumpAndSettle();
      verify(() => mockApp.requestTetherRootAccess()).called(1);

      final collapsedFinder = find.text(l10n.privilegeAdbCollapsedTitle);
      await tester.scrollUntilVisible(
        collapsedFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(collapsedFinder, findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HotspotQrSheet shows 5GHz/Dual-band, Wi-Fi 6 and WPA3 only when supported by hardware',
    (tester) async {
      final mockApp = _MockApp();
      const fullCapCfg = SoftApConfigData(
        supported: true,
        ok: true,
        ssid: 'FlClash-5G',
        passphrase: 'password123',
        band: 2,
        securityType: 2,
        wifi6Enabled: true,
        supports5Ghz: true,
        supportsDualBand: true,
        supportsWifi6: true,
        supportsWpa3: true,
        qrPayload: 'WIFI:T:WPA;S:FlClash-5G;P:password123;;',
      );
      when(() => mockApp.getSoftApConfig()).thenAnswer((_) async => fullCapCfg);
      when(
        () => mockApp.updateSoftApConfig(
          ssid: any(named: 'ssid'),
          passphrase: any(named: 'passphrase'),
          hidden: any(named: 'hidden'),
          band: any(named: 'band'),
          securityType: any(named: 'securityType'),
          wifi6Enabled: any(named: 'wifi6Enabled'),
        ),
      ).thenAnswer((_) async => fullCapCfg);

      tester.view
        ..physicalSize = const Size(390, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(390, 900);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: HotspotQrSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      final scrollable = find.byType(Scrollable).first;
      final saveButton = find.widgetWithText(
        FilledButton,
        l10n.hotspotSaveWifiConfig,
      );
      await tester.scrollUntilVisible(saveButton, 200, scrollable: scrollable);
      await Scrollable.ensureVisible(
        tester.element(saveButton),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.hotspotBandLabel), findsOneWidget);
      expect(find.text(l10n.hotspotSecurityLabel), findsOneWidget);
      expect(find.text(l10n.hotspotWifi6Title), findsOneWidget);

      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      verify(
        () => mockApp.updateSoftApConfig(
          ssid: 'FlClash-5G',
          passphrase: 'password123',
          hidden: false,
          band: 2,
          securityType: 2,
          wifi6Enabled: true,
        ),
      ).called(1);

      // Now verify a 2.4GHz-only device hides all 3 unsupported controls cleanly.
      const basicCfg = SoftApConfigData(
        supported: true,
        ssid: 'FlClash-24G',
        passphrase: 'password123',
        band: 1,
        securityType: 1,
        qrPayload: 'WIFI:T:WPA;S:FlClash-24G;P:password123;;',
      );
      when(() => mockApp.getSoftApConfig()).thenAnswer((_) async => basicCfg);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: HotspotQrSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(l10n.hotspotSaveWifiConfig),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.hotspotBandLabel), findsNothing);
      expect(find.text(l10n.hotspotSecurityLabel), findsNothing);
      expect(find.text(l10n.hotspotWifi6Title), findsNothing);
    },
  );
}
