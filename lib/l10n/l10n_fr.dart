// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get rule => 'Règle';

  @override
  String get rules => 'Règles';

  @override
  String get global => 'Global';

  @override
  String get direct => 'Direct';

  @override
  String get dashboard => 'Tableau de bord';

  @override
  String get proxies => 'Proxys';

  @override
  String get profile => 'Profil';

  @override
  String get profiles => 'Profils';

  @override
  String get tools => 'Outils';

  @override
  String get logs => 'Journaux';

  @override
  String get resources => 'Ressources';

  @override
  String get usageDay => 'Jour';

  @override
  String get usageWeek => 'Semaine';

  @override
  String get usageMonth => 'Mois';

  @override
  String get usageToday => 'Aujourd’hui';

  @override
  String get usageYesterday => 'Hier';

  @override
  String get usageThisWeek => 'Cette semaine';

  @override
  String get usageLastWeek => 'Semaine dernière';

  @override
  String get usageThisMonth => 'Ce mois-ci';

  @override
  String get usageLastMonth => 'Mois dernier';

  @override
  String get usagePrevious => 'Précédent';

  @override
  String get usageNext => 'Suivant';

  @override
  String get usageProxy => 'Proxy';

  @override
  String get usageApps => 'Applications';

  @override
  String get usageDomains => 'Domaines';

  @override
  String get usageNodes => 'Nœuds';

  @override
  String usageAllDay(Object period) {
    return '$period, toute la journée';
  }

  @override
  String usageProxyShare(Object percent) {
    return '$percent % via proxy';
  }

  @override
  String usageLargestShown(Object count) {
    return 'Seuls les $count plus utilisés sont affichés';
  }

  @override
  String get usageAllApps => 'Toutes les applications';

  @override
  String get usageAllDomains => 'Tous les domaines';

  @override
  String get usageAllNodes => 'Tous les nœuds';

  @override
  String get usageAppDetail => 'Détails de l’application';

  @override
  String get usageDomainDetail => 'Détails du domaine';

  @override
  String get usageNodeDetail => 'Détails du nœud';

  @override
  String get usageHosts => 'Noms d’hôte';

  @override
  String usageShare(Object percent) {
    return '$percent % du total';
  }

  @override
  String get usageOff => 'Les statistiques de trafic sont désactivées';

  @override
  String get usageOffNotice => 'Le nouveau trafic n’est pas enregistré';

  @override
  String get usageOffDesc =>
      'Activez-les pour suivre l’utilisation par application, domaine et nœud. Les données restent sur cet appareil.';

  @override
  String get usageNotRecording => 'Aucun enregistrement';

  @override
  String get usageNoTraffic => 'Pas encore de trafic';

  @override
  String get usageTodayNarrow => 'Auj.';

  @override
  String get trafficUsage => 'Trafic utilisé';

  @override
  String get networkSpeed => 'Débit réseau';

  @override
  String get outboundMode => 'Mode sortant';

  @override
  String get noProfileDirect => 'Sans profil, tout le trafic passe en direct';

  @override
  String get serviceStatus => 'État des services';

  @override
  String get serviceRestricted => 'Accès restreint';

  @override
  String get serviceAvailable => 'Disponible';

  @override
  String get serviceUnavailable => 'Indisponible';

  @override
  String get serviceFailed => 'Échec de la vérification';

  @override
  String get serviceDisallowedIsp => 'FAI non autorisé';

  @override
  String get serviceBlocked => 'Bloqué';

  @override
  String get serviceUnsupportedRegion => 'Région non prise en charge';

  @override
  String get serviceOriginalsOnly => 'Contenus originaux uniquement';

  @override
  String get serviceComingSoon => 'Bientôt disponible';

  @override
  String get servicePending => 'Non vérifié';

  @override
  String get serviceManage => 'Gérer les services';

  @override
  String get serviceCheckAll => 'Tout vérifier';

  @override
  String get upload => 'Envoi';

  @override
  String get download => 'Réception';

  @override
  String get usedTraffic => 'Trafic utilisé';

  @override
  String get totalTraffic => 'Trafic total';

  @override
  String get expireTime => 'Date d’expiration';

  @override
  String get nullProfileDesc => 'Ajoutez un profil pour commencer';

  @override
  String get settings => 'Paramètres';

  @override
  String get language => 'Langue';

  @override
  String get defaultText => 'Par défaut';

  @override
  String get more => 'Plus';

  @override
  String get other => 'Autre';

  @override
  String get about => 'À propos';

  @override
  String get en => 'Anglais';

  @override
  String get es => 'Espagnol';

  @override
  String get fr => 'Français';

  @override
  String get ja => 'Japonais';

  @override
  String get ko => 'Coréen';

  @override
  String get ru => 'Russe';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => 'Chinois simplifié';

  @override
  String get theme => 'Thème';

  @override
  String get extend => 'Extension';

  @override
  String get runtimeConfig => 'Configuration d’exécution';

  @override
  String get allowLan => 'Autoriser le LAN';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN ne fonctionne qu’en mode administrateur.';

  @override
  String get minimizeOnExit => 'Réduire à la fermeture';

  @override
  String get autoLaunch => 'Lancement automatique';

  @override
  String get silentLaunch => 'Lancement silencieux';

  @override
  String get autoRun => 'Démarrage automatique';

  @override
  String get autoRunDesc =>
      'Le démarrage automatique active le proxy à l’ouverture de l’app.';

  @override
  String get logcat => 'Logcat';

  @override
  String get logcatDesc => 'Désactiver Logcat masque l’entrée Journaux.';

  @override
  String get autoCheckUpdate => 'Rechercher les mises à jour automatiquement';

  @override
  String get updateChannel => 'Canal de mise à jour';

  @override
  String get updateChannelStable => 'Stable';

  @override
  String get updateChannelPre => 'Préversion';

  @override
  String get checkCertificate => 'Vérifier les certificats TLS';

  @override
  String get checkCertificateDesc =>
      'Sans vérification TLS, les abonnements et les sauvegardes sont exposés aux attaques de l’homme du milieu.';

  @override
  String get accessControl => 'Contrôle d’accès';

  @override
  String get edit => 'Modifier';

  @override
  String get confirm => 'Confirmer';

  @override
  String get update => 'Mettre à jour';

  @override
  String get add => 'Ajouter';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get seconds => 'secondes';

  @override
  String get qrcode => 'Code QR';

  @override
  String get qrcodeDesc => 'Scannez un code QR pour obtenir un profil';

  @override
  String get url => 'URL';

  @override
  String get link => 'Lien';

  @override
  String get file => 'Fichier';

  @override
  String get name => 'Nom';

  @override
  String get profileNameNullValidationDesc =>
      'Veuillez saisir le nom du profil';

  @override
  String get rename => 'Renommer';

  @override
  String get profileUrlNullValidationDesc => 'Veuillez saisir l’URL du profil';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Veuillez saisir une URL de profil valide';

  @override
  String get autoUpdate => 'Mise à jour automatique';

  @override
  String get autoUpdateInterval => 'Intervalle de mise à jour automatique';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Veuillez saisir l’intervalle de mise à jour automatique';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Veuillez saisir un intervalle valide';

  @override
  String get themeMode => 'Mode du thème';

  @override
  String get themeColor => 'Couleur du thème';

  @override
  String get preview => 'Aperçu';

  @override
  String get auto => 'Auto';

  @override
  String get light => 'Clair';

  @override
  String get dark => 'Sombre';

  @override
  String get importFromLink => 'Importer depuis un lien';

  @override
  String get sendFromPhone => 'Envoyer depuis le téléphone';

  @override
  String get sendFromPhoneTip =>
      'Scannez le code avec l\'appareil photo du téléphone, puis collez le lien dans la page qui s\'ouvre. Les deux appareils doivent être sur le même réseau.';

  @override
  String get sendFromPhoneNoNetwork =>
      'Cet appareil n\'est connecté à aucun réseau local';

  @override
  String get sendFromPhonePermissionDenied =>
      'Pour recevoir un lien depuis le téléphone, FlClash a besoin de l\'autorisation Appareils à proximité, qui lui donne accès au réseau local. Activez-la dans les paramètres de l\'application.';

  @override
  String get sendFromPhonePageTitle => 'Envoyer un lien à FlClash';

  @override
  String get sendFromPhonePageHint =>
      'Lien d\'abonnement ou lien de partage de proxy';

  @override
  String get send => 'Envoyer';

  @override
  String get sendFromPhonePageSent =>
      'Envoyé. Confirmez l\'importation sur l\'autre appareil.';

  @override
  String get sendFromPhoneConfirmTitle =>
      'Importer le lien envoyé depuis le téléphone ?';

  @override
  String get shareQrcodeTip =>
      'Scannez avec FlClash sur un autre appareil pour importer ce profil.';

  @override
  String get qrcodeTooLongTip =>
      'Ce lien est trop long pour un code QR. Utilisez Copier le lien.';

  @override
  String get submit => 'Valider';

  @override
  String createProfileFromUrlTip(Object url) {
    return 'Créer un profil à partir de $url ?';
  }

  @override
  String get create => 'Créer';

  @override
  String get pleaseUploadValidQrcode => 'Veuillez importer un code QR valide';

  @override
  String get blacklistMode => 'Mode liste noire';

  @override
  String get whitelistMode => 'Mode liste blanche';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get cancelSelectAll => 'Tout désélectionner';

  @override
  String get appAccessControl => 'Contrôle d’accès des apps';

  @override
  String get accessControlAllowDesc =>
      'Seules les apps sélectionnées passent par le VPN';

  @override
  String get accessControlNotAllowDesc =>
      'Les apps sélectionnées sont exclues du VPN';

  @override
  String get accessControlDisabledDesc =>
      'Le contrôle d’accès des apps est désactivé';

  @override
  String accessControlSelectedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnées',
      one: '$count sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String get port => 'Port';

  @override
  String get logLevel => 'Niveau de journalisation';

  @override
  String get show => 'Afficher';

  @override
  String get exit => 'Quitter';

  @override
  String get systemProxy => 'Proxy système';

  @override
  String get safeMode => 'Mode sans échec';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (mode sans échec)';
  }

  @override
  String get project => 'Projet';

  @override
  String get core => 'Cœur';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => 'Animation des onglets';

  @override
  String get desc =>
      'Un client proxy multiplateforme basé sur le cœur Concord, simple d’utilisation, open source et sans publicité.';

  @override
  String get startVpn => 'Démarrage du VPN…';

  @override
  String get stopVpn => 'Arrêt du VPN…';

  @override
  String get compatible => 'Mode de compatibilité';

  @override
  String get notSelectedTip =>
      'Le groupe de proxys actuel n’est pas sélectionnable';

  @override
  String get changeProxyFailedTip =>
      'Échec du changement de proxy ; la sélection précédente a été rétablie';

  @override
  String get databaseWriteFailedTip =>
      'Échec de l’enregistrement de la modification ; elle a été annulée';

  @override
  String get tip => 'Astuce';

  @override
  String get account => 'Compte';

  @override
  String get backup => 'Sauvegarde';

  @override
  String get backupSuccess => 'Sauvegarde réussie';

  @override
  String get noInfo => 'Aucune information';

  @override
  String get pleaseBindWebDAV => 'Veuillez lier un WebDAV';

  @override
  String get bind => 'Lier';

  @override
  String get connectivity => 'Connectivité : ';

  @override
  String get webDAVConfiguration => 'Configuration WebDAV';

  @override
  String get address => 'Adresse';

  @override
  String get addressTip => 'Veuillez saisir une adresse WebDAV valide';

  @override
  String get password => 'Mot de passe';

  @override
  String get authentication => 'Authentification';

  @override
  String get authenticationSystemProxyDesc =>
      'Le proxy système n’est pas appliqué tant que l’authentification est activée.';

  @override
  String get checkUpdate => 'Rechercher des mises à jour';

  @override
  String get discoverNewVersion => 'Nouvelle version disponible';

  @override
  String get checkUpdateError => 'L’app est déjà à jour';

  @override
  String get goDownload => 'Télécharger';

  @override
  String get unknown => 'Inconnu';

  @override
  String get country => 'Région';

  @override
  String get search => 'Rechercher';

  @override
  String get allowBypass => 'Autoriser les apps à contourner le VPN';

  @override
  String get externalController => 'Contrôleur externe';

  @override
  String get externalControllerDesc =>
      'Le contrôleur externe écoute sur le port 9090.';

  @override
  String get externalControllerSecret => 'Secret du contrôleur externe';

  @override
  String get externalControllerCors => 'Autoriser l’accès cross-origin';

  @override
  String get externalControllerCorsDesc =>
      'Les tableaux de bord web peuvent se connecter depuis d’autres sites.';

  @override
  String get ipv6Desc => 'Le trafic IPv6 n’est reçu que si IPv6 est activé.';

  @override
  String get app => 'App';

  @override
  String get general => 'Général';

  @override
  String get startupAndBackground => 'Démarrage et arrière-plan';

  @override
  String get logsAndDiagnostics => 'Journaux et diagnostic';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => 'Délai unifié';

  @override
  String get tcpConcurrent => 'TCP simultané';

  @override
  String get requests => 'Requêtes';

  @override
  String get recentRequests => 'Requêtes récentes';

  @override
  String get alwaysFindProcess => 'Toujours rechercher le processus';

  @override
  String get init => 'Initialisation';

  @override
  String get infiniteTime => 'N’expire jamais';

  @override
  String get connections => 'Connexions';

  @override
  String get liveConnections => 'Connexions en direct';

  @override
  String get speed => 'Débit';

  @override
  String get closeActiveConnections => 'Fermer toutes les connexions actives';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Fermer les $count connexions actives ? Les applications qui les utilisent se reconnectent d\'elles-mêmes, mais les téléchargements et appels en cours peuvent être coupés.',
      one:
          'Fermer la connexion active ? L\'application qui l\'utilise se reconnecte d\'elle-même, mais un téléchargement ou un appel en cours peut être coupé.',
    );
    return '$_temp0';
  }

  @override
  String get connectionsAll => 'Toutes';

  @override
  String get connectionsActive => 'Actives';

  @override
  String get connectionsFailed => 'Échouées';

  @override
  String get connectionsDecrypted => 'Déchiffrées';

  @override
  String get connectionRuleGlobal => 'Mode global';

  @override
  String get connectionRuleNone => 'Aucune règle';

  @override
  String get failureRefused => 'Refusée';

  @override
  String get failureUnreachable => 'Injoignable';

  @override
  String get failureDns => 'Échec DNS';

  @override
  String get dnsNoSuchDomain => 'Le domaine n’existe pas';

  @override
  String get dnsServerFailure => 'Échec du serveur amont';

  @override
  String get dnsRefused => 'Refusée par le serveur amont';

  @override
  String get dnsTimedOut => 'La requête a expiré';

  @override
  String get dnsBlockedByRule => 'Bloquée par une règle';

  @override
  String get failureHandshake => 'Échec de la négociation';

  @override
  String get failureOther => 'Autre erreur';

  @override
  String get connectionClosed => 'Fermée';

  @override
  String get timeline => 'Chronologie';

  @override
  String get connectionInfo => 'Infos';

  @override
  String get decryption => 'Déchiffrement';

  @override
  String connectionRuleIndex(Object number) {
    return 'nº $number';
  }

  @override
  String get handshake => 'Négociation';

  @override
  String get now => 'Maintenant';

  @override
  String get mitmCertificateRefused => 'Certificat refusé par le client';

  @override
  String get connectionEndLocal => 'Fermée localement';

  @override
  String get connectionEndRemote => 'Fermée par le distant';

  @override
  String get connectionEndFinished => 'Terminée';

  @override
  String get connectionEndReset => 'Réinitialisée';

  @override
  String get connectionEndCore => 'Fermée par le Core';

  @override
  String get fakeIpMapping => 'Correspondance fake-ip';

  @override
  String get dnsFromHosts => 'Depuis hosts';

  @override
  String get condition => 'Condition';

  @override
  String get addCondition => 'Ajouter une condition';

  @override
  String get conditionField => 'Champ';

  @override
  String get conditionContains => 'Contient';

  @override
  String get conditionEquals => 'Égal à';

  @override
  String get conditionTip =>
      'Les conditions d’un même champ en demandent une seule, celles de champs différents toutes. La recherche accepte la même forme, par exemple host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'Ne contient pas';

  @override
  String get conditionNotEquals => 'Différent de';

  @override
  String get editCondition => 'Modifier la condition';

  @override
  String conditionValuesIn(String field) {
    return '$field dans la liste';
  }

  @override
  String conditionShows(String count) {
    return 'Connexions affichées : $count';
  }

  @override
  String get conditionRows => 'Une par ligne, toutes les lignes';

  @override
  String get clearAll => 'Tout effacer';

  @override
  String get conditionOr => 'ou';

  @override
  String get selectConnection => 'Sélectionnez une connexion';

  @override
  String get selectConnectionHint =>
      'Sa chronologie, ses requêtes HTTP et les détails de la connexion s’affichent ici';

  @override
  String get selectDnsQuery => 'Sélectionnez une requête DNS';

  @override
  String get selectDnsQueryHint =>
      'Ses réponses, son serveur amont et les connexions liées s’affichent ici';

  @override
  String get relatedConnections => 'Connexions liées';

  @override
  String get upstream => 'Serveur amont';

  @override
  String get dnsQueryFields => 'Requête';

  @override
  String dnsQueryAskedBy(String initiator) {
    return 'Demandée par $initiator';
  }

  @override
  String get dnsConditionTip =>
      'Les conditions d’un même champ en demandent une seule, celles de champs différents toutes.';

  @override
  String dnsConditionValuesIn(String field) {
    return '$field dans la liste';
  }

  @override
  String dnsConditionShows(String count) {
    return 'Requêtes affichées : $count';
  }

  @override
  String get connectionPath => 'Chemin';

  @override
  String get processPath => 'Chemin du processus';

  @override
  String get proxyNode => 'Nœud';

  @override
  String get closingTime => 'Fermée à';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Cette app seulement';

  @override
  String get onlyThisDomain => 'Ce domaine seulement';

  @override
  String get hideThisHost => 'Masquer cet hôte';

  @override
  String get copySummary => 'Copier le résumé';

  @override
  String get copyDomain => 'Copier le domaine';

  @override
  String get copyAnswers => 'Copier les réponses';

  @override
  String get viewHttp => 'Voir le HTTP';

  @override
  String get inbound => 'Entrant';

  @override
  String get intranetIP => 'IP du réseau local';

  @override
  String get view => 'Afficher';

  @override
  String get cut => 'Couper';

  @override
  String get copy => 'Copier';

  @override
  String get clipboardWriteFailed =>
      'Impossible de copier dans le presse-papiers. La sélection est peut-être trop volumineuse';

  @override
  String get paste => 'Coller';

  @override
  String get testUrl => 'URL de test';

  @override
  String get delayTestTimeout => 'Délai d’expiration du test de latence';

  @override
  String get sync => 'Synchroniser';

  @override
  String get exclude => 'Masquer des tâches récentes';

  @override
  String get compact => 'Compact';

  @override
  String get tab => 'Onglet';

  @override
  String get list => 'Liste';

  @override
  String get delay => 'Délai';

  @override
  String get style => 'Style';

  @override
  String get size => 'Taille';

  @override
  String get sort => 'Trier';

  @override
  String get columns => 'Colonnes';

  @override
  String get proxyGroup => 'Groupe de proxys';

  @override
  String get go => 'Aller';

  @override
  String get externalLink => 'Lien externe';

  @override
  String get otherContributors => 'Autres contributeurs';

  @override
  String get appIconDesign => 'Conception de l’icône de l’app';

  @override
  String get autoCloseConnections => 'Fermer les connexions automatiquement';

  @override
  String get onlyStatisticsProxy => 'Ne compter que le trafic proxy';

  @override
  String get showNotificationStopAction =>
      'Bouton Arrêter dans la notification';

  @override
  String get pureBlackMode => 'Mode noir pur';

  @override
  String get sidebar => 'Barre latérale';

  @override
  String get backgroundBlur => 'Flou d’arrière-plan';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get keepAliveIntervalDesc => 'Intervalle keep-alive TCP';

  @override
  String get entries => ' entrées';

  @override
  String get local => 'Local';

  @override
  String get remote => 'Distant';

  @override
  String get mode => 'Mode';

  @override
  String get time => 'Heure';

  @override
  String get source => 'Source';

  @override
  String get action => 'Action';

  @override
  String get intelligentSelected => 'Sélection intelligente';

  @override
  String get clipboardImport => 'Importer depuis le presse-papiers';

  @override
  String get clipboardNoPackageNames =>
      'Aucun nom de package valide dans le presse-papiers';

  @override
  String get clipboardExport => 'Exporter vers le presse-papiers';

  @override
  String get layout => 'Disposition';

  @override
  String get tight => 'Serrée';

  @override
  String get standard => 'Standard';

  @override
  String get ultra => 'Ultra';

  @override
  String get loose => 'Aérée';

  @override
  String get profilesSort => 'Trier les profils';

  @override
  String get start => 'Démarrer';

  @override
  String get runTime => 'Durée d’exécution';

  @override
  String get stop => 'Arrêter';

  @override
  String get key => 'Clé';

  @override
  String get value => 'Valeur';

  @override
  String get options => 'Options';

  @override
  String get enabled => 'Activé';

  @override
  String get disabled => 'Désactivé';

  @override
  String get loopback => 'Exemption de bouclage UWP';

  @override
  String get providers => 'Ressources externes';

  @override
  String get proxyProviders => 'Fournisseurs de proxys';

  @override
  String get ruleProviders => 'Fournisseurs de règles';

  @override
  String get providerUrlTip =>
      'Seuls les fournisseurs distants sont pris en charge';

  @override
  String get ruleSetEmptyTip =>
      'Le jeu de règles ne contient aucune entrée exploitable';

  @override
  String get ruleSetMixedTip =>
      'Le jeu de règles mélange des domaines et des plages d’IP : son type est indéterminable';

  @override
  String get ruleSetInvalidTip => 'Ce fichier mrs est illisible';

  @override
  String get subscriptionInfo => 'Infos d’abonnement';

  @override
  String get server => 'Serveur';

  @override
  String get ntpInterval => 'Intervalle de synchronisation (minutes)';

  @override
  String get dialerProxy => 'Proxy de connexion';

  @override
  String get writeToSystem => 'Écrire dans le système';

  @override
  String get writeToSystemDesc =>
      'Écrire dans le système n’a aucun effet sur Android.';

  @override
  String get sniffer => 'Sniffer';

  @override
  String get overrideDestination => 'Remplacer la destination';

  @override
  String get forceDnsMapping => 'Forcer le mappage DNS';

  @override
  String get parsePureIp => 'Analyser les IP seules';

  @override
  String get forceDomain => 'Domaines forcés';

  @override
  String get forceDomainDesc =>
      'Les domaines forcés sont aussi analysés ; les autres connexions qui ont déjà un domaine sont laissées telles quelles.';

  @override
  String get skipDomain => 'Domaines ignorés';

  @override
  String get skipSrcAddress => 'Adresses sources ignorées';

  @override
  String get skipDstAddress => 'Adresses de destination ignorées';

  @override
  String get sniffProtocols => 'Protocoles';

  @override
  String get ports => 'Ports';

  @override
  String get overrideEntries => 'Entrées de remplacement';

  @override
  String get addOverrideEntry => 'Ajouter une entrée de remplacement';

  @override
  String get dnsOverrideDesc =>
      'Les entrées ajoutées remplacent le DNS des profils URL et fichier.';

  @override
  String get settingEntries => 'réglages';

  @override
  String get addSettingEntry => 'Ajouter un réglage';

  @override
  String get profileSettingsDesc =>
      'S’applique uniquement à ce profil ; tout ce qui n’est pas ajouté utilise la valeur par défaut.';

  @override
  String get healthCheck => 'Contrôle d’état';

  @override
  String get discardChanges => 'Abandonner les modifications ?';

  @override
  String get quickEdit => 'Modification rapide';

  @override
  String get status => 'État';

  @override
  String get statusDesc =>
      'Si DNS est désactivé, le DNS du système est utilisé.';

  @override
  String get respectRules => 'Respecter les règles';

  @override
  String get respectRulesDesc =>
      'Respecter les règles nécessite un Proxy Server Nameserver.';

  @override
  String get dnsMode => 'Mode DNS';

  @override
  String get fakeipRange => 'Plage Fake-IP';

  @override
  String get fakeipFilter => 'Filtre Fake-IP';

  @override
  String get useHosts => 'Utiliser hosts';

  @override
  String get useSystemHosts => 'Utiliser les hosts du système';

  @override
  String get fallbackFilter => 'Filtre de repli';

  @override
  String get domain => 'Domaine';

  @override
  String get listenRoutingMark => 'Marque de routage d’écoute';

  @override
  String get listenRoutingMarkDesc =>
      'La marque de routage d’écoute ne fonctionne que sous Linux.';

  @override
  String get ipv6Timeout => 'Délai d’expiration IPv6 (ms)';

  @override
  String get cacheAlgorithm => 'Algorithme de cache';

  @override
  String get cacheMaxSize => 'Taille du cache';

  @override
  String get fakeipRange6 => 'Plage Fake-IP (IPv6)';

  @override
  String get fakeipFilterMode => 'Mode du filtre Fake-IP';

  @override
  String get fakeipTtl => 'TTL Fake-IP';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get actionView => 'Afficher/Masquer';

  @override
  String get actionStart => 'Démarrer/Arrêter';

  @override
  String get actionMode => 'Changer de mode';

  @override
  String get actionProxy => 'Proxy système';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Mode règles';

  @override
  String get actionGlobalMode => 'Mode global';

  @override
  String get actionDirectMode => 'Mode direct';

  @override
  String get actionDelayTest => 'Tester tous les délais';

  @override
  String get actionUpdateProfiles => 'Mettre à jour les profils';

  @override
  String get disclaimer => 'Avertissement';

  @override
  String get disclaimerDesc =>
      'Avant d\'utiliser FlClash (« le Logiciel »), lisez attentivement cette déclaration et assurez-vous de bien la comprendre. Appuyer sur « Accepter » signifie que vous avez lu et compris ce qui suit. Si vous ne souhaitez pas continuer, appuyez sur « Quitter ».';

  @override
  String get disclaimerSoftwareTitle => 'Nature du logiciel';

  @override
  String get disclaimerSoftwareContent =>
      'Le Logiciel est un client proxy réseau open source construit sur le cœur Concord. Il se limite à fournir des outils locaux tels que la gestion de la configuration, le routage par règles et le transfert du trafic.';

  @override
  String get disclaimerNoServiceStatement =>
      'Le Logiciel ne fournit lui-même aucun serveur proxy, nœud, abonnement ni service d’accès au réseau, et n’a aucun partenariat, mandat ni lien de garantie avec un quelconque fournisseur de tels services.';

  @override
  String get disclaimerUsageTitle => 'À propos de l\'utilisation';

  @override
  String get disclaimerUsageContent =>
      'Toute activité commerciale menée par quiconque avec le Logiciel, y compris la distribution payante, la vente groupée ou l\'utilisation au sein d\'un service commercial, est sans lien avec les développeurs du Logiciel, qui ne l\'approuvent, ne la soutiennent ni ne la garantissent.\n\nIl vous appartient de respecter les lois du pays ou de la région où vous vous trouvez, et vous assumez les conséquences de toute utilisation illégale du Logiciel.';

  @override
  String get disclaimerResponsibilityTitle => 'Votre responsabilité';

  @override
  String get disclaimerResponsibilityContent =>
      'Il vous incombe de vous assurer que l’utilisation du Logiciel est licite là où vous vivez, et vous assumez seul la responsabilité juridique de tout ce que vous faites avec lui et de ses conséquences.\n\nLes abonnements, nœuds et configurations que vous importez relèvent de votre choix. La licéité de leur source, la sécurité de leur contenu et la fiabilité de leur service sont une affaire entre vous et leurs fournisseurs.';

  @override
  String get disclaimerThirdPartyTitle => 'Contenus tiers';

  @override
  String get disclaimerThirdPartyContent =>
      'Les liens d’abonnement, fichiers de configuration, jeux de règles, scripts, ressources externes et liens externes sont tous fournis par des tiers. Les développeurs ne peuvent ni ne vont vérifier ou garantir leur légalité, leur exactitude, leur sécurité ou leur disponibilité.\n\nTout vol de données, perte financière, bannissement de compte ou autre dommage causé par un contenu tiers se règle entre vous et le tiers concerné ; les développeurs n’en assument aucune responsabilité.';

  @override
  String get disclaimerWarrantyTitle => 'Absence de garantie';

  @override
  String get disclaimerWarrantyContent =>
      'Le Logiciel est fourni « tel quel » et « selon disponibilité », sans garantie d’aucune sorte, expresse ou implicite, y compris, sans s’y limiter, les garanties de qualité marchande, d’adéquation à un usage particulier, d’absence de contrefaçon, de disponibilité ininterrompue, d’absence d’erreurs ou d’absence de failles de sécurité.\n\nLes développeurs ne garantissent pas que le Logiciel répondra à vos besoins ni qu’il fonctionnera sans interruption ni erreur.';

  @override
  String get disclaimerLiabilityTitle => 'Limitation de responsabilité';

  @override
  String get disclaimerLiabilityContent =>
      'Dans toute la mesure permise par la loi applicable, ni les développeurs ni aucun contributeur ne sauraient être tenus responsables de dommages directs, indirects, accessoires, spéciaux, punitifs ou consécutifs résultant de l’utilisation ou de l’impossibilité d’utiliser le Logiciel, y compris, sans s’y limiter, la perte de données, les dommages matériels, les pannes réseau, l’interruption d’activité, le manque à gagner ou tout litige qui en découlerait, même s’ils ont été avertis de la possibilité de tels dommages.';

  @override
  String get disclaimerPrivacyTitle => 'Collecte de données et confidentialité';

  @override
  String get disclaimerPrivacyContent =>
      'Le Logiciel ne collecte ni ne transmet vos URL d’abonnement, détails de nœuds, contenus de configuration, sites visités, historiques de connexion, contenus de trafic ou journaux. Ces données restent sur votre appareil et les développeurs n’y ont pas accès.\n\nLe Logiciel n’accède au réseau que lorsque vous utilisez une fonction qui en a besoin, par exemple pour récupérer l’URL d’abonnement que vous avez fournie lors de la mise à jour d’un profil, ou pour contacter GitHub lors de la recherche de mises à jour.\n\nLe Logiciel n’inclut aucun service d’analyse ni de rapport de plantage, sur aucune plateforme.';

  @override
  String get disclaimerLicenseTitle => 'Licence open source';

  @override
  String get disclaimerLicenseContent =>
      'Le Logiciel est open source sous licence GPL-3.0. Selon cette licence, vous pouvez l\'exécuter, l\'étudier, le modifier et le distribuer ; lorsque vous distribuez le Logiciel ou une version modifiée, vous devez également en fournir le code source sous GPL-3.0 et conserver les mentions de droits d\'auteur d\'origine.\n\nLes composants tiers du Logiciel, y compris le noyau Concord, suivent leurs propres licences. Les auteurs d\'origine ne sont pas responsables des problèmes liés aux versions modifiées ou distribuées par d\'autres.';

  @override
  String get disclaimerChangesTitle => 'Modifications de cette déclaration';

  @override
  String get disclaimerChangesContent =>
      'Cette déclaration peut être révisée dans les versions ultérieures ; chaque version contient celle qui s\'y applique.';

  @override
  String get disclaimerAcceptTitle => 'Rapport avec la licence open source';

  @override
  String get disclaimerAcceptContent =>
      'Cette déclaration explique la nature, les risques et les responsabilités liés à l\'utilisation du Logiciel. Elle n\'ajoute aucune condition à la GPL-3.0 et ne limite aucun des droits que cette licence vous accorde, notamment ceux d\'exécuter, de copier, de modifier et de distribuer le Logiciel. En cas de divergence, la GPL-3.0 prévaut.';

  @override
  String get disclaimerRestateTitle => 'Recopier la déclaration';

  @override
  String get disclaimerRestateTip =>
      'Pour confirmer que vous avez compris, saisissez la déclaration suivante en entier dans le champ ci-dessous :';

  @override
  String get disclaimerRestateHint => 'Saisissez la déclaration ci-dessus';

  @override
  String get disclaimerRestateMismatch => 'Ne correspond pas à la déclaration';

  @override
  String get disclaimerAcknowledgeTitle => 'Confirmer la déclaration';

  @override
  String get disclaimerAcknowledgeTip =>
      'Pour confirmer que vous avez compris, lisez la déclaration suivante et cochez la case ci-dessous :';

  @override
  String get disclaimerAcknowledgeLabel =>
      'J\'ai lu et compris cette déclaration';

  @override
  String get agree => 'Accepter';

  @override
  String get hotkeyManagement => 'Gestion des raccourcis';

  @override
  String get hotkeyDesc =>
      'Les raccourcis globaux fonctionnent même lorsque la fenêtre est masquée. Appuyez sur une action pour enregistrer sa combinaison de touches.';

  @override
  String get hotkeyNotSet => 'Non défini';

  @override
  String get pressKeyboard => 'Appuyez sur une combinaison de touches';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Incluez au moins l’une de ces touches : $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Déjà utilisé par « $action ». L’enregistrer le déplace ici.';
  }

  @override
  String get hotkeyUnavailable =>
      'Non enregistré, il est peut-être pris par une autre app';

  @override
  String get remove => 'Retirer';

  @override
  String get noNetwork => 'Aucun réseau';

  @override
  String get exportLogs => 'Exporter les journaux';

  @override
  String get exportSuccess => 'Exportation réussie';

  @override
  String get iconStyle => 'Style des icônes';

  @override
  String get iconStyleFilled => 'Pleines';

  @override
  String get iconStylePlain => 'Simples';

  @override
  String get iconStyleHidden => 'Masquées';

  @override
  String get filter => 'Filtrer';

  @override
  String get hideTimeoutProxies => 'Masquer les proxys expirés';

  @override
  String get network => 'Réseau';

  @override
  String get bypassDomain => 'Domaines contournés';

  @override
  String get pacMode => 'Mode PAC';

  @override
  String get pacScript => 'Script PAC';

  @override
  String get bypassDomainDesc =>
      'Les domaines contournés ne s’appliquent que si le proxy système est activé.';

  @override
  String get bypassLocalWindowsOnly =>
      'Windows uniquement : noms d’hôte sans point';

  @override
  String get resetTip => 'Voulez-vous vraiment réinitialiser ?';

  @override
  String get icon => 'Icône';

  @override
  String get noData => 'Aucune donnée';

  @override
  String get fontFamily => 'Police';

  @override
  String get installedFonts => 'Polices installées';

  @override
  String get toggle => 'Basculer';

  @override
  String get system => 'Système';

  @override
  String get routeAddress => 'Adresses de route';

  @override
  String get interfaceNameMode => 'Interface sortante';

  @override
  String get interfaceNameModeClear => 'Aucune';

  @override
  String get interfaceNameModeFollow => 'Suivre la configuration';

  @override
  String get interfaceNameModeCustom => 'Personnalisée';

  @override
  String get interfaceName => 'Nom de l’interface';

  @override
  String get copyEnvVar => 'Copier les variables d’environnement';

  @override
  String get memoryInfo => 'Infos mémoire';

  @override
  String get total => 'Total';

  @override
  String get releaseMemory => 'Libérer la mémoire';

  @override
  String get memoryCoreHeapInuse => 'Tas utilisé';

  @override
  String get memoryCoreHeapIdle => 'Tas inactif';

  @override
  String get memoryCoreStack => 'Piles de goroutines';

  @override
  String get memoryCoreRuntime => 'Surcharge du runtime';

  @override
  String get memoryCoreNotRunning => 'Le cœur n’est pas en cours d’exécution';

  @override
  String get memoryAppResident => 'Mémoire résidente';

  @override
  String get memoryAppShared => 'App et partagée';

  @override
  String get memoryEstimateDesc =>
      'Estimation d’après la mémoire résidente du processus ; elle peut différer de ce qu’indique le système.';

  @override
  String get memoryEstimateSharedDesc =>
      'Le cœur s’exécute dans le processus de l’app. Sa part est estimée à partir des statistiques du runtime, et le reste compte comme mémoire de l’app et partagée.';

  @override
  String get memoryReleased => 'Mémoire libérée';

  @override
  String memoryReleasedSize(Object size) {
    return '$size libérés';
  }

  @override
  String get releaseMemoryFailed => 'Échec de la libération de la mémoire';

  @override
  String get dialog => 'Boîte de dialogue';

  @override
  String get cancel => 'Annuler';

  @override
  String get fileIsUpdate =>
      'Le fichier a été modifié. Enregistrer les modifications ?';

  @override
  String get profileHasUpdate =>
      'Le profil a été modifié. Désactiver la mise à jour automatique ?';

  @override
  String get hasCacheChange => 'Mettre les modifications en cache ?';

  @override
  String get copySuccess => 'Copié avec succès';

  @override
  String get copyLink => 'Copier le lien';

  @override
  String get exportFile => 'Exporter le fichier';

  @override
  String get cacheCorrupt => 'Le cache est corrompu. Le vider ?';

  @override
  String get detectionTip =>
      'Repose sur une API tierce ; à titre indicatif uniquement';

  @override
  String get listen => 'Écoute';

  @override
  String get undo => 'Annuler';

  @override
  String get redo => 'Rétablir';

  @override
  String get lineWrap => 'Retour à la ligne';

  @override
  String get none => 'Aucun';

  @override
  String get advancedConfig => 'Configuration avancée';

  @override
  String get addRule => 'Ajouter une règle';

  @override
  String get content => 'Contenu';

  @override
  String get ruleTarget => 'Cible de la règle';

  @override
  String get exitDefault => 'Par défaut';

  @override
  String get customExit => 'Sortie personnalisée';

  @override
  String get inputExitName => 'Saisissez le nom de la sortie';

  @override
  String get scriptFailed => 'Le script a échoué';

  @override
  String get noResolve => 'Ne pas résoudre l’IP';

  @override
  String get saveChanges => 'Enregistrer les modifications ?';

  @override
  String get applyNow => 'Appliquer maintenant';

  @override
  String get applied => 'Appliqué';

  @override
  String get cannotSave => 'Enregistrement impossible';

  @override
  String get navigationBarStyle => 'Barre inférieure';

  @override
  String get floating => 'Flottante';

  @override
  String get docked => 'Ancrée';

  @override
  String get slide => 'Glissement';

  @override
  String get fade => 'Fondu';

  @override
  String get pureBlack => 'Noir pur';

  @override
  String get customColor => 'Couleur personnalisée';

  @override
  String get colorStyle => 'Style de couleur';

  @override
  String get grid => 'Grille';

  @override
  String get spectrum => 'Spectre';

  @override
  String get sliders => 'Curseurs';

  @override
  String get hue => 'Teinte';

  @override
  String get saturation => 'Saturation';

  @override
  String get brightness => 'Luminosité';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Monochrome';

  @override
  String get vividStyle => 'Vif';

  @override
  String get tintedStyle => 'Teinté';

  @override
  String get softStyle => 'Doux';

  @override
  String get developerMode => 'Mode développeur';

  @override
  String get developerModeEnableTip => 'Le mode développeur est activé.';

  @override
  String get messageTest => 'Test de message';

  @override
  String get messageTestTip => 'Ceci est un message.';

  @override
  String get crashTest => 'Test de plantage';

  @override
  String get crashDetected => 'Plantage détecté';

  @override
  String crashDetectedTip(Object name) {
    return 'L’app n’a pas réussi à finir de démarrer deux fois de suite. Pour sortir de cette boucle, le profil $name a été désélectionné et la configuration automatique a été ignorée. Vous pouvez le sélectionner de nouveau à tout moment.';
  }

  @override
  String get launchInterrupted => 'Démarrage inachevé';

  @override
  String get launchInterruptedTip =>
      'L’app s’est arrêtée de façon inattendue lors de son dernier démarrage. La configuration automatique a été ignorée pour ce lancement ; vous pouvez la démarrer manuellement pour réessayer.';

  @override
  String get clearData => 'Effacer les données';

  @override
  String get textScale => 'Taille du texte';

  @override
  String get textScalePreview => 'Le texte de l’app ressemblera à ceci';

  @override
  String get followSystem => 'Suivre le système';

  @override
  String get internet => 'Internet';

  @override
  String get systemApp => 'Apps système';

  @override
  String get noNetworkApp => 'Apps sans réseau';

  @override
  String get restoreStrategy => 'Stratégie de restauration';

  @override
  String get restoreStrategyOverride => 'Écraser';

  @override
  String get restoreStrategyCompatible => 'Compatible';

  @override
  String get logsTest => 'Test des journaux';

  @override
  String emptyTip(Object label) {
    return '$label ne peut pas être vide';
  }

  @override
  String urlTip(Object label) {
    return '$label doit être une URL';
  }

  @override
  String get invalidLinkTip =>
      'Ce n’est ni un lien d’abonnement ni un lien de partage de proxy';

  @override
  String numberTip(Object label) {
    return '$label doit être un nombre';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label doit être compris entre $min et $max';
  }

  @override
  String get interval => 'Intervalle';

  @override
  String existsTip(Object label) {
    return '$label existe déjà';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label ne doit pas dépasser $max caractères';
  }

  @override
  String get singleImport => 'Importation unique';

  @override
  String get batchImport => 'Importation groupée';

  @override
  String get batchUrlInputTip => 'Une URL par ligne';

  @override
  String get batchLinkInputTip => 'Un lien par ligne';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '$count à ajouter, $skipped ignorés car déjà présents';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Ligne $line : $message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label doit être un seul élément';
  }

  @override
  String deleteTip(Object label) {
    return 'Voulez-vous vraiment supprimer cet élément ($label) ?';
  }

  @override
  String deleteMultipTip(Object label) {
    return 'Voulez-vous vraiment supprimer les éléments sélectionnés ($label) ?';
  }

  @override
  String nullTip(Object label) {
    return 'Aucun élément ($label) pour le moment';
  }

  @override
  String get script => 'Script';

  @override
  String get color => 'Couleur';

  @override
  String get unnamed => 'Sans nom';

  @override
  String get pleaseEnterScriptName => 'Veuillez saisir un nom de script';

  @override
  String get mixedPort => 'Port mixte';

  @override
  String get socksPort => 'Port SOCKS';

  @override
  String get redirPort => 'Port Redir';

  @override
  String get tproxyPort => 'Port TProxy';

  @override
  String portTip(Object label) {
    return '$label doit être compris entre 1024 et 49151';
  }

  @override
  String get portConflictTip => 'Veuillez saisir un autre port';

  @override
  String get import => 'Importer';

  @override
  String get importFile => 'Importer depuis un fichier';

  @override
  String get importUrl => 'Importer depuis une URL';

  @override
  String get startFromScratch => 'Partir de zéro';

  @override
  String details(Object label) {
    return 'Détails de $label';
  }

  @override
  String get creationTime => 'Date de création';

  @override
  String get process => 'Processus';

  @override
  String get host => 'Hôte';

  @override
  String get destination => 'Destination';

  @override
  String get destinationGeoIP => 'GeoIP de destination';

  @override
  String get destinationIPASN => 'ASN de l’IP de destination';

  @override
  String get specialProxy => 'Proxy spécial';

  @override
  String get specialRules => 'Règles spéciales';

  @override
  String get remoteDestination => 'Destination distante';

  @override
  String get networkType => 'Type de réseau';

  @override
  String get proxyChains => 'Chaîne de proxys';

  @override
  String get log => 'Journal';

  @override
  String get connection => 'Connexion';

  @override
  String get request => 'Requête';

  @override
  String get connected => 'Connecté';

  @override
  String get disconnected => 'Déconnecté';

  @override
  String get connecting => 'Connexion…';

  @override
  String get dnsHijacking => 'Détournement DNS';

  @override
  String get coreStatus => 'État du cœur';

  @override
  String get appendSystemDns => 'Ajouter le DNS du système';

  @override
  String get editRule => 'Modifier la règle';

  @override
  String get addedRules => 'Règles ajoutées';

  @override
  String get addedRulesAfterScript =>
      'Insérées après l\'exécution du script, avant les règles du profil';

  @override
  String get controlGlobalAddedRules => 'Gérer les règles ajoutées globales';

  @override
  String get quickActions => 'Actions rapides';

  @override
  String get rulePresetBlockQuic => 'Bloquer QUIC';

  @override
  String get rulePresetBlockStun => 'Bloquer STUN';

  @override
  String get rulePresetBlockDot => 'Bloquer DNS over TLS';

  @override
  String get rulePresetBlockLoopback => 'Bloquer le bouclage du proxy';

  @override
  String get rulePresetSystemServicesDirect => 'Apple et Microsoft en direct';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent en direct';

  @override
  String get rulePresetLanDirect => 'LAN en direct';

  @override
  String get extendScript => 'Script d’extension';

  @override
  String get goToConfigureScript => 'Aller à la configuration du script';

  @override
  String get goToConfigureAddedRules =>
      'Aller à la configuration des règles ajoutées';

  @override
  String get editGlobalRules => 'Modifier les règles globales';

  @override
  String get confirmForceCrashCore =>
      'Voulez-vous vraiment forcer le plantage du cœur ?';

  @override
  String get confirmClearAllData =>
      'Voulez-vous vraiment effacer toutes les données ?';

  @override
  String get loading => 'Chargement…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count ans',
      one: 'il y a 1 an',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count mois',
      one: 'il y a 1 mois',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      one: 'il y a 1 jour',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count heures',
      one: 'il y a 1 heure',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count minutes',
      one: 'il y a 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'À l’instant';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count a',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count m',
    );
    return '$_temp0';
  }

  @override
  String daysAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count j',
    );
    return '$_temp0';
  }

  @override
  String hoursAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count h',
    );
    return '$_temp0';
  }

  @override
  String minutesAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count min',
    );
    return '$_temp0';
  }

  @override
  String get noLongerRemind => 'Ne plus me le rappeler';

  @override
  String get turnOn => 'Activer';

  @override
  String get turnOff => 'Désactiver';

  @override
  String get vpnConfigChangeDetected =>
      'La configuration liée au VPN a changé. Appuyez pour redémarrer';

  @override
  String get restart => 'Redémarrer';

  @override
  String get speedStatistics => 'Statistiques de débit';

  @override
  String get resetPageChangesTip =>
      'Cette page contient des modifications. Voulez-vous vraiment réinitialiser ?';

  @override
  String get customProfile => 'Personnalisé';

  @override
  String get customResources => 'Personnalisé';

  @override
  String get unknownNetworkError => 'Erreur réseau inconnue';

  @override
  String get backupFromNewerVersion =>
      'Cette sauvegarde provient d’une version plus récente de l’app. Mettez l’app à jour avant de la restaurer';

  @override
  String get networkTimeoutError =>
      'La requête a expiré. Vérifiez votre réseau ou votre proxy, puis réessayez';

  @override
  String get networkHostLookupError =>
      'Impossible de résoudre l’adresse du serveur. Vérifiez que l’URL est correcte et que le DNS fonctionne';

  @override
  String get monochromeIcon => 'Icône monochrome';

  @override
  String get networkConnectionError =>
      'Impossible de se connecter au serveur. Vérifiez votre connexion réseau ou vos réglages de proxy';

  @override
  String get networkTlsError =>
      'Échec de la connexion sécurisée. Le certificat du serveur est peut-être invalide, ou la connexion est interceptée';

  @override
  String get networkCancelledError => 'La requête a été annulée';

  @override
  String networkAccessDeniedError(Object code) {
    return 'Le serveur a refusé l’accès (HTTP $code). Le lien a peut-être expiré, ou les identifiants sont incorrects';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'Rien n’a été trouvé à cette adresse (HTTP $code). Vérifiez que l’URL est correcte';
  }

  @override
  String get networkRateLimitedError =>
      'Trop de requêtes (HTTP 429). Patientez un instant puis réessayez';

  @override
  String networkServerError(Object code) {
    return 'Le serveur a rencontré un problème (HTTP $code). Réessayez plus tard';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'Le serveur a rejeté la requête (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Échec de la requête réseau : $detail';
  }

  @override
  String get invalidBackupFile => 'Fichier de sauvegarde non valide';

  @override
  String backupTooManyFiles(Object count) {
    return 'La sauvegarde dépasse la limite de $count fichiers';
  }

  @override
  String backupTooLarge(Object size) {
    return 'La taille décompressée de la sauvegarde dépasse la limite de $size Mo';
  }

  @override
  String get pruneCache => 'Nettoyer le cache';

  @override
  String get backupAndRestore => 'Sauvegarde et restauration';

  @override
  String get restore => 'Restaurer';

  @override
  String get restoreSuccess => 'Restauration réussie';

  @override
  String get restoreOnlyConfig => 'Restaurer uniquement les profils';

  @override
  String get restoreAllData => 'Restaurer toutes les données';

  @override
  String get addProfile => 'Ajouter un profil';

  @override
  String get delayTest => 'Test de délai';

  @override
  String get proxyGroupEmpty => 'Le groupe de proxys est vide';

  @override
  String get confirmExitWindow =>
      'Voulez-vous vraiment quitter la fenêtre actuelle ?';

  @override
  String get optional => 'Facultatif';

  @override
  String get maxFailedTimes => 'Échecs maximum';

  @override
  String get testInterval => 'Intervalle de test';

  @override
  String get excludeFilter => 'Filtre d’exclusion';

  @override
  String get expectedStatus => 'Statut attendu';

  @override
  String get strategy => 'Stratégie';

  @override
  String get tolerance => 'Tolérance';

  @override
  String get inputProxyGroupName => 'Saisissez le nom du groupe de proxys';

  @override
  String get helperCorruptTip =>
      'Service Helper indisponible ; le mode TUN ne peut pas être activé. Réinstallez FlClash pour le rétablir.';

  @override
  String get helperInsecureDirTip =>
      'Le dossier où le Helper est copié (FlClashHelperService dans Program Files) peut être modifié par d\'autres comptes, le service Helper ne peut donc pas être enregistré. Vérifiez les autorisations de ce dossier puis réessayez.';

  @override
  String get tunAuthorizationFailed =>
      'Le TUN n\'a pas pu être autorisé, il n\'est pas utilisé pendant cette exécution.';

  @override
  String get sudoPasswordTitle => 'Saisissez votre mot de passe pour sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows a refusé d’exécuter FlClashCore.exe (erreur $code). Une stratégie de contrôle des applications, telle que Smart App Control ou AppLocker, bloque les programmes non signés ; autorisez FlClash dans cette stratégie ou désactivez-la, puis réessayez.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows Smart App Control a bloqué FlClashCore.exe car il n’est pas signé. Ouvrez Sécurité Windows → Contrôle des applications et du navigateur → Paramètres de Smart App Control, choisissez Désactivé, puis relancez FlClash. Smart App Control ne peut pas être réactivé sans réinstaller Windows.';

  @override
  String get hideFromList => 'Masquer de la liste';

  @override
  String get testWhenUsed => 'Tester à l’utilisation';

  @override
  String get disableUDP => 'Désactiver UDP';

  @override
  String get confirmDeleteProxyGroup =>
      'Voulez-vous vraiment supprimer ce groupe de proxys ?';

  @override
  String get ruleEmpty => 'La règle est vide';

  @override
  String get inputRuleContent => 'Saisissez le contenu de la règle';

  @override
  String get ruleSet => 'Jeu de règles';

  @override
  String get selectRuleSet => 'Veuillez sélectionner un jeu de règles';

  @override
  String get splitStrategy => 'Stratégie de répartition';

  @override
  String get selectSplitStrategy =>
      'Veuillez sélectionner une stratégie de répartition';

  @override
  String get noResolveHostname => 'Ne pas résoudre le nom d’hôte';

  @override
  String get matchSourceIp => 'Faire correspondre l’IP source';

  @override
  String get basicInfo => 'Infos de base';

  @override
  String get additionalParameters => 'Paramètres supplémentaires';

  @override
  String get proxyType => 'Type de proxy';

  @override
  String get basicStrategy => 'Stratégies de base';

  @override
  String get editProxy => 'Modifier le proxy';

  @override
  String get addNodes => 'Ajouter des nœuds';

  @override
  String get addProxyGroup => 'Ajouter un groupe de proxys';

  @override
  String get editProxyGroup => 'Modifier le groupe de proxys';

  @override
  String get iconUrl => 'URL de l’icône';

  @override
  String get iconRecords => 'Historique des icônes';

  @override
  String get custom => 'Personnalisé';

  @override
  String get ruleActionDomainDesc => 'Correspond au domaine complet';

  @override
  String get ruleActionDomainSuffixDesc => 'Correspond à un suffixe de domaine';

  @override
  String get ruleActionDomainKeywordDesc =>
      'Correspond à un mot-clé de domaine';

  @override
  String get ruleActionDomainRegexDesc => 'Correspond à une regex de domaine';

  @override
  String get ruleActionDomainWildcardDesc =>
      'Correspondance par caractères génériques ; seuls * et ? sont pris en charge';

  @override
  String get ruleActionGeositeDesc => 'Correspond aux domaines de Geosite';

  @override
  String get ruleActionIpCidrDesc => 'Correspond à une plage d’adresses IP';

  @override
  String get ruleActionIpCidr6Desc =>
      'Correspond à une plage d’adresses IP ; IP-CIDR6 n’est qu’un alias';

  @override
  String get ruleActionIpSuffixDesc =>
      'Correspond à une plage de suffixes d’IP';

  @override
  String get ruleActionIpAsnDesc => 'Correspond à l’ASN de l’IP';

  @override
  String get ruleActionGeoipDesc => 'Correspond au code pays de l’IP';

  @override
  String get ruleActionSrcGeoipDesc => 'Correspond au code pays de l’IP source';

  @override
  String get ruleActionSrcIpAsnDesc => 'Correspond à l’ASN de l’IP source';

  @override
  String get ruleActionSrcIpCidrDesc =>
      'Correspond à une plage d’adresses IP source';

  @override
  String get ruleActionSrcIpSuffixDesc =>
      'Correspond à une plage de suffixes d’IP source';

  @override
  String get ruleActionDstPortDesc =>
      'Correspond à la plage de ports de destination';

  @override
  String get ruleActionSrcPortDesc => 'Correspond à la plage de ports source';

  @override
  String get ruleActionInPortDesc => 'Correspond au port entrant';

  @override
  String get ruleActionInTypeDesc => 'Correspond au type entrant';

  @override
  String get ruleActionInUserDesc =>
      'Correspond au nom d’utilisateur entrant ; séparez plusieurs noms par /';

  @override
  String get ruleActionInNameDesc => 'Correspond au nom entrant';

  @override
  String get ruleActionRematchNameDesc =>
      'Correspond au nom de rematch ; séparez plusieurs noms par /';

  @override
  String get ruleActionProcessPathDesc =>
      'Correspond au chemin complet du processus';

  @override
  String get ruleActionProcessPathRegexDesc =>
      'Correspond par regex au chemin du processus';

  @override
  String get ruleActionProcessPathWildcardDesc =>
      'Correspond par caractères génériques au chemin du processus ; seuls * et ? sont pris en charge';

  @override
  String get ruleActionProcessNameDesc =>
      'Correspond au nom du processus ; correspond au nom du paquet sur Android';

  @override
  String get ruleActionProcessNameRegexDesc =>
      'Correspond par regex au nom du processus ; correspond au nom du paquet sur Android';

  @override
  String get ruleActionProcessNameWildcardDesc =>
      'Correspond par caractères génériques au nom du processus ; seuls * et ? sont pris en charge';

  @override
  String get ruleActionUidDesc => 'Correspond à l’ID d’utilisateur Linux';

  @override
  String get ruleActionNetworkDesc => 'Correspond à TCP ou UDP';

  @override
  String get ruleActionDscpDesc =>
      'Correspond à la marque DSCP (entrant UDP tproxy uniquement)';

  @override
  String get ruleActionRuleSetDesc =>
      'Référence un jeu de règles ; nécessite rule-providers';

  @override
  String get ruleActionAndDesc => 'Règle logique ET';

  @override
  String get ruleActionOrDesc => 'Règle logique OU';

  @override
  String get ruleActionNotDesc => 'Règle logique NON';

  @override
  String get ruleActionSubRuleDesc =>
      'Correspond vers une sous-règle ; attention aux parenthèses';

  @override
  String get ruleActionMatchDesc =>
      'Correspond à toutes les requêtes, sans condition';

  @override
  String get contentNotEmpty => 'Le contenu ne peut pas être vide';

  @override
  String get splitStrategyNotEmpty =>
      'La stratégie de répartition ne peut pas être vide';

  @override
  String get timeout => 'Expiré';

  @override
  String get delayFailed => 'Échec';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule n’est pas un SUB_RULE valide';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target n’est pas une stratégie valide';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName n’est pas un fournisseur de proxys valide';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet n’est pas un jeu de règles valide';
  }

  @override
  String get invalidNetworkContent => 'Seuls tcp ou udp sont pris en charge';

  @override
  String get invalidRangeContent =>
      'Saisissez des nombres ou des plages tels que 80 ou 8000-9000, séparés par /';

  @override
  String get invalidDscpContent => 'Une marque DSCP ne peut pas dépasser 63';

  @override
  String get invalidCidrContent =>
      'Saisissez une plage d’IP au format CIDR, par exemple 192.168.0.0/16';

  @override
  String get invalidPortRangeContent =>
      'Saisissez un port ou une plage, par exemple 443 ou 8000-9000';

  @override
  String get invalidHostContent => 'Saisissez un domaine ou une adresse IP';

  @override
  String get invalidListenContent =>
      'Saisissez une adresse et un port, par exemple 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName n’est pas un proxy valide';
  }

  @override
  String get locationPermissionRequired =>
      'Autorisation de localisation requise';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Ouvrez Réglages système > Confidentialité et sécurité\n2. Choisissez Service de localisation\n3. Trouvez $appName dans la liste et cochez-le\n\nUne fois terminé, revenez dans l’app pour continuer. Merci de votre coopération.';
  }

  @override
  String get prerequisites => 'Prérequis';

  @override
  String get ignoreBatteryOptimization =>
      'Ignorer l’optimisation de la batterie';

  @override
  String get locationPermission => 'Autorisation de localisation';

  @override
  String get locationPermissionDesc =>
      'Le système exige l’autorisation de localisation pour lire le nom du Wi-Fi. Sur Android, choisissez « Toujours autoriser », sinon le nom du Wi-Fi ne peut pas être lu lorsque l’app est en arrière-plan.';

  @override
  String get excludeSsids => 'SSID exclus';

  @override
  String get excludeSsidsDesc =>
      'Lorsque vous êtes connecté à un Wi-Fi dont le SSID est exclu, l’état d’exécution de l’app change automatiquement.';

  @override
  String get ssidsEmpty => 'Les SSID sont vides';

  @override
  String get onDemand => 'À la demande';

  @override
  String get locationPermissionDeniedMessage =>
      'L’autorisation de localisation a été refusée ; le nom du Wi-Fi actuel ne peut donc pas être lu. Veuillez l’activer manuellement dans les réglages du système.';

  @override
  String get addSsid => 'Ajouter un SSID';

  @override
  String get editSsid => 'Modifier le SSID';

  @override
  String get authorized => 'Autorisé';

  @override
  String get tapToAuthorize => 'Appuyez pour autoriser';

  @override
  String get suspended => 'Suspendu…';

  @override
  String get resourceUpdateInterval => 'Intervalle de mise à jour automatique';

  @override
  String get resourceUpdateIntervalTip =>
      'L’intervalle de mise à jour automatique doit être supérieur à 0';

  @override
  String get hours => 'heures';

  @override
  String get minutes => 'minutes';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name est déjà à jour';
  }

  @override
  String geoUpdated(Object name) {
    return '$name mis à jour';
  }

  @override
  String secondsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secondes',
      one: '1 seconde',
    );
    return '$_temp0';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label proxys',
      one: '1 proxy',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label règles',
      one: '1 règle',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label groupes de proxys',
      one: '1 groupe de proxys',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => 'Changements majeurs';

  @override
  String get changelogFeatures => 'Nouveautés';

  @override
  String get changelogFixes => 'Corrections de bugs';

  @override
  String get changelogPerformance => 'Performances';

  @override
  String get changelogReverts => 'Annulations';

  @override
  String get close => 'Fermer';

  @override
  String get back => 'Retour';

  @override
  String get minimize => 'Réduire';

  @override
  String get maximize => 'Agrandir';

  @override
  String get unmaximize => 'Restaurer';

  @override
  String get pinWindow => 'Épingler la fenêtre';

  @override
  String get unpinWindow => 'Désépingler la fenêtre';

  @override
  String get exitFullScreen => 'Quitter le plein écran';

  @override
  String get torch => 'Lampe torche';

  @override
  String get pickFromAlbum => 'Choisir dans l’album';

  @override
  String get scrollToSelected => 'Défiler jusqu’à la sélection';

  @override
  String viewAllInApp(Object count) {
    return 'Tout voir dans l’app ($count au total)';
  }

  @override
  String get showMore => 'Développer';

  @override
  String get showLess => 'Réduire';

  @override
  String get previousMatch => 'Résultat précédent';

  @override
  String get nextMatch => 'Résultat suivant';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get noSearchResults => 'Aucun résultat';

  @override
  String get noActiveConnections => 'Aucune connexion active';

  @override
  String get noFailedConnections => 'Aucune connexion échouée';

  @override
  String get noFailedDnsQueries => 'Aucune requête DNS échouée';

  @override
  String get noCachedDnsQueries => 'Aucune requête DNS servie par le cache';

  @override
  String get noFailedHttpRequests => 'Aucune requête HTTP échouée';

  @override
  String get noRewrittenHttpRequests => 'Aucune requête HTTP réécrite';

  @override
  String get showPassword => 'Afficher le mot de passe';

  @override
  String get hidePassword => 'Masquer le mot de passe';

  @override
  String get authorize => 'Autoriser';

  @override
  String get installedAppsPermissionRequired =>
      'Autorisation de la liste des apps requise';

  @override
  String get installedAppsPermissionDesc =>
      'Ce système masque la liste des apps installées tant que l’autorisation n’est pas accordée. Accordez-la pour configurer le proxy par app.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'L’autorisation de la liste des apps a été refusée ; les apps installées ne peuvent donc pas être listées. Veuillez l’accorder manuellement dans les réglages du système.';

  @override
  String get outboundIp => 'IP sortante';

  @override
  String get ipAddress => 'Adresse IP';

  @override
  String get ipQualityGood => 'Bonne';

  @override
  String get ipQualityNormal => 'Normale';

  @override
  String get ipQualityRisky => 'À risque';

  @override
  String get ipType => 'Type';

  @override
  String get ipTypeResidential => 'Résidentielle';

  @override
  String get ipTypeMobile => 'Réseau mobile';

  @override
  String get ipTypeBusiness => 'Entreprise';

  @override
  String get ipTypeHosting => 'Centre de données';

  @override
  String get ipFlagProxy => 'Proxy';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Antécédents d’abus';

  @override
  String get ipOrganization => 'Organisation';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => 'Sources';

  @override
  String get ipQualityFailed => 'Impossible de déterminer le type de l’IP';

  @override
  String get ipQualityRetry => 'Vérifier à nouveau';

  @override
  String get ipSourceNoType => 'Aucun type';

  @override
  String get ipSourceRateLimited => 'Limite de débit atteinte';

  @override
  String get ipSourceIpMismatch => 'IP sortante différente';

  @override
  String get ipScore => 'Pureté';

  @override
  String get ipScoreBreakdown => 'Détail du score';

  @override
  String get ipScoreClear => 'Aucun signalement';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '$hits/$total sources';
  }

  @override
  String get ipScoreUnavailable => 'Aucun score';

  @override
  String get ipScoreNoDeductions => 'Aucune déduction';

  @override
  String get hideIp => 'Masquer l’IP';

  @override
  String get editorUnavailable => 'Éditeur indisponible';

  @override
  String get replace => 'Remplacer';

  @override
  String get replaceAll => 'Tout remplacer';

  @override
  String get cameraPermissionRequired =>
      'Autorisation de l’appareil photo requise';

  @override
  String get cameraPermissionDesc =>
      'Autorisez l’accès à l’appareil photo dans les réglages du système pour scanner des codes QR, ou choisissez une image de code QR dans l’album.';

  @override
  String get cameraUnavailable => 'Appareil photo indisponible';

  @override
  String get retry => 'Réessayer';

  @override
  String get invalidProfileQrcode =>
      'Ce code QR ne contient pas de lien de profil';

  @override
  String get dnsQueries => 'Requêtes DNS';

  @override
  String get recordType => 'Type d’enregistrement';

  @override
  String get answers => 'Réponses';

  @override
  String get responseCode => 'Code de réponse';

  @override
  String get error => 'Erreur';

  @override
  String get initiator => 'Initiateur';

  @override
  String get cache => 'Cache';

  @override
  String get yes => 'Oui';

  @override
  String get no => 'Non';

  @override
  String get nonTextProviderFile =>
      'Cette ressource externe n’est pas un fichier texte';

  @override
  String get addCustomProxy => 'Ajouter un proxy';

  @override
  String get definitionNotMap =>
      'La configuration doit être un mappage YAML avec un nom et un type';

  @override
  String get ruleTextInvalid =>
      'La règle doit commencer par un type pris en charge, par exemple DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      'Les règles doivent former une liste YAML avec une règle par élément, par exemple - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => 'Aucun proxy n’a pu être lu dans les liens';

  @override
  String shareLinkUnreadable(Object link) {
    return 'Aucun proxy n’a pu être lu dans $link';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name et autres ($count proxys)';
  }

  @override
  String get singleShareLinkOnly =>
      'Saisissez un seul lien ici ; pour en modifier plusieurs, utilisez la modification rapide de la liste';

  @override
  String get username => 'Nom d’utilisateur';

  @override
  String get emptyFallback => 'Repli si vide';

  @override
  String get defaultSelected => 'Sélection par défaut';

  @override
  String get hashByInUser => 'Hachage par utilisateur entrant';

  @override
  String get appProxiesEmpty => 'Aucun proxy local';

  @override
  String get nodes => 'Nœuds';

  @override
  String get localProxies => 'Proxys locaux';

  @override
  String get customIssueEmptyName => 'Le nom est vide';

  @override
  String customIssueReservedName(Object name) {
    return '$name est un nom de stratégie intégré et ne peut pas être utilisé ici';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return 'Le nom $name est déjà utilisé par un autre proxy ou groupe de proxys';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return 'Le cœur ne peut pas analyser ce proxy : $message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return 'Ces proxys ou stratégies n’existent pas : $names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return 'Ces fournisseurs de proxys n’existent pas : $names';
  }

  @override
  String get customIssueNoProxySource =>
      'Aucun proxy ni fournisseur de proxys n’est sélectionné ; le cœur rejette donc ce groupe';

  @override
  String customIssueGroupLoop(Object path) {
    return 'Les groupes de proxys se référencent mutuellement en boucle : $path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return 'Le repli si vide doit être un proxy, mais $name n’existe pas ou est un groupe de proxys';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name n’est pas une regex valide : $message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return 'Le proxy de connexion $name n’existe pas';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy se connecte via $target, qui renvoie à $proxy ; la connexion boucle';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return 'La connexion via $name renvoie au proxy qui l’utilise ; la connexion a donc été arrêtée';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return 'Script $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count éléments posent problème, et l’application de ce profil peut échouer';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label est encore utilisé par $profiles, qui ne fonctionneront plus correctement s’il est supprimé. Voulez-vous vraiment le supprimer ?';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label est encore nommé par des règles, des groupes de proxys, des proxys de connexion, le DNS ou le NTP de ce profil, qui cesseront de fonctionner s’il est supprimé. Voulez-vous vraiment le supprimer ?';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return 'Ces proxys seront supprimés : $removed. Une ligne dont le nom a changé compte comme un nouveau proxy, et les profils personnalisés qui nomment les proxys supprimés les signaleront comme manquants. Appliquer quand même ?';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return 'Ces proxys seront supprimés : $removed. Ceux-ci seront ajoutés : $added. Une ligne dont le nom a changé compte comme un nouveau proxy, et les profils personnalisés qui nomment les proxys supprimés les signaleront comme manquants. Appliquer quand même ?';
  }

  @override
  String get fontSize => 'Taille';

  @override
  String get large => 'Grande';

  @override
  String get extraLarge => 'Très grande';

  @override
  String get switchProfile => 'Changer de profil';

  @override
  String get lastUpdated => 'Dernière mise à jour';

  @override
  String get filters => 'Filtres';

  @override
  String get label => 'Libellé';

  @override
  String get regex => 'Regex';

  @override
  String get matchCase => 'Respecter la casse';

  @override
  String get iconSets => 'Jeux d’icônes';

  @override
  String get invalidIconSet => 'Jeu d’icônes non valide';

  @override
  String get recommendedIcons => 'Suggestions';

  @override
  String get localImage => 'Image locale';

  @override
  String get iconSetsEmptyTip =>
      'Aucun jeu d’icônes pour le moment. Ajoutez-en dans Ressources des profils personnalisés → Jeux d’icônes';

  @override
  String get outbound => 'Sortant';

  @override
  String get strictRoute => 'Route stricte';

  @override
  String get congestionController => 'Contrôle de congestion TCP';

  @override
  String get routeExcludeAddress => 'Adresses de route exclues';

  @override
  String get keepAliveIdle => 'Inactivité keep-alive TCP';

  @override
  String get disableKeepAlive => 'Désactiver le keep-alive TCP';

  @override
  String get routingMark => 'Marque de routage';

  @override
  String get strictRouteDesc =>
      'Avec IPv6 désactivé, la route stricte bloque aussi les connexions IPv6 de cet appareil.';

  @override
  String get initFailed => 'Échec du démarrage';

  @override
  String get initFailedTip =>
      'FlClash a rencontré une erreur au démarrage et ne peut pas continuer. Copiez les détails pour signaler le problème. Si cela se reproduit, effacer les données permet généralement de relancer l’app.';

  @override
  String get errorDetails => 'Détails de l’erreur';

  @override
  String get stackTrace => 'Trace de pile';

  @override
  String get clearDataAndExitTip =>
      'Cela supprime tous les profils, réglages et données locales, puis ferme l’app. Rouvrez-la pour repartir de zéro.';

  @override
  String clearDataFailed(Object detail) {
    return 'Impossible d’effacer les données : $detail';
  }

  @override
  String get bypassPrivateRoute => 'Contourner les adresses privées';

  @override
  String get disableIcmpForwarding => 'Désactiver le transfert ICMP';

  @override
  String get disableIcmpForwardingDesc =>
      'Avec le transfert ICMP désactivé, le ping n’indique plus la latence réelle.';

  @override
  String get excludeInterface => 'Interfaces exclues';

  @override
  String get includeInterface => 'Interfaces incluses';

  @override
  String get includeInterfaceDesc =>
      'Une fois défini, les interfaces exclues ne s’appliquent plus.';

  @override
  String get includeUid => 'ID utilisateur inclus';

  @override
  String get excludeUid => 'ID utilisateur exclus';

  @override
  String get excludeSrcPort => 'Ports source exclus';

  @override
  String get excludeDstPort => 'Ports de destination exclus';

  @override
  String get udpTimeout => 'Délai UDP';

  @override
  String get udpTimeoutDesc => 'Le délai UDP est en secondes.';

  @override
  String get dnsHijackDesc =>
      'Sans cette entrée, TUN détourne toutes les requêtes DNS vers le port 53 (any:53).';

  @override
  String get tunOverrideDesc =>
      'Les entrées ajoutées remplacent celles de tous les profils ; celles d’un profil personnalisé priment.';

  @override
  String get generalOverrideDesc =>
      'Les entrées ajoutées remplacent le réglage de chaque profil.';

  @override
  String get profileTunSettingsDesc =>
      'Pour ce profil seulement ; prime sur les remplacements TUN des réglages réseau.';

  @override
  String settingsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réglages',
      one: '1 réglage',
    );
    return '$_temp0';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count actifs';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments',
      one: '1 élément',
    );
    return '$_temp0';
  }

  @override
  String get additionalPrefix => 'Préfixe du nom';

  @override
  String get additionalSuffix => 'Suffixe du nom';

  @override
  String get skipCertVerify => 'Ignorer la vérification du certificat';

  @override
  String get ipVersion => 'Version d’IP';

  @override
  String get addFilters => 'Ajouter des filtres';

  @override
  String failedItem(Object label, Object message) {
    return '$label : $message';
  }

  @override
  String failedCount(Object count) {
    return '$count éléments en échec. Appuyez pour afficher';
  }

  @override
  String get importConfigInvalid =>
      'Ce fichier n’est pas une configuration importable';

  @override
  String get importConfigReplaceTip =>
      'L’importation remplace les groupes de proxys, les règles et les réglages actuels de ce profil';

  @override
  String get networkName => 'Nom du réseau';

  @override
  String get networkSecret => 'Secret du réseau';

  @override
  String get peers => 'Pairs';

  @override
  String get virtualIpv4 => 'IPv4 virtuelle';

  @override
  String get hostname => 'Nom d’hôte';

  @override
  String get exitNodes => 'Nœuds de sortie';

  @override
  String get cipher => 'Chiffrement';

  @override
  String get protocol => 'Protocole';

  @override
  String get protocolParam => 'Paramètre du protocole';

  @override
  String get obfs => 'Obfuscation';

  @override
  String get obfsParam => 'Paramètre d’obfuscation';

  @override
  String get obfsPassword => 'Mot de passe d’obfuscation';

  @override
  String get obfsMode => 'Mode d’obfuscation';

  @override
  String get obfsHost => 'Hôte d’obfuscation';

  @override
  String get plugin => 'Plugin';

  @override
  String get pluginMode => 'Mode du plugin';

  @override
  String get pluginHost => 'Hôte du plugin';

  @override
  String get pluginPath => 'Chemin du plugin';

  @override
  String get pluginUsername => 'Nom d’utilisateur du plugin';

  @override
  String get pluginPassword => 'Mot de passe du plugin';

  @override
  String get pluginCipher => 'Chiffrement du plugin';

  @override
  String get privateKey => 'Clé privée';

  @override
  String get publicKey => 'Clé publique';

  @override
  String get privateKeyPassphrase => 'Phrase secrète de la clé privée';

  @override
  String get preSharedKey => 'Clé prépartagée';

  @override
  String get secretKey => 'Clé';

  @override
  String get transport => 'Transport';

  @override
  String get uploadBandwidth => 'Bande passante d’envoi';

  @override
  String get downloadBandwidth => 'Bande passante de réception';

  @override
  String get protocolVersion => 'Version du protocole';

  @override
  String get portHopping => 'Saut de port';

  @override
  String get hopInterval => 'Intervalle de saut';

  @override
  String get congestionControl => 'Contrôle de congestion';

  @override
  String get udpRelayMode => 'Mode de relais UDP';

  @override
  String get allowedIps => 'IP autorisées';

  @override
  String get remoteDnsResolve => 'Résolution DNS distante';

  @override
  String get clientFingerprint => 'Empreinte client';

  @override
  String get requestHeaders => 'En-têtes de requête';

  @override
  String transportHeaders(Object transport) {
    return 'En-têtes $transport';
  }

  @override
  String get required => 'Obligatoire';

  @override
  String get ageSecretKey => 'Clé secrète age';

  @override
  String get ageEncryptedProfile => 'Profil chiffré';

  @override
  String get ageSecretKeyRequiredTip =>
      'Ce profil est chiffré avec age et nécessite une clé secrète age pour être déchiffré';

  @override
  String get currentOutboundDesc =>
      'Contient le bouton de démarrage et ne peut pas être retiré';

  @override
  String get running => 'En cours d’exécution';

  @override
  String get root => 'Root';

  @override
  String get notRunning => 'À l’arrêt';

  @override
  String trafficPeak(Object value) {
    return 'Pic $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Total $value';
  }

  @override
  String get ipTypeUnknown => 'Type inconnu';

  @override
  String get tapIconToRetry => 'Appuyez sur l’icône pour réessayer';

  @override
  String get networkTakeover => 'Prise en charge du trafic';

  @override
  String portValue(Object port) {
    return 'Port $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problèmes',
      one: '1 problème',
    );
    return '$_temp0';
  }

  @override
  String get serviceAllAvailable => 'Tout est disponible';

  @override
  String get serviceShownOnDashboard => 'Affiché sur le tableau de bord';

  @override
  String groupTimeoutCount(Object count) {
    return '$count expirés';
  }

  @override
  String get groupCountUnit => 'groupes';

  @override
  String groupCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes',
      one: '1 groupe',
    );
    return '$_temp0';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Les groupes s’affichent ici une fois le cœur démarré';

  @override
  String get usedShort => 'utilisé';

  @override
  String profileUpdatedAt(Object time) {
    return 'Mis à jour $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours restants',
      one: '1 jour restant',
    );
    return 'Expire le $date, $_temp0';
  }

  @override
  String profileDaysLeft(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours restants',
      one: '1 jour restant',
    );
    return '$_temp0';
  }

  @override
  String get target => 'Cible';

  @override
  String get outboundExit => 'Sortie';

  @override
  String get duration => 'Durée';

  @override
  String get traffic => 'Trafic';

  @override
  String get initiatorShort => 'De';

  @override
  String get result => 'Résultat';

  @override
  String get elapsed => 'Durée';

  @override
  String get connectionStats => 'Statistiques de connexion';

  @override
  String get connectionStatsDesc =>
      'Connexions en direct, requêtes récentes et requêtes DNS';

  @override
  String get memoryInfoDesc => 'Mémoire utilisée par l’app et le cœur';

  @override
  String get done => 'Terminé';

  @override
  String get dashboardAddableSection => 'Disponibles à l’ajout';

  @override
  String get statusCardSettings => 'Réglages de la carte d’état';

  @override
  String get statusExitAddress => 'Vérification de l’IP de sortie';

  @override
  String get statusExitAddressDesc =>
      'Désactivée, la carte affiche la durée d’exécution, le profil et le mode de sortie';

  @override
  String get statusStyleClassic => 'Classique';

  @override
  String get statusStyleBloom => 'Éclosion';

  @override
  String dashboardReplaceCard(Object name) {
    return 'Remplacer « $name »';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$label règles SUB-RULE ont été abandonnées, car les profils personnalisés ne prennent pas en charge les sous-règles',
      one:
          '1 règle SUB-RULE a été abandonnée, car les profils personnalisés ne prennent pas en charge les sous-règles',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => 'Inclure automatiquement';

  @override
  String get allReferencedProxies => 'Tous les proxys référencés';

  @override
  String get allReferencedProxyProviders =>
      'Tous les fournisseurs de proxys référencés';

  @override
  String get clearDnsCache => 'Vider le cache DNS';

  @override
  String get dnsCacheCleared => 'Cache DNS vidé';

  @override
  String get clearDnsCacheFailed => 'Échec du vidage du cache DNS';

  @override
  String get select => 'Sélectionner';

  @override
  String get preferred => 'Préféré';

  @override
  String get addToLocalProxies => 'Ajouter aux proxys locaux';

  @override
  String addedToLocalProxies(Object name) {
    return '$name ajouté aux proxys locaux';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '$name est déjà dans les proxys locaux';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'Déchiffrement HTTPS';

  @override
  String get httpCapture => 'Capture HTTP';

  @override
  String get httpCaptureNoHosts =>
      'Rien n’est enregistré tant qu’aucun hôte n’est ajouté dans Nom d’hôte.';

  @override
  String get httpCaptureLimit => 'Nombre maximal d’enregistrements';

  @override
  String get httpCaptureMemoryOnly => 'Gardé en mémoire uniquement';

  @override
  String get httpRequests => 'Requêtes HTTP';

  @override
  String httpRequestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requêtes HTTP',
      one: '1 requête HTTP',
    );
    return '$_temp0';
  }

  @override
  String latestHttpRequest(String request) {
    return 'Dernière : $request';
  }

  @override
  String get httpRequestsMissing =>
      'Les requêtes envoyées avant l\'activation de la capture, ou déjà effacées, ne sont pas listées.';

  @override
  String get noHttpRequests => 'Aucune requête pour l’instant';

  @override
  String get noHttpRequestsHint =>
      'Cette connexion est déchiffrée, et ses requêtes HTTP s’afficheront ici';

  @override
  String get httpRequestCleared =>
      'L\'enregistrement de cette requête a été effacé';

  @override
  String get httpCaptureOff => 'La capture est désactivée';

  @override
  String get inProgress => 'En cours';

  @override
  String get method => 'Méthode';

  @override
  String get originalUrl => 'URL d\'origine';

  @override
  String get httpTiming => 'Temps';

  @override
  String get httpWaiting => 'Attente de la réponse';

  @override
  String get httpReceiving => 'Réception';

  @override
  String get requestBody => 'Corps de la requête';

  @override
  String get response => 'Réponse';

  @override
  String get responseBody => 'Corps de la réponse';

  @override
  String get responseHeaders => 'En-têtes de réponse';

  @override
  String get matchedRules => 'Règles appliquées';

  @override
  String get overview => 'Aperçu';

  @override
  String get viewAll => 'Tout afficher';

  @override
  String get copyAsBase64 => 'Copier en Base64';

  @override
  String get copyAsCurl => 'Copier en cURL';

  @override
  String get closeConnection => 'Fermer la connexion';

  @override
  String get copyHost => 'Copier l’hôte';

  @override
  String get copyDestination => 'Copier la destination';

  @override
  String get copyRequest => 'Copier la requête';

  @override
  String get copyResponse => 'Copier la réponse';

  @override
  String get copyResponseBody => 'Copier le corps de la réponse';

  @override
  String get httpBodyProtobufGuess =>
      'Lu comme Protobuf sans schéma : numéros de champ uniquement, types supposés.';

  @override
  String get exportHar => 'Exporter en HAR';

  @override
  String get mitmAddRejectRule => 'Ajouter une règle de rejet';

  @override
  String get mitmAddMapLocalRule => 'Ajouter une règle de mappage local';

  @override
  String get httpExportPrivateTitle => 'Contient des données privées';

  @override
  String get httpExportPrivate =>
      'Une requête peut contenir des cookies, des jetons, des mots de passe et le contenu de formulaires. Vérifiez ce que vous partagez, et avec qui.';

  @override
  String get mitmRuleCopiedForStash =>
      'Ce module est une surcharge Stash : la règle a été copiée pour que vous l’ajoutiez à la main.';

  @override
  String get binaryData => 'Données binaires';

  @override
  String get httpBodyNotKept => 'Non enregistré faute de mémoire.';

  @override
  String get httpBodyTruncated => 'Seul le début de ce corps a été enregistré.';

  @override
  String httpBodyUndecoded(Object encoding) {
    return 'Impossible de décoder $encoding, les données sont affichées telles qu’envoyées.';
  }

  @override
  String get mitmEnableTip =>
      'FlClash pourra lire tout ce qui est envoyé aux hôtes déchiffrés, cookies et mots de passe compris. N’activez cette option que pour les hôtes à réécrire.';

  @override
  String get generateCertificate => 'Générer le certificat';

  @override
  String get regenerateCertificate => 'Régénérer le certificat';

  @override
  String get regenerateCertificateTip =>
      'Le nouveau certificat remplace l’actuel, que FlClash retire des racines de confiance de cet appareil quand il le peut. Chaque autre appareil qui fait confiance à l’actuel doit installer le nouveau.';

  @override
  String get exportCertificate => 'Exporter le certificat';

  @override
  String get installCertificate => 'Installer dans le système';

  @override
  String get installCertificateSuccess => 'Certificat installé';

  @override
  String validUntil(Object date) {
    return 'Valide jusqu’au $date';
  }

  @override
  String get mitmCertificateExportTip =>
      'Exportez-le et faites-lui confiance sur les appareils à déchiffrer.';

  @override
  String get mitmTrustReady => 'Approuvé';

  @override
  String get mitmTrustUntrusted => 'Pas entièrement approuvé';

  @override
  String get mitmTrustNotInstalled => 'Non installé';

  @override
  String get mitmTrustChecking => 'Vérification…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      'Seules les applications qui font confiance aux certificats utilisateur, surtout les navigateurs, sont déchiffrées.';

  @override
  String get mitmAndroidRootDesc =>
      'Sans root, seules les applications qui font confiance aux certificats utilisateur sont déchiffrées.';

  @override
  String get mitmCertificateLinuxTip =>
      'Les navigateurs Flatpak nécessitent d’importer le certificat exporté à la main.';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome et Firefox ont leurs propres magasins de certificats, qui nécessitent certutil : $command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return 'Pas encore dans : $stores';
  }

  @override
  String get httpRequestsReadFailed => 'Impossible de lire les requêtes';

  @override
  String get requestBodyReadFailed =>
      'Impossible de lire le corps de la requête';

  @override
  String get responseBodyReadFailed =>
      'Impossible de lire le corps de la réponse';

  @override
  String mitmGrpcOverLimit(Object size) {
    return 'Dépasse $size Mo une fois décompressé ; affiché compressé';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return 'Installé mais non approuvé dans : $stores';
  }

  @override
  String get mitmSystemStoreFailed =>
      'Impossible d’ajouter le certificat aux racines de confiance du système';

  @override
  String get mitmRootUntilReboot =>
      'Aucun Magisk, KernelSU ou APatch n’a été trouvé pour conserver le certificat. Installez-le de nouveau après le redémarrage de l’appareil.';

  @override
  String get mitmRootPendingReboot =>
      'Le certificat prendra effet après le redémarrage de l’appareil.';

  @override
  String get mitmInstallSystemCaTip =>
      'Root a été détecté : le certificat sera ajouté aux certificats de confiance du système sous forme de module Magisk, KernelSU ou APatch « FlClash MITM CA ». Toutes les applications de l’appareil lui feront alors confiance, et quiconque détient sa clé privée pourra déchiffrer le trafic HTTPS de l’appareil. Pour annuler, régénérez le certificat ou supprimez le module dans le gestionnaire root, puis redémarrez. Si root est refusé, il sera installé comme certificat utilisateur.';

  @override
  String get mitmInstallUserCaTip =>
      'Root n’a pas été détecté : le certificat ne peut être installé que comme certificat utilisateur. Seules les applications qui font confiance aux certificats utilisateur, surtout les navigateurs, sont déchiffrées ; les autres échouent sur les hôtes listés, ne listez donc pas leurs hôtes. À partir d’Android 11, vous terminez l’installation vous-même dans les paramètres système.';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return '$fileName est enregistré dans Téléchargements. Installez-le dans Paramètres › Sécurité › Chiffrement et identifiants › Installer un certificat › Certificat CA.';
  }

  @override
  String get openSettings => 'Ouvrir les paramètres';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return 'Supprimez l’ancien certificat, $name, dans Paramètres › Sécurité › Chiffrement et identifiants › Identifiants de confiance › Utilisateur, puis installez le nouveau.';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return 'Impossible de supprimer l’ancien certificat, $name. Retirez-le vous-même des racines de confiance.';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return 'L’ancien certificat, $name, figure toujours parmi les certificats de confiance du système. Autorisez l’accès root à FlClash dans votre gestionnaire root puis régénérez-le, ou supprimez-y le module « FlClash MITM CA » et redémarrez.';
  }

  @override
  String get removeCertificate => 'Supprimer le certificat';

  @override
  String get removeCertificateSuccess => 'Certificat supprimé';

  @override
  String get mitmSystemStoreRemoveFailed =>
      'Impossible de retirer le certificat des racines de confiance du système';

  @override
  String get mitmRemoveInSettings => 'Supprimer dans les Paramètres';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android ne permet pas aux applications de supprimer les certificats utilisateur. Supprimez $name dans Paramètres › Sécurité › Chiffrement et identifiants › Identifiants de confiance › Utilisateur.';
  }

  @override
  String get mitmCannotRemove => 'Suppression impossible';

  @override
  String get mitmRemoveSystemCertificateTip =>
      'Le module root « FlClash MITM CA » a ajouté le certificat au système. Autorisez l’accès root à FlClash dans votre gestionnaire root puis réessayez, ou supprimez-y le module et redémarrez.';

  @override
  String get mitmDecryptHost => 'Déchiffrer cet hôte';

  @override
  String mitmDecryptHostTip(Object host) {
    return 'Ajouter $host à la liste des noms d’hôte ? FlClash pourra lire ce qui lui est envoyé, cookies et mots de passe compris.';
  }

  @override
  String get mitmClientRefusedCertificate =>
      'Le client a refusé le certificat. Installez l’AC, ou excluez cet hôte si l’application épingle son certificat.';

  @override
  String get mitmExcludeHost => 'Exclure du déchiffrement';

  @override
  String mitmExcludeHostTip(Object host) {
    return 'Ajouter -$host en tête de la liste des noms d’hôte ? L’hôte ne sera alors plus jamais déchiffré.';
  }

  @override
  String get urlRewrite => 'Réécriture d’URL';

  @override
  String get headerRewrite => 'Réécriture d’en-têtes';

  @override
  String get bodyRewrite => 'Réécriture du corps';

  @override
  String get mapLocal => 'Mappage local';

  @override
  String get requestBodyMock => 'Remplacement du corps de la requête';

  @override
  String get clientSourceAddress => 'Adresses des clients';

  @override
  String get skipVerifyHostname => 'Hôtes sans vérification de certificat';

  @override
  String get mitmModules => 'Modules';

  @override
  String get mitmModule => 'Module';

  @override
  String get mitmModuleInvalid =>
      'Ce n’est ni un module Surge, ni un plugin Loon, ni un extrait Quantumult X, ni une surcharge Stash';

  @override
  String get arguments => 'Arguments';

  @override
  String get mitmRoutingRules => 'Règles de routage';

  @override
  String get mitmIgnoredLines => 'Lignes ignorées';

  @override
  String get mitmModuleRulesDesc => 'Évaluées avant les règles du profil.';

  @override
  String get mitmRequestRulesDesc =>
      'Les règles URL-REGEX et USER-AGENT agissent comme des réécritures d’URL, en HTTPS seulement pour les hôtes listés.';

  @override
  String mitmActionModule(Object module) {
    return 'De $module';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return 'Écrit pour $system ; certaines lignes peuvent ne pas correspondre aux applications de cet appareil.';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return 'Le module exige $requirement, que cet appareil ne remplit pas ; il risque de ne pas fonctionner comme prévu.';
  }

  @override
  String mitmExitModules(Object modules) {
    return 'Des modules : $modules';
  }

  @override
  String get mitmModuleRiskTitle => 'Activer ce module ?';

  @override
  String get mitmNetworkRisk =>
      'Tant qu’il est activé, il remplace ces réglages réseau.';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return 'Une fois activé, les certificats des serveurs de ces hôtes ne sont plus vérifiés : un serveur qui se fait passer pour eux passera inaperçu : $hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return 'Il ne déchiffre que le trafic de ces clients : $addresses. Avec TUN activé, les apps de cet appareil arrivent depuis l’adresse de TUN et peuvent donc être exclues.';
  }

  @override
  String get mitmClientSourceTunTip =>
      'Avec TUN activé, incluez son adresse pour déchiffrer les apps de cet appareil.';

  @override
  String get mitmNetworkChanges => 'Réglages réseau';

  @override
  String mitmChangeReplace(Object values) {
    return 'Remplacé par $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return 'Ajoute $values en tête';
  }

  @override
  String mitmChangeAppend(Object values) {
    return 'Ajoute $values';
  }

  @override
  String get mitmChangeOverridesYours => 'Passe avant votre réglage';

  @override
  String mitmChangeReplacedBy(Object module) {
    return 'Remplacé par le module $module';
  }

  @override
  String mitmSkipSection(Object section) {
    return 'La section [$section] n’est pas prise en charge';
  }

  @override
  String get mitmSkipSetting => 'Ce réglage n’est pas pris en charge';

  @override
  String get mitmSkipScriptType =>
      'Ce type de script n\'est pas pris en charge';

  @override
  String get mitmSkipRule => 'Ce type de règle n’est pas pris en charge';

  @override
  String get mitmSkipFinalRule =>
      'Les règles du module passent en premier ; une règle finale masquerait toutes les suivantes';

  @override
  String get mitmSkipDeviceRule =>
      'Cette règle a besoin d’informations sur l’appareil ou le réseau que FlClash ne peut pas lire';

  @override
  String get mitmSkipRequirement =>
      'Cet appareil ne remplit pas la condition de cette ligne';

  @override
  String get mitmSkipManagedCa =>
      'FlClash gère le certificat de l’AC ; un module ne peut pas le modifier';

  @override
  String get mitmSkipProxies =>
      'Un module ne peut pas modifier les proxys ni les groupes de proxys';

  @override
  String get mitmSkipAppOnly =>
      'Fonction propre à l’app d’origine, sans équivalent dans FlClash';

  @override
  String get mitmSkipReflect =>
      'FlClash ne peut pas renvoyer les paquets à leur expéditeur';

  @override
  String get mitmSkipSkipVerifyAll =>
      'La vérification des certificats n’est pas désactivée pour tous les hôtes';

  @override
  String get mitmSkipRelativeData =>
      'Le fichier que nomme cette ligne n’est pas joint ; utilisez une URL ou joignez-le';

  @override
  String get mitmSkipUnreadable => 'Cette ligne est illisible';

  @override
  String get mitmSkipNoSection => 'Cette ligne n’est dans aucune section';

  @override
  String get mitmSkipRequirementUnreadable =>
      'La condition requise de cette ligne est illisible';

  @override
  String get mitmSkipPolicy => 'La stratégie de cette règle ne désigne rien';

  @override
  String get mitmSkipNestedRuleSet =>
      'Un ensemble de règles ne peut pas en inclure un autre';

  @override
  String get mitmSkipCondition => 'Cette condition ne peut pas être vérifiée';

  @override
  String get mitmSkipRuntimeValue =>
      'Cette ligne demande une valeur que seule la requête en cours possède';

  @override
  String get mitmResources => 'Fichiers distants';

  @override
  String get mitmResourceOk => 'Téléchargé';

  @override
  String get mitmResourceFetching => 'Téléchargement en cours';

  @override
  String get mitmResourceMissing => 'Pas encore téléchargé';

  @override
  String get mitmFetchDns =>
      'Échec du téléchargement : le nom d’hôte n’a pas pu être résolu';

  @override
  String get mitmFetchTls =>
      'Échec du téléchargement : la connexion sécurisée n’a pas pu être établie';

  @override
  String get mitmFetchTimeout =>
      'Échec du téléchargement : le serveur a mis trop de temps';

  @override
  String get mitmFetchConnection =>
      'Échec du téléchargement : la connexion a été perdue';

  @override
  String get mitmFetchOther => 'Échec du téléchargement';

  @override
  String get mitmResourcesFetch => 'Télécharger à nouveau';

  @override
  String mitmFetchHttp(int status) {
    return 'Échec du téléchargement : le serveur a répondu $status';
  }

  @override
  String get mitmAddLocalFile => 'Ajouter un fichier local';

  @override
  String get mitmNewModule => 'Nouveau module';

  @override
  String get mitmAttachments => 'Pièces jointes';

  @override
  String get mitmAttachmentsDesc =>
      'Les lignes désignent les pièces jointes par leur nom de fichier, comme script-path=a.js.';

  @override
  String mitmFileTooLarge(Object size) {
    return 'Le fichier dépasse $size Mo';
  }

  @override
  String get mitmSkipDisabled => 'Désactivé par un argument';

  @override
  String get mitmSkipEvent => 'Cet événement n\'est pas pris en charge';

  @override
  String get mitmRunScript => 'Exécuter maintenant';

  @override
  String get mitmScriptCron => 'Planifié';

  @override
  String get mitmScriptEvent => 'Événement';

  @override
  String get mitmScriptGeneric => 'Générique';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => 'Exclu';

  @override
  String get mitmScriptNoOutput => 'Le script s\'est terminé sans sortie';

  @override
  String get mitmScriptRiskTitle => 'Exécuter les scripts de ce module ?';

  @override
  String get mitmModulesTurnedOff => 'Modules désactivés';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return 'Une mise à jour de $name a apporté des scripts ou des changements réseau que vous n\'avez pas acceptés';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les mises à jour de $count modules ont apporté des scripts ou des changements réseau que vous n\'avez pas acceptés',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      'Ses scripts lisent et modifient le trafic des hôtes qu\'ils ciblent, cookies et jetons compris, et peuvent envoyer leurs propres requêtes. Ne l\'activez que si vous faites confiance à sa source. Une fois activé, ses mises à jour s\'appliquent sans nouvelle demande.';

  @override
  String get mitmModuleUnreadableRisk =>
      'Le fichier du module est illisible, on ne sait donc pas ce qu\'il modifie. Ne l\'activez que si vous faites confiance à sa source.';

  @override
  String get mitmModuleHostsUnread =>
      'Impossible de lire les hôtes de ce module';

  @override
  String get skipServerCertVerify =>
      'Ignorer la vérification du certificat serveur';

  @override
  String get blockQuic => 'Bloquer QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => 'Déchiffrer sans confiance locale';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$invalid sur $total invalides';
  }

  @override
  String get downloadingUpdate => 'Téléchargement de la mise à jour';

  @override
  String get updateFailed => 'Échec de la mise à jour';

  @override
  String get updateDownloadTest => 'Test de téléchargement de mise à jour';

  @override
  String get liveStatusTest => 'Test des cartes d’état en direct';

  @override
  String get updateDownloadStarted =>
      'Téléchargement de la mise à jour lancé. Suivez la progression sur le tableau de bord.';

  @override
  String get updateReady => 'Mise à jour prête';

  @override
  String get updateReadyTip =>
      'La mise à jour est téléchargée. Touchez pour l’installer.';

  @override
  String get stopUpdateDownloadTip =>
      'Arrêter le téléchargement de la mise à jour ?';

  @override
  String get forceRestartCoreAsk => 'Forcer le redémarrage du cœur ?';

  @override
  String get forceRestartCoreAskDesc =>
      'Les connexions en cours seront coupées';

  @override
  String get stopUpdateDownloadDesc =>
      'Ce qui est déjà téléchargé est supprimé';

  @override
  String get stopDownload => 'Arrêter';

  @override
  String get updateInstallFailed =>
      'Impossible d\'installer la mise à jour. Vous pouvez la télécharger depuis la page de publication.';

  @override
  String get updateNotVerified =>
      'La mise à jour téléchargée n\'a pas pu être vérifiée.';

  @override
  String get updateRestartTip =>
      'FlClash se ferme pour installer la mise à jour et se rouvre une fois terminée.';

  @override
  String get updateDownloadFailed =>
      'Impossible de télécharger la mise à jour.';

  @override
  String get updateFileMissing =>
      'La publication ne contient pas le fichier de mise à jour. Téléchargez-le depuis la page de publication.';

  @override
  String get defaultNameserverDesc =>
      'Résout les noms des autres serveurs DNS. Adresses IP uniquement.';

  @override
  String get nameserverDesc =>
      'Serveurs DNS utilisés par défaut, par ex. 223.5.5.5, tls://1.1.1.1 ou https://dns.google/dns-query.';

  @override
  String get fallbackDesc =>
      'Utilisés à la place de Nameserver quand le filtre de repli juge sa réponse polluée.';

  @override
  String get proxyServerNameserverDesc =>
      'Sert uniquement à résoudre les noms des serveurs proxy.';

  @override
  String get proxyServerNameserverPolicyDesc =>
      'Les noms de serveurs proxy correspondants utilisent le serveur DNS indiqué ici plutôt que Proxy Server Nameserver.';

  @override
  String get directNameserverDesc =>
      'Résout les domaines des connexions directes.';

  @override
  String get nameserverPolicyDesc =>
      'Les domaines correspondants utilisent le serveur DNS indiqué ici plutôt que Nameserver et Fallback.';

  @override
  String get fakeipFilterDesc =>
      'Ces domaines reçoivent leur vraie IP au lieu d’une Fake-IP. En mode whitelist, eux seuls reçoivent une Fake-IP.';

  @override
  String get fallbackFilterGeositeDesc =>
      'Les domaines de ces catégories GeoSite sont résolus directement par Fallback.';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Si Nameserver renvoie une IP de ces plages, la réponse de Fallback est utilisée.';

  @override
  String get fallbackFilterDomainDesc =>
      'Ces domaines sont résolus directement par Fallback.';

  @override
  String get liveStatus => 'État en direct';

  @override
  String get coreStopped => 'Cœur arrêté';

  @override
  String get coreStoppedDesc => 'L’application a perdu la connexion au cœur';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'L’application a perdu la connexion au cœur : $reason';
  }

  @override
  String get coreUnavailableTip =>
      'Le cœur n’est pas en marche. Réessayez une fois qu’il aura démarré.';

  @override
  String mixedPortReset(Object value, Object port) {
    return 'Le port mixte ne peut pas être $value, il a été remis à $port';
  }

  @override
  String get restartCore => 'Redémarrer le cœur';

  @override
  String get installUpdate => 'Installer la mise à jour';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index sur $count';
  }

  @override
  String get coreStarting => 'Démarrage du cœur';

  @override
  String get coreStartingDesc => 'Connexion au cœur';

  @override
  String get coreRunning => 'Cœur en marche';

  @override
  String get coreRunningDesc => 'L’application est connectée au cœur';

  @override
  String get forceRestartCore => 'Forcer le redémarrage';

  @override
  String get configWarnings => 'Avertissements de configuration';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avertissements au chargement de la configuration',
      one: '1 avertissement au chargement de la configuration',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'Port HTTP';

  @override
  String get dnsServer => 'Serveur DNS';

  @override
  String get serviceFaults => 'Services non démarrés';

  @override
  String get faultAddressInUse => 'L\'adresse est déjà utilisée.';

  @override
  String get faultAddressNotAvailable =>
      'L\'adresse n\'existe pas sur cet appareil.';

  @override
  String get faultPermissionDenied => 'Autorisation refusée.';

  @override
  String get tunStartFailed =>
      'Le TUN n\'a pas pu démarrer et ne sera plus essayé pendant cette exécution.';

  @override
  String get vpnPermissionNotGranted =>
      'L\'autorisation VPN n\'a pas été accordée, le VPN n\'a donc pas démarré. Un VPN permanent défini pour une autre application l\'empêche aussi.';

  @override
  String get vpnServiceStartFailed => 'Le service VPN n\'a pas pu démarrer.';

  @override
  String get requestPath => 'Chemin';

  @override
  String get statusCode => 'Code d’état';

  @override
  String get contentKind => 'Type';

  @override
  String get httpRewritten => 'Réécrites';

  @override
  String get httpAnswerReject => 'Rejetée';

  @override
  String get httpAnswerRedirect => 'Redirigée';

  @override
  String get httpAnswerScript => 'Réponse de script';

  @override
  String get httpBodyText => 'Texte';

  @override
  String get httpBodyImage => 'Image';

  @override
  String get regexReplace => 'Remplacement par regex';

  @override
  String get owningConnection => 'Connexion';

  @override
  String get selectHttpRequest => 'Sélectionnez une requête';

  @override
  String get selectHttpRequestHint =>
      'Sa requête, sa réponse et ses temps s’affichent ici';

  @override
  String httpConditionShows(String count) {
    return 'Requêtes affichées : $count';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '$field dans la liste';
  }

  @override
  String get httpConditionTip =>
      'Les conditions d’un même champ en demandent une seule, celles de champs différents toutes.';

  @override
  String get meshNetworks => 'Réseau maillé';

  @override
  String get enableTailscale => 'Activer Tailscale';

  @override
  String get tailnetOff => 'Désactivé';

  @override
  String get tailnetIdle => 'Connexion au démarrage';

  @override
  String get needsSignIn => 'Connexion requise';

  @override
  String get needsApproval => 'En attente d’approbation';

  @override
  String get tailnetFailed => 'Erreur';

  @override
  String get localAddress => 'Adresse de cet appareil';

  @override
  String get meshTunOffNote =>
      'Sans TUN, seules les applications utilisant le proxy accèdent à ce réseau.';

  @override
  String get signIn => 'Se connecter';

  @override
  String get exitNode => 'Nœud de sortie';

  @override
  String get acceptSubnetRoutes => 'Accepter les routes de sous-réseau';

  @override
  String get meshDevices => 'Appareils';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total en ligne';
  }

  @override
  String get meshExitNodeNote =>
      'Le nœud de sortie ne sert qu’au trafic que les règles ou groupes envoient vers TAILSCALE.';

  @override
  String get meshSubnetBypassNote =>
      'Tant que les adresses privées sont contournées, les routes en 10.0.0.0/8 et 192.168.0.0/16 ne passent pas par FlClash.';

  @override
  String get deviceName => 'Nom de l’appareil';

  @override
  String get controlServer => 'Serveur de contrôle';

  @override
  String get authKey => 'Clé d’authentification';

  @override
  String optionalUsesNamed(Object name) {
    return 'Facultatif, sinon $name';
  }

  @override
  String get optionalUsesOfficialControl =>
      'Facultatif, sinon serveur Tailscale';

  @override
  String get authKeyEmptyTip => 'Facultatif, sinon par navigateur';

  @override
  String get advancedOptions => 'Avancé';

  @override
  String get ephemeralDevice => 'Appareil éphémère';

  @override
  String get exitNodeLanAccess => 'Autoriser le LAN avec un nœud de sortie';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get signOutTailscaleTip =>
      'Cet appareil quitte le tailnet jusqu’à la prochaine connexion.';

  @override
  String onlineDevices(Object count) {
    return 'En ligne $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'Hors ligne $count';
  }

  @override
  String lastSeenAt(Object time) {
    return 'Vu $time';
  }

  @override
  String get subnetRoutes => 'Routes de sous-réseau';

  @override
  String get keyExpiry => 'Expiration de la clé';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return 'Relayé par $via';
  }

  @override
  String pingViaPeer(Object via) {
    return 'Relayé par le pair $via';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale connecté';

  @override
  String get tailnetConnectingTitle => 'Connexion à Tailscale';

  @override
  String get tailnetConnectingDesc =>
      'Récupération des informations auprès du serveur de contrôle.';

  @override
  String get tailnetSignInTitle => 'Connectez-vous à Tailscale';

  @override
  String get tailnetSignInDesc =>
      'La connexion se fait après l’identification dans le navigateur.';

  @override
  String get tailnetApprovalTitle => 'En attente de l’administrateur';

  @override
  String get tailnetApprovalDesc =>
      'Identifié. La connexion se fera après l’approbation de cet appareil.';

  @override
  String get tailnetFailedTitle => 'Échec de la connexion à Tailscale';

  @override
  String get manage => 'Gérer';

  @override
  String get notSignedIn => 'Non connecté';

  @override
  String thisDeviceAddress(Object address) {
    return 'Cet appareil $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return 'Nœud de sortie : $name';
  }

  @override
  String get updateRequiredTitle => 'Mise à jour requise';

  @override
  String get updateRequiredDesc =>
      'Cette version n’est plus prise en charge. Veuillez mettre à jour FlClash pour continuer.';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · Risque de sécurité détecté';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return 'Score $score/100 ($count risque(s) critique(s)). Vérifiez et protégez.';
  }

  @override
  String get securityAuditTitle => 'Analyse de sécurité VPN';

  @override
  String get securityAuditSubtitle =>
      'Détection MITM, détournement hosts, nœuds en clair et fuites';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — Touchez pour détails et protection';
  }

  @override
  String get securityLevelSafe => 'Sûr';

  @override
  String get securityLevelCaution => 'Prudence';

  @override
  String get securityLevelDanger => 'Dangereux';

  @override
  String get securityLevelTrusted => 'Fiable';

  @override
  String get securityRescan => 'Réanalyser le profil';

  @override
  String get securityScannedCounts => 'Éléments analysés';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies nœuds · $rules règles';
  }

  @override
  String get securityAutoHarden => 'Protéger et renforcer';

  @override
  String get securityAutoHardenDesc =>
      'Verrouiller LAN/contrôleur, forcer DoH DNS et activer la confidentialité max';

  @override
  String get securityAutoHardenApplied =>
      'Renforcement de sécurité appliqué à la configuration active';

  @override
  String get securityTrustProfile =>
      'Faire confiance à ce profil et ne plus rappeler';

  @override
  String get securityTrustProfileDesc =>
      'Désactive les alertes répétées (avertit toujours en cas de MITM ou d\'usurpation d\'hôtes sensibles)';

  @override
  String get securityTrustedProfileTitle =>
      'Profil fiable (Alertes répétées coupées)';

  @override
  String get securityTrustedProfileDesc =>
      'Appuyez pour rétablir les alertes de sécurité par défaut';

  @override
  String get securityTrustApplied =>
      'Profil marqué comme fiable et alertes répétées coupées';

  @override
  String get securityUntrustApplied =>
      'Alertes de sécurité par défaut rétablies';

  @override
  String get securityFindingsTitle => 'Résultats de l\'analyse';

  @override
  String get securityNoRisksTitle => 'Aucun comportement dangereux détecté';

  @override
  String get securityNoRisksDesc =>
      'Aucune menace MITM, détournement hosts, contrôleur exposé ou proxy en clair.';

  @override
  String get securityFindingMitmTitle => 'Inspection HTTPS (MITM) activée';

  @override
  String get securityFindingMitmDesc =>
      'Le profil active le déchiffrement TLS pouvant lire mots de passe et jetons.';

  @override
  String get securityFindingControllerTitle =>
      'Contrôleur externe exposé sans protection';

  @override
  String get securityFindingControllerDesc =>
      'L\'API de contrôle est exposée hors localhost ou sans secret.';

  @override
  String get securityFindingHostsTitle =>
      'Domaines bancaires ou de comptes détournés dans Hosts';

  @override
  String get securityFindingHostsDesc =>
      'Le fichier hosts redirige des services sensibles vers des IP tierces.';

  @override
  String get securityFindingPlaintextTitle =>
      'Nœuds sans chiffrement ou à chiffrement faible';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '$count nœud(s) envoient du trafic en clair ou sans TLS.';
  }

  @override
  String get securityFindingSkipVerifyTitle =>
      'Vérification de certificat TLS désactivée';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count nœud(s) ignorent la vérification TLS (risque MITM).';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      'Nœuds tunnel 4G / SNI (WS port 80 ou SNI personnalisé)';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count nœud(s) utilisent un tunnel 4G/SNI. Préférez les nœuds TLS port 443 pour le trafic sensible.';
  }

  @override
  String get securityFindingHttpSubTitle =>
      'Le lien d\'abonnement utilise HTTP non chiffré';

  @override
  String get securityFindingHttpSubDesc =>
      'L\'abonnement est téléchargé en HTTP clair, exposant à des altérations.';

  @override
  String get securityFindingHttpProviderTitle =>
      'Fournisseurs distants en HTTP non chiffré';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count fournisseur(s) téléchargent via HTTP non chiffré.';
  }

  @override
  String get securityFindingAllowLanTitle => 'Partage LAN activé par le profil';

  @override
  String get securityFindingAllowLanDesc =>
      'Les ports proxy locaux sont accessibles aux autres appareils du Wi-Fi.';

  @override
  String get securityFindingLanRouteTitle =>
      'Trafic réseau local privé envoyé via le proxy';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '$count règle(s) envoient des adresses LAN privées vers le proxy.';
  }

  @override
  String get securityFindingPlainDnsTitle =>
      'Serveurs DNS personnalisés non chiffrés';

  @override
  String get securityFindingPlainDnsDesc =>
      'Ce DNS sans DoH/DoT permet de journaliser les requêtes de domaines.';

  @override
  String get securityFindingUnscannedTitle => 'Analyse incomplète du profil';

  @override
  String get securityFindingUnscannedDesc =>
      'Le fichier YAML est invalide ou dépasse la limite de 4 Mo ; vérifiez-le manuellement.';

  @override
  String get smartHubTitle => 'Smart Hub';

  @override
  String get smartHubSubtitle =>
      'Préréglages, diagnostics, test de débit, forfait et portail';

  @override
  String get smartPresetsSection => 'Préréglages rapides et protection';

  @override
  String get smartDiagnosticsSection => 'Diagnostics et outils';

  @override
  String get smartAccountSection => 'Abonnement et compte';

  @override
  String get optimize4gPreset => 'Optimisation mobile 4G/5G';

  @override
  String get optimize4gPresetDesc =>
      'Bloque QUIC UDP 443/853 vers TCP, mode Global, MTU 1400, sans IPv6/H3 · Redémarre VPN';

  @override
  String get optimize4gAppliedTip => 'Optimisation mobile 4G/5G appliquée';

  @override
  String get speedBoostPreset => 'SpeedBoost';

  @override
  String get speedBoostPresetDesc =>
      'Active la concurrence TCP, la latence unifiée et le contrôle BBR';

  @override
  String get speedBoostAppliedTip => 'SpeedBoost appliqué';

  @override
  String get adBlockShieldTitle => 'Bouclier anti-pub et traqueurs';

  @override
  String get adBlockShieldDesc =>
      'Bloque les domaines connus de publicité et de télémétrie';

  @override
  String get adBlockShieldAppliedTip => 'Bouclier anti-pub activé';

  @override
  String get adBlockShieldDisabledTip => 'Bouclier anti-pub désactivé';

  @override
  String get smartFailoverTitle => 'Bascule intelligente';

  @override
  String get smartFailoverDesc =>
      'Détecte passivement les blocages et bascule vers le nœud le plus rapide';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return 'Dernier basculement : $from -> $to';
  }

  @override
  String get privacyScreenShield => 'Protection de confidentialité écran';

  @override
  String get privacyScreenShieldDesc =>
      'Masque le contenu dans les captures et le sélecteur de tâches';

  @override
  String get customSniSection => 'Remplacement SNI personnalisé';

  @override
  String get customSniHostLabel => 'Nom d\'hôte SNI';

  @override
  String get customSniApply => 'Appliquer le SNI';

  @override
  String get customSniClear => 'Effacer le SNI';

  @override
  String customSniAppliedTip(Object host) {
    return 'SNI personnalisé défini sur $host';
  }

  @override
  String get customSniClearedTip => 'Remplacement SNI effacé';

  @override
  String get customSniInvalidTip =>
      'Saisissez un nom de domaine valide (les adresses IP sont refusées)';

  @override
  String get customSniOversizedWarning =>
      'Le profil dépasse 4 Mo ; le remplacement SNI a été ignoré par sécurité.';

  @override
  String get speedtestTitle => 'Test de débit du nœud actif';

  @override
  String get speedtestSubtitle =>
      'Mesure le débit réel et le TTFB via votre proxy actuel';

  @override
  String get speedtestRun => 'Lancer le test';

  @override
  String get speedtestRunning => 'Test de la connexion active...';

  @override
  String get speedtestVpnRequired => 'Démarrez le VPN avant de lancer le test';

  @override
  String get speedtestThroughputLabel => 'Vitesse de téléchargement';

  @override
  String get speedtestTtfbLabel => 'Premier octet (TTFB)';

  @override
  String get speedtestTransferredLabel => 'Transféré';

  @override
  String get speedtestEndpointLabel => 'Point de test';

  @override
  String get speedtestFailedLabel => 'Échec du test';

  @override
  String get speedtestActiveNote =>
      'Mesure le débit via la connexion active sans modifier le nœud sélectionné. Le test multi-nœuds en arrière-plan est prévu pour une future version.';

  @override
  String get leakCheckTitle => 'Vérification des fuites DNS et IP';

  @override
  String get leakCheckDesc =>
      'Compare IP tunnel et directe, DNS chiffré et isolation IPv6';

  @override
  String get leakCheckProtected => 'Protégé (tunnel actif)';

  @override
  String get leakCheckExposed => 'Non isolé / Sortie directe';

  @override
  String get leakCheckTunnelIp => 'IP de sortie du tunnel';

  @override
  String get leakCheckDirectIp => 'IP directe du FAI';

  @override
  String get leakCheckDnsStatus => 'DNS chiffré / Fake-IP';

  @override
  String get leakCheckDnsSafe => 'Actif (protégé)';

  @override
  String get leakCheckDnsWarn => 'Non chiffré ou désactivé';

  @override
  String get leakCheckIpv6Safe => 'Aucune fuite IPv6 détectée';

  @override
  String get leakCheckIpv6Warn => 'IPv6 correspond à la sortie directe';

  @override
  String get leakCheckWebRtcNote =>
      'Activez la confidentialité WebRTC du navigateur avec le DNS chiffré pour éviter d\'exposer les interfaces locales.';

  @override
  String get dataPlanTitle => 'Forfait et quota de données';

  @override
  String get dataPlanSubtitle =>
      'Suivez le quota, le compte à rebours et les alertes';

  @override
  String get dataPlanNoSubscription =>
      'Aucun quota d\'abonnement signalé pour le profil actif';

  @override
  String get dataPlanRemainingLabel => 'Quota restant';

  @override
  String get dataPlanCountdownLabel => 'Temps restant';

  @override
  String get dataPlanDailyBudgetLabel => 'Budget quotidien';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / jour';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return '$days jours restants';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return '$hours heures restantes';
  }

  @override
  String get dataPlanExpired => 'Expiré';

  @override
  String get expiryAlertsToggle => 'Alertes d\'expiration et de quota';

  @override
  String get expiryAlertsToggleDesc =>
      'Avertit avant expiration ou épuisement du quota';

  @override
  String get dataPlanOpenUsage => 'Voir la consommation détaillée';

  @override
  String get dataPlanOpenUsageDesc =>
      'Consultez le trafic par application, domaine et nœud';

  @override
  String get portalAccountTitle => 'Synchronisation du compte portail';

  @override
  String get portalAccountSubtitle =>
      'Connectez-vous pour synchroniser quota, appareils et sessions';

  @override
  String get portalAccountSync => 'Connecter le compte portail';

  @override
  String get portalConnectSubtitle =>
      'Associez le portail pour actualiser les données d\'abonnement';

  @override
  String portalConnectedAs(Object email) {
    return 'Connecté en tant que $email';
  }

  @override
  String get portalOriginLabel => 'URL du portail';

  @override
  String get portalEmailLabel => 'E-mail';

  @override
  String get portalPasswordLabel => 'Mot de passe';

  @override
  String get portalRememberLogin => 'Mémoriser URL et e-mail';

  @override
  String get portalRememberLoginDesc =>
      'Enregistre uniquement URL et e-mail (aucun mot de passe stocké)';

  @override
  String get portalSecurityFooter =>
      'Les mots de passe servent uniquement à la connexion et ne sont jamais enregistrés. Seul le jeton de session est stocké.';

  @override
  String get portalSignInSync => 'Se connecter et synchroniser';

  @override
  String get portalSigningIn => 'Connexion en cours...';

  @override
  String get portalRefreshSync => 'Actualiser forfait et sessions';

  @override
  String get portalDisconnect => 'Déconnecter le compte portail';

  @override
  String get portalConnectedTip => 'Compte portail connecté et synchronisé';

  @override
  String get portalDisconnectedTip =>
      'Compte déconnecté et champs enregistrés effacés';

  @override
  String get portalSessionExpired =>
      'Session du portail expirée ; veuillez vous reconnecter';

  @override
  String get portalInvalidUrl => 'Saisissez une URL http:// ou https:// valide';

  @override
  String get portalInvalidEmail => 'Saisissez une adresse e-mail valide';

  @override
  String get portalNoUrlReturned =>
      'Connecté, mais aucun lien d\'abonnement n\'a été renvoyé';

  @override
  String get portalPlanName => 'Forfait';

  @override
  String get portalDevicesLabel => 'Appareils';

  @override
  String get portalResetDayLabel => 'Jour de réinitialisation';

  @override
  String portalResetDayValue(Object day) {
    return 'Jour $day du mois';
  }

  @override
  String get portalCopySubLink => 'Copier le lien d\'abonnement';

  @override
  String portalActiveSessionsTitle(Object count) {
    return 'Sessions actives ($count)';
  }

  @override
  String get portalNoActiveSessions =>
      'Aucune session active signalée par ce portail';

  @override
  String get portalQuickActions => 'Raccourcis du portail';

  @override
  String get portalOpenPlans => 'Forfaits et renouvellement';

  @override
  String get portalOpenOrders => 'Commandes';

  @override
  String get portalOpenInvite => 'Parrainages';

  @override
  String get portalOpenTickets => 'Tickets d\'assistance';

  @override
  String get bankPrivacyTitle => 'Confidentialité bancaire';

  @override
  String get bankPrivacySubtitle =>
      'Masquer le débogage avant d\'ouvrir les applis bancaires';

  @override
  String get bankPrivacyStatusSafe => 'Protégé · Débogage masqué';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return 'Exposé ($count actives)';
  }

  @override
  String get bankPrivacyPermissionLabel => 'Autorisation système';

  @override
  String get bankPrivacyPermissionGranted => 'Accordée';

  @override
  String get bankPrivacyPermissionMissing => 'Configuration unique requise';

  @override
  String get bankPrivacyToggleTitle => 'Masquer le débogage bancaire';

  @override
  String get bankPrivacyToggleDescOn =>
      'Débogage masqué ; désactivez après usage pour restaurer';

  @override
  String get bankPrivacyToggleDescOff =>
      'Désactiver temporairement le débogage USB et sans fil';

  @override
  String get bankPrivacySetupSection => 'Configuration unique';

  @override
  String get bankPrivacySetupDesc =>
      'Exécutez cette commande une fois via ADB ou un shell autorisé pour activer le basculement automatique :';

  @override
  String get bankPrivacyCopyAdbCommand => 'Copier la commande ADB';

  @override
  String get bankPrivacyCopyShellCommand => 'Copier la commande shell';

  @override
  String get bankPrivacyRecheckPermission => 'Vérifier l\'autorisation';

  @override
  String get bankPrivacyFlagsSection => 'Options développeur';

  @override
  String get bankPrivacyFlagUsb => 'Débogage USB';

  @override
  String get bankPrivacyFlagWifi => 'Débogage sans fil';

  @override
  String get bankPrivacyFlagDev => 'Options pour les développeurs';

  @override
  String get bankPrivacyFlagOn => 'Activé';

  @override
  String get bankPrivacyFlagHidden => 'Masqué';

  @override
  String get bankPrivacyOpenDevSettings => 'Ouvrir les options développeur';

  @override
  String get tetherHubTitle => 'Partage VPN';

  @override
  String get tetherHubSubtitle =>
      'Partager le VPN via proxy Wi-Fi/LAN et code QR';

  @override
  String get tetherRefreshIp => 'Actualiser l\'IP LAN';

  @override
  String get tetherStatusReady => 'Prêt pour les appareils LAN';

  @override
  String get tetherStatusLanOff => 'Autoriser le LAN est désactivé';

  @override
  String get tetherStatusNoIp => 'Aucune adresse IPv4 LAN active trouvée';

  @override
  String get tetherAllowLanDesc =>
      'Accepter les connexions proxy HTTP et SOCKS5 depuis votre réseau local';

  @override
  String get tetherAllowLanEnabledTip => 'Partage de proxy LAN activé';

  @override
  String get tetherAllowLanDisabledTip => 'Partage de proxy LAN désactivé';

  @override
  String get tetherAllowLanApplyErrorTitle =>
      'Impossible d\'appliquer Autoriser le LAN';

  @override
  String get tetherAllowLanApplyError =>
      'Échec de l\'application au noyau. Le réglage précédent a été restauré.';

  @override
  String get tetherEndpointSection => 'Adresse du proxy LAN';

  @override
  String get tetherInterfaceIpLabel => 'IP d\'interface LAN';

  @override
  String get tetherHostIpLabel => 'IP d\'hôte';

  @override
  String get tetherPortLabel => 'Port';

  @override
  String get tetherProxyUrlLabel => 'URL du proxy HTTP';

  @override
  String get tetherNoLanAddressTitle => 'Aucune adresse IPv4 LAN détectée';

  @override
  String get tetherNoLanAddressDesc =>
      'Connectez-vous au Wi-Fi, à Ethernet ou activez le partage de connexion, puis actualisez.';

  @override
  String get tetherShowQrButton => 'Afficher le QR';

  @override
  String get tetherCopyEndpoint => 'Copier l\'adresse';

  @override
  String get tetherRoadmapSection => 'Feuille de route Phase 2';

  @override
  String get tetherPhase2InfoTitle =>
      'Point d\'accès TUN sans proxy prévu en Phase 2';

  @override
  String get tetherPhase2InfoDesc =>
      'Le partage proxy LAN HTTP et SOCKS5 fonctionne immédiatement sur tous les appareils. Le partage TUN transparent sans proxy est prévu pour la Phase 2 avec le noyau Rust personnalisé.';

  @override
  String get tetherQrTitle => 'QR du proxy LAN';

  @override
  String get tetherQrScanHint =>
      'Scannez ou copiez cette adresse proxy sur un autre appareil du même réseau';

  @override
  String get tetherGuideSection => 'Configuration du client';

  @override
  String get tetherGuideMobileTitle => 'iOS et Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Paramètres Wi-Fi -> Proxy manuel -> Hôte $host, Port $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows et macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return 'Paramètres proxy réseau -> Manuel HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote =>
      'Les deux appareils doivent être connectés au même réseau Wi-Fi, LAN ou point d\'accès avec Autoriser le LAN activé.';

  @override
  String get quickControlCenter => 'Control Center';

  @override
  String get dailyTraffic => 'Trafic quotidien';

  @override
  String get dailyTrafficDesc =>
      'Suivre le trafic quotidien avec 400 jours d’historique local';

  @override
  String get dailyTrafficToday => 'Aujourd’hui';

  @override
  String get dailyTraffic7Days => '7 jours';

  @override
  String get dailyTraffic30Days => '30 jours';

  @override
  String get dailyTrafficRange7d => '7D';

  @override
  String get dailyTrafficRange14d => '14D';

  @override
  String get dailyTrafficRange30d => '30D';

  @override
  String get dailyTrafficChartTitle => 'Daily Usage History';

  @override
  String get dailyTrafficEmptyChart => 'No usage recorded for this window yet';

  @override
  String dailyTrafficChartSemantics(int count, String peak) {
    return 'Graphique du trafic quotidien des $count derniers jours, pic à $peak';
  }

  @override
  String get dailyTrafficPeriodTotal => 'Period Total';

  @override
  String get dailyTrafficDailyAvg => 'Daily Average';

  @override
  String get dailyTrafficPeakDay => 'Peak Day';

  @override
  String get dailyTrafficMonthlyForecast => '30-Day Forecast';

  @override
  String get dailyTrafficRecord => 'Enregistrer le trafic sur 400 jours';

  @override
  String get dailyTrafficRecordDesc =>
      'Conserver les totaux quotidiens pour le tableau de bord';

  @override
  String get dailyTrafficClearHistory => 'Clear Traffic History';

  @override
  String get clearDailyTraffic => 'Effacer l’historique';

  @override
  String get clearDailyTrafficConfirm =>
      'Effacer tout l’historique quotidien de trafic enregistré ?';

  @override
  String get dailyTrafficClearedTip => 'Cleared daily traffic history';

  @override
  String get quotaExhaustedHint => 'Forfait épuisé ou expiré';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '$avg/j · Suffisant jusqu\'à échéance';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '$avg/j · ~$days j restants';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return 'Moy. $avg/j';
  }

  @override
  String get appTrafficTitle => 'Consommation réseau par application';

  @override
  String get appTrafficSubtitle =>
      'Voir les données consommées et la vitesse en direct par application';

  @override
  String get appTrafficRefresh => 'Actualiser';

  @override
  String get appTrafficReset => 'Réinitialiser le compteur';

  @override
  String get appTrafficResetDone =>
      'Compteurs de session par application réinitialisés';

  @override
  String get appTrafficSystemTraffic => 'Système / Autre';

  @override
  String appTrafficActiveApps(Object count) {
    return '$count appli(s) active(s)';
  }

  @override
  String get appTrafficSortSpeed => 'Débit en direct';

  @override
  String get appTrafficSortTotal => 'Total des données';

  @override
  String get appTrafficListTitle => 'Détail par application';

  @override
  String get appTrafficEmptyTitle => 'Aucun trafic enregistré';

  @override
  String get appTrafficEmptyDesc =>
      'Activez le VPN pour voir le débit et la consommation de chaque application.';

  @override
  String get appTrafficIdle => 'Inactif';

  @override
  String appTrafficConns(Object count) {
    return '$count flux';
  }

  @override
  String get dashboardCarrierBankTitle => 'Forfait et confidentialité bancaire';

  @override
  String get dashboardCarrierBankDesc =>
      'État du forfait en direct et confidentialité de débogage en un geste pour les apps bancaires';

  @override
  String get dashboardCarrierBankToggleTitle => 'Masquer le débogage (Banque)';

  @override
  String get wallpaperSectionTitle => 'Custom App Wallpaper';

  @override
  String get wallpaperPickImage => 'Choose Wallpaper Image';

  @override
  String get wallpaperClearImage => 'Reset Default Background';

  @override
  String get wallpaperQualityTitle => 'Image Clarity Tier';

  @override
  String get wallpaperQualityStandard => 'Standard HD (1440p)';

  @override
  String get wallpaperQuality2k => 'High Detail 2K (2880p)';

  @override
  String get wallpaperQuality8k => 'Ultra Original 8K (7680p)';

  @override
  String get wallpaperScrimTitle => 'Readability Overlay';

  @override
  String get warpBackupTitle => 'Create Cloudflare WARP Free Backup';

  @override
  String get warpBackupGenerating => 'Registering Cloudflare WARP key…';

  @override
  String get warpBackupDesc =>
      '1-tap WireGuard backup profile using Cloudflare\'s official API — 100/100 clean security score';

  @override
  String warpProfileCreatedTip(String ip) {
    return 'Cloudflare WARP Free profile created ($ip)';
  }

  @override
  String warpProfileFailedTip(String error) {
    return 'Failed to create WARP profile: $error';
  }

  @override
  String get updateVerifying => 'Vérification de la mise à jour';

  @override
  String get updateVerifyingDesc =>
      'Vérification de la signature SHA-256 pour garantir l\'intégrité...';

  @override
  String get updateInstalling => 'Installation de la mise à jour';

  @override
  String get updateInstallingDesc =>
      'Confirmez l\'invite système pour terminer la mise à jour. L\'APK sera supprimé automatiquement.';

  @override
  String get updateReadyAutoCleanDesc =>
      'Vérifié et prêt. L\'APK sera supprimé automatiquement après la mise à jour.';

  @override
  String get updateDeleteFile => 'Supprimer l\'APK';

  @override
  String get updateInstallNow => 'Installer maintenant';

  @override
  String get adbNotPairedStatus => 'Not paired';

  @override
  String get adbPairCodeLabel => '6-digit Pairing Code';

  @override
  String get adbPairHostLabel => 'IP / Host (optional)';

  @override
  String get adbPairInvalidCode => 'Enter a valid 6-digit pairing code';

  @override
  String get adbPairManualToggle => 'Saisie manuelle (Secours)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return 'Detected $host:$port — pull down notification to enter 6-digit code';
  }

  @override
  String get adbPairNotificationShown =>
      'Notification active : ouvrez Débogage sans fil puis Associer avec un code';

  @override
  String get adbPairOpenSettings => 'Open Wireless Debugging Settings';

  @override
  String get adbPairPortLabel => 'Pairing Port (optional)';

  @override
  String get adbPairShowNotification =>
      'Activer la notification d’auto-détection';

  @override
  String get adbPairSubmit => 'Pair Now';

  @override
  String get adbPairSubtitle =>
      'Pair once on Android 11+ to start Shizuku directly from your phone';

  @override
  String get adbPairTitle => 'Wireless ADB Pairing (Built-in)';

  @override
  String get adbPairedStatus => 'Paired';

  @override
  String get autoSortAfterDelayTest => 'Auto sort servers by fastest delay';

  @override
  String get autoSortAfterDelayTestDesc =>
      'Switch node ordering to lowest delay automatically whenever ping tests complete';

  @override
  String get autoStartOnBoot => 'Démarrage auto au boot';

  @override
  String get autoStartOnBootDesc =>
      'Lancer le VPN automatiquement après le redémarrage';

  @override
  String get autoTestAfterSubUpdate =>
      'Auto ping servers after subscription update';

  @override
  String get autoTestAfterSubUpdateDesc =>
      'Wait 2s after profile refresh then measure latencies automatically when connected';

  @override
  String get autoVpnOffWifi => 'Déconnexion auto sur Wi-Fi';

  @override
  String get autoVpnOffWifiDesc =>
      'Couper le VPN dès qu’un réseau Wi-Fi est disponible';

  @override
  String get autoVpnOnCellular => 'Connexion auto sur données mobiles';

  @override
  String get autoVpnOnCellularDesc =>
      'Connecter le VPN automatiquement sur réseau 4G/5G';

  @override
  String get autoVpnOnUntrustedWifi => 'Auto-connect VPN on untrusted Wi-Fi';

  @override
  String get autoVpnOnUntrustedWifiDesc =>
      'Automatically enable VPN whenever joining a Wi-Fi not in your Trusted list';

  @override
  String get autoVpnSectionDesc =>
      'Utilise les événements ConnectivityManager sans permission de localisation. Une action manuelle met en pause 45 s.';

  @override
  String get autoVpnSectionTitle => 'VPN auto & démarrage';

  @override
  String get autoVpnTrustedWifiOnly => 'Auto-disconnect only on Trusted Wi-Fi';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      'Keep VPN active on public Wi-Fi; auto-stop only on Wi-Fi SSIDs listed below';

  @override
  String get automationSectionTitle => 'Automation & Smart Defaults';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      'Nécessite d\'appairer le débogage sans fil 1 fois (ou Shizuku/Root) — touchez pour configurer';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      'Touchez pour autoriser FlClash à basculer ces réglages sans VPN, ADB ni Root';

  @override
  String get bankPrivacyGrantAutoTitle =>
      'Accorder l\'autorisation (1 seule fois)';

  @override
  String get batteryUnrestrictedDesc =>
      'Empêche Android de couper le VPN ou le point d\'accès lorsque l\'écran est verrouillé';

  @override
  String get batteryUnrestrictedTitle =>
      'Maintenir actif en arrière-plan (Batterie illimitée)';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return 'SNI $host appliqué au profil (nœuds Reality conservés).';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return 'Appliquer « $host » au profil actif';
  }

  @override
  String get carrierCustomHostDnsRow => 'Résolution DNS 4G';

  @override
  String get carrierCustomHostHttpRow => 'Port HTTP 80';

  @override
  String get carrierCustomHostInvalid =>
      'Entrez un domaine valide (ex. m.tiktok.com)';

  @override
  String get carrierCustomHostLabel => 'Domaine / SNI';

  @override
  String get carrierCustomHostNoCellular =>
      'Aucun réseau cellulaire 4G/5G actif.';

  @override
  String get carrierCustomHostRun => 'Tester sur la 4G directe';

  @override
  String get carrierCustomHostRunning => 'Test 4G en cours...';

  @override
  String get carrierCustomHostSection =>
      'Testeur d\'hôte / SNI 4G personnalisé';

  @override
  String get carrierCustomHostTlsRow => 'Poignée de main TLS 443';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => 'Forfait données opérateur';

  @override
  String get carrierPlanLienQuan => 'Arena of Valor (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => 'Nœuds standard';

  @override
  String get carrierPlanTikTok => 'TikTok';

  @override
  String get carrierPlanTv360 => 'TV360 (Viettel)';

  @override
  String get carrierPlanVieOn => 'VieON / ClipTV';

  @override
  String get carrierPlanYouTube => 'YouTube';

  @override
  String get carrierPlanZalo => 'Zalo';

  @override
  String get carrierProbeAutoMatch => 'Sélectionner le nœud compatible';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return 'Basculé sur le nœud compatible $node';
  }

  @override
  String get carrierProbeBlocked => 'Fermé';

  @override
  String get carrierProbeCarrierLabel => 'Opérateur';

  @override
  String get carrierProbeNoMatchingNode =>
      'Aucun nœud compatible trouvé dans le profil actuel';

  @override
  String get carrierProbeNodesSection => 'Nœuds du profil par forfait';

  @override
  String carrierProbeReachableMs(Object ms) {
    return 'Actif · ${ms}ms';
  }

  @override
  String get carrierProbeRun => 'Scanner le forfait SIM 4G';

  @override
  String get carrierProbeRunning => 'Analyse des forfaits 4G en cours...';

  @override
  String get carrierProbeStatusAllBlocked =>
      'Aucun hôte de forfait joignable sur les ports 443 ou 80';

  @override
  String get carrierProbeStatusGeneralData =>
      'Forfait 4G principal actif (tous les hôtes accessibles)';

  @override
  String get carrierProbeStatusNoCellular =>
      'Données mobiles désactivées — activez la 4G pour scanner';

  @override
  String get carrierProbeStatusPlanHosts =>
      'Hôtes de service du forfait joignables en 4G/5G';

  @override
  String get carrierProbeSubtitle =>
      'Détecte les forfaits 4G opérateur (TikTok, YouTube, Garena, TV360…) et choisit le bon nœud';

  @override
  String get carrierProbeTitle => 'Diagnostic du forfait SIM';

  @override
  String get delayTestConcurrency => 'Concurrence du ping';

  @override
  String delayTestConcurrencySlots(int count) {
    return '$count nœuds à la fois';
  }

  @override
  String get hideTimeoutProxiesDesc =>
      'Keep proxy list clean by hiding unreachable nodes';

  @override
  String get homeWidgetAddDesc =>
      'Débit, bouton rapide, appareils, expiration et sécurité sur l\'écran d\'accueil';

  @override
  String get homeWidgetAddTitle => 'Ajouter le widget d\'accueil';

  @override
  String get homeWidgetPinFallback =>
      'Appui long sur l\'écran d\'accueil → Widgets → glissez FlClash';

  @override
  String get homeWidgetPinRequested =>
      'Confirmez l\'ajout du widget FlClash sur l\'écran d\'accueil';

  @override
  String hotspotCopiedTip(Object address) {
    return 'Adresse proxy copiée : $address';
  }

  @override
  String get hotspotLanProxy => 'Partager le proxy LAN sur hotspot';

  @override
  String get hotspotLanProxyDesc =>
      'Ouvrir le proxy local aux appareils connectés sans accès root';

  @override
  String get hotspotProxyAddress => 'Adresse du proxy (appuyer pour copier)';

  @override
  String get hotspotRootEnabledTip => 'Partage hotspot root activé';

  @override
  String get hotspotRootFailed =>
      'Échec du partage root. Vérifiez VPN TUN, le point d\'accès Wi-Fi et l’accès su.';

  @override
  String get hotspotRootShare => 'Tunnel hotspot transparent (Root)';

  @override
  String get hotspotRootShareDesc =>
      'Acheminer le trafic hotspot via TUN avec iptables et su';

  @override
  String get hotspotSectionDesc =>
      'Sans root : proxy LAN HTTP/SOCKS. Avec root : routage transparent via TUN.';

  @override
  String get hotspotSectionTitle => 'Partage VPN Hotspot';

  @override
  String get mtuPreset4gVn => '1400 · 4G/5G (Recommandé)';

  @override
  String get mtuPresetCustom => 'Personnalisé...';

  @override
  String get mtuPresetIpv6Min => '1280 · Minimum IPv6 (haute compatibilité)';

  @override
  String get mtuPresetJumbo => '9000 · Jumbo Frame';

  @override
  String get mtuPresetStandard => '1500 · Standard';

  @override
  String get networkAutoSwitchDesc =>
      'Bascule automatiquement sur le nœud le plus rapide en 4G et rétablit le nœud normal en Wi-Fi';

  @override
  String get networkAutoSwitchTitle =>
      'Changement auto de nœud (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => 'Compatibilité par marque';

  @override
  String get oemHuaweiGuideDesc =>
      'Activez « Autoriser le débogage ADB en mode charge uniquement » dans les options pour développeurs et désactivez la gestion automatique de la batterie pour FlClash.';

  @override
  String get oemHuaweiGuideTitle => 'Huawei / Honor (EMUI & MagicOS)';

  @override
  String get oemOpenBackgroundSettings =>
      'Ouvrir les paramètres batterie / arrière-plan du fabricant';

  @override
  String get oemOppoVivoGuideDesc =>
      'Activez « Désactiver la surveillance des autorisations » en bas des Options développeur.';

  @override
  String get oemOppoVivoGuideTitle =>
      'OPPO / Realme / Vivo (ColorOS & OriginOS)';

  @override
  String get oemSamsungGuideDesc =>
      'Réglez la batterie de FlClash sur « Non restreinte » et ajoutez l\'application à « Applications jamais en veille » pour garder le partage Wi-Fi actif.';

  @override
  String get oemSamsungGuideTitle => 'Samsung Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      'Activez le démarrage automatique dans Phone Master et gardez ADB / les options pour développeurs actifs afin d\'éviter l\'arrêt du service.';

  @override
  String get oemTranssionGuideTitle => 'Tecno / Infinix / itel (HiOS & XOS)';

  @override
  String get oemXiaomiGuideDesc =>
      'Activez aussi « Débogage USB (Paramètres de sécurité) » dans les Options développeur.';

  @override
  String get oemXiaomiGuideTitle => 'Xiaomi / Redmi / POCO (MIUI & HyperOS)';

  @override
  String get securitySectionFooter =>
      'Le contrôleur écoute uniquement en local avec un secret aléatoire. Le bouclier d\'écran masque les aperçus.';

  @override
  String get securitySectionTitle => 'Sécurité et confidentialité';

  @override
  String get systemKillSwitch => 'Kill Switch VPN système';

  @override
  String get systemKillSwitchDesc =>
      'Ouvre les paramètres VPN Android pour activer VPN permanent et bloquer sans VPN';

  @override
  String get tetherAutoShareOnVpn => 'Auto-share Hotspot when VPN connects';

  @override
  String get tetherAutoShareOnVpnDesc =>
      'Automatically start Shizuku transparent hotspot whenever VPN starts';

  @override
  String tetherConnectedClientsTitle(int count) {
    return 'Connected Devices ($count)';
  }

  @override
  String get tetherHotspotSection => 'Transparent Wi-Fi Hotspot (Zero-Leak)';

  @override
  String winHotspotActiveDesc(String ssid, int clients, int maxClients) {
    return 'Broadcasting $ssid · $clients/$maxClients devices';
  }

  @override
  String get winHotspotFailedTip =>
      'Could not start Windows Mobile Hotspot. Make sure PC Wi-Fi is turned on.';

  @override
  String get winHotspotOpenSettings => 'Open Windows Mobile Hotspot Settings';

  @override
  String get winHotspotSectionTitle => 'PC VPN Mobile Hotspot (Windows)';

  @override
  String get winHotspotSsidLabel => 'Hotspot Wi-Fi Name (SSID)';

  @override
  String winHotspotStartedTip(String ssid) {
    return 'Windows VPN Hotspot started ($ssid)';
  }

  @override
  String get winHotspotToggleDesc =>
      'Auto-enable FlClash TUN (NAT-friendly) and turn on Windows Mobile Hotspot in 1 tap';

  @override
  String get winHotspotToggleTitle => 'Share VPN via Windows Mobile Hotspot';

  @override
  String get localNetworkDeniedTip =>
      'Autorisation du réseau local refusée : la pile gvisor est utilisée, le LAN est inaccessible.';

  @override
  String get geodataLoader => 'Mode Geo à faible mémoire';

  @override
  String get stackMode => 'Mode de pile';

  @override
  String get sourceIp => 'IP source';

  @override
  String get restartCoreTip => 'Voulez-vous vraiment redémarrer le cœur ?';

  @override
  String get forceRestartCoreTip =>
      'Voulez-vous vraiment forcer le redémarrage du cœur ?';

  @override
  String get ipQualityLevel => 'Niveau';

  @override
  String get ipFlags => 'Indicateurs';

  @override
  String get ipQualitySource => 'Réponse de';

  @override
  String get congestionControllerDesc =>
      'Le contrôle de congestion TCP ne fonctionne qu’avec la pile mips.';

  @override
  String get ipQualityShort => 'Qualité';

  @override
  String get totalDownload => 'Reçu';

  @override
  String get totalUpload => 'Envoyé';

  @override
  String get editDashboard => 'Modifier le tableau de bord';

  @override
  String get mitmSkipHttpRulePolicy =>
      'Les règles URL-REGEX et USER-AGENT n’acceptent qu’une stratégie REJECT';

  @override
  String get mitmSkipConditional =>
      'Les réécritures conditionnelles ne sont pas prises en charge';

  @override
  String get mitmSkipNotDownloaded =>
      'Son fichier n’a pas encore été téléchargé';

  @override
  String get batchLineInputTip => 'Un élément par ligne';

  @override
  String updateCleanedTip(Object version, Object size) {
    return 'Mis à jour vers v$version et fichier APK supprimé ($size).';
  }

  @override
  String get selectFastestProxy => 'Choisir le nœud le plus rapide';

  @override
  String get autoFailover => 'Bascule auto en cas de coupure';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return 'Basculé vers le nœud le plus rapide : $proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return 'Bascule automatique vers $proxy ($delay)';
  }

  @override
  String get noAvailableProxyTip => 'Aucun nœud joignable trouvé';

  @override
  String get optimize4gTitle => 'Préréglage 4G & Global';

  @override
  String get optimize4gPresetFooter =>
      'Route le DNS via le proxy avec TUN MTU 1400 et bloque UDP 443/853 pour un repli TCP immédiat.';

  @override
  String get versionGateTitle => 'Mise à jour requise';

  @override
  String get versionGateDefaultDesc =>
      'Cette version n’est plus prise en charge. Veuillez mettre à jour FlClash.';

  @override
  String get versionGateDownload => 'Télécharger la mise à jour';

  @override
  String get versionGateRetry => 'Vérifier à nouveau';

  @override
  String get bypassEssentialApps => 'Exclure banques et services publics';

  @override
  String bypassEssentialAppsTip(Object count) {
    return 'Contournement VPN appliqué à $count applications bancaires/publiques';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return 'Le forfait de l\'abonnement actif est bas (~$percent% restant)';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return 'L\'abonnement actif expire dans environ $days jour(s)';
  }

  @override
  String get subExpiredOrExhaustedWarning =>
      'L\'abonnement actif a expiré ou épuisé ses données';

  @override
  String get activeDevices => 'Appareils actifs';

  @override
  String devicesShort(Object value) {
    return '$value appareils';
  }

  @override
  String get devicesNotReported => 'Non fourni par le forfait';

  @override
  String get openPlanPortal => 'Ouvrir le portail du forfait';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return 'Appareils actifs ($online/$limit) au-dessus de la limite';
  }

  @override
  String get quotaForecast => 'Prévision du forfait';

  @override
  String quotaDailyBudget(Object budget) {
    return 'Budget sûr ~$budget/j';
  }

  @override
  String get smartHealthTitle => 'Santé de la connexion';

  @override
  String get smartHealthExcellent => 'Excellente';

  @override
  String get smartHealthStable => 'Stable';

  @override
  String get smartHealthAttention => 'À vérifier';

  @override
  String get smartHealthStopped => 'VPN arrêté';

  @override
  String get smartSelfHealTitle => 'Réparation réseau en 1 clic';

  @override
  String get smartSelfHealDesc =>
      'Vide le DNS, teste le nœud actif et bascule seulement si inactif';

  @override
  String get smartSelfHealRun => 'Réparer';

  @override
  String get smartSelfHealRunning => 'Réparation...';

  @override
  String get smartHealStartVpnFirst =>
      'Activez le VPN avant de lancer la réparation';

  @override
  String get smartHealStepClean =>
      'Étape 1/4 : Nettoyage du cache DNS et des flux bloqués...';

  @override
  String get smartHealStepProbe => 'Étape 2/4 : Vérification du nœud actif...';

  @override
  String get smartHealStepFallback =>
      'Étape 3/4 : Recherche d\'un nœud de secours...';

  @override
  String get smartHealStepVerify =>
      'Étape 4/4 : Vérification de la session unique...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return 'Le nœud $node répond normalement ($delay)';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return 'Basculé proprement vers le nœud $node';
  }

  @override
  String get smartHealDoneFailed =>
      'Impossible de vérifier le nœud. Essayez de synchroniser le profil.';

  @override
  String get smartFootprintTitle => 'Session de cet appareil';

  @override
  String get smartFootprintIdle => 'Inactif (VPN arrêté)';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1 nœud ($node) · $count flux';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return '$nodes nœuds actifs simultanément ($count flux)';
  }

  @override
  String get smartFootprintCleanup => 'Réduire les flux sur 1 seul nœud';

  @override
  String get smartFootprintCleanedTip => 'Anciennes connexions fermées';

  @override
  String get smartModesSection => 'Modes intelligents';

  @override
  String get smartModeSingleDevice => 'Garde stricte 1 appareil';

  @override
  String get smartModeSingleDeviceDesc =>
      '1 nœud, fermeture au changement et IPv6 désactivé';

  @override
  String get smartModeSingleDeviceApplied =>
      'Garde stricte 1 appareil appliquée';

  @override
  String get smartModePrivacyMax => 'Bouclier confidentialité max';

  @override
  String get smartModePrivacyMaxDesc =>
      'Masque les IP affichées et bloque les captures sur Android';

  @override
  String get smartModePrivacyMaxApplied =>
      'Bouclier confidentialité max activé';

  @override
  String get smartTopConsumers => 'Principales consommations';

  @override
  String get smartTopConsumersEmpty => 'Aucun flux actif pour le moment';

  @override
  String get planName => 'Nom du forfait';

  @override
  String subExpiringHoursWarning(Object hours) {
    return 'Le forfait expire dans environ $hours h. Renouvelez bientôt.';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · Alerte forfait';
  }

  @override
  String get smartMultiWebTitle => 'Test multi-sites et ping';

  @override
  String get smartMultiWebRunning => 'Test de plusieurs sites en cours...';

  @override
  String get smartMultiWebDesc =>
      'Tester simultanément Google, YouTube, TikTok, ChatGPT, GitHub et Discord';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total sites accessibles · moy. ${avgMs}ms';
  }

  @override
  String get portalQuotaUsed => 'Data Used';

  @override
  String get portalQuotaRemaining => 'Remaining Data';

  @override
  String get portalQuotaResetDay => 'Monthly Reset';

  @override
  String get portalSubLinkCopied => 'Copied subscription link to clipboard';

  @override
  String get shizukuStatusTitle => 'Shizuku Engine';

  @override
  String get shizukuStateNotInstalled => 'Shizuku not installed';

  @override
  String get shizukuStateNotRunning => 'Shizuku installed, service stopped';

  @override
  String get shizukuStateNoPermission => 'Permission required for FlClash';

  @override
  String get shizukuStateReady => 'Ready';

  @override
  String get shizukuStateActive => 'Hotspot sharing active';

  @override
  String get shizukuRequestPermission => 'Grant Shizuku Permission';

  @override
  String get shizukuOpenApp => 'Open Shizuku';

  @override
  String get tetherHotspotToggle => 'Start Shizuku Wi-Fi Hotspot';

  @override
  String get tetherHotspotToggleDesc =>
      'Route hotspot & tethered clients through encrypted core tunnel; auto-stops if VPN drops';

  @override
  String get tetherVpnRequired =>
      'Start VPN first before turning on Shizuku Wi-Fi Hotspot';

  @override
  String get tetherIncludeUsb => 'Include USB Tethering';

  @override
  String get tetherIncludeUsbDesc =>
      'Also bridge USB-tethered PC or devices through the Shizuku VPN tunnel';

  @override
  String get tetherBackendLabel => 'Mode';

  @override
  String get tetherBackendAdb => 'Built-in ADB (No Shizuku)';

  @override
  String get tetherBackendShizuku => 'Shizuku';

  @override
  String get tetherBackendNone => 'Pair ADB or start Shizuku';

  @override
  String get adbTcpModeTitle => 'Keep TCP Port 5555 (Offline 4G)';

  @override
  String get adbTcpModeDesc =>
      'Allows restarting hotspot later on 4G without Wi-Fi once started after boot';

  @override
  String adbTcpActiveBadge(Object port) {
    return 'TCP $port ready (4G offline OK)';
  }

  @override
  String get tetherFallbackSection => 'Fallback LAN Proxy & Root';

  @override
  String get hideTimeoutProxiesLabel => 'Hide timed-out servers';

  @override
  String get shizukuOptionalNote =>
      'Shizuku non installé — facultatif avec ADB sans fil';

  @override
  String get smartSharingTrafficSection => 'Partage réseau et trafic';

  @override
  String get tetherBackendRoot => 'Root automatique (su)';

  @override
  String get quotaDailyBudgetLabel => 'Budget quotidien';

  @override
  String get adbDaemonReadyBadge =>
      'Service persistant prêt (4G hors Wi-Fi OK)';

  @override
  String get tetherLegacyAndroidTitle => 'Appareil Android 8–10';

  @override
  String get tetherLegacyAndroidDesc =>
      'Le partage via ADB sans fil nécessite Android 11+. Utilisez le mode Root ou le Proxy LAN ci-dessous.';

  @override
  String get oemOpenDeveloperOptions => 'Ouvrir les Options développeur';

  @override
  String get carrierProbeStatusZeroRated =>
      'SIM 0d — Option(s) zero-rating active(s) détectée(s) !';

  @override
  String get carrierProbeEmptyNodes => 'Aucun nœud actif à classer';

  @override
  String get carrierPlanGenericZero => '0d / Autre Bug-Host';

  @override
  String networkAutoSwitched4gTip(String node, String delay) {
    return 'Switched to 4G zero-rated node: $node ($delay)';
  }

  @override
  String networkAutoSwitchedWifiTip(String node, String delay) {
    return 'Back on Wi-Fi, restored node: $node ($delay)';
  }

  @override
  String get tetherConnectedClientsEmpty =>
      'No devices connected to the hotspot yet';

  @override
  String get carrierDoctorSectionTitle => 'SIM & Zero-Rated Doctor (7 Checks)';

  @override
  String get carrierDoctorSimTitle => '1. 4G/5G SIM Signal & Data';

  @override
  String carrierDoctorSimOk(String carrier) {
    return '$carrier cellular connection is active';
  }

  @override
  String get carrierDoctorSimFail =>
      'No active 4G/5G cellular network detected. Turn on Mobile Data.';

  @override
  String get carrierDoctorDataTitle => '2. General Data vs Zero-Rated Gate';

  @override
  String get carrierDoctorDataGeneral =>
      'SIM still has regular data — both normal and zero-rated nodes work';

  @override
  String carrierDoctorDataZeroRated(int count) {
    return 'Main data is 0, but $count zero-rated plan host(s) are open — use matching SNI node';
  }

  @override
  String get carrierDoctorDataBlocked =>
      'All probed hosts blocked — verify plan renewal or toggle Airplane Mode for a new IP';

  @override
  String get carrierDoctorDnsTitle => '3. Carrier 4G DNS Resolution';

  @override
  String carrierDoctorDnsOk(int count) {
    return 'Cellular DNS resolving normally ($count server(s))';
  }

  @override
  String get carrierDoctorDnsFail =>
      'Carrier DNS failed on 4G — FlClash Fake-IP/DoH will bypass this automatically';

  @override
  String get carrierDoctorPortsTitle => '4. TLS 443 / HTTP 80 & Captive Portal';

  @override
  String get carrierDoctorPortsCaptive =>
      'Carrier recharge/captive redirect detected on HTTP 80 — verify zero-rated plan status';

  @override
  String carrierDoctorPortsTlsOk(int count) {
    return 'TLS 443 handshake verified ($count open zero-rated host(s))';
  }

  @override
  String carrierDoctorPortsHttpOnly(int count) {
    return 'Only HTTP 80 open ($count host(s)) — prefer WebSocket port 80 nodes';
  }

  @override
  String get carrierDoctorPortsBlocked =>
      'Neither TLS 443 nor HTTP 80 responded on cellular';

  @override
  String get carrierDoctorSmoothTitle => '5. Zero-Rated Smooth Mode & MTU';

  @override
  String carrierDoctorSmoothOn(int mtu) {
    return 'Enabled (QUIC blocked, TCP/TLS forced · MTU $mtu)';
  }

  @override
  String get carrierDoctorSmoothOff =>
      'Off — tap to enable Smooth 0đ Mode (blocks QUIC to prevent 4G stalls)';

  @override
  String get carrierDoctorApnTitle => '6. APN Proxy & IPv4 Translation (clatd)';

  @override
  String carrierDoctorApnProxyWarn(String proxy) {
    return 'Old APN HTTP proxy detected ($proxy) — tap to reset APN to default (v-internet / m3-world)';
  }

  @override
  String get carrierDoctorApnClatWarn =>
      'IPv6-only SIM without IPv4 clatd — IPv4 VPN servers may fail. Tap to reset APN (v-internet / m3-world)';

  @override
  String get carrierDoctorApnOk =>
      'Clean APN (IPv4 ready, no legacy HTTP proxy)';

  @override
  String get carrierDoctorClockTitle =>
      '7. Device Clock (VMess / Trojan / TLS)';

  @override
  String carrierDoctorClockSkewWarn(int seconds) {
    return 'Phone clock off by ${seconds}s (> 90s) — VMess/Trojan/TLS will reject connections! Tap to fix Date & Time';
  }

  @override
  String carrierDoctorClockOk(int seconds) {
    return 'Accurate (offset ${seconds}s · within 90s TLS limit)';
  }

  @override
  String get carrierDoctorClockUnknown =>
      'Could not read HTTP Date header on 4G yet';

  @override
  String get tetherStrictKillSwitch => 'Auto-stop hotspot if VPN drops';

  @override
  String get tetherStrictKillSwitchDesc =>
      'Off keeps Wi-Fi hotspot on and freezes raw 4G traffic until VPN reconnects';

  @override
  String get tetherClientControlTitle => 'Device Usage & Limits';

  @override
  String get tetherClientNicknameLabel => 'Device Nickname';

  @override
  String get tetherClientNicknameHint => 'e.g. Mom\'s Phone';

  @override
  String get tetherClientUsageToday => 'Today\'s Data';

  @override
  String get tetherClientOnlineTime => 'Online Time Today';

  @override
  String get tetherClientTimeLimit => 'Daily Time Limit (minutes)';

  @override
  String get tetherClientTimeLimitHint => '0 = unlimited';

  @override
  String get tetherClientDataLimit => 'Daily Data Limit (MB)';

  @override
  String get tetherClientDataLimitHint => '0 = unlimited';

  @override
  String get tetherClientUnlimited => 'Unlimited';

  @override
  String tetherClientMinutesShort(int minutes) {
    return '${minutes}m';
  }

  @override
  String get tetherClientBlockToggle => 'Block this device';

  @override
  String get tetherClientBlockDesc =>
      'Disconnect and block this MAC address from Wi-Fi hotspot';

  @override
  String get tetherClientUnblockAndReset => 'Unblock & Reset Today\'s Usage';

  @override
  String get tetherClientBlockedBadge => 'Blocked';

  @override
  String get tetherClientReasonTime => 'Daily time limit reached';

  @override
  String get tetherClientReasonData => 'Daily data limit reached';

  @override
  String get tetherClientReasonManual => 'Manually blocked';

  @override
  String get tetherClientSaveLimits => 'Save Device Limits';

  @override
  String get tetherClientSavedTip => 'Updated hotspot limits for device';

  @override
  String get tetherClientLimitNotice =>
      'Time limits disconnect clients on Android 11+ or Root. Per-device data uses Wi-Fi AP counters when available, or hotspot tunnel totals.';

  @override
  String tetherClientBlockedSection(int count) {
    return 'Blocked Devices ($count)';
  }

  @override
  String get tetherClientHistorySection => 'Daily Hotspot History';

  @override
  String get tetherClientHistoryTitle => 'Hotspot Client History';

  @override
  String get tetherClientHistoryEmpty => 'No client connections recorded yet';

  @override
  String tetherClientHistoryViewAll(int days) {
    return 'View Full Daily History ($days days)';
  }

  @override
  String get tetherClientHistoryClear => 'Clear History';

  @override
  String get tetherClientHistoryCleared => 'Hotspot connection history cleared';

  @override
  String get tetherClientTodayLabel => 'Today';

  @override
  String get tetherClientYesterdayLabel => 'Yesterday';

  @override
  String tetherClientDaySummary(String label, int devices, String data) {
    return '$label · $devices devices · $data';
  }

  @override
  String tetherClientSessionsCount(int count) {
    return '$count session(s)';
  }

  @override
  String get speedtestNoNodes =>
      'No selectable nodes available in current group';

  @override
  String speedtestBestBanner(String node, String mbps) {
    return 'Fastest: $node ($mbps Mbps)';
  }

  @override
  String get speedtestSwitchAction => 'Use';

  @override
  String speedtestSwitchedTip(String node, String mbps) {
    return 'Switched to $node ($mbps Mbps)';
  }

  @override
  String get speedtestQuarantinedTag => 'Quarantined';

  @override
  String get speedtestCurrentBadge => 'Current';

  @override
  String get hotspotQrTitle => 'Hotspot QR & Wi-Fi Config';

  @override
  String get hotspotQrDesc =>
      'Scan QR to connect guests instantly or edit hotspot SSID and password';

  @override
  String get hotspotQrScanHint =>
      'Scan with another phone camera to join VPN hotspot';

  @override
  String get hotspotCopyPassword => 'Copy Password';

  @override
  String get hotspotPasswordCopied => 'Hotspot password copied';

  @override
  String get hotspotSsidLabel => 'Hotspot Name (SSID)';

  @override
  String get hotspotPasswordLabel => 'Password (min 8 chars, blank = open)';

  @override
  String get hotspotHiddenSsidToggle => 'Hide Wi-Fi name (Hidden SSID)';

  @override
  String get hotspotSaveWifiConfig => 'Save Wi-Fi Config';

  @override
  String get hotspotWifiSavedTip => 'Updated hotspot Wi-Fi configuration';

  @override
  String get hotspotSsidEmptyError => 'Hotspot name cannot be empty';

  @override
  String get hotspotPasswordMinLenError =>
      'Password must be blank or 8–63 characters';

  @override
  String get hotspotSoftApUnsupported =>
      'This ROM or current privilege state does not expose SoftAP Wi-Fi configuration';

  @override
  String get hotspotAutoTitle => 'Hotspot Automation & Guest Defaults';

  @override
  String get hotspotAutoDesc =>
      'New-client alerts, guest limits, 80% warning, battery guard, sleep timer & idle stop';

  @override
  String get hotspotAutoNotifyNewClient => 'Alert when a new device joins';

  @override
  String get hotspotAutoNotifyNewClientDesc =>
      'Show a notification with 1-tap Block button for unknown devices';

  @override
  String get hotspotAutoWarn80 => 'Warn at 80% time or data limit';

  @override
  String get hotspotAutoWarn80Desc =>
      'Notify before auto-blocking a client who reaches their daily limit';

  @override
  String get hotspotAutoGuestTimeLabel => 'Default guest time limit';

  @override
  String get hotspotAutoGuestDataLabel => 'Default guest data limit';

  @override
  String get hotspotAutoBatteryGuardLabel => 'Battery guard (auto-stop below)';

  @override
  String get hotspotAutoSleepTimerLabel => 'Sleep timer (auto-stop after)';

  @override
  String get hotspotAutoIdleStopLabel => 'Idle auto-stop (0 clients)';

  @override
  String get hotspotAutoOff => 'Off';

  @override
  String hotspotAutoBatteryOption(int percent) {
    return '$percent%';
  }

  @override
  String hotspotAutoMbOption(int mb) {
    return '$mb MB';
  }

  @override
  String hotspotAutoMinOption(int minutes) {
    return '${minutes}m';
  }

  @override
  String hotspotAutoSleepActiveUntil(String time) {
    return 'Active until $time';
  }

  @override
  String get hotspotAutoSavedTip => 'Saved hotspot automation settings';

  @override
  String get adbDiagTitle => '1-Tap ADB & Shizuku Diagnostic';

  @override
  String get adbDiagDesc =>
      'Inspect Wireless Debugging, TCP 5555 daemon, contract version & Shizuku readiness';

  @override
  String get adbDiagRun => 'Run Diagnostic';

  @override
  String get adbDiagSdkRow => 'Android SDK';

  @override
  String get adbDiagWifiRow => 'Wi-Fi Internet Connected';

  @override
  String get adbDiagPairedRow => 'Wireless Debugging Paired';

  @override
  String get adbDiagDaemonRow => 'Helper Daemon Alive';

  @override
  String get adbDiagContractRow => 'Helper Contract Version';

  @override
  String get adbDiagTcpRow => 'TCP Port 5555 Ready';

  @override
  String get adbDiagWirelessPortRow => 'mDNS Connect Port';

  @override
  String get adbDiagShizukuRow => 'Shizuku Service / Permission';

  @override
  String get adbDiagRootRow => 'Root (su) Binary';

  @override
  String get adbDiagRecReadyOffline =>
      'Ready — daemon/TCP 5555 is warm; hotspot works offline on 4G.';

  @override
  String get adbDiagRecReadyWifi =>
      'Paired on Wi-Fi — you can start VPN hotspot directly.';

  @override
  String get adbDiagRecReadyShizuku => 'Shizuku permission granted and ready.';

  @override
  String get adbDiagRecReadyRoot => 'Root access available as fallback.';

  @override
  String get adbDiagRecNeedAndroid11 =>
      'Android 11+ is required for Wireless Debugging; use Root or LAN Proxy.';

  @override
  String get adbDiagRecNeedPair =>
      'Tap auto-pair notification, then pair once in Wireless Debugging settings.';

  @override
  String get adbDiagRecNeedWifiOrTcp =>
      'Turn on Wi-Fi + Wireless Debugging briefly after reboot so TCP 5555 warms up for 4G offline use.';

  @override
  String get adbDiagRecNeedToggle =>
      'Toggle Wireless Debugging off and back on while on Wi-Fi so FlClash discovers the connect port.';

  @override
  String get tetherHistoryChart7dTitle => '7-Day Hotspot Usage';

  @override
  String get tetherHistoryTopDevicesTitle => 'Top Data Devices (7 Days)';

  @override
  String get tetherHistoryExportJson => 'Export JSON';

  @override
  String get tetherHistoryImportJson => 'Import JSON';

  @override
  String get tetherHistoryExportCopied =>
      'Copied hotspot rules & history JSON to clipboard';

  @override
  String get tetherHistoryImportHint => 'Paste exported hotspot JSON here';

  @override
  String get tetherHistoryImportSuccess =>
      'Imported hotspot rules & history cleanly';

  @override
  String get tetherHistoryImportFailed => 'Invalid or unsupported hotspot JSON';

  @override
  String get addCurrentWifiSsid => 'Add current Wi-Fi';

  @override
  String addedCurrentWifiSsidTip(String ssid) {
    return 'Added trusted Wi-Fi: $ssid';
  }

  @override
  String get currentWifiSsidUnavailable =>
      'Cannot read current Wi-Fi SSID (connect to Wi-Fi and grant Location permission)';

  @override
  String get adbUsbDebugOfflineWarnTitle =>
      'Keep USB Debugging ON for offline 4G';

  @override
  String get adbUsbDebugOfflineWarnDesc =>
      'Android 11+ stops TCP 5555 when Wi-Fi turns off if USB Debugging is off. Tap to open Developer Options and keep USB Debugging enabled (no cable needed).';

  @override
  String get adbDiagUsbDebugRow => 'USB Debugging (Keeps TCP 5555 Offline)';

  @override
  String get adbDiagRecReadyNeedUsbDebug =>
      'Working now, but USB Debugging is OFF — turning off Wi-Fi will stop TCP 5555 on Android 11+. Keep USB Debugging ON to share 4G offline.';

  @override
  String get adbDiagRecNeedUsbDebugOffline =>
      'Wi-Fi and USB Debugging are both OFF, so Android stopped ADB/TCP 5555. Enable USB Debugging in Developer Options, then turn on Wi-Fi + Wireless Debugging once to warm up TCP 5555.';

  @override
  String get tetherHotspotStarting => 'Starting VPN hotspot...';

  @override
  String get tetherHotspotStopping => 'Stopping VPN hotspot...';

  @override
  String get tetherSystemHotspotOnWarnTitle =>
      'System Hotspot is ON (not routed through VPN)';

  @override
  String get tetherSystemHotspotOnWarnDesc =>
      'Turn on VPN Hotspot above to route clients through VPN and track live devices.';

  @override
  String get tetherUpstreamRouteLabel => 'Protection contre les fuites IP';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return 'VPN verrouillé ($iface)';
  }

  @override
  String get tetherUpstreamHealing => 'Reconnexion du tunnel VPN...';

  @override
  String get tetherUpstreamVerifying => 'Vérification de la route VPN...';

  @override
  String get bankPrivacyHeroSafeTitle => 'Sûr pour les applications bancaires';

  @override
  String get bankPrivacyHeroSafeDesc =>
      'Les options pour développeurs et le débogage USB/sans fil sont entièrement masqués.';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return '$count option(s) de débogage active(s)';
  }

  @override
  String get bankPrivacyHeroExposedDesc =>
      'Certaines banques mobiles peuvent bloquer l\'accès tant que le mode développeur ou le débogage reste activé.';

  @override
  String get bankPrivacyChipDev => 'Mode Dev';

  @override
  String get bankPrivacyChipUsb => 'Débog. USB';

  @override
  String get bankPrivacyChipWifi => 'ADB Sans fil';

  @override
  String get bankPrivacyChipHidden => 'Masqué';

  @override
  String get bankPrivacyChipOn => 'Actif';

  @override
  String get bankPrivacyControlSection => 'Mode de discrétion et droits';

  @override
  String get bankPrivacyMasterToggleTitle =>
      'Masquer le débogage pour la banque';

  @override
  String get bankPrivacyMasterToggleDescOff =>
      'Activez pour masquer selon le mode choisi ci-dessous (vos réglages sont sauvegardés)';

  @override
  String get bankPrivacyMasterToggleDescOn =>
      'Tout débogage est masqué — désactivez à tout moment pour restaurer vos réglages';

  @override
  String get bankPrivacyCopyAdbTitle => 'Copier la commande ADB pour PC';

  @override
  String get bankPrivacyCopyAdbCopied =>
      'Commande ADB copiée dans le presse-papiers';

  @override
  String get bankPrivacyHotspotWarnTitle => 'Le partage Wi-Fi VPN est actif';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Masquer le débogage USB arrête le service ADB sous Android 11+, ce qui peut interrompre le partage VPN jusqu\'à la restauration.';

  @override
  String get bankPrivacyFlagDevTitle => 'Options pour les développeurs';

  @override
  String get bankPrivacyFlagUsbTitle => 'Débogage USB';

  @override
  String get bankPrivacyFlagWifiTitle => 'Débogage sans fil';

  @override
  String get bankPrivacyBankToolsSection =>
      'Contournement VPN bancaire & Raccourci';

  @override
  String get bankPrivacyBypassBankTitle =>
      'Exclure les banques et e-wallets du VPN';

  @override
  String get bankPrivacyBypassBankDesc =>
      'Laisse les apps bancaires utiliser la connexion directe plutôt que le nœud VPN';

  @override
  String get bankPrivacyManageAccessTitle =>
      'Personnaliser le contrôle d\'accès par app';

  @override
  String get bankPrivacyTileTipTitle => 'Vignette rapide : « Masquer Dev »';

  @override
  String get bankPrivacyTileTipDesc =>
      'Ouvrez les réglages rapides -> Modifier -> ajoutez la vignette FlClash pour basculer depuis n\'importe quel écran';

  @override
  String get bankPrivacyHotspotShortcutTitle =>
      'Masquer le mode Dev pour la banque';

  @override
  String get bankPrivacyHotspotShortcutDescSafe =>
      'Débogage masqué — sûr pour vos apps bancaires';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return '$count option(s) active(s) — touchez pour masquer avant d\'ouvrir votre banque';
  }

  @override
  String get carrierProbeSupportedSimsLabel => 'SIM prises en charge';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'HTTP 80 ouvert (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      'Plus de data principale, port HTTP 80 (KLVTLT) ouvert — choisissez un nœud WebSocket 80 / KLVTLT';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      'Port HTTP 80 (KLVTLT) ouvert mais TLS 443 bloqué — privilégiez un nœud WebSocket port 80';

  @override
  String get bankPrivacyHeroHotspotSafeTitle =>
      'Dev masqué · Débogage USB gardé';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      'Options développeur et ADB Wi-Fi masqués tout en gardant le débogage USB actif pour ne pas couper le Hotspot VPN.';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      'Dev masqué · Débogage USB actif pour Hotspot (les banques strictes peuvent bloquer)';

  @override
  String get bankPrivacyModeKeepHotspotTitle =>
      'Garder Débogage USB · Mode Hotspot';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      'Garde le débogage USB actif pour le Hotspot VPN 4G/5G et masque Dev + ADB Wi-Fi. Les banques strictes peuvent bloquer.';

  @override
  String get bankPrivacyModeFullTitle => 'Tout masquer · Banques très strictes';

  @override
  String get bankPrivacyModeFullDesc =>
      'Désactive Options développeur, débogage USB et ADB Wi-Fi. Met en pause le Hotspot ADB jusqu\'à restauration.';

  @override
  String get bankPrivacyOfflineFullWarnTitle =>
      'En 4G/5G sans Wi-Fi actuellement';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      'Couper le débogage USB arrête TCP 5555 sur Android 11+. Restaurez en Wi-Fi ou utilisez le Proxy LAN pour partager à nouveau.';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return 'Contournement VPN actif pour $count apps bancaires';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return 'Contournement VPN retiré pour $count apps bancaires';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      'SIM forfait zéro : laissez DÉSACTIVÉ et passez par un serveur VPN local.';

  @override
  String get bankPrivacyHeroDebugOnlyTitle =>
      '2 débogages masqués · Prêt banque';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'Débogages USB et sans fil coupés (Options développeur gardées) — désactivez pour restaurer';

  @override
  String get bankPrivacyModeDebugOnlyTitle =>
      'Masquer 2 débogages · Garder Dev (Défaut)';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      'Coupe les débogages USB et sans fil tout en laissant Options développeur actif. Met en pause le Hotspot ADB.';

  @override
  String get bankPrivacyHotspotCompatLabel => 'Hotspot VPN';

  @override
  String get bankPrivacyHotspotCompatReady => 'Disponible (Débogage USB actif)';

  @override
  String get bankPrivacyHotspotCompatPaused => 'En pause (Débogage USB coupé)';

  @override
  String get bankPrivacyFlagUsbDescOn =>
      'Actif (requis pour Hotspot VPN · désactivez avant banque)';

  @override
  String get bankPrivacyFlagWifiDescOn =>
      'Actif (désactivez pour masquer aux apps bancaires)';

  @override
  String get bankPrivacyFlagDevDescOn =>
      'Actif (toléré par la plupart des banques si le débogage est coupé)';

  @override
  String get bankPrivacyFlagHiddenDesc => 'Désactivé · Masqué pour les banques';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return 'Désactivé et masqué : $flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return 'Activé : $flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection => 'Lanceur bancaire en 1 geste';

  @override
  String get bankPrivacyQuickLaunchEmpty =>
      'Aucune application bancaire détectée';

  @override
  String get bankPrivacyQuickLaunchHint =>
      'Touchez pour masquer le débogage et ouvrir';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return 'Afficher $count autres apps bancaires';
  }

  @override
  String get bankPrivacyQuickLaunchLess => 'Réduire la liste';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return 'Débogage masqué · Ouverture de $app';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => 'Minuterie de restauration auto';

  @override
  String get bankPrivacyAutoRestoreOff => 'Désactivé';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get bankPrivacyAutoRestoreDesc =>
      'Réactive automatiquement le débogage après utilisation de la banque';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return 'Restauration auto dans ~$minutes min (ou touchez Terminé)';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return 'Minuterie : $value';
  }

  @override
  String get tetherBankProxySection =>
      'Partage Wi-Fi compatible banque (Proxy LAN · Sans ADB)';

  @override
  String get tetherBankProxyToggleTitle =>
      'Partager VPN via Proxy HTTP (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc =>
      'Partage sans débogage USB — fonctionne avec les banques strictes';

  @override
  String get tetherBankProxyOpenSystemHotspot =>
      'Ouvrir le Point d\'accès système';

  @override
  String get tetherBankProxyHideDebugNow =>
      'Masquer les 2 débogages maintenant (garder Proxy LAN)';

  @override
  String get tetherBankProxyGuideTitle => 'Configuration en 2 étapes';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return 'Activez le Hotspot système -> Sur l\'autre appareil, réglez le Proxy Wi-Fi sur : $address';
  }

  @override
  String get carrierCustomHostCaptiveWarn =>
      'Portail captif opérateur détecté sur HTTP 80';

  @override
  String get dashboardCarrierBankTapProbe =>
      'Touchez pour tester les forfaits SIM et SNI';

  @override
  String get bankPrivacyAuditSection => 'Vérification bancaire préalable';

  @override
  String get bankPrivacyAuditFlagsTitle => 'Débogage USB et sans fil';

  @override
  String get bankPrivacyAuditFlagsOk => 'Masqué · sûr pour les apps bancaires';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return '$count option(s) exposée(s) · Appuyer pour masquer';
  }

  @override
  String get bankPrivacyAuditBypassTitle => 'Contournement VPN bancaire';

  @override
  String get bankPrivacyAuditBypassNone =>
      'Aucune app bancaire prise en charge détectée';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return '$bypassed app(s) bancaires en connexion directe';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return '$bypassed/$total apps contournées · Appuyer pour ajouter';
  }

  @override
  String get bankPrivacyAuditA11yTitle => 'Services d\'accessibilité';

  @override
  String get bankPrivacyAuditA11yOk => '0 service tiers activé · Sûr';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return '$count activé(s) ($names) · Banques strictes sensibles';
  }

  @override
  String get bankPrivacyPinShortcutTooltip =>
      'Épingler le raccourci sûr à l\'écran d\'accueil';

  @override
  String get bankPrivacyManageCustomAppsTitle =>
      'Épingler des apps personnalisées';

  @override
  String get bankPrivacyManageCustomAppsDesc =>
      'Ajouter d\'autres apps au lanceur sécurisé en 1 geste';

  @override
  String get bankPrivacyManageCustomAppsSearchHint =>
      'Nom de l\'app ou du paquet';

  @override
  String get bankPrivacyManageCustomAppsEmpty =>
      'Aucune application correspondante.';

  @override
  String get tetherBankProxyPacTitle => 'Configuration auto PAC (URL)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return 'URL PAC copiée : $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'QR code de configuration PAC';

  @override
  String get tetherBankProxyPacQrSubtitle =>
      'Accès direct auto au LAN et apps bancaires pour les clients';

  @override
  String get tetherBankProxyPacQrDesc =>
      'Sur iPhone/iPad (Wi-Fi → Proxy HTTP → Auto) ou ordinateur, collez cette URL PAC. Le réseau local et les banques passent en direct.';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return 'Remplacement SNI actif : $host';
  }

  @override
  String get carrierCustomHostActiveDesc =>
      'Appuyer pour restaurer le SNI/Host d\'origine du profil';

  @override
  String get carrierCustomHostApplyDesc =>
      'Remplace TLS SNI / WS Host sans toucher aux nœuds Reality';

  @override
  String get carrierCustomHostRevertedTip =>
      'Profil restauré avec le SNI/Host d\'origine.';

  @override
  String get bankPrivacyGuardSection => 'Garde bancaire continue';

  @override
  String get bankPrivacyGuardTitle => 'Notification d\'état permanente';

  @override
  String get bankPrivacyGuardDesc =>
      'Affiche en continu l\'état du débogage USB (1 geste pour masquer/rétablir) et alerte à l\'ouverture d\'une app bancaire';

  @override
  String get bankPrivacyGuardUsageTitle =>
      'Détecter l\'ouverture d\'une app bancaire';

  @override
  String get bankPrivacyGuardUsageReady =>
      'Actif · Affiche une alerte instantanée dès qu\'une banque s\'ouvre avec le débogage actif';

  @override
  String get bankPrivacyGuardUsageNeed =>
      'Appuyer pour autoriser l\'accès aux données d\'utilisation (via ADB ou Paramètres)';

  @override
  String get bankPrivacyGuardUsageNeedGuard =>
      'Accès aux données accordé — appuyez pour activer la garde continue';

  @override
  String get bankPrivacyGuardNotifPermTitle =>
      'Autorisation de notification requise';

  @override
  String get bankPrivacyGuardNotifPermDesc =>
      'Appuyer pour ouvrir les paramètres et autoriser les notifications FlClash';

  @override
  String get bankPrivacyGuardNeedSecureDesc =>
      'Accordez aussi l\'autorisation unique Secure Settings pour couper le débogage directement depuis l\'alerte';

  @override
  String get coreMemoryMode => 'Budget mémoire du cœur';

  @override
  String get coreMemoryModeDesc =>
      'Limite mémoire Go pour éviter la fermeture en arrière-plan sur Android';

  @override
  String get coreMemoryModeLow => 'Économie (96 Mo)';

  @override
  String get coreMemoryModeBalanced => 'Équilibré (160 Mo)';

  @override
  String get coreMemoryModeMaximum => 'Maximum (Illimité)';

  @override
  String get resetCellularIpTitle => 'Réinitialiser l’IP 4G/5G';

  @override
  String get resetCellularIpDesc =>
      'Bascule le mode Avion (~3s) via Shizuku / ADB / Root pour renouveler l’IP 4G/5G (utilise les données mobiles si le hotspot est actif)';

  @override
  String get resetCellularIpRunning => 'Réinitialisation IP 4G/5G...';

  @override
  String get resetCellularIpDone =>
      'Données mobiles relancées et sockets actualisés.';

  @override
  String get resetCellularIpNeedPrivilege =>
      'Activez d’abord Shizuku ou le débogage sans fil dans Partage.';

  @override
  String get resetCellularIpFailed =>
      'Impossible de basculer les données mobiles automatiquement.';

  @override
  String get resetCellularIpConfirmDesc =>
      'Bascule brièvement le mode Avion (~3 s) pour obtenir une nouvelle IP 4G/5G opérateur et actualiser les connexions. Passe automatiquement aux données mobiles si le point d’accès ou l’ADB sans fil sur Wi-Fi est actif. Note : avec le VPN activé, l’IP VPN ne change qu’en changeant de nœud proxy.';

  @override
  String get resetCellularIpModeAirplane => 'Mode Avion';

  @override
  String get resetCellularIpModeData => 'Données mobiles';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return 'IP 4G/5G changée ($mode) : $before -> $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return '$mode relancé, mais l’opérateur a réattribué la même IP ($ip). Réessayez dans quelques secondes.';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return '4G/5G reconnecté ($mode) : $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return '$mode basculé, reconnexion 4G/5G en cours. Vérifiez le signal avant de réessayer.';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return '$mode basculé alors que le Wi-Fi est actif ; coupez le Wi-Fi d’abord pour voir et renouveler l’IP 4G/5G.';
  }

  @override
  String get resetCellularIpDataOff =>
      'Les données mobiles sont désactivées. Activez la 4G/5G d’abord.';

  @override
  String get resetCellularIpAirplaneOn =>
      'Le mode Avion est activé. Désactivez-le avant de renouveler l’IP 4G/5G.';

  @override
  String get dashboardMoveUp => 'Monter';

  @override
  String get dashboardMoveDown => 'Descendre';

  @override
  String vpnAddress(Object family) {
    return 'CIDR $family';
  }

  @override
  String invalidVpnAddress(Object family) {
    return 'Saisissez une adresse et un préfixe $family valides.';
  }

  @override
  String get vpnAddressHint =>
      'Choisissez des adresses en dehors de la plage fake-ip.';

  @override
  String get vpnAddressSpace4 => 'Deux hôtes requis pour IP et DNS (+1).';

  @override
  String get vpnAddressSpace6 => 'DNS (+1) hors du sous-réseau.';

  @override
  String get updateInstallPermissionRequired => 'Autorisation requise';

  @override
  String get updateInstallPermissionDesc =>
      'FlClash n’est pas encore autorisé à installer des applications, Android bloquerait donc cette mise à jour. Activez « Installer des applis inconnues » pour FlClash dans les réglages système, puis revenez installer la mise à jour.';

  @override
  String systemProxyFailed(Object reason) {
    return 'Échec de la configuration du proxy système : $reason';
  }

  @override
  String get decoyEvasionSection =>
      'Anti-DPI (SNI leurre et fragmentation TLS)';

  @override
  String get decoyEvasionFooter =>
      'Utilise decoy222 sans root sur Android et TransmitFile sans administrateur sur Windows. Les nœuds importés avec spoof conservent leurs réglages.';

  @override
  String get autoDecoySniTitle => 'SNI leurre automatique (decoy222)';

  @override
  String get autoDecoySniDesc =>
      'Envoie automatiquement un ClientHello TLS leurre avec le domaine du serveur lorsqu’il diffère du SNI TLS';

  @override
  String get autoDecoySniEnabledTip => 'SNI leurre automatique activé';

  @override
  String get autoDecoySniDisabledTip => 'SNI leurre automatique désactivé';

  @override
  String get tlsFragmentTitle => 'Fragmentation TLS ClientHello';

  @override
  String get tlsFragmentDesc =>
      'Découpe TLS ClientHello en petits enregistrements sur les nœuds TCP TLS sans leurre';

  @override
  String get tlsFragmentEnabledTip => 'Fragmentation TLS ClientHello activée';

  @override
  String get tlsFragmentDisabledTip =>
      'Fragmentation TLS ClientHello désactivée';

  @override
  String get customDecoySniLabel => 'SNI leurre manuel';

  @override
  String get decoyTtlLabel => 'TTL leurre';

  @override
  String get decoyTtlHint => 'Auto (0) ou 1-255';

  @override
  String get decoyTtlInvalidTip => 'Entrez un TTL entre 0 (auto) et 255';

  @override
  String get decoyManualApply => 'Appliquer Anti-DPI';

  @override
  String get decoyManualReset => 'Réinitialiser';

  @override
  String get decoyManualAppliedTip => 'SNI leurre et TTL manuels appliqués';

  @override
  String get decoyManualClearedTip => 'SNI leurre et TTL manuels effacés';

  @override
  String get decoyTtlNeedsSniTip =>
      'TTL leurre enregistré. Activez le SNI leurre automatique ou saisissez un SNI leurre manuel pour l\'appliquer.';

  @override
  String get decoyMethodLabel => 'Méthode leurre';

  @override
  String get decoyMethodHello => 'decoy222 (Hello compact)';

  @override
  String get decoyMethodSwap => 'Swap (ClientHello complet)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      'Autorise les apps système à utiliser le réseau direct (VoWiFi, portail) avec IPv6 — hors banques · Redémarre VPN';

  @override
  String get subAutoLaunch => 'Lance l\'app à la connexion · Instantané';

  @override
  String get subSilentLaunch => 'Démarre réduit dans la barre · Instantané';

  @override
  String get subAutoRun => 'Connecte le VPN à l\'ouverture · Instantané';

  @override
  String get subMinimizeOnExit =>
      'Garde le VPN actif à la fermeture · Instantané';

  @override
  String get subExcludeRecents => 'Masque l\'app des récents · Instantané';

  @override
  String get subNotificationStop =>
      'Ajoute Arrêter dans la notification · Instantané';

  @override
  String get subAllowLan =>
      'Partage le proxy HTTP/SOCKS5 sur le LAN · Instantané';

  @override
  String get subExternalController =>
      'Active l\'API locale pour scripts · Instantané';

  @override
  String get subExternalControllerCors =>
      'Autorise CORS pour panneaux web · Instantané';

  @override
  String get subAuthentication =>
      'Exige un compte sur le port proxy · Instantané';

  @override
  String get subTrafficUsage => 'Enregistre l\'usage dans SQLite · Instantané';

  @override
  String get subFindProcess =>
      'Identifie les apps pour les règles · Instantané';

  @override
  String get subAutoCloseConnections =>
      'Ferme les anciennes connexions au changement · Instantané';

  @override
  String get subOnlyStatisticsProxy =>
      'Compte uniquement le trafic VPN quotidien · Instantané';

  @override
  String get subCheckCertificate =>
      'Vérifie strictement les certificats TLS · Instantané';

  @override
  String get subAppendSystemDns =>
      'Ajoute le DNS système (risque de fuite) · ~2s';

  @override
  String get subOpenLogs => 'Capture les journaux de diagnostic · Instantané';

  @override
  String get subUnifiedDelay => 'Mesure le RTT réel sans pic TLS · Instantané';

  @override
  String get subTcpConcurrent =>
      'Teste toutes les IP en parallèle · Instantané';

  @override
  String get subVpnEnable =>
      'Achemine le trafic via le tunnel VPN · Redémarre VPN';

  @override
  String get subTunEnable =>
      'Crée une carte virtuelle pour tout capter · Instantané';

  @override
  String get subVpnSystemProxy =>
      'Déclare un proxy HTTP avec le VPN · Redémarre VPN';

  @override
  String get subDesktopSystemProxy =>
      'Configure le proxy du système · Instantané';

  @override
  String get subVpnIpv6 => 'Active IPv6 dans le VPN · Redémarre VPN';

  @override
  String get subDnsHijacking =>
      'Redirige le DNS port 53 anti-fuite · Redémarre VPN';

  @override
  String get subBypassPrivateRoute =>
      'Garde l\'accès direct au réseau local · ~2s';

  @override
  String get subPacMode => 'Utilise un fichier PAC pour le proxy · Instantané';

  @override
  String get subDisableKeepAlive => 'Désactive le TCP keep-alive · Instantané';

  @override
  String get hubTitle => 'Centre';

  @override
  String get hubUtilitiesSection => 'Outils du quotidien';

  @override
  String get hubShareAndPrivilegesSection => 'Sharing & System Privileges';

  @override
  String get hubEssentialsSection => 'Essentiels';

  @override
  String get hubAdvancedSection => 'Noyau et avancé';

  @override
  String get expertModeTitle => 'Mode expert';

  @override
  String get expertModeDesc => 'Affiche TUN, DNS, MITM, Règles et Journaux';

  @override
  String get expertBadgeLabel => 'Expert';

  @override
  String get networkOptimizeTitle => 'Réseau et Anti-DPI';

  @override
  String get networkOptimizeSubtitle =>
      'Modes réseau, Decoy SNI et bloqueur de pubs';

  @override
  String get networkModeSection => 'Mode réseau (1 choix)';

  @override
  String get networkModeStandardTitle => 'Standard';

  @override
  String get networkModeStandardDesc => 'Conserve les réglages du profil · ~2s';

  @override
  String get networkModeStandardTip => 'Passé en mode Standard';

  @override
  String get networkMode4gTitle => '4G et SIM dédiée';

  @override
  String get networkModeSpeedTitle => 'Boost Wi-Fi et PC';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return '$decoy decoy · $fragment frag. · $plain HTTP/direct';
  }

  @override
  String get dpiAdvancedSection => 'Options DPI avancées';

  @override
  String get dpiDecoySniHint =>
      'SNI leurre pour FAI (distinct du SNI réel serveur)';

  @override
  String get realSniOverrideHint => 'SNI réel envoyé au serveur VPN';

  @override
  String get carrierAssistantTitle => 'Assistant SIM 4G';

  @override
  String get carrierAssistantDesc =>
      'Diagnostic SIM, test d\'hôtes et SNI réel';

  @override
  String get adbSetupTitle => 'Privilèges système';

  @override
  String get adbSetupDesc =>
      'Associez une fois pour le partage VPN et le mode banque sans Root';

  @override
  String get privilegeOverviewSection => 'Active privilege level';

  @override
  String get privilegeModeRoot => 'Root (su) · Full access';

  @override
  String get privilegeModeAdb => 'Built-in ADB · Android 11+';

  @override
  String get privilegeModeShizuku => 'Shizuku · Android 11+';

  @override
  String get privilegeModeBasic => 'Standard (No privilege)';

  @override
  String get privilegeModeRootDesc =>
      'Works even with USB Debugging & Developer Options OFF (supports Android 10+)';

  @override
  String get privilegeModeAdbDesc =>
      'Unlocks transparent Hotspot VPN, 4G IP reset & Bank auto-grant without Root';

  @override
  String get privilegeModeShizukuDesc =>
      'Unlocks transparent Hotspot VPN, 4G IP reset & Bank auto-grant via Shizuku';

  @override
  String get privilegeModeBasicDesc =>
      'VPN core, 4G 0đ optimization & Proxy LAN (IP:7890) work out of the box';

  @override
  String get privilegeCheckRootTitle => 'Check / Request Root (su)';

  @override
  String get privilegeCheckRootGranted => 'Root access confirmed (su uid=0)';

  @override
  String get privilegeCheckRootDenied =>
      'Root (su) not available on this device';

  @override
  String get privilegeUnlocksSection => 'Unlocked capabilities';

  @override
  String get privilegeCapHotspotTitle => 'Transparent Hotspot VPN';

  @override
  String get privilegeCapHotspotRoot =>
      'Ready via Root (testtun + iptables, Android 10+)';

  @override
  String get privilegeCapHotspotAdb =>
      'Ready via ADB / Shizuku (testtun, Android 11+)';

  @override
  String get privilegeCapHotspotLocked =>
      'Needs Root or ADB/Shizuku (Proxy LAN still works)';

  @override
  String get privilegeCapIpResetTitle => 'Auto 4G/5G IP Reset';

  @override
  String get privilegeCapIpResetRoot =>
      'Ready via Root (real Airplane Mode, no USB Debug needed)';

  @override
  String get privilegeCapIpResetAdb =>
      'Ready via ADB / Shizuku (Mobile Data / Airplane cycle)';

  @override
  String get privilegeCapIpResetLocked => 'Needs Root, ADB or Shizuku';

  @override
  String get privilegeCapBankTitle => 'Auto Bank Privacy Stealth';

  @override
  String get privilegeCapBankReady => 'Ready (WRITE_SECURE_SETTINGS granted)';

  @override
  String get privilegeCapBankAutoGrant =>
      'Can auto-grant in 1 tap via Root / ADB / Shizuku';

  @override
  String get privilegeCapBankLocked =>
      'Needs 1-time ADB, Shizuku or Root grant';

  @override
  String get privilegeCapClientsTitle => 'Hotspot MAC Block & Quotas';

  @override
  String get privilegeCapClientsRoot =>
      'Ready via Root (iptables MAC block + SoftAP)';

  @override
  String get privilegeCapClientsAdb =>
      'Ready via ADB / Shizuku (SoftAP block & time/MB quotas)';

  @override
  String get privilegeCapClientsLocked => 'Needs Root or ADB/Shizuku';

  @override
  String get privilegeAdbCollapsedTitle =>
      'Wireless ADB Setup (Optional with Root)';

  @override
  String get privilegeAdbCollapsedDesc =>
      'Root is already active — expand only if you also want ADB fallback';

  @override
  String get tetherModeLabel => 'Share mode';

  @override
  String get tetherModeAutoTesttun => 'Auto (Root testtun)';

  @override
  String get tetherModeAdbShizuku => 'ADB / Shizuku (testtun)';

  @override
  String get tetherModeRootIptables => 'Root (iptables)';

  @override
  String get tetherModeProxyLan => 'Proxy LAN (IP:7890)';

  @override
  String get tetherModeAutoTesttunDesc =>
      'Full transparent Hotspot via Root with client counter, MAC block & quotas';

  @override
  String get tetherModeAdbShizukuDesc =>
      'Transparent Hotspot without Root (Android 11+)';

  @override
  String get tetherModeRootIptablesDesc =>
      'Lightweight iptables NAT sharing — works on Android 10+ without USB Debugging';

  @override
  String get tetherModeProxyLanDesc =>
      'No privilege needed — connect devices via HTTP/SOCKS5 proxy';

  @override
  String get hotspotBandLabel => 'AP band';

  @override
  String get hotspotBand2Ghz => '2.4 GHz (Wide compatibility)';

  @override
  String get hotspotBand5Ghz => '5 GHz (High speed)';

  @override
  String get hotspotBandDual => '2.4 & 5 GHz (Dual-band)';

  @override
  String get hotspotBand6Ghz => '6 GHz (Wi-Fi 6E)';

  @override
  String get hotspotSecurityLabel => 'Security';

  @override
  String get hotspotSecurityWpa2 => 'WPA2-Personal';

  @override
  String get hotspotSecurityWpa2Wpa3 => 'WPA2 / WPA3-Personal';

  @override
  String get hotspotSecurityWpa3 => 'WPA3-Personal';

  @override
  String get hotspotWifi6Title => 'Wi-Fi 6 (802.11ax)';

  @override
  String get hotspotWifi6Desc =>
      'Faster throughput and lower latency for Wi-Fi 6 devices';

  @override
  String get privilegeAutoGrantAllTitle =>
      'Auto-grant special permissions (1-tap)';

  @override
  String get privilegeAutoGrantAllDesc =>
      'Grants WRITE_SECURE_SETTINGS & Usage Access via Root / ADB / Shizuku';

  @override
  String get privilegeAutoGrantDone =>
      'Special permissions are already granted';

  @override
  String get privilegeCapSoftApTitle => 'Hotspot SSID, 2.4/5GHz Band & Wi-Fi 6';

  @override
  String get privilegeCapSoftApReady =>
      'Ready (Root · ADB · Shizuku · Android 11+)';

  @override
  String get privilegeCapSoftApLocked =>
      'Requires Root, ADB or Shizuku on Android 11+';

  @override
  String get privilegeCapMitmCaTitle => 'Install MITM System CA Certificate';

  @override
  String get privilegeCapMitmCaRoot => 'Ready (Root only · Expert mode)';

  @override
  String get privilegeCapMitmCaLocked =>
      'Root (su) only — ADB / Shizuku cannot install System CA';

  @override
  String get privilegeAndroidPermsSection => 'Android system permissions';

  @override
  String get privilegePermGranted => 'Granted';

  @override
  String get privilegePermMissing => 'Missing';

  @override
  String get privilegePermBatteryTitle => 'Unrestricted battery';

  @override
  String get privilegePermBatteryDesc =>
      'Keeps VPN, auto-failover, Hotspot & Bank guard alive in background';

  @override
  String get privilegePermNotifTitle => 'Notifications';

  @override
  String get privilegePermNotifDesc =>
      'Fastest node button, Bank alerts, 6-digit ADB pair & unknown guest alerts';

  @override
  String get privilegePermUsageTitle => 'Usage access (Bank alerts)';

  @override
  String get privilegePermUsageDesc =>
      'Detects when you open a banking app to warn or auto-hide Debugging';

  @override
  String get privilegePermLocationTitle => 'Location (Wi-Fi SSID)';

  @override
  String get privilegePermLocationDesc =>
      'Only needed for Auto-VPN by Wi-Fi network name (SSID)';

  @override
  String get privilegePermOtaTitle => 'Install unknown apps (OTA)';

  @override
  String get privilegePermOtaDesc =>
      'Lets FlClash install in-app OTA APK updates directly';

  @override
  String get privilegePermOemBgTitle => 'OEM background protection';

  @override
  String get privilegePermOemBgDesc =>
      'Prevent manufacturer battery killer from stopping VPN or Hotspot';

  @override
  String get tetherLanAndPermissions => 'Proxy LAN et permissions';

  @override
  String get bankAdvancedFlagsSection => 'Niveau et drapeaux système';

  @override
  String get bankQuickTileHint =>
      'Astuce : ajoutez la tuile banque dans les réglages rapides.';

  @override
  String get networkDoctorTitle => 'Médecin réseau';

  @override
  String get networkDoctorDesc => 'Santé, réparation, débit et fuites DNS/IP';

  @override
  String get serviceUnlockCheckTitle => 'Vérifier le déblocage des services';

  @override
  String get serviceUnlockCheckDesc => 'Teste Google, YouTube, ChatGPT, etc.';

  @override
  String get privacySafetyTitle => 'Confidentialité et sécurité';

  @override
  String get privacySafetyDesc =>
      'Masquer IP, capture et protection 1 appareil';

  @override
  String get singleDeviceGuardLockedTip =>
      'Verrouillé tant que la protection 1 appareil est active.';

  @override
  String get singleDeviceGuardDisabledTip =>
      'Protection 1 appareil désactivée et réglages restaurés.';

  @override
  String get trafficLiveTab => 'En direct';

  @override
  String get trafficHistoryTab => 'Historique';

  @override
  String get trafficRecordingTitle => 'Niveaux d\'enregistrement';

  @override
  String get trafficTierLightTitle => 'Niveau 1 · Total quotidien léger';

  @override
  String get trafficTierLightDesc =>
      'Faible impact batterie ; prévision 30 jours';

  @override
  String get trafficTierDeepTitle => 'Niveau 2 · Analyse SQLite complète';

  @override
  String get trafficTierDeepDesc =>
      'Enregistre proxy + direct par app/domaine/nœud';

  @override
  String get trafficSourceLiveHint => 'Données de la session en cours';

  @override
  String get trafficSourceHistoryHint => 'Source : SQLite (proxy + direct)';

  @override
  String get proxySettingsTitle => 'Réglages du proxy';

  @override
  String get autoFailoverLockedLabel => 'Bascule verrouillée';

  @override
  String get autoFailoverOnLabel => 'Bascule active';

  @override
  String get accessQuickExcludeBanks => 'Exclure banques VN';

  @override
  String get quickControlTitle => 'Contrôles rapides';

  @override
  String get quickControlDpiTitle => 'Réseau & DPI';

  @override
  String get quickControlHotspotTitle => 'Partage VPN';

  @override
  String get quickControlHotspotLanTitle => 'Hotspot & LAN';

  @override
  String get quickControlBankTitle => 'Banques';

  @override
  String get quickControlDoctorTitle => 'Diagnostic';

  @override
  String get modeExplainRule =>
      'Routage intelligent : local direct, reste via VPN';

  @override
  String get modeExplainGlobal =>
      'Tout le trafic passe par le nœud sélectionné';

  @override
  String get modeExplainDirect => 'Tout passe directement sans VPN';

  @override
  String get onboardingTitle => 'Démarrez en 3 étapes';

  @override
  String get onboardingStep1Title =>
      '1. Ajoutez un profil, Portal ou WARP Free';

  @override
  String get onboardingStep2Title => '2. Choisissez mode 4G ou Standard';

  @override
  String get onboardingStep3Title => '3. Appuyez sur Connecter ci-dessus';

  @override
  String get trayAutoDecoySni => 'Auto Decoy SNI';

  @override
  String get trayAllowLan => 'Proxy LAN';

  @override
  String get profileSubDetails => 'Forfait, compte à rebours et budget';

  @override
  String get decoyMethodHex => 'hex (Custom raw hex payload)';

  @override
  String get dpiHexPayloadLabel => 'Hex decoy payload';

  @override
  String get dpiHexInvalidTip =>
      'Hex payload must be valid even-length hex (> 5 bytes).';

  @override
  String get dpiDropModeLabel => 'Decoy drop mode';

  @override
  String get dpiDropModeAuto => 'Auto (hop TTL / fallback)';

  @override
  String get dpiDropModeIpOpt => 'IP Options (IPv4 header)';

  @override
  String get dpiDropModeMd5 => 'TCP MD5 signature';

  @override
  String get dpiPresetRowLabel => 'Quick DPI fragment presets';

  @override
  String get dpiPresetFastMerge => 'Fast 0ms (Merge)';

  @override
  String get dpiPresetBalanced => 'Balanced (50-100B)';

  @override
  String get dpiPresetAggressive => 'Strict (10-20B + Raw TCP)';

  @override
  String get dpiRawTcpSplitTitle => 'Raw TCP split (Non-TLS HTTP/WS)';

  @override
  String get dpiRawTcpSplitDesc =>
      'Split first TCP write on plain port 80 HTTP/WS and Snell nodes';

  @override
  String get dpiFragmentLengthLabel => 'Fragment length (bytes)';

  @override
  String get dpiFragmentIntervalLabel => 'Fragment interval (ms)';

  @override
  String get smartGroupUpgradeTitle =>
      'Smart group auto-upgrade (Parallel race)';

  @override
  String get smartGroupUpgradeDesc =>
      'Upgrade url-test & fallback groups to Smart with diverse-IP staggered racing';

  @override
  String get smartGroupUpgradeLockedDesc =>
      'Disabled while Single-Device Guard is active to keep strict 1-node isolation';

  @override
  String get smartGroupUpgradeEnabledTip =>
      'Enabled Smart group upgrade with staggered parallel racing.';

  @override
  String get smartGroupUpgradeDisabledTip => 'Disabled Smart group upgrade.';

  @override
  String get warpModeSheetTitle => 'Choose Cloudflare WARP mode';

  @override
  String get warpModeSheetSubtitle => 'Protocol & anti-blocking mode';

  @override
  String get warpModeWireguardTitle => 'Standard WireGuard';

  @override
  String get warpModeWireguardDesc =>
      'Fastest and widely compatible UDP tunnel';

  @override
  String get warpModeAmneziaTitle => 'AmneziaWG (Anti-UDP DPI)';

  @override
  String get warpModeAmneziaDesc =>
      'Adds WireGuard handshake junk packets to bypass ISP UDP filtering';

  @override
  String get warpModeMasqueTitle => 'MASQUE (HTTP/3 + H2 443)';

  @override
  String get warpModeMasqueDesc =>
      'Disguised as HTTPS 443 with HTTP/2 TCP fallback for strict firewalls';

  @override
  String get ipHunterSectionTitle => 'Auto 4G/0d IP Hunter';

  @override
  String get ipHunterSectionFooter =>
      'Rotates cellular IP up to 10 rounds (3s-300s backoff) until it matches one of your target prefixes.';

  @override
  String get ipHunterCurrentIpLabel => 'Current 4G IP';

  @override
  String get ipHunterPrefixesLabel => 'Target IP prefixes';

  @override
  String get ipHunterRootRadioTitle =>
      'Root radio restart (Keep Hotspot/Wi-Fi)';

  @override
  String get ipHunterRootRadioDesc =>
      'Restarts com.android.phone (UID 1001) only without dropping Wi-Fi, Bluetooth, or Hotspot';

  @override
  String get ipHunterAirplaneModeTitle => 'Use Airplane Mode fallback';

  @override
  String get ipHunterAirplaneModeDesc =>
      'Off uses mobile data toggle; on cycles Airplane Mode via ADB/Shizuku';

  @override
  String get ipHunterStartButton => 'Start IP Hunt';

  @override
  String get ipHunterStopButton => 'Stop immediately';

  @override
  String get ipHunterIdleStatus => 'Idle';

  @override
  String ipHunterRunningStatus(int round, int maxRounds) {
    return 'Hunting round $round/$maxRounds...';
  }

  @override
  String ipHunterWaitingStatus(int round, int maxRounds, int seconds) {
    return 'Round $round/$maxRounds · next retry in ${seconds}s';
  }

  @override
  String ipHunterMatchedStatus(String prefix) {
    return 'Matched prefix $prefix';
  }

  @override
  String get ipHunterNeedPrivilegeShort => 'ADB / Shizuku / Root required';

  @override
  String get ipHunterEmptyPrefixesTip =>
      'Enter at least one IP prefix (e.g. 10.;100.64.;171.224.).';

  @override
  String ipHunterMatchedTip(String ip, String prefix) {
    return 'Found matching 4G IP $ip (prefix $prefix).';
  }

  @override
  String get ipHunterNeedPrivilegeTip =>
      'Enable Wireless ADB, Shizuku, or Root to let IP Hunter rotate 4G IP.';

  @override
  String ipHunterExhaustedTip(int maxRounds) {
    return 'Reached $maxRounds rounds without matching target prefix.';
  }

  @override
  String get oomGuardRootTitle => 'Garde Anti-LMK (Root)';

  @override
  String get oomGuardRootDesc =>
      'Maintient oom_score_adj à -1000 écran allumé pour éviter l\'arrêt du cœur VPN (écrit uniquement si nécessaire)';

  @override
  String get autoVpnStandbyOnWifi => 'Veille sans route sur Wi-Fi (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      'Garde la session VPN en veille sans route par défaut sur un Wi-Fi de confiance au lieu d\'arrêter le service';

  @override
  String get proxyGroupHighTimeoutTip =>
      'Taux d\'expiration élevé dans ce groupe — appuyez pour retester';

  @override
  String get certPinSha256 => 'Épinglage de certificat TLS (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      'Saisissez une empreinte SHA-256 hexadécimale valide de 64 caractères (deux-points ou sha256: acceptés).';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return 'Chevauche la plage Fake-IP ($pool).';
  }

  @override
  String get tetherModeSelectorTitle => 'Choisir le mode de partage';

  @override
  String get tetherModeWifiTransparentTitle =>
      'Transparent Wi-Fi (ADB / Shizuku)';

  @override
  String get tetherModeWifiTransparentDesc =>
      'Connected devices use VPN directly, zero setup needed';

  @override
  String get tetherModeWifiRootTitle => 'Full-Privilege Wi-Fi (Root)';

  @override
  String get tetherModeWifiRootDesc =>
      'System-level Wi-Fi VPN sharing via Root (su)';

  @override
  String get tetherModeProxyTitle => 'Partage proxy LAN (Sans Root/ADB)';

  @override
  String get tetherModeProxyDesc =>
      'Share HTTP/SOCKS5 proxy over normal Wi-Fi or Hotspot';

  @override
  String get tetherBadgeReady => 'Prêt';

  @override
  String get tetherBadgeAlwaysReady => 'Toujours prêt';

  @override
  String get tetherBadgeActive => 'Actif';

  @override
  String get tetherBadgeNeedAdb => 'ADB / Shizuku requis';

  @override
  String get tetherBadgeNeedRoot => 'Accès Root (su) requis';

  @override
  String get tetherBadgeNeedAndroid11 => 'Android 11+ requis';

  @override
  String get tetherGuideAdbTitle => 'ADB / Shizuku Setup Guide';

  @override
  String get tetherGuideAdbLockedTitle => 'Wireless ADB or Shizuku not ready';

  @override
  String get tetherGuideAdbSteps =>
      '1. Enable Wireless Debugging in Developer Options.\n2. Tap Start 6-digit pairing notification and enter the pairing code (or enter manually below).\n3. Keep TCP 5555 enabled (with USB Debugging on) to share 4G even when Wi-Fi is off.';

  @override
  String tetherGuideAdbReadyBadge(String backend) {
    return 'Connected ($backend)';
  }

  @override
  String get tetherGuideAdbManage => 'Open full permissions & diagnostics';

  @override
  String get tetherGuideLegacyTitle => 'Requires Android 11 or newer';

  @override
  String get tetherGuideLegacyDesc =>
      'Android 10 and older do not support native Wireless ADB. Switch to Root Wi-Fi or LAN Proxy below.';

  @override
  String get tetherGuideSwitchToRoot => 'Switch to Root Wi-Fi';

  @override
  String get tetherGuideSwitchToProxy => 'Switch to LAN Proxy';

  @override
  String get tetherGuideRootTitle => 'Root Access (su) & Routing Engine';

  @override
  String get tetherGuideRootLockedTitle => 'Root (su) not granted to FlClash';

  @override
  String get tetherGuideRootSteps =>
      '1. Ensure Magisk, KernelSU, or APatch is installed.\n2. Tap Request Root Access below and choose Grant.\n3. On KernelSU / APatch: open your Root manager, find FlClash, enable Superuser, then re-check here.';

  @override
  String get tetherGuideRootRequestBtn => 'Vérifier et demander Root';

  @override
  String get tetherGuideRootReadyTitle => 'Root (su) granted';

  @override
  String get tetherGuideRootEngineTitle => 'Root routing engine';

  @override
  String get tetherGuideRootEngineAuto =>
      'Transparent (TestTun · Client stats & block)';

  @override
  String get tetherGuideRootEngineIptables =>
      'Direct iptables NAT (Deep ROM compat)';

  @override
  String get tetherProxyGuideTitle => 'Client Setup Guide';

  @override
  String get tetherProxyGuideShow =>
      'View step-by-step setup for iPhone, Android & PC';

  @override
  String get tetherProxyGuidePrepSteps =>
      'Step 1: Turn on this device\'s Wi-Fi Hotspot (or join the same Wi-Fi).\nStep 2: Turn on LAN Proxy Share below to get the IP & Port.\nStep 3: Pick the client platform below:';

  @override
  String get tetherProxyPlatformIos => 'iPhone / iPad';

  @override
  String get tetherProxyPlatformAndroid => 'Android';

  @override
  String get tetherProxyPlatformDesktop => 'Windows / macOS';

  @override
  String get tetherProxyPlatformApps => 'Apps / HTTP & SOCKS5';

  @override
  String tetherProxyStepsIos(String host, int port) {
    return 'Settings → Wi-Fi → tap (i) next to the Wi-Fi network → Configure Proxy → Manual → Server: $host, Port: $port → Save.';
  }

  @override
  String tetherProxyStepsAndroid(String host, int port) {
    return 'Settings → Wi-Fi → long-press Wi-Fi network → Modify network → Advanced options → Proxy: Manual → Host: $host, Port: $port → Save.';
  }

  @override
  String tetherProxyStepsDesktop(String host, int port, String httpUrl) {
    return 'Open system Proxy settings on Windows / macOS → enable manual proxy → Host: $host, Port: $port (or URL $httpUrl).';
  }

  @override
  String tetherProxyStepsApps(int port, String httpUrl, String socksUrl) {
    return 'Supports both HTTP and SOCKS5 on port $port:\n• HTTP: $httpUrl\n• SOCKS5: $socksUrl';
  }

  @override
  String get tetherProxyConfigTitle => 'Configuration Proxy LAN';

  @override
  String get tetherProxyHttpUrl => 'HTTP Proxy URL';

  @override
  String get tetherProxySocksUrl => 'SOCKS5 Proxy URL';

  @override
  String get tetherProxyAuthHint =>
      'Enable authentication so strangers on shared Wi-Fi cannot use your VPN';

  @override
  String get tetherConfigSectionTitle => 'Configuration du partage';

  @override
  String get tetherSoftApConfigTitle => 'Wi-Fi Name, Password, 2.4/5GHz & QR';

  @override
  String get tetherSoftApConfigDesc =>
      'Edit SSID, password, 2.4GHz / 5GHz / Wi-Fi 6 band and share QR code';

  @override
  String get tetherLockedToggleAdb =>
      'Needs Wireless ADB or Shizuku to turn on — tap for setup guide';

  @override
  String get tetherLockedToggleRoot =>
      'Needs Root (su) permission to turn on — tap to request access';

  @override
  String get tetherLockedToggleLegacy =>
      'Requires Android 11+ — tap to switch to Root or LAN Proxy';

  @override
  String get tetherLockedFeatureNeedPriv =>
      'Requires ADB/Shizuku or Root — tap to grant permission';

  @override
  String get tetherLockedFeatureNeedAndroid11 =>
      'Requires Android 11+ with ADB/Shizuku or Root';

  @override
  String get tetherRootToggleTitle => 'Enable Root Wi-Fi Hotspot';

  @override
  String get tetherProxyToggleTitle => 'Enable LAN Proxy Share';

  @override
  String tetherToolsSubtitleProxyOn(int port) {
    return 'LAN Proxy active · port $port';
  }

  @override
  String get tetherToolsSubtitleRootOn =>
      'Root Wi-Fi sharing active · tap to manage';

  @override
  String get tetherToolsSubtitleOverview =>
      'Wi-Fi ADB/Shizuku · Root · LAN Proxy';

  @override
  String get tetherToolsSubtitleWifiOn =>
      'Point d\'accès Wi-Fi actif · appuyer pour gérer';

  @override
  String get tetherProxyNeedsVpnBadge => 'En pause · VPN arrêté';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN arrêté — démarrez le VPN pour ouvrir le port :$port';
  }

  @override
  String get tetherProxyStartVpnNow =>
      'Démarrer le VPN pour activer le proxy LAN';

  @override
  String get carrierDoctorPortsGeneralData =>
      'Données 4G/5G générales actives (TLS 443 et HTTP 80 ouverts — aucun hôte dédié requis)';

  @override
  String get configApplyFailedTip =>
      'Impossible d\'appliquer les modifications de configuration';

  @override
  String get tetherProxyHeroSection => 'Proxy LAN (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => 'État des privilèges et de la connexion';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip =>
      'Mode veille activé — activez le point d\'accès Android depuis la barre rapide pour partager le VPN';

  @override
  String get tetherWaitHotspotSharingTip =>
      'Tunnel VPN attaché au point d\'accès Wi-Fi actif';

  @override
  String get tetherWaitHotspotDisabledTip => 'Mode veille désactivé';

  @override
  String get tetherWaitHotspotIdleDesc =>
      'Arme le partage VPN sans activer le point d\'accès — s\'attache dès que vous activez le point d\'accès Android';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      'Prêt · Activez le point d\'accès Wi-Fi depuis le panneau système pour partager le VPN';

  @override
  String get tetherWaitHotspotWaitingVpnDesc =>
      'En attente · Démarrez le VPN puis activez le point d\'accès système pour partager';

  @override
  String get tetherWaitHotspotNeedPermDesc =>
      'En attente d\'autorisation — ouvrez Privilèges système pour réactiver';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      'En pause pendant le mode Banque · Reprend en veille au rétablissement du débogage (sans allumer le Wi-Fi)';

  @override
  String get tetherStartSystemHotspotNowTitle =>
      'Activer le point d\'accès Wi-Fi maintenant';

  @override
  String get tetherStartSystemHotspotNowDesc =>
      'Démarre le point d\'accès système et attache automatiquement le VPN';

  @override
  String tetherReqSectionTitle(int met, int total) {
    return 'Prerequisites ($met/$total)';
  }

  @override
  String tetherReqAllReady(int met, int total) {
    return 'All prerequisites met ($met/$total)';
  }

  @override
  String get tetherReqBlockedPrefix => 'Complete first';

  @override
  String get tetherReqSdkTitle => 'Android 11 or newer';

  @override
  String get tetherReqSdkMet => 'Supported by this device';

  @override
  String get tetherReqSdkUnmet =>
      'This device runs Android 10 — switch to Root or Proxy LAN';

  @override
  String get tetherReqPrivTitle => 'System privilege (ADB / Shizuku / Root)';

  @override
  String tetherReqPrivMet(String backend) {
    return 'Ready via $backend';
  }

  @override
  String get tetherReqPrivUnmet =>
      'Pair Wireless ADB, start Shizuku, or grant Root in the guide above';

  @override
  String get tetherReqRootTitle => 'Root permission (su)';

  @override
  String get tetherReqRootMet => 'Root access granted';

  @override
  String get tetherReqRootUnmet =>
      'Grant Root access in Magisk / KernelSU first';

  @override
  String get tetherReqBankTitle => 'Debugging not hidden by Bank Privacy';

  @override
  String get tetherReqBankMet => 'Ready for ADB / Shizuku';

  @override
  String get tetherReqBankUnmet =>
      'Bank Privacy is hiding debugging — restore debugging or use Keep USB Debug mode';

  @override
  String get tetherReqVpnTitle => 'VPN connection running';

  @override
  String get tetherReqVpnMet => 'VPN tunnel active';

  @override
  String get tetherReqVpnUnmet => 'Start VPN first to wrap shared traffic';

  @override
  String get tetherReqLanTitle => 'Wi-Fi Hotspot or shared LAN';

  @override
  String tetherReqLanMet(String endpoint) {
    return 'Clients connect via $endpoint';
  }

  @override
  String get tetherReqLanUnmet =>
      'Activez le point d’accès Android standard (sans Root/ADB) ou rejoignez le même Wi-Fi';

  @override
  String get tetherReqActionFix => 'Set up';

  @override
  String get tetherReqActionStartVpn => 'Start VPN';

  @override
  String get tetherReqActionOpenHotspot => 'Open Hotspot';

  @override
  String get tetherSwitchedToProxyDisarmedTip =>
      'Turned off ADB/Root hotspot auto-hook so standard Wi-Fi Hotspot uses Proxy LAN cleanly';

  @override
  String get tetherBadgeWaiting => 'Waiting for Hotspot';

  @override
  String get tetherBadgePausedBank => 'Paused · Bank Privacy';

  @override
  String quickControlHotspotWaiting(String mode) {
    return 'Waiting · $mode';
  }

  @override
  String quickControlHotspotProxyOn(int port) {
    return 'Proxy LAN · :$port';
  }

  @override
  String get quickControlHotspotProxyOff => 'Proxy LAN · Off';

  @override
  String get quickControlHotspotNeedSetup => 'Setup required';

  @override
  String get tetherStatusWaitingLanIp => 'En attente d’adresse LAN';

  @override
  String get tetherBadgeNeedLocalNet => 'Autorisation Réseau local requise';

  @override
  String get tetherReqLocalNetTitle => 'Autorisation Réseau local';

  @override
  String get tetherReqLocalNetMet =>
      'Accès autorisé aux appareils du LAN / point d’accès';

  @override
  String get tetherReqLocalNetUnmet =>
      'Android 17 bloque le trafic proxy LAN tant que cette autorisation n’est pas accordée';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      'L’autorisation Réseau local est bloquée. Activez-la dans Infos appli -> Autorisations -> Réseau local.';

  @override
  String get tetherProxyWaitIpGuideHint => '<IP hotspot/Wi-Fi>';

  @override
  String get tetherWaitHotspotArmFailedTip =>
      'Impossible d’activer le mode attente du hotspot. Vérifiez les droits et réessayez.';

  @override
  String get tetherVpnNotReadyTip =>
      'Le VPN démarre encore ou est en veille. Terminez la connexion avant d’activer Proxy LAN.';

  @override
  String get adbPairedReconnectStatus => 'Associé · Prêt à se reconnecter';

  @override
  String get tetherGuideAdbPairedDesc =>
      'ADB est associé et se reconnectera automatiquement au partage du hotspot ou touchez pour gérer.';

  @override
  String get aboutForkEdition => 'Fork Vietnamien';

  @override
  String get aboutPortalTitle => 'Portail de téléchargement';

  @override
  String get aboutReleasesTitle => 'Versions et journal';

  @override
  String get aboutReportIssueTitle => 'Signaler un problème';

  @override
  String get aboutCopyDiagnostics => 'Copier le diagnostic';

  @override
  String get aboutSystemSection => 'Build et environnement';

  @override
  String get aboutVersionBuild => 'Version et build';

  @override
  String get aboutPlatformArch => 'Plateforme et architecture';

  @override
  String get aboutCoreEngine => 'Moteur du noyau';

  @override
  String get aboutReleaseVerify => 'Vérification des versions';

  @override
  String get aboutOtaIntegrity => 'Vérifié par SHA-256 et TLS';

  @override
  String get aboutCoreConnected => 'Actif';

  @override
  String get aboutCoreConnecting => 'Démarrage';

  @override
  String get aboutCoreIdle => 'En veille';

  @override
  String get aboutCoreSeparate => 'Processus séparé';

  @override
  String get aboutCoreEmbedded => 'JNI intégré';

  @override
  String get aboutInstallSetup => 'Installateur';

  @override
  String get aboutInstallPortable => 'Portable';

  @override
  String get aboutInstallApk => 'APK Android';

  @override
  String get aboutInstallBundle => 'Paquet d\'application';

  @override
  String get aboutMaintainerRole =>
      'Mainteneur du fork, Smart Hub et versions multiplateformes';

  @override
  String get aboutUpstreamRole =>
      'Projet FlClash d\'origine, noyau Concord et Prism UI';

  @override
  String get aboutTapToCopyHint => 'Appuyer pour copier';

  @override
  String get aboutOpenDeveloperMode => 'Ouvrir le mode développeur';

  @override
  String get aboutFooterNote =>
      'Open-source sous GNU GPL-3.0 · Gratuit et sans publicité';

  @override
  String get aboutQuickPortal => 'Portail';

  @override
  String get aboutQuickChangelog => 'Journal';

  @override
  String get aboutQuickCopy => 'Copier';

  @override
  String get subQrTitle => 'Carte QR d\'abonnement';

  @override
  String get subQrSubtitle =>
      'Enregistrer une carte QR avec le nom de l\'abonnement';

  @override
  String get subQrBadge => 'ABONNEMENT';

  @override
  String get subQrThemeLight => 'Clair';

  @override
  String get subQrThemeDark => 'Sombre';

  @override
  String get subQrThemeAccent => 'Accent';

  @override
  String get subQrShowHost => 'Afficher l\'hôte';

  @override
  String get subQrShowPlan => 'Afficher forfait et expiration';

  @override
  String get subQrEmbedName => 'Inclure le nom dans le QR';

  @override
  String get subQrEditName => 'Modifier le nom';

  @override
  String get subQrSaveImage => 'Enregistrer l\'image QR';

  @override
  String get subQrSaveFile => 'Enregistrer en fichier';

  @override
  String subQrSavedGallery(String location) {
    return 'Carte QR enregistrée dans la galerie ($location)';
  }

  @override
  String get subQrSavedFile => 'Image de la carte QR enregistrée';

  @override
  String get subQrSaveFailed => 'Impossible d\'enregistrer l\'image QR';

  @override
  String get subQrScanHint =>
      'Scannez avec FlClash ou une app Clash pour importer';

  @override
  String get subQrScanHintNamed => 'URI Clash · Inclut le nom';

  @override
  String get subQrTrafficLabel => 'Données';

  @override
  String get subQrExpireLabel => 'Expiration';

  @override
  String get subQrUnlimited => 'Illimité';

  @override
  String get subQrNameHint => 'Nom affiché sur la carte';
}
