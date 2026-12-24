import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/views/proxies/delay_health.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Group makeGroup(List<String> names) => Group(
    name: 'TestGroup',
    type: GroupType.Selector,
    all: [for (final n in names) Proxy(name: n, type: 'vless')],
  );

  test('hasHighTimeoutRate flags >=40% timeouts or >=3 timeouts', () {
    const url = 'https://www.gstatic.com/generate_204';
    final group = makeGroup(['n1', 'n2', 'n3', 'n4', 'n5']);

    // All healthy
    expect(
      ProxyDelayHealth.hasHighTimeoutRate(
        group: group,
        delayMap: {
          url: {'n1': 45, 'n2': 60, 'n3': 80, 'n4': 120, 'n5': 95},
        },
        effectiveTestUrl: url,
      ),
      isFalse,
    );

    // 1 of 5 timed out (20%) -> still normal
    expect(
      ProxyDelayHealth.hasHighTimeoutRate(
        group: group,
        delayMap: {
          url: {'n1': -1, 'n2': 60, 'n3': 80, 'n4': 120, 'n5': 95},
        },
        effectiveTestUrl: url,
      ),
      isFalse,
    );

    // 2 of 5 timed out (40%) -> amber warning
    expect(
      ProxyDelayHealth.hasHighTimeoutRate(
        group: group,
        delayMap: {
          url: {'n1': -1, 'n2': -1, 'n3': 80, 'n4': 120, 'n5': 95},
        },
        effectiveTestUrl: url,
      ),
      isTrue,
    );

    // Untested or single node -> false
    expect(
      ProxyDelayHealth.hasHighTimeoutRate(
        group: group,
        delayMap: {
          url: {'n1': -1},
        },
        effectiveTestUrl: url,
      ),
      isFalse,
    );
  });
}
