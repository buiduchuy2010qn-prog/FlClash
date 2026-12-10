import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildAdBlockRules produces unique REJECT DOMAIN-SUFFIX rules', () {
    final rules = buildAdBlockRules();

    expect(rules, isNotEmpty);
    expect(rules.length, greaterThanOrEqualTo(50));
    expect(adBlockDomainSuffixes.toSet().length, adBlockDomainSuffixes.length);

    final ids = <int>{};
    for (final rule in rules) {
      expect(rule.id, isNegative);
      expect(ids.add(rule.id), isTrue);
      expect(rule.ruleAction, RuleAction.DOMAIN_SUFFIX);
      expect(rule.ruleTarget, RuleTarget.REJECT.value);
      expect(rule.content, isNotNull);
      expect(rule.content, isNotEmpty);
      expect(rule.rawValue, 'DOMAIN-SUFFIX,${rule.content},REJECT');
    }
  });

  test('isBlockedByAdBlock blocks ad hosts and keeps core apps safe', () {
    expect(isBlockedByAdBlock('doubleclick.net'), isTrue);
    expect(isBlockedByAdBlock('ad.doubleclick.net'), isTrue);
    expect(isBlockedByAdBlock('pagead2.googlesyndication.com'), isTrue);
    expect(isBlockedByAdBlock('  ADS.TIKTOK.COM  '), isTrue);
    expect(isBlockedByAdBlock('admicro.vn'), isTrue);

    expect(isBlockedByAdBlock(''), isFalse);
    expect(isBlockedByAdBlock('notdoubleclick.net'), isFalse);
    expect(isBlockedByAdBlock('zalo.me'), isFalse);
    expect(isBlockedByAdBlock('vietcombank.com.vn'), isFalse);
    expect(isBlockedByAdBlock('techcombank.com.vn'), isFalse);
    expect(isBlockedByAdBlock('momo.vn'), isFalse);
    expect(isBlockedByAdBlock('youtube.com'), isFalse);
    expect(isBlockedByAdBlock('google.com'), isFalse);
    expect(isBlockedByAdBlock('tiktok.com'), isFalse);
  });
}
