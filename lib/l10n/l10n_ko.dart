// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get rule => '규칙';

  @override
  String get rules => '규칙';

  @override
  String get global => '전역';

  @override
  String get direct => '직접';

  @override
  String get dashboard => '대시보드';

  @override
  String get proxies => '프록시';

  @override
  String get profile => '프로필';

  @override
  String get profiles => '프로필';

  @override
  String get tools => '도구';

  @override
  String get logs => '로그';

  @override
  String get resources => '리소스';

  @override
  String get usageDay => '일';

  @override
  String get usageWeek => '주';

  @override
  String get usageMonth => '월';

  @override
  String get usageToday => '오늘';

  @override
  String get usageYesterday => '어제';

  @override
  String get usageThisWeek => '이번 주';

  @override
  String get usageLastWeek => '지난주';

  @override
  String get usageThisMonth => '이번 달';

  @override
  String get usageLastMonth => '지난달';

  @override
  String get usagePrevious => '이전';

  @override
  String get usageNext => '다음';

  @override
  String get usageProxy => '프록시';

  @override
  String get usageApps => '앱';

  @override
  String get usageDomains => '도메인';

  @override
  String get usageNodes => '노드';

  @override
  String usageAllDay(Object period) {
    return '$period 하루 전체';
  }

  @override
  String usageProxyShare(Object percent) {
    return '프록시 $percent%';
  }

  @override
  String usageLargestShown(Object count) {
    return '사용량이 많은 상위 $count개만 표시';
  }

  @override
  String get usageAllApps => '모든 앱';

  @override
  String get usageAllDomains => '모든 도메인';

  @override
  String get usageAllNodes => '모든 노드';

  @override
  String get usageAppDetail => '앱 상세';

  @override
  String get usageDomainDetail => '도메인 상세';

  @override
  String get usageNodeDetail => '노드 상세';

  @override
  String get usageHosts => '호스트 이름';

  @override
  String usageShare(Object percent) {
    return '전체의 $percent%';
  }

  @override
  String get usageOff => '트래픽 통계가 꺼져 있습니다';

  @override
  String get usageOffNotice => '이후의 트래픽은 기록되지 않습니다';

  @override
  String get usageOffDesc => '켜면 앱, 도메인, 노드별 사용량을 기록합니다. 데이터는 이 기기에만 저장됩니다';

  @override
  String get usageNotRecording => '새 트래픽 기록 안 함';

  @override
  String get usageNoTraffic => '아직 트래픽 없음';

  @override
  String get usageTodayNarrow => '오늘';

  @override
  String get trafficUsage => '트래픽 사용량';

  @override
  String get networkSpeed => '네트워크 속도';

  @override
  String get outboundMode => '아웃바운드 모드';

  @override
  String get noProfileDirect => '프로필 없음, 모든 트래픽 직접 연결';

  @override
  String get serviceStatus => '서비스 상태';

  @override
  String get serviceRestricted => '접근 제한됨';

  @override
  String get serviceAvailable => '사용 가능';

  @override
  String get serviceUnavailable => '사용 불가';

  @override
  String get serviceFailed => '확인 실패';

  @override
  String get serviceDisallowedIsp => '허용되지 않는 ISP';

  @override
  String get serviceBlocked => '차단됨';

  @override
  String get serviceUnsupportedRegion => '지원하지 않는 지역';

  @override
  String get serviceOriginalsOnly => '오리지널 콘텐츠만';

  @override
  String get serviceComingSoon => '출시 예정';

  @override
  String get servicePending => '확인 전';

  @override
  String get serviceManage => '서비스 관리';

  @override
  String get serviceCheckAll => '모두 확인';

  @override
  String get upload => '업로드';

  @override
  String get download => '다운로드';

  @override
  String get usedTraffic => '사용한 트래픽';

  @override
  String get totalTraffic => '전체 트래픽';

  @override
  String get expireTime => '만료 시간';

  @override
  String get nullProfileDesc => '프로필을 추가하여 시작하세요';

  @override
  String get settings => '설정';

  @override
  String get language => '언어';

  @override
  String get defaultText => '기본값';

  @override
  String get more => '더 보기';

  @override
  String get other => '기타';

  @override
  String get about => '정보';

  @override
  String get en => '영어';

  @override
  String get es => '스페인어';

  @override
  String get fr => '프랑스어';

  @override
  String get ja => '일본어';

  @override
  String get ko => '한국어';

  @override
  String get ru => '러시아어';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => '중국어 간체';

  @override
  String get theme => '테마';

  @override
  String get extend => '확장';

  @override
  String get runtimeConfig => '런타임 구성';

  @override
  String get allowLan => 'LAN 허용';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN은 관리자 모드에서만 작동합니다.';

  @override
  String get minimizeOnExit => '종료 시 최소화';

  @override
  String get autoLaunch => '자동 실행';

  @override
  String get silentLaunch => '백그라운드 실행';

  @override
  String get autoRun => '자동 시작';

  @override
  String get autoRunDesc => '자동 시작은 앱을 열 때 프록시를 시작합니다.';

  @override
  String get logcat => 'Logcat';

  @override
  String get logcatDesc => 'Logcat을 끄면 로그 항목이 숨겨집니다.';

  @override
  String get autoCheckUpdate => '업데이트 자동 확인';

  @override
  String get updateChannel => '업데이트 채널';

  @override
  String get updateChannelStable => '정식 버전';

  @override
  String get updateChannelPre => '프리릴리스';

  @override
  String get checkCertificate => 'TLS 인증서 검증';

  @override
  String get checkCertificateDesc => 'TLS 검증을 끄면 구독과 백업이 중간자 공격에 노출됩니다.';

  @override
  String get accessControl => '접근 제어';

  @override
  String get edit => '편집';

  @override
  String get confirm => '확인';

  @override
  String get update => '업데이트';

  @override
  String get add => '추가';

  @override
  String get save => '저장';

  @override
  String get delete => '삭제';

  @override
  String get seconds => '초';

  @override
  String get qrcode => 'QR 코드';

  @override
  String get qrcodeDesc => 'QR 코드를 스캔하여 프로필 가져오기';

  @override
  String get url => 'URL';

  @override
  String get link => '링크';

  @override
  String get file => '파일';

  @override
  String get name => '이름';

  @override
  String get profileNameNullValidationDesc => '프로필 이름을 입력하세요';

  @override
  String get rename => '이름 변경';

  @override
  String get profileUrlNullValidationDesc => '프로필 URL을 입력하세요';

  @override
  String get profileUrlInvalidValidationDesc => '올바른 프로필 URL을 입력하세요';

  @override
  String get autoUpdate => '자동 업데이트';

  @override
  String get autoUpdateInterval => '자동 업데이트 간격';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc => '자동 업데이트 간격을 입력하세요';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc => '올바른 간격을 입력하세요';

  @override
  String get themeMode => '테마 모드';

  @override
  String get themeColor => '테마 색상';

  @override
  String get preview => '미리보기';

  @override
  String get auto => '자동';

  @override
  String get light => '라이트';

  @override
  String get dark => '다크';

  @override
  String get importFromLink => '링크에서 가져오기';

  @override
  String get sendFromPhone => '휴대폰에서 보내기';

  @override
  String get sendFromPhoneTip =>
      '휴대폰 카메라로 코드를 스캔한 뒤 열린 페이지에 링크를 붙여 넣으세요. 두 기기가 같은 네트워크에 연결되어 있어야 합니다.';

  @override
  String get sendFromPhoneNoNetwork => '이 기기는 로컬 네트워크에 연결되어 있지 않습니다';

  @override
  String get sendFromPhonePermissionDenied =>
      '휴대폰에서 링크를 받으려면 FlClash가 로컬 네트워크에 접근할 수 있도록 \'근처 기기\' 권한이 필요합니다. 앱 설정에서 켜 주세요.';

  @override
  String get sendFromPhonePageTitle => 'FlClash로 링크 보내기';

  @override
  String get sendFromPhonePageHint => '구독 링크 또는 프록시 공유 링크';

  @override
  String get send => '보내기';

  @override
  String get sendFromPhonePageSent => '보냈습니다. 다른 기기에서 가져오기를 확인하세요.';

  @override
  String get sendFromPhoneConfirmTitle => '휴대폰에서 받은 링크를 가져올까요?';

  @override
  String get shareQrcodeTip => '다른 기기의 FlClash로 스캔하면 이 프로필을 가져올 수 있습니다.';

  @override
  String get qrcodeTooLongTip => '이 링크는 너무 길어 QR 코드로 만들 수 없습니다. 링크 복사를 사용하세요.';

  @override
  String get submit => '제출';

  @override
  String createProfileFromUrlTip(Object url) {
    return '$url에서 프로필을 만드시겠습니까?';
  }

  @override
  String get create => '만들기';

  @override
  String get pleaseUploadValidQrcode => '올바른 QR 코드를 업로드하세요';

  @override
  String get blacklistMode => '블랙리스트 모드';

  @override
  String get whitelistMode => '화이트리스트 모드';

  @override
  String get selectAll => '모두 선택';

  @override
  String get cancelSelectAll => '모두 선택 해제';

  @override
  String get appAccessControl => '앱 접근 제어';

  @override
  String get accessControlAllowDesc => '선택한 앱만 VPN을 거칩니다';

  @override
  String get accessControlNotAllowDesc => '선택한 앱은 VPN에서 제외됩니다';

  @override
  String get accessControlDisabledDesc => '앱 접근 제어가 꺼져 있습니다';

  @override
  String accessControlSelectedCount(num count) {
    return '$count개 선택됨';
  }

  @override
  String get port => '포트';

  @override
  String get logLevel => '로그 수준';

  @override
  String get show => '표시';

  @override
  String get exit => '종료';

  @override
  String get systemProxy => '시스템 프록시';

  @override
  String get safeMode => '안전 모드';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (안전 모드)';
  }

  @override
  String get project => '프로젝트';

  @override
  String get core => '코어';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => '탭 애니메이션';

  @override
  String get desc =>
      'Concord 코어 기반의 멀티 플랫폼 프록시 클라이언트로, 간편하게 사용할 수 있으며 오픈 소스이고 광고가 없습니다.';

  @override
  String get startVpn => 'VPN 시작 중…';

  @override
  String get stopVpn => 'VPN 중지 중…';

  @override
  String get compatible => '호환 모드';

  @override
  String get notSelectedTip => '현재 프록시 그룹은 선택할 수 없습니다';

  @override
  String get changeProxyFailedTip => '프록시를 전환하지 못해 이전 선택을 복원했습니다';

  @override
  String get databaseWriteFailedTip => '변경 사항을 저장하지 못해 되돌렸습니다';

  @override
  String get tip => '안내';

  @override
  String get account => '계정';

  @override
  String get backup => '백업';

  @override
  String get backupSuccess => '백업 완료';

  @override
  String get noInfo => '정보 없음';

  @override
  String get pleaseBindWebDAV => 'WebDAV를 연결하세요';

  @override
  String get bind => '연결';

  @override
  String get connectivity => '연결 상태: ';

  @override
  String get webDAVConfiguration => 'WebDAV 구성';

  @override
  String get address => '주소';

  @override
  String get addressTip => '올바른 WebDAV 주소를 입력하세요';

  @override
  String get password => '비밀번호';

  @override
  String get authentication => '인증';

  @override
  String get authenticationSystemProxyDesc =>
      '인증이 켜져 있는 동안에는 시스템 프록시가 적용되지 않습니다.';

  @override
  String get checkUpdate => '업데이트 확인';

  @override
  String get discoverNewVersion => '새 버전 발견';

  @override
  String get checkUpdateError => '이미 최신 버전입니다';

  @override
  String get goDownload => '다운로드';

  @override
  String get unknown => '알 수 없음';

  @override
  String get country => '지역';

  @override
  String get search => '검색';

  @override
  String get allowBypass => '앱의 VPN 우회 허용';

  @override
  String get externalController => '외부 컨트롤러';

  @override
  String get externalControllerDesc => '외부 컨트롤러는 9090 포트에서 수신합니다.';

  @override
  String get externalControllerSecret => '외부 컨트롤러 시크릿';

  @override
  String get externalControllerCors => '교차 출처 접근 허용';

  @override
  String get externalControllerCorsDesc => '웹 대시보드가 다른 사이트에서 연결할 수 있습니다.';

  @override
  String get ipv6Desc => 'IPv6 트래픽은 IPv6가 켜져 있을 때만 수신됩니다.';

  @override
  String get app => '앱';

  @override
  String get general => '일반';

  @override
  String get startupAndBackground => '시작 및 백그라운드';

  @override
  String get logsAndDiagnostics => '로그 및 진단';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => '통합 지연';

  @override
  String get tcpConcurrent => 'TCP 동시 연결';

  @override
  String get requests => '요청';

  @override
  String get recentRequests => '최근 요청';

  @override
  String get alwaysFindProcess => '항상 프로세스 찾기';

  @override
  String get init => '초기화';

  @override
  String get infiniteTime => '만료되지 않음';

  @override
  String get connections => '연결';

  @override
  String get liveConnections => '실시간 연결';

  @override
  String get speed => '속도';

  @override
  String get closeActiveConnections => '활성 연결 모두 닫기';

  @override
  String closeActiveConnectionsTip(int count) {
    return '활성 연결 $count개를 모두 닫을까요? 사용 중인 앱은 스스로 다시 연결하지만 진행 중인 다운로드나 통화는 끊길 수 있습니다.';
  }

  @override
  String get connectionsAll => '전체';

  @override
  String get connectionsActive => '활성';

  @override
  String get connectionsFailed => '실패';

  @override
  String get connectionsDecrypted => '복호화됨';

  @override
  String get connectionRuleGlobal => '전역 모드';

  @override
  String get connectionRuleNone => '규칙 없음';

  @override
  String get failureRefused => '거부됨';

  @override
  String get failureUnreachable => '도달 불가';

  @override
  String get failureDns => 'DNS 확인 실패';

  @override
  String get dnsNoSuchDomain => '도메인이 존재하지 않음';

  @override
  String get dnsServerFailure => '업스트림 오류';

  @override
  String get dnsRefused => '업스트림이 거부함';

  @override
  String get dnsTimedOut => '쿼리 시간 초과';

  @override
  String get dnsBlockedByRule => '규칙으로 차단됨';

  @override
  String get failureHandshake => '핸드셰이크 실패';

  @override
  String get failureOther => '기타 오류';

  @override
  String get connectionClosed => '종료됨';

  @override
  String get timeline => '타임라인';

  @override
  String get connectionInfo => '정보';

  @override
  String get decryption => '복호화';

  @override
  String connectionRuleIndex(Object number) {
    return '$number번째';
  }

  @override
  String get handshake => '핸드셰이크';

  @override
  String get now => '지금';

  @override
  String get mitmCertificateRefused => '클라이언트가 인증서를 거부함';

  @override
  String get connectionEndLocal => '로컬에서 닫힘';

  @override
  String get connectionEndRemote => '원격에서 닫힘';

  @override
  String get connectionEndFinished => '종료됨';

  @override
  String get connectionEndReset => '재설정됨';

  @override
  String get connectionEndCore => '코어가 닫음';

  @override
  String get fakeIpMapping => 'fake-ip 매핑';

  @override
  String get dnsFromHosts => 'hosts에서';

  @override
  String get condition => '조건';

  @override
  String get addCondition => '조건 추가';

  @override
  String get conditionField => '필드';

  @override
  String get conditionContains => '포함';

  @override
  String get conditionEquals => '같음';

  @override
  String get conditionTip =>
      '같은 필드의 조건은 하나만 맞으면 되고, 다른 필드의 조건은 모두 맞아야 합니다. 검색창도 같은 형식을 씁니다. 예: host:github.com -app:chrome';

  @override
  String get conditionNotContains => '포함 안 함';

  @override
  String get conditionNotEquals => '같지 않음';

  @override
  String get editCondition => '조건 편집';

  @override
  String conditionValuesIn(String field) {
    return '현재 연결의 $field';
  }

  @override
  String conditionShows(String count) {
    return '연결 $count개로 좁혀집니다';
  }

  @override
  String get conditionRows => '같은 줄은 하나만, 모든 줄은 모두 충족';

  @override
  String get clearAll => '모두 지우기';

  @override
  String get conditionOr => '또는';

  @override
  String get selectConnection => '연결을 선택하세요';

  @override
  String get selectConnectionHint => '타임라인, HTTP 요청, 연결 정보가 여기에 표시됩니다';

  @override
  String get selectDnsQuery => '쿼리를 선택하세요';

  @override
  String get selectDnsQueryHint => '응답, 업스트림, 관련 연결이 여기에 표시됩니다';

  @override
  String get relatedConnections => '관련 연결';

  @override
  String get upstream => '업스트림';

  @override
  String get dnsQueryFields => '쿼리';

  @override
  String dnsQueryAskedBy(String initiator) {
    return '$initiator에서 요청';
  }

  @override
  String get dnsConditionTip => '같은 필드의 조건은 하나만 맞으면 되고, 다른 필드의 조건은 모두 맞아야 합니다.';

  @override
  String dnsConditionValuesIn(String field) {
    return '현재 쿼리의 $field';
  }

  @override
  String dnsConditionShows(String count) {
    return '쿼리 $count개로 좁혀집니다';
  }

  @override
  String get connectionPath => '경로';

  @override
  String get processPath => '프로세스 경로';

  @override
  String get proxyNode => '노드';

  @override
  String get closingTime => '종료 시간';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => '이 앱만 보기';

  @override
  String get onlyThisDomain => '이 도메인만 보기';

  @override
  String get hideThisHost => '이 호스트 숨기기';

  @override
  String get copySummary => '요약 복사';

  @override
  String get copyDomain => '도메인 복사';

  @override
  String get copyAnswers => '응답 복사';

  @override
  String get viewHttp => 'HTTP 보기';

  @override
  String get inbound => '인바운드';

  @override
  String get intranetIP => '내부망 IP';

  @override
  String get view => '보기';

  @override
  String get cut => '잘라내기';

  @override
  String get copy => '복사';

  @override
  String get clipboardWriteFailed => '클립보드에 복사하지 못했습니다. 선택 영역이 너무 클 수 있습니다';

  @override
  String get paste => '붙여넣기';

  @override
  String get testUrl => '테스트 URL';

  @override
  String get delayTestTimeout => '지연 테스트 시간 제한';

  @override
  String get sync => '동기화';

  @override
  String get exclude => '최근 작업에서 숨기기';

  @override
  String get compact => '간결하게';

  @override
  String get tab => '탭';

  @override
  String get list => '목록';

  @override
  String get delay => '지연';

  @override
  String get style => '스타일';

  @override
  String get size => '크기';

  @override
  String get sort => '정렬';

  @override
  String get columns => '열';

  @override
  String get proxyGroup => '프록시 그룹';

  @override
  String get go => '이동';

  @override
  String get externalLink => '외부 링크';

  @override
  String get otherContributors => '기타 기여자';

  @override
  String get appIconDesign => '앱 아이콘 디자인';

  @override
  String get autoCloseConnections => '연결 자동 종료';

  @override
  String get onlyStatisticsProxy => '프록시 트래픽만 집계';

  @override
  String get showNotificationStopAction => '알림에 중지 버튼 표시';

  @override
  String get pureBlackMode => '퓨어 블랙 모드';

  @override
  String get sidebar => '사이드바';

  @override
  String get backgroundBlur => '배경 흐림';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get keepAliveIntervalDesc => 'TCP 킵얼라이브 간격';

  @override
  String get entries => '개 항목';

  @override
  String get local => '로컬';

  @override
  String get remote => '원격';

  @override
  String get mode => '모드';

  @override
  String get time => '시간';

  @override
  String get source => '소스';

  @override
  String get action => '동작';

  @override
  String get intelligentSelected => '스마트 선택';

  @override
  String get clipboardImport => '클립보드에서 가져오기';

  @override
  String get clipboardNoPackageNames => '클립보드에 유효한 패키지 이름이 없습니다';

  @override
  String get clipboardExport => '클립보드로 내보내기';

  @override
  String get layout => '레이아웃';

  @override
  String get tight => '좁게';

  @override
  String get standard => '표준';

  @override
  String get ultra => '최고';

  @override
  String get loose => '넓게';

  @override
  String get profilesSort => '프로필 정렬';

  @override
  String get start => '시작';

  @override
  String get runTime => '실행 시간';

  @override
  String get stop => '중지';

  @override
  String get key => '키';

  @override
  String get value => '값';

  @override
  String get options => '옵션';

  @override
  String get enabled => '사용';

  @override
  String get disabled => '사용 안 함';

  @override
  String get loopback => 'UWP 루프백 예외';

  @override
  String get providers => '외부 리소스';

  @override
  String get proxyProviders => '프록시 공급자';

  @override
  String get ruleProviders => '규칙 공급자';

  @override
  String get providerUrlTip => '원격 공급자만 지원합니다';

  @override
  String get ruleSetEmptyTip => '규칙 세트에 사용할 수 있는 항목이 없습니다';

  @override
  String get ruleSetMixedTip => '규칙 세트에 도메인과 IP 범위가 섞여 있어 유형을 판별할 수 없습니다';

  @override
  String get ruleSetInvalidTip => '이 mrs 파일을 읽을 수 없습니다';

  @override
  String get subscriptionInfo => '구독 정보';

  @override
  String get server => '서버';

  @override
  String get ntpInterval => '동기화 간격(분)';

  @override
  String get dialerProxy => '다이얼러 프록시';

  @override
  String get writeToSystem => '시스템에 기록';

  @override
  String get writeToSystemDesc => '시스템에 기록은 Android에서 적용되지 않습니다.';

  @override
  String get sniffer => '스니퍼';

  @override
  String get overrideDestination => '대상 덮어쓰기';

  @override
  String get forceDnsMapping => 'DNS 매핑 강제';

  @override
  String get parsePureIp => '순수 IP 분석';

  @override
  String get forceDomain => '강제 도메인';

  @override
  String get forceDomainDesc => '강제 도메인은 항상 스니핑합니다. 이미 도메인이 있는 다른 연결은 그대로 둡니다.';

  @override
  String get skipDomain => '건너뛸 도메인';

  @override
  String get skipSrcAddress => '건너뛸 출발지 주소';

  @override
  String get skipDstAddress => '건너뛸 목적지 주소';

  @override
  String get sniffProtocols => '프로토콜';

  @override
  String get ports => '포트';

  @override
  String get overrideEntries => '덮어쓰기 항목';

  @override
  String get addOverrideEntry => '덮어쓰기 항목 추가';

  @override
  String get dnsOverrideDesc => '추가한 항목은 URL 및 파일 프로필의 DNS를 대체합니다.';

  @override
  String get settingEntries => '설정';

  @override
  String get addSettingEntry => '설정 추가';

  @override
  String get profileSettingsDesc => '이 프로필에만 적용되며, 추가하지 않은 항목은 기본값을 사용합니다.';

  @override
  String get healthCheck => '상태 확인';

  @override
  String get discardChanges => '변경 사항을 취소하시겠습니까?';

  @override
  String get quickEdit => '빠른 편집';

  @override
  String get status => '상태';

  @override
  String get statusDesc => 'DNS를 끄면 시스템 DNS를 사용합니다.';

  @override
  String get respectRules => '규칙 준수';

  @override
  String get respectRulesDesc => '규칙 준수에는 Proxy Server Nameserver가 필요합니다.';

  @override
  String get dnsMode => 'DNS 모드';

  @override
  String get fakeipRange => 'Fake-IP 범위';

  @override
  String get fakeipFilter => 'Fake-IP 필터';

  @override
  String get useHosts => 'hosts 사용';

  @override
  String get useSystemHosts => '시스템 hosts 사용';

  @override
  String get fallbackFilter => '폴백 필터';

  @override
  String get domain => '도메인';

  @override
  String get listenRoutingMark => '수신 라우팅 마크';

  @override
  String get listenRoutingMarkDesc => '수신 라우팅 마크는 Linux에서만 작동합니다.';

  @override
  String get ipv6Timeout => 'IPv6 타임아웃(ms)';

  @override
  String get cacheAlgorithm => '캐시 알고리즘';

  @override
  String get cacheMaxSize => '캐시 크기';

  @override
  String get fakeipRange6 => 'Fake-IP 범위(IPv6)';

  @override
  String get fakeipFilterMode => 'Fake-IP 필터 모드';

  @override
  String get fakeipTtl => 'Fake-IP TTL';

  @override
  String get reset => '초기화';

  @override
  String get actionView => '표시/숨기기';

  @override
  String get actionStart => '시작/중지';

  @override
  String get actionMode => '모드 전환';

  @override
  String get actionProxy => '시스템 프록시';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => '규칙 모드';

  @override
  String get actionGlobalMode => '전역 모드';

  @override
  String get actionDirectMode => '직접 모드';

  @override
  String get actionDelayTest => '모든 지연 테스트';

  @override
  String get actionUpdateProfiles => '프로필 업데이트';

  @override
  String get disclaimer => '면책 조항';

  @override
  String get disclaimerDesc =>
      'FlClash(이하 \"본 소프트웨어\")를 사용하기 전에 본 고지를 주의 깊게 읽고 충분히 이해해 주세요. \"동의\"를 누르면 아래 내용을 읽고 이해했음을 뜻합니다. 계속하지 않으려면 \"종료\"를 누르세요.';

  @override
  String get disclaimerSoftwareTitle => '소프트웨어의 성격';

  @override
  String get disclaimerSoftwareContent =>
      '본 소프트웨어는 Concord 코어를 기반으로 한 오픈 소스 네트워크 프록시 클라이언트입니다. 구성 관리, 규칙 기반 라우팅, 트래픽 전달과 같은 로컬 도구만 제공합니다.';

  @override
  String get disclaimerNoServiceStatement =>
      '본 소프트웨어 자체는 프록시 서버, 노드, 구독, 네트워크 접속 서비스를 일절 제공하지 않으며, 이러한 서비스의 어떤 제공자와도 제휴, 대리 또는 보증 관계가 없습니다.';

  @override
  String get disclaimerUsageTitle => '사용 안내';

  @override
  String get disclaimerUsageContent =>
      '유료 배포, 끼워 팔기, 상용 서비스의 일부로 사용하는 것 등 누구든 본 소프트웨어로 하는 상업 활동은 본 소프트웨어의 개발자와 무관하며, 개발자는 이를 보증하거나 지원하거나 보장하지 않습니다.\n\n거주 국가 또는 지역의 법령은 직접 준수해야 하며, 본 소프트웨어를 불법적으로 사용하여 생긴 결과는 본인이 책임집니다.';

  @override
  String get disclaimerResponsibilityTitle => '사용자의 책임';

  @override
  String get disclaimerResponsibilityContent =>
      '본 소프트웨어의 사용이 거주지에서 적법한지 확인할 책임은 사용자에게 있으며, 본 소프트웨어로 한 모든 행위와 그 결과에 대한 법적 책임은 사용자 본인이 부담합니다.\n\n가져오는 구독, 노드, 구성은 사용자 본인의 선택입니다. 출처의 적법성, 콘텐츠의 안전성, 서비스의 신뢰성은 사용자와 해당 제공자 사이의 문제입니다.';

  @override
  String get disclaimerThirdPartyTitle => '제3자 콘텐츠';

  @override
  String get disclaimerThirdPartyContent =>
      '구독 링크, 구성 파일, 규칙 세트, 스크립트, 외부 리소스, 외부 링크는 모두 제3자가 제공합니다. 개발자는 이들의 적법성, 정확성, 안전성, 가용성을 심사하거나 보증할 수 없으며 보증하지 않습니다.\n\n제3자 콘텐츠로 인한 데이터 유출, 금전적 손실, 계정 정지 및 기타 손해는 사용자와 해당 제3자 사이에서 해결해야 하며, 개발자는 이에 대해 책임을 지지 않습니다.';

  @override
  String get disclaimerWarrantyTitle => '보증 부인';

  @override
  String get disclaimerWarrantyContent =>
      '본 소프트웨어는 “있는 그대로”, “이용 가능한 상태로” 제공되며, 상품성, 특정 목적에의 적합성, 비침해성, 중단 없는 이용 가능성, 오류 없음, 보안 취약점 없음에 대한 보증을 포함하되 이에 국한되지 않고 명시적이든 묵시적이든 어떠한 종류의 보증도 하지 않습니다.\n\n개발자는 본 소프트웨어가 사용자의 요구를 충족하거나 중단 및 오류 없이 실행될 것임을 보증하지 않습니다.';

  @override
  String get disclaimerLiabilityTitle => '책임의 제한';

  @override
  String get disclaimerLiabilityContent =>
      '관련 법률이 허용하는 최대 범위에서, 개발자와 기여자는 본 소프트웨어의 사용 또는 사용 불능으로 발생하는 직접, 간접, 부수적, 특별, 징벌적 또는 결과적 손해에 대해 책임을 지지 않습니다. 여기에는 데이터 손실, 기기 손상, 네트워크 장애, 사업 중단, 이익 손실 및 그로 인한 법적 분쟁이 포함되며 이에 국한되지 않고, 그러한 손해의 가능성을 사전에 통지받은 경우에도 마찬가지입니다.';

  @override
  String get disclaimerPrivacyTitle => '데이터 수집 및 개인정보 보호';

  @override
  String get disclaimerPrivacyContent =>
      '본 소프트웨어는 구독 URL, 노드 정보, 구성 내용, 방문한 웹사이트, 연결 기록, 트래픽 내용, 로그를 수집하거나 업로드하지 않습니다. 이 데이터는 사용자의 기기에만 저장되며 개발자는 접근할 수 없습니다.\n\n본 소프트웨어는 프로필을 업데이트할 때 사용자가 입력한 구독 URL을 가져오거나 업데이트를 확인할 때 GitHub에 접속하는 등 기능이 필요할 때만 네트워크에 접속합니다.\n\n본 소프트웨어에는 어떤 플랫폼에서도 분석 또는 비정상 종료 보고 서비스가 포함되어 있지 않습니다.';

  @override
  String get disclaimerLicenseTitle => '오픈 소스 라이선스';

  @override
  String get disclaimerLicenseContent =>
      '본 소프트웨어는 GPL-3.0 라이선스로 공개된 오픈 소스입니다. 이 라이선스에 따라 실행, 연구, 수정, 배포할 수 있으며, 본 소프트웨어나 그 수정본을 배포할 때는 마찬가지로 GPL-3.0으로 소스 코드를 제공하고 원래의 저작권 고지를 유지해야 합니다.\n\n본 소프트웨어에 포함된 서드파티 구성 요소(Concord 코어 포함)는 각자의 라이선스를 따릅니다. 다른 사람이 수정하거나 배포한 버전에서 생긴 문제에 대해 원저작자는 책임지지 않습니다.';

  @override
  String get disclaimerChangesTitle => '본 문서의 변경';

  @override
  String get disclaimerChangesContent =>
      '본 고지는 이후 버전에서 개정될 수 있으며, 각 버전에 포함된 내용이 적용됩니다.';

  @override
  String get disclaimerAcceptTitle => '오픈 소스 라이선스와의 관계';

  @override
  String get disclaimerAcceptContent =>
      '본 고지는 소프트웨어의 성격, 위험, 책임을 설명하는 것으로, GPL-3.0에 더해지는 추가 조항이 아니며 해당 라이선스가 부여하는 실행, 복제, 수정, 배포 등 어떤 권리도 제한하지 않습니다. 둘이 다를 경우 GPL-3.0이 우선합니다.';

  @override
  String get disclaimerRestateTitle => '문구 다시 입력';

  @override
  String get disclaimerRestateTip =>
      '내용을 이해했는지 확인하기 위해 아래 입력란에 다음 문구를 그대로 입력하세요.';

  @override
  String get disclaimerRestateHint => '위 문구를 입력하세요';

  @override
  String get disclaimerRestateMismatch => '문구와 일치하지 않습니다';

  @override
  String get disclaimerAcknowledgeTitle => '문구 확인';

  @override
  String get disclaimerAcknowledgeTip =>
      '내용을 이해했는지 확인하기 위해 다음 문구를 읽고 아래 항목에 체크하세요.';

  @override
  String get disclaimerAcknowledgeLabel => '이 문구를 읽고 이해했습니다';

  @override
  String get agree => '동의';

  @override
  String get hotkeyManagement => '단축키 관리';

  @override
  String get hotkeyDesc => '전역 단축키는 창이 숨겨져 있어도 작동합니다. 동작을 눌러 키 조합을 기록하세요.';

  @override
  String get hotkeyNotSet => '설정 안 됨';

  @override
  String get pressKeyboard => '키 조합을 누르세요';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return '$modifiers 중 하나 이상을 포함하세요';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return '이미 “$action”에서 사용 중입니다. 저장하면 이쪽으로 옮겨집니다.';
  }

  @override
  String get hotkeyUnavailable => '등록되지 않음: 다른 앱이 사용 중일 수 있습니다';

  @override
  String get remove => '제거';

  @override
  String get noNetwork => '네트워크 없음';

  @override
  String get exportLogs => '로그 내보내기';

  @override
  String get exportSuccess => '내보내기 완료';

  @override
  String get iconStyle => '아이콘 스타일';

  @override
  String get iconStyleFilled => '채움';

  @override
  String get iconStylePlain => '기본';

  @override
  String get iconStyleHidden => '숨김';

  @override
  String get filter => '필터';

  @override
  String get hideTimeoutProxies => '시간 초과된 프록시 숨기기';

  @override
  String get network => '네트워크';

  @override
  String get bypassDomain => '우회 도메인';

  @override
  String get pacMode => 'PAC 모드';

  @override
  String get pacScript => 'PAC 스크립트';

  @override
  String get bypassDomainDesc => '우회 도메인은 시스템 프록시가 켜져 있을 때만 적용됩니다.';

  @override
  String get bypassLocalWindowsOnly => 'Windows 전용: 점이 없는 호스트 이름';

  @override
  String get resetTip => '초기화하시겠습니까?';

  @override
  String get icon => '아이콘';

  @override
  String get noData => '데이터 없음';

  @override
  String get fontFamily => '글꼴';

  @override
  String get installedFonts => '설치된 글꼴';

  @override
  String get toggle => '전환';

  @override
  String get system => '시스템';

  @override
  String get routeAddress => '라우팅 주소';

  @override
  String get interfaceNameMode => '아웃바운드 인터페이스';

  @override
  String get interfaceNameModeClear => '지정 안 함';

  @override
  String get interfaceNameModeFollow => '구성 따르기';

  @override
  String get interfaceNameModeCustom => '사용자 지정';

  @override
  String get interfaceName => '인터페이스 이름';

  @override
  String get copyEnvVar => '환경 변수 복사';

  @override
  String get memoryInfo => '메모리 정보';

  @override
  String get total => '합계';

  @override
  String get releaseMemory => '메모리 해제';

  @override
  String get memoryCoreHeapInuse => '사용 중인 힙';

  @override
  String get memoryCoreHeapIdle => '유휴 힙';

  @override
  String get memoryCoreStack => '고루틴 스택';

  @override
  String get memoryCoreRuntime => '런타임 오버헤드';

  @override
  String get memoryCoreNotRunning => '코어가 실행 중이 아닙니다';

  @override
  String get memoryAppResident => '상주 메모리';

  @override
  String get memoryAppShared => '앱 및 공유';

  @override
  String get memoryEstimateDesc =>
      '프로세스 상주 메모리로 추정한 값이며 시스템에 표시되는 값과 다를 수 있습니다.';

  @override
  String get memoryEstimateSharedDesc =>
      '코어는 앱 프로세스 안에서 실행됩니다. 코어의 점유량은 런타임 통계로 추정하며, 나머지는 앱 및 공유 메모리로 집계합니다.';

  @override
  String get memoryReleased => '메모리를 해제했습니다';

  @override
  String memoryReleasedSize(Object size) {
    return '$size 해제됨';
  }

  @override
  String get releaseMemoryFailed => '메모리를 해제하지 못했습니다';

  @override
  String get dialog => '대화상자';

  @override
  String get cancel => '취소';

  @override
  String get fileIsUpdate => '파일이 수정되었습니다. 변경 사항을 저장하시겠습니까?';

  @override
  String get profileHasUpdate => '프로필이 수정되었습니다. 자동 업데이트를 끄시겠습니까?';

  @override
  String get hasCacheChange => '변경 사항을 캐시하시겠습니까?';

  @override
  String get copySuccess => '복사했습니다';

  @override
  String get copyLink => '링크 복사';

  @override
  String get exportFile => '파일 내보내기';

  @override
  String get cacheCorrupt => '캐시가 손상되었습니다. 지우시겠습니까?';

  @override
  String get detectionTip => '서드파티 API에 의존하므로 참고용으로만 사용하세요';

  @override
  String get listen => '수신';

  @override
  String get undo => '실행 취소';

  @override
  String get redo => '다시 실행';

  @override
  String get lineWrap => '자동 줄 바꿈';

  @override
  String get none => '없음';

  @override
  String get advancedConfig => '고급 구성';

  @override
  String get addRule => '규칙 추가';

  @override
  String get content => '내용';

  @override
  String get ruleTarget => '규칙 대상';

  @override
  String get exitDefault => '기본값';

  @override
  String get customExit => '사용자 지정 출구';

  @override
  String get inputExitName => '출구 이름을 입력하세요';

  @override
  String get scriptFailed => '스크립트 실행에 실패했습니다';

  @override
  String get noResolve => 'IP 확인 안 함';

  @override
  String get saveChanges => '변경 사항을 저장하시겠습니까?';

  @override
  String get applyNow => '지금 적용';

  @override
  String get applied => '적용했습니다';

  @override
  String get cannotSave => '저장할 수 없음';

  @override
  String get navigationBarStyle => '하단 바';

  @override
  String get floating => '플로팅';

  @override
  String get docked => '고정';

  @override
  String get slide => '슬라이드';

  @override
  String get fade => '페이드';

  @override
  String get pureBlack => '퓨어 블랙';

  @override
  String get customColor => '사용자 지정 색상';

  @override
  String get colorStyle => '색상 스타일';

  @override
  String get grid => '격자';

  @override
  String get spectrum => '스펙트럼';

  @override
  String get sliders => '슬라이더';

  @override
  String get hue => '색조';

  @override
  String get saturation => '채도';

  @override
  String get brightness => '밝기';

  @override
  String get hex => '16진수';

  @override
  String get monochromeScheme => '모노크롬';

  @override
  String get vividStyle => '선명';

  @override
  String get tintedStyle => '틴트';

  @override
  String get softStyle => '부드러움';

  @override
  String get developerMode => '개발자 모드';

  @override
  String get developerModeEnableTip => '개발자 모드가 켜졌습니다.';

  @override
  String get messageTest => '메시지 테스트';

  @override
  String get messageTestTip => '이것은 메시지입니다.';

  @override
  String get crashTest => '비정상 종료 테스트';

  @override
  String get crashDetected => '비정상 종료 감지됨';

  @override
  String crashDetectedTip(Object name) {
    return '앱이 두 번 연속 시작을 완료하지 못했습니다. 반복을 끊기 위해 프로필 $name의 선택을 해제하고 자동 설정을 건너뛰었습니다. 언제든지 다시 선택할 수 있습니다.';
  }

  @override
  String get launchInterrupted => '시작이 완료되지 않음';

  @override
  String get launchInterruptedTip =>
      '지난번 시작하는 중에 앱이 예기치 않게 종료되었습니다. 이번 실행에서는 자동 설정을 건너뛰었으니 직접 시작하여 다시 시도하세요.';

  @override
  String get clearData => '데이터 지우기';

  @override
  String get textScale => '글자 크기 조절';

  @override
  String get textScalePreview => '앱의 글자가 이렇게 표시됩니다';

  @override
  String get followSystem => '시스템 설정 따르기';

  @override
  String get internet => '인터넷';

  @override
  String get systemApp => '시스템 앱';

  @override
  String get noNetworkApp => '네트워크 미사용 앱';

  @override
  String get restoreStrategy => '복원 방식';

  @override
  String get restoreStrategyOverride => '덮어쓰기';

  @override
  String get restoreStrategyCompatible => '호환';

  @override
  String get logsTest => '로그 테스트';

  @override
  String emptyTip(Object label) {
    return '$label을(를) 입력하세요';
  }

  @override
  String urlTip(Object label) {
    return '$label은(는) URL이어야 합니다';
  }

  @override
  String get invalidLinkTip => '구독 링크 또는 프록시 공유 링크가 아닙니다';

  @override
  String numberTip(Object label) {
    return '$label은(는) 숫자여야 합니다';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label은(는) $min에서 $max 사이여야 합니다';
  }

  @override
  String get interval => '간격';

  @override
  String existsTip(Object label) {
    return '$label이(가) 이미 있습니다';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label은(는) 최대 $max자까지 입력할 수 있습니다';
  }

  @override
  String get singleImport => '개별 가져오기';

  @override
  String get batchImport => '일괄 가져오기';

  @override
  String get batchUrlInputTip => '한 줄에 URL 하나씩';

  @override
  String get batchLinkInputTip => '한 줄에 링크 하나씩';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '추가 $count개, 이미 있어서 건너뜀 $skipped개';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return '$line행: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label은(는) 하나만 입력해야 합니다';
  }

  @override
  String deleteTip(Object label) {
    return '이 $label을(를) 삭제하시겠습니까?';
  }

  @override
  String deleteMultipTip(Object label) {
    return '선택한 $label을(를) 삭제하시겠습니까?';
  }

  @override
  String nullTip(Object label) {
    return '$label이(가) 아직 없습니다';
  }

  @override
  String get script => '스크립트';

  @override
  String get color => '색상';

  @override
  String get unnamed => '이름 없음';

  @override
  String get pleaseEnterScriptName => '스크립트 이름을 입력하세요';

  @override
  String get mixedPort => '혼합 포트';

  @override
  String get socksPort => 'SOCKS 포트';

  @override
  String get redirPort => 'Redir 포트';

  @override
  String get tproxyPort => 'TProxy 포트';

  @override
  String portTip(Object label) {
    return '$label은(는) 1024에서 49151 사이여야 합니다';
  }

  @override
  String get portConflictTip => '다른 포트를 입력하세요';

  @override
  String get import => '가져오기';

  @override
  String get importFile => '파일에서 가져오기';

  @override
  String get importUrl => 'URL에서 가져오기';

  @override
  String get startFromScratch => '처음부터 시작';

  @override
  String details(Object label) {
    return '$label 상세 정보';
  }

  @override
  String get creationTime => '생성 시간';

  @override
  String get process => '프로세스';

  @override
  String get host => '호스트';

  @override
  String get destination => '목적지';

  @override
  String get destinationGeoIP => '목적지 GeoIP';

  @override
  String get destinationIPASN => '목적지 IP ASN';

  @override
  String get specialProxy => '특수 프록시';

  @override
  String get specialRules => '특수 규칙';

  @override
  String get remoteDestination => '원격 목적지';

  @override
  String get networkType => '네트워크 유형';

  @override
  String get proxyChains => '프록시 체인';

  @override
  String get log => '로그';

  @override
  String get connection => '연결';

  @override
  String get request => '요청';

  @override
  String get connected => '연결됨';

  @override
  String get disconnected => '연결 끊김';

  @override
  String get connecting => '연결 중…';

  @override
  String get dnsHijacking => 'DNS 하이재킹';

  @override
  String get coreStatus => '코어 상태';

  @override
  String get appendSystemDns => '시스템 DNS 추가';

  @override
  String get editRule => '규칙 편집';

  @override
  String get addedRules => '추가한 규칙';

  @override
  String get addedRulesAfterScript => '스크립트 실행 후 프로필 규칙 앞에 삽입됩니다';

  @override
  String get controlGlobalAddedRules => '전역 추가 규칙 관리';

  @override
  String get quickActions => '빠른 작업';

  @override
  String get rulePresetBlockQuic => 'QUIC 차단';

  @override
  String get rulePresetBlockStun => 'STUN 차단';

  @override
  String get rulePresetBlockDot => 'DNS over TLS 차단';

  @override
  String get rulePresetBlockLoopback => '프록시 루프백 차단';

  @override
  String get rulePresetSystemServicesDirect => 'Apple 및 Microsoft 직접 연결';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent 직접 연결';

  @override
  String get rulePresetLanDirect => 'LAN 직접 연결';

  @override
  String get extendScript => '확장 스크립트';

  @override
  String get goToConfigureScript => '스크립트 구성으로 이동';

  @override
  String get goToConfigureAddedRules => '추가한 규칙 구성으로 이동';

  @override
  String get editGlobalRules => '전역 규칙 편집';

  @override
  String get confirmForceCrashCore => '코어를 강제로 비정상 종료시키시겠습니까?';

  @override
  String get confirmClearAllData => '모든 데이터를 지우시겠습니까?';

  @override
  String get loading => '로드 중…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count년 전',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개월 전',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일 전',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count시간 전',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count분 전',
    );
    return '$_temp0';
  }

  @override
  String get justNow => '방금';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count년 전',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개월 전',
    );
    return '$_temp0';
  }

  @override
  String daysAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일 전',
    );
    return '$_temp0';
  }

  @override
  String hoursAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count시간 전',
    );
    return '$_temp0';
  }

  @override
  String minutesAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count분 전',
    );
    return '$_temp0';
  }

  @override
  String get noLongerRemind => '다시 알리지 않음';

  @override
  String get turnOn => '켜기';

  @override
  String get turnOff => '끄기';

  @override
  String get vpnConfigChangeDetected => 'VPN 관련 구성이 변경되었습니다. 눌러서 재시작';

  @override
  String get restart => '다시 시작';

  @override
  String get speedStatistics => '속도 통계';

  @override
  String get resetPageChangesTip => '이 페이지에 변경 사항이 있습니다. 초기화하시겠습니까?';

  @override
  String get customProfile => '사용자 지정';

  @override
  String get customResources => '사용자 지정';

  @override
  String get unknownNetworkError => '알 수 없는 네트워크 오류';

  @override
  String get backupFromNewerVersion =>
      '이 백업은 더 최신 버전의 앱에서 만들어졌습니다. 복원하기 전에 앱을 업데이트하세요';

  @override
  String get networkTimeoutError => '요청 시간이 초과되었습니다. 네트워크나 프록시를 확인한 후 다시 시도하세요';

  @override
  String get networkHostLookupError =>
      '서버 주소를 확인할 수 없습니다. URL이 올바른지, DNS가 정상인지 확인하세요';

  @override
  String get monochromeIcon => '모노크롬 아이콘';

  @override
  String get networkConnectionError =>
      '서버에 연결할 수 없습니다. 네트워크 연결이나 프록시 설정을 확인하세요';

  @override
  String get networkTlsError =>
      '보안 연결에 실패했습니다. 서버 인증서가 올바르지 않거나 연결이 가로채이고 있을 수 있습니다';

  @override
  String get networkCancelledError => '요청이 취소되었습니다';

  @override
  String networkAccessDeniedError(Object code) {
    return '서버가 접근을 거부했습니다(HTTP $code). 링크가 만료되었거나 자격 증명이 잘못되었을 수 있습니다';
  }

  @override
  String networkNotFoundError(Object code) {
    return '이 주소에서 아무것도 찾지 못했습니다(HTTP $code). URL이 올바른지 확인하세요';
  }

  @override
  String get networkRateLimitedError => '요청이 너무 많습니다(HTTP 429). 잠시 후 다시 시도하세요';

  @override
  String networkServerError(Object code) {
    return '서버에 문제가 발생했습니다(HTTP $code). 나중에 다시 시도하세요';
  }

  @override
  String networkBadResponseError(Object code) {
    return '서버가 요청을 거부했습니다(HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return '네트워크 요청 실패: $detail';
  }

  @override
  String get invalidBackupFile => '올바르지 않은 백업 파일';

  @override
  String backupTooManyFiles(Object count) {
    return '백업 파일 수가 제한($count개)을 초과했습니다';
  }

  @override
  String backupTooLarge(Object size) {
    return '백업의 압축 해제 크기가 제한($size MB)을 초과했습니다';
  }

  @override
  String get pruneCache => '캐시 정리';

  @override
  String get backupAndRestore => '백업 및 복원';

  @override
  String get restore => '복원';

  @override
  String get restoreSuccess => '복원 완료';

  @override
  String get restoreOnlyConfig => '프로필만 복원';

  @override
  String get restoreAllData => '모든 데이터 복원';

  @override
  String get addProfile => '프로필 추가';

  @override
  String get delayTest => '지연 테스트';

  @override
  String get proxyGroupEmpty => '프록시 그룹이 비어 있습니다';

  @override
  String get confirmExitWindow => '현재 창을 닫으시겠습니까?';

  @override
  String get optional => '선택 사항';

  @override
  String get maxFailedTimes => '최대 실패 횟수';

  @override
  String get testInterval => '테스트 간격';

  @override
  String get excludeFilter => '제외 필터';

  @override
  String get expectedStatus => '예상 상태';

  @override
  String get strategy => '전략';

  @override
  String get tolerance => '허용 오차';

  @override
  String get inputProxyGroupName => '프록시 그룹 이름을 입력하세요';

  @override
  String get helperCorruptTip =>
      '헬퍼 서비스를 사용할 수 없어 TUN 모드를 켤 수 없습니다. FlClash를 다시 설치하여 복구하세요.';

  @override
  String get helperInsecureDirTip =>
      'Helper가 복사되는 폴더(Program Files의 FlClashHelperService)를 다른 계정에서 수정할 수 있어 헬퍼 서비스를 등록할 수 없습니다. 해당 폴더의 권한을 확인한 뒤 다시 시도하세요.';

  @override
  String get tunAuthorizationFailed => 'TUN 권한을 받지 못해 이번 실행에서는 TUN을 사용하지 않습니다.';

  @override
  String get sudoPasswordTitle => 'sudo 비밀번호를 입력하세요';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows에서 FlClashCore.exe 실행을 거부했습니다(오류 $code). Smart App Control이나 AppLocker와 같은 앱 제어 정책이 서명되지 않은 프로그램을 차단합니다. 해당 정책에서 FlClash를 허용하거나 정책을 끈 후 다시 시도하세요.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      '서명되지 않아 Windows Smart App Control이 FlClashCore.exe를 차단했습니다. Windows 보안 → 앱 및 브라우저 컨트롤 → Smart App Control 설정에서 끔을 선택한 후 FlClash를 다시 시작하세요. Smart App Control은 Windows를 다시 설치하지 않으면 다시 켤 수 없습니다.';

  @override
  String get hideFromList => '목록에서 숨기기';

  @override
  String get testWhenUsed => '사용할 때 테스트';

  @override
  String get disableUDP => 'UDP 사용 안 함';

  @override
  String get confirmDeleteProxyGroup => '이 프록시 그룹을 삭제하시겠습니까?';

  @override
  String get ruleEmpty => '규칙이 비어 있습니다';

  @override
  String get inputRuleContent => '규칙 내용을 입력하세요';

  @override
  String get ruleSet => '규칙 세트';

  @override
  String get selectRuleSet => '규칙 세트를 선택하세요';

  @override
  String get splitStrategy => '분할 전략';

  @override
  String get selectSplitStrategy => '분할 전략을 선택하세요';

  @override
  String get noResolveHostname => '호스트 이름 확인 안 함';

  @override
  String get matchSourceIp => '출발지 IP 일치';

  @override
  String get basicInfo => '기본 정보';

  @override
  String get additionalParameters => '추가 매개변수';

  @override
  String get proxyType => '프록시 유형';

  @override
  String get basicStrategy => '기본 전략';

  @override
  String get editProxy => '프록시 편집';

  @override
  String get addNodes => '노드 추가';

  @override
  String get addProxyGroup => '프록시 그룹 추가';

  @override
  String get editProxyGroup => '프록시 그룹 편집';

  @override
  String get iconUrl => '아이콘 URL';

  @override
  String get iconRecords => '아이콘 기록';

  @override
  String get custom => '사용자 지정';

  @override
  String get ruleActionDomainDesc => '전체 도메인 일치';

  @override
  String get ruleActionDomainSuffixDesc => '도메인 접미사 일치';

  @override
  String get ruleActionDomainKeywordDesc => '도메인 키워드 일치';

  @override
  String get ruleActionDomainRegexDesc => '도메인 정규식 일치';

  @override
  String get ruleActionDomainWildcardDesc => '와일드카드 일치, *와 ?만 지원';

  @override
  String get ruleActionGeositeDesc => 'Geosite의 도메인 일치';

  @override
  String get ruleActionIpCidrDesc => 'IP 주소 범위 일치';

  @override
  String get ruleActionIpCidr6Desc => 'IP 주소 범위 일치, IP-CIDR6는 별칭일 뿐입니다';

  @override
  String get ruleActionIpSuffixDesc => 'IP 접미사 범위 일치';

  @override
  String get ruleActionIpAsnDesc => 'IP의 ASN 일치';

  @override
  String get ruleActionGeoipDesc => 'IP의 국가 코드 일치';

  @override
  String get ruleActionSrcGeoipDesc => '출발지 IP의 국가 코드 일치';

  @override
  String get ruleActionSrcIpAsnDesc => '출발지 IP의 ASN 일치';

  @override
  String get ruleActionSrcIpCidrDesc => '출발지 IP 주소 범위 일치';

  @override
  String get ruleActionSrcIpSuffixDesc => '출발지 IP 접미사 범위 일치';

  @override
  String get ruleActionDstPortDesc => '목적지 포트 범위 일치';

  @override
  String get ruleActionSrcPortDesc => '출발지 포트 범위 일치';

  @override
  String get ruleActionInPortDesc => '인바운드 포트 일치';

  @override
  String get ruleActionInTypeDesc => '인바운드 유형 일치';

  @override
  String get ruleActionInUserDesc => '인바운드 사용자 이름 일치, 여러 사용자 이름은 /로 구분';

  @override
  String get ruleActionInNameDesc => '인바운드 이름 일치';

  @override
  String get ruleActionRematchNameDesc => '리매치 이름 일치, 여러 이름은 /로 구분';

  @override
  String get ruleActionProcessPathDesc => '전체 프로세스 경로로 일치';

  @override
  String get ruleActionProcessPathRegexDesc => '프로세스 경로 정규식으로 일치';

  @override
  String get ruleActionProcessPathWildcardDesc => '프로세스 경로 와일드카드로 일치, *와 ?만 지원';

  @override
  String get ruleActionProcessNameDesc => '프로세스 이름으로 일치, Android에서는 패키지 이름과 일치';

  @override
  String get ruleActionProcessNameRegexDesc =>
      '프로세스 이름 정규식으로 일치, Android에서는 패키지 이름과 일치';

  @override
  String get ruleActionProcessNameWildcardDesc => '프로세스 이름 와일드카드로 일치, *와 ?만 지원';

  @override
  String get ruleActionUidDesc => 'Linux 사용자 ID 일치';

  @override
  String get ruleActionNetworkDesc => 'TCP 또는 UDP 일치';

  @override
  String get ruleActionDscpDesc => 'DSCP 마크 일치(tproxy UDP 인바운드 전용)';

  @override
  String get ruleActionRuleSetDesc => '규칙 세트 참조, rule-providers 필요';

  @override
  String get ruleActionAndDesc => '논리 규칙 AND';

  @override
  String get ruleActionOrDesc => '논리 규칙 OR';

  @override
  String get ruleActionNotDesc => '논리 규칙 NOT';

  @override
  String get ruleActionSubRuleDesc => '하위 규칙으로 일치, 괄호에 유의';

  @override
  String get ruleActionMatchDesc => '모든 요청과 일치, 조건 불필요';

  @override
  String get contentNotEmpty => '내용을 입력하세요';

  @override
  String get splitStrategyNotEmpty => '분할 전략을 입력하세요';

  @override
  String get timeout => '시간 초과';

  @override
  String get delayFailed => '실패';

  @override
  String invalidSubRule(Object subRule) {
    return '올바르지 않은 SUB_RULE: $subRule';
  }

  @override
  String invalidPolicy(Object target) {
    return '올바르지 않은 정책: $target';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '올바르지 않은 프록시 공급자: $providerName';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '올바르지 않은 규칙 세트: $ruleSet';
  }

  @override
  String get invalidNetworkContent => 'tcp 또는 udp만 지원합니다';

  @override
  String get invalidRangeContent => '80 또는 8000-9000과 같은 숫자나 범위를 /로 구분하여 입력하세요';

  @override
  String get invalidDscpContent => 'DSCP 마크는 63을 넘을 수 없습니다';

  @override
  String get invalidCidrContent => '192.168.0.0/16과 같은 CIDR 형식의 IP 범위를 입력하세요';

  @override
  String get invalidPortRangeContent => '443 또는 8000-9000과 같은 포트나 범위를 입력하세요';

  @override
  String get invalidHostContent => '도메인 또는 IP 주소를 입력하세요';

  @override
  String get invalidListenContent => '0.0.0.0:1053과 같은 주소와 포트를 입력하세요';

  @override
  String invalidProxy(Object proxyName) {
    return '올바르지 않은 프록시: $proxyName';
  }

  @override
  String get locationPermissionRequired => '위치 권한 필요';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. 시스템 설정 > 개인정보 보호 및 보안을 엽니다\n2. 위치 서비스를 선택합니다\n3. 목록에서 $appName을(를) 찾아 체크합니다\n\n완료되면 앱으로 돌아와 계속하세요. 협조해 주셔서 감사합니다.';
  }

  @override
  String get prerequisites => '사전 요건';

  @override
  String get ignoreBatteryOptimization => '배터리 최적화 무시';

  @override
  String get locationPermission => '위치 권한';

  @override
  String get locationPermissionDesc =>
      '시스템에서 Wi-Fi 이름을 읽으려면 위치 권한이 필요합니다. Android에서는 “항상 허용”을 선택해야 하며, 그렇지 않으면 앱이 백그라운드에 있을 때 Wi-Fi 이름을 읽을 수 없습니다.';

  @override
  String get excludeSsids => '제외할 SSID';

  @override
  String get excludeSsidsDesc => '제외 SSID의 Wi-Fi에 연결되면 앱의 실행 상태가 자동으로 전환됩니다.';

  @override
  String get ssidsEmpty => 'SSID가 비어 있습니다';

  @override
  String get onDemand => '필요 시 실행';

  @override
  String get locationPermissionDeniedMessage =>
      '위치 권한이 거부되어 현재 Wi-Fi 이름을 읽을 수 없습니다. 시스템 설정에서 위치 권한을 직접 켜 주세요.';

  @override
  String get addSsid => 'SSID 추가';

  @override
  String get editSsid => 'SSID 편집';

  @override
  String get authorized => '허용됨';

  @override
  String get tapToAuthorize => '눌러서 허용';

  @override
  String get suspended => '일시 중지됨…';

  @override
  String get resourceUpdateInterval => '자동 업데이트 간격';

  @override
  String get resourceUpdateIntervalTip => '자동 업데이트 간격은 0보다 커야 합니다';

  @override
  String get hours => '시간';

  @override
  String get minutes => '분';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name: 이미 최신 상태입니다';
  }

  @override
  String geoUpdated(Object name) {
    return '$name: 업데이트됨';
  }

  @override
  String secondsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count초',
    );
    return '$_temp0';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '프록시 $label개',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '규칙 $label개',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '프록시 그룹 $label개',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => '호환성 변경';

  @override
  String get changelogFeatures => '새로운 기능';

  @override
  String get changelogFixes => '버그 수정';

  @override
  String get changelogPerformance => '성능';

  @override
  String get changelogReverts => '되돌림';

  @override
  String get close => '닫기';

  @override
  String get back => '뒤로';

  @override
  String get minimize => '최소화';

  @override
  String get maximize => '최대화';

  @override
  String get unmaximize => '이전 크기로 복원';

  @override
  String get pinWindow => '창 고정';

  @override
  String get unpinWindow => '창 고정 해제';

  @override
  String get exitFullScreen => '전체 화면 종료';

  @override
  String get torch => '손전등';

  @override
  String get pickFromAlbum => '앨범에서 선택';

  @override
  String get scrollToSelected => '선택 항목으로 스크롤';

  @override
  String viewAllInApp(Object count) {
    return '앱에서 모두 보기 (총 $count개)';
  }

  @override
  String get showMore => '펼치기';

  @override
  String get showLess => '접기';

  @override
  String get previousMatch => '이전 결과';

  @override
  String get nextMatch => '다음 결과';

  @override
  String get clearSearch => '검색 지우기';

  @override
  String get noSearchResults => '일치하는 결과 없음';

  @override
  String get noActiveConnections => '활성 연결이 없습니다';

  @override
  String get noFailedConnections => '실패한 연결이 없습니다';

  @override
  String get noFailedDnsQueries => '실패한 DNS 쿼리가 없습니다';

  @override
  String get noCachedDnsQueries => '캐시에서 응답한 DNS 쿼리가 없습니다';

  @override
  String get noFailedHttpRequests => '실패한 HTTP 요청이 없습니다';

  @override
  String get noRewrittenHttpRequests => '재작성된 HTTP 요청이 없습니다';

  @override
  String get showPassword => '비밀번호 표시';

  @override
  String get hidePassword => '비밀번호 숨기기';

  @override
  String get authorize => '허용';

  @override
  String get installedAppsPermissionRequired => '앱 목록 권한 필요';

  @override
  String get installedAppsPermissionDesc =>
      '이 시스템은 권한을 허용하기 전까지 설치된 앱 목록을 숨깁니다. 앱별 프록시를 구성하려면 권한을 허용하세요.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      '앱 목록 권한이 거부되어 설치된 앱을 표시할 수 없습니다. 시스템 설정에서 직접 허용해 주세요.';

  @override
  String get outboundIp => '아웃바운드 IP';

  @override
  String get ipAddress => 'IP 주소';

  @override
  String get ipQualityGood => '양호';

  @override
  String get ipQualityNormal => '보통';

  @override
  String get ipQualityRisky => '위험';

  @override
  String get ipType => '유형';

  @override
  String get ipTypeResidential => '가정용';

  @override
  String get ipTypeMobile => '모바일 네트워크';

  @override
  String get ipTypeBusiness => '기업용';

  @override
  String get ipTypeHosting => '데이터 센터';

  @override
  String get ipFlagProxy => '프록시';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => '악용 이력';

  @override
  String get ipOrganization => '조직';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => '출처';

  @override
  String get ipQualityFailed => 'IP 유형을 확인할 수 없습니다';

  @override
  String get ipQualityRetry => '다시 확인';

  @override
  String get ipSourceNoType => '유형 없음';

  @override
  String get ipSourceRateLimited => '요청 제한됨';

  @override
  String get ipSourceIpMismatch => '아웃바운드 IP가 다름';

  @override
  String get ipScore => '청결도';

  @override
  String get ipScoreBreakdown => '점수 내역';

  @override
  String get ipScoreClear => '기록 없음';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '소스 $hits/$total 감지';
  }

  @override
  String get ipScoreUnavailable => '점수 없음';

  @override
  String get ipScoreNoDeductions => '감점 없음';

  @override
  String get hideIp => 'IP 숨기기';

  @override
  String get editorUnavailable => '편집기를 사용할 수 없음';

  @override
  String get replace => '바꾸기';

  @override
  String get replaceAll => '모두 바꾸기';

  @override
  String get cameraPermissionRequired => '카메라 권한 필요';

  @override
  String get cameraPermissionDesc =>
      'QR 코드를 스캔하려면 시스템 설정에서 카메라 접근을 허용하거나, 앨범에서 QR 코드 이미지를 선택하세요.';

  @override
  String get cameraUnavailable => '카메라를 사용할 수 없음';

  @override
  String get retry => '다시 시도';

  @override
  String get invalidProfileQrcode => '이 QR 코드에는 프로필 링크가 없습니다';

  @override
  String get dnsQueries => 'DNS 쿼리';

  @override
  String get recordType => '레코드 유형';

  @override
  String get answers => '응답';

  @override
  String get responseCode => '응답 코드';

  @override
  String get error => '오류';

  @override
  String get initiator => '요청자';

  @override
  String get cache => '캐시';

  @override
  String get yes => '예';

  @override
  String get no => '아니요';

  @override
  String get nonTextProviderFile => '이 외부 리소스는 텍스트 파일이 아닙니다';

  @override
  String get addCustomProxy => '프록시 추가';

  @override
  String get definitionNotMap => '구성은 이름과 유형이 있는 YAML 매핑이어야 합니다';

  @override
  String get ruleTextInvalid =>
      '규칙은 DOMAIN,example.com,DIRECT처럼 지원하는 유형으로 시작해야 합니다';

  @override
  String get ruleListInvalid =>
      '규칙은 항목마다 규칙 하나인 YAML 목록이어야 합니다. 예: - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => '링크에서 읽을 수 있는 프록시가 없습니다';

  @override
  String shareLinkUnreadable(Object link) {
    return '읽을 수 있는 프록시가 없습니다: $link';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name 외 (프록시 $count개)';
  }

  @override
  String get singleShareLinkOnly =>
      '여기에는 링크를 하나만 입력하세요. 여러 개는 목록의 빠른 편집에서 편집하세요';

  @override
  String get username => '사용자 이름';

  @override
  String get emptyFallback => '빈 폴백';

  @override
  String get defaultSelected => '기본 선택';

  @override
  String get hashByInUser => '인바운드 사용자별 해시';

  @override
  String get appProxiesEmpty => '로컬 프록시 없음';

  @override
  String get nodes => '노드';

  @override
  String get localProxies => '로컬 프록시';

  @override
  String get customIssueEmptyName => '이름이 비어 있습니다';

  @override
  String customIssueReservedName(Object name) {
    return '내장 정책 이름이라 여기에서 사용할 수 없습니다: $name';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return '다른 프록시 또는 프록시 그룹이 이미 사용 중인 이름입니다: $name';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return '코어가 이 프록시를 해석할 수 없습니다: $message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return '존재하지 않는 프록시 또는 정책: $names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return '존재하지 않는 프록시 공급자: $names';
  }

  @override
  String get customIssueNoProxySource => '선택한 프록시나 프록시 공급자가 없어 코어가 이 그룹을 거부합니다';

  @override
  String customIssueGroupLoop(Object path) {
    return '프록시 그룹이 서로를 순환 참조합니다: $path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return '빈 폴백은 프록시여야 하지만 존재하지 않거나 프록시 그룹입니다: $name';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '올바른 정규식이 아닙니다($name): $message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return '존재하지 않는 다이얼러 프록시: $name';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy이(가) $target을(를) 거쳐 다시 $proxy(으)로 돌아오므로 다이얼이 순환합니다';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return '$name을(를) 거치는 다이얼이 이를 사용하는 프록시로 되돌아와 연결을 중단했습니다';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return '스크립트 $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return '문제가 있는 항목 $count개, 이 프로필을 적용하면 실패할 수 있습니다';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label은(는) 아직 $profiles에서 사용 중이며, 삭제하면 해당 프로필이 제대로 작동하지 않습니다. 삭제하시겠습니까?';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label은(는) 이 프로필의 규칙, 프록시 그룹, 다이얼러 프록시, DNS 또는 NTP에서 아직 참조 중이며, 삭제하면 작동하지 않게 됩니다. 삭제하시겠습니까?';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return '다음 프록시가 삭제됩니다: $removed. 이름이 바뀐 줄은 새 프록시로 간주되며, 삭제된 프록시를 지정한 사용자 지정 프로필에는 누락으로 표시됩니다. 그래도 적용하시겠습니까?';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return '다음 프록시가 삭제됩니다: $removed. 다음 프록시가 추가됩니다: $added. 이름이 바뀐 줄은 새 프록시로 간주되며, 삭제된 프록시를 지정한 사용자 지정 프로필에는 누락으로 표시됩니다. 그래도 적용하시겠습니까?';
  }

  @override
  String get fontSize => '크기';

  @override
  String get large => '크게';

  @override
  String get extraLarge => '매우 크게';

  @override
  String get switchProfile => '프로필 전환';

  @override
  String get lastUpdated => '마지막 업데이트';

  @override
  String get filters => '필터';

  @override
  String get label => '레이블';

  @override
  String get regex => '정규식';

  @override
  String get matchCase => '대/소문자 구분';

  @override
  String get iconSets => '아이콘 세트';

  @override
  String get invalidIconSet => '올바른 아이콘 세트가 아닙니다';

  @override
  String get recommendedIcons => '추천';

  @override
  String get localImage => '로컬 이미지';

  @override
  String get iconSetsEmptyTip =>
      '아이콘 세트가 아직 없습니다. 사용자 지정 프로필 리소스 → 아이콘 세트에서 추가하세요';

  @override
  String get outbound => '아웃바운드';

  @override
  String get strictRoute => '엄격한 라우팅';

  @override
  String get congestionController => 'TCP 혼잡 제어';

  @override
  String get routeExcludeAddress => '라우팅 제외 주소';

  @override
  String get keepAliveIdle => 'TCP 킵얼라이브 유휴 시간';

  @override
  String get disableKeepAlive => 'TCP 킵얼라이브 사용 안 함';

  @override
  String get routingMark => '라우팅 마크';

  @override
  String get strictRouteDesc => 'IPv6가 꺼져 있으면 엄격한 라우팅이 이 기기의 IPv6 연결도 차단합니다.';

  @override
  String get initFailed => '시작 실패';

  @override
  String get initFailedTip =>
      'FlClash를 시작하는 중 오류가 발생하여 계속할 수 없습니다. 세부 정보를 복사하여 문제를 보고하세요. 문제가 계속되면 데이터를 지우면 대개 앱이 다시 시작됩니다.';

  @override
  String get errorDetails => '오류 세부 정보';

  @override
  String get stackTrace => '스택 트레이스';

  @override
  String get clearDataAndExitTip =>
      '모든 프로필, 설정, 로컬 데이터를 삭제한 후 앱을 종료합니다. 앱을 다시 열면 처음부터 시작합니다.';

  @override
  String clearDataFailed(Object detail) {
    return '데이터를 지우지 못했습니다: $detail';
  }

  @override
  String get bypassPrivateRoute => '사설 주소 우회';

  @override
  String get disableIcmpForwarding => 'ICMP 전달 사용 안 함';

  @override
  String get disableIcmpForwardingDesc =>
      'ICMP 전달을 끄면 ping에 실제 지연 시간이 표시되지 않습니다.';

  @override
  String get excludeInterface => '제외할 인터페이스';

  @override
  String get includeInterface => '포함할 인터페이스';

  @override
  String get includeInterfaceDesc => '설정하면 제외할 인터페이스는 더 이상 적용되지 않습니다.';

  @override
  String get includeUid => '포함할 사용자 ID';

  @override
  String get excludeUid => '제외할 사용자 ID';

  @override
  String get excludeSrcPort => '제외할 소스 포트';

  @override
  String get excludeDstPort => '제외할 대상 포트';

  @override
  String get udpTimeout => 'UDP 시간 제한';

  @override
  String get udpTimeoutDesc => 'UDP 시간 제한은 초 단위입니다.';

  @override
  String get dnsHijackDesc => '추가하지 않으면 53번 포트로 가는 모든 DNS 쿼리를 하이재킹합니다(any:53).';

  @override
  String get tunOverrideDesc =>
      '추가한 항목은 모든 프로필을 덮어쓰며, 사용자 지정 프로필 자체 항목이 우선합니다.';

  @override
  String get generalOverrideDesc => '추가한 항목은 모든 프로필의 해당 설정을 대체합니다.';

  @override
  String get profileTunSettingsDesc =>
      '이 프로필에만 적용되며 네트워크 설정의 TUN 덮어쓰기보다 우선합니다.';

  @override
  String settingsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '설정 $count개',
    );
    return '$_temp0';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count개 적용 중';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '항목 $count개',
    );
    return '$_temp0';
  }

  @override
  String get additionalPrefix => '이름 접두사';

  @override
  String get additionalSuffix => '이름 접미사';

  @override
  String get skipCertVerify => '인증서 검증 건너뛰기';

  @override
  String get ipVersion => 'IP 버전';

  @override
  String get addFilters => '필터 추가';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return '$count개 항목 실패. 눌러서 보기';
  }

  @override
  String get importConfigInvalid => '가져올 수 있는 구성 파일이 아닙니다';

  @override
  String get importConfigReplaceTip => '가져오면 이 프로필의 현재 프록시 그룹, 규칙, 설정이 대체됩니다';

  @override
  String get networkName => '네트워크 이름';

  @override
  String get networkSecret => '네트워크 시크릿';

  @override
  String get peers => '피어';

  @override
  String get virtualIpv4 => '가상 IPv4';

  @override
  String get hostname => '호스트 이름';

  @override
  String get exitNodes => '출구 노드';

  @override
  String get cipher => '암호화 방식';

  @override
  String get protocol => '프로토콜';

  @override
  String get protocolParam => '프로토콜 매개변수';

  @override
  String get obfs => '난독화';

  @override
  String get obfsParam => '난독화 매개변수';

  @override
  String get obfsPassword => '난독화 비밀번호';

  @override
  String get obfsMode => '난독화 모드';

  @override
  String get obfsHost => '난독화 호스트';

  @override
  String get plugin => '플러그인';

  @override
  String get pluginMode => '플러그인 모드';

  @override
  String get pluginHost => '플러그인 호스트';

  @override
  String get pluginPath => '플러그인 경로';

  @override
  String get pluginUsername => '플러그인 사용자 이름';

  @override
  String get pluginPassword => '플러그인 비밀번호';

  @override
  String get pluginCipher => '플러그인 암호화 방식';

  @override
  String get privateKey => '개인 키';

  @override
  String get publicKey => '공개 키';

  @override
  String get privateKeyPassphrase => '개인 키 암호';

  @override
  String get preSharedKey => '사전 공유 키';

  @override
  String get secretKey => '키';

  @override
  String get transport => '전송';

  @override
  String get uploadBandwidth => '업로드 대역폭';

  @override
  String get downloadBandwidth => '다운로드 대역폭';

  @override
  String get protocolVersion => '프로토콜 버전';

  @override
  String get portHopping => '포트 호핑';

  @override
  String get hopInterval => '호핑 간격';

  @override
  String get congestionControl => '혼잡 제어';

  @override
  String get udpRelayMode => 'UDP 릴레이 모드';

  @override
  String get allowedIps => '허용 IP';

  @override
  String get remoteDnsResolve => '원격 DNS 확인';

  @override
  String get clientFingerprint => '클라이언트 핑거프린트';

  @override
  String get requestHeaders => '요청 헤더';

  @override
  String transportHeaders(Object transport) {
    return '$transport 요청 헤더';
  }

  @override
  String get required => '필수';

  @override
  String get ageSecretKey => 'age 비밀 키';

  @override
  String get ageEncryptedProfile => '암호화된 프로필';

  @override
  String get ageSecretKeyRequiredTip =>
      '이 프로필은 age로 암호화되어 있어 복호화하려면 age 비밀 키가 필요합니다';

  @override
  String get currentOutboundDesc => '시작 버튼이 있어 제거할 수 없습니다';

  @override
  String get running => '실행 중';

  @override
  String get root => 'Root';

  @override
  String get notRunning => '실행 중 아님';

  @override
  String trafficPeak(Object value) {
    return '최고 $value';
  }

  @override
  String trafficTotal(Object value) {
    return '합계 $value';
  }

  @override
  String get ipTypeUnknown => '알 수 없는 유형';

  @override
  String get tapIconToRetry => '아이콘을 눌러 다시 시도';

  @override
  String get networkTakeover => '트래픽 가로채기';

  @override
  String portValue(Object port) {
    return '포트 $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '문제 $count건',
    );
    return '$_temp0';
  }

  @override
  String get serviceAllAvailable => '모두 사용 가능';

  @override
  String get serviceShownOnDashboard => '대시보드에 표시됨';

  @override
  String groupTimeoutCount(Object count) {
    return '$count개 시간 초과';
  }

  @override
  String get groupCountUnit => '개';

  @override
  String groupCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '그룹 $count개',
    );
    return '$_temp0';
  }

  @override
  String get proxyGroupsAfterStart => '코어가 시작되면 그룹이 여기에 표시됩니다';

  @override
  String get usedShort => '사용';

  @override
  String profileUpdatedAt(Object time) {
    return '$time 업데이트';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days일',
    );
    return '$date 만료, $_temp0 남음';
  }

  @override
  String profileDaysLeft(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days일 남음',
    );
    return '$_temp0';
  }

  @override
  String get target => '대상';

  @override
  String get outboundExit => '출구';

  @override
  String get duration => '소요 시간';

  @override
  String get traffic => '트래픽';

  @override
  String get initiatorShort => '출처';

  @override
  String get result => '결과';

  @override
  String get elapsed => '소요';

  @override
  String get connectionStats => '연결 통계';

  @override
  String get connectionStatsDesc => '실시간 연결, 최근 요청, DNS 쿼리';

  @override
  String get memoryInfoDesc => '앱과 코어가 사용하는 메모리';

  @override
  String get done => '완료';

  @override
  String get dashboardAddableSection => '추가 가능';

  @override
  String get statusCardSettings => '상태 카드 설정';

  @override
  String get statusExitAddress => '출구 IP 확인';

  @override
  String get statusExitAddressDesc => '끄면 카드에 실행 시간, 프로필, 아웃바운드 모드가 표시됩니다';

  @override
  String get statusStyleClassic => '클래식';

  @override
  String get statusStyleBloom => '개화';

  @override
  String dashboardReplaceCard(Object name) {
    return '$name 교체';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사용자 지정 프로필은 하위 규칙을 지원하지 않아 SUB-RULE 규칙 $label개를 제외했습니다',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => '자동 포함';

  @override
  String get allReferencedProxies => '참조된 모든 프록시';

  @override
  String get allReferencedProxyProviders => '참조된 모든 프록시 공급자';

  @override
  String get clearDnsCache => 'DNS 캐시 지우기';

  @override
  String get dnsCacheCleared => 'DNS 캐시를 지웠습니다';

  @override
  String get clearDnsCacheFailed => 'DNS 캐시를 지우지 못했습니다';

  @override
  String get select => '선택';

  @override
  String get preferred => '우선';

  @override
  String get addToLocalProxies => '로컬 프록시에 추가';

  @override
  String addedToLocalProxies(Object name) {
    return '$name을(를) 로컬 프록시에 추가했습니다';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '$name은(는) 이미 로컬 프록시에 있습니다';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'HTTPS 복호화';

  @override
  String get httpCapture => 'HTTP 캡처';

  @override
  String get httpCaptureNoHosts => '호스트 이름에 호스트를 추가할 때까지 아무것도 기록되지 않습니다.';

  @override
  String get httpCaptureLimit => '최대 기록 수';

  @override
  String get httpCaptureMemoryOnly => '메모리에만 보관';

  @override
  String get httpRequests => 'HTTP 요청';

  @override
  String httpRequestCount(int count) {
    return 'HTTP 요청 $count개';
  }

  @override
  String latestHttpRequest(String request) {
    return '최근 $request';
  }

  @override
  String get httpRequestsMissing => '캡처를 켜기 전에 보냈거나 이미 지워진 요청은 표시되지 않습니다.';

  @override
  String get noHttpRequests => '아직 요청이 없습니다';

  @override
  String get noHttpRequestsHint => '이 연결은 복호화되었으며, 그 위의 HTTP 요청이 여기에 표시됩니다';

  @override
  String get httpRequestCleared => '이 요청의 기록은 지워졌습니다';

  @override
  String get httpCaptureOff => '캡처가 꺼져 있습니다';

  @override
  String get inProgress => '진행 중';

  @override
  String get method => '메서드';

  @override
  String get originalUrl => '원래 URL';

  @override
  String get httpTiming => '소요 시간';

  @override
  String get httpWaiting => '응답 대기';

  @override
  String get httpReceiving => '수신';

  @override
  String get requestBody => '요청 본문';

  @override
  String get response => '응답';

  @override
  String get responseBody => '응답 본문';

  @override
  String get responseHeaders => '응답 헤더';

  @override
  String get matchedRules => '일치한 규칙';

  @override
  String get overview => '개요';

  @override
  String get viewAll => '모두 보기';

  @override
  String get copyAsBase64 => 'Base64로 복사';

  @override
  String get copyAsCurl => 'cURL로 복사';

  @override
  String get closeConnection => '연결 닫기';

  @override
  String get copyHost => '호스트 복사';

  @override
  String get copyDestination => '대상 주소 복사';

  @override
  String get copyRequest => '요청 복사';

  @override
  String get copyResponse => '응답 복사';

  @override
  String get copyResponseBody => '응답 본문 복사';

  @override
  String get httpBodyProtobufGuess =>
      '스키마 없이 Protobuf로 읽었습니다. 필드 번호만 표시되며 유형은 추정입니다.';

  @override
  String get exportHar => 'HAR 내보내기';

  @override
  String get mitmAddRejectRule => '거부 규칙 추가';

  @override
  String get mitmAddMapLocalRule => '로컬 매핑 규칙 추가';

  @override
  String get httpExportPrivateTitle => '개인 정보 포함';

  @override
  String get httpExportPrivate =>
      '요청에는 쿠키, 토큰, 비밀번호, 양식 내용이 담길 수 있습니다. 공유할 내용과 대상을 확인하세요.';

  @override
  String get mitmRuleCopiedForStash =>
      '이 모듈은 Stash 오버라이드이므로 규칙을 복사했습니다. 직접 추가하세요.';

  @override
  String get binaryData => '바이너리 데이터';

  @override
  String get httpBodyNotKept => '메모리가 부족해 기록되지 않았습니다.';

  @override
  String get httpBodyTruncated => '이 본문은 앞부분만 기록되었습니다.';

  @override
  String httpBodyUndecoded(Object encoding) {
    return '$encoding을(를) 디코딩할 수 없어 전송된 그대로의 데이터를 표시합니다.';
  }

  @override
  String get mitmEnableTip =>
      '켜면 FlClash가 복호화되는 호스트로 보내는 모든 내용을 읽을 수 있습니다(쿠키와 비밀번호 포함). 재작성이 필요한 호스트에만 켜세요.';

  @override
  String get generateCertificate => '인증서 생성';

  @override
  String get regenerateCertificate => '인증서 다시 생성';

  @override
  String get regenerateCertificateTip =>
      '새 인증서가 현재 인증서를 대체하며, FlClash는 가능한 경우 현재 인증서를 이 기기의 신뢰할 수 있는 루트에서 제거합니다. 현재 인증서를 신뢰하는 다른 모든 기기에는 새 인증서를 설치해야 합니다.';

  @override
  String get exportCertificate => '인증서 내보내기';

  @override
  String get installCertificate => '시스템에 설치';

  @override
  String get installCertificateSuccess => '인증서를 설치했습니다';

  @override
  String validUntil(Object date) {
    return '$date까지 유효';
  }

  @override
  String get mitmCertificateExportTip => '내보낸 뒤 복호화할 기기에서 신뢰하도록 설정하세요.';

  @override
  String get mitmTrustReady => '신뢰됨';

  @override
  String get mitmTrustUntrusted => '완전히 신뢰되지 않음';

  @override
  String get mitmTrustNotInstalled => '설치되지 않음';

  @override
  String get mitmTrustChecking => '확인 중…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      '사용자 인증서를 신뢰하는 앱(주로 브라우저)만 복호화됩니다.';

  @override
  String get mitmAndroidRootDesc => '루팅하지 않으면 사용자 인증서를 신뢰하는 앱만 복호화됩니다.';

  @override
  String get mitmCertificateLinuxTip => 'Flatpak 브라우저에는 내보낸 인증서를 직접 가져와야 합니다.';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome과 Firefox는 자체 인증서 저장소를 쓰며, 여기에는 certutil이 필요합니다: $command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return '아직 추가되지 않음: $stores';
  }

  @override
  String get httpRequestsReadFailed => '요청을 읽을 수 없습니다';

  @override
  String get requestBodyReadFailed => '요청 본문을 읽을 수 없습니다';

  @override
  String get responseBodyReadFailed => '응답 본문을 읽을 수 없습니다';

  @override
  String mitmGrpcOverLimit(Object size) {
    return '압축을 풀면 $size MB를 넘어 압축된 데이터를 표시합니다';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return '설치됐지만 신뢰하지 않음: $stores';
  }

  @override
  String get mitmSystemStoreFailed => '인증서를 시스템의 신뢰할 수 있는 루트에 추가하지 못했습니다';

  @override
  String get mitmRootUntilReboot =>
      '인증서를 유지할 Magisk, KernelSU, APatch를 찾지 못했습니다. 기기를 다시 시작한 후 다시 설치하세요.';

  @override
  String get mitmRootPendingReboot => '인증서는 기기를 다시 시작한 후 적용됩니다.';

  @override
  String get mitmInstallSystemCaTip =>
      'root가 감지되어 인증서가 Magisk, KernelSU 또는 APatch 모듈 \"FlClash MITM CA\"로 시스템 신뢰 인증서에 추가됩니다. 이후 이 기기의 모든 앱이 이를 신뢰하며, 개인 키를 가진 사람은 이 기기의 HTTPS 트래픽을 복호화할 수 있습니다. 되돌리려면 인증서를 다시 생성하거나 root 관리자에서 모듈을 제거한 뒤 다시 시작하세요. root가 거부되면 사용자 인증서로 설치합니다.';

  @override
  String get mitmInstallUserCaTip =>
      'root가 감지되지 않아 사용자 인증서로만 설치할 수 있습니다. 사용자 인증서를 신뢰하는 앱(주로 브라우저)만 복호화되고 다른 앱은 나열한 호스트에 연결하지 못하므로 해당 호스트는 나열하지 마세요. Android 11부터는 시스템 설정에서 직접 설치를 마쳐야 합니다.';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return '$fileName을(를) 다운로드에 저장했습니다. 설정의 \'보안 › 암호화 및 사용자 인증 정보 › 인증서 설치 › CA 인증서\'에서 설치하세요.';
  }

  @override
  String get openSettings => '설정 열기';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return '설정의 \'보안 › 암호화 및 사용자 인증 정보 › 신뢰할 수 있는 자격증명 › 사용자\'에서 이전 인증서 $name을(를) 제거한 뒤 새 인증서를 설치하세요.';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return '이전 인증서 $name을(를) 제거하지 못했습니다. 신뢰할 수 있는 루트에서 직접 제거하세요.';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return '이전 인증서 $name이(가) 시스템의 신뢰할 수 있는 인증서에 남아 있습니다. 루트 관리자에서 FlClash의 루트 권한을 허용한 뒤 다시 생성하거나, 그곳에서 \'FlClash MITM CA\' 모듈을 제거하고 다시 시작하세요.';
  }

  @override
  String get removeCertificate => '인증서 제거';

  @override
  String get removeCertificateSuccess => '인증서를 제거했습니다';

  @override
  String get mitmSystemStoreRemoveFailed =>
      '인증서를 시스템의 신뢰할 수 있는 루트에서 제거하지 못했습니다';

  @override
  String get mitmRemoveInSettings => '설정에서 제거';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android에서는 앱이 사용자 인증서를 제거할 수 없습니다. 설정의 \'보안 › 암호화 및 사용자 인증 정보 › 신뢰할 수 있는 자격증명 › 사용자\'에서 $name을(를) 제거하세요.';
  }

  @override
  String get mitmCannotRemove => '제거할 수 없음';

  @override
  String get mitmRemoveSystemCertificateTip =>
      '인증서는 루트 모듈 \'FlClash MITM CA\'가 시스템에 추가했습니다. 루트 관리자에서 FlClash의 루트 권한을 허용한 뒤 다시 시도하거나, 그곳에서 모듈을 제거하고 다시 시작하세요.';

  @override
  String get mitmDecryptHost => '이 호스트 복호화';

  @override
  String mitmDecryptHostTip(Object host) {
    return '$host을(를) 호스트 이름 목록에 추가할까요? FlClash가 쿠키와 비밀번호를 포함해 이 호스트로 보내는 내용을 읽을 수 있습니다.';
  }

  @override
  String get mitmClientRefusedCertificate =>
      '클라이언트가 인증서를 거부했습니다. 인증서를 설치하거나, 앱이 인증서를 고정한 경우 이 호스트를 제외하세요.';

  @override
  String get mitmExcludeHost => '복호화에서 제외';

  @override
  String mitmExcludeHostTip(Object host) {
    return '호스트 이름 목록 맨 위에 -$host을(를) 추가할까요? 이후 이 호스트는 복호화되지 않습니다.';
  }

  @override
  String get urlRewrite => 'URL 재작성';

  @override
  String get headerRewrite => '헤더 재작성';

  @override
  String get bodyRewrite => '본문 재작성';

  @override
  String get mapLocal => '로컬 매핑';

  @override
  String get requestBodyMock => '요청 본문 대체';

  @override
  String get clientSourceAddress => '클라이언트 주소';

  @override
  String get skipVerifyHostname => '인증서를 검증하지 않는 호스트';

  @override
  String get mitmModules => '모듈';

  @override
  String get mitmModule => '모듈';

  @override
  String get mitmModuleInvalid =>
      'Surge 모듈, Loon 플러그인, Quantumult X 스니펫, Stash 오버라이드가 아닙니다';

  @override
  String get arguments => '인수';

  @override
  String get mitmRoutingRules => '라우팅 규칙';

  @override
  String get mitmIgnoredLines => '무시된 줄';

  @override
  String get mitmModuleRulesDesc => '프로필 자체 규칙보다 먼저 적용됩니다.';

  @override
  String get mitmRequestRulesDesc =>
      'URL-REGEX 및 USER-AGENT 규칙은 URL 재작성으로 동작하며, HTTPS는 목록의 호스트에만 적용됩니다.';

  @override
  String mitmActionModule(Object module) {
    return '$module에서';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return '$system용으로 작성되었습니다. 일부 줄은 이 기기의 앱과 맞지 않을 수 있습니다.';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return '이 모듈은 $requirement을(를) 요구하지만 이 기기는 충족하지 않아 의도대로 작동하지 않을 수 있습니다.';
  }

  @override
  String mitmExitModules(Object modules) {
    return '모듈: $modules';
  }

  @override
  String get mitmModuleRiskTitle => '이 모듈을 켤까요?';

  @override
  String get mitmNetworkRisk => '켜져 있는 동안 아래 네트워크 설정을 덮어씁니다.';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return '켜면 다음 호스트의 서버 인증서를 더 이상 검증하지 않아, 이들을 사칭하는 서버를 알아차릴 수 없습니다: $hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return '다음 클라이언트의 트래픽만 복호화합니다: $addresses. TUN이 켜져 있으면 이 기기의 앱은 TUN 주소에서 연결하므로 제외될 수 있습니다.';
  }

  @override
  String get mitmClientSourceTunTip =>
      'TUN이 켜져 있으면 이 기기의 앱을 복호화하려면 TUN 주소를 포함하세요.';

  @override
  String get mitmNetworkChanges => '네트워크 설정';

  @override
  String mitmChangeReplace(Object values) {
    return '$values(으)로 바꿈';
  }

  @override
  String mitmChangeInsert(Object values) {
    return '앞에 $values 추가';
  }

  @override
  String mitmChangeAppend(Object values) {
    return '$values 추가';
  }

  @override
  String get mitmChangeOverridesYours => '내 설정보다 우선 적용됨';

  @override
  String mitmChangeReplacedBy(Object module) {
    return '모듈 $module이(가) 우선 적용됨';
  }

  @override
  String mitmSkipSection(Object section) {
    return '[$section] 섹션은 지원되지 않습니다';
  }

  @override
  String get mitmSkipSetting => '이 설정은 지원되지 않습니다';

  @override
  String get mitmSkipScriptType => '이 유형의 스크립트는 지원되지 않습니다';

  @override
  String get mitmSkipRule => '이 규칙 유형은 지원되지 않습니다';

  @override
  String get mitmSkipFinalRule => '모듈 규칙은 맨 앞에 들어가므로 최종 규칙은 그 뒤의 모든 규칙을 가립니다';

  @override
  String get mitmSkipDeviceRule =>
      '이 규칙에는 FlClash가 읽을 수 없는 기기 또는 네트워크 정보가 필요합니다';

  @override
  String get mitmSkipRequirement => '이 기기는 이 줄의 사용 조건을 충족하지 않습니다';

  @override
  String get mitmSkipManagedCa => 'CA 인증서는 FlClash가 관리하며 모듈이 변경할 수 없습니다';

  @override
  String get mitmSkipProxies => '모듈은 프록시와 프록시 그룹을 변경할 수 없습니다';

  @override
  String get mitmSkipAppOnly => '원래 앱에만 있는 기능으로, FlClash에는 대응하는 항목이 없습니다';

  @override
  String get mitmSkipReflect => 'FlClash는 패킷을 보낸 쪽으로 되돌려 보낼 수 없습니다';

  @override
  String get mitmSkipSkipVerifyAll => '모든 호스트에 대해 인증서 검증을 끌 수는 없습니다';

  @override
  String get mitmSkipRelativeData =>
      '이 줄이 가리키는 파일이 첨부되어 있지 않습니다. URL을 쓰거나 첨부하세요';

  @override
  String get mitmSkipUnreadable => '이 줄을 읽을 수 없습니다';

  @override
  String get mitmSkipNoSection => '이 줄은 어느 섹션에도 속하지 않습니다';

  @override
  String get mitmSkipRequirementUnreadable => '이 줄의 요구 조건을 읽을 수 없습니다';

  @override
  String get mitmSkipPolicy => '이 규칙의 정책이 아무것도 가리키지 않습니다';

  @override
  String get mitmSkipNestedRuleSet => '규칙 집합 안에 다른 규칙 집합을 넣을 수 없습니다';

  @override
  String get mitmSkipCondition => '이 조건은 판별할 수 없습니다';

  @override
  String get mitmSkipRuntimeValue => '이 줄에는 처리 중인 요청에만 있는 값이 필요합니다';

  @override
  String get mitmResources => '원격 파일';

  @override
  String get mitmResourceOk => '다운로드됨';

  @override
  String get mitmResourceFetching => '다운로드 중';

  @override
  String get mitmResourceMissing => '아직 다운로드되지 않음';

  @override
  String get mitmFetchDns => '다운로드 실패: 호스트 이름을 확인할 수 없습니다';

  @override
  String get mitmFetchTls => '다운로드 실패: 보안 연결을 설정할 수 없습니다';

  @override
  String get mitmFetchTimeout => '다운로드 실패: 서버 응답이 너무 늦습니다';

  @override
  String get mitmFetchConnection => '다운로드 실패: 연결이 끊어졌습니다';

  @override
  String get mitmFetchOther => '다운로드 실패';

  @override
  String get mitmResourcesFetch => '다시 다운로드';

  @override
  String mitmFetchHttp(int status) {
    return '다운로드 실패: 서버 응답 $status';
  }

  @override
  String get mitmAddLocalFile => '로컬 파일 추가';

  @override
  String get mitmNewModule => '새 모듈';

  @override
  String get mitmAttachments => '첨부 파일';

  @override
  String get mitmAttachmentsDesc =>
      '각 줄은 script-path=a.js처럼 파일 이름으로 첨부 파일을 참조합니다.';

  @override
  String mitmFileTooLarge(Object size) {
    return '파일이 ${size}MB보다 큽니다';
  }

  @override
  String get mitmSkipDisabled => '인수로 꺼져 있습니다';

  @override
  String get mitmSkipEvent => '이 이벤트는 지원되지 않습니다';

  @override
  String get mitmRunScript => '지금 실행';

  @override
  String get mitmScriptCron => '예약';

  @override
  String get mitmScriptEvent => '이벤트';

  @override
  String get mitmScriptGeneric => '일반';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => '제외';

  @override
  String get mitmScriptNoOutput => '스크립트가 출력 없이 끝났습니다';

  @override
  String get mitmScriptRiskTitle => '이 모듈의 스크립트를 실행할까요?';

  @override
  String get mitmModulesTurnedOff => '모듈이 꺼졌습니다';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return '$name 업데이트에 아직 동의하지 않은 스크립트나 네트워크 변경이 포함되어 있습니다';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '모듈 $count개의 업데이트에 아직 동의하지 않은 스크립트나 네트워크 변경이 포함되어 있습니다',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      '스크립트가 일치하는 호스트의 트래픽을 읽고 바꿀 수 있으며, 쿠키와 토큰도 포함되고 직접 요청을 보낼 수도 있습니다. 출처를 신뢰할 때만 켜세요. 켜면 이후 업데이트는 다시 묻지 않고 적용됩니다.';

  @override
  String get mitmModuleUnreadableRisk =>
      '모듈 파일을 읽을 수 없어 무엇을 바꾸는지 알 수 없습니다. 출처를 신뢰할 때만 켜세요.';

  @override
  String get mitmModuleHostsUnread => '이 모듈의 호스트 이름을 읽을 수 없습니다';

  @override
  String get skipServerCertVerify => '서버 인증서 검증 건너뛰기';

  @override
  String get blockQuic => 'QUIC 차단';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => '로컬 신뢰 없이 복호화';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$total개 중 $invalid개 무효';
  }

  @override
  String get downloadingUpdate => '업데이트 다운로드 중';

  @override
  String get updateFailed => '업데이트 실패';

  @override
  String get updateDownloadTest => '업데이트 다운로드 테스트';

  @override
  String get liveStatusTest => '실시간 상태 카드 테스트';

  @override
  String get updateDownloadStarted => '업데이트 다운로드를 시작했습니다. 진행 상황은 대시보드에서 확인하세요.';

  @override
  String get updateReady => '업데이트 준비 완료';

  @override
  String get updateReadyTip => '업데이트를 다운로드했습니다. 눌러서 설치하세요.';

  @override
  String get stopUpdateDownloadTip => '업데이트 다운로드를 중지할까요?';

  @override
  String get forceRestartCoreAsk => '코어를 강제로 다시 시작할까요?';

  @override
  String get forceRestartCoreAskDesc => '진행 중인 연결이 끊어집니다';

  @override
  String get stopUpdateDownloadDesc => '이미 받은 부분은 삭제됩니다';

  @override
  String get stopDownload => '중지';

  @override
  String get updateInstallFailed =>
      '업데이트를 설치할 수 없습니다. 릴리스 페이지에서 직접 다운로드할 수 있습니다.';

  @override
  String get updateNotVerified => '다운로드한 업데이트를 확인할 수 없습니다.';

  @override
  String get updateRestartTip => '업데이트를 설치하기 위해 FlClash가 종료되며, 완료되면 다시 열립니다.';

  @override
  String get updateDownloadFailed => '업데이트를 다운로드할 수 없습니다.';

  @override
  String get updateFileMissing => '릴리스에 업데이트 파일이 없습니다. 릴리스 페이지에서 직접 다운로드하세요.';

  @override
  String get defaultNameserverDesc =>
      '다른 DNS 서버의 도메인을 확인합니다. IP 주소만 입력할 수 있습니다.';

  @override
  String get nameserverDesc =>
      '기본으로 사용하는 DNS 서버입니다. 예: 223.5.5.5, tls://1.1.1.1, https://dns.google/dns-query';

  @override
  String get fallbackDesc => '폴백 필터가 Nameserver 결과를 오염으로 판단하면 이 서버의 결과를 사용합니다.';

  @override
  String get proxyServerNameserverDesc => '프록시 서버의 도메인 확인에만 사용합니다.';

  @override
  String get proxyServerNameserverPolicyDesc =>
      '일치하는 프록시 서버 도메인은 Proxy Server Nameserver 대신 여기서 지정한 DNS 서버를 사용합니다.';

  @override
  String get directNameserverDesc => '직접 연결의 도메인을 확인합니다.';

  @override
  String get nameserverPolicyDesc =>
      '일치하는 도메인은 Nameserver와 Fallback 대신 여기서 지정한 DNS 서버를 사용합니다.';

  @override
  String get fakeipFilterDesc =>
      '이 도메인에는 Fake-IP 대신 실제 IP를 반환합니다. whitelist 모드에서는 이 도메인만 Fake-IP를 사용합니다.';

  @override
  String get fallbackFilterGeositeDesc =>
      '이 GeoSite 분류의 도메인은 바로 Fallback으로 확인합니다.';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Nameserver가 이 범위의 IP를 반환하면 Fallback 결과를 사용합니다.';

  @override
  String get fallbackFilterDomainDesc => '이 도메인은 바로 Fallback으로 확인합니다.';

  @override
  String get liveStatus => '실시간 상태';

  @override
  String get coreStopped => '코어가 중지됨';

  @override
  String get coreStoppedDesc => '앱과 코어의 연결이 끊어졌습니다';

  @override
  String coreStoppedWithReason(Object reason) {
    return '앱과 코어의 연결이 끊어졌습니다: $reason';
  }

  @override
  String get coreUnavailableTip => '코어가 실행되고 있지 않습니다. 시작된 뒤 다시 시도하세요.';

  @override
  String mixedPortReset(Object value, Object port) {
    return '혼합 포트는 $value일 수 없어 $port(으)로 되돌렸습니다';
  }

  @override
  String get restartCore => '코어 다시 시작';

  @override
  String get installUpdate => '업데이트 설치';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$count개 중 $index번째';
  }

  @override
  String get coreStarting => '코어 시작 중';

  @override
  String get coreStartingDesc => '코어에 연결하는 중';

  @override
  String get coreRunning => '코어 실행 중';

  @override
  String get coreRunningDesc => '앱이 코어에 연결되어 있습니다';

  @override
  String get forceRestartCore => '강제 다시 시작';

  @override
  String get configWarnings => '구성 경고';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '구성을 불러올 때 경고 $count개',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'HTTP 포트';

  @override
  String get dnsServer => 'DNS 서버';

  @override
  String get serviceFaults => '시작하지 못한 서비스';

  @override
  String get faultAddressInUse => '주소가 이미 사용 중입니다.';

  @override
  String get faultAddressNotAvailable => '이 기기에 해당 주소가 없습니다.';

  @override
  String get faultPermissionDenied => '권한이 없습니다.';

  @override
  String get tunStartFailed => 'TUN을 시작하지 못했습니다. 이번 실행에서는 다시 시도하지 않습니다.';

  @override
  String get vpnPermissionNotGranted =>
      'VPN 권한이 허용되지 않아 VPN을 시작하지 않았습니다. 다른 앱이 상시 사용 VPN으로 설정되어 있어도 시작할 수 없습니다.';

  @override
  String get vpnServiceStartFailed => 'VPN 서비스를 시작하지 못했습니다.';

  @override
  String get requestPath => '경로';

  @override
  String get statusCode => '상태 코드';

  @override
  String get contentKind => '유형';

  @override
  String get httpRewritten => '재작성됨';

  @override
  String get httpAnswerReject => '거부됨';

  @override
  String get httpAnswerRedirect => '리디렉션';

  @override
  String get httpAnswerScript => '스크립트 응답';

  @override
  String get httpBodyText => '텍스트';

  @override
  String get httpBodyImage => '이미지';

  @override
  String get regexReplace => '정규식 치환';

  @override
  String get owningConnection => '소속 연결';

  @override
  String get selectHttpRequest => '요청을 선택하세요';

  @override
  String get selectHttpRequestHint => '요청, 응답, 소요 시간이 여기에 표시됩니다';

  @override
  String httpConditionShows(String count) {
    return '요청 $count개로 좁혀집니다';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '현재 요청의 $field';
  }

  @override
  String get httpConditionTip =>
      '같은 필드의 조건은 하나만 맞으면 되고, 다른 필드의 조건은 모두 맞아야 합니다.';

  @override
  String get meshNetworks => '메시 네트워크';

  @override
  String get enableTailscale => 'Tailscale 사용';

  @override
  String get tailnetOff => '꺼짐';

  @override
  String get tailnetIdle => '시작하면 연결';

  @override
  String get needsSignIn => '로그인 필요';

  @override
  String get needsApproval => '승인 대기 중';

  @override
  String get tailnetFailed => '오류';

  @override
  String get localAddress => '이 기기의 주소';

  @override
  String get meshTunOffNote => 'TUN이 꺼져 있으면 프록시를 지원하는 앱만 이 네트워크에 접근할 수 있습니다.';

  @override
  String get signIn => '로그인';

  @override
  String get exitNode => '출구 노드';

  @override
  String get acceptSubnetRoutes => '서브넷 경로 수락';

  @override
  String get meshDevices => '기기';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total 온라인';
  }

  @override
  String get meshExitNodeNote =>
      '출구 노드는 규칙이나 프록시 그룹이 TAILSCALE로 보내는 트래픽에만 사용됩니다.';

  @override
  String get meshSubnetBypassNote =>
      '사설 주소를 우회하는 동안에는 10.0.0.0/8 및 192.168.0.0/16의 서브넷 경로가 FlClash를 거치지 않습니다.';

  @override
  String get deviceName => '기기 이름';

  @override
  String get controlServer => '제어 서버';

  @override
  String get authKey => '인증 키';

  @override
  String optionalUsesNamed(Object name) {
    return '선택 사항, 비우면 $name';
  }

  @override
  String get optionalUsesOfficialControl => '선택 사항, 비우면 Tailscale 공식';

  @override
  String get authKeyEmptyTip => '선택 사항, 비우면 브라우저 로그인';

  @override
  String get advancedOptions => '고급';

  @override
  String get ephemeralDevice => '임시 기기';

  @override
  String get exitNodeLanAccess => '출구 노드 사용 중 LAN 접근 허용';

  @override
  String get signOut => '로그아웃';

  @override
  String get signOutTailscaleTip => '다시 로그인할 때까지 이 기기는 tailnet에서 나갑니다.';

  @override
  String onlineDevices(Object count) {
    return '온라인 $count';
  }

  @override
  String offlineDevices(Object count) {
    return '오프라인 $count';
  }

  @override
  String lastSeenAt(Object time) {
    return '마지막 접속 $time';
  }

  @override
  String get subnetRoutes => '서브넷 경로';

  @override
  String get keyExpiry => '키 만료';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return '$via 릴레이 경유';
  }

  @override
  String pingViaPeer(Object via) {
    return '피어 $via 경유';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale 연결됨';

  @override
  String get tailnetConnectingTitle => 'Tailscale 연결 중';

  @override
  String get tailnetConnectingDesc => '제어 서버에서 네트워크 정보를 가져오는 중입니다.';

  @override
  String get tailnetSignInTitle => 'Tailscale 로그인이 필요합니다';

  @override
  String get tailnetSignInDesc => '브라우저에서 로그인을 마치면 자동으로 연결됩니다.';

  @override
  String get tailnetApprovalTitle => '관리자 승인을 기다리는 중';

  @override
  String get tailnetApprovalDesc => '로그인되었습니다. 관리자가 이 기기를 승인하면 연결됩니다.';

  @override
  String get tailnetFailedTitle => 'Tailscale 연결 실패';

  @override
  String get manage => '관리';

  @override
  String get notSignedIn => '로그인하지 않음';

  @override
  String thisDeviceAddress(Object address) {
    return '이 기기 $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return '출구 노드: $name';
  }

  @override
  String get updateRequiredTitle => '업데이트 필요';

  @override
  String get updateRequiredDesc =>
      '이 버전은 더 이상 지원되지 않습니다. 계속하려면 FlClash를 업데이트하세요.';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · 보안 위험 감지';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return '보안 점수 $score/100 (심각한 위험 $count건). 지금 확인하고 보호하세요.';
  }

  @override
  String get securityAuditTitle => 'VPN 보안 검사';

  @override
  String get securityAuditSubtitle => 'MITM, Hosts 변조, 비암호화 노드 및 데이터 유출 위험 스캔';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — 탭하여 상세 보기 및 보호';
  }

  @override
  String get securityLevelSafe => '안전';

  @override
  String get securityLevelCaution => '주의';

  @override
  String get securityLevelDanger => '위험';

  @override
  String get securityLevelTrusted => '신뢰됨';

  @override
  String get securityRescan => '프로필 다시 스캔';

  @override
  String get securityScannedCounts => '검사 항목';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies개 노드 · $rules개 규칙';
  }

  @override
  String get securityAutoHarden => '지금 즉시 보안 강화';

  @override
  String get securityAutoHardenDesc => 'LAN/제어 포트 차단, 암호화 DoH DNS 및 개인정보 보호 적용';

  @override
  String get securityAutoHardenApplied => '현재 설정에 런타임 보안 강화를 적용했습니다';

  @override
  String get securityTrustProfile => '이 프로필 신뢰 및 다시 알리지 않기';

  @override
  String get securityTrustProfileDesc =>
      '반복 경고를 끕니다 (MITM 또는 민감한 호스트 변조 시에는 계속 경고)';

  @override
  String get securityTrustedProfileTitle => '신뢰된 프로필 (반복 알림 꺼짐)';

  @override
  String get securityTrustedProfileDesc => '탭하여 이 프로필의 기본 보안 알림을 다시 켭니다';

  @override
  String get securityTrustApplied => '신뢰된 프로필로 표시하고 반복 알림을 껐습니다';

  @override
  String get securityUntrustApplied => '이 프로필의 기본 보안 알림을 복원했습니다';

  @override
  String get securityFindingsTitle => '보안 검사 상세';

  @override
  String get securityNoRisksTitle => '위험한 동작이 발견되지 않았습니다';

  @override
  String get securityNoRisksDesc =>
      'MITM 복호화, 호스트 변조, 제어 포트 노출 또는 평문 프록시 위험이 없습니다.';

  @override
  String get securityFindingMitmTitle => 'HTTPS 트래픽 복호화(MITM) 활성화됨';

  @override
  String get securityFindingMitmDesc =>
      'TLS 복호화 또는 캡처가 켜져 있어 비밀번호와 토큰이 노출될 수 있습니다.';

  @override
  String get securityFindingControllerTitle => '외부 컨트롤러가 보호 없이 노출됨';

  @override
  String get securityFindingControllerDesc =>
      '제어 API가 외부에 바인딩되었거나 비밀키가 없어 원격 제어가 가능합니다.';

  @override
  String get securityFindingHostsTitle => 'Hosts에서 은행/계정 도메인 변조 감지';

  @override
  String get securityFindingHostsDesc =>
      '정적 Hosts 매핑이 중요 도메인을 의심스러운 IP로 연결하고 있습니다.';

  @override
  String get securityFindingPlaintextTitle => '비암호화 또는 취약한 암호화 노드 감지';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '$count개 노드가 TLS 없이 평문 또는 취약한 암호화를 사용합니다.';
  }

  @override
  String get securityFindingSkipVerifyTitle => 'TLS 인증서 검증이 비활성화됨';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count개 노드가 인증서 검증을 건너뛰어 중간자 공격 위험이 있습니다.';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      '4G / SNI 터널 노드 (포트 80 WS 또는 사용자 지정 SNI)';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count개 노드가 4G/SNI 터널 구성을 사용합니다. 민감한 트래픽은 포트 443 TLS 노드를 권장합니다.';
  }

  @override
  String get securityFindingHttpSubTitle => '구독 링크가 암호화되지 않은 HTTP를 사용함';

  @override
  String get securityFindingHttpSubDesc => 'HTTP를 통해 설정을 받아 전송 중 변조될 수 있습니다.';

  @override
  String get securityFindingHttpProviderTitle => '원격 공급자가 평문 HTTP를 사용함';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count개 외부 리소스가 암호화 없는 HTTP로 다운로드됩니다.';
  }

  @override
  String get securityFindingAllowLanTitle => '프로필에서 LAN 공유(allow-lan)가 켜져 있음';

  @override
  String get securityFindingAllowLanDesc =>
      '같은 Wi-Fi의 다른 기기에서 로컬 프록시 포트에 접근할 수 있습니다.';

  @override
  String get securityFindingLanRouteTitle => '사설 로컬 네트워크 트래픽이 프록시로 라우팅됨';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '$count개 규칙이 사설 LAN/라우터 IP를 외부 프록시로 보냅니다.';
  }

  @override
  String get securityFindingPlainDnsTitle => '비암호화 사용자 지정 DNS 서버 사용';

  @override
  String get securityFindingPlainDnsDesc =>
      'DoH/DoT 암호화가 없어 DNS 조회 내역이 기록될 수 있습니다.';

  @override
  String get securityFindingUnscannedTitle => '프로필을 완전히 검사할 수 없습니다';

  @override
  String get securityFindingUnscannedDesc =>
      '프로필 YAML이 손상되었거나 4MB 오프라인 검사 한도를 초과했습니다. 신뢰하기 전에 직접 확인하세요.';

  @override
  String get smartHubTitle => 'Smart Hub';

  @override
  String get smartHubSubtitle => '프리셋, 진단, 속도 테스트, 데이터 플랜 및 포털 동기화';

  @override
  String get smartPresetsSection => '빠른 프리셋 및 보호';

  @override
  String get smartDiagnosticsSection => '진단 및 도구';

  @override
  String get smartAccountSection => '구독 및 계정';

  @override
  String get optimize4gPreset => '4G/5G 모바일 최적화';

  @override
  String get optimize4gPresetDesc =>
      'QUIC UDP 443/853 차단 후 TCP 전환, 글로벌 모드, MTU 1400, IPv6/H3 끔 · VPN 재시작';

  @override
  String get optimize4gAppliedTip => '4G/5G 모바일 최적화가 적용되었습니다';

  @override
  String get speedBoostPreset => 'SpeedBoost';

  @override
  String get speedBoostPresetDesc => 'TCP 동시 연결, 통합 지연 측정 및 BBR 혼잡 제어 활성화';

  @override
  String get speedBoostAppliedTip => 'SpeedBoost가 적용되었습니다';

  @override
  String get adBlockShieldTitle => '광고 및 추적기 차단';

  @override
  String get adBlockShieldDesc => '알려진 광고 및 텔레메트리 도메인을 안전한 규칙으로 차단';

  @override
  String get adBlockShieldAppliedTip => '광고 및 추적기 차단이 활성화되었습니다';

  @override
  String get adBlockShieldDisabledTip => '광고 및 추적기 차단이 비활성화되었습니다';

  @override
  String get smartFailoverTitle => '스마트 장애 조치';

  @override
  String get smartFailoverDesc => '트래픽 정체를 수동 감지해 가장 빠른 백업 노드로 전환';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return '최근 전환: $from -> $to';
  }

  @override
  String get privacyScreenShield => '프라이버시 화면 보호';

  @override
  String get privacyScreenShieldDesc => '스크린샷 및 최근 앱 미리보기에서 화면 내용을 숨깁니다';

  @override
  String get customSniSection => '사용자 지정 SNI 재정의';

  @override
  String get customSniHostLabel => 'SNI 호스트 이름';

  @override
  String get customSniApply => 'SNI 재정의 적용';

  @override
  String get customSniClear => 'SNI 재정의 지우기';

  @override
  String customSniAppliedTip(Object host) {
    return '사용자 지정 SNI가 $host(으)로 설정되었습니다';
  }

  @override
  String get customSniClearedTip => '사용자 지정 SNI 재정의가 지워졌습니다';

  @override
  String get customSniInvalidTip => '유효한 도메인 호스트 이름을 입력하세요 (IP 주소 불가)';

  @override
  String get customSniOversizedWarning =>
      '프로필이 4 MB를 초과하여 안전을 위해 SNI 재정의를 건너뛰었습니다.';

  @override
  String get speedtestTitle => '현재 노드 속도 테스트';

  @override
  String get speedtestSubtitle => '현재 프록시로 실제 다운로드 속도와 TTFB를 측정합니다';

  @override
  String get speedtestRun => '속도 테스트 실행';

  @override
  String get speedtestRunning => '현재 연결을 테스트하는 중...';

  @override
  String get speedtestVpnRequired => '속도 테스트 전에 VPN을 먼저 시작하세요';

  @override
  String get speedtestThroughputLabel => '다운로드 속도';

  @override
  String get speedtestTtfbLabel => '첫 바이트 응답 (TTFB)';

  @override
  String get speedtestTransferredLabel => '전송량';

  @override
  String get speedtestEndpointLabel => '테스트 서버';

  @override
  String get speedtestFailedLabel => '속도 테스트 실패';

  @override
  String get speedtestActiveNote =>
      '선택한 노드를 변경하지 않고 현재 연결의 처리량을 측정합니다. 다중 노드 백그라운드 벤치마크는 향후 버전에서 제공될 예정입니다.';

  @override
  String get leakCheckTitle => 'DNS 및 IP 유출 검사';

  @override
  String get leakCheckDesc => '터널 IP와 직접 IP, 암호화 DNS 및 IPv6 격리를 비교합니다';

  @override
  String get leakCheckProtected => '보호됨 (터널 활성)';

  @override
  String get leakCheckExposed => '격리되지 않음 / 직접 연결';

  @override
  String get leakCheckTunnelIp => '터널 출구 IP';

  @override
  String get leakCheckDirectIp => '직접 ISP IP';

  @override
  String get leakCheckDnsStatus => '암호화 DNS / Fake-IP';

  @override
  String get leakCheckDnsSafe => '활성 (보호됨)';

  @override
  String get leakCheckDnsWarn => '암호화되지 않음 또는 꺼짐';

  @override
  String get leakCheckIpv6Safe => 'IPv6 유출이 감지되지 않았습니다';

  @override
  String get leakCheckIpv6Warn => 'IPv6가 직접 연결과 일치합니다';

  @override
  String get leakCheckWebRtcNote =>
      '로컬 인터페이스 노출을 막으려면 암호화 DNS와 함께 브라우저의 WebRTC IP 보호 설정을 사용하세요.';

  @override
  String get dataPlanTitle => '데이터 플랜 및 할당량';

  @override
  String get dataPlanSubtitle => '구독 데이터 할당량, 만료 카운트다운 및 알림 관리';

  @override
  String get dataPlanNoSubscription => '활성 프로필에 보고된 구독 할당량이 없습니다';

  @override
  String get dataPlanRemainingLabel => '남은 할당량';

  @override
  String get dataPlanCountdownLabel => '남은 기간';

  @override
  String get dataPlanDailyBudgetLabel => '일일 권장 사용량';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / 일';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return '$days일 남음';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return '$hours시간 남음';
  }

  @override
  String get dataPlanExpired => '만료됨';

  @override
  String get expiryAlertsToggle => '만료 및 할당량 알림';

  @override
  String get expiryAlertsToggleDesc => '구독 만료 또는 데이터 부족 전에 알립니다';

  @override
  String get dataPlanOpenUsage => '상세 사용량 보기';

  @override
  String get dataPlanOpenUsageDesc => '앱, 도메인 및 노드별 트래픽 통계를 확인합니다';

  @override
  String get portalAccountTitle => '포털 계정 동기화';

  @override
  String get portalAccountSubtitle => '로그인하여 할당량, 기기 수 및 활성 세션을 동기화합니다';

  @override
  String get portalAccountSync => '포털 계정 연결';

  @override
  String get portalConnectSubtitle => '패널 계정을 연결해 구독 메타데이터를 새로고침합니다';

  @override
  String portalConnectedAs(Object email) {
    return '$email로 연결됨';
  }

  @override
  String get portalOriginLabel => '포털 URL';

  @override
  String get portalEmailLabel => '이메일';

  @override
  String get portalPasswordLabel => '비밀번호';

  @override
  String get portalRememberLogin => 'URL 및 이메일 기억';

  @override
  String get portalRememberLoginDesc => '포털 URL과 이메일만 저장합니다 (비밀번호는 저장하지 않음)';

  @override
  String get portalSecurityFooter =>
      '비밀번호는 로그인 시에만 사용되며 디스크에 저장되지 않습니다. 로컬에는 세션 토큰만 보관됩니다.';

  @override
  String get portalSignInSync => '로그인 및 동기화';

  @override
  String get portalSigningIn => '로그인 중...';

  @override
  String get portalRefreshSync => '플랜 및 세션 새로고침';

  @override
  String get portalDisconnect => '포털 계정 연결 해제';

  @override
  String get portalConnectedTip => '포털 계정이 연결되고 동기화되었습니다';

  @override
  String get portalDisconnectedTip => '연결이 해제되고 저장된 입력이 삭제되었습니다';

  @override
  String get portalSessionExpired => '포털 세션이 만료되었습니다. 다시 로그인하세요';

  @override
  String get portalInvalidUrl => '유효한 http:// 또는 https:// 포털 URL을 입력하세요';

  @override
  String get portalInvalidEmail => '유효한 이메일 주소를 입력하세요';

  @override
  String get portalNoUrlReturned => '로그인되었지만 구독 URL이 반환되지 않았습니다';

  @override
  String get portalPlanName => '플랜';

  @override
  String get portalDevicesLabel => '기기';

  @override
  String get portalResetDayLabel => '할당량 초기화 날짜';

  @override
  String portalResetDayValue(Object day) {
    return '매월 $day일';
  }

  @override
  String get portalCopySubLink => '구독 URL 복사';

  @override
  String portalActiveSessionsTitle(Object count) {
    return '활성 세션 ($count)';
  }

  @override
  String get portalNoActiveSessions => '이 포털에서 보고된 활성 세션 정보가 없습니다';

  @override
  String get portalQuickActions => '포털 바로가기';

  @override
  String get portalOpenPlans => '플랜 및 갱신';

  @override
  String get portalOpenOrders => '주문 내역';

  @override
  String get portalOpenInvite => '추천';

  @override
  String get portalOpenTickets => '지원 티켓';

  @override
  String get bankPrivacyTitle => '뱅킹 개인정보 보호';

  @override
  String get bankPrivacySubtitle => '금융 앱을 열기 전에 디버깅 설정을 숨깁니다';

  @override
  String get bankPrivacyStatusSafe => '보호됨 · 디버깅 숨김';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return '노출됨 ($count개 활성)';
  }

  @override
  String get bankPrivacyPermissionLabel => '시스템 권한';

  @override
  String get bankPrivacyPermissionGranted => '허용됨';

  @override
  String get bankPrivacyPermissionMissing => '최초 1회 설정 필요';

  @override
  String get bankPrivacyToggleTitle => '금융용 디버깅 숨기기';

  @override
  String get bankPrivacyToggleDescOn => '디버깅이 숨겨져 있습니다. 금융 이용 후 끄면 복원됩니다';

  @override
  String get bankPrivacyToggleDescOff => '금융 앱 사용 전에 USB 및 무선 디버깅을 임시로 끕니다';

  @override
  String get bankPrivacySetupSection => '일회성 권한 설정';

  @override
  String get bankPrivacySetupDesc =>
      'PC의 ADB 또는 승인된 셸에서 아래 명령을 한 번 실행하면 개발자 옵션을 자동으로 전환할 수 있습니다.';

  @override
  String get bankPrivacyCopyAdbCommand => 'ADB 명령 복사';

  @override
  String get bankPrivacyCopyShellCommand => '셸 명령 복사';

  @override
  String get bankPrivacyRecheckPermission => '권한 다시 확인';

  @override
  String get bankPrivacyFlagsSection => '개발자 설정 상태';

  @override
  String get bankPrivacyFlagUsb => 'USB 디버깅';

  @override
  String get bankPrivacyFlagWifi => '무선 디버깅';

  @override
  String get bankPrivacyFlagDev => '개발자 옵션';

  @override
  String get bankPrivacyFlagOn => '켜짐';

  @override
  String get bankPrivacyFlagHidden => '숨김';

  @override
  String get bankPrivacyOpenDevSettings => '개발자 옵션 열기';

  @override
  String get tetherHubTitle => 'VPN 공유 허브';

  @override
  String get tetherHubSubtitle => 'Wi-Fi/LAN 프록시 및 QR 코드로 VPN 공유';

  @override
  String get tetherRefreshIp => 'LAN IP 새로고침';

  @override
  String get tetherStatusReady => 'LAN 기기 연결 준비됨';

  @override
  String get tetherStatusLanOff => 'LAN 허용이 꺼져 있음';

  @override
  String get tetherStatusNoIp => '활성 LAN IPv4 주소를 찾을 수 없음';

  @override
  String get tetherAllowLanDesc => '로컬 네트워크 기기의 HTTP 및 SOCKS5 프록시 연결을 허용합니다';

  @override
  String get tetherAllowLanEnabledTip => 'LAN 프록시 공유가 활성화되었습니다';

  @override
  String get tetherAllowLanDisabledTip => 'LAN 프록시 공유가 비활성화되었습니다';

  @override
  String get tetherAllowLanApplyErrorTitle => 'LAN 허용을 적용하지 못했습니다';

  @override
  String get tetherAllowLanApplyError => '코어에 설정을 적용하지 못했습니다. 이전 설정으로 복원되었습니다.';

  @override
  String get tetherEndpointSection => 'LAN 프록시 주소';

  @override
  String get tetherInterfaceIpLabel => 'LAN 인터페이스 IP';

  @override
  String get tetherHostIpLabel => '호스트 IP';

  @override
  String get tetherPortLabel => '포트';

  @override
  String get tetherProxyUrlLabel => 'HTTP 프록시 URL';

  @override
  String get tetherNoLanAddressTitle => 'LAN IPv4 주소가 감지되지 않음';

  @override
  String get tetherNoLanAddressDesc => 'Wi-Fi, 이더넷에 연결하거나 기기 핫스팟을 켠 뒤 새로고침하세요.';

  @override
  String get tetherShowQrButton => 'QR 표시';

  @override
  String get tetherCopyEndpoint => '주소 복사';

  @override
  String get tetherRoadmapSection => '2단계 로드맵';

  @override
  String get tetherPhase2InfoTitle => '프록시 없는 TUN 핫스팟은 2단계에서 지원 예정';

  @override
  String get tetherPhase2InfoDesc =>
      'LAN HTTP 및 SOCKS5 프록시 공유는 모든 기기에서 즉시 사용할 수 있습니다. 별도 프록시 설정이 필요 없는 투명 TUN 핫스팟은 커스텀 Rust 코어가 적용되는 2단계에 예정되어 있습니다.';

  @override
  String get tetherQrTitle => 'LAN 프록시 QR';

  @override
  String get tetherQrScanHint => '같은 네트워크의 다른 기기에서 이 프록시 주소를 스캔하거나 복사하세요';

  @override
  String get tetherGuideSection => '클라이언트 설정';

  @override
  String get tetherGuideMobileTitle => 'iOS 및 Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Wi-Fi 설정 -> 수동 프록시 -> 호스트 $host, 포트 $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows 및 macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return '네트워크 프록시 설정 -> 수동 HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote =>
      '두 기기 모두 같은 Wi-Fi, LAN 또는 핫스팟 네트워크에 연결되어 있고 LAN 허용이 켜져 있어야 합니다.';

  @override
  String get quickControlCenter => 'Control Center';

  @override
  String get dailyTraffic => '일별 트래픽';

  @override
  String get dailyTrafficDesc => '최대 400일간 일일 업로드/다운로드 사용량을 로컬에 기록합니다';

  @override
  String get dailyTrafficToday => '오늘';

  @override
  String get dailyTraffic7Days => '7일';

  @override
  String get dailyTraffic30Days => '30일';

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
    return '최근 $count일간 일별 트래픽 차트, 최대 $peak';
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
  String get dailyTrafficRecord => '400일 일별 트래픽 기록';

  @override
  String get dailyTrafficRecordDesc => '대시보드 차트 표시를 위해 일일 사용량을 저장합니다';

  @override
  String get dailyTrafficClearHistory => 'Clear Traffic History';

  @override
  String get clearDailyTraffic => '트래픽 기록 초기화';

  @override
  String get clearDailyTrafficConfirm => '저장된 400일 일별 트래픽 기록을 모두 삭제할까요?';

  @override
  String get dailyTrafficClearedTip => 'Cleared daily traffic history';

  @override
  String get quotaExhaustedHint => '데이터 소진 또는 기간 만료';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '일평균 $avg · 만료까지 충분';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '일평균 $avg · 약 $days일 남음';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return '일평균 $avg';
  }

  @override
  String get appTrafficTitle => '앱별 네트워크 사용량';

  @override
  String get appTrafficSubtitle => '앱 아이콘과 함께 실시간 속도 및 총 데이터 사용량 보기';

  @override
  String get appTrafficRefresh => '새로 고침';

  @override
  String get appTrafficReset => '세션 카운터 초기화';

  @override
  String get appTrafficResetDone => '이번 세션의 앱별 데이터 사용량을 초기화했습니다';

  @override
  String get appTrafficSystemTraffic => '시스템 / 기타';

  @override
  String appTrafficActiveApps(Object count) {
    return '$count개 앱 실행 중';
  }

  @override
  String get appTrafficSortSpeed => '실시간 속도순';

  @override
  String get appTrafficSortTotal => '총 데이터순';

  @override
  String get appTrafficListTitle => '앱별 상세 내역';

  @override
  String get appTrafficEmptyTitle => '기록된 앱 트래픽이 없습니다';

  @override
  String get appTrafficEmptyDesc => 'VPN을 켜고 네트워크를 사용하면 앱별 실시간 속도와 사용량이 표시됩니다.';

  @override
  String get appTrafficIdle => '유휴';

  @override
  String appTrafficConns(Object count) {
    return '$count개 연결';
  }

  @override
  String get dashboardCarrierBankTitle => '데이터 플랜 및 뱅킹 보호';

  @override
  String get dashboardCarrierBankDesc => '실시간 데이터 플랜 상태 및 뱅킹 앱용 원탭 디버깅 보호';

  @override
  String get dashboardCarrierBankToggleTitle => '디버깅 숨기기 (은행)';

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
  String get updateVerifying => '업데이트 확인 중';

  @override
  String get updateVerifyingDesc => '무결성을 위해 SHA-256 서명을 확인하는 중...';

  @override
  String get updateInstalling => '업데이트 설치 중';

  @override
  String get updateInstallingDesc =>
      '시스템 창에서 확인하여 업데이트를 완료하세요. 완료 후 APK가 자동으로 삭제됩니다.';

  @override
  String get updateReadyAutoCleanDesc =>
      '검증이 완료되어 설치할 준비가 되었습니다. 업데이트 후 APK가 자동으로 삭제됩니다.';

  @override
  String get updateDeleteFile => 'APK 삭제';

  @override
  String get updateInstallNow => '지금 설치';

  @override
  String get adbNotPairedStatus => 'Not paired';

  @override
  String get adbPairCodeLabel => '6-digit Pairing Code';

  @override
  String get adbPairHostLabel => 'IP / Host (optional)';

  @override
  String get adbPairInvalidCode => 'Enter a valid 6-digit pairing code';

  @override
  String get adbPairManualToggle => '수동 페어링 입력 (예비)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return 'Detected $host:$port — pull down notification to enter 6-digit code';
  }

  @override
  String get adbPairNotificationShown =>
      '알림 표시줄에서 자동 감지 중 — 무선 디버깅에서 페어링 코드로 기기 페어링을 누르세요';

  @override
  String get adbPairOpenSettings => 'Open Wireless Debugging Settings';

  @override
  String get adbPairPortLabel => 'Pairing Port (optional)';

  @override
  String get adbPairShowNotification => '자동 감지 페어링 알림 켜기';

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
  String get autoStartOnBoot => '기기 부팅 시 자동 실행';

  @override
  String get autoStartOnBootDesc => '기기 재부팅 후 VPN을 자동으로 시작합니다';

  @override
  String get autoTestAfterSubUpdate =>
      'Auto ping servers after subscription update';

  @override
  String get autoTestAfterSubUpdateDesc =>
      'Wait 2s after profile refresh then measure latencies automatically when connected';

  @override
  String get autoVpnOffWifi => 'Wi-Fi 연결 시 자동 해제';

  @override
  String get autoVpnOffWifiDesc => 'Wi-Fi가 연결되면 자동으로 VPN을 중지합니다';

  @override
  String get autoVpnOnCellular => '모바일 데이터(4G/5G) 자동 연결';

  @override
  String get autoVpnOnCellularDesc => '모바일 네트워크로 전환 시 자동으로 VPN을 연결합니다';

  @override
  String get autoVpnOnUntrustedWifi => 'Auto-connect VPN on untrusted Wi-Fi';

  @override
  String get autoVpnOnUntrustedWifiDesc =>
      'Automatically enable VPN whenever joining a Wi-Fi not in your Trusted list';

  @override
  String get autoVpnSectionDesc =>
      '위치 권한 없이 네트워크 상태를 감지합니다. 수동 전환 후 45초간 자동 전환이 일시 중지됩니다.';

  @override
  String get autoVpnSectionTitle => '자동 VPN 및 부팅';

  @override
  String get autoVpnTrustedWifiOnly => 'Auto-disconnect only on Trusted Wi-Fi';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      'Keep VPN active on public Wi-Fi; auto-stop only on Wi-Fi SSIDs listed below';

  @override
  String get automationSectionTitle => 'Automation & Smart Defaults';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      '최초 1회 무선 디버깅 페어링(또는 Shizuku/루트)이 필요합니다 — 탭하여 설정';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      'VPN, ADB, 루트 없이 언제든 개발자 옵션을 전환할 수 있도록 허용합니다';

  @override
  String get bankPrivacyGrantAutoTitle => '최초 1회 권한 부여 (필수)';

  @override
  String get batteryUnrestrictedDesc => '화면이 꺼져도 VPN과 핫스팟이 종료되지 않도록 보호합니다';

  @override
  String get batteryUnrestrictedTitle => '백그라운드 유지 (배터리 제한 없음)';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return '$host SNI가 프로필에 적용되었습니다 (Reality 유지).';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return '활성 프로필에 \"$host\" 적용';
  }

  @override
  String get carrierCustomHostDnsRow => '4G DNS 확인';

  @override
  String get carrierCustomHostHttpRow => 'HTTP 80 포트';

  @override
  String get carrierCustomHostInvalid => '올바른 도메인을 입력하세요 (예: m.tiktok.com)';

  @override
  String get carrierCustomHostLabel => '도메인 / SNI';

  @override
  String get carrierCustomHostNoCellular => '활성화된 4G/5G 모바일 네트워크가 없습니다.';

  @override
  String get carrierCustomHostRun => '4G 망으로 직접 테스트';

  @override
  String get carrierCustomHostRunning => '4G 망 테스트 중...';

  @override
  String get carrierCustomHostSection => '사용자 지정 4G SNI / 호스트 테스트';

  @override
  String get carrierCustomHostTlsRow => 'TLS 443 연결';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => '통신사 데이터 요금제';

  @override
  String get carrierPlanLienQuan => 'Arena of Valor (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => '일반 노드';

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
  String get carrierProbeAutoMatch => '일치하는 노드 자동 선택';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return '일치하는 노드 $node(으)로 전환했습니다';
  }

  @override
  String get carrierProbeBlocked => '차단됨';

  @override
  String get carrierProbeCarrierLabel => '통신사';

  @override
  String get carrierProbeNoMatchingNode => '현재 프로필에서 일치하는 노드를 찾지 못했습니다';

  @override
  String get carrierProbeNodesSection => '요금제별 프로필 노드';

  @override
  String carrierProbeReachableMs(Object ms) {
    return '연결됨 · ${ms}ms';
  }

  @override
  String get carrierProbeRun => '4G SIM 요금제 지금 스캔';

  @override
  String get carrierProbeRunning => '4G 통신사 요금제 스캔 중...';

  @override
  String get carrierProbeStatusAllBlocked =>
      '포트 443 또는 80에서 활성 요금제 호스트가 감지되지 않았습니다';

  @override
  String get carrierProbeStatusGeneralData => '기본 4G 데이터 활성 (모든 호스트 연결 가능)';

  @override
  String get carrierProbeStatusNoCellular => '모바일 데이터 꺼짐 — 스캔하려면 4G를 켜세요';

  @override
  String get carrierProbeStatusPlanHosts => '4G/5G에서 요금제 서비스 호스트에 연결 가능';

  @override
  String get carrierProbeSubtitle =>
      '4G 망에서 활성화된 요금제(TikTok, YouTube, Garena, TV360 등)를 감지하고 노드 선택';

  @override
  String get carrierProbeTitle => 'SIM 데이터 요금제 진단 및 노드 매칭';

  @override
  String get delayTestConcurrency => 'Ping 동시 측정 수';

  @override
  String delayTestConcurrencySlots(int count) {
    return '동시 $count개 노드';
  }

  @override
  String get hideTimeoutProxiesDesc =>
      'Keep proxy list clean by hiding unreachable nodes';

  @override
  String get homeWidgetAddDesc => '홈 화면에서 속도, 원터치 토글, 기기 수, 만료 및 보안 상태 확인';

  @override
  String get homeWidgetAddTitle => '홈 화면 위젯 추가';

  @override
  String get homeWidgetPinFallback => '홈 화면을 길게 누르고 위젯에서 FlClash를 끌어다 놓으세요';

  @override
  String get homeWidgetPinRequested => '홈 화면에 FlClash 위젯 추가를 확인해 주세요';

  @override
  String hotspotCopiedTip(Object address) {
    return '프록시 주소가 복사되었습니다: $address';
  }

  @override
  String get hotspotLanProxy => '핫스팟 LAN 프록시 공유';

  @override
  String get hotspotLanProxyDesc => '루팅 없이 연결된 기기에서 수동 프록시로 사용할 수 있도록 엽니다';

  @override
  String get hotspotProxyAddress => '핫스팟 프록시 주소 (탭하여 복사)';

  @override
  String get hotspotRootEnabledTip => 'Root 투명 핫스팟 공유가 활성화되었습니다';

  @override
  String get hotspotRootFailed =>
      'Root 핫스팟 공유에 실패했습니다. VPN TUN, Wi-Fi 핫스팟 및 su 권한을 확인하세요.';

  @override
  String get hotspotRootShare => '투명 핫스팟 터널 (Root)';

  @override
  String get hotspotRootShareDesc => 'iptables 및 su 권한으로 핫스팟 트래픽을 TUN으로 전달합니다';

  @override
  String get hotspotSectionDesc =>
      '비루팅 모드는 LAN 프록시를 공유하며, 루팅 모드는 TUN으로 투명 라우팅합니다.';

  @override
  String get hotspotSectionTitle => '핫스팟 VPN 공유';

  @override
  String get mtuPreset4gVn => '1400 · 4G/5G 권장';

  @override
  String get mtuPresetCustom => '사용자 지정...';

  @override
  String get mtuPresetIpv6Min => '1280 · IPv6 최소값 (높은 호환성)';

  @override
  String get mtuPresetJumbo => '9000 · 점보 프레임';

  @override
  String get mtuPresetStandard => '1500 · 표준 MTU';

  @override
  String get networkAutoSwitchDesc =>
      '4G 연결 시 가장 빠른 요금제 노드로 자동 전환하고 Wi-Fi에서는 기본 노드를 복원합니다';

  @override
  String get networkAutoSwitchTitle => '네트워크별 노드 자동 전환 (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => '제조사별 호환성 설정';

  @override
  String get oemHuaweiGuideDesc =>
      '개발자 옵션에서 \"충전 전용 모드에서 ADB 디버깅 허용\"을 켜고 FlClash의 배터리 자동 관리를 끄세요.';

  @override
  String get oemHuaweiGuideTitle => 'Huawei / Honor (EMUI & MagicOS)';

  @override
  String get oemOpenBackgroundSettings => '제조사 백그라운드 및 배터리 설정 열기';

  @override
  String get oemOppoVivoGuideDesc => '개발자 옵션 하단의 \"권한 모니터링 사용 안 함\"을 켜 주세요.';

  @override
  String get oemOppoVivoGuideTitle =>
      'OPPO / Realme / Vivo (ColorOS & OriginOS)';

  @override
  String get oemSamsungGuideDesc =>
      'FlClash 배터리를 \"제한 없음\"으로 설정하고 \"절전 예외 앱\"에 추가하여 화면이 꺼져도 핫스팟이 유지되도록 하세요.';

  @override
  String get oemSamsungGuideTitle => 'Samsung Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      'Phone Master에서 자동 실행을 켜고 핫스팟 도우미가 종료되지 않도록 ADB 및 개발자 옵션을 유지하세요.';

  @override
  String get oemTranssionGuideTitle => 'Tecno / Infinix / itel (HiOS & XOS)';

  @override
  String get oemXiaomiGuideDesc => '개발자 옵션에서 \"USB 디버깅 (보안 설정)\"도 함께 켜 주세요.';

  @override
  String get oemXiaomiGuideTitle => 'Xiaomi / Redmi / POCO (MIUI & HyperOS)';

  @override
  String get securitySectionFooter =>
      '제어 API는 로컬 루프백으로 제한되며 무작위 키로 보호됩니다. 화면 보호는 최근 앱 미리보기를 가립니다.';

  @override
  String get securitySectionTitle => '보안 및 개인정보';

  @override
  String get systemKillSwitch => '시스템 VPN 킬 스위치';

  @override
  String get systemKillSwitchDesc =>
      'Android VPN 설정을 열어 항상 사용 및 VPN 없이 연결 차단을 활성화합니다';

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
      '로컬 네트워크 권한이 거부되었습니다. gvisor 스택을 사용하므로 LAN에 연결할 수 없습니다.';

  @override
  String get geodataLoader => 'Geo 저메모리 모드';

  @override
  String get stackMode => '스택 모드';

  @override
  String get sourceIp => '출발지 IP';

  @override
  String get restartCoreTip => '코어를 다시 시작하시겠습니까?';

  @override
  String get forceRestartCoreTip => '코어를 강제로 다시 시작하시겠습니까?';

  @override
  String get ipQualityLevel => '등급';

  @override
  String get ipFlags => '플래그';

  @override
  String get ipQualitySource => '응답 출처';

  @override
  String get congestionControllerDesc => 'TCP 혼잡 제어는 mips 스택에서만 작동합니다.';

  @override
  String get ipQualityShort => '품질';

  @override
  String get totalDownload => '다운로드량';

  @override
  String get totalUpload => '업로드량';

  @override
  String get editDashboard => '대시보드 편집';

  @override
  String get mitmSkipHttpRulePolicy =>
      'URL-REGEX 및 USER-AGENT 규칙은 REJECT 계열 정책만 사용할 수 있습니다';

  @override
  String get mitmSkipConditional => '조건부 재작성은 지원되지 않습니다';

  @override
  String get mitmSkipNotDownloaded => '파일이 아직 다운로드되지 않았습니다';

  @override
  String get batchLineInputTip => '한 줄에 한 항목';

  @override
  String updateCleanedTip(Object version, Object size) {
    return 'v$version(으)로 업데이트되었으며 설치 APK($size)를 삭제했습니다.';
  }

  @override
  String get selectFastestProxy => '가장 빠른 노드 선택';

  @override
  String get autoFailover => '연결 끊김 시 자동 전환';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return '가장 빠른 노드로 전환됨: $proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return '연결 불안정으로 $proxy ($delay)(으)로 자동 전환됨';
  }

  @override
  String get noAvailableProxyTip => '응답하는 노드를 찾을 수 없습니다';

  @override
  String get optimize4gTitle => '4G 및 글로벌 프리셋';

  @override
  String get optimize4gPresetFooter =>
      '프록시 경유 DNS와 순수 TUN MTU 1400을 사용하고 UDP 443/853을 즉시 TCP로 전환합니다.';

  @override
  String get versionGateTitle => '업데이트 필요';

  @override
  String get versionGateDefaultDesc =>
      '이 버전은 더 이상 지원되지 않습니다. 계속하려면 FlClash를 업데이트하세요.';

  @override
  String get versionGateDownload => '업데이트 다운로드';

  @override
  String get versionGateRetry => '다시 확인';

  @override
  String get bypassEssentialApps => '금융·공공 앱 VPN 우회';

  @override
  String bypassEssentialAppsTip(Object count) {
    return '주요 금융/공공 앱 $count개를 VPN 우회로 설정했습니다';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return '활성 구독 데이터가 부족합니다 (약 $percent% 남음)';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return '활성 구독이 약 $days일 후 만료됩니다';
  }

  @override
  String get subExpiredOrExhaustedWarning => '활성 구독이 만료되었거나 데이터를 모두 소진했습니다';

  @override
  String get activeDevices => '활성 기기 수';

  @override
  String devicesShort(Object value) {
    return '$value대 기기';
  }

  @override
  String get devicesNotReported => '요금제에서 미제공';

  @override
  String get openPlanPortal => '요금제 관리 페이지 열기';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return '활성 기기 수($online/$limit)가 제한을 초과했습니다';
  }

  @override
  String get quotaForecast => '사용량 예측';

  @override
  String quotaDailyBudget(Object budget) {
    return '권장 일일 한도 ~$budget';
  }

  @override
  String get smartHealthTitle => '연결 상태 점수';

  @override
  String get smartHealthExcellent => '매우 좋음';

  @override
  String get smartHealthStable => '안정적';

  @override
  String get smartHealthAttention => '점검 필요';

  @override
  String get smartHealthStopped => 'VPN 꺼짐';

  @override
  String get smartSelfHealTitle => '원탭 네트워크 자동 복구';

  @override
  String get smartSelfHealDesc => 'DNS 정리 후 현재 노드만 점검하고 응답 없을 때만 전환';

  @override
  String get smartSelfHealRun => '복구 실행';

  @override
  String get smartSelfHealRunning => '복구 중...';

  @override
  String get smartHealStartVpnFirst => '먼저 VPN을 켜고 복구를 실행하세요';

  @override
  String get smartHealStepClean => '1/4단계: DNS 캐시 및 멈춘 연결 정리 중...';

  @override
  String get smartHealStepProbe => '2/4단계: 현재 노드 점검 중...';

  @override
  String get smartHealStepFallback => '3/4단계: 응답하는 예비 노드 찾는 중...';

  @override
  String get smartHealStepVerify => '4/4단계: 단일 기기 세션 확인 중...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return '현재 노드 $node 정상 ($delay)';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return '안정적인 노드 $node(으)로 전환했습니다';
  }

  @override
  String get smartHealDoneFailed => '노드를 확인하지 못했습니다. 구독을 다시 동기화해 보세요.';

  @override
  String get smartFootprintTitle => '이 기기 세션';

  @override
  String get smartFootprintIdle => '대기 중 (VPN 꺼짐)';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1개 노드 ($node) · $count개 연결';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return '$nodes개 노드 동시 활성 ($count개 연결)';
  }

  @override
  String get smartFootprintCleanup => '연결을 1개 노드로 정리';

  @override
  String get smartFootprintCleanedTip => '이전 연결을 정리했습니다';

  @override
  String get smartModesSection => '스마트 보호 모드';

  @override
  String get smartModeSingleDevice => '단일 기기 엄격 보호';

  @override
  String get smartModeSingleDeviceDesc => '단일 노드 고정, 전환 시 기존 연결 종료, IPv6 경합 차단';

  @override
  String get smartModeSingleDeviceApplied => '단일 기기 엄격 보호가 적용되었습니다';

  @override
  String get smartModePrivacyMax => '최대 개인정보 보호막';

  @override
  String get smartModePrivacyMaxDesc => '화면 IP 가리기 및 Android 최근 앱 캡처 차단';

  @override
  String get smartModePrivacyMaxApplied => '최대 개인정보 보호막이 켜졌습니다';

  @override
  String get smartTopConsumers => '세션 상위 사용량';

  @override
  String get smartTopConsumersEmpty => '활성 트래픽 기록이 없습니다';

  @override
  String get planName => '요금제 이름';

  @override
  String subExpiringHoursWarning(Object hours) {
    return '요금제가 약 $hours시간 후 만료됩니다. 끊김 방지를 위해 갱신하세요.';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · 요금제 알림';
  }

  @override
  String get smartMultiWebTitle => '다중 웹사이트 및 핑 진단';

  @override
  String get smartMultiWebRunning => '여러 웹사이트 확인 중...';

  @override
  String get smartMultiWebDesc =>
      'Google, YouTube, TikTok, ChatGPT, GitHub, Discord 동시 점검';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total개 사이트 원활 · 평균 ${avgMs}ms';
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
  String get shizukuOptionalNote => 'Shizuku 미설치 — 무선 ADB 사용 시 필수 아님';

  @override
  String get smartSharingTrafficSection => '네트워크 공유 및 트래픽';

  @override
  String get tetherBackendRoot => '자동 Root (su)';

  @override
  String get quotaDailyBudgetLabel => '일일 한도';

  @override
  String get adbDaemonReadyBadge => '백그라운드 데몬 준비됨 (Wi-Fi 꺼도 4G 가능)';

  @override
  String get tetherLegacyAndroidTitle => 'Android 8–10 기기 감지됨';

  @override
  String get tetherLegacyAndroidDesc =>
      '무선 디버깅 핫스팟은 Android 11+가 필요합니다. 아래의 Root 또는 LAN 프록시를 사용하세요.';

  @override
  String get oemOpenDeveloperOptions => '개발자 옵션 열기';

  @override
  String get carrierProbeStatusZeroRated => '0d SIM — 활성 제로레이팅 요금제 감지됨!';

  @override
  String get carrierProbeEmptyNodes => '분류할 활성 노드가 없습니다';

  @override
  String get carrierPlanGenericZero => '0d / 기타 Bug-Host';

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
  String get tetherUpstreamRouteLabel => 'IP 유출 보호';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return 'VPN 잠금 ($iface)';
  }

  @override
  String get tetherUpstreamHealing => 'VPN 터널 재연결 중...';

  @override
  String get tetherUpstreamVerifying => 'VPN 경로 확인 중...';

  @override
  String get bankPrivacyHeroSafeTitle => '은행 앱 안전 사용 가능';

  @override
  String get bankPrivacyHeroSafeDesc =>
      '개발자 옵션, USB 디버깅 및 무선 디버깅이 모두 꺼져 있어 금융 앱 경고를 피할 수 있습니다.';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return '디버깅 항목 $count개 켜짐';
  }

  @override
  String get bankPrivacyHeroExposedDesc =>
      '개발자 옵션이나 디버깅이 켜져 있으면 일부 은행·결제 앱에서 실행이 차단될 수 있습니다.';

  @override
  String get bankPrivacyChipDev => '개발자 옵션';

  @override
  String get bankPrivacyChipUsb => 'USB 디버깅';

  @override
  String get bankPrivacyChipWifi => '무선 ADB';

  @override
  String get bankPrivacyChipHidden => '숨겨짐';

  @override
  String get bankPrivacyChipOn => '켜짐';

  @override
  String get bankPrivacyControlSection => '숨김 모드 및 권한';

  @override
  String get bankPrivacyMasterToggleTitle => '은행 앱용 디버깅 숨기기';

  @override
  String get bankPrivacyMasterToggleDescOff =>
      '아래 선택한 모드에 따라 숨깁니다 (복원용 설정 자동 저장)';

  @override
  String get bankPrivacyMasterToggleDescOn =>
      '모든 디버깅 항목 숨김 상태 — 끄면 언제든지 이전 설정이 복원됩니다';

  @override
  String get bankPrivacyCopyAdbTitle => 'PC용 ADB 권한 명령 복사';

  @override
  String get bankPrivacyCopyAdbCopied => 'ADB 권한 명령을 복사했습니다';

  @override
  String get bankPrivacyHotspotWarnTitle => 'VPN 핫스팟 사용 중';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Android 11+에서는 USB 디버깅을 끄면 ADB 데몬이 중지되어 복원 전까지 VPN 핫스팟이 일시 정지될 수 있습니다.';

  @override
  String get bankPrivacyFlagDevTitle => '개발자 옵션';

  @override
  String get bankPrivacyFlagUsbTitle => 'USB 디버깅';

  @override
  String get bankPrivacyFlagWifiTitle => '무선 디버깅';

  @override
  String get bankPrivacyBankToolsSection => '금융 앱 VPN 우회 및 빠른 타일';

  @override
  String get bankPrivacyBypassBankTitle => '은행·결제 앱 VPN 우회 적용';

  @override
  String get bankPrivacyBypassBankDesc =>
      '해외 VPN IP 차단 방지를 위해 금융 앱을 직접 연결로 제외합니다';

  @override
  String get bankPrivacyManageAccessTitle => '앱별 접근 제어 상세 설정';

  @override
  String get bankPrivacyTileTipTitle => '빠른 설정 타일: \"개발자 모드 숨기기\"';

  @override
  String get bankPrivacyTileTipDesc =>
      '알림창 빠른 설정 편집에서 타일을 추가하면 어느 화면에서나 1초 만에 숨기거나 켤 수 있습니다';

  @override
  String get bankPrivacyHotspotShortcutTitle => '은행 앱용 개발자 모드 숨기기';

  @override
  String get bankPrivacyHotspotShortcutDescSafe => '디버깅 모두 숨김 — 은행 앱 사용 안전';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return '$count개 켜짐 — 은행 앱 열기 전 탭하여 숨기기';
  }

  @override
  String get carrierProbeSupportedSimsLabel => '지원 SIM';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'HTTP 80 열림 (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      '기본 데이터는 0이지만 HTTP 80 (KLVTLT) 포트가 열려 있습니다 — WebSocket 80 / KLVTLT 노드를 선택하세요';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      'HTTP 80 (KLVTLT) 포트는 열려 있고 TLS 443은 차단됨 — WebSocket 80번 포트를 권장합니다';

  @override
  String get bankPrivacyHeroHotspotSafeTitle => '개발자 옵션 숨김 · USB 디버깅 유지';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      'USB 디버깅은 유지한 채 개발자 옵션과 무선 디버깅만 숨겨 VPN 핫스팟이 끊기지 않습니다.';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      '개발자 옵션 숨김 · 핫스팟용 USB 디버깅 유지됨 (엄격한 은행은 차단 가능)';

  @override
  String get bankPrivacyModeKeepHotspotTitle => 'USB 디버깅 유지 · 핫스팟 모드';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      '4G/5G 핫스팟을 위해 USB 디버깅은 유지하고 개발자 옵션과 무선 ADB만 숨깁니다. 엄격한 은행 앱은 차단할 수 있습니다.';

  @override
  String get bankPrivacyModeFullTitle => '전체 숨김 · 가장 엄격한 금융 앱';

  @override
  String get bankPrivacyModeFullDesc =>
      '개발자 옵션, USB 디버깅 및 무선 ADB를 모두 끕니다. 복원 전까지 ADB 핫스팟이 일시 중단됩니다.';

  @override
  String get bankPrivacyOfflineFullWarnTitle => '현재 Wi-Fi 없는 4G/5G 상태';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      'USB 디버깅을 끄면 Android 11+에서 TCP 5555가 중지됩니다. 다시 공유하려면 Wi-Fi 연결 후 복원하거나 LAN 프록시를 사용하세요.';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return '금융 및 지갑 앱 $count개 VPN 우회 적용됨';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return '금융 앱 $count개의 VPN 우회를 해제했습니다';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      '제로 데이터 SIM에서는 끄고 현지 VPN 서버를 사용하세요.';

  @override
  String get bankPrivacyHeroDebugOnlyTitle => '디버깅 2개 숨김 · 뱅킹 준비 완료';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'USB 및 무선 디버깅 꺼짐 (개발자 옵션 유지) — 언제든지 꺼서 복원 가능';

  @override
  String get bankPrivacyModeDebugOnlyTitle => '디버깅 2개만 숨기기 · 개발자 유지 (기본값)';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      '개발자 옵션은 켜둔 채 USB·무선 디버깅만 끕니다. 복원 전까지 ADB 핫스팟은 일시 중단됩니다.';

  @override
  String get bankPrivacyHotspotCompatLabel => 'VPN 핫스팟';

  @override
  String get bankPrivacyHotspotCompatReady => '사용 가능 (USB 디버깅 켜짐)';

  @override
  String get bankPrivacyHotspotCompatPaused => '일시 중지됨 (USB 디버깅 꺼짐)';

  @override
  String get bankPrivacyFlagUsbDescOn => '켜짐 (VPN 핫스팟에 필요 · 은행 사용 시 끄기 권장)';

  @override
  String get bankPrivacyFlagWifiDescOn => '켜짐 (은행 앱에서 숨기려면 끄세요)';

  @override
  String get bankPrivacyFlagDevDescOn => '켜짐 (대부분의 은행은 USB·무선 디버깅만 끄면 통과)';

  @override
  String get bankPrivacyFlagHiddenDesc => '꺼짐 · 은행 앱에서 숨겨짐';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return '끄고 숨겼습니다: $flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return '켰습니다: $flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection => '원터치 금융 앱 안전 실행';

  @override
  String get bankPrivacyQuickLaunchEmpty => '설치된 금융/결제 앱을 찾지 못했습니다';

  @override
  String get bankPrivacyQuickLaunchHint => '탭하면 디버깅을 숨기고 바로 실행합니다';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return '금융 앱 $count개 더 보기';
  }

  @override
  String get bankPrivacyQuickLaunchLess => '금융 앱 목록 접기';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return '디버깅 숨김 · $app 실행됨';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => '디버깅 자동 복원 타이머';

  @override
  String get bankPrivacyAutoRestoreOff => '끄기';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes분';
  }

  @override
  String get bankPrivacyAutoRestoreDesc => '일정 시간 후 디버깅 설정을 자동으로 다시 켭니다';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return '약 $minutes분 후 자동 복원 (알림에서 바로 복원 가능)';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return '자동 복원 타이머: $value';
  }

  @override
  String get tetherBankProxySection => '은행 호환 Wi-Fi 공유 (Proxy LAN · ADB 불필요)';

  @override
  String get tetherBankProxyToggleTitle => 'HTTP 프록시로 VPN 공유 (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc =>
      'USB 디버깅을 끄고 공유하여 엄격한 금융 앱과 함께 사용할 수 있습니다';

  @override
  String get tetherBankProxyOpenSystemHotspot => '시스템 핫스팟 설정 열기';

  @override
  String get tetherBankProxyHideDebugNow => '지금 디버깅 2개 숨기기 (프록시 유지)';

  @override
  String get tetherBankProxyGuideTitle => '2단계 연결 안내';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return '시스템 핫스팟 켜기 -> 다른 기기 Wi-Fi 프록시 수동 입력: $address';
  }

  @override
  String get carrierCustomHostCaptiveWarn =>
      'HTTP 80에서 통신사 충전/안내 페이지 리다이렉트가 감지되었습니다';

  @override
  String get dashboardCarrierBankTapProbe => '탭하여 SIM 요금제 및 SNI 호스트 확인';

  @override
  String get bankPrivacyAuditSection => '뱅킹 실행 전 안전 점검';

  @override
  String get bankPrivacyAuditFlagsTitle => 'USB 및 무선 디버깅';

  @override
  String get bankPrivacyAuditFlagsOk => '숨김됨 · 뱅킹 앱 안전';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return '디버깅 $count개 켜짐 · 탭하여 숨기기';
  }

  @override
  String get bankPrivacyAuditBypassTitle => '뱅킹 VPN 우회';

  @override
  String get bankPrivacyAuditBypassNone => '감지된 뱅킹 앱이 없습니다';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return '뱅킹 앱 $bypassed개 직접 연결 중';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return '$bypassed/$total개 우회됨 · 탭하여 추가';
  }

  @override
  String get bankPrivacyAuditA11yTitle => '접근성 서비스';

  @override
  String get bankPrivacyAuditA11yOk => '외부 서비스 0개 · 안전';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return '$count개 켜짐 ($names) · 일부 은행 앱 차단 가능';
  }

  @override
  String get bankPrivacyPinShortcutTooltip => '홈 화면에 안전 바로가기 고정';

  @override
  String get bankPrivacyManageCustomAppsTitle => '사용자 지정 안전 앱 고정';

  @override
  String get bankPrivacyManageCustomAppsDesc => '원탭 안전 런처에 다른 앱 추가';

  @override
  String get bankPrivacyManageCustomAppsSearchHint => '앱 이름 또는 패키지명';

  @override
  String get bankPrivacyManageCustomAppsEmpty => '일치하는 앱이 없습니다.';

  @override
  String get tetherBankProxyPacTitle => '자동 프록시 설정 (PAC URL)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return 'PAC URL 복사됨: $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'PAC QR 코드 및 설정 안내';

  @override
  String get tetherBankProxyPacQrSubtitle => '클라이언트의 LAN 및 은행 앱 자동 직접 연결';

  @override
  String get tetherBankProxyPacQrDesc =>
      'iPhone/iPad(Wi-Fi → 프록시 구성 → 자동) 또는 PC에서 이 PAC URL을 입력하면 LAN과 은행 앱이 자동 우회됩니다.';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return '적용 중인 SNI: $host';
  }

  @override
  String get carrierCustomHostActiveDesc => '탭하여 원래 프로필 SNI/Host로 되돌리기';

  @override
  String get carrierCustomHostApplyDesc =>
      'TLS SNI / WS Host 안전 덮어쓰기 (Reality 노드 유지)';

  @override
  String get carrierCustomHostRevertedTip => '원래 SNI/Host 설정으로 되돌렸습니다.';

  @override
  String get bankPrivacyGuardSection => '상시 뱅킹 가드 및 알림';

  @override
  String get bankPrivacyGuardTitle => '상태 표시줄 상시 알림 고정';

  @override
  String get bankPrivacyGuardDesc =>
      'USB 디버깅 상태를 항상 표시(원탭 숨김/복구)하고 뱅킹 앱 실행 시 즉시 경고 알림을 띄웁니다';

  @override
  String get bankPrivacyGuardUsageTitle => '뱅킹 앱 실행 자동 감지';

  @override
  String get bankPrivacyGuardUsageReady =>
      '활성 · 디버깅이 켜진 상태로 은행/결제 앱을 열면 즉시 원탭 알림을 표시합니다';

  @override
  String get bankPrivacyGuardUsageNeed =>
      '탭하여 사용 정보 접근 권한 허용 (ADB 자동 부여 또는 설정 열기)';

  @override
  String get bankPrivacyGuardUsageNeedGuard =>
      '사용 정보 권한 허용됨 — 탭하여 상시 감시를 활성화하세요';

  @override
  String get bankPrivacyGuardNotifPermTitle => '알림 권한 필요';

  @override
  String get bankPrivacyGuardNotifPermDesc => '탭하여 앱 설정에서 FlClash 알림을 허용하세요';

  @override
  String get bankPrivacyGuardNeedSecureDesc =>
      '일회성 보안 설정 권한도 함께 부여하면 알림 터치 즉시 디버깅을 끌 수 있습니다';

  @override
  String get coreMemoryMode => '코어 메모리 한도';

  @override
  String get coreMemoryModeDesc => 'Android 백그라운드 종료를 줄이기 위한 Go 메모리 제한 설정';

  @override
  String get coreMemoryModeLow => '절약 (96 MB)';

  @override
  String get coreMemoryModeBalanced => '균형 (160 MB)';

  @override
  String get coreMemoryModeMaximum => '최대 (제한 없음)';

  @override
  String get resetCellularIpTitle => '4G/5G IP 빠르게 재설정';

  @override
  String get resetCellularIpDesc =>
      'Shizuku / ADB / Root로 비행기 모드를 약 3초간 전환해 4G/5G IP를 변경합니다 (핫스팟 사용 시 모바일 데이터 전환)';

  @override
  String get resetCellularIpRunning => '4G/5G IP 재설정 중...';

  @override
  String get resetCellularIpDone => '모바일 데이터를 재연결하고 소켓을 새로고침했습니다.';

  @override
  String get resetCellularIpNeedPrivilege =>
      '먼저 핫스팟 허브에서 Shizuku 또는 무선 디버깅을 활성화하세요.';

  @override
  String get resetCellularIpFailed => '이 기기에서 모바일 데이터를 자동으로 전환할 수 없습니다.';

  @override
  String get resetCellularIpConfirmDesc =>
      '비행기 모드를 약 3초간 껐다 켜서 새 4G/5G 통신사 IP를 받고 연결을 새로고침합니다. 핫스팟이나 Wi-Fi 무선 ADB가 활성화된 경우 자동으로 모바일 데이터 전환을 사용합니다. 참고: VPN이 켜져 있으면 VPN 서버 IP는 프록시 노드를 변경할 때만 바뀝니다.';

  @override
  String get resetCellularIpModeAirplane => '비행기 모드';

  @override
  String get resetCellularIpModeData => '모바일 데이터';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return '4G/5G IP 변경됨 ($mode): $before -> $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return '$mode을(를) 재연결했지만 통신사가 같은 IP($ip)를 할당했습니다. 잠시 후 다시 시도하세요.';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return '4G/5G 재연결됨 ($mode): $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return '$mode 전환 후 4G/5G 재연결 대기 중입니다. 신호를 확인한 뒤 다시 시도하세요.';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return 'Wi-Fi가 켜진 상태에서 $mode을(를) 전환했습니다. 4G/5G IP를 확인 및 변경하려면 먼저 Wi-Fi를 끄세요.';
  }

  @override
  String get resetCellularIpDataOff => '모바일 데이터가 꺼져 있습니다. 먼저 4G/5G를 켜세요.';

  @override
  String get resetCellularIpAirplaneOn =>
      '비행기 모드가 켜져 있습니다. 4G/5G IP를 변경하기 전에 먼저 끄세요.';

  @override
  String get dashboardMoveUp => '위로 이동';

  @override
  String get dashboardMoveDown => '아래로 이동';

  @override
  String vpnAddress(Object family) {
    return '$family 주소(CIDR)';
  }

  @override
  String invalidVpnAddress(Object family) {
    return '유효한 $family 주소와 접두사를 입력하세요.';
  }

  @override
  String get vpnAddressHint => '사용자 지정 주소는 fake-ip 범위를 피하세요.';

  @override
  String get vpnAddressSpace4 => 'IP와 DNS(+1)에 호스트 두 개가 필요합니다.';

  @override
  String get vpnAddressSpace6 => 'DNS(+1)가 서브넷 범위를 벗어납니다.';

  @override
  String get updateInstallPermissionRequired => '권한이 필요합니다';

  @override
  String get updateInstallPermissionDesc =>
      'FlClash에 아직 앱 설치 권한이 없어 Android가 이 업데이트를 차단합니다. 시스템 설정에서 FlClash의 “출처를 알 수 없는 앱 설치”를 켠 다음 돌아와서 업데이트를 설치하세요.';

  @override
  String systemProxyFailed(Object reason) {
    return '시스템 프록시 설정 실패: $reason';
  }

  @override
  String get decoyEvasionSection => 'DPI 우회 (디코이 SNI 및 TLS 분할)';

  @override
  String get decoyEvasionFooter =>
      'Android에서는 비루트 decoy222, Windows에서는 비관리자 TransmitFile을 사용합니다. spoof 매개변수가 있는 노드는 자체 설정을 유지합니다.';

  @override
  String get autoDecoySniTitle => '자동 디코이 SNI (decoy222)';

  @override
  String get autoDecoySniDesc =>
      '서버 도메인이 TLS SNI와 다를 때 짧은 TTL의 디코이 TLS ClientHello를 자동으로 전송합니다';

  @override
  String get autoDecoySniEnabledTip => '자동 디코이 SNI 켜짐';

  @override
  String get autoDecoySniDisabledTip => '자동 디코이 SNI 꺼짐';

  @override
  String get tlsFragmentTitle => 'TLS ClientHello 분할';

  @override
  String get tlsFragmentDesc =>
      '디코이를 사용하지 않는 TCP TLS 노드에서 TLS ClientHello를 작은 레코드로 나눕니다';

  @override
  String get tlsFragmentEnabledTip => 'TLS ClientHello 분할 켜짐';

  @override
  String get tlsFragmentDisabledTip => 'TLS ClientHello 분할 꺼짐';

  @override
  String get customDecoySniLabel => '수동 디코이 SNI';

  @override
  String get decoyTtlLabel => '디코이 TTL';

  @override
  String get decoyTtlHint => '자동 (0) 또는 1-255';

  @override
  String get decoyTtlInvalidTip => '0(자동)에서 255 사이의 TTL을 입력하세요';

  @override
  String get decoyManualApply => 'DPI 우회 적용';

  @override
  String get decoyManualReset => '초기화';

  @override
  String get decoyManualAppliedTip => '수동 디코이 SNI 및 TTL이 적용되었습니다';

  @override
  String get decoyManualClearedTip => '수동 디코이 SNI 및 TTL이 지워졌습니다';

  @override
  String get decoyTtlNeedsSniTip =>
      '디코이 TTL이 저장되었습니다. 적용하려면 자동 디코이 SNI를 켜거나 수동 디코이 SNI를 입력하세요.';

  @override
  String get decoyMethodLabel => '디코이 방식';

  @override
  String get decoyMethodHello => 'decoy222 (간략 Hello)';

  @override
  String get decoyMethodSwap => 'Swap (전체 ClientHello)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      'IPv6 활성 시 시스템 앱의 직접 연결(VoWiFi 등) 허용 — 은행 앱 우회 기능 아님 · VPN 재시작';

  @override
  String get subAutoLaunch => '로그인 후 자동 실행하여 바로 보호 · 즉시';

  @override
  String get subSilentLaunch => '창을 띄우지 않고 트레이로 조용히 시작 · 즉시';

  @override
  String get subAutoRun => '앱 실행 시 VPN 자동 연결 · 즉시';

  @override
  String get subMinimizeOnExit => '창을 닫아도 백그라운드에서 VPN 유지 · 즉시';

  @override
  String get subExcludeRecents => '최근 앱 목록에서 숨겨 개인정보 보호 · 즉시';

  @override
  String get subNotificationStop => '알림에서 바로 VPN 중지 버튼 표시 · 즉시';

  @override
  String get subAllowLan => 'LAN 기기에 HTTP/SOCKS5 프록시 공유 · 즉시';

  @override
  String get subExternalController => '외부 대시보드/스크립트용 로컬 API 공개 · 즉시';

  @override
  String get subExternalControllerCors => '웹 대시보드에서 로컬 API 호출 허용 · 즉시';

  @override
  String get subAuthentication => '프록시 포트에 계정 인증 요구 · 즉시';

  @override
  String get subTrafficUsage => 'SQLite에 앱/도메인/노드 상세 기록 · 즉시';

  @override
  String get subFindProcess => '앱별 규칙 및 통계를 위해 프로세스 식별 · 즉시';

  @override
  String get subAutoCloseConnections => '노드 전환 시 기존 연결 즉시 종료 · 즉시';

  @override
  String get subOnlyStatisticsProxy => '가벼운 일일 합계에 VPN 경유만 집계 · 즉시';

  @override
  String get subCheckCertificate => 'TLS 인증서를 엄격히 검증 · 즉시';

  @override
  String get subAppendSystemDns => '사내망 등에서 시스템 DNS 추가(누출 주의) · 약 2초';

  @override
  String get subOpenLogs => '문제 해결용 코어 로그 기록 · 즉시';

  @override
  String get subUnifiedDelay => 'TLS 핸드셰이크를 제외한 실제 지연 측정 · 즉시';

  @override
  String get subTcpConcurrent => '모든 IP에 병렬 연결해 빠른 경로 선택 · 즉시';

  @override
  String get subVpnEnable => 'Android VPN 터널로 트래픽 전달 · VPN 재시작';

  @override
  String get subTunEnable => '가상 어댑터로 모든 앱/게임 트래픽 캡처 · 즉시';

  @override
  String get subVpnSystemProxy => 'VPN과 함께 HTTP 프록시 선언 · VPN 재시작';

  @override
  String get subDesktopSystemProxy => '브라우저 및 앱용 시스템 프록시 설정 · 즉시';

  @override
  String get subVpnIpv6 => 'VPN 내 IPv6 사용(4G에서는 끄기 권장) · VPN 재시작';

  @override
  String get subDnsHijacking => '포트 53 DNS를 가로채 누출 방지 · VPN 재시작';

  @override
  String get subBypassPrivateRoute => '공유기/프린터 등 LAN 기기 직접 연결 · 약 2초';

  @override
  String get subPacMode => 'PAC 스크립트로 브라우저 프록시 분기 · 즉시';

  @override
  String get subDisableKeepAlive => 'TCP keep-alive 끄기(유휴 연결 끊김 주의) · 즉시';

  @override
  String get hubTitle => '허브';

  @override
  String get hubUtilitiesSection => '상황별 도구';

  @override
  String get hubShareAndPrivilegesSection => 'Sharing & System Privileges';

  @override
  String get hubEssentialsSection => '필수 설정';

  @override
  String get hubAdvancedSection => '코어 및 고급 설정';

  @override
  String get expertModeTitle => '전문가 모드';

  @override
  String get expertModeDesc => 'TUN, DNS, MITM, 규칙, 로그 표시';

  @override
  String get expertBadgeLabel => '전문가';

  @override
  String get networkOptimizeTitle => '네트워크 및 DPI 우회';

  @override
  String get networkOptimizeSubtitle => '네트워크 모드, Decoy SNI, 광고 차단';

  @override
  String get networkModeSection => '네트워크 모드 (1개 선택)';

  @override
  String get networkModeStandardTitle => '표준';

  @override
  String get networkModeStandardDesc => '프로필 기본 라우팅/MTU/DNS 유지 · 약 2초';

  @override
  String get networkModeStandardTip => '표준 모드로 전환했습니다';

  @override
  String get networkMode4gTitle => '4G 및 무제한/제로레이트 SIM';

  @override
  String get networkModeSpeedTitle => 'Wi-Fi 및 PC 가속';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return 'Decoy $decoy · 분할 $fragment · 일반 $plain';
  }

  @override
  String get dpiAdvancedSection => '고급 DPI 옵션';

  @override
  String get dpiDecoySniHint => 'ISP용 미끼 SNI (실제 서버 SNI와 다름)';

  @override
  String get realSniOverrideHint => 'VPN 서버로 전송되는 실제 SNI';

  @override
  String get carrierAssistantTitle => '4G SIM 도우미';

  @override
  String get carrierAssistantDesc => 'SIM 진단, 호스트 테스트 및 실제 SNI 설정';

  @override
  String get adbSetupTitle => '시스템 권한';

  @override
  String get adbSetupDesc => '루팅 없이 핫스팟 공유 및 은행 보호 활성화';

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
  String get tetherLanAndPermissions => 'LAN 프록시 및 권한';

  @override
  String get bankAdvancedFlagsSection => '숨김 수준 및 시스템 플래그';

  @override
  String get bankQuickTileHint => '팁: 빠른 설정에 은행 보호 타일을 추가해 한 번에 전환하세요.';

  @override
  String get networkDoctorTitle => '네트워크 진단';

  @override
  String get networkDoctorDesc => '점수, 자동 복구, 속도 측정, 유출 점검';

  @override
  String get serviceUnlockCheckTitle => '웹/서비스 차단 해제 확인';

  @override
  String get serviceUnlockCheckDesc => 'Google, YouTube, ChatGPT 등 접속 확인';

  @override
  String get privacySafetyTitle => '개인정보 및 안전';

  @override
  String get privacySafetyDesc => 'IP 숨김, 캡처 방지, 1기기 보호, 킬 스위치';

  @override
  String get singleDeviceGuardLockedTip => '단일 기기 보호 활성 중에는 IP 고정을 위해 잠깁니다.';

  @override
  String get singleDeviceGuardDisabledTip => '단일 기기 보호가 해제되고 이전 설정이 복원되었습니다.';

  @override
  String get trafficLiveTab => '실시간';

  @override
  String get trafficHistoryTab => '기록';

  @override
  String get trafficRecordingTitle => '트래픽 기록 수준';

  @override
  String get trafficTierLightTitle => '1단계 · 가벼운 일일 합계';

  @override
  String get trafficTierLightDesc => '배터리 부담 최소; 30일 예측에 사용';

  @override
  String get trafficTierDeepTitle => '2단계 · SQLite 상세 분석';

  @override
  String get trafficTierDeepDesc => '앱/도메인/노드별 proxy+direct 모두 기록';

  @override
  String get trafficSourceLiveHint => '현재 앱 실행 세션 기준';

  @override
  String get trafficSourceHistoryHint => '출처: SQLite (proxy + direct)';

  @override
  String get proxySettingsTitle => '프록시 설정';

  @override
  String get autoFailoverLockedLabel => '자동 전환 잠김';

  @override
  String get autoFailoverOnLabel => '자동 전환 켜짐';

  @override
  String get accessQuickExcludeBanks => '베트남 은행 앱 빠른 제외';

  @override
  String get quickControlTitle => '빠른 제어';

  @override
  String get quickControlDpiTitle => '네트워크·DPI';

  @override
  String get quickControlHotspotTitle => '핫스팟 VPN';

  @override
  String get quickControlHotspotLanTitle => '핫스팟·LAN';

  @override
  String get quickControlBankTitle => '은행 보호';

  @override
  String get quickControlDoctorTitle => '진단';

  @override
  String get modeExplainRule => '스마트 분기: 로컬 직접, 나머지 VPN';

  @override
  String get modeExplainGlobal => '모든 트래픽을 선택 노드로 전달';

  @override
  String get modeExplainDirect => 'VPN 없이 기본 회선으로 직접 연결';

  @override
  String get onboardingTitle => '3단계로 빠르게 시작';

  @override
  String get onboardingStep1Title => '1. 프로필 / 포털 / WARP 추가';

  @override
  String get onboardingStep2Title => '2. 4G 또는 표준 모드 선택';

  @override
  String get onboardingStep3Title => '3. 위의 연결 버튼을 탭하세요';

  @override
  String get trayAutoDecoySni => '자동 Decoy SNI';

  @override
  String get trayAllowLan => 'LAN 프록시';

  @override
  String get profileSubDetails => '요금제, 남은 기간 및 일일 한도';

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
  String get oomGuardRootTitle => 'Root Anti-LMK 보호';

  @override
  String get oomGuardRootDesc =>
      '화면이 켜진 동안 oom_score_adj를 -1000으로 유지해 VPN 코어 종료를 방지합니다 (변경 시에만 기록)';

  @override
  String get autoVpnStandbyOnWifi => 'Wi-Fi 무경로 대기 (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      '신뢰할 수 있는 Wi-Fi에서 VPN 서비스를 끄는 대신 기본 경로 없이 대기하고 셀룰러에서 즉시 복구합니다';

  @override
  String get proxyGroupHighTimeoutTip => '이 그룹의 시간 초과 비율이 높습니다 — 탭하여 다시 측정';

  @override
  String get certPinSha256 => 'TLS 인증서 고정 (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      '유효한 64자리 16진수 SHA-256 지문을 입력하세요 (콜론 및 sha256: 접두사 허용).';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return 'Fake-IP 대역 ($pool)과 겹칩니다.';
  }

  @override
  String get tetherModeSelectorTitle => '공유 모드 선택';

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
  String get tetherModeProxyTitle => 'LAN 프록시 공유 (Root/ADB 불필요)';

  @override
  String get tetherModeProxyDesc =>
      'Share HTTP/SOCKS5 proxy over normal Wi-Fi or Hotspot';

  @override
  String get tetherBadgeReady => '준비됨';

  @override
  String get tetherBadgeAlwaysReady => '항상 사용 가능';

  @override
  String get tetherBadgeActive => '공유 중';

  @override
  String get tetherBadgeNeedAdb => 'ADB / Shizuku 필요';

  @override
  String get tetherBadgeNeedRoot => 'Root (su) 권한 필요';

  @override
  String get tetherBadgeNeedAndroid11 => 'Android 11+ 필요';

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
  String get tetherGuideRootRequestBtn => 'Root 권한 확인 및 요청';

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
  String get tetherProxyConfigTitle => 'LAN 프록시 설정';

  @override
  String get tetherProxyHttpUrl => 'HTTP Proxy URL';

  @override
  String get tetherProxySocksUrl => 'SOCKS5 Proxy URL';

  @override
  String get tetherProxyAuthHint =>
      'Enable authentication so strangers on shared Wi-Fi cannot use your VPN';

  @override
  String get tetherConfigSectionTitle => '공유 설정';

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
  String get tetherToolsSubtitleWifiOn => 'Wi-Fi 핫스팟 활성 · 탭하여 관리';

  @override
  String get tetherProxyNeedsVpnBadge => '일시 중지 · VPN 꺼짐';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN이 꺼져 있습니다 — 포트 :$port을(를) 열려면 VPN을 시작하세요';
  }

  @override
  String get tetherProxyStartVpnNow => 'VPN을 시작하여 LAN 프록시 활성화';

  @override
  String get carrierDoctorPortsGeneralData =>
      '일반 4G/5G 데이터 활성 (TLS 443 및 HTTP 80 정상 — 별도 무과금 호스트 불필요)';

  @override
  String get configApplyFailedTip => '구성 변경 사항을 적용하지 못했습니다';

  @override
  String get tetherProxyHeroSection => 'LAN 프록시 공유 (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => '권한 및 연결 상태';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip =>
      '핫스팟 대기 모드가 켜졌습니다 — Android 빠른 설정에서 핫스팟을 켜면 자동으로 VPN이 공유됩니다';

  @override
  String get tetherWaitHotspotSharingTip => '활성 Wi-Fi 핫스팟에 VPN 터널을 연결했습니다';

  @override
  String get tetherWaitHotspotDisabledTip => '핫스팟 대기 모드가 꺼졌습니다';

  @override
  String get tetherWaitHotspotIdleDesc =>
      'Wi-Fi 핫스팟을 켜지 않고 대기 — 시스템 핫스팟을 켜면 자동으로 VPN을 연결합니다';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      '준비됨 · 빠른 설정에서 Wi-Fi 핫스팟을 켜면 자동으로 VPN이 공유됩니다';

  @override
  String get tetherWaitHotspotWaitingVpnDesc =>
      '대기 중 · VPN을 켜고 시스템 핫스팟을 활성화하여 공유하세요';

  @override
  String get tetherWaitHotspotNeedPermDesc => '권한 대기 중 — 시스템 권한을 열어 다시 활성화하세요';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      '은행 보호 중 일시 중지됨 · 디버깅 복원 시 대기 모드로 자동 복구됩니다 (Wi-Fi 자동 켜짐 없음)';

  @override
  String get tetherStartSystemHotspotNowTitle => '지금 Wi-Fi 핫스팟 켜기';

  @override
  String get tetherStartSystemHotspotNowDesc =>
      '시스템 Wi-Fi 핫스팟을 바로 켜고 VPN을 연결합니다';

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
      '기본 Android 핫스팟(Root/ADB 불필요)을 켜거나 같은 Wi-Fi에 연결하세요';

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
  String get tetherStatusWaitingLanIp => 'LAN 주소 대기 중';

  @override
  String get tetherBadgeNeedLocalNet => '로컬 네트워크 권한 필요';

  @override
  String get tetherReqLocalNetTitle => '로컬 네트워크 권한';

  @override
  String get tetherReqLocalNetMet => 'LAN / 핫스팟 기기 연결이 허용됨';

  @override
  String get tetherReqLocalNetUnmet =>
      'Android 17은 이 권한을 허용할 때까지 LAN 프록시 트래픽을 차단합니다';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      '로컬 네트워크 권한이 차단되었습니다. 앱 정보 -> 권한 -> 로컬 네트워크에서 허용하세요.';

  @override
  String get tetherProxyWaitIpGuideHint => '<핫스팟/Wi-Fi IP>';

  @override
  String get tetherWaitHotspotArmFailedTip =>
      '핫스팟 대기 모드를 활성화할 수 없습니다. 권한을 확인하고 다시 시도하세요.';

  @override
  String get tetherVpnNotReadyTip =>
      'VPN이 아직 시작 중이거나 대기 모드입니다. Proxy LAN을 켜기 전에 VPN 연결을 완료하세요.';

  @override
  String get adbPairedReconnectStatus => '페어링됨 · 다시 연결 준비됨';

  @override
  String get tetherGuideAdbPairedDesc =>
      'ADB가 페어링되어 있으며 핫스팟 공유를 켜면 자동으로 다시 연결됩니다.';

  @override
  String get aboutForkEdition => '베트남 포크';

  @override
  String get aboutPortalTitle => '공식 다운로드 포털';

  @override
  String get aboutReleasesTitle => '릴리스 및 변경 내역';

  @override
  String get aboutReportIssueTitle => '문제 신고 및 제안';

  @override
  String get aboutCopyDiagnostics => '진단 정보 복사';

  @override
  String get aboutSystemSection => '빌드 및 환경';

  @override
  String get aboutVersionBuild => '버전 및 빌드';

  @override
  String get aboutPlatformArch => '플랫폼 및 아키텍처';

  @override
  String get aboutCoreEngine => '코어 엔진';

  @override
  String get aboutReleaseVerify => '릴리스 무결성 검증';

  @override
  String get aboutOtaIntegrity => 'SHA-256 및 TLS 검증됨';

  @override
  String get aboutCoreConnected => '실행 중';

  @override
  String get aboutCoreConnecting => '시작 중';

  @override
  String get aboutCoreIdle => '대기';

  @override
  String get aboutCoreSeparate => '별도 프로세스';

  @override
  String get aboutCoreEmbedded => '내장 JNI';

  @override
  String get aboutInstallSetup => '설치 버전';

  @override
  String get aboutInstallPortable => '포터블';

  @override
  String get aboutInstallApk => 'Android APK';

  @override
  String get aboutInstallBundle => '앱 번들';

  @override
  String get aboutMaintainerRole => '포크 관리, Smart Hub 및 멀티 플랫폼 릴리스';

  @override
  String get aboutUpstreamRole => '원본 FlClash 프로젝트, Concord 코어 및 Prism UI';

  @override
  String get aboutTapToCopyHint => '탭하여 복사';

  @override
  String get aboutOpenDeveloperMode => '개발자 모드 열기';

  @override
  String get aboutFooterNote => 'GNU GPL-3.0 오픈소스 · 무료 및 광고 없음';

  @override
  String get aboutQuickPortal => '포털';

  @override
  String get aboutQuickChangelog => '변경 내역';

  @override
  String get aboutQuickCopy => '정보 복사';

  @override
  String get subQrTitle => '구독 QR 카드';

  @override
  String get subQrSubtitle => '구독 이름이 포함된 QR 카드 이미지 저장';

  @override
  String get subQrBadge => '구독 프로필';

  @override
  String get subQrThemeLight => '라이트';

  @override
  String get subQrThemeDark => '다크';

  @override
  String get subQrThemeAccent => '테마색';

  @override
  String get subQrShowHost => '호스트 표시';

  @override
  String get subQrShowPlan => '사용량 및 만료일 표시';

  @override
  String get subQrEmbedName => 'QR에 이름 포함';

  @override
  String get subQrEditName => '카드 이름 편집';

  @override
  String get subQrSaveImage => 'QR 이미지 저장';

  @override
  String get subQrSaveFile => '파일로 저장';

  @override
  String subQrSavedGallery(String location) {
    return '갤러리에 저장되었습니다 ($location)';
  }

  @override
  String get subQrSavedFile => 'QR 카드 이미지가 저장되었습니다';

  @override
  String get subQrSaveFailed => 'QR 이미지를 저장할 수 없습니다';

  @override
  String get subQrScanHint => 'FlClash 또는 Clash 앱으로 스캔하여 가져오기';

  @override
  String get subQrScanHintNamed => 'Clash URI · 구독 이름 포함';

  @override
  String get subQrTrafficLabel => '데이터';

  @override
  String get subQrExpireLabel => '만료일';

  @override
  String get subQrUnlimited => '무제한';

  @override
  String get subQrNameHint => '카드에 표시할 구독 이름';
}
