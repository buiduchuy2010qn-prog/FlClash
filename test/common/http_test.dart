import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/cert_pinning.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/http.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

class _FakeCertPins extends CertPinsNotifier {
  final Map<String, String> initial;

  _FakeCertPins(this.initial);

  @override
  Map<String, String> build() => initial;
}

class _FakeCertificate implements X509Certificate {
  _FakeCertificate({Uint8List? der}) : _der = der ?? Uint8List(0);

  final Uint8List _der;

  @override
  String get issuer => 'CN=Untrusted';

  @override
  String get subject => 'CN=example.com';

  @override
  DateTime get startValidity => DateTime(2026);

  @override
  DateTime get endValidity => DateTime(2027);

  @override
  Uint8List get der => _der;

  @override
  String get pem => '';

  @override
  Uint8List get sha1 => Uint8List(0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer buildContainer({
    bool running = true,
    String? currentSsid,
    List<String> excludeSSIDs = const [],
    int mixedPort = 7890,
    bool checkCertificate = true,
    Map<String, String> certPins = const {},
  }) {
    final container = ProviderContainer(
      overrides: [
        excludeSSIDsProvider.overrideWithValue(excludeSSIDs),
        hostCredentialProvider.overrideWithValue('host:secret'),
        certPinsProvider.overrideWith(() => _FakeCertPins(certPins)),
      ],
    );
    addTearDown(container.dispose);
    container.read(runTimeProvider.notifier).value = running ? 1 : null;
    container.read(currentSSIDProvider.notifier).value = currentSsid;
    container.read(patchClashConfigProvider.notifier).value =
        const PatchClashConfig().copyWith(mixedPort: mixedPort);
    container.read(appSettingProvider.notifier).value = const AppSettingProps()
        .copyWith(checkCertificate: checkCertificate);
    return container;
  }

  final remote = Uri.parse('https://example.com/path');

  test('loopback traffic always bypasses the proxy', () {
    final container = buildContainer();

    expect(
      FlClashHttpOverrides.findProxyFor(
        container,
        Uri.parse('http://$localhost:9090/ui'),
      ),
      'DIRECT',
    );
  });

  test('routes through the mixed port while the core is running', () {
    final container = buildContainer(mixedPort: 7891);

    expect(
      FlClashHttpOverrides.findProxyFor(container, remote),
      'PROXY host:secret@localhost:7891',
    );
  });

  test('carries the host credential, never a local user\'s', () {
    final container = buildContainer();
    container.read(networkSettingProvider.notifier).value = const NetworkProps()
        .copyWith(
          authentication: const AuthenticationProps(
            enable: true,
            username: 'user',
            password: 'pass',
          ),
        );

    expect(
      FlClashHttpOverrides.findProxyFor(container, remote),
      'PROXY host:secret@localhost:7890',
    );

    container.read(networkSettingProvider.notifier).value = const NetworkProps()
        .copyWith(
          authentication: const AuthenticationProps(
            enable: false,
            username: 'user',
          ),
        );
    expect(
      FlClashHttpOverrides.findProxyFor(container, remote),
      'PROXY host:secret@localhost:7890',
    );
  });

  test('bypasses the proxy when the core is not running', () {
    final container = buildContainer(running: false);

    expect(FlClashHttpOverrides.findProxyFor(container, remote), 'DIRECT');
  });

  test('bypasses the proxy on an excluded SSID', () {
    final container = buildContainer(
      currentSsid: 'Office Wi-Fi',
      excludeSSIDs: const ['Office Wi-Fi'],
    );

    expect(FlClashHttpOverrides.findProxyFor(container, remote), 'DIRECT');
  });

  test('keeps proxying when the current SSID is not excluded', () {
    final container = buildContainer(
      currentSsid: 'Home Wi-Fi',
      excludeSSIDs: const ['Office Wi-Fi'],
    );

    expect(
      FlClashHttpOverrides.findProxyFor(container, remote),
      'PROXY host:secret@localhost:7890',
    );
  });

  test('an untrusted certificate is rejected by default', () {
    final container = buildContainer();

    expect(
      FlClashHttpOverrides.allowBadCertificate(
        container,
        _FakeCertificate(),
        'example.com',
        443,
      ),
      isFalse,
    );
  });

  test('turning the check off accepts an untrusted certificate', () {
    final container = buildContainer(checkCertificate: false);

    expect(
      FlClashHttpOverrides.allowBadCertificate(
        container,
        _FakeCertificate(),
        'example.com',
        443,
      ),
      isTrue,
    );
  });

  test(
    'pinned host with mismatched cert is rejected even when checkCertificate is false',
    () {
      final expectedDer = Uint8List.fromList(utf8.encode('expected-cert'));
      final wrongDer = Uint8List.fromList(utf8.encode('wrong-cert'));
      final pin = CertPinning.derSha256Hex(expectedDer);
      final container = buildContainer(
        checkCertificate: false,
        certPins: {'example.com': pin},
      );

      expect(
        FlClashHttpOverrides.allowBadCertificate(
          container,
          _FakeCertificate(der: wrongDer),
          'EXAMPLE.COM',
          443,
        ),
        isFalse,
      );
    },
  );

  test('pinned host with matching cert is accepted', () {
    final expectedDer = Uint8List.fromList(utf8.encode('expected-cert'));
    final pin = CertPinning.derSha256Hex(expectedDer);
    final container = buildContainer(
      checkCertificate: true,
      certPins: {'example.com': pin},
    );

    expect(
      FlClashHttpOverrides.allowBadCertificate(
        container,
        _FakeCertificate(der: expectedDer),
        'example.com',
        443,
      ),
      isTrue,
    );
  });
}
