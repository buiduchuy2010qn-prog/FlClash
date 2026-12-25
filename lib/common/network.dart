import 'dart:io';

import 'package:flutter/foundation.dart';

typedef NetworkInterfaceLister =
    Future<List<NetworkInterface>> Function({bool includeLoopback});

@visibleForTesting
NetworkInterfaceLister listNetworkInterfaces =
    ({bool includeLoopback = false}) =>
        NetworkInterface.list(includeLoopback: includeLoopback);

extension NetworkInterfaceExt on NetworkInterface {
  bool get isWifi {
    final nameLowCase = name.toLowerCase();
    if (nameLowCase.contains('wlan') ||
        nameLowCase.contains('wi-fi') ||
        nameLowCase == 'en0' ||
        nameLowCase == 'eth0') {
      return true;
    }

    return false;
  }

  bool get includesIPv4 {
    return addresses.any((addr) => addr.isIPv4);
  }
}

extension InternetAddressExt on InternetAddress {
  bool get isIPv4 {
    return type == InternetAddressType.IPv4;
  }
}

Future<String?> getLocalIpAddress() async {
  final List<NetworkInterface> interfaces =
      await listNetworkInterfaces(includeLoopback: false)
        ..sort((a, b) {
          if (a.isWifi && !b.isWifi) return -1;
          if (!a.isWifi && b.isWifi) return 1;
          if (a.includesIPv4 && !b.includesIPv4) return -1;
          if (!a.includesIPv4 && b.includesIPv4) return 1;
          return 0;
        });
  for (final interface in interfaces) {
    final addresses = interface.addresses;
    if (addresses.isEmpty) {
      continue;
    }
    addresses.sort((a, b) {
      if (a.isIPv4 && !b.isIPv4) return -1;
      if (!a.isIPv4 && b.isIPv4) return 1;
      return 0;
    });
    return addresses.first.address;
  }
  return '';
}

bool _isExcludedLanInterface(String rawName) {
  final name = rawName.toLowerCase();
  if (name == 'lo' || name.startsWith('lo0')) {
    return true;
  }
  const excluded = [
    'tun',
    'testtun',
    'utun',
    'tap',
    'wg',
    'tailscale',
    'docker',
    'veth',
    'vethernet',
    'virbr',
    'rmnet',
    'r_rmnet',
    'v4-rmnet',
    'ccmni',
    'v4-ccmni',
    'clat',
    'epdg',
    'ims',
    'ip_vti',
    'xfrm',
    'p2p',
    'dummy',
  ];
  for (final prefix in excluded) {
    if (name.startsWith(prefix)) {
      return true;
    }
  }
  return false;
}

int _lanInterfacePriority(String rawName) {
  final name = rawName.toLowerCase();
  if (name.startsWith('ap') ||
      name.startsWith('softap') ||
      name.startsWith('swlan') ||
      name.startsWith('wlan') ||
      name.contains('wi-fi') ||
      name.contains('wifi') ||
      name == 'en0' ||
      name.startsWith('eth') ||
      name.contains('ethernet') ||
      name.startsWith('lan')) {
    return 0;
  }
  return 1;
}

Future<List<String>> getLocalLanIpv4Addresses() async {
  try {
    final interfaces = await listNetworkInterfaces(includeLoopback: false);
    final candidates = [
      for (final iface in interfaces)
        if (!_isExcludedLanInterface(iface.name)) iface,
    ];
    candidates.sort((a, b) {
      final rankA = _lanInterfacePriority(a.name);
      final rankB = _lanInterfacePriority(b.name);
      if (rankA != rankB) return rankA.compareTo(rankB);
      return a.name.compareTo(b.name);
    });
    final results = <String>[];
    final seen = <String>{};
    for (final iface in candidates) {
      for (final addr in iface.addresses) {
        if (!addr.isIPv4) {
          continue;
        }
        final text = addr.address.trim();
        final parsed = InternetAddress.tryParse(text);
        if (parsed == null ||
            parsed.isLoopback ||
            parsed.isLinkLocal ||
            text == '0.0.0.0' ||
            _isNonLanIpv4(parsed) ||
            !seen.add(text)) {
          continue;
        }
        results.add(text);
      }
    }
    return results;
  } catch (_) {
    return const [];
  }
}

bool _isNonLanIpv4(InternetAddress addr) {
  final octets = addr.rawAddress;
  if (octets.length != 4) return true;
  final a = octets[0];
  final b = octets[1];
  // Fake-IP / RFC 2544 benchmark range (198.18.0.0/15) and CGNAT (100.64.0.0/10)
  if (a == 198 && (b == 18 || b == 19)) return true;
  if (a == 100 && b >= 64 && b <= 127) return true;
  return false;
}
