part of '../action.dart';

typedef BuiltProfile = ({
  String yaml,
  String md5,
  ConfigCounts counts,
  SetupBase? base,
});

typedef _ProfileBaseEntry = ({ProfileBase base, String path});

class _SetupProfileBuilder {
  _SetupProfileBuilder(this._readRef, this._core);

  final Ref Function() _readRef;
  final CoreController Function() _core;
  ({String digest, Set<String> names})? _outboundNames;

  Ref get _ref => _readRef();

  Future<BuiltProfile> build({
    required SetupState setupState,
    required PatchClashConfig patchConfig,
    bool? adBlockShield,
    String? sniOverride,
    TlsEvasionSettings? tlsEvasion,
  }) async {
    final core = _core();
    final profileId = setupState.profileId;
    final defaultUA = globalState.packageInfo.ua;
    final networkSetting = _ref.read(
      networkSettingProvider.select(
        (state) => (
          appendSystemDns: state.appendSystemDns,
          bypassPrivateRoute: state.bypassPrivateRoute,
          authentication: state.authentication,
        ),
      ),
    );
    final flags = await _readProfileFlags(
      adBlockShield: adBlockShield,
      sniOverride: sniOverride,
      tlsEvasion: tlsEvasion,
    );
    final isCustom = setupState.profileType == ProfileType.custom;
    final (:rawConfig, :profileBase) = await _prepareRawConfig(
      core: core,
      setupState: setupState,
      isCustom: isCustom,
      sniHost: flags.sniHost,
      tlsEvasion: flags.tlsEvasion,
      optimize4g: flags.optimize4g,
      forceSnifferEnable: flags.forceSnifferEnable,
      allowIpv6: patchConfig.ipv6,
      smartGroupUpgrade: flags.smartGroupUpgrade,
      singleDeviceGuard: flags.singleDeviceGuard,
    );
    final adBlockRules = flags.adBlock ? buildAdBlockRules() : const <Rule>[];
    final quicBlockRules = flags.optimize4g
        ? buildQuicBlockRules()
        : const <Rule>[];
    final proxyGroups = isCustom ? setupState.proxyGroups : <ProxyGroup>[];
    final rules = isCustom
        ? [
            ...quicBlockRules,
            ..._injectAdBlockRules(setupState.rules, adBlockRules),
          ]
        : <Rule>[];
    final addedRules = !isCustom
        ? [...quicBlockRules, ...setupState.addedRules, ...adBlockRules]
        : setupState.addedRules;
    final effectiveOverrides = _effectiveOverrides(
      setupState.overrides,
      forceSnifferEnable: flags.forceSnifferEnable,
    );
    final directory = await appPath.profilesPath;
    final hasCustomExit =
        setupState.addedRules.any((rule) => rule.customExit) ||
        setupState.mitmModules.any((module) => module.policies.isNotEmpty);
    final injected = await _resolveInjectedProviders(
      setupState,
      proxyGroups: proxyGroups,
      rules: rules,
    );
    final res = await makeRealProfileTask(
      MakeRealProfileState(
        rules: rules,
        proxyGroups: proxyGroups,
        injectedProxyProviders: injected.proxies,
        injectedRuleProviders: injected.rules,
        profilesPath: directory,
        profileId: profileId,
        rawConfig: rawConfig,
        realPatchConfig: patchConfig,
        overrides: effectiveOverrides,
        bypassPrivateRoute: networkSetting.bypassPrivateRoute,
        appendSystemDns: networkSetting.appendSystemDns,
        addedRules: addedRules,
        defaultUA: defaultUA,
        authentication: networkSetting.authentication.credentials,
        exitTargets: setupState.exitTargets,
        outboundNames: switch ((profileId, profileBase)) {
          (final id?, final base?) when hasCustomExit => await _outboundNamesOf(
            core,
            id,
            base.base.digest,
          ),
          _ => null,
        },
        defaultExitTarget: profileBase == null
            ? null
            : lastMatchTarget(profileBase.base.matchRules),
        safeMode: _ref.read(safeModeProvider),
        mitmModules: setupState.mitmModules,
        tailscale: await _ref
            .read(tailscaleSettingProvider)
            .withDefaultHostname(
              () => _ref.read(tailnetDefaultHostnameProvider.future),
            ),
        keepOverlay: profileBase != null,
      ),
    );
    if (profileBase == null) {
      return (yaml: res.yaml, md5: res.md5, counts: res.counts, base: null);
    }
    final (:base, :path) = profileBase;
    return (
      yaml: res.yaml,
      md5: '${res.md5}${base.digest}'.toMd5(),
      counts: (
        groups: res.counts.groups + base.proxyGroups,
        proxies: res.counts.proxies + base.proxies,
        rules: res.counts.rules + base.rules,
      ),
      base: SetupBase(path: path, overlay: res.overlay ?? const {}),
    );
  }

  Future<
    ({
      bool adBlock,
      bool optimize4g,
      bool forceSnifferEnable,
      String sniHost,
      TlsEvasionSettings tlsEvasion,
      bool smartGroupUpgrade,
      bool singleDeviceGuard,
    })
  >
  _readProfileFlags({
    bool? adBlockShield,
    String? sniOverride,
    TlsEvasionSettings? tlsEvasion,
  }) async {
    final adBlock =
        adBlockShield ??
        await _ref.read(adBlockShieldProvider.notifier).ensureHydrated();
    final optimize4g = await _ref
        .read(optimize4gPresetProvider.notifier)
        .ensureHydrated();
    final speedBoost = await _ref
        .read(speedBoostPresetProvider.notifier)
        .ensureHydrated();
    final smartGroupUpgrade = await _ref
        .read(smartGroupUpgradeProvider.notifier)
        .ensureHydrated();
    final singleDeviceGuard = await _ref
        .read(singleDeviceGuardProvider.notifier)
        .ensureHydrated();
    final rawSni =
        sniOverride ??
        await _ref.read(customSniOverrideProvider.notifier).ensureHydrated();
    final dpiAdv = await _ref
        .read(dpiAdvancedConfigProvider.notifier)
        .ensureHydrated();
    final effectiveEvasion =
        tlsEvasion ??
        TlsEvasionSettings(
          autoDecoySni: await _ref
              .read(autoDecoySniProvider.notifier)
              .ensureHydrated(),
          customDecoySni: sanitizeSniOverrideHost(
            await _ref.read(customDecoySniProvider.notifier).ensureHydrated(),
          ),
          decoyMethod: sanitizeDecoyMethod(
            await _ref.read(decoyMethodProvider.notifier).ensureHydrated(),
          ),
          decoyTtl: sanitizeDecoyTtl(
            await _ref.read(decoyTtlProvider.notifier).ensureHydrated(),
          ),
          tlsFragment: await _ref
              .read(tlsFragmentProvider.notifier)
              .ensureHydrated(),
          decoyDropMode: dpiAdv.decoyDropMode,
          decoyHex: dpiAdv.decoyHex,
          fragmentLength: dpiAdv.fragmentLength,
          fragmentInterval: dpiAdv.fragmentInterval,
          fragmentMaxSplit: dpiAdv.fragmentMaxSplit,
          rawTcpSplit: dpiAdv.rawTcpSplit,
        );
    return (
      adBlock: adBlock,
      optimize4g: optimize4g,
      forceSnifferEnable: optimize4g || speedBoost || adBlock,
      sniHost: sanitizeSniOverrideHost(rawSni),
      tlsEvasion: effectiveEvasion,
      smartGroupUpgrade: smartGroupUpgrade,
      singleDeviceGuard: singleDeviceGuard,
    );
  }

  ProfileOverrides _effectiveOverrides(
    ProfileOverrides overrides, {
    required bool forceSnifferEnable,
  }) {
    var result = overrides;
    if (forceSnifferEnable) {
      result = result.copyWith(
        sniffer: result.sniffer.copyWith(enable: true),
        snifferOverrideKeys: {
          ...result.snifferOverrideKeys,
          SnifferOverrideKey.enable,
        },
      );
    }
    return result;
  }

  Future<({Map<String, dynamic> rawConfig, _ProfileBaseEntry? profileBase})>
  _prepareRawConfig({
    required CoreController core,
    required SetupState setupState,
    required bool isCustom,
    required String sniHost,
    required TlsEvasionSettings tlsEvasion,
    required bool optimize4g,
    required bool forceSnifferEnable,
    required bool allowIpv6,
    required bool smartGroupUpgrade,
    required bool singleDeviceGuard,
  }) async {
    final profileId = setupState.profileId;
    final scriptContent = isCustom ? null : await setupState.script?.content;
    final hasScript = scriptContent?.isNotEmpty == true;
    final profilePath = profileId != null && !isCustom
        ? await appPath.getProfilePath(profileId.toString())
        : null;
    final fileOversized =
        profilePath != null && await exceedsDartSniOverrideLimit(profilePath);
    // Profiles > 4 MiB without a JS Script are transformed natively inside
    // Concord Rust via `x-flclash-transform` so we never load huge YAML into
    // Dart memory. When a JS Script is attached, Dart already loads rawConfig
    // into memory, so apply all Dart transforms normally instead of skipping.
    _ref.read(sniOverrideOversizedWarningProvider.notifier).value = false;
    final useCoreTransform = fileOversized && !hasScript;
    final applySni = sniHost.isNotEmpty && !useCoreTransform;
    final applyEvasion = tlsEvasion.hasAny && !useCoreTransform;
    final applySmartUpgrade =
        smartGroupUpgrade && !singleDeviceGuard && !useCoreTransform;
    final needsFullAndroidHygiene = system.isAndroid && !useCoreTransform;
    final profileBase =
        profileId != null &&
            !isCustom &&
            !hasScript &&
            !applySni &&
            !applyEvasion &&
            !applySmartUpgrade &&
            !needsFullAndroidHygiene
        ? await core.getProfileBase(profileId)
        : null;
    Map<String, dynamic> rawConfig = isCustom
        ? {
            'proxies': appProxiesPayload(
              setupState.appProxies,
              dialers: setupState.proxyDialers,
              groups: setupState.proxyGroups,
            ),
          }
        : profileBase?.base.config ??
              (profileId == null ? {} : await core.readConfig(profileId));
    if (setupState.profileType == ProfileType.url) {
      rawConfig = sanitizeSubscriptionConfig(rawConfig);
    }
    if (hasScript) {
      rawConfig = await handleEvaluate(scriptContent!, rawConfig);
    }
    rawConfig = optimizeAndroid4gConfig(
      rawConfig,
      isAndroid: system.isAndroid,
      isWindows: system.isWindows,
      optimize4gActive: optimize4g,
      forceSnifferEnable: forceSnifferEnable,
      allowIpv6: allowIpv6,
    );
    final effectiveUseCoreTransform = profileBase != null && useCoreTransform;
    if (effectiveUseCoreTransform) {
      final CoreProfileTransform coreTransform = CoreProfileTransform(
        androidHygiene: system.isAndroid,
        optimize4gNodes: system.isAndroid,
        optimize4gActive: system.isAndroid && optimize4g,
        allowIpv6: allowIpv6,
        smartGroupUpgrade: smartGroupUpgrade && !singleDeviceGuard,
        tlsEvasion: tlsEvasion.hasAny ? tlsEvasion : null,
        sniOverride: sniHost,
      );
      if (coreTransform.hasAny) {
        rawConfig = Map<String, dynamic>.from(rawConfig)
          ..[coreProfileTransformKey] = coreTransform.toCoreJson();
      } else if (rawConfig.containsKey(coreProfileTransformKey)) {
        rawConfig = Map<String, dynamic>.from(rawConfig)
          ..remove(coreProfileTransformKey);
      }
    } else if (rawConfig.containsKey(coreProfileTransformKey)) {
      rawConfig = Map<String, dynamic>.from(rawConfig)
        ..remove(coreProfileTransformKey);
    }
    final runSmartUpgradeInDart =
        smartGroupUpgrade && !singleDeviceGuard && !effectiveUseCoreTransform;
    final runSniInDart = sniHost.isNotEmpty && !effectiveUseCoreTransform;
    final runEvasionInDart = tlsEvasion.hasAny && !effectiveUseCoreTransform;
    if (runSmartUpgradeInDart) {
      final SmartGroupUpgradeResult smartRes = upgradeProxyGroupsToSmart(
        rawConfig,
        enabled: smartGroupUpgrade,
        singleDeviceGuard: singleDeviceGuard,
      );
      rawConfig = smartRes.config;
    }
    if (runSniInDart) {
      rawConfig = applySniOverrideToRawConfig(rawConfig, sniHost).config;
    } else if (rawConfig.containsKey('x-sni-override')) {
      rawConfig = Map<String, dynamic>.from(rawConfig)
        ..remove('x-sni-override');
    }
    if (runEvasionInDart) {
      rawConfig = applyTlsEvasionToRawConfig(rawConfig, tlsEvasion).config;
    }
    return (rawConfig: rawConfig, profileBase: profileBase);
  }

  List<Rule> _injectAdBlockRules(List<Rule> rules, List<Rule> adBlockRules) {
    if (adBlockRules.isEmpty) {
      return rules;
    }
    final matchIndex = rules.indexWhere(
      (rule) => rule.ruleAction == RuleAction.MATCH,
    );
    if (matchIndex < 0) {
      return [...rules, ...adBlockRules];
    }
    return [
      ...rules.sublist(0, matchIndex),
      ...adBlockRules,
      ...rules.sublist(matchIndex),
    ];
  }

  Future<Set<String>> _outboundNamesOf(
    CoreController core,
    int profileId,
    String digest,
  ) async {
    final cached = _outboundNames;
    if (cached != null && cached.digest == digest) {
      return cached.names;
    }
    final outbounds = await core.getProfileOutbounds(profileId);
    final names = outboundNamesOf(outbounds);
    _outboundNames = (digest: digest, names: names);
    return names;
  }

  /// Only what the custom profile actually references is injected, so an
  /// app-level provider costs nothing in the profiles that never name it.
  Future<({Map<String, dynamic> proxies, Map<String, dynamic> rules})>
  _resolveInjectedProviders(
    SetupState setupState, {
    required List<ProxyGroup> proxyGroups,
    required List<Rule> rules,
  }) async {
    final usedProxyProviders = <String>{
      for (final proxyGroup in proxyGroups) ...?proxyGroup.use,
    };
    final usedRuleProviders = <String>{
      for (final rule in rules) ...rule.ruleSets,
      if (setupState.profileType == ProfileType.custom)
        ...setupState.overrides.ruleSets,
    };
    if (usedProxyProviders.isEmpty && usedRuleProviders.isEmpty) {
      return (
        proxies: const <String, dynamic>{},
        rules: const <String, dynamic>{},
      );
    }
    final options = setupState.overrides.proxyProviders;
    final proxies = <String, dynamic>{};
    for (final entry in setupState.profileProviders.entries) {
      if (!usedProxyProviders.contains(entry.key)) {
        continue;
      }
      proxies[entry.key] = {
        'type': 'file',
        'path': await appPath.getProfilePath(entry.value.toString()),
        ...?options[entry.key]?.definition,
      };
    }
    final clashProvidersAction = _ref.read(
      clashProvidersActionProvider.notifier,
    );
    final ruleProviders = <String, dynamic>{};
    for (final provider in setupState.clashProviders) {
      if (!usedRuleProviders.contains(provider.label)) {
        continue;
      }
      final prepared = await clashProvidersAction.prepare(provider);
      ruleProviders[prepared.label] = prepared.definition(
        await prepared.corePath,
      );
    }
    return (proxies: proxies, rules: ruleProviders);
  }
}
