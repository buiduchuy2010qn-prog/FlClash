import 'package:fl_clash/common/windows_hotspot_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseWindowsHotspotJson decodes active hotspot with clients', () {
    const sample =
        'WARNING: ignored banner\n'
        '{"supported":true,"active":true,"state":"On","ssid":"DUCHUY 6096","clientCount":2,"maxClients":8,"clients":[{"ip":"192.168.137.44","mac":"aa:bb:cc:dd:ee:01","hostname":""},{"ip":"192.168.137.98","mac":"aa:bb:cc:dd:ee:02","hostname":"Pixel"}],"error":""}';
    final status = parseWindowsHotspotJson(sample);
    expect(status.supported, isTrue);
    expect(status.active, isTrue);
    expect(status.ssid, 'DUCHUY 6096');
    expect(status.clientCount, 2);
    expect(status.maxClients, 8);
    expect(status.clients.length, 2);
    expect(status.clients.first.displayTitle, '192.168.137.44');
    expect(status.clients.last.displayTitle, 'Pixel');
    expect(status.error, isEmpty);
  });

  test('parseWindowsHotspotJson handles off and error outputs cleanly', () {
    const offSample =
        '{"supported":true,"active":false,"state":"Off","ssid":"PC-WiFi","clientCount":0,"maxClients":8,"clients":[],"error":""}';
    final off = parseWindowsHotspotJson(offSample);
    expect(off.supported, isTrue);
    expect(off.active, isFalse);
    expect(off.ssid, 'PC-WiFi');
    expect(off.clients, isEmpty);

    final broken = parseWindowsHotspotJson('powershell error text');
    expect(broken.supported, isFalse);
    expect(broken.active, isFalse);
    expect(broken.error, 'powershell error text');
  });
}
