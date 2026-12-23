import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/clash_config.dart';

/// Conservative ad and telemetry suffix list injected when AdBlock Shield is
/// enabled. Excludes banking, messaging, and core streaming domains so apps
/// keep working normally on mobile and desktop.
const adBlockDomainSuffixes = <String>[
  'doubleclick.net',
  'googlesyndication.com',
  'googleadservices.com',
  'adservice.google.com',
  'pagead2.googlesyndication.com',
  'tpc.googlesyndication.com',
  'googletagmanager.com',
  'google-analytics.com',
  'app-measurement.com',
  'firebase-settings.crashlytics.com',
  'crashlyticsreports-pa.googleapis.com',
  'an.facebook.com',
  'pixel.facebook.com',
  'analytics.tiktok.com',
  'ads.tiktok.com',
  'ads-sg.tiktok.com',
  'analytics-sg.tiktok.com',
  'log-va.tiktokv.com',
  'mon.tiktokv.com',
  'unityads.unity3d.com',
  'cdp.cloud.unity3d.com',
  'applovin.com',
  'applvn.com',
  'vungle.com',
  'ironsrc.com',
  'supersonicads.com',
  'inmobi.com',
  'mintegral.com',
  'rayjump.com',
  'pangolin-dsp-toutiao.com',
  'pangolin-sdk-toutiao.com',
  'pangle.io',
  'chartboost.com',
  'adcolony.com',
  'adjust.com',
  'app.adjust.com',
  'appsflyer.com',
  'app.appsflyer.com',
  'branch.io',
  'app.link',
  'amplitude.com',
  'mixpanel.com',
  'segment.io',
  'segment.com',
  'sentry.io',
  'bugsnag.com',
  'taboola.com',
  'outbrain.com',
  'criteo.com',
  'criteo.net',
  'pubmatic.com',
  'rubiconproject.com',
  'openx.net',
  'adnxs.com',
  'casalemedia.com',
  'smartadserver.com',
  'scorecardresearch.com',
  'quantserve.com',
  'moengage.com',
  'clevertap-prod.com',
  'admicro.vn',
  'adtima.vn',
  'eclick.vn',
  'ants.vn',
  'mgid.com',
  'popads.net',
  'propellerads.com',
  'adform.net',
  'adsrvr.org',
];

List<Rule> buildAdBlockRules() {
  return [
    for (var i = 0; i < adBlockDomainSuffixes.length; i++)
      Rule(
        id: -(100000 + i),
        ruleAction: RuleAction.DOMAIN_SUFFIX,
        content: adBlockDomainSuffixes[i],
        ruleTarget: RuleTarget.REJECT.value,
      ),
  ];
}

List<Rule> buildQuicBlockRules() => const [
  Rule(
    id: -200001,
    ruleAction: RuleAction.AND,
    content: '((NETWORK,UDP),(DST-PORT,443))',
    ruleTarget: 'REJECT',
  ),
  Rule(
    id: -200002,
    ruleAction: RuleAction.AND,
    content: '((NETWORK,UDP),(DST-PORT,853))',
    ruleTarget: 'REJECT',
  ),
];

bool isBlockedByAdBlock(String host) {
  final clean = host.trim().toLowerCase();
  if (clean.isEmpty) {
    return false;
  }
  for (final suffix in adBlockDomainSuffixes) {
    if (clean == suffix || clean.endsWith('.$suffix')) {
      return true;
    }
  }
  return false;
}
