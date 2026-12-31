// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get rule => 'ルール';

  @override
  String get rules => 'ルール';

  @override
  String get global => 'グローバル';

  @override
  String get direct => 'ダイレクト';

  @override
  String get dashboard => 'ダッシュボード';

  @override
  String get proxies => 'プロキシ';

  @override
  String get profile => 'プロファイル';

  @override
  String get profiles => 'プロファイル';

  @override
  String get tools => 'ツール';

  @override
  String get logs => 'ログ';

  @override
  String get resources => 'リソース';

  @override
  String get usageDay => '日';

  @override
  String get usageWeek => '週';

  @override
  String get usageMonth => '月';

  @override
  String get usageToday => '今日';

  @override
  String get usageYesterday => '昨日';

  @override
  String get usageThisWeek => '今週';

  @override
  String get usageLastWeek => '先週';

  @override
  String get usageThisMonth => '今月';

  @override
  String get usageLastMonth => '先月';

  @override
  String get usagePrevious => '前へ';

  @override
  String get usageNext => '次へ';

  @override
  String get usageProxy => 'プロキシ';

  @override
  String get usageApps => 'アプリ';

  @override
  String get usageDomains => 'ドメイン';

  @override
  String get usageNodes => 'ノード';

  @override
  String usageAllDay(Object period) {
    return '$periodの終日';
  }

  @override
  String usageProxyShare(Object percent) {
    return 'プロキシ $percent%';
  }

  @override
  String usageLargestShown(Object count) {
    return '使用量の多い上位 $count 件のみ表示';
  }

  @override
  String get usageAllApps => 'すべてのアプリ';

  @override
  String get usageAllDomains => 'すべてのドメイン';

  @override
  String get usageAllNodes => 'すべてのノード';

  @override
  String get usageAppDetail => 'アプリの詳細';

  @override
  String get usageDomainDetail => 'ドメインの詳細';

  @override
  String get usageNodeDetail => 'ノードの詳細';

  @override
  String get usageHosts => 'ホスト名';

  @override
  String usageShare(Object percent) {
    return '全体の $percent%';
  }

  @override
  String get usageOff => '通信量の統計はオフです';

  @override
  String get usageOffNotice => '今後の通信量は記録されません';

  @override
  String get usageOffDesc => 'オンにするとアプリ、ドメイン、ノードごとの使用量を記録します。データはこの端末にのみ保存されます';

  @override
  String get usageNotRecording => '新しい通信は記録しません';

  @override
  String get usageNoTraffic => '通信はまだありません';

  @override
  String get usageTodayNarrow => '今';

  @override
  String get trafficUsage => 'トラフィック統計';

  @override
  String get networkSpeed => 'ネットワーク速度';

  @override
  String get outboundMode => 'アウトバウンドモード';

  @override
  String get noProfileDirect => 'プロファイル未使用、すべて直接接続';

  @override
  String get serviceStatus => 'サービスの状態';

  @override
  String get serviceRestricted => 'アクセス制限';

  @override
  String get serviceAvailable => '利用可能';

  @override
  String get serviceUnavailable => '利用不可';

  @override
  String get serviceFailed => '検出に失敗しました';

  @override
  String get serviceDisallowedIsp => '許可されていない ISP';

  @override
  String get serviceBlocked => 'ブロック済み';

  @override
  String get serviceUnsupportedRegion => '対象外の地域';

  @override
  String get serviceOriginalsOnly => 'オリジナル作品のみ';

  @override
  String get serviceComingSoon => '近日提供予定';

  @override
  String get servicePending => '未検査';

  @override
  String get serviceManage => 'サービスを管理';

  @override
  String get serviceCheckAll => 'すべて検査';

  @override
  String get upload => 'アップロード';

  @override
  String get download => 'ダウンロード';

  @override
  String get usedTraffic => '使用済みトラフィック';

  @override
  String get totalTraffic => '合計トラフィック';

  @override
  String get expireTime => '有効期限';

  @override
  String get nullProfileDesc => 'プロファイルを追加して始めましょう';

  @override
  String get settings => '設定';

  @override
  String get language => '言語';

  @override
  String get defaultText => 'デフォルト';

  @override
  String get more => 'その他';

  @override
  String get other => 'その他';

  @override
  String get about => 'アプリについて';

  @override
  String get en => '英語';

  @override
  String get es => 'スペイン語';

  @override
  String get fr => 'フランス語';

  @override
  String get ja => '日本語';

  @override
  String get ko => '韓国語';

  @override
  String get ru => 'ロシア語';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => '簡体字中国語';

  @override
  String get theme => 'テーマ';

  @override
  String get extend => '拡張';

  @override
  String get runtimeConfig => 'ランタイム設定';

  @override
  String get allowLan => 'LANプロキシ';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN は管理者モードでのみ有効です。';

  @override
  String get minimizeOnExit => '終了時に最小化';

  @override
  String get autoLaunch => '自動起動';

  @override
  String get silentLaunch => 'サイレント起動';

  @override
  String get autoRun => '自動実行';

  @override
  String get autoRunDesc => '自動実行はアプリを開いたときにプロキシを開始します。';

  @override
  String get logcat => 'ログキャプチャ';

  @override
  String get logcatDesc => 'ログキャプチャを無効にすると、ログの入り口が非表示になります。';

  @override
  String get autoCheckUpdate => '更新の自動チェック';

  @override
  String get updateChannel => 'アップデートチャンネル';

  @override
  String get updateChannelStable => '安定版';

  @override
  String get updateChannelPre => 'プレリリース版';

  @override
  String get checkCertificate => 'TLS証明書を検証';

  @override
  String get checkCertificateDesc =>
      'TLS 証明書の検証を無効にすると、サブスクリプションとバックアップが中間者攻撃にさらされます。';

  @override
  String get accessControl => 'アクセス制御';

  @override
  String get edit => '編集';

  @override
  String get confirm => 'OK';

  @override
  String get update => '更新';

  @override
  String get add => '追加';

  @override
  String get save => '保存';

  @override
  String get delete => '削除';

  @override
  String get seconds => '秒';

  @override
  String get qrcode => 'QRコード';

  @override
  String get qrcodeDesc => 'QRコードをスキャンしてプロファイルを取得します';

  @override
  String get url => 'URL';

  @override
  String get link => 'リンク';

  @override
  String get file => 'ファイル';

  @override
  String get name => '名前';

  @override
  String get profileNameNullValidationDesc => 'プロファイル名を入力してください';

  @override
  String get rename => '名前を変更';

  @override
  String get profileUrlNullValidationDesc => 'プロファイルのURLを入力してください';

  @override
  String get profileUrlInvalidValidationDesc => '有効なプロファイルURLを入力してください';

  @override
  String get autoUpdate => '自動更新';

  @override
  String get autoUpdateInterval => '自動更新間隔';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc => '自動更新間隔を入力してください';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc => '有効な間隔を入力してください';

  @override
  String get themeMode => 'テーマモード';

  @override
  String get themeColor => 'テーマカラー';

  @override
  String get preview => 'プレビュー';

  @override
  String get auto => '自動';

  @override
  String get light => 'ライト';

  @override
  String get dark => 'ダーク';

  @override
  String get importFromLink => 'リンクからインポート';

  @override
  String get sendFromPhone => 'スマートフォンから送信';

  @override
  String get sendFromPhoneTip =>
      'スマートフォンのカメラでコードをスキャンし、開いたページにリンクを貼り付けてください。両方のデバイスを同じネットワークに接続する必要があります。';

  @override
  String get sendFromPhoneNoNetwork => 'このデバイスはローカルネットワークに接続されていません';

  @override
  String get sendFromPhonePermissionDenied =>
      'スマートフォンからリンクを受け取るには、FlClash がローカルネットワークにアクセスするための「付近のデバイス」権限が必要です。アプリの設定でオンにしてください。';

  @override
  String get sendFromPhonePageTitle => 'FlClash にリンクを送信';

  @override
  String get sendFromPhonePageHint => 'サブスクリプションリンクまたはプロキシ共有リンク';

  @override
  String get send => '送信';

  @override
  String get sendFromPhonePageSent => '送信しました。もう一方のデバイスでインポートを確認してください。';

  @override
  String get sendFromPhoneConfirmTitle => 'スマートフォンから届いたリンクをインポートしますか？';

  @override
  String get shareQrcodeTip => '別のデバイスの FlClash でスキャンすると、このプロファイルをインポートできます。';

  @override
  String get qrcodeTooLongTip => 'このリンクは長すぎて QR コードにできません。「リンクをコピー」を使ってください。';

  @override
  String get submit => '送信';

  @override
  String createProfileFromUrlTip(Object url) {
    return '$url からプロファイルを作成しますか？';
  }

  @override
  String get create => '作成';

  @override
  String get pleaseUploadValidQrcode => '有効なQRコードをアップロードしてください';

  @override
  String get blacklistMode => 'ブラックリストモード';

  @override
  String get whitelistMode => 'ホワイトリストモード';

  @override
  String get selectAll => 'すべて選択';

  @override
  String get cancelSelectAll => 'すべて選択解除';

  @override
  String get appAccessControl => 'アプリアクセス制御';

  @override
  String get accessControlAllowDesc => '選択したアプリのみVPNを経由します';

  @override
  String get accessControlNotAllowDesc => '選択したアプリはVPNから除外されます';

  @override
  String get accessControlDisabledDesc => 'アプリアクセス制御は無効です';

  @override
  String accessControlSelectedCount(num count) {
    return '$count 件選択済み';
  }

  @override
  String get port => 'ポート';

  @override
  String get logLevel => 'ログレベル';

  @override
  String get show => '表示';

  @override
  String get exit => '終了';

  @override
  String get systemProxy => 'システムプロキシ';

  @override
  String get safeMode => 'セーフモード';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName（セーフモード）';
  }

  @override
  String get project => 'プロジェクト';

  @override
  String get core => 'コア';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => 'タブアニメーション';

  @override
  String get desc =>
      'Concord コアベースのマルチプラットフォーム対応プロキシクライアント。シンプルで使いやすく、オープンソースで広告もありません。';

  @override
  String get startVpn => 'VPNを起動しています…';

  @override
  String get stopVpn => 'VPNを停止しています…';

  @override
  String get compatible => '互換モード';

  @override
  String get notSelectedTip => '現在のプロキシグループは選択できません';

  @override
  String get changeProxyFailedTip => 'プロキシの切り替えに失敗したため、前回の選択に戻しました';

  @override
  String get databaseWriteFailedTip => '変更の保存に失敗したため、元に戻しました';

  @override
  String get tip => 'ヒント';

  @override
  String get account => 'アカウント';

  @override
  String get backup => 'バックアップ';

  @override
  String get backupSuccess => 'バックアップが完了しました';

  @override
  String get noInfo => '情報がありません';

  @override
  String get pleaseBindWebDAV => 'WebDAVを連携してください';

  @override
  String get bind => '連携';

  @override
  String get connectivity => '接続状態：';

  @override
  String get webDAVConfiguration => 'WebDAV設定';

  @override
  String get address => 'アドレス';

  @override
  String get addressTip => '有効なWebDAVアドレスを入力してください';

  @override
  String get password => 'パスワード';

  @override
  String get authentication => '認証';

  @override
  String get authenticationSystemProxyDesc => '認証が有効な間、システムプロキシは適用されません。';

  @override
  String get checkUpdate => '更新を確認';

  @override
  String get discoverNewVersion => '新しいバージョンが見つかりました';

  @override
  String get checkUpdateError => 'すでに最新バージョンです';

  @override
  String get goDownload => 'ダウンロードへ';

  @override
  String get unknown => '不明';

  @override
  String get country => '地域';

  @override
  String get search => '検索';

  @override
  String get allowBypass => 'アプリによるVPNバイパスを許可';

  @override
  String get externalController => '外部コントローラー';

  @override
  String get externalControllerDesc => '外部コントローラーはポート 9090 で待ち受けます。';

  @override
  String get externalControllerSecret => '外部コントローラーのシークレット';

  @override
  String get externalControllerCors => 'クロスオリジンアクセスを許可';

  @override
  String get externalControllerCorsDesc => 'Web パネルが他のサイトから接続できるようにします。';

  @override
  String get ipv6Desc => 'IPv6 トラフィックは IPv6 が有効なときだけ受信します。';

  @override
  String get app => 'アプリ';

  @override
  String get general => '一般';

  @override
  String get startupAndBackground => '起動とバックグラウンド';

  @override
  String get logsAndDiagnostics => 'ログと診断';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => '統一遅延';

  @override
  String get tcpConcurrent => 'TCP同時接続';

  @override
  String get requests => 'リクエスト';

  @override
  String get recentRequests => '最近のリクエスト';

  @override
  String get alwaysFindProcess => '常にプロセスを検出';

  @override
  String get init => '初期化';

  @override
  String get infiniteTime => '無期限';

  @override
  String get connections => '接続';

  @override
  String get liveConnections => 'リアルタイム接続';

  @override
  String get speed => '速度';

  @override
  String get closeActiveConnections => 'アクティブな接続をすべて閉じる';

  @override
  String closeActiveConnectionsTip(int count) {
    return 'アクティブな接続 $count 件をすべて閉じますか？使用中のアプリは自動で再接続しますが、進行中のダウンロードや通話は途切れることがあります。';
  }

  @override
  String get connectionsAll => 'すべて';

  @override
  String get connectionsActive => 'アクティブ';

  @override
  String get connectionsFailed => '失敗';

  @override
  String get connectionsDecrypted => '復号済み';

  @override
  String get connectionRuleGlobal => 'グローバルモード';

  @override
  String get connectionRuleNone => 'ルールなし';

  @override
  String get failureRefused => '拒否されました';

  @override
  String get failureUnreachable => '到達不能';

  @override
  String get failureDns => 'DNS 解決に失敗';

  @override
  String get dnsNoSuchDomain => 'ドメインが存在しません';

  @override
  String get dnsServerFailure => 'アップストリームのエラー';

  @override
  String get dnsRefused => 'アップストリームが拒否しました';

  @override
  String get dnsTimedOut => 'クエリがタイムアウトしました';

  @override
  String get dnsBlockedByRule => 'ルールでブロックされました';

  @override
  String get failureHandshake => 'ハンドシェイクに失敗';

  @override
  String get failureOther => 'その他のエラー';

  @override
  String get connectionClosed => '終了済み';

  @override
  String get timeline => 'タイムライン';

  @override
  String get connectionInfo => '情報';

  @override
  String get decryption => '復号';

  @override
  String connectionRuleIndex(Object number) {
    return '$number 番目';
  }

  @override
  String get handshake => 'ハンドシェイク';

  @override
  String get now => '現在';

  @override
  String get mitmCertificateRefused => 'クライアントが証明書を拒否';

  @override
  String get connectionEndLocal => 'ローカル側で終了';

  @override
  String get connectionEndRemote => '相手側で終了';

  @override
  String get connectionEndFinished => '完了';

  @override
  String get connectionEndReset => 'リセット';

  @override
  String get connectionEndCore => 'コアが終了';

  @override
  String get fakeIpMapping => 'fake-ip マッピング';

  @override
  String get dnsFromHosts => 'hosts から';

  @override
  String get condition => '条件';

  @override
  String get addCondition => '条件を追加';

  @override
  String get conditionField => 'フィールド';

  @override
  String get conditionContains => '含む';

  @override
  String get conditionEquals => '等しい';

  @override
  String get conditionTip =>
      '同じフィールドの条件はいずれか一つ、異なるフィールドの条件はすべてに一致します。検索欄でも同じ書き方が使えます（例：host:github.com -app:chrome）。';

  @override
  String get conditionNotContains => '含まない';

  @override
  String get conditionNotEquals => '等しくない';

  @override
  String get editCondition => '条件を編集';

  @override
  String conditionValuesIn(String field) {
    return '現在の接続の$field';
  }

  @override
  String conditionShows(String count) {
    return '$count 件の接続に絞り込みます';
  }

  @override
  String get conditionRows => '同じ行はいずれか、各行はすべて一致';

  @override
  String get clearAll => 'すべてクリア';

  @override
  String get conditionOr => 'または';

  @override
  String get selectConnection => '接続を選択';

  @override
  String get selectConnectionHint => 'タイムライン、HTTP リクエスト、接続情報がここに表示されます';

  @override
  String get selectDnsQuery => 'クエリを選択';

  @override
  String get selectDnsQueryHint => '応答、アップストリーム、関連する接続がここに表示されます';

  @override
  String get relatedConnections => '関連する接続';

  @override
  String get upstream => 'アップストリーム';

  @override
  String get dnsQueryFields => 'クエリ';

  @override
  String dnsQueryAskedBy(String initiator) {
    return '$initiatorから問い合わせ';
  }

  @override
  String get dnsConditionTip => '同じフィールドの条件はいずれか一つ、異なるフィールドの条件はすべてに一致します。';

  @override
  String dnsConditionValuesIn(String field) {
    return '現在のクエリの$field';
  }

  @override
  String dnsConditionShows(String count) {
    return '$count 件のクエリに絞り込みます';
  }

  @override
  String get connectionPath => '経路';

  @override
  String get processPath => 'プロセスのパス';

  @override
  String get proxyNode => 'ノード';

  @override
  String get closingTime => '終了時刻';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'このアプリのみ表示';

  @override
  String get onlyThisDomain => 'このドメインのみ表示';

  @override
  String get hideThisHost => 'このホストを非表示';

  @override
  String get copySummary => '概要をコピー';

  @override
  String get copyDomain => 'ドメインをコピー';

  @override
  String get copyAnswers => '応答をコピー';

  @override
  String get viewHttp => 'HTTP を表示';

  @override
  String get inbound => 'インバウンド';

  @override
  String get intranetIP => 'イントラネットIP';

  @override
  String get view => '表示';

  @override
  String get cut => '切り取り';

  @override
  String get copy => 'コピー';

  @override
  String get clipboardWriteFailed => 'クリップボードにコピーできませんでした。選択範囲が大きすぎる可能性があります';

  @override
  String get paste => '貼り付け';

  @override
  String get testUrl => 'テストURL';

  @override
  String get delayTestTimeout => '遅延テストのタイムアウト';

  @override
  String get sync => '同期';

  @override
  String get exclude => '最近のタスクから隠す';

  @override
  String get compact => 'コンパクト';

  @override
  String get tab => 'タブ';

  @override
  String get list => 'リスト';

  @override
  String get delay => '遅延';

  @override
  String get style => 'スタイル';

  @override
  String get size => 'サイズ';

  @override
  String get sort => '並べ替え';

  @override
  String get columns => '列数';

  @override
  String get proxyGroup => 'プロキシグループ';

  @override
  String get go => '開く';

  @override
  String get externalLink => '外部リンク';

  @override
  String get otherContributors => 'その他の貢献者';

  @override
  String get appIconDesign => 'アプリアイコンのデザイン';

  @override
  String get autoCloseConnections => '接続を自動的に閉じる';

  @override
  String get onlyStatisticsProxy => 'プロキシトラフィックのみ集計';

  @override
  String get showNotificationStopAction => '通知に停止ボタンを表示';

  @override
  String get pureBlackMode => 'ピュアブラックモード';

  @override
  String get sidebar => 'サイドバー';

  @override
  String get backgroundBlur => '背景のぼかし';

  @override
  String get liquidGlass => 'リキッドグラス';

  @override
  String get keepAliveIntervalDesc => 'TCPキープアライブ間隔';

  @override
  String get entries => ' 件';

  @override
  String get local => 'ローカル';

  @override
  String get remote => 'リモート';

  @override
  String get mode => 'モード';

  @override
  String get time => '時刻';

  @override
  String get source => 'ソース';

  @override
  String get action => 'アクション';

  @override
  String get intelligentSelected => 'スマート選択';

  @override
  String get clipboardImport => 'クリップボードからインポート';

  @override
  String get clipboardNoPackageNames => 'クリップボードに有効なパッケージ名がありません';

  @override
  String get clipboardExport => 'クリップボードへエクスポート';

  @override
  String get layout => 'レイアウト';

  @override
  String get tight => 'コンパクト';

  @override
  String get standard => '標準';

  @override
  String get ultra => '最高';

  @override
  String get loose => 'ゆったり';

  @override
  String get profilesSort => 'プロファイルの並べ替え';

  @override
  String get start => '開始';

  @override
  String get runTime => '稼働時間';

  @override
  String get stop => '停止';

  @override
  String get key => 'キー';

  @override
  String get value => '値';

  @override
  String get options => 'オプション';

  @override
  String get enabled => '有効';

  @override
  String get disabled => '無効';

  @override
  String get loopback => 'UWP ループバック解除';

  @override
  String get providers => '外部リソース';

  @override
  String get proxyProviders => 'プロキシプロバイダー';

  @override
  String get ruleProviders => 'ルールプロバイダー';

  @override
  String get providerUrlTip => 'リモートリソースのみ対応しています';

  @override
  String get ruleSetEmptyTip => 'ルールセットに使用できるエントリがありません';

  @override
  String get ruleSetMixedTip => 'ルールセットにドメインと IP 範囲が混在しているため、種類を判別できません';

  @override
  String get ruleSetInvalidTip => 'この mrs ファイルを読み込めません';

  @override
  String get subscriptionInfo => 'サブスクリプション情報';

  @override
  String get server => 'サーバー';

  @override
  String get ntpInterval => '同期間隔（分）';

  @override
  String get dialerProxy => 'ダイヤラープロキシ';

  @override
  String get writeToSystem => 'システムに書き込む';

  @override
  String get writeToSystemDesc => 'システムに書き込むは Android では無効です。';

  @override
  String get sniffer => 'スニッファー';

  @override
  String get overrideDestination => '宛先を上書き';

  @override
  String get forceDnsMapping => 'DNSマッピングを強制';

  @override
  String get parsePureIp => '純粋なIPを解析';

  @override
  String get forceDomain => '強制するドメイン';

  @override
  String get forceDomainDesc => '強制するドメインもスニッフィングします。ドメインを持つその他の接続は対象外です。';

  @override
  String get skipDomain => 'スキップするドメイン';

  @override
  String get skipSrcAddress => 'スキップする送信元アドレス';

  @override
  String get skipDstAddress => 'スキップする宛先アドレス';

  @override
  String get sniffProtocols => 'プロトコル';

  @override
  String get ports => 'ポート';

  @override
  String get overrideEntries => '上書き項目';

  @override
  String get addOverrideEntry => '上書き項目を追加';

  @override
  String get dnsOverrideDesc => '追加した項目は URL・ファイルプロファイルの DNS を上書きします。';

  @override
  String get settingEntries => '設定項目';

  @override
  String get addSettingEntry => '設定項目を追加';

  @override
  String get profileSettingsDesc => 'このプロファイルにのみ適用されます。追加していない項目はデフォルト値を使用します。';

  @override
  String get healthCheck => 'ヘルスチェック';

  @override
  String get discardChanges => '変更を破棄しますか？';

  @override
  String get quickEdit => 'クイック編集';

  @override
  String get status => '状態';

  @override
  String get statusDesc => 'DNS を無効にすると、システム DNS を使用します。';

  @override
  String get respectRules => 'ルールに従う';

  @override
  String get respectRulesDesc => 'ルールに従うには Proxy Server Nameserver の設定が必要です。';

  @override
  String get dnsMode => 'DNSモード';

  @override
  String get fakeipRange => 'Fake-IP範囲';

  @override
  String get fakeipFilter => 'Fake-IPフィルター';

  @override
  String get useHosts => 'Hostsを使用';

  @override
  String get useSystemHosts => 'システムのHostsを使用';

  @override
  String get fallbackFilter => 'フォールバックフィルター';

  @override
  String get domain => 'ドメイン';

  @override
  String get listenRoutingMark => 'リッスンのルーティングマーク';

  @override
  String get listenRoutingMarkDesc => 'リッスンのルーティングマークは Linux でのみ有効です。';

  @override
  String get ipv6Timeout => 'IPv6タイムアウト（ms）';

  @override
  String get cacheAlgorithm => 'キャッシュアルゴリズム';

  @override
  String get cacheMaxSize => 'キャッシュサイズ';

  @override
  String get fakeipRange6 => 'Fake-IP範囲（IPv6）';

  @override
  String get fakeipFilterMode => 'Fake-IPフィルターモード';

  @override
  String get fakeipTtl => 'Fake-IP TTL';

  @override
  String get reset => 'リセット';

  @override
  String get actionView => '表示/非表示';

  @override
  String get actionStart => '開始/停止';

  @override
  String get actionMode => 'モード切替';

  @override
  String get actionProxy => 'システムプロキシ';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'ルールモード';

  @override
  String get actionGlobalMode => 'グローバルモード';

  @override
  String get actionDirectMode => 'ダイレクトモード';

  @override
  String get actionDelayTest => 'すべての遅延をテスト';

  @override
  String get actionUpdateProfiles => 'プロファイルを更新';

  @override
  String get disclaimer => '免責事項';

  @override
  String get disclaimerDesc =>
      'FlClash（以下「本ソフトウェア」）を使用する前に、本声明をよくお読みのうえ十分に理解してください。「同意する」をタップすると、以下の内容を読み理解したことになります。続行しない場合は「終了」をタップしてください。';

  @override
  String get disclaimerSoftwareTitle => 'ソフトウェアの性質';

  @override
  String get disclaimerSoftwareContent =>
      '本ソフトウェアは Concord コアをベースとしたオープンソースのネットワークプロキシクライアントであり、設定管理、ルールによる振り分け、トラフィック転送などのローカルツール機能のみを提供します。';

  @override
  String get disclaimerNoServiceStatement =>
      '本ソフトウェア自体は、プロキシサーバー、ノード、サブスクリプション、ネットワーク接続サービスを一切提供しておらず、それらのサービス提供者と提携、代理、保証の関係はありません。';

  @override
  String get disclaimerUsageTitle => '使用について';

  @override
  String get disclaimerUsageContent =>
      '有料配布、抱き合わせ販売、商用サービスの一部としての利用など、本ソフトウェアを用いて誰かが行う商業活動は本ソフトウェアの開発者とは無関係であり、開発者はそれを推奨、支援、保証しません。\n\nお住まいの国または地域の法令はご自身で遵守してください。本ソフトウェアの違法な使用により生じた結果はご自身の責任となります。';

  @override
  String get disclaimerResponsibilityTitle => '利用者の責任';

  @override
  String get disclaimerResponsibilityContent =>
      'お住まいの国または地域で本ソフトウェアの使用が合法であることはご自身で確認する必要があり、本ソフトウェアを使用したすべての行為とその結果について、ご自身が単独で法的責任を負います。\n\nインポートするサブスクリプション、ノード、設定はご自身の判断で選択したものです。その出所の適法性、内容の安全性、サービスの安定性については、利用者と各提供者の間で解決してください。';

  @override
  String get disclaimerThirdPartyTitle => 'サードパーティのコンテンツ';

  @override
  String get disclaimerThirdPartyContent =>
      'サブスクリプションリンク、設定ファイル、ルールセット、スクリプト、外部リソース、外部リンクはすべて第三者が提供するものであり、開発者はその適法性、正確性、安全性、可用性を審査または保証することはできず、また行いません。\n\nサードパーティのコンテンツの使用に起因する情報漏えい、財産上の損失、アカウント停止その他の損失は、利用者と第三者の間で解決するものとし、開発者は一切責任を負いません。';

  @override
  String get disclaimerWarrantyTitle => '無保証';

  @override
  String get disclaimerWarrantyContent =>
      '本ソフトウェアは「現状のまま」かつ「提供可能な範囲で」提供され、商品性、特定目的への適合性、非侵害、継続的な可用性、エラーやセキュリティ上の脆弱性がないことの保証を含め、明示または黙示を問わずいかなる保証も伴いません。\n\n開発者は、本ソフトウェアが利用者の要件を満たすこと、また中断やエラーなく動作することを保証しません。';

  @override
  String get disclaimerLiabilityTitle => '責任の制限';

  @override
  String get disclaimerLiabilityContent =>
      '適用法で認められる最大限の範囲において、開発者およびすべての貢献者は、本ソフトウェアの使用または使用不能に起因する直接的、間接的、偶発的、特別、懲罰的または結果的な損害（データの消失、機器の損傷、ネットワーク障害、業務の中断、逸失利益、およびそれに起因する法的紛争を含むがこれらに限らない）について、その可能性を知らされていた場合であっても、一切責任を負いません。';

  @override
  String get disclaimerPrivacyTitle => 'データ収集とプライバシー';

  @override
  String get disclaimerPrivacyContent =>
      '本ソフトウェアは、サブスクリプション URL、ノード情報、設定内容、閲覧したウェブサイト、接続記録、通信内容、ログを収集またはアップロードしません。これらのデータは端末内にのみ保存され、開発者がアクセスすることはできません。\n\n本ソフトウェアが外部ネットワークにアクセスするのは、プロファイル更新時に指定されたサブスクリプション URL へアクセスする場合や、アップデート確認時に GitHub へアクセスする場合など、該当する機能を使用したときのみです。\n\n本ソフトウェアには、どのプラットフォームでも統計やクラッシュレポートのサービスは一切組み込まれていません。';

  @override
  String get disclaimerLicenseTitle => 'オープンソースライセンス';

  @override
  String get disclaimerLicenseContent =>
      '本ソフトウェアは GPL-3.0 ライセンスのもとで公開されたオープンソースソフトウェアです。同ライセンスに従って実行、研究、改変、配布することができます。本ソフトウェアまたはその改変版を配布する場合は、同じく GPL-3.0 のもとでソースコードを提供し、元の著作権表示を保持する必要があります。\n\n本ソフトウェアに含まれるサードパーティコンポーネント（Concord コアを含む）は、それぞれのライセンスに従います。他者が改変または配布したバージョンにより生じた問題について、原作者は責任を負いません。';

  @override
  String get disclaimerChangesTitle => '本声明の変更';

  @override
  String get disclaimerChangesContent =>
      '本声明は今後のバージョンで改訂されることがあり、各バージョンに付属する内容が適用されます。';

  @override
  String get disclaimerAcceptTitle => 'オープンソースライセンスとの関係';

  @override
  String get disclaimerAcceptContent =>
      '本声明は本ソフトウェアの性質、リスク、責任を説明するものであり、GPL-3.0 に加わる追加条項ではなく、同ライセンスがあなたに与える実行、複製、改変、配布などのいかなる権利も制限しません。両者が異なる場合は GPL-3.0 が優先します。';

  @override
  String get disclaimerRestateTitle => '声明の復唱';

  @override
  String get disclaimerRestateTip =>
      '内容を理解したことを確認するため、以下の声明を下の入力欄に正確に入力してください：';

  @override
  String get disclaimerRestateHint => '上記の声明を入力';

  @override
  String get disclaimerRestateMismatch => '声明の内容と一致しません';

  @override
  String get disclaimerAcknowledgeTitle => '声明の確認';

  @override
  String get disclaimerAcknowledgeTip =>
      '内容を理解したことを確認するため、以下の声明を読み、下のチェックボックスをオンにしてください：';

  @override
  String get disclaimerAcknowledgeLabel => 'この声明を読み、理解しました';

  @override
  String get agree => '同意する';

  @override
  String get hotkeyManagement => 'ホットキー管理';

  @override
  String get hotkeyDesc =>
      'グローバルホットキーはウィンドウが非表示でも有効です。アクションをタップしてキーの組み合わせを記録します。';

  @override
  String get hotkeyNotSet => '未設定';

  @override
  String get pressKeyboard => 'キーの組み合わせを押してください';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return '$modifiers のいずれかを含めてください';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return '「$action」で使用中です。保存するとこちらに移動します。';
  }

  @override
  String get hotkeyUnavailable => '登録できませんでした。他のアプリが使用している可能性があります';

  @override
  String get remove => '削除';

  @override
  String get noNetwork => 'ネットワークがありません';

  @override
  String get exportLogs => 'ログをエクスポート';

  @override
  String get exportSuccess => 'エクスポートが完了しました';

  @override
  String get iconStyle => 'アイコンスタイル';

  @override
  String get iconStyleFilled => '背景あり';

  @override
  String get iconStylePlain => '背景なし';

  @override
  String get iconStyleHidden => '非表示';

  @override
  String get filter => 'フィルター';

  @override
  String get hideTimeoutProxies => 'タイムアウトしたプロキシを隠す';

  @override
  String get network => 'ネットワーク';

  @override
  String get bypassDomain => '除外ドメイン';

  @override
  String get pacMode => 'PACモード';

  @override
  String get pacScript => 'PACスクリプト';

  @override
  String get bypassDomainDesc => '除外ドメインはシステムプロキシが有効な場合のみ適用されます。';

  @override
  String get bypassLocalWindowsOnly => 'Windows のみ：ドットを含まないホスト名';

  @override
  String get resetTip => 'リセットしてもよろしいですか？';

  @override
  String get icon => 'アイコン';

  @override
  String get noData => 'データがありません';

  @override
  String get fontFamily => 'フォント';

  @override
  String get installedFonts => 'インストール済みのフォント';

  @override
  String get toggle => '切り替え';

  @override
  String get system => 'システム';

  @override
  String get routeAddress => 'ルートアドレス';

  @override
  String get interfaceNameMode => 'アウトバウンドインターフェース';

  @override
  String get interfaceNameModeClear => 'クリア';

  @override
  String get interfaceNameModeFollow => '設定に従う';

  @override
  String get interfaceNameModeCustom => 'カスタム';

  @override
  String get interfaceName => 'インターフェース名';

  @override
  String get copyEnvVar => '環境変数をコピー';

  @override
  String get memoryInfo => 'メモリ情報';

  @override
  String get total => '合計';

  @override
  String get releaseMemory => 'メモリを解放';

  @override
  String get memoryCoreHeapInuse => '使用中のヒープ';

  @override
  String get memoryCoreHeapIdle => '未使用のヒープ';

  @override
  String get memoryCoreStack => 'ゴルーチンスタック';

  @override
  String get memoryCoreRuntime => 'ランタイムのオーバーヘッド';

  @override
  String get memoryCoreNotRunning => 'コアは実行されていません';

  @override
  String get memoryAppResident => '常駐メモリ';

  @override
  String get memoryAppShared => 'アプリと共有';

  @override
  String get memoryEstimateDesc => 'プロセスの常駐メモリからの推定値で、システムの表示とは異なる場合があります。';

  @override
  String get memoryEstimateSharedDesc =>
      'コアはアプリと同じプロセスで動作します。コア分はランタイム統計から推定し、残りはアプリと共有メモリとして計上します。';

  @override
  String get memoryReleased => 'メモリを解放しました';

  @override
  String memoryReleasedSize(Object size) {
    return '$size を解放しました';
  }

  @override
  String get releaseMemoryFailed => 'メモリの解放に失敗しました';

  @override
  String get dialog => 'ダイアログ';

  @override
  String get cancel => 'キャンセル';

  @override
  String get fileIsUpdate => 'ファイルが変更されています。変更を保存しますか？';

  @override
  String get profileHasUpdate => 'プロファイルが変更されています。自動更新を無効にしますか？';

  @override
  String get hasCacheChange => '変更をキャッシュしますか？';

  @override
  String get copySuccess => 'コピーしました';

  @override
  String get copyLink => 'リンクをコピー';

  @override
  String get exportFile => 'ファイルをエクスポート';

  @override
  String get cacheCorrupt => 'キャッシュが破損しています。クリアしますか？';

  @override
  String get detectionTip => 'サードパーティAPIに依存しているため、参考値です';

  @override
  String get listen => 'リッスン';

  @override
  String get undo => '元に戻す';

  @override
  String get redo => 'やり直す';

  @override
  String get lineWrap => '折り返し';

  @override
  String get none => 'なし';

  @override
  String get advancedConfig => '詳細設定';

  @override
  String get addRule => 'ルールを追加';

  @override
  String get content => '内容';

  @override
  String get ruleTarget => 'ルールターゲット';

  @override
  String get exitDefault => 'デフォルト';

  @override
  String get customExit => 'カスタム出口';

  @override
  String get inputExitName => '出口名を入力してください';

  @override
  String get scriptFailed => 'スクリプトの実行に失敗しました';

  @override
  String get noResolve => 'IPを解決しない';

  @override
  String get saveChanges => '変更を保存しますか？';

  @override
  String get applyNow => '今すぐ適用';

  @override
  String get applied => '適用しました';

  @override
  String get cannotSave => '保存できません';

  @override
  String get navigationBarStyle => 'ボトムバー';

  @override
  String get floating => 'フローティング';

  @override
  String get docked => '固定';

  @override
  String get slide => 'スライド';

  @override
  String get fade => 'フェード';

  @override
  String get pureBlack => 'ピュアブラック';

  @override
  String get customColor => 'カスタムカラー';

  @override
  String get colorStyle => '配色スタイル';

  @override
  String get grid => 'グリッド';

  @override
  String get spectrum => 'スペクトル';

  @override
  String get sliders => 'スライダ';

  @override
  String get hue => '色相';

  @override
  String get saturation => '彩度';

  @override
  String get brightness => '明度';

  @override
  String get hex => '16進数';

  @override
  String get monochromeScheme => 'モノクローム';

  @override
  String get vividStyle => 'ビビッド';

  @override
  String get tintedStyle => 'ティント';

  @override
  String get softStyle => 'ソフト';

  @override
  String get developerMode => '開発者モード';

  @override
  String get developerModeEnableTip => '開発者モードが有効になりました。';

  @override
  String get messageTest => 'メッセージテスト';

  @override
  String get messageTestTip => 'これはメッセージです。';

  @override
  String get crashTest => 'クラッシュテスト';

  @override
  String get crashDetected => 'クラッシュを検出しました';

  @override
  String crashDetectedTip(Object name) {
    return 'アプリの起動が2回連続で完了しませんでした。クラッシュループを断ち切るため、プロファイル $name の選択を解除し、今回の自動セットアップをスキップしました。いつでも選択し直せます。';
  }

  @override
  String get launchInterrupted => '起動が完了しませんでした';

  @override
  String get launchInterruptedTip =>
      '前回、アプリは起動中に予期せず終了しました。今回の自動セットアップはスキップしました。手動で起動して再試行できます。';

  @override
  String get clearData => 'データを消去';

  @override
  String get textScale => 'テキストの拡大縮小';

  @override
  String get textScalePreview => 'アプリ内の文字はこの大きさで表示されます';

  @override
  String get followSystem => 'システムに従う';

  @override
  String get internet => 'インターネット';

  @override
  String get systemApp => 'システムアプリ';

  @override
  String get noNetworkApp => 'ネットワーク不使用アプリ';

  @override
  String get restoreStrategy => '復元方式';

  @override
  String get restoreStrategyOverride => '上書き';

  @override
  String get restoreStrategyCompatible => '互換';

  @override
  String get logsTest => 'ログテスト';

  @override
  String emptyTip(Object label) {
    return '$labelは空にできません';
  }

  @override
  String urlTip(Object label) {
    return '$labelはURLである必要があります';
  }

  @override
  String get invalidLinkTip => 'サブスクリプションリンクまたはプロキシの共有リンクではありません';

  @override
  String numberTip(Object label) {
    return '$labelは数値である必要があります';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$labelは$minから$maxの範囲で指定してください';
  }

  @override
  String get interval => '間隔';

  @override
  String existsTip(Object label) {
    return '$labelはすでに存在します';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$labelは最大$max文字です';
  }

  @override
  String get singleImport => '個別インポート';

  @override
  String get batchImport => '一括インポート';

  @override
  String get batchUrlInputTip => '1行に1つのURLを入力してください';

  @override
  String get batchLinkInputTip => '1行に1つのリンクを入力してください';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '$count件を追加、$skipped件は既存のためスキップ';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return '$line行目：$message';
  }

  @override
  String singleValueTip(Object label) {
    return '$labelは1項目のみ指定できます';
  }

  @override
  String deleteTip(Object label) {
    return 'この$labelを削除してもよろしいですか？';
  }

  @override
  String deleteMultipTip(Object label) {
    return '選択した$labelを削除してもよろしいですか？';
  }

  @override
  String nullTip(Object label) {
    return '$labelはまだありません';
  }

  @override
  String get script => 'スクリプト';

  @override
  String get color => 'カラー';

  @override
  String get unnamed => '名称未設定';

  @override
  String get pleaseEnterScriptName => 'スクリプト名を入力してください';

  @override
  String get mixedPort => 'Mixedポート';

  @override
  String get socksPort => 'SOCKSポート';

  @override
  String get redirPort => 'Redirポート';

  @override
  String get tproxyPort => 'TProxyポート';

  @override
  String portTip(Object label) {
    return '$label は 1024〜49151 の範囲で指定してください';
  }

  @override
  String get portConflictTip => '別のポートを入力してください';

  @override
  String get import => 'インポート';

  @override
  String get importFile => 'ファイルからインポート';

  @override
  String get importUrl => 'URLからインポート';

  @override
  String get startFromScratch => '最初から作成';

  @override
  String details(Object label) {
    return '$labelの詳細';
  }

  @override
  String get creationTime => '作成日時';

  @override
  String get process => 'プロセス';

  @override
  String get host => 'ホスト';

  @override
  String get destination => '宛先';

  @override
  String get destinationGeoIP => '宛先GeoIP';

  @override
  String get destinationIPASN => '宛先IP ASN';

  @override
  String get specialProxy => '特殊プロキシ';

  @override
  String get specialRules => '特殊ルール';

  @override
  String get remoteDestination => 'リモート宛先';

  @override
  String get networkType => 'ネットワーク種別';

  @override
  String get proxyChains => 'プロキシチェーン';

  @override
  String get log => 'ログ';

  @override
  String get connection => '接続';

  @override
  String get request => 'リクエスト';

  @override
  String get connected => '接続済み';

  @override
  String get disconnected => '切断済み';

  @override
  String get connecting => '接続中…';

  @override
  String get dnsHijacking => 'DNSハイジャック';

  @override
  String get coreStatus => 'コアの状態';

  @override
  String get appendSystemDns => 'システムDNSを追加';

  @override
  String get editRule => 'ルールを編集';

  @override
  String get addedRules => '追加ルール';

  @override
  String get addedRulesAfterScript => 'スクリプトの実行後、プロファイルのルールより前に挿入されます';

  @override
  String get controlGlobalAddedRules => 'グローバル追加ルールを管理';

  @override
  String get quickActions => 'クイック操作';

  @override
  String get rulePresetBlockQuic => 'QUIC をブロック';

  @override
  String get rulePresetBlockStun => 'STUN をブロック';

  @override
  String get rulePresetBlockDot => 'DNS over TLS をブロック';

  @override
  String get rulePresetBlockLoopback => 'プロキシのループバックを防止';

  @override
  String get rulePresetSystemServicesDirect => 'Apple と Microsoft に直接接続';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent を直接接続';

  @override
  String get rulePresetLanDirect => 'LAN 直接接続';

  @override
  String get extendScript => '拡張スクリプト';

  @override
  String get goToConfigureScript => 'スクリプト設定へ移動';

  @override
  String get goToConfigureAddedRules => '追加ルール設定へ移動';

  @override
  String get editGlobalRules => 'グローバルルールを編集';

  @override
  String get confirmForceCrashCore => 'コアを強制クラッシュさせてもよろしいですか？';

  @override
  String get confirmClearAllData => 'すべてのデータを消去してもよろしいですか？';

  @override
  String get loading => '読み込み中…';

  @override
  String yearsAgo(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgo(num count) {
    return '$count か月前';
  }

  @override
  String daysAgo(num count) {
    return '$count 日前';
  }

  @override
  String hoursAgo(num count) {
    return '$count 時間前';
  }

  @override
  String minutesAgo(num count) {
    return '$count 分前';
  }

  @override
  String get justNow => 'たった今';

  @override
  String yearsAgoShort(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgoShort(num count) {
    return '$count か月前';
  }

  @override
  String daysAgoShort(num count) {
    return '$count 日前';
  }

  @override
  String hoursAgoShort(num count) {
    return '$count 時間前';
  }

  @override
  String minutesAgoShort(num count) {
    return '$count 分前';
  }

  @override
  String get noLongerRemind => '今後表示しない';

  @override
  String get turnOn => 'オンにする';

  @override
  String get turnOff => 'オフにする';

  @override
  String get vpnConfigChangeDetected => 'VPN関連の設定が変更されました。タップして再起動';

  @override
  String get restart => '再起動';

  @override
  String get speedStatistics => '速度統計';

  @override
  String get resetPageChangesTip => 'このページには変更があります。リセットしてもよろしいですか？';

  @override
  String get customProfile => 'カスタム';

  @override
  String get customResources => 'カスタム';

  @override
  String get unknownNetworkError => '不明なネットワークエラー';

  @override
  String get backupFromNewerVersion =>
      'このバックアップは新しいバージョンのアプリで作成されています。アプリを更新してから復元してください';

  @override
  String get networkTimeoutError =>
      'リクエストがタイムアウトしました。ネットワークまたはプロキシを確認してから再試行してください';

  @override
  String get networkHostLookupError =>
      'サーバーのアドレスを解決できませんでした。URL が正しいこと、DNS が使えることを確認してください';

  @override
  String get monochromeIcon => 'モノクロームアイコン';

  @override
  String get networkConnectionError =>
      'サーバーに接続できませんでした。ネットワーク接続またはプロキシ設定を確認してください';

  @override
  String get networkTlsError => '安全な接続に失敗しました。サーバー証明書が無効か、接続が傍受されている可能性があります';

  @override
  String get networkCancelledError => 'リクエストはキャンセルされました';

  @override
  String networkAccessDeniedError(Object code) {
    return 'サーバーがアクセスを拒否しました（HTTP $code）。リンクの期限切れか、認証情報が誤っている可能性があります';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'このアドレスには何も見つかりませんでした（HTTP $code）。URL が正しいか確認してください';
  }

  @override
  String get networkRateLimitedError =>
      'リクエストが多すぎます（HTTP 429）。しばらく待ってから再試行してください';

  @override
  String networkServerError(Object code) {
    return 'サーバーで問題が発生しました（HTTP $code）。しばらくしてから再試行してください';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'サーバーがリクエストを拒否しました（HTTP $code）';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'ネットワークリクエストに失敗しました：$detail';
  }

  @override
  String get invalidBackupFile => '無効なバックアップファイル';

  @override
  String backupTooManyFiles(Object count) {
    return 'バックアップのファイル数が上限（$count 件）を超えています';
  }

  @override
  String backupTooLarge(Object size) {
    return 'バックアップの展開後サイズが上限（$size MB）を超えています';
  }

  @override
  String get pruneCache => 'キャッシュを整理';

  @override
  String get backupAndRestore => 'バックアップと復元';

  @override
  String get restore => '復元';

  @override
  String get restoreSuccess => '復元が完了しました';

  @override
  String get restoreOnlyConfig => 'プロファイルのみ復元';

  @override
  String get restoreAllData => 'すべてのデータを復元';

  @override
  String get addProfile => 'プロファイルを追加';

  @override
  String get delayTest => '遅延テスト';

  @override
  String get proxyGroupEmpty => 'プロキシグループが空です';

  @override
  String get confirmExitWindow => '現在のウィンドウを閉じてもよろしいですか？';

  @override
  String get optional => '任意';

  @override
  String get maxFailedTimes => '最大失敗回数';

  @override
  String get testInterval => 'テスト間隔';

  @override
  String get excludeFilter => '除外フィルター';

  @override
  String get expectedStatus => '期待するステータス';

  @override
  String get strategy => '戦略';

  @override
  String get tolerance => '許容値';

  @override
  String get inputProxyGroupName => 'プロキシグループ名を入力してください';

  @override
  String get helperCorruptTip =>
      'Helper サービスが利用できないため、TUN モードを有効にできません。FlClash を再インストールしてください。';

  @override
  String get helperInsecureDirTip =>
      'Helper のコピー先ディレクトリ（Program Files 内の FlClashHelperService）が他のアカウントから変更可能なため、Helper サービスを登録できません。このディレクトリの権限を確認してからやり直してください。';

  @override
  String get tunAuthorizationFailed => 'TUN を承認できなかったため、今回の実行では TUN を使用しません。';

  @override
  String get sudoPasswordTitle => 'sudo のパスワードを入力';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows が FlClashCore.exe の実行を拒否しました（エラー $code）。スマート アプリ コントロールや AppLocker などのアプリ制御ポリシーは未署名のプログラムをブロックします。ポリシーで FlClash を許可するか、ポリシーを無効にしてから再試行してください。';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows のスマート アプリ コントロールが、署名されていない FlClashCore.exe をブロックしました。Windows セキュリティ → アプリとブラウザーの制御 → スマート アプリ コントロールの設定で「オフ」を選び、FlClash を再起動してください。一度オフにすると、Windows を再インストールしない限り再度オンにはできません。';

  @override
  String get hideFromList => 'リストから隠す';

  @override
  String get testWhenUsed => '使用時にテスト';

  @override
  String get disableUDP => 'UDPを無効化';

  @override
  String get confirmDeleteProxyGroup => 'このプロキシグループを削除してもよろしいですか？';

  @override
  String get ruleEmpty => 'ルールが空です';

  @override
  String get inputRuleContent => 'ルールの内容を入力してください';

  @override
  String get ruleSet => 'ルールセット';

  @override
  String get selectRuleSet => 'ルールセットを選択してください';

  @override
  String get splitStrategy => '振り分け戦略';

  @override
  String get selectSplitStrategy => '振り分け戦略を選択してください';

  @override
  String get noResolveHostname => 'ホスト名を解決しない';

  @override
  String get matchSourceIp => '送信元IPにマッチ';

  @override
  String get basicInfo => '基本情報';

  @override
  String get additionalParameters => '追加パラメータ';

  @override
  String get proxyType => 'プロキシタイプ';

  @override
  String get basicStrategy => '基本ポリシー';

  @override
  String get editProxy => 'プロキシを編集';

  @override
  String get addNodes => 'ノードを追加';

  @override
  String get addProxyGroup => 'プロキシグループを追加';

  @override
  String get editProxyGroup => 'プロキシグループを編集';

  @override
  String get iconUrl => 'アイコンURL';

  @override
  String get iconRecords => 'アイコン履歴';

  @override
  String get custom => 'カスタム';

  @override
  String get ruleActionDomainDesc => '完全なドメインにマッチ';

  @override
  String get ruleActionDomainSuffixDesc => 'ドメインサフィックスにマッチ';

  @override
  String get ruleActionDomainKeywordDesc => 'ドメインキーワードにマッチ';

  @override
  String get ruleActionDomainRegexDesc => 'ドメインの正規表現でマッチ';

  @override
  String get ruleActionDomainWildcardDesc => 'ワイルドカードでマッチ（* と ? のみ対応）';

  @override
  String get ruleActionGeositeDesc => 'Geosite 内のドメインにマッチ';

  @override
  String get ruleActionIpCidrDesc => 'IPアドレス範囲にマッチ';

  @override
  String get ruleActionIpCidr6Desc => 'IPアドレス範囲にマッチ（IP-CIDR6 は別名です）';

  @override
  String get ruleActionIpSuffixDesc => 'IPサフィックス範囲にマッチ';

  @override
  String get ruleActionIpAsnDesc => 'IPが属するASNにマッチ';

  @override
  String get ruleActionGeoipDesc => 'IPの国コードにマッチ';

  @override
  String get ruleActionSrcGeoipDesc => '送信元IPの国コードにマッチ';

  @override
  String get ruleActionSrcIpAsnDesc => '送信元IPが属するASNにマッチ';

  @override
  String get ruleActionSrcIpCidrDesc => '送信元IPアドレス範囲にマッチ';

  @override
  String get ruleActionSrcIpSuffixDesc => '送信元IPサフィックス範囲にマッチ';

  @override
  String get ruleActionDstPortDesc => '宛先ポート範囲にマッチ';

  @override
  String get ruleActionSrcPortDesc => '送信元ポート範囲にマッチ';

  @override
  String get ruleActionInPortDesc => 'インバウンドポートにマッチ';

  @override
  String get ruleActionInTypeDesc => 'インバウンドタイプにマッチ';

  @override
  String get ruleActionInUserDesc => 'インバウンドユーザー名にマッチ（/ で複数指定可）';

  @override
  String get ruleActionInNameDesc => 'インバウンド名にマッチ';

  @override
  String get ruleActionRematchNameDesc => '再マッチ名にマッチ（複数は / で区切る）';

  @override
  String get ruleActionProcessPathDesc => 'プロセスのフルパスでマッチ';

  @override
  String get ruleActionProcessPathRegexDesc => 'プロセスパスの正規表現でマッチ';

  @override
  String get ruleActionProcessPathWildcardDesc =>
      'プロセスパスのワイルドカードでマッチ（* と ? のみ対応）';

  @override
  String get ruleActionProcessNameDesc => 'プロセス名でマッチ（Androidではパッケージ名にマッチ）';

  @override
  String get ruleActionProcessNameRegexDesc =>
      'プロセス名の正規表現でマッチ（Androidではパッケージ名にマッチ）';

  @override
  String get ruleActionProcessNameWildcardDesc =>
      'プロセス名のワイルドカードでマッチ（* と ? のみ対応）';

  @override
  String get ruleActionUidDesc => 'LinuxのユーザーIDにマッチ';

  @override
  String get ruleActionNetworkDesc => 'TCPまたはUDPにマッチ';

  @override
  String get ruleActionDscpDesc => 'DSCPマークにマッチ（tproxy udpインバウンドのみ）';

  @override
  String get ruleActionRuleSetDesc => 'ルールセットを参照します。rule-providersの設定が必要です';

  @override
  String get ruleActionAndDesc => '論理ルール AND';

  @override
  String get ruleActionOrDesc => '論理ルール OR';

  @override
  String get ruleActionNotDesc => '論理ルール NOT';

  @override
  String get ruleActionSubRuleDesc => 'サブルールへマッチします。括弧の使い方に注意してください';

  @override
  String get ruleActionMatchDesc => 'すべてのリクエストにマッチ（条件不要）';

  @override
  String get contentNotEmpty => '内容は空にできません';

  @override
  String get splitStrategyNotEmpty => '振り分け戦略は空にできません';

  @override
  String get timeout => 'タイムアウト';

  @override
  String get delayFailed => '失敗';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule は無効な SUB_RULE です';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target は無効なポリシーです';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName は無効なプロキシプロバイダーです';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet は無効なルールセットです';
  }

  @override
  String get invalidNetworkContent => 'tcp または udp のみ対応しています';

  @override
  String get invalidRangeContent =>
      '80 や 8000-9000 のような数値または範囲を / 区切りで入力してください';

  @override
  String get invalidDscpContent => 'DSCP マークは 63 を超えられません';

  @override
  String get invalidCidrContent =>
      '192.168.0.0/16 のような CIDR 形式の IP 範囲を入力してください';

  @override
  String get invalidPortRangeContent => '443 や 8000-9000 のようなポートまたは範囲を入力してください';

  @override
  String get invalidHostContent => 'ドメインまたは IP アドレスを入力してください';

  @override
  String get invalidListenContent => '0.0.0.0:1053 のようなアドレスとポートを入力してください';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName は無効なプロキシです';
  }

  @override
  String get locationPermissionRequired => '位置情報の権限が必要です';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. システム設定 > プライバシーとセキュリティ を開く\n2. 位置情報サービス を選択\n3. リストで $appName を見つけてチェックを入れる\n\n設定が完了したらアプリに戻ると、通常どおり使用できます。ご協力ありがとうございます。';
  }

  @override
  String get prerequisites => '前提条件';

  @override
  String get ignoreBatteryOptimization => '電池の最適化を無視';

  @override
  String get locationPermission => '位置情報の権限';

  @override
  String get locationPermissionDesc =>
      'システムの要件により、Wi-Fi 名の取得には位置情報の権限が必要です。Android では「常に許可」を選択してください。そうしないと、アプリがバックグラウンドにあるときに Wi-Fi 名を取得できません。';

  @override
  String get excludeSsids => '除外SSID';

  @override
  String get excludeSsidsDesc =>
      '除外した SSID の Wi-Fi に接続すると、アプリの実行状態が自動的に切り替わります。';

  @override
  String get ssidsEmpty => 'SSIDが空です';

  @override
  String get onDemand => 'オンデマンド';

  @override
  String get locationPermissionDeniedMessage =>
      '位置情報の権限が拒否されたため、現在の Wi-Fi 名を取得できません。システム設定で位置情報の権限を手動で有効にしてください。';

  @override
  String get addSsid => 'SSIDを追加';

  @override
  String get editSsid => 'SSIDを編集';

  @override
  String get authorized => '許可済み';

  @override
  String get tapToAuthorize => 'タップして許可';

  @override
  String get suspended => '一時停止中…';

  @override
  String get resourceUpdateInterval => '自動更新間隔';

  @override
  String get resourceUpdateIntervalTip => '自動更新間隔は0より大きくしてください';

  @override
  String get hours => '時間';

  @override
  String get minutes => '分';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name はすでに最新です';
  }

  @override
  String geoUpdated(Object name) {
    return '$name を更新しました';
  }

  @override
  String secondsCount(num count) {
    return '$count 秒';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'プロキシ $label 件',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ルール $label 件',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'プロキシグループ $label 件',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => '破壊的変更';

  @override
  String get changelogFeatures => '新機能';

  @override
  String get changelogFixes => '不具合修正';

  @override
  String get changelogPerformance => 'パフォーマンス';

  @override
  String get changelogReverts => '取り消し';

  @override
  String get close => '閉じる';

  @override
  String get back => '戻る';

  @override
  String get minimize => '最小化';

  @override
  String get maximize => '最大化';

  @override
  String get unmaximize => '元に戻す';

  @override
  String get pinWindow => '最前面に固定';

  @override
  String get unpinWindow => '固定を解除';

  @override
  String get exitFullScreen => '全画面表示を終了';

  @override
  String get torch => 'ライト';

  @override
  String get pickFromAlbum => 'アルバムから選択';

  @override
  String get scrollToSelected => '選択項目へスクロール';

  @override
  String viewAllInApp(Object count) {
    return 'アプリですべて表示（全 $count 件）';
  }

  @override
  String get showMore => '展開';

  @override
  String get showLess => '折りたたむ';

  @override
  String get previousMatch => '前の一致';

  @override
  String get nextMatch => '次の一致';

  @override
  String get clearSearch => '検索をクリア';

  @override
  String get noSearchResults => '一致する結果はありません';

  @override
  String get noActiveConnections => 'アクティブな接続はありません';

  @override
  String get noFailedConnections => '失敗した接続はありません';

  @override
  String get noFailedDnsQueries => '失敗したDNSクエリはありません';

  @override
  String get noCachedDnsQueries => 'キャッシュから応答したDNSクエリはありません';

  @override
  String get noFailedHttpRequests => '失敗した HTTP リクエストはありません';

  @override
  String get noRewrittenHttpRequests => '書き換えられた HTTP リクエストはありません';

  @override
  String get showPassword => 'パスワードを表示';

  @override
  String get hidePassword => 'パスワードを隠す';

  @override
  String get authorize => '許可';

  @override
  String get installedAppsPermissionRequired => 'アプリ一覧の権限が必要です';

  @override
  String get installedAppsPermissionDesc =>
      'このシステムでは、許可するまでインストール済みアプリの一覧が提供されません。許可すると、アプリごとのプロキシを設定できます。';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'アプリ一覧の権限が拒否されたため、インストール済みアプリを取得できません。システム設定から手動で許可してください。';

  @override
  String get outboundIp => 'アウトバウンド IP';

  @override
  String get ipAddress => 'IP アドレス';

  @override
  String get ipQualityGood => '良好';

  @override
  String get ipQualityNormal => '普通';

  @override
  String get ipQualityRisky => 'リスクあり';

  @override
  String get ipType => 'タイプ';

  @override
  String get ipTypeResidential => '住宅';

  @override
  String get ipTypeMobile => 'モバイル回線';

  @override
  String get ipTypeBusiness => 'ビジネス';

  @override
  String get ipTypeHosting => 'データセンター';

  @override
  String get ipFlagProxy => 'プロキシ';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => '不正利用の履歴';

  @override
  String get ipOrganization => '組織';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => '各ソース';

  @override
  String get ipQualityFailed => 'IP タイプを判定できませんでした';

  @override
  String get ipQualityRetry => '再確認';

  @override
  String get ipSourceNoType => '判定不可';

  @override
  String get ipSourceRateLimited => 'レート制限';

  @override
  String get ipSourceIpMismatch => 'アウトバウンド IP が不一致';

  @override
  String get ipScore => 'クリーン度';

  @override
  String get ipScoreBreakdown => 'スコア内訳';

  @override
  String get ipScoreClear => '記録なし';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '$hits/$total ソースが検出';
  }

  @override
  String get ipScoreUnavailable => 'スコアなし';

  @override
  String get ipScoreNoDeductions => '減点なし';

  @override
  String get hideIp => 'IP を隠す';

  @override
  String get editorUnavailable => 'エディターを利用できません';

  @override
  String get replace => '置換';

  @override
  String get replaceAll => 'すべて置換';

  @override
  String get cameraPermissionRequired => 'カメラの権限が必要です';

  @override
  String get cameraPermissionDesc =>
      'QRコードをスキャンするには、システム設定でカメラへのアクセスを許可するか、アルバムからQRコード画像を選択してください。';

  @override
  String get cameraUnavailable => 'カメラを使用できません';

  @override
  String get retry => '再試行';

  @override
  String get invalidProfileQrcode => 'このQRコードにはプロファイルのリンクが含まれていません';

  @override
  String get dnsQueries => 'DNSクエリ';

  @override
  String get recordType => 'レコードタイプ';

  @override
  String get answers => '応答';

  @override
  String get responseCode => '応答コード';

  @override
  String get error => 'エラー';

  @override
  String get initiator => '発信元';

  @override
  String get cache => 'キャッシュ';

  @override
  String get yes => 'はい';

  @override
  String get no => 'いいえ';

  @override
  String get nonTextProviderFile => 'この外部リソースはテキストファイルではありません';

  @override
  String get addCustomProxy => 'プロキシを追加';

  @override
  String get definitionNotMap => '設定は name と type を含む YAML マッピングである必要があります';

  @override
  String get ruleTextInvalid =>
      'ルールは対応する種類で始めてください。例：DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      'ルールは 1 項目に 1 つのルールを書いた YAML リストにしてください。例：- DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => 'リンクからプロキシを読み取れませんでした';

  @override
  String shareLinkUnreadable(Object link) {
    return '$link からプロキシを読み取れませんでした';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name など$count件のプロキシ';
  }

  @override
  String get singleShareLinkOnly =>
      'ここにはリンクを 1 つだけ入力してください。複数の場合は一覧のクイック編集を使ってください';

  @override
  String get username => 'ユーザー名';

  @override
  String get emptyFallback => '空グループのフォールバック';

  @override
  String get defaultSelected => 'デフォルトの選択';

  @override
  String get hashByInUser => 'インバウンドユーザーでハッシュ';

  @override
  String get appProxiesEmpty => 'ローカルプロキシがありません';

  @override
  String get nodes => 'ノード';

  @override
  String get localProxies => 'ローカルプロキシ';

  @override
  String get customIssueEmptyName => '名前が空です';

  @override
  String customIssueReservedName(Object name) {
    return '$name は組み込みポリシー名のため使用できません';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return '名前 $name は他のプロキシまたはプロキシグループで使用されています';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return 'コアがこのプロキシを解析できません：$message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return '次のプロキシまたはポリシーは存在しません：$names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return '次のプロキシプロバイダーは存在しません：$names';
  }

  @override
  String get customIssueNoProxySource =>
      'プロキシもプロキシプロバイダーも選択されていないため、コアはこのグループを拒否します';

  @override
  String customIssueGroupLoop(Object path) {
    return 'プロキシグループが循環参照しています：$path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return '空グループのフォールバックはプロキシである必要がありますが、$name は存在しないかプロキシグループです';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$nameは有効な正規表現ではありません：$message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return 'ダイヤラープロキシ $name が存在しません';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy は $target 経由で接続しますが、$target から再び $proxy に戻るため、ループになります';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return '$name 経由の接続が使用元のプロキシに戻るため、接続を中止しました';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return 'スクリプト $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count 件に問題があり、プロファイルの適用に失敗する可能性があります';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label は $profiles でまだ使用されており、削除するとそれらが正常に動作しなくなります。削除してもよろしいですか？';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label はこのプロファイルのルール、プロキシグループ、ダイヤラープロキシ、DNS または NTP からまだ参照されており、削除するとそれらの参照は無効になります。削除してもよろしいですか？';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return '次のプロキシが削除されます：$removed。名前を変えた行は新しいプロキシとして扱われ、削除されたプロキシを参照するカスタムプロファイルでは見つからないと表示されます。適用しますか？';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return '次のプロキシが削除されます：$removed。次のプロキシが追加されます：$added。名前を変えた行は新しいプロキシとして扱われ、削除されたプロキシを参照するカスタムプロファイルでは見つからないと表示されます。適用しますか？';
  }

  @override
  String get fontSize => 'サイズ';

  @override
  String get large => '大';

  @override
  String get extraLarge => '特大';

  @override
  String get switchProfile => 'プロファイルを切り替え';

  @override
  String get lastUpdated => '最終更新';

  @override
  String get filters => 'フィルター';

  @override
  String get label => 'ラベル';

  @override
  String get regex => '正規表現';

  @override
  String get matchCase => '大文字と小文字を区別';

  @override
  String get iconSets => 'アイコンセット';

  @override
  String get invalidIconSet => '有効なアイコンセットではありません';

  @override
  String get recommendedIcons => 'おすすめ';

  @override
  String get localImage => 'ローカル画像';

  @override
  String get iconSetsEmptyTip =>
      'アイコンセットはまだありません。「カスタムプロファイルのリソース → アイコンセット」で追加できます';

  @override
  String get outbound => 'アウトバウンド';

  @override
  String get strictRoute => '厳格なルーティング';

  @override
  String get congestionController => 'TCP 輻輳制御';

  @override
  String get routeExcludeAddress => 'ルート除外アドレス';

  @override
  String get keepAliveIdle => 'TCP キープアライブ待機時間';

  @override
  String get disableKeepAlive => 'TCP キープアライブを無効化';

  @override
  String get routingMark => 'ルーティングマーク';

  @override
  String get strictRouteDesc => 'IPv6 がオフの場合、厳格なルーティングはこの端末の IPv6 通信も遮断します。';

  @override
  String get initFailed => '起動に失敗しました';

  @override
  String get initFailedTip =>
      'FlClash の起動中にエラーが発生したため、続行できません。詳細をコピーして問題を報告できます。繰り返し発生する場合は、データを消去すると起動できるようになることがあります。';

  @override
  String get errorDetails => 'エラーの詳細';

  @override
  String get stackTrace => 'スタックトレース';

  @override
  String get clearDataAndExitTip =>
      'すべてのプロファイル、設定、ローカルデータを削除してアプリを終了します。もう一度開くと最初から始められます。';

  @override
  String clearDataFailed(Object detail) {
    return 'データを消去できませんでした：$detail';
  }

  @override
  String get bypassPrivateRoute => 'プライベートアドレスをバイパス';

  @override
  String get disableIcmpForwarding => 'ICMP 転送を無効化';

  @override
  String get disableIcmpForwardingDesc =>
      'ICMP 転送を無効にすると、ping に実際の遅延が表示されなくなります。';

  @override
  String get excludeInterface => '除外インターフェース';

  @override
  String get includeInterface => '対象インターフェース';

  @override
  String get includeInterfaceDesc => '設定すると、除外インターフェースは無効になります。';

  @override
  String get includeUid => '対象ユーザー ID';

  @override
  String get excludeUid => '除外ユーザー ID';

  @override
  String get excludeSrcPort => '除外送信元ポート';

  @override
  String get excludeDstPort => '除外宛先ポート';

  @override
  String get udpTimeout => 'UDP タイムアウト';

  @override
  String get udpTimeoutDesc => 'UDP タイムアウトは秒単位です。';

  @override
  String get dnsHijackDesc =>
      '追加しない場合、ポート 53 宛てのすべての DNS 問い合わせをハイジャックします（any:53）。';

  @override
  String get tunOverrideDesc =>
      '追加した項目はすべてのプロファイルを上書きします。カスタムプロファイル自身の項目が優先されます。';

  @override
  String get generalOverrideDesc => '追加した項目はすべてのプロファイルの該当設定を上書きします。';

  @override
  String get profileTunSettingsDesc =>
      'このプロファイルのみに適用され、ネットワーク設定の TUN 上書きより優先されます。';

  @override
  String settingsCount(num count) {
    return '設定 $count 件';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count 件が有効';
  }

  @override
  String itemsCount(num count) {
    return '$count 件';
  }

  @override
  String get additionalPrefix => '名前のプレフィックス';

  @override
  String get additionalSuffix => '名前のサフィックス';

  @override
  String get skipCertVerify => '証明書の検証をスキップ';

  @override
  String get ipVersion => 'IP バージョン';

  @override
  String get addFilters => 'フィルターを追加';

  @override
  String failedItem(Object label, Object message) {
    return '$label：$message';
  }

  @override
  String failedCount(Object count) {
    return '$count 件が失敗しました。タップして表示';
  }

  @override
  String get importConfigInvalid => 'このファイルはインポートできる設定ではありません';

  @override
  String get importConfigReplaceTip =>
      'インポートすると、このプロファイルの現在のプロキシグループ、ルール、設定が置き換えられます';

  @override
  String get networkName => 'ネットワーク名';

  @override
  String get networkSecret => 'ネットワークシークレット';

  @override
  String get peers => 'ピア';

  @override
  String get virtualIpv4 => '仮想 IPv4';

  @override
  String get hostname => 'ホスト名';

  @override
  String get exitNodes => '出口ノード';

  @override
  String get cipher => '暗号方式';

  @override
  String get protocol => 'プロトコル';

  @override
  String get protocolParam => 'プロトコルパラメータ';

  @override
  String get obfs => '難読化';

  @override
  String get obfsParam => '難読化パラメータ';

  @override
  String get obfsPassword => '難読化パスワード';

  @override
  String get obfsMode => '難読化モード';

  @override
  String get obfsHost => '難読化ホスト';

  @override
  String get plugin => 'プラグイン';

  @override
  String get pluginMode => 'プラグインモード';

  @override
  String get pluginHost => 'プラグインホスト';

  @override
  String get pluginPath => 'プラグインパス';

  @override
  String get pluginUsername => 'プラグインユーザー名';

  @override
  String get pluginPassword => 'プラグインパスワード';

  @override
  String get pluginCipher => 'プラグイン暗号方式';

  @override
  String get privateKey => '秘密鍵';

  @override
  String get publicKey => '公開鍵';

  @override
  String get privateKeyPassphrase => '秘密鍵のパスフレーズ';

  @override
  String get preSharedKey => '事前共有鍵';

  @override
  String get secretKey => 'キー';

  @override
  String get transport => 'トランスポート';

  @override
  String get uploadBandwidth => 'アップロード帯域幅';

  @override
  String get downloadBandwidth => 'ダウンロード帯域幅';

  @override
  String get protocolVersion => 'プロトコルバージョン';

  @override
  String get portHopping => 'ポートホッピング';

  @override
  String get hopInterval => 'ホップ間隔';

  @override
  String get congestionControl => '輻輳制御';

  @override
  String get udpRelayMode => 'UDP リレーモード';

  @override
  String get allowedIps => '許可する IP';

  @override
  String get remoteDnsResolve => 'リモート DNS 解決';

  @override
  String get clientFingerprint => 'クライアントフィンガープリント';

  @override
  String get requestHeaders => 'リクエストヘッダー';

  @override
  String transportHeaders(Object transport) {
    return '$transport リクエストヘッダー';
  }

  @override
  String get required => '必須';

  @override
  String get ageSecretKey => 'age 秘密鍵';

  @override
  String get ageEncryptedProfile => '暗号化されたプロファイル';

  @override
  String get ageSecretKeyRequiredTip =>
      'このプロファイルは age で暗号化されており、復号には age 秘密鍵が必要です';

  @override
  String get currentOutboundDesc => '起動ボタンがあるため削除できません';

  @override
  String get running => '実行中';

  @override
  String get root => 'Root';

  @override
  String get notRunning => '停止中';

  @override
  String trafficPeak(Object value) {
    return 'ピーク $value';
  }

  @override
  String trafficTotal(Object value) {
    return '累計 $value';
  }

  @override
  String get ipTypeUnknown => 'タイプ不明';

  @override
  String get tapIconToRetry => 'アイコンをタップして再試行';

  @override
  String get networkTakeover => 'トラフィックの引き継ぎ';

  @override
  String portValue(Object port) {
    return 'ポート $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    return '$count 件に問題';
  }

  @override
  String get serviceAllAvailable => 'すべて利用可能';

  @override
  String get serviceShownOnDashboard => 'ダッシュボードに表示';

  @override
  String groupTimeoutCount(Object count) {
    return '$count 件タイムアウト';
  }

  @override
  String get groupCountUnit => '個';

  @override
  String groupCount(num count) {
    return '$count 個';
  }

  @override
  String get proxyGroupsAfterStart => '起動するとここにグループが表示されます';

  @override
  String get usedShort => '使用済み';

  @override
  String profileUpdatedAt(Object time) {
    return '$timeに更新';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    return '$date に期限切れ、残り $days 日';
  }

  @override
  String profileDaysLeft(num days) {
    return '残り $days 日';
  }

  @override
  String get target => '宛先';

  @override
  String get outboundExit => '出口';

  @override
  String get duration => '経過時間';

  @override
  String get traffic => '通信量';

  @override
  String get initiatorShort => '発信元';

  @override
  String get result => '結果';

  @override
  String get elapsed => '所要時間';

  @override
  String get connectionStats => '接続統計';

  @override
  String get connectionStatsDesc => 'ライブ接続、最近のリクエスト、DNS クエリ';

  @override
  String get memoryInfoDesc => 'アプリとコアが使用するメモリ';

  @override
  String get done => '完了';

  @override
  String get dashboardAddableSection => '追加できるカード';

  @override
  String get statusCardSettings => 'ステータスカードの設定';

  @override
  String get statusExitAddress => '出口 IP の確認';

  @override
  String get statusExitAddressDesc => 'オフにすると稼働時間、プロファイル、アウトバウンドモードを表示します';

  @override
  String get statusStyleClassic => 'クラシック';

  @override
  String get statusStyleBloom => '開花';

  @override
  String dashboardReplaceCard(Object name) {
    return '「$name」を置き換え';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'カスタム設定はサブルールに対応していないため、SUB-RULE ルール $label 件を破棄しました',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => '自動で含める';

  @override
  String get allReferencedProxies => '参照されているすべてのプロキシ';

  @override
  String get allReferencedProxyProviders => '参照されているすべてのプロキシプロバイダー';

  @override
  String get clearDnsCache => 'DNSキャッシュをクリア';

  @override
  String get dnsCacheCleared => 'DNSキャッシュをクリアしました';

  @override
  String get clearDnsCacheFailed => 'DNSキャッシュのクリアに失敗しました';

  @override
  String get select => '選択';

  @override
  String get preferred => '優先';

  @override
  String get addToLocalProxies => 'ローカルプロキシに追加';

  @override
  String addedToLocalProxies(Object name) {
    return '$name をローカルプロキシに追加しました';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '$name はすでにローカルプロキシにあります';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'HTTPS 復号';

  @override
  String get httpCapture => 'HTTP キャプチャ';

  @override
  String get httpCaptureNoHosts => '「ホスト名」にホストを追加するまで何も記録されません。';

  @override
  String get httpCaptureLimit => '最大記録数';

  @override
  String get httpCaptureMemoryOnly => 'メモリにのみ保存';

  @override
  String get httpRequests => 'HTTP リクエスト';

  @override
  String httpRequestCount(int count) {
    return 'HTTP リクエスト $count 件';
  }

  @override
  String latestHttpRequest(String request) {
    return '直近 $request';
  }

  @override
  String get httpRequestsMissing => 'キャプチャをオンにする前のリクエストや、消去済みのリクエストは表示されません。';

  @override
  String get noHttpRequests => 'リクエストはまだありません';

  @override
  String get noHttpRequestsHint => 'この接続は復号済みです。その上の HTTP リクエストがここに表示されます';

  @override
  String get httpRequestCleared => 'このリクエストの記録は消去されました';

  @override
  String get httpCaptureOff => 'キャプチャはオフです';

  @override
  String get inProgress => '進行中';

  @override
  String get method => 'メソッド';

  @override
  String get originalUrl => '元の URL';

  @override
  String get httpTiming => '所要時間';

  @override
  String get httpWaiting => '応答待ち';

  @override
  String get httpReceiving => '受信';

  @override
  String get requestBody => 'リクエストボディ';

  @override
  String get response => 'レスポンス';

  @override
  String get responseBody => 'レスポンスボディ';

  @override
  String get responseHeaders => 'レスポンスヘッダー';

  @override
  String get matchedRules => '一致したルール';

  @override
  String get overview => '概要';

  @override
  String get viewAll => 'すべて表示';

  @override
  String get copyAsBase64 => 'Base64 としてコピー';

  @override
  String get copyAsCurl => 'cURL としてコピー';

  @override
  String get closeConnection => '接続を閉じる';

  @override
  String get copyHost => 'ホストをコピー';

  @override
  String get copyDestination => '宛先をコピー';

  @override
  String get copyRequest => 'リクエストをコピー';

  @override
  String get copyResponse => 'レスポンスをコピー';

  @override
  String get copyResponseBody => 'レスポンス本文をコピー';

  @override
  String get httpBodyProtobufGuess =>
      'スキーマなしで Protobuf として解析しました。フィールド番号のみで、型は推測です。';

  @override
  String get exportHar => 'HAR をエクスポート';

  @override
  String get mitmAddRejectRule => '拒否ルールを追加';

  @override
  String get mitmAddMapLocalRule => 'ローカルマップのルールを追加';

  @override
  String get httpExportPrivateTitle => 'プライベートな情報を含みます';

  @override
  String get httpExportPrivate =>
      'リクエストには Cookie、トークン、パスワード、フォームの内容が含まれることがあります。共有する内容と相手を確認してください。';

  @override
  String get mitmRuleCopiedForStash =>
      'このモジュールは Stash のオーバーライドのため、ルールをコピーしました。手動で追加してください。';

  @override
  String get binaryData => 'バイナリデータ';

  @override
  String get httpBodyNotKept => 'メモリ不足のため記録されていません。';

  @override
  String get httpBodyTruncated => 'このボディは先頭部分のみ記録されています。';

  @override
  String httpBodyUndecoded(Object encoding) {
    return '$encoding をデコードできないため、送信時のままのデータを表示しています。';
  }

  @override
  String get mitmEnableTip =>
      'オンにすると、FlClash は復号するホストに送られるすべての内容（Cookie やパスワードを含む）を読み取れます。書き換えが必要なホストに限ってオンにしてください。';

  @override
  String get generateCertificate => '証明書を生成';

  @override
  String get regenerateCertificate => '証明書を再生成';

  @override
  String get regenerateCertificateTip =>
      '新しい証明書が現在の証明書を置き換えます。FlClash は可能な場合、現在の証明書をこのデバイスの信頼されたルートから削除します。現在の証明書を信頼している他のデバイスには、新しい証明書をインストールする必要があります。';

  @override
  String get exportCertificate => '証明書をエクスポート';

  @override
  String get installCertificate => 'システムにインストール';

  @override
  String get installCertificateSuccess => '証明書をインストールしました';

  @override
  String validUntil(Object date) {
    return '有効期限 $date';
  }

  @override
  String get mitmCertificateExportTip => 'エクスポートして、復号したいデバイスで信頼してください。';

  @override
  String get mitmTrustReady => '信頼済み';

  @override
  String get mitmTrustUntrusted => '完全には信頼されていません';

  @override
  String get mitmTrustNotInstalled => '未インストール';

  @override
  String get mitmTrustChecking => '確認中…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      '復号されるのはユーザー証明書を信頼するアプリ（主にブラウザ）だけです。';

  @override
  String get mitmAndroidRootDesc => 'root がない場合、復号されるのはユーザー証明書を信頼するアプリだけです。';

  @override
  String get mitmCertificateLinuxTip =>
      'Flatpak 版ブラウザには、エクスポートした証明書を手動でインポートする必要があります。';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome と Firefox は独自の証明書ストアを使うため、certutil が必要です：$command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return '未追加：$stores';
  }

  @override
  String get httpRequestsReadFailed => 'リクエストを読み取れません';

  @override
  String get requestBodyReadFailed => 'リクエストボディを読み取れません';

  @override
  String get responseBodyReadFailed => 'レスポンスボディを読み取れません';

  @override
  String mitmGrpcOverLimit(Object size) {
    return '展開すると $size MB を超えるため、圧縮データを表示しています';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return 'インストール済みですが未信頼：$stores';
  }

  @override
  String get mitmSystemStoreFailed => '証明書をシステムの信頼されたルートに追加できませんでした';

  @override
  String get mitmRootUntilReboot =>
      '証明書を保持する Magisk、KernelSU、APatch が見つかりません。端末の再起動後にもう一度インストールしてください。';

  @override
  String get mitmRootPendingReboot => '証明書は端末の再起動後に有効になります。';

  @override
  String get mitmInstallSystemCaTip =>
      'root が見つかったため、証明書は Magisk、KernelSU または APatch のモジュール「FlClash MITM CA」としてシステムの信頼できる証明書に追加されます。以後この端末のすべてのアプリが信頼し、秘密鍵を持つ人はこの端末の HTTPS 通信を復号できます。元に戻すには証明書を再生成するか、root マネージャーでモジュールを削除して再起動してください。root が拒否された場合はユーザー証明書としてインストールします。';

  @override
  String get mitmInstallUserCaTip =>
      'root が見つからないため、ユーザー証明書としてのみインストールできます。復号されるのはユーザー証明書を信頼するアプリ（主にブラウザ）だけで、他のアプリは記載したホストへの接続に失敗するため、それらのホストは記載しないでください。Android 11 以降はシステム設定で手動でインストールを完了します。';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return '$fileName を「ダウンロード」に保存しました。設定の「セキュリティ › 暗号化と認証情報 › 証明書のインストール › CA 証明書」からインストールしてください。';
  }

  @override
  String get openSettings => '設定を開く';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return '設定の「セキュリティ › 暗号化と認証情報 › 信頼できる認証情報 › ユーザー」で古い証明書 $name を削除してから、新しい証明書をインストールしてください。';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return '古い証明書 $name を削除できませんでした。信頼されたルートから手動で削除してください。';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return '古い証明書 $name はシステムの信頼された証明書に残っています。root マネージャーで FlClash に root を許可してから再生成するか、そこで「FlClash MITM CA」モジュールを削除して再起動してください。';
  }

  @override
  String get removeCertificate => '証明書を削除';

  @override
  String get removeCertificateSuccess => '証明書を削除しました';

  @override
  String get mitmSystemStoreRemoveFailed => '証明書をシステムの信頼されたルートから削除できませんでした';

  @override
  String get mitmRemoveInSettings => '設定で削除';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android ではアプリがユーザー証明書を削除できません。設定の「セキュリティ › 暗号化と認証情報 › 信頼できる認証情報 › ユーザー」で $name を削除してください。';
  }

  @override
  String get mitmCannotRemove => '削除できません';

  @override
  String get mitmRemoveSystemCertificateTip =>
      'この証明書は root モジュール「FlClash MITM CA」によってシステムに追加されています。root マネージャーで FlClash に root を許可してからもう一度試すか、そこでモジュールを削除して再起動してください。';

  @override
  String get mitmDecryptHost => 'このホストを復号';

  @override
  String mitmDecryptHostTip(Object host) {
    return '$host をホスト名リストに追加しますか？FlClash は Cookie やパスワードを含め、このホストに送られる内容を読み取れるようになります。';
  }

  @override
  String get mitmClientRefusedCertificate =>
      'クライアントが証明書を拒否しました。証明書をインストールするか、アプリが証明書を固定している場合はこのホストを除外してください。';

  @override
  String get mitmExcludeHost => '復号から除外';

  @override
  String mitmExcludeHostTip(Object host) {
    return 'ホスト名リストの先頭に -$host を追加しますか？以後このホストは復号されません。';
  }

  @override
  String get urlRewrite => 'URL 書き換え';

  @override
  String get headerRewrite => 'ヘッダー書き換え';

  @override
  String get bodyRewrite => 'ボディ書き換え';

  @override
  String get mapLocal => 'ローカルマップ';

  @override
  String get requestBodyMock => 'リクエストボディの置き換え';

  @override
  String get clientSourceAddress => 'クライアントアドレス';

  @override
  String get skipVerifyHostname => '証明書を検証しないホスト';

  @override
  String get mitmModules => 'モジュール';

  @override
  String get mitmModule => 'モジュール';

  @override
  String get mitmModuleInvalid =>
      'Surge モジュール、Loon プラグイン、Quantumult X スニペット、Stash オーバーライドのいずれでもありません';

  @override
  String get arguments => '引数';

  @override
  String get mitmRoutingRules => 'ルーティングルール';

  @override
  String get mitmIgnoredLines => '無視された行';

  @override
  String get mitmModuleRulesDesc => 'プロファイル自身のルールより先に照合されます。';

  @override
  String get mitmRequestRulesDesc =>
      'URL-REGEX と USER-AGENT のルールは URL 書き換えとして動作し、HTTPS ではホスト名に含まれるホストだけが対象です。';

  @override
  String mitmActionModule(Object module) {
    return '$module から';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return '$system 向けに書かれています。一部の行はこのデバイスのアプリに一致しない場合があります。';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return 'このモジュールは $requirement を必要としますが、このデバイスは満たしていないため、想定どおりに動作しない場合があります。';
  }

  @override
  String mitmExitModules(Object modules) {
    return 'モジュール：$modules';
  }

  @override
  String get mitmModuleRiskTitle => 'このモジュールをオンにしますか？';

  @override
  String get mitmNetworkRisk => 'オンの間、以下のネットワーク設定を上書きします。';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return 'オンにすると、次のホストのサーバー証明書を検証しなくなり、それらになりすましたサーバーに気付けなくなります：$hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return '次のクライアントの通信だけを復号します：$addresses。TUN がオンのとき、この端末のアプリは TUN のアドレスから接続するため、対象外になることがあります。';
  }

  @override
  String get mitmClientSourceTunTip =>
      'TUN がオンのときは、この端末のアプリを復号するには TUN のアドレスを含めてください。';

  @override
  String get mitmNetworkChanges => 'ネットワーク設定';

  @override
  String mitmChangeReplace(Object values) {
    return '$values に置き換え';
  }

  @override
  String mitmChangeInsert(Object values) {
    return '先頭に $values を追加';
  }

  @override
  String mitmChangeAppend(Object values) {
    return '$values を追加';
  }

  @override
  String get mitmChangeOverridesYours => 'あなたの設定より優先されます';

  @override
  String mitmChangeReplacedBy(Object module) {
    return 'モジュール $module が優先されています';
  }

  @override
  String mitmSkipSection(Object section) {
    return '[$section] セクションには対応していません';
  }

  @override
  String get mitmSkipSetting => 'この設定には対応していません';

  @override
  String get mitmSkipScriptType => 'この種類のスクリプトには対応していません';

  @override
  String get mitmSkipRule => 'この種類のルールには対応していません';

  @override
  String get mitmSkipFinalRule => 'モジュールのルールは先頭に入るため、最終ルールは以降のすべてのルールを隠してしまいます';

  @override
  String get mitmSkipDeviceRule => 'このルールには FlClash が読み取れないデバイスやネットワークの情報が必要です';

  @override
  String get mitmSkipRequirement => 'この行の使用条件をこのデバイスは満たしていません';

  @override
  String get mitmSkipManagedCa => 'CA 証明書は FlClash が管理しており、モジュールからは変更できません';

  @override
  String get mitmSkipProxies => 'モジュールはプロキシやプロキシグループを変更できません';

  @override
  String get mitmSkipAppOnly => '元のアプリ固有の機能で、FlClash には対応するものがありません';

  @override
  String get mitmSkipReflect => 'FlClash はパケットを送信元へ折り返せません';

  @override
  String get mitmSkipSkipVerifyAll => 'すべてのホストで証明書の検証を無効にすることはできません';

  @override
  String get mitmSkipRelativeData => 'この行が指すファイルは添付されていません。URL を使うか、添付してください';

  @override
  String get mitmSkipUnreadable => 'この行を読み取れません';

  @override
  String get mitmSkipNoSection => 'この行はどのセクションにも属していません';

  @override
  String get mitmSkipRequirementUnreadable => 'この行の動作条件を読み取れません';

  @override
  String get mitmSkipPolicy => 'このルールのポリシーが何も指していません';

  @override
  String get mitmSkipNestedRuleSet => 'ルールセットの中に別のルールセットは入れられません';

  @override
  String get mitmSkipCondition => 'この条件は判定できません';

  @override
  String get mitmSkipRuntimeValue => 'この行には処理中のリクエストにしかない値が必要です';

  @override
  String get mitmResources => 'リモートファイル';

  @override
  String get mitmResourceOk => 'ダウンロード済み';

  @override
  String get mitmResourceFetching => 'ダウンロード中';

  @override
  String get mitmResourceMissing => 'まだダウンロードされていません';

  @override
  String get mitmFetchDns => 'ダウンロード失敗：ホスト名を解決できませんでした';

  @override
  String get mitmFetchTls => 'ダウンロード失敗：安全な接続を確立できませんでした';

  @override
  String get mitmFetchTimeout => 'ダウンロード失敗：サーバーの応答が遅すぎます';

  @override
  String get mitmFetchConnection => 'ダウンロード失敗：接続が切れました';

  @override
  String get mitmFetchOther => 'ダウンロード失敗';

  @override
  String get mitmResourcesFetch => '再ダウンロード';

  @override
  String mitmFetchHttp(int status) {
    return 'ダウンロード失敗：サーバーの応答 $status';
  }

  @override
  String get mitmAddLocalFile => 'ローカルファイルを追加';

  @override
  String get mitmNewModule => 'モジュールを新規作成';

  @override
  String get mitmAttachments => '添付ファイル';

  @override
  String get mitmAttachmentsDesc =>
      '行は script-path=a.js のようにファイル名で添付ファイルを参照します。';

  @override
  String mitmFileTooLarge(Object size) {
    return 'ファイルが $size MB を超えています';
  }

  @override
  String get mitmSkipDisabled => '引数でオフになっています';

  @override
  String get mitmSkipEvent => 'このイベントには対応していません';

  @override
  String get mitmRunScript => '今すぐ実行';

  @override
  String get mitmScriptCron => '定期';

  @override
  String get mitmScriptEvent => 'イベント';

  @override
  String get mitmScriptGeneric => '汎用';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => '除外';

  @override
  String get mitmScriptNoOutput => 'スクリプトは出力なしで終了しました';

  @override
  String get mitmScriptRiskTitle => 'このモジュールのスクリプトを実行しますか？';

  @override
  String get mitmModulesTurnedOff => 'モジュールをオフにしました';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return '$name の更新に、まだ同意していないスクリプトまたはネットワーク変更が含まれています';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のモジュールの更新に、まだ同意していないスクリプトまたはネットワーク変更が含まれています',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      'スクリプトは一致したホストの通信を読み取り、変更できます。Cookie やトークンも含まれ、独自にリクエストを送ることもできます。提供元を信頼できる場合にのみオンにしてください。オンにすると、以後の更新は確認なしで反映されます。';

  @override
  String get mitmModuleUnreadableRisk =>
      'モジュールファイルを読み取れないため、何が変更されるかわかりません。提供元を信頼できる場合にのみオンにしてください。';

  @override
  String get mitmModuleHostsUnread => 'このモジュールのホスト名を読み込めませんでした';

  @override
  String get skipServerCertVerify => 'サーバー証明書の検証をスキップ';

  @override
  String get blockQuic => 'QUIC をブロック';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => 'ローカルで信頼されていなくても復号';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$total 件中 $invalid 件が無効';
  }

  @override
  String get downloadingUpdate => '更新をダウンロード中';

  @override
  String get updateFailed => '更新に失敗しました';

  @override
  String get updateDownloadTest => 'アップデートのダウンロードテスト';

  @override
  String get liveStatusTest => 'ライブステータスカードのテスト';

  @override
  String get updateDownloadStarted =>
      'アップデートのダウンロードを開始しました。進行状況はダッシュボードで確認できます。';

  @override
  String get updateReady => 'アップデートの準備完了';

  @override
  String get updateReadyTip => 'アップデートをダウンロードしました。タップしてインストールします。';

  @override
  String get stopUpdateDownloadTip => 'アップデートのダウンロードを中止しますか？';

  @override
  String get forceRestartCoreAsk => 'コアを強制再起動しますか？';

  @override
  String get forceRestartCoreAskDesc => '進行中の接続は切断されます';

  @override
  String get stopUpdateDownloadDesc => 'ダウンロード済みの部分は削除されます';

  @override
  String get stopDownload => '中止';

  @override
  String get updateInstallFailed => '更新をインストールできませんでした。リリースページからダウンロードできます。';

  @override
  String get updateNotVerified => 'ダウンロードした更新を検証できませんでした。';

  @override
  String get updateRestartTip => '更新をインストールするため FlClash を終了し、完了後に再び起動します。';

  @override
  String get updateDownloadFailed => '更新をダウンロードできませんでした。';

  @override
  String get updateFileMissing => 'リリースに更新ファイルがありません。リリースページから手動でダウンロードしてください。';

  @override
  String get defaultNameserverDesc =>
      'ほかの DNS サーバーのドメイン名を解決します。IP アドレスのみ指定できます。';

  @override
  String get nameserverDesc =>
      '既定で使う DNS サーバーです。例：223.5.5.5、tls://1.1.1.1、https://dns.google/dns-query';

  @override
  String get fallbackDesc =>
      'フォールバックフィルターが Nameserver の結果を汚染とみなしたときは、こちらの結果を使います。';

  @override
  String get proxyServerNameserverDesc => 'プロキシサーバーのドメイン名の解決にのみ使います。';

  @override
  String get proxyServerNameserverPolicyDesc =>
      '一致したプロキシサーバーのドメイン名は、Proxy Server Nameserver より優先してここで指定した DNS サーバーを使います。';

  @override
  String get directNameserverDesc => '直接接続する通信のドメイン名を解決します。';

  @override
  String get nameserverPolicyDesc =>
      '一致したドメインは、Nameserver と Fallback より優先してここで指定した DNS サーバーを使います。';

  @override
  String get fakeipFilterDesc =>
      'これらのドメインには Fake-IP ではなく実際の IP を返します。whitelist モードでは、これらだけが Fake-IP を使います。';

  @override
  String get fallbackFilterGeositeDesc =>
      'これらの GeoSite カテゴリのドメインは、直接 Fallback で解決します。';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Nameserver がこれらの範囲の IP を返したときは、Fallback の結果を使います。';

  @override
  String get fallbackFilterDomainDesc => 'これらのドメインは、直接 Fallback で解決します。';

  @override
  String get liveStatus => 'リアルタイムの状態';

  @override
  String get coreStopped => 'コアが停止しました';

  @override
  String get coreStoppedDesc => 'アプリとコアの接続が切れました';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'アプリとコアの接続が切れました：$reason';
  }

  @override
  String get coreUnavailableTip => 'コアが動いていません。起動してからもう一度お試しください。';

  @override
  String mixedPortReset(Object value, Object port) {
    return '混合ポートを $value にはできないため、$port に戻しました';
  }

  @override
  String get restartCore => 'コアを再起動';

  @override
  String get installUpdate => 'アップデートをインストール';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$count 件中 $index 件目';
  }

  @override
  String get coreStarting => 'コアを起動中';

  @override
  String get coreStartingDesc => 'コアに接続しています';

  @override
  String get coreRunning => 'コアは実行中';

  @override
  String get coreRunningDesc => 'アプリはコアに接続されています';

  @override
  String get forceRestartCore => '強制再起動';

  @override
  String get configWarnings => '設定の警告';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '設定の読み込みで $count 件の警告',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'HTTPポート';

  @override
  String get dnsServer => 'DNS サーバー';

  @override
  String get serviceFaults => '起動できなかったサービス';

  @override
  String get faultAddressInUse => 'アドレスはすでに使用されています。';

  @override
  String get faultAddressNotAvailable => 'このデバイスにそのアドレスはありません。';

  @override
  String get faultPermissionDenied => '権限がありません。';

  @override
  String get tunStartFailed => 'TUN を起動できませんでした。今回の実行では再試行しません。';

  @override
  String get vpnPermissionNotGranted =>
      'VPN の権限が許可されなかったため、VPN は起動しませんでした。ほかのアプリが常時接続 VPN に設定されている場合も起動できません。';

  @override
  String get vpnServiceStartFailed => 'VPN サービスを起動できませんでした。';

  @override
  String get requestPath => 'パス';

  @override
  String get statusCode => 'ステータスコード';

  @override
  String get contentKind => '種類';

  @override
  String get httpRewritten => '書き換え済み';

  @override
  String get httpAnswerReject => '拒否';

  @override
  String get httpAnswerRedirect => 'リダイレクト';

  @override
  String get httpAnswerScript => 'スクリプト応答';

  @override
  String get httpBodyText => 'テキスト';

  @override
  String get httpBodyImage => '画像';

  @override
  String get regexReplace => '正規表現で置換';

  @override
  String get owningConnection => '所属する接続';

  @override
  String get selectHttpRequest => 'リクエストを選択';

  @override
  String get selectHttpRequestHint => 'リクエスト、レスポンス、所要時間がここに表示されます';

  @override
  String httpConditionShows(String count) {
    return '$count 件のリクエストに絞り込みます';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '現在のリクエストの$field';
  }

  @override
  String get httpConditionTip => '同じフィールドの条件はいずれか一つ、異なるフィールドの条件はすべてに一致します。';

  @override
  String get meshNetworks => 'メッシュネットワーク';

  @override
  String get enableTailscale => 'Tailscale を有効にする';

  @override
  String get tailnetOff => 'オフ';

  @override
  String get tailnetIdle => '起動後に接続';

  @override
  String get needsSignIn => 'ログインが必要';

  @override
  String get needsApproval => '承認待ち';

  @override
  String get tailnetFailed => 'エラー';

  @override
  String get localAddress => 'このデバイスのアドレス';

  @override
  String get meshTunOffNote => 'TUN がオフの場合、プロキシ対応アプリだけがこのネットワークにアクセスできます。';

  @override
  String get signIn => 'ログイン';

  @override
  String get exitNode => '出口ノード';

  @override
  String get acceptSubnetRoutes => 'サブネットルートを受け入れる';

  @override
  String get meshDevices => 'デバイス';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total オンライン';
  }

  @override
  String get meshExitNodeNote =>
      '出口ノードは、ルールやプロキシグループが TAILSCALE に向けた通信にのみ使われます。';

  @override
  String get meshSubnetBypassNote =>
      'プライベートアドレスをバイパス中は、10.0.0.0/8 と 192.168.0.0/16 のサブネットルートは FlClash を経由しません。';

  @override
  String get deviceName => 'デバイス名';

  @override
  String get controlServer => 'コントロールサーバー';

  @override
  String get authKey => '認証キー';

  @override
  String optionalUsesNamed(Object name) {
    return '任意。空欄なら $name';
  }

  @override
  String get optionalUsesOfficialControl => '任意。空欄なら Tailscale 公式';

  @override
  String get authKeyEmptyTip => '任意。空欄ならブラウザでログイン';

  @override
  String get advancedOptions => '詳細';

  @override
  String get ephemeralDevice => '一時的なデバイス';

  @override
  String get exitNodeLanAccess => '出口ノード使用中も LAN アクセスを許可';

  @override
  String get signOut => 'ログアウト';

  @override
  String get signOutTailscaleTip => '再度ログインするまで、このデバイスは tailnet から外れます。';

  @override
  String onlineDevices(Object count) {
    return 'オンライン $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'オフライン $count';
  }

  @override
  String lastSeenAt(Object time) {
    return '最終接続 $time';
  }

  @override
  String get subnetRoutes => 'サブネットルート';

  @override
  String get keyExpiry => 'キーの有効期限';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return '$via 経由で中継';
  }

  @override
  String pingViaPeer(Object via) {
    return 'ピア $via 経由で中継';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale に接続しました';

  @override
  String get tailnetConnectingTitle => 'Tailscale に接続中';

  @override
  String get tailnetConnectingDesc => 'コントロールサーバーからネットワーク情報を取得しています。';

  @override
  String get tailnetSignInTitle => 'Tailscale へのログインが必要です';

  @override
  String get tailnetSignInDesc => 'ブラウザでログインすると自動的に接続します。';

  @override
  String get tailnetApprovalTitle => '管理者の承認を待っています';

  @override
  String get tailnetApprovalDesc => 'ログイン済みです。管理者がこのデバイスを承認すると接続します。';

  @override
  String get tailnetFailedTitle => 'Tailscale に接続できませんでした';

  @override
  String get manage => '管理';

  @override
  String get notSignedIn => '未ログイン';

  @override
  String thisDeviceAddress(Object address) {
    return 'このデバイス $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return '出口ノード：$name';
  }

  @override
  String get updateRequiredTitle => 'アップデートが必要です';

  @override
  String get updateRequiredDesc =>
      'このバージョンはサポートされていません。続行するには FlClash をアップデートしてください。';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · セキュリティリスク検出';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return '安全スコア $score/100（重大リスク $count 件）。確認して保護してください。';
  }

  @override
  String get securityAuditTitle => 'VPN セキュリティ診断';

  @override
  String get securityAuditSubtitle => 'MITM、Hosts 改ざん、暗号化なしノードや漏洩リスクを診断';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — 詳細確認とワンタップ保護';
  }

  @override
  String get securityLevelSafe => '安全';

  @override
  String get securityLevelCaution => '注意';

  @override
  String get securityLevelDanger => '危険';

  @override
  String get securityLevelTrusted => '信頼済み';

  @override
  String get securityRescan => 'プロファイルを再スキャン';

  @override
  String get securityScannedCounts => 'スキャン対象';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies ノード · $rules ルール';
  }

  @override
  String get securityAutoHarden => '今すぐ保護を強化';

  @override
  String get securityAutoHardenDesc => 'LAN/外部制御を閉じ、暗号化DoH DNSと最高プライバシー保護を適用';

  @override
  String get securityAutoHardenApplied => '現在の設定にセキュリティ強化を適用しました';

  @override
  String get securityTrustProfile => 'このプロファイルを信頼して今後表示しない';

  @override
  String get securityTrustProfileDesc => '繰り返し警告をミュートします（MITM や重要ホスト偽装は引き続き警告）';

  @override
  String get securityTrustedProfileTitle => '信頼済みプロファイル（繰り返し警告オフ）';

  @override
  String get securityTrustedProfileDesc => 'タップしてこのプロファイルの標準セキュリティ警告を復元';

  @override
  String get securityTrustApplied => '信頼済みとしてマークし繰り返し警告をオフにしました';

  @override
  String get securityUntrustApplied => '標準のセキュリティ警告を復元しました';

  @override
  String get securityFindingsTitle => 'セキュリティ診断結果';

  @override
  String get securityNoRisksTitle => '危険な設定は見つかりませんでした';

  @override
  String get securityNoRisksDesc =>
      'MITM復号、Hosts改ざん、制御ポート公開、平文プロキシの脅威は検出されませんでした。';

  @override
  String get securityFindingMitmTitle => 'HTTPS 復号 (MITM) が有効です';

  @override
  String get securityFindingMitmDesc => 'TLS 復号やキャプチャが有効で、パスワード等が傍受される恐れがあります。';

  @override
  String get securityFindingControllerTitle => '外部コントローラーが無防備に公開されています';

  @override
  String get securityFindingControllerDesc =>
      '制御 API がローカル外に公開または認証なしのため外部操作の恐れがあります。';

  @override
  String get securityFindingHostsTitle => 'Hosts で銀行・アカウントドメインが改ざんされています';

  @override
  String get securityFindingHostsDesc => '静的 Hosts 設定が重要なドメインを不審な IP へ誘導しています。';

  @override
  String get securityFindingPlaintextTitle => '暗号化なし・脆弱な暗号のノードがあります';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '$count 件のノードが TLS なしまたは脆弱な暗号を使用しています。';
  }

  @override
  String get securityFindingSkipVerifyTitle => 'TLS 証明書検証が無効になっています';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count 件のノードが証明書検証をスキップしており中間者攻撃の恐れがあります。';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      '4G / SNI トンネルノード（ポート 80 WS またはカスタム SNI）';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count 個のノードが 4G/SNI トンネル構成です。機密通信ではポート 443 TLS ノードを推奨します。';
  }

  @override
  String get securityFindingHttpSubTitle => 'サブスクリプション URL が非暗号化 HTTP です';

  @override
  String get securityFindingHttpSubDesc =>
      'HTTP 経由で設定を取得するため、通信経路上で改ざんされる恐れがあります。';

  @override
  String get securityFindingHttpProviderTitle => '外部プロバイダーが非暗号化 HTTP を使用しています';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count 件の外部リソースが HTTP で取得されています。';
  }

  @override
  String get securityFindingAllowLanTitle => 'プロファイルで LAN 共有が有効になっています';

  @override
  String get securityFindingAllowLanDesc =>
      '同じ Wi-Fi 内の他端末からローカルプロキシに接続できる状態です。';

  @override
  String get securityFindingLanRouteTitle => 'プライベート LAN 通信がプロキシ経由に設定されています';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '$count 件のルールがプライベート IP 通信を外部プロキシへ転送しています。';
  }

  @override
  String get securityFindingPlainDnsTitle => '暗号化されないカスタム DNS が指定されています';

  @override
  String get securityFindingPlainDnsDesc =>
      'DoH/DoT 暗号化がないためアクセス先ドメインが記録される恐れがあります。';

  @override
  String get securityFindingUnscannedTitle => 'プロファイルを完全にスキャンできませんでした';

  @override
  String get securityFindingUnscannedDesc =>
      'プロファイルの YAML が破損しているか 4 MB の上限を超えています。信頼する前に手動で確認してください。';

  @override
  String get smartHubTitle => 'Smart Hub';

  @override
  String get smartHubSubtitle => 'プリセット、診断、速度テスト、プラン管理、ポータル同期';

  @override
  String get smartPresetsSection => 'クイックプリセットと保護';

  @override
  String get smartDiagnosticsSection => '診断とツール';

  @override
  String get smartAccountSection => 'サブスクリプションとアカウント';

  @override
  String get optimize4gPreset => '4G/5G モバイル最適化';

  @override
  String get optimize4gPresetDesc =>
      'QUIC UDP 443/853を遮断してTCPへ移行、グローバルモード、MTU 1400、IPv6/H3無効 · VPN再起動';

  @override
  String get optimize4gAppliedTip => '4G/5G モバイル最適化を適用しました';

  @override
  String get speedBoostPreset => 'SpeedBoost';

  @override
  String get speedBoostPresetDesc => 'TCP 並行接続、統合遅延テスト、BBR 輻輳制御を有効化';

  @override
  String get speedBoostAppliedTip => 'SpeedBoost を適用しました';

  @override
  String get adBlockShieldTitle => '広告・トラッカーシールド';

  @override
  String get adBlockShieldDesc => '既知の広告・テレメトリドメインを安全なルールでブロック';

  @override
  String get adBlockShieldAppliedTip => '広告・トラッカーシールドを有効にしました';

  @override
  String get adBlockShieldDisabledTip => '広告・トラッカーシールドを無効にしました';

  @override
  String get smartFailoverTitle => 'スマートフェイルオーバー';

  @override
  String get smartFailoverDesc => '通信の停滞を受動的に検出し、最速のバックアップノードへ切替';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return '前回の切替: $from -> $to';
  }

  @override
  String get privacyScreenShield => 'プライバシー画面保護';

  @override
  String get privacyScreenShieldDesc => 'スクリーンショットやアプリ履歴から画面内容を隠します';

  @override
  String get customSniSection => 'カスタム SNI 上書き';

  @override
  String get customSniHostLabel => 'SNI ホスト名';

  @override
  String get customSniApply => 'SNI 上書きを適用';

  @override
  String get customSniClear => 'SNI 上書きをクリア';

  @override
  String customSniAppliedTip(Object host) {
    return 'カスタム SNI を $host に設定しました';
  }

  @override
  String get customSniClearedTip => 'カスタム SNI 上書きをクリアしました';

  @override
  String get customSniInvalidTip => '有効なドメインホスト名を入力してください（IP アドレス不可）';

  @override
  String get customSniOversizedWarning =>
      'プロファイルが 4 MB を超えるため、安全のため SNI 上書きをスキップしました。';

  @override
  String get speedtestTitle => '現在のノード速度テスト';

  @override
  String get speedtestSubtitle => '現在のプロキシ経由で実ダウンロード速度と TTFB を計測';

  @override
  String get speedtestRun => 'テスト開始';

  @override
  String get speedtestRunning => '現在の接続を計測中...';

  @override
  String get speedtestVpnRequired => '速度テストを実行する前に VPN を開始してください';

  @override
  String get speedtestThroughputLabel => 'ダウンロード速度';

  @override
  String get speedtestTtfbLabel => '初回応答 (TTFB)';

  @override
  String get speedtestTransferredLabel => '転送量';

  @override
  String get speedtestEndpointLabel => 'テスト先';

  @override
  String get speedtestFailedLabel => '速度テスト失敗';

  @override
  String get speedtestActiveNote =>
      '選択中のノードを変更せずに現在の接続速度を計測します。複数ノードのバックグラウンド計測は今後のリリースで予定されています。';

  @override
  String get leakCheckTitle => 'DNS・IP リーク診断';

  @override
  String get leakCheckDesc => 'トンネル IP と直接 IP、暗号化 DNS、IPv6 分離を確認';

  @override
  String get leakCheckProtected => '保護中（トンネル有効）';

  @override
  String get leakCheckExposed => '未分離 / 直接接続';

  @override
  String get leakCheckTunnelIp => 'トンネル出口 IP';

  @override
  String get leakCheckDirectIp => '直接回線 IP';

  @override
  String get leakCheckDnsStatus => '暗号化 DNS / Fake-IP';

  @override
  String get leakCheckDnsSafe => '有効（保護中）';

  @override
  String get leakCheckDnsWarn => '未暗号化または無効';

  @override
  String get leakCheckIpv6Safe => 'IPv6 リークは検出されませんでした';

  @override
  String get leakCheckIpv6Warn => 'IPv6 が直接接続と一致しています';

  @override
  String get leakCheckWebRtcNote =>
      'ローカルインターフェース露出を防ぐため、暗号化 DNS と併せてブラウザの WebRTC プライバシー設定もご利用ください。';

  @override
  String get dataPlanTitle => 'データプランと残量';

  @override
  String get dataPlanSubtitle => 'データ残量、有効期限カウントダウン、通知を管理';

  @override
  String get dataPlanNoSubscription => '現在のプロファイルにサブスクリプション残量情報がありません';

  @override
  String get dataPlanRemainingLabel => '残りデータ量';

  @override
  String get dataPlanCountdownLabel => '残り期間';

  @override
  String get dataPlanDailyBudgetLabel => '1日あたりの目安';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / 日';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return '残り $days 日';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return '残り $hours 時間';
  }

  @override
  String get dataPlanExpired => '期限切れ';

  @override
  String get expiryAlertsToggle => '期限・残量アラート';

  @override
  String get expiryAlertsToggleDesc => '有効期限や残量低下の前に通知します';

  @override
  String get dataPlanOpenUsage => '詳細な通信量を表示';

  @override
  String get dataPlanOpenUsageDesc => 'アプリ別・ドメイン別・ノード別の通信量を確認';

  @override
  String get portalAccountTitle => 'ポータルアカウント同期';

  @override
  String get portalAccountSubtitle => 'ログインして残量・デバイス数・セッションを同期';

  @override
  String get portalAccountSync => 'ポータルアカウントを連携';

  @override
  String get portalConnectSubtitle => 'パネルを連携してサブスクリプション情報を更新';

  @override
  String portalConnectedAs(Object email) {
    return '$email で連携中';
  }

  @override
  String get portalOriginLabel => 'ポータル URL';

  @override
  String get portalEmailLabel => 'メールアドレス';

  @override
  String get portalPasswordLabel => 'パスワード';

  @override
  String get portalRememberLogin => 'URL とメールを記憶';

  @override
  String get portalRememberLoginDesc => 'URL とメールのみ保存します（パスワードは保存されません）';

  @override
  String get portalSecurityFooter =>
      'パスワードはログイン時のみ使用され、ディスクには保存されません。ローカルにはセッショントークンのみ保存されます。';

  @override
  String get portalSignInSync => 'ログインして同期';

  @override
  String get portalSigningIn => 'ログイン中...';

  @override
  String get portalRefreshSync => 'プランとセッションを更新';

  @override
  String get portalDisconnect => 'ポータル連携を解除';

  @override
  String get portalConnectedTip => 'ポータルアカウントを連携・同期しました';

  @override
  String get portalDisconnectedTip => '連携を解除し、保存済み入力を消去しました';

  @override
  String get portalSessionExpired => 'ポータルセッションの期限が切れました。再ログインしてください';

  @override
  String get portalInvalidUrl => '有効な http:// または https:// URL を入力してください';

  @override
  String get portalInvalidEmail => '有効なメールアドレスを入力してください';

  @override
  String get portalNoUrlReturned => 'ログインしましたが、サブスクリプション URL が返されませんでした';

  @override
  String get portalPlanName => 'プラン';

  @override
  String get portalDevicesLabel => 'デバイス';

  @override
  String get portalResetDayLabel => 'リセット日';

  @override
  String portalResetDayValue(Object day) {
    return '毎月 $day 日';
  }

  @override
  String get portalCopySubLink => 'サブスクリプション URL をコピー';

  @override
  String portalActiveSessionsTitle(Object count) {
    return 'アクティブなセッション ($count)';
  }

  @override
  String get portalNoActiveSessions => 'このポータルからアクティブなセッション情報はありません';

  @override
  String get portalQuickActions => 'ポータルショートカット';

  @override
  String get portalOpenPlans => 'プラン・更新';

  @override
  String get portalOpenOrders => '注文履歴';

  @override
  String get portalOpenInvite => '紹介プログラム';

  @override
  String get portalOpenTickets => 'サポートチケット';

  @override
  String get bankPrivacyTitle => 'バンキング保護';

  @override
  String get bankPrivacySubtitle => '銀行アプリを開く前にデバッグ設定を隠す';

  @override
  String get bankPrivacyStatusSafe => '保護中 · デバッグ非表示';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return '露出中（$count 件有効）';
  }

  @override
  String get bankPrivacyPermissionLabel => 'システム権限';

  @override
  String get bankPrivacyPermissionGranted => '許可済み';

  @override
  String get bankPrivacyPermissionMissing => '初回設定が必要';

  @override
  String get bankPrivacyToggleTitle => '銀行向けにデバッグを隠す';

  @override
  String get bankPrivacyToggleDescOn => 'デバッグを非表示にしています。完了後にオフにすると復元されます';

  @override
  String get bankPrivacyToggleDescOff => '銀行アプリ利用前に USB・ワイヤレスデバッグを一時オフにします';

  @override
  String get bankPrivacySetupSection => '初回権限セットアップ';

  @override
  String get bankPrivacySetupDesc =>
      'PC の ADB または許可済みシェルから次のコマンドを 1 回実行すると、開発者向けオプションを自動切替できます。';

  @override
  String get bankPrivacyCopyAdbCommand => 'ADB コマンドをコピー';

  @override
  String get bankPrivacyCopyShellCommand => 'シェルコマンドをコピー';

  @override
  String get bankPrivacyRecheckPermission => '権限を再確認';

  @override
  String get bankPrivacyFlagsSection => '開発者フラグ';

  @override
  String get bankPrivacyFlagUsb => 'USB デバッグ';

  @override
  String get bankPrivacyFlagWifi => 'ワイヤレスデバッグ';

  @override
  String get bankPrivacyFlagDev => '開発者向けオプション';

  @override
  String get bankPrivacyFlagOn => 'オン';

  @override
  String get bankPrivacyFlagHidden => '非表示';

  @override
  String get bankPrivacyOpenDevSettings => '開発者向けオプションを開く';

  @override
  String get tetherHubTitle => 'VPN 共有ハブ';

  @override
  String get tetherHubSubtitle => 'Wi-Fi/LAN プロキシと QR コードで VPN を共有';

  @override
  String get tetherRefreshIp => 'LAN IP を更新';

  @override
  String get tetherStatusReady => 'LAN 端末から接続可能';

  @override
  String get tetherStatusLanOff => 'LAN 許可がオフです';

  @override
  String get tetherStatusNoIp => '有効な LAN IPv4 が見つかりません';

  @override
  String get tetherAllowLanDesc =>
      'ローカルネットワーク上の端末からの HTTP / SOCKS5 プロキシ接続を受け入れます';

  @override
  String get tetherAllowLanEnabledTip => 'LAN プロキシ共有を有効にしました';

  @override
  String get tetherAllowLanDisabledTip => 'LAN プロキシ共有を無効にしました';

  @override
  String get tetherAllowLanApplyErrorTitle => 'LAN 許可を適用できませんでした';

  @override
  String get tetherAllowLanApplyError => 'コアへの設定適用に失敗しました。以前の設定を復元しました。';

  @override
  String get tetherEndpointSection => 'LAN プロキシ接続先';

  @override
  String get tetherInterfaceIpLabel => 'LAN インターフェース IP';

  @override
  String get tetherHostIpLabel => 'ホスト IP';

  @override
  String get tetherPortLabel => 'ポート';

  @override
  String get tetherProxyUrlLabel => 'HTTP プロキシ URL';

  @override
  String get tetherNoLanAddressTitle => 'LAN IPv4 アドレスが検出されません';

  @override
  String get tetherNoLanAddressDesc =>
      'Wi-Fi、有線 LAN に接続するか端末のテザリングを有効にして更新してください。';

  @override
  String get tetherShowQrButton => 'QR を表示';

  @override
  String get tetherCopyEndpoint => '接続先をコピー';

  @override
  String get tetherRoadmapSection => 'フェーズ 2 ロードマップ';

  @override
  String get tetherPhase2InfoTitle => 'プロキシ不要の TUN テザリングはフェーズ 2 で対応予定';

  @override
  String get tetherPhase2InfoDesc =>
      'LAN HTTP / SOCKS5 プロキシ共有はすべての端末ですぐに利用できます。プロキシ設定不要の透過 TUN テザリングは、カスタム Rust コアを採用するフェーズ 2 で提供予定です。';

  @override
  String get tetherQrTitle => 'LAN プロキシ QR';

  @override
  String get tetherQrScanHint => '同じネットワーク上の別端末でこのプロキシをスキャンまたはコピーしてください';

  @override
  String get tetherGuideSection => 'クライアント設定';

  @override
  String get tetherGuideMobileTitle => 'iOS / Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Wi-Fi 設定 -> 手動プロキシ -> ホスト $host / ポート $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows / macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return 'ネットワークプロキシ設定 -> 手動 HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote =>
      '両方の端末が同じ Wi-Fi、LAN、またはテザリングに接続され、LAN 許可がオンである必要があります。';

  @override
  String get quickControlCenter => 'Control Center';

  @override
  String get dailyTraffic => '日別トラフィック';

  @override
  String get dailyTrafficDesc => '日ごとの通信量をローカルに最大400日記録します';

  @override
  String get dailyTrafficToday => '今日';

  @override
  String get dailyTraffic7Days => '7日間';

  @override
  String get dailyTraffic30Days => '30日間';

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
    return '直近$count日間の日別トラフィックグラフ、最大 $peak';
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
  String get dailyTrafficRecord => '400日間の日別統計を記録';

  @override
  String get dailyTrafficRecordDesc => 'ダッシュボード表示用に日別合計を保存します';

  @override
  String get dailyTrafficClearHistory => 'Clear Traffic History';

  @override
  String get clearDailyTraffic => '履歴をリセット';

  @override
  String get clearDailyTrafficConfirm => '保存された400日間のトラフィック履歴をすべて削除しますか？';

  @override
  String get dailyTrafficClearedTip => 'Cleared daily traffic history';

  @override
  String get quotaExhaustedHint => 'データ上限到達または期限切れ';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '$avg/日 · 期限まで十分';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '$avg/日 · 残り約 $days 日';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return '平均 $avg/日';
  }

  @override
  String get appTrafficTitle => 'アプリ別ネットワーク使用量';

  @override
  String get appTrafficSubtitle => 'アイコン付きで各アプリの通信量とリアルタイム速度を表示';

  @override
  String get appTrafficRefresh => '更新';

  @override
  String get appTrafficReset => 'セッション計測をリセット';

  @override
  String get appTrafficResetDone => 'このセッションのアプリ別通信量をリセットしました';

  @override
  String get appTrafficSystemTraffic => 'システム / その他';

  @override
  String appTrafficActiveApps(Object count) {
    return '$count 個のアプリが通信中';
  }

  @override
  String get appTrafficSortSpeed => '現在の速度順';

  @override
  String get appTrafficSortTotal => '合計通信量順';

  @override
  String get appTrafficListTitle => 'アプリ別の内訳';

  @override
  String get appTrafficEmptyTitle => 'アプリの通信データはまだありません';

  @override
  String get appTrafficEmptyDesc => 'VPN をオンにすると各アプリの通信速度と使用量が表示されます。';

  @override
  String get appTrafficIdle => '待機中';

  @override
  String appTrafficConns(Object count) {
    return '$count 接続';
  }

  @override
  String get dashboardCarrierBankTitle => 'データプランとバンキング保護';

  @override
  String get dashboardCarrierBankDesc => 'データプランの残量確認と銀行アプリ向けワンタップデバッグ保護';

  @override
  String get dashboardCarrierBankToggleTitle => 'デバッグを隠す（銀行）';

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
  String get updateVerifying => 'アップデートを検証中';

  @override
  String get updateVerifyingDesc => '整合性のため SHA-256 署名を確認しています...';

  @override
  String get updateInstalling => 'アップデートをインストール中';

  @override
  String get updateInstallingDesc =>
      'システムの確認画面でインストールを完了してください。完了後、APK は自動的に削除されます。';

  @override
  String get updateReadyAutoCleanDesc => '検証済みで準備完了です。更新後、APK は自動的に削除されます。';

  @override
  String get updateDeleteFile => 'APK を削除';

  @override
  String get updateInstallNow => '今すぐインストール';

  @override
  String get adbNotPairedStatus => 'Not paired';

  @override
  String get adbPairCodeLabel => '6-digit Pairing Code';

  @override
  String get adbPairHostLabel => 'IP / Host (optional)';

  @override
  String get adbPairInvalidCode => 'Enter a valid 6-digit pairing code';

  @override
  String get adbPairManualToggle => '手動ペアリング入力 (予備)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return 'Detected $host:$port — pull down notification to enter 6-digit code';
  }

  @override
  String get adbPairNotificationShown =>
      '通知バーで自動検出中 — ワイヤレスデバッグからペア設定コードを開いてください';

  @override
  String get adbPairOpenSettings => 'Open Wireless Debugging Settings';

  @override
  String get adbPairPortLabel => 'Pairing Port (optional)';

  @override
  String get adbPairShowNotification => '自動検出ペアリング通知を開始';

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
  String get autoStartOnBoot => '端末起動時に自動開始';

  @override
  String get autoStartOnBootDesc => '再起動後に VPN を自動的に開始します';

  @override
  String get autoTestAfterSubUpdate =>
      'Auto ping servers after subscription update';

  @override
  String get autoTestAfterSubUpdateDesc =>
      'Wait 2s after profile refresh then measure latencies automatically when connected';

  @override
  String get autoVpnOffWifi => 'Wi-Fi 接続時に自動切断';

  @override
  String get autoVpnOffWifiDesc => 'Wi-Fi が利用可能になると自動で VPN を停止します';

  @override
  String get autoVpnOnCellular => 'モバイル通信 (4G/5G) で自動接続';

  @override
  String get autoVpnOnCellularDesc => 'モバイルデータ通信へ切り替わると自動でVPN接続します';

  @override
  String get autoVpnOnUntrustedWifi => 'Auto-connect VPN on untrusted Wi-Fi';

  @override
  String get autoVpnOnUntrustedWifiDesc =>
      'Automatically enable VPN whenever joining a Wi-Fi not in your Trusted list';

  @override
  String get autoVpnSectionDesc =>
      '位置情報権限なしでネットワーク変化を検知します。手動操作後45秒間は自動切替を一時停止します。';

  @override
  String get autoVpnSectionTitle => '自動VPNと起動設定';

  @override
  String get autoVpnTrustedWifiOnly => 'Auto-disconnect only on Trusted Wi-Fi';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      'Keep VPN active on public Wi-Fi; auto-stop only on Wi-Fi SSIDs listed below';

  @override
  String get automationSectionTitle => 'Automation & Smart Defaults';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      '初回のみワイヤレスデバッグのペアリング（またはShizuku/Root）が必要です';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      'VPN・ADB・Rootなしでいつでも開発者設定を切り替えられるよう許可します';

  @override
  String get bankPrivacyGrantAutoTitle => '初回権限を付与（1回のみ必要）';

  @override
  String get batteryUnrestrictedDesc => '画面ロック時に VPN やテザリングが強制終了されないようにします';

  @override
  String get batteryUnrestrictedTitle => 'バックグラウンド維持（バッテリー制限なし）';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return 'SNI $host をプロファイルに適用しました (Reality は維持)。';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return '「$host」を現在のプロファイルに適用';
  }

  @override
  String get carrierCustomHostDnsRow => '4G DNS名前解決';

  @override
  String get carrierCustomHostHttpRow => 'HTTP 80 ポート';

  @override
  String get carrierCustomHostInvalid => '有効なドメインを入力してください (例: m.tiktok.com)';

  @override
  String get carrierCustomHostLabel => 'ドメイン / SNI';

  @override
  String get carrierCustomHostNoCellular => '有効な4G/5Gモバイル回線が見つかりません。';

  @override
  String get carrierCustomHostRun => '4G回線から直接テスト';

  @override
  String get carrierCustomHostRunning => '4G回線でテスト中...';

  @override
  String get carrierCustomHostSection => 'カスタム 4G SNI / ホスト疎通テスト';

  @override
  String get carrierCustomHostTlsRow => 'TLS 443 ハンドシェイク';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => 'キャリアデータプラン';

  @override
  String get carrierPlanLienQuan => 'Arena of Valor (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => '通常ノード';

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
  String get carrierProbeAutoMatch => '一致するノードを自動選択';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return '一致ノード $node に切り替えました';
  }

  @override
  String get carrierProbeBlocked => '遮断';

  @override
  String get carrierProbeCarrierLabel => '通信キャリア';

  @override
  String get carrierProbeNoMatchingNode => '現在のプロファイルに一致するノードがありません';

  @override
  String get carrierProbeNodesSection => 'プラン別プロファイルノード';

  @override
  String carrierProbeReachableMs(Object ms) {
    return '疎通 · ${ms}ms';
  }

  @override
  String get carrierProbeRun => '4G SIM プランを今すぐスキャン';

  @override
  String get carrierProbeRunning => '4G キャリアプランを検出中...';

  @override
  String get carrierProbeStatusAllBlocked =>
      'ポート 443・80 のいずれでも対象プランのホストに到達できません';

  @override
  String get carrierProbeStatusGeneralData => '通常 4G データ通信が有効（全ホスト到達可）';

  @override
  String get carrierProbeStatusNoCellular =>
      'モバイルデータ通信オフ — 4G をオンにしてスキャンしてください';

  @override
  String get carrierProbeStatusPlanHosts => '4G/5G でプラン対象サービスホストに到達可能';

  @override
  String get carrierProbeSubtitle =>
      '4G 回線で対象プラン（TikTok・YouTube・Garena・TV360 等）を検出し一致ノードを選択';

  @override
  String get carrierProbeTitle => 'SIM データプラン診断・ノード選択';

  @override
  String get delayTestConcurrency => 'Ping同時測定数';

  @override
  String delayTestConcurrencySlots(int count) {
    return '同時 $count ノード';
  }

  @override
  String get hideTimeoutProxiesDesc =>
      'Keep proxy list clean by hiding unreachable nodes';

  @override
  String get homeWidgetAddDesc => 'ホーム画面で速度・ワンタップ切替・端末数・期限・安全状態を確認';

  @override
  String get homeWidgetAddTitle => 'ホーム画面ウィジェットを追加';

  @override
  String get homeWidgetPinFallback => 'ホーム画面を長押し → ウィジェット → FlClash を配置してください';

  @override
  String get homeWidgetPinRequested => 'ホーム画面への FlClash ウィジェット追加を承認してください';

  @override
  String hotspotCopiedTip(Object address) {
    return 'プロキシアドレスをコピーしました: $address';
  }

  @override
  String get hotspotLanProxy => 'テザリング用 LAN プロキシを共有';

  @override
  String get hotspotLanProxyDesc => 'Root なしで接続端末からプロキシを利用できるようにします';

  @override
  String get hotspotProxyAddress => 'プロキシアドレス (タップでコピー)';

  @override
  String get hotspotRootEnabledTip => 'Root テザリング共有を有効にしました';

  @override
  String get hotspotRootFailed =>
      'Root 共有を有効にできません。VPN TUN、Wi-Fi ホットスポット、su 権限を確認してください。';

  @override
  String get hotspotRootShare => '透過テザリングトンネル (Root)';

  @override
  String get hotspotRootShareDesc => 'iptables と su を使用してテザリング通信を TUN へ直接転送します';

  @override
  String get hotspotSectionDesc =>
      '非 Root では LAN プロキシ共有、Root では TUN 経由の透過転送を行います。';

  @override
  String get hotspotSectionTitle => 'テザリング VPN 共有';

  @override
  String get mtuPreset4gVn => '1400 · 4G/5G 推奨';

  @override
  String get mtuPresetCustom => 'カスタム...';

  @override
  String get mtuPresetIpv6Min => '1280 · IPv6 最小値（高互換性）';

  @override
  String get mtuPresetJumbo => '9000 · ジャンボフレーム';

  @override
  String get mtuPresetStandard => '1500 · 標準 MTU';

  @override
  String get networkAutoSwitchDesc =>
      '4G 接続時は一致する最速プランノードへ自動切替し、Wi-Fi 復帰時は通常ノードへ戻します';

  @override
  String get networkAutoSwitchTitle => 'ネットワーク別自動ノード切替 (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => 'メーカー別互換設定';

  @override
  String get oemHuaweiGuideDesc =>
      '開発者向けオプションで「充電専用モードでADBデバッグを許可」を有効にし、FlClashのバッテリー自動管理をオフにしてください。';

  @override
  String get oemHuaweiGuideTitle => 'Huawei / Honor (EMUI & MagicOS)';

  @override
  String get oemOpenBackgroundSettings => 'メーカーのバックグラウンド・バッテリー設定を開く';

  @override
  String get oemOppoVivoGuideDesc => '開発者向けオプション最下部の「権限の監視を無効にする」をオンにしてください。';

  @override
  String get oemOppoVivoGuideTitle => 'OPPO / Realme / Vivo (ColorOS・OriginOS)';

  @override
  String get oemSamsungGuideDesc =>
      'FlClashのバッテリー設定を「制限なし」にし、「スリープしないアプリ」に追加すると、画面消灯中もテザリングが維持されます。';

  @override
  String get oemSamsungGuideTitle => 'Samsung Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      'Phone Masterで自動起動を有効にし、ホットスポットサービスが終了されないようADBと開発者向けオプションを維持してください。';

  @override
  String get oemTranssionGuideTitle => 'Tecno / Infinix / itel (HiOS & XOS)';

  @override
  String get oemXiaomiGuideDesc => '開発者向けオプションで「USB デバッグ（セキュリティ設定）」もオンにしてください。';

  @override
  String get oemXiaomiGuideTitle => 'Xiaomi / Redmi / POCO (MIUI・HyperOS)';

  @override
  String get securitySectionFooter =>
      '制御APIはローカルのみ待機しランダム鍵で保護されます。画面保護はマルチタスクのプレビューを隠します。';

  @override
  String get securitySectionTitle => 'セキュリティとプライバシー';

  @override
  String get systemKillSwitch => 'システム VPN キルスイッチ';

  @override
  String get systemKillSwitchDesc =>
      'Android の VPN 設定を開き、常時接続と VPN なしの接続をブロックを有効化します';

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
      'ローカルネットワークの権限が拒否されたため gvisor スタックを使用します。LAN にはアクセスできません。';

  @override
  String get geodataLoader => 'Geo低メモリモード';

  @override
  String get stackMode => 'スタックモード';

  @override
  String get sourceIp => '送信元IP';

  @override
  String get restartCoreTip => 'コアを再起動してもよろしいですか？';

  @override
  String get forceRestartCoreTip => 'コアを強制再起動してもよろしいですか？';

  @override
  String get ipQualityLevel => 'レベル';

  @override
  String get ipFlags => '検出';

  @override
  String get ipQualitySource => '採用したソース';

  @override
  String get congestionControllerDesc => 'TCP 輻輳制御は mips スタックでのみ有効です。';

  @override
  String get ipQualityShort => '品質';

  @override
  String get totalDownload => 'ダウンロード量';

  @override
  String get totalUpload => 'アップロード量';

  @override
  String get editDashboard => 'ダッシュボードを編集';

  @override
  String get mitmSkipHttpRulePolicy =>
      'URL-REGEX と USER-AGENT のルールは REJECT 系のポリシーのみ使えます';

  @override
  String get mitmSkipConditional => '条件付きの書き換えには対応していません';

  @override
  String get mitmSkipNotDownloaded => 'ファイルがまだダウンロードされていません';

  @override
  String get batchLineInputTip => '1 行に 1 項目';

  @override
  String updateCleanedTip(Object version, Object size) {
    return 'v$version に更新し、インストーラー APK ($size) を削除しました。';
  }

  @override
  String get selectFastestProxy => '最速ノードを選択';

  @override
  String get autoFailover => '切断時に自動切替';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return '最速ノードに切り替えました: $proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return '接続不良のため $proxy ($delay) に自動切替しました';
  }

  @override
  String get noAvailableProxyTip => '応答するノードが見つかりません';

  @override
  String get optimize4gTitle => '4G・グローバル最適化';

  @override
  String get optimize4gPresetFooter =>
      'プロキシ経由 DNS と純粋 TUN MTU 1400 を使い、UDP 443/853 を即座に TCP へ切替えます。';

  @override
  String get versionGateTitle => 'アップデートが必要です';

  @override
  String get versionGateDefaultDesc => 'このバージョンはサポート終了しました。FlClash を更新してください。';

  @override
  String get versionGateDownload => 'アップデートを入手';

  @override
  String get versionGateRetry => '再確認';

  @override
  String get bypassEssentialApps => '銀行・行政アプリをバイパス';

  @override
  String bypassEssentialAppsTip(Object count) {
    return '$count 個の主要銀行・行政アプリに VPN バイパスを適用しました';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return 'サブスクリプションの残量が少なくなっています（残り約 $percent%）';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return '現在のサブスクリプションは約 $days 日で期限切れになります';
  }

  @override
  String get subExpiredOrExhaustedWarning => '現在のサブスクリプションは期限切れまたは上限に達しました';

  @override
  String get activeDevices => '稼働中のデバイス';

  @override
  String devicesShort(Object value) {
    return '$value 台';
  }

  @override
  String get devicesNotReported => 'プランから未通知';

  @override
  String get openPlanPortal => 'プラン管理ページを開く';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return '稼働デバイス数 ($online/$limit) が上限を超えています';
  }

  @override
  String get quotaForecast => 'データ使用予測';

  @override
  String quotaDailyBudget(Object budget) {
    return '目安上限 ~$budget/日';
  }

  @override
  String get smartHealthTitle => '接続ヘルス';

  @override
  String get smartHealthExcellent => '非常に良好';

  @override
  String get smartHealthStable => '安定';

  @override
  String get smartHealthAttention => '要確認';

  @override
  String get smartHealthStopped => 'VPN 停止中';

  @override
  String get smartSelfHealTitle => '1タップ自己修復';

  @override
  String get smartSelfHealDesc => 'DNS を消去し使用中ノードのみ確認、応答なし時のみ切替';

  @override
  String get smartSelfHealRun => '修復を実行';

  @override
  String get smartSelfHealRunning => '修復中...';

  @override
  String get smartHealStartVpnFirst => '先に VPN を開始してから実行してください';

  @override
  String get smartHealStepClean => 'ステップ 1/4: DNS と停滞接続を整理中...';

  @override
  String get smartHealStepProbe => 'ステップ 2/4: 現在のノードを確認中...';

  @override
  String get smartHealStepFallback => 'ステップ 3/4: 応答する代替ノードを探索中...';

  @override
  String get smartHealStepVerify => 'ステップ 4/4: 単一セッションを確認中...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return 'ノード $node は正常です ($delay)';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return '安定ノード $node に切り替えました';
  }

  @override
  String get smartHealDoneFailed => 'ノードを確認できませんでした。サブスクリプションを更新してください。';

  @override
  String get smartFootprintTitle => 'この端末のセッション';

  @override
  String get smartFootprintIdle => '待機中 (VPN オフ)';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1 ノード ($node) · $count 接続';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return '$nodes ノードが同時稼働中 ($count 接続)';
  }

  @override
  String get smartFootprintCleanup => '接続を 1 ノードに整理';

  @override
  String get smartFootprintCleanedTip => '古い接続を整理しました';

  @override
  String get smartModesSection => 'スマート保護モード';

  @override
  String get smartModeSingleDevice => '単一デバイス厳格ガード';

  @override
  String get smartModeSingleDeviceDesc => '単一ノード固定、切替時切断、IPv6 競合を無効化';

  @override
  String get smartModeSingleDeviceApplied => '単一デバイス厳格ガードを適用しました';

  @override
  String get smartModePrivacyMax => 'プライバシー最大シールド';

  @override
  String get smartModePrivacyMaxDesc => 'IP 表示を隠し Android マルチタスク画面を保護';

  @override
  String get smartModePrivacyMaxApplied => 'プライバシー最大シールドを有効化しました';

  @override
  String get smartTopConsumers => '通信量の多い接続';

  @override
  String get smartTopConsumersEmpty => 'アクティブな通信はまだありません';

  @override
  String get planName => 'プラン名';

  @override
  String subExpiringHoursWarning(Object hours) {
    return 'プランはあと約$hours時間で期限切れになります。お早めに更新してください。';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · プラン通知';
  }

  @override
  String get smartMultiWebTitle => '複数サイト接続・Ping診断';

  @override
  String get smartMultiWebRunning => '複数サイトを診断中...';

  @override
  String get smartMultiWebDesc =>
      'Google・YouTube・TikTok・ChatGPT・GitHub・Discord を同時確認';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total サイト接続可 · 平均 ${avgMs}ms';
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
  String get shizukuOptionalNote => 'Shizuku 未インストール — ワイヤレス ADB 利用時は不要です';

  @override
  String get smartSharingTrafficSection => 'ネットワーク共有と通信量';

  @override
  String get tetherBackendRoot => '自動 Root (su)';

  @override
  String get quotaDailyBudgetLabel => '1日の目安';

  @override
  String get adbDaemonReadyBadge => 'バックグラウンド常駐準備完了 (Wi-Fi オフ 4G 対応)';

  @override
  String get tetherLegacyAndroidTitle => 'Android 8–10 端末を検出';

  @override
  String get tetherLegacyAndroidDesc =>
      'ワイヤレスデバッグ経由のテザリングには Android 11 以降が必要です。下の Root または LAN プロキシをご利用ください。';

  @override
  String get oemOpenDeveloperOptions => '開発者向けオプションを開く';

  @override
  String get carrierProbeStatusZeroRated => '0d SIM — 有効な対象プランを検出しました！';

  @override
  String get carrierProbeEmptyNodes => '分類できるノードがありません';

  @override
  String get carrierPlanGenericZero => '0d / その他 Bug-Host';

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
  String get tetherUpstreamRouteLabel => 'IPリーク保護';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return 'VPNロック済み ($iface)';
  }

  @override
  String get tetherUpstreamHealing => 'VPNトンネルを再接続中...';

  @override
  String get tetherUpstreamVerifying => 'VPNルートを確認中...';

  @override
  String get bankPrivacyHeroSafeTitle => '銀行アプリを安全に開けます';

  @override
  String get bankPrivacyHeroSafeDesc => '開発者向けオプション・USBデバッグ・ワイヤレスデバッグはすべてオフです。';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return '$count 個のデバッグ設定がオンです';
  }

  @override
  String get bankPrivacyHeroExposedDesc =>
      '開発者向けオプションやデバッグが有効な場合、一部の銀行アプリやウォレットが起動を制限することがあります。';

  @override
  String get bankPrivacyChipDev => '開発者向け';

  @override
  String get bankPrivacyChipUsb => 'USBデバッグ';

  @override
  String get bankPrivacyChipWifi => 'ワイヤレスADB';

  @override
  String get bankPrivacyChipHidden => '非表示';

  @override
  String get bankPrivacyChipOn => 'オン';

  @override
  String get bankPrivacyControlSection => '非表示モード＆権限';

  @override
  String get bankPrivacyMasterToggleTitle => '銀行アプリ用にデバッグを隠す';

  @override
  String get bankPrivacyMasterToggleDescOff => '下のモードに従って非表示にします（元の設定を自動保存）';

  @override
  String get bankPrivacyMasterToggleDescOn =>
      'デバッグ設定を非表示中 — オフにすると以前の設定をすぐ復元します';

  @override
  String get bankPrivacyCopyAdbTitle => 'PC用ADB権限コマンドをコピー';

  @override
  String get bankPrivacyCopyAdbCopied => 'ADB権限コマンドをコピーしました';

  @override
  String get bankPrivacyHotspotWarnTitle => 'VPNホットスポット共有中';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Android 11以降でUSBデバッグをオフにするとADBサービスが停止し、VPNホットスポットが一時停止する場合があります。';

  @override
  String get bankPrivacyFlagDevTitle => '開発者向けオプション';

  @override
  String get bankPrivacyFlagUsbTitle => 'USBデバッグ';

  @override
  String get bankPrivacyFlagWifiTitle => 'ワイヤレスデバッグ';

  @override
  String get bankPrivacyBankToolsSection => '銀行VPNバイパス＆クイックタイル';

  @override
  String get bankPrivacyBypassBankTitle => '銀行・電子決済アプリをVPNから除外';

  @override
  String get bankPrivacyBypassBankDesc => '銀行アプリが海外VPN IPでブロックされないよう直接通信させます';

  @override
  String get bankPrivacyManageAccessTitle => 'アプリ別アクセス制御を編集';

  @override
  String get bankPrivacyTileTipTitle => 'クイック設定タイル「Hide Dev Mode」';

  @override
  String get bankPrivacyTileTipDesc =>
      '通知バーのクイック設定パネル編集からタイルを追加すると、どこからでも1タップで隠せます';

  @override
  String get bankPrivacyHotspotShortcutTitle => '銀行アプリ用に開発者モードを隠す';

  @override
  String get bankPrivacyHotspotShortcutDescSafe => 'デバッグ項目は非表示 — 銀行アプリ利用可能';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return '$count 個がオン — 銀行を開く前にタップして非表示';
  }

  @override
  String get carrierProbeSupportedSimsLabel => '対応SIM';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'HTTP 80 開放 (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      '通常通信は0ですがHTTP 80 (KLVTLT) が疎通可能です — WebSocket 80 / KLVTLTノードを選択してください';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      'HTTP 80 (KLVTLT) のみ疎通可能・TLS 443は遮断中 — WebSocket 80番ノードを優先してください';

  @override
  String get bankPrivacyHeroHotspotSafeTitle => '開発者設定のみ非表示 · USBデバッグ維持';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      'USBデバッグを維持したまま開発者向けオプションとワイヤレスデバッグを非表示にし、VPNホットスポットの切断を防ぎます。';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      '開発者設定非表示 · USBデバッグはVPN共有用に維持（厳格な銀行は検知します）';

  @override
  String get bankPrivacyModeKeepHotspotTitle => 'USBデバッグ維持 · ホットスポット用';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      '4G/5GでVPN共有を続けるためUSBデバッグをオンに保ち、開発者設定とワイヤレスADBのみ隠します。厳格な銀行はブロックする場合があります。';

  @override
  String get bankPrivacyModeFullTitle => 'すべて非表示 · 最厳格な銀行向け';

  @override
  String get bankPrivacyModeFullDesc =>
      '開発者設定・USBデバッグ・ワイヤレスADBをすべてオフにします。復元するまでADBホットスポットを一時停止します。';

  @override
  String get bankPrivacyOfflineFullWarnTitle => '現在Wi-Fi未接続（4G/5G中）';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      'USBデバッグをオフにするとAndroid 11+のTCP 5555が停止します。再度ADB共有するにはWi-Fi接続下で復元（またはLANプロキシを利用）してください。';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return '$count個の銀行・決済アプリをVPNから除外中（適用済み）';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return '$count個の銀行アプリのVPN除外を解除しました';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      'ゼロデータSIMではOFFのまま現地VPNサーバー経由を推奨します。';

  @override
  String get bankPrivacyHeroDebugOnlyTitle => '2つのデバッグ項目を非表示 · 銀行対応';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'USB・ワイヤレスデバッグをオフにしました（開発者向けオプションは維持）— いつでも元に戻せます';

  @override
  String get bankPrivacyModeDebugOnlyTitle => '2つのデバッグのみ非表示 · 開発者設定を維持（既定）';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      '開発者向けオプションをオンにしたままUSB・ワイヤレスデバッグをオフにします。ADB共有は復元するまで一時停止します。';

  @override
  String get bankPrivacyHotspotCompatLabel => 'VPN ホットスポット';

  @override
  String get bankPrivacyHotspotCompatReady => '利用可能（USBデバッグ ON）';

  @override
  String get bankPrivacyHotspotCompatPaused => '一時停止（USBデバッグ OFF）';

  @override
  String get bankPrivacyFlagUsbDescOn => '現在オン（VPNホットスポットに必要 · 銀行利用時はオフ推奨）';

  @override
  String get bankPrivacyFlagWifiDescOn => '現在オン（銀行アプリから隠すにはオフにしてください）';

  @override
  String get bankPrivacyFlagDevDescOn => '現在オン（多くの銀行は2つのデバッグがオフなら許容します）';

  @override
  String get bankPrivacyFlagHiddenDesc => 'オフ · 銀行アプリから非表示中';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return 'オフにして隠しました: $flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return 'オンにしました: $flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection => 'ワンタップ銀行アプリ起動';

  @override
  String get bankPrivacyQuickLaunchEmpty => '対応する銀行アプリが見つかりませんでした';

  @override
  String get bankPrivacyQuickLaunchHint => 'タップでデバッグを隠して直接起動します';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return 'ほか $count 件の銀行アプリを表示';
  }

  @override
  String get bankPrivacyQuickLaunchLess => '銀行アプリを折りたたむ';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return 'デバッグ非表示済み · $app を起動';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => 'デバッグ自動復元タイマー';

  @override
  String get bankPrivacyAutoRestoreOff => 'オフ';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String get bankPrivacyAutoRestoreDesc => '一定時間後に自動でデバッグを復元します';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return 'あと約$minutes分で自動復元（通知の「完了」でも復元可能）';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return '自動復元タイマー: $value';
  }

  @override
  String get tetherBankProxySection => '銀行対応Wi-Fi共有 (Proxy LAN · ADB不要)';

  @override
  String get tetherBankProxyToggleTitle => 'HTTPプロキシでVPN共有 (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc => 'USBデバッグをオフにしたまま共有できるため銀行アプリと併用できます';

  @override
  String get tetherBankProxyOpenSystemHotspot => 'システムのテザリング設定を開く';

  @override
  String get tetherBankProxyHideDebugNow => '今すぐ2つのデバッグを隠す (Proxy維持)';

  @override
  String get tetherBankProxyGuideTitle => '2ステップ接続ガイド';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return 'システムテザリングをON -> 子機のWi-Fiプロキシを手動設定: $address';
  }

  @override
  String get carrierCustomHostCaptiveWarn => 'HTTP 80でキャリアの課金/チャージ誘導を検出しました';

  @override
  String get dashboardCarrierBankTapProbe => 'タップしてSIMプラン確認・SNIテスト';

  @override
  String get bankPrivacyAuditSection => '銀行アプリ起動前チェック';

  @override
  String get bankPrivacyAuditFlagsTitle => 'USB・ワイヤレスデバッグ';

  @override
  String get bankPrivacyAuditFlagsOk => '非表示 · 銀行アプリ利用可';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return '$count 件のデバッグが有効 · タップで非表示';
  }

  @override
  String get bankPrivacyAuditBypassTitle => '銀行アプリ VPN バイパス';

  @override
  String get bankPrivacyAuditBypassNone => '対応銀行アプリは見つかりませんでした';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return '$bypassed 件の銀行アプリが直接接続';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return '$bypassed/$total 件バイパス済み · タップで追加';
  }

  @override
  String get bankPrivacyAuditA11yTitle => 'ユーザー補助サービス';

  @override
  String get bankPrivacyAuditA11yOk => '外部サービス 0 件 · 安全';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return '$count 件有効 ($names) · 一部銀行で警告対象';
  }

  @override
  String get bankPrivacyPinShortcutTooltip => 'ホーム画面に安全ショートカットを追加';

  @override
  String get bankPrivacyManageCustomAppsTitle => 'カスタム安全アプリ管理';

  @override
  String get bankPrivacyManageCustomAppsDesc => 'ワンタップ安全ランチャーに他アプリを追加';

  @override
  String get bankPrivacyManageCustomAppsSearchHint => 'アプリ名またはパッケージ名';

  @override
  String get bankPrivacyManageCustomAppsEmpty => '一致するアプリがありません。';

  @override
  String get tetherBankProxyPacTitle => '自動プロキシ設定 (PAC URL)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return 'PAC URL をコピーしました: $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'PAC QR コードと設定ガイド';

  @override
  String get tetherBankProxyPacQrSubtitle => 'クライアント側の LAN・銀行通信を自動で直接接続';

  @override
  String get tetherBankProxyPacQrDesc =>
      'iPhone/iPad (Wi-Fi → プロキシ構成 → 自動) や PC でこの URL を貼り付けると、LAN と銀行アプリは自動で DIRECT になります。';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return '有効な SNI 上書き: $host';
  }

  @override
  String get carrierCustomHostActiveDesc => 'タップで元のプロファイル SNI/Host に戻す';

  @override
  String get carrierCustomHostApplyDesc =>
      'TLS SNI / WS Host を安全に上書き (Reality は除外)';

  @override
  String get carrierCustomHostRevertedTip => '元の SNI/Host 設定に戻しました。';

  @override
  String get bankPrivacyGuardSection => '常時バンクガード＆警告通知';

  @override
  String get bankPrivacyGuardTitle => 'ステータスバーに通知を常時固定';

  @override
  String get bankPrivacyGuardDesc =>
      'USBデバッグ状態を常時表示（1タップで切替）し、銀行アプリ起動時に即警告通知を出します';

  @override
  String get bankPrivacyGuardUsageTitle => '銀行アプリ起動の自動検出';

  @override
  String get bankPrivacyGuardUsageReady =>
      '有効 · デバッグONのまま銀行・決済アプリを開くと即ポップアップ通知を表示します';

  @override
  String get bankPrivacyGuardUsageNeed => 'タップで使用状況へのアクセスを許可（ADBで自動付与または設定を開く）';

  @override
  String get bankPrivacyGuardUsageNeedGuard => '使用状況アクセス許可済み — タップして常時監視を有効化';

  @override
  String get bankPrivacyGuardNotifPermTitle => '通知権限が必要です';

  @override
  String get bankPrivacyGuardNotifPermDesc =>
      'タップしてアプリ設定を開き FlClash の通知を許可してください';

  @override
  String get bankPrivacyGuardNeedSecureDesc =>
      '下の1回限りの権限も付与すると、通知タップだけで即座にデバッグをOFFにできます';

  @override
  String get coreMemoryMode => 'コアメモリ上限';

  @override
  String get coreMemoryModeDesc => 'Android のバックグラウンド強制終了を防ぐ Go メモリ制限';

  @override
  String get coreMemoryModeLow => '省メモリ (96 MB)';

  @override
  String get coreMemoryModeBalanced => 'バランス (160 MB)';

  @override
  String get coreMemoryModeMaximum => '最大 (無制限)';

  @override
  String get resetCellularIpTitle => '4G/5G IP をリセット';

  @override
  String get resetCellularIpDesc =>
      'Shizuku / ADB / Root 経由で機内モードを約3秒切り替え、4G/5G IPを更新します（テザリング中はモバイルデータ切替）';

  @override
  String get resetCellularIpRunning => '4G/5G IP をリセット中...';

  @override
  String get resetCellularIpDone => 'モバイルデータを再接続し、ソケットを更新しました。';

  @override
  String get resetCellularIpNeedPrivilege =>
      'まずテザリングハブで Shizuku またはワイヤレスデバッグを有効にしてください。';

  @override
  String get resetCellularIpFailed => 'この端末ではモバイルデータを自動で切り替えられませんでした。';

  @override
  String get resetCellularIpConfirmDesc =>
      '機内モードを約3秒間オン/オフして新しい 4G/5G キャリア IP を取得し、接続を更新します。テザリング中や Wi-Fi 経由のワイヤレス ADB 使用時は自動でモバイルデータ切替に切り替わります。※VPN接続中の場合、VPNサーバーIPはプロキシノードを変更したときのみ変わります。';

  @override
  String get resetCellularIpModeAirplane => '機内モード';

  @override
  String get resetCellularIpModeData => 'モバイルデータ';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return '4G/5G IP を変更しました ($mode): $before -> $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return '$mode を切り替えましたが、同じ IP ($ip) が再割り当てされました。数秒後に再試行してください。';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return '4G/5G 再接続完了 ($mode): $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return '$mode を切り替えました。4G/5G の再接続を待機しています。電波状況を確認してください。';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return 'Wi-Fi 接続中に $mode を切り替えました。4G/5G IP を確認・更新するには Wi-Fi をオフにしてください。';
  }

  @override
  String get resetCellularIpDataOff => 'モバイルデータがオフです。先に 4G/5G を有効にしてください。';

  @override
  String get resetCellularIpAirplaneOn =>
      '機内モードがオンです。4G/5G IP を更新する前にオフにしてください。';

  @override
  String get dashboardMoveUp => '上へ移動';

  @override
  String get dashboardMoveDown => '下へ移動';

  @override
  String vpnAddress(Object family) {
    return '$family アドレス（CIDR）';
  }

  @override
  String invalidVpnAddress(Object family) {
    return '有効な $family アドレスとプレフィックスを入力してください。';
  }

  @override
  String get vpnAddressHint => 'カスタムアドレスは fake-ip の範囲外にしてください。';

  @override
  String get vpnAddressSpace4 => 'IP と DNS（+1）に使えるホストが必要です';

  @override
  String get vpnAddressSpace6 => 'DNS（+1）がサブネット範囲外です';

  @override
  String get updateInstallPermissionRequired => '権限が必要です';

  @override
  String get updateInstallPermissionDesc =>
      'FlClash にはまだアプリをインストールする権限がないため、Android はこのアップデートをブロックします。システム設定で FlClash の「不明なアプリのインストール」をオンにしてから、戻ってアップデートをインストールしてください。';

  @override
  String systemProxyFailed(Object reason) {
    return 'システムプロキシの設定に失敗しました：$reason';
  }

  @override
  String get decoyEvasionSection => 'DPI回避（デコイ SNI・TLS フラグメント）';

  @override
  String get decoyEvasionFooter =>
      'Android は非 root の decoy222、Windows は管理者不要の TransmitFile を使用します。spoof パラメータ付きノードは独自設定を保持します。';

  @override
  String get autoDecoySniTitle => '自動デコイ SNI (decoy222)';

  @override
  String get autoDecoySniDesc =>
      'サーバーのドメインが TLS SNI と異なる場合に、短命のデコイ TLS ClientHello を自動送信します';

  @override
  String get autoDecoySniEnabledTip => '自動デコイ SNI を有効にしました';

  @override
  String get autoDecoySniDisabledTip => '自動デコイ SNI を無効にしました';

  @override
  String get tlsFragmentTitle => 'TLS ClientHello 分割';

  @override
  String get tlsFragmentDesc =>
      'デコイ未使用の TCP TLS ノードで TLS ClientHello を小さなレコードに分割します';

  @override
  String get tlsFragmentEnabledTip => 'TLS ClientHello 分割を有効にしました';

  @override
  String get tlsFragmentDisabledTip => 'TLS ClientHello 分割を無効にしました';

  @override
  String get customDecoySniLabel => '手動デコイ SNI';

  @override
  String get decoyTtlLabel => 'デコイ TTL';

  @override
  String get decoyTtlHint => '自動 (0) または 1-255';

  @override
  String get decoyTtlInvalidTip => '0（自動）〜255 の TTL を入力してください';

  @override
  String get decoyManualApply => 'DPI回避を適用';

  @override
  String get decoyManualReset => 'リセット';

  @override
  String get decoyManualAppliedTip => '手動デコイ SNI と TTL を適用しました';

  @override
  String get decoyManualClearedTip => '手動デコイ SNI と TTL をクリアしました';

  @override
  String get decoyTtlNeedsSniTip =>
      'デコイ TTL を保存しました。有効にするには自動デコイ SNI をオンにするか手動デコイ SNI を入力してください。';

  @override
  String get decoyMethodLabel => 'デコイ方式';

  @override
  String get decoyMethodHello => 'decoy222 (軽量 Hello)';

  @override
  String get decoyMethodSwap => 'Swap (完全 ClientHello)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      'IPv6有効時にシステムアプリが通常回線へ直接接続（VoWiFi等）。銀行除外ではありません · VPN再起動';

  @override
  String get subAutoLaunch => 'サインイン後に自動起動してすぐ保護 · 即時';

  @override
  String get subSilentLaunch => 'ウィンドウを出さずにトレイへ最小化起動 · 即時';

  @override
  String get subAutoRun => 'アプリ起動時に自動でVPN接続 · 即時';

  @override
  String get subMinimizeOnExit => 'ウィンドウを閉じてもVPNを裏で維持 · 即時';

  @override
  String get subExcludeRecents => '最近のアプリ一覧から隠してプライバシー保護 · 即時';

  @override
  String get subNotificationStop => '通知バーからワンタップでVPN停止 · 即時';

  @override
  String get subAllowLan => 'LAN内端末へHTTP/SOCKS5プロキシを共有 · 即時';

  @override
  String get subExternalController => '外部ダッシュボードやスクリプト用APIを公開 · 即時';

  @override
  String get subExternalControllerCors => 'ブラウザからローカルAPIを呼べるようCORS許可 · 即時';

  @override
  String get subAuthentication => 'プロキシポートに認証を要求して無断利用防止 · 即時';

  @override
  String get subTrafficUsage => 'アプリ/ドメイン別にSQLite詳細記録 · 即時';

  @override
  String get subFindProcess => 'アプリ別ルールや統計のためにプロセスを特定 · 即時';

  @override
  String get subAutoCloseConnections => 'ノード切替時に旧接続を即切断して固まり防止 · 即時';

  @override
  String get subOnlyStatisticsProxy => '軽量日次合計でVPN経由のみを計測 · 即時';

  @override
  String get subCheckCertificate => 'TLS証明書を厳密検証してなりすまし防止 · 即時';

  @override
  String get subAppendSystemDns => '社内網等でシステムDNSを追加（漏洩注意） · 適用約2秒';

  @override
  String get subOpenLogs => 'トラブル解析用の詳細ログを記録 · 即時';

  @override
  String get subUnifiedDelay => 'TLSハンドシェイクを除いた実遅延を測定 · 即時';

  @override
  String get subTcpConcurrent => '解決した全IPへ同時接続し最速を採用 · 即時';

  @override
  String get subVpnEnable => 'Android VPNトンネル経由で通信 · VPN再起動';

  @override
  String get subTunEnable => '仮想アダプタで全アプリ/ゲームを捕捉 · 即時';

  @override
  String get subVpnSystemProxy => 'VPNと併用してHTTPプロキシ情報を通知 · VPN再起動';

  @override
  String get subDesktopSystemProxy => 'ブラウザ等のOSプロキシ設定を自動切替 · 即時';

  @override
  String get subVpnIpv6 => 'VPN内でIPv6を有効化（0円SIMではオフ推奨） · VPN再起動';

  @override
  String get subDnsHijacking => 'ポート53のDNSを捕捉し漏洩を防止 · VPN再起動';

  @override
  String get subBypassPrivateRoute => 'ルーターやプリンタ等のLAN機器へ直接接続 · 適用約2秒';

  @override
  String get subPacMode => 'PACスクリプトでブラウザ通信を振り分け · 即時';

  @override
  String get subDisableKeepAlive => 'TCPキープアライブを無効化（切断に注意） · 即時';

  @override
  String get hubTitle => 'ハブ';

  @override
  String get hubUtilitiesSection => 'よく使う機能';

  @override
  String get hubShareAndPrivilegesSection => 'Sharing & System Privileges';

  @override
  String get hubEssentialsSection => '基本設定';

  @override
  String get hubAdvancedSection => 'コアと高度設定';

  @override
  String get expertModeTitle => 'エキスパートモード';

  @override
  String get expertModeDesc => 'TUN/DNS/MITM/ルール/ログを表示';

  @override
  String get expertBadgeLabel => '高度';

  @override
  String get networkOptimizeTitle => '回線最適化・DPI回避';

  @override
  String get networkOptimizeSubtitle => '回線モード・Decoy SNI・広告ブロック';

  @override
  String get networkModeSection => 'ネットワークモード（1つ選択）';

  @override
  String get networkModeStandardTitle => '標準';

  @override
  String get networkModeStandardDesc => 'プロファイルの既定ルーティングとDNSを維持 · 適用約2秒';

  @override
  String get networkModeStandardTip => '標準モードに切り替えました';

  @override
  String get networkMode4gTitle => '4G・特定SIM最適化';

  @override
  String get networkModeSpeedTitle => 'Wi-Fi・PC高速化';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return 'Decoy $decoy · 分割 $fragment · 通常 $plain';
  }

  @override
  String get dpiAdvancedSection => '詳細DPI設定';

  @override
  String get dpiDecoySniHint => 'ISP向けの偽装SNI（実サーバーSNIとは別）';

  @override
  String get realSniOverrideHint => 'VPNサーバーへ送る実SNI（0円プラン向け）';

  @override
  String get carrierAssistantTitle => '4G SIMアシスタント';

  @override
  String get carrierAssistantDesc => 'SIM診断・ホスト検証・実SNI変更';

  @override
  String get adbSetupTitle => 'システム権限';

  @override
  String get adbSetupDesc => 'Root不要でVPNテザリングと銀行保護を有効化';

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
  String get tetherLanAndPermissions => 'LANプロキシと権限';

  @override
  String get bankAdvancedFlagsSection => '隠蔽レベル・システムフラグ';

  @override
  String get bankQuickTileHint => 'ヒント: クイック設定に銀行保護タイルを追加すると1タップで切替できます。';

  @override
  String get networkDoctorTitle => 'ネットワーク診断';

  @override
  String get networkDoctorDesc => 'スコア・自動修復・速度測定・漏洩チェック';

  @override
  String get serviceUnlockCheckTitle => 'サービス接続確認';

  @override
  String get serviceUnlockCheckDesc => 'Google/YouTube/ChatGPT等の接続を検証';

  @override
  String get privacySafetyTitle => 'プライバシーと安全';

  @override
  String get privacySafetyDesc => 'IP非表示・スクショ防止・1端末保護・キルスイッチ';

  @override
  String get singleDeviceGuardLockedTip => '1端末保護中はIP固定のため自動切替をロックしています。';

  @override
  String get singleDeviceGuardDisabledTip => '1端末保護を解除し、以前の設定を復元しました。';

  @override
  String get trafficLiveTab => 'ライブ';

  @override
  String get trafficHistoryTab => '履歴';

  @override
  String get trafficRecordingTitle => 'トラフィック記録レベル';

  @override
  String get trafficTierLightTitle => 'レベル1 · 軽量な日次合計';

  @override
  String get trafficTierLightDesc => '低負荷。30日予測と日次バッジに使用';

  @override
  String get trafficTierDeepTitle => 'レベル2 · SQLite詳細分析';

  @override
  String get trafficTierDeepDesc => 'アプリ/ドメイン/ノード別にproxy+direct記録';

  @override
  String get trafficSourceLiveHint => '現在のセッションのみ集計';

  @override
  String get trafficSourceHistoryHint => '集計元: SQLite (proxy + direct)';

  @override
  String get proxySettingsTitle => 'プロキシ設定';

  @override
  String get autoFailoverLockedLabel => '自動切替ロック中';

  @override
  String get autoFailoverOnLabel => '自動切替オン';

  @override
  String get accessQuickExcludeBanks => '銀行アプリを一括除外';

  @override
  String get quickControlTitle => 'クイック操作';

  @override
  String get quickControlDpiTitle => '回線・DPI';

  @override
  String get quickControlHotspotTitle => 'テザリングVPN';

  @override
  String get quickControlHotspotLanTitle => 'テザリング・LAN';

  @override
  String get quickControlBankTitle => '銀行保護';

  @override
  String get quickControlDoctorTitle => '回線診断';

  @override
  String get modeExplainRule => 'スマート分岐: 国内/LANは直通、他はVPN';

  @override
  String get modeExplainGlobal => '全通信を選択中のノード経由で送信';

  @override
  String get modeExplainDirect => 'VPNを使わず通常回線で直接通信';

  @override
  String get onboardingTitle => '3ステップですぐ開始';

  @override
  String get onboardingStep1Title => '1. プロファイル / Portal / WARPを追加';

  @override
  String get onboardingStep2Title => '2. 4Gまたは標準モードを選択';

  @override
  String get onboardingStep3Title => '3. 上の接続ボタンをタップ';

  @override
  String get trayAutoDecoySni => '自動 Decoy SNI';

  @override
  String get trayAllowLan => 'LANプロキシ';

  @override
  String get profileSubDetails => 'プラン・残日数・日次目安';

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
  String get oomGuardRootTitle => 'Root Anti-LMK 保護';

  @override
  String get oomGuardRootDesc =>
      '画面オン時に oom_score_adj を -1000 に保ち VPN コアの終了を防ぎます（変化時のみ書き込み）';

  @override
  String get autoVpnStandbyOnWifi => 'Wi-Fi ゼロルート待機 (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      '信頼済み Wi-Fi では VPN サービスを停止せずデフォルトルートなしで待機し、モバイル回線で即座に復帰します';

  @override
  String get proxyGroupHighTimeoutTip => 'このグループはタイムアウト率が高いです — タップして再計測';

  @override
  String get certPinSha256 => 'TLS 証明書ピン (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      '64文字の有効な SHA-256 16進数フィンガープリントを入力してください（コロンや sha256: 可）。';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return 'Fake-IP プール ($pool) と重複しています。';
  }

  @override
  String get tetherModeSelectorTitle => '共有モードを選択';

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
  String get tetherModeProxyTitle => 'LAN プロキシ共有 (Root/ADB 不要)';

  @override
  String get tetherModeProxyDesc =>
      'Share HTTP/SOCKS5 proxy over normal Wi-Fi or Hotspot';

  @override
  String get tetherBadgeReady => '準備完了';

  @override
  String get tetherBadgeAlwaysReady => '常時利用可能';

  @override
  String get tetherBadgeActive => '共有中';

  @override
  String get tetherBadgeNeedAdb => 'ADB / Shizuku が必要';

  @override
  String get tetherBadgeNeedRoot => 'Root (su) 権限が必要';

  @override
  String get tetherBadgeNeedAndroid11 => 'Android 11+ が必要';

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
  String get tetherGuideRootRequestBtn => 'Root 権限を確認・要求';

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
  String get tetherProxyConfigTitle => 'LAN プロキシ設定';

  @override
  String get tetherProxyHttpUrl => 'HTTP Proxy URL';

  @override
  String get tetherProxySocksUrl => 'SOCKS5 Proxy URL';

  @override
  String get tetherProxyAuthHint =>
      'Enable authentication so strangers on shared Wi-Fi cannot use your VPN';

  @override
  String get tetherConfigSectionTitle => '共有設定';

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
  String get tetherToolsSubtitleWifiOn => 'Wi-Fi ホットスポット有効 · タップして管理';

  @override
  String get tetherProxyNeedsVpnBadge => '一時停止 · VPN オフ';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN がオフです — ポート :$port を開くには VPN を起動してください';
  }

  @override
  String get tetherProxyStartVpnNow => 'VPN を起動して LAN プロキシを有効化';

  @override
  String get carrierDoctorPortsGeneralData =>
      '通常の 4G/5G 通信が利用可能（TLS 443・HTTP 80 疎通済み — ゼロレートホスト不要）';

  @override
  String get configApplyFailedTip => '設定変更を適用できませんでした';

  @override
  String get tetherProxyHeroSection => 'LAN プロキシ共有 (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => '権限と接続ステータス';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip =>
      'ホットスポット待機モードを有効にしました — Android のクイック設定からホットスポットをオンにすると自動で VPN 共有します';

  @override
  String get tetherWaitHotspotSharingTip =>
      '有効な Wi-Fi ホットスポットに VPN トンネルを接続しました';

  @override
  String get tetherWaitHotspotDisabledTip => 'ホットスポット待機モードを無効にしました';

  @override
  String get tetherWaitHotspotIdleDesc =>
      'Wi-Fi ホットスポットをオンにせず待機 — システムのホットスポットをオンにすると自動で VPN を適用します';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      '待機中 · クイック設定から Wi-Fi ホットスポットをオンにすると自動で VPN 共有されます';

  @override
  String get tetherWaitHotspotWaitingVpnDesc =>
      '待機中 · VPN を起動し、システムのホットスポットをオンにして共有してください';

  @override
  String get tetherWaitHotspotNeedPermDesc => '権限待機中 — システム権限を開いて再有効化してください';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      '銀行プライバシー中は一時停止 · デバッグ復元時に待機モードへ自動復帰します（Wi-Fi は起動しません）';

  @override
  String get tetherStartSystemHotspotNowTitle => '今すぐ Wi-Fi ホットスポットをオン';

  @override
  String get tetherStartSystemHotspotNowDesc =>
      'システムの Wi-Fi ホットスポットを直接オンにして VPN を接続';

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
      '標準の Android テザリング (Root/ADB 不要) をオンにするか、同じ Wi-Fi に接続してください';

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
  String get tetherStatusWaitingLanIp => 'LAN アドレスを待機中';

  @override
  String get tetherBadgeNeedLocalNet => 'ローカルネットワーク権限が必要';

  @override
  String get tetherReqLocalNetTitle => 'ローカルネットワーク権限';

  @override
  String get tetherReqLocalNetMet => 'LAN / ホットスポット上のデバイスへの接続が許可されています';

  @override
  String get tetherReqLocalNetUnmet =>
      'Android 17 ではこの権限が許可されるまで LAN プロキシ通信がブロックされます';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      'ローカルネットワーク権限が拒否されています。アプリ情報 -> 権限 -> ローカルネットワーク で有効にしてください。';

  @override
  String get tetherProxyWaitIpGuideHint => '<ホットスポット/Wi-Fi IP>';

  @override
  String get tetherWaitHotspotArmFailedTip =>
      'ホットスポット待機モードを有効にできませんでした。権限を確認して再試行してください。';

  @override
  String get tetherVpnNotReadyTip =>
      'VPN はまだ起動中またはスタンバイです。Proxy LAN を有効にする前に接続を完了してください。';

  @override
  String get adbPairedReconnectStatus => 'ペアリング済み · 再接続可能';

  @override
  String get tetherGuideAdbPairedDesc =>
      'ADB はペアリング済みです。ホットスポット共有をオンにすると自動で再接続します。';

  @override
  String get aboutForkEdition => 'ベトナム版フォーク';

  @override
  String get aboutPortalTitle => '公式ダウンロードポータル';

  @override
  String get aboutReleasesTitle => 'リリースと更新履歴';

  @override
  String get aboutReportIssueTitle => '問題を報告';

  @override
  String get aboutCopyDiagnostics => '診断情報をコピー';

  @override
  String get aboutSystemSection => 'ビルドと環境';

  @override
  String get aboutVersionBuild => 'バージョンとビルド';

  @override
  String get aboutPlatformArch => 'プラットフォームと構成';

  @override
  String get aboutCoreEngine => 'コアエンジン';

  @override
  String get aboutReleaseVerify => 'リリース検証';

  @override
  String get aboutOtaIntegrity => 'SHA-256・TLS 検証済み';

  @override
  String get aboutCoreConnected => '稼働中';

  @override
  String get aboutCoreConnecting => '起動中';

  @override
  String get aboutCoreIdle => '待機中';

  @override
  String get aboutCoreSeparate => '別プロセス';

  @override
  String get aboutCoreEmbedded => '内蔵 JNI';

  @override
  String get aboutInstallSetup => 'インストーラー';

  @override
  String get aboutInstallPortable => 'ポータブル';

  @override
  String get aboutInstallApk => 'Android APK';

  @override
  String get aboutInstallBundle => 'アプリバンドル';

  @override
  String get aboutMaintainerRole => 'フォーク管理・Smart Hub・マルチプラットフォーム公開';

  @override
  String get aboutUpstreamRole => 'オリジナル FlClash・Concord コア・Prism UI';

  @override
  String get aboutTapToCopyHint => 'タップしてコピー';

  @override
  String get aboutOpenDeveloperMode => '開発者モードを開く';

  @override
  String get aboutFooterNote => 'GNU GPL-3.0 オープンソース · 無料・広告なし';

  @override
  String get aboutQuickPortal => 'ポータル';

  @override
  String get aboutQuickChangelog => '更新履歴';

  @override
  String get aboutQuickCopy => '情報をコピー';

  @override
  String get subQrTitle => 'サブスクリプションQRカード';

  @override
  String get subQrSubtitle => '名前付きのQRカード画像を保存';

  @override
  String get subQrBadge => 'サブスクリプション';

  @override
  String get subQrThemeLight => 'ライト';

  @override
  String get subQrThemeDark => 'ダーク';

  @override
  String get subQrThemeAccent => 'アクセント';

  @override
  String get subQrShowHost => 'ホストを表示';

  @override
  String get subQrShowPlan => '容量と期限を表示';

  @override
  String get subQrEmbedName => 'QRに名前を含める';

  @override
  String get subQrEditName => 'カード名を編集';

  @override
  String get subQrSaveImage => 'QR画像を保存';

  @override
  String get subQrSaveFile => 'ファイルとして保存';

  @override
  String subQrSavedGallery(String location) {
    return 'ギャラリーに保存しました ($location)';
  }

  @override
  String get subQrSavedFile => 'QRカード画像を保存しました';

  @override
  String get subQrSaveFailed => 'QR画像を保存できませんでした';

  @override
  String get subQrScanHint => 'FlClashまたはClash系アプリでスキャンして取り込み';

  @override
  String get subQrScanHintNamed => 'Clash URI · サブスク名を含む';

  @override
  String get subQrTrafficLabel => '通信量';

  @override
  String get subQrExpireLabel => '有効期限';

  @override
  String get subQrUnlimited => '無制限';

  @override
  String get subQrNameHint => 'カードに表示する名前';
}
