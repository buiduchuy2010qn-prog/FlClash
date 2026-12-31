// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get rule => 'Правило';

  @override
  String get rules => 'Правила';

  @override
  String get global => 'Глобальный';

  @override
  String get direct => 'Прямой';

  @override
  String get dashboard => 'Панель';

  @override
  String get proxies => 'Прокси';

  @override
  String get profile => 'Профиль';

  @override
  String get profiles => 'Профили';

  @override
  String get tools => 'Инструменты';

  @override
  String get logs => 'Логи';

  @override
  String get resources => 'Ресурсы';

  @override
  String get usageDay => 'День';

  @override
  String get usageWeek => 'Неделя';

  @override
  String get usageMonth => 'Месяц';

  @override
  String get usageToday => 'Сегодня';

  @override
  String get usageYesterday => 'Вчера';

  @override
  String get usageThisWeek => 'Эта неделя';

  @override
  String get usageLastWeek => 'Прошлая неделя';

  @override
  String get usageThisMonth => 'Этот месяц';

  @override
  String get usageLastMonth => 'Прошлый месяц';

  @override
  String get usagePrevious => 'Назад';

  @override
  String get usageNext => 'Вперёд';

  @override
  String get usageProxy => 'Прокси';

  @override
  String get usageApps => 'Приложения';

  @override
  String get usageDomains => 'Домены';

  @override
  String get usageNodes => 'Узлы';

  @override
  String usageAllDay(Object period) {
    return '$period, весь день';
  }

  @override
  String usageProxyShare(Object percent) {
    return 'Через прокси: $percent%';
  }

  @override
  String usageLargestShown(Object count) {
    return 'Показаны только $count с наибольшим расходом';
  }

  @override
  String get usageAllApps => 'Все приложения';

  @override
  String get usageAllDomains => 'Все домены';

  @override
  String get usageAllNodes => 'Все узлы';

  @override
  String get usageAppDetail => 'О приложении';

  @override
  String get usageDomainDetail => 'О домене';

  @override
  String get usageNodeDetail => 'Об узле';

  @override
  String get usageHosts => 'Имена хостов';

  @override
  String usageShare(Object percent) {
    return '$percent% от общего';
  }

  @override
  String get usageOff => 'Статистика трафика выключена';

  @override
  String get usageOffNotice => 'Новый трафик не записывается';

  @override
  String get usageOffDesc =>
      'Включите, чтобы учитывать трафик по приложениям, доменам и узлам. Данные хранятся только на этом устройстве.';

  @override
  String get usageNotRecording => 'Не записывается';

  @override
  String get usageNoTraffic => 'Трафика пока нет';

  @override
  String get usageTodayNarrow => 'Сег.';

  @override
  String get trafficUsage => 'Статистика трафика';

  @override
  String get networkSpeed => 'Скорость сети';

  @override
  String get outboundMode => 'Режим исходящего трафика';

  @override
  String get noProfileDirect => 'Без профиля, весь трафик напрямую';

  @override
  String get serviceStatus => 'Состояние сервисов';

  @override
  String get serviceRestricted => 'Доступ ограничен';

  @override
  String get serviceAvailable => 'Доступен';

  @override
  String get serviceUnavailable => 'Недоступен';

  @override
  String get serviceFailed => 'Ошибка проверки';

  @override
  String get serviceDisallowedIsp => 'Недопустимый провайдер';

  @override
  String get serviceBlocked => 'Заблокировано';

  @override
  String get serviceUnsupportedRegion => 'Регион не поддерживается';

  @override
  String get serviceOriginalsOnly => 'Только оригиналы';

  @override
  String get serviceComingSoon => 'Скоро появится';

  @override
  String get servicePending => 'Не проверено';

  @override
  String get serviceManage => 'Управление сервисами';

  @override
  String get serviceCheckAll => 'Проверить все';

  @override
  String get upload => 'Отдача';

  @override
  String get download => 'Загрузка';

  @override
  String get usedTraffic => 'Использованный трафик';

  @override
  String get totalTraffic => 'Общий трафик';

  @override
  String get expireTime => 'Срок действия';

  @override
  String get nullProfileDesc => 'Добавьте профиль, чтобы начать';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get defaultText => 'По умолчанию';

  @override
  String get more => 'Ещё';

  @override
  String get other => 'Другое';

  @override
  String get about => 'О программе';

  @override
  String get en => 'Английский';

  @override
  String get es => 'Испанский';

  @override
  String get fr => 'Французский';

  @override
  String get ja => 'Японский';

  @override
  String get ko => 'Корейский';

  @override
  String get ru => 'Русский';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => 'Упрощённый китайский';

  @override
  String get theme => 'Тема';

  @override
  String get extend => 'Расширение';

  @override
  String get runtimeConfig => 'Конфигурация выполнения';

  @override
  String get allowLan => 'Разрешить LAN';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN работает только в режиме администратора.';

  @override
  String get minimizeOnExit => 'Сворачивать при выходе';

  @override
  String get autoLaunch => 'Автозапуск';

  @override
  String get silentLaunch => 'Тихий запуск';

  @override
  String get autoRun => 'Автовключение';

  @override
  String get autoRunDesc =>
      'Автовключение запускает прокси при открытии приложения.';

  @override
  String get logcat => 'Захват логов';

  @override
  String get logcatDesc =>
      'При отключении захвата логов раздел логов скрывается.';

  @override
  String get autoCheckUpdate => 'Автопроверка обновлений';

  @override
  String get updateChannel => 'Канал обновлений';

  @override
  String get updateChannelStable => 'Стабильный';

  @override
  String get updateChannelPre => 'Предварительный';

  @override
  String get checkCertificate => 'Проверять TLS-сертификаты';

  @override
  String get checkCertificateDesc =>
      'Без проверки TLS-сертификатов подписки и резервные копии уязвимы для атаки «человек посередине».';

  @override
  String get accessControl => 'Контроль доступа';

  @override
  String get edit => 'Редактировать';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get update => 'Обновить';

  @override
  String get add => 'Добавить';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get seconds => 'секунд';

  @override
  String get qrcode => 'QR-код';

  @override
  String get qrcodeDesc => 'Сканируйте QR-код, чтобы получить профиль';

  @override
  String get url => 'URL';

  @override
  String get link => 'Ссылка';

  @override
  String get file => 'Файл';

  @override
  String get name => 'Название';

  @override
  String get profileNameNullValidationDesc => 'Введите название профиля';

  @override
  String get rename => 'Переименовать';

  @override
  String get profileUrlNullValidationDesc => 'Введите URL профиля';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Введите корректный URL профиля';

  @override
  String get autoUpdate => 'Автообновление';

  @override
  String get autoUpdateInterval => 'Интервал автообновления';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Введите интервал автообновления';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Введите корректный интервал';

  @override
  String get themeMode => 'Режим темы';

  @override
  String get themeColor => 'Цвет темы';

  @override
  String get preview => 'Предпросмотр';

  @override
  String get auto => 'Авто';

  @override
  String get light => 'Светлая';

  @override
  String get dark => 'Тёмная';

  @override
  String get importFromLink => 'Импорт по ссылке';

  @override
  String get sendFromPhone => 'Отправить с телефона';

  @override
  String get sendFromPhoneTip =>
      'Отсканируйте код камерой телефона и вставьте ссылку на открывшейся странице. Оба устройства должны быть в одной сети.';

  @override
  String get sendFromPhoneNoNetwork =>
      'Это устройство не подключено к локальной сети';

  @override
  String get sendFromPhonePermissionDenied =>
      'Чтобы получить ссылку с телефона, FlClash нужно разрешение «Устройства поблизости» для доступа к локальной сети. Включите его в настройках приложения.';

  @override
  String get sendFromPhonePageTitle => 'Отправить ссылку в FlClash';

  @override
  String get sendFromPhonePageHint => 'Ссылка на подписку или ссылка на прокси';

  @override
  String get send => 'Отправить';

  @override
  String get sendFromPhonePageSent =>
      'Отправлено. Подтвердите импорт на другом устройстве.';

  @override
  String get sendFromPhoneConfirmTitle => 'Импортировать ссылку с телефона?';

  @override
  String get shareQrcodeTip =>
      'Отсканируйте в FlClash на другом устройстве, чтобы импортировать этот профиль.';

  @override
  String get qrcodeTooLongTip =>
      'Ссылка слишком длинная для QR-кода. Используйте «Копировать ссылку».';

  @override
  String get submit => 'Отправить';

  @override
  String createProfileFromUrlTip(Object url) {
    return 'Создать профиль по ссылке $url?';
  }

  @override
  String get create => 'Создать';

  @override
  String get pleaseUploadValidQrcode => 'Загрузите корректный QR-код';

  @override
  String get blacklistMode => 'Режим чёрного списка';

  @override
  String get whitelistMode => 'Режим белого списка';

  @override
  String get selectAll => 'Выбрать всё';

  @override
  String get cancelSelectAll => 'Снять выделение';

  @override
  String get appAccessControl => 'Контроль доступа приложений';

  @override
  String get accessControlAllowDesc =>
      'Через VPN проходят только выбранные приложения';

  @override
  String get accessControlNotAllowDesc =>
      'Выбранные приложения исключаются из VPN';

  @override
  String get accessControlDisabledDesc =>
      'Контроль доступа приложений отключён';

  @override
  String accessControlSelectedCount(num count) {
    return 'Выбрано: $count';
  }

  @override
  String get port => 'Порт';

  @override
  String get logLevel => 'Уровень логов';

  @override
  String get show => 'Показать';

  @override
  String get exit => 'Выход';

  @override
  String get systemProxy => 'Системный прокси';

  @override
  String get safeMode => 'Безопасный режим';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (Безопасный режим)';
  }

  @override
  String get project => 'Проект';

  @override
  String get core => 'Ядро';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => 'Анимация вкладок';

  @override
  String get desc =>
      'Многоплатформенный прокси-клиент на основе ядра Concord: простой и удобный, с открытым исходным кодом и без рекламы.';

  @override
  String get startVpn => 'Запуск VPN…';

  @override
  String get stopVpn => 'Остановка VPN…';

  @override
  String get compatible => 'Режим совместимости';

  @override
  String get notSelectedTip => 'Текущую группу прокси нельзя выбрать';

  @override
  String get changeProxyFailedTip =>
      'Не удалось переключить прокси; восстановлен предыдущий выбор';

  @override
  String get databaseWriteFailedTip =>
      'Не удалось сохранить изменение; оно отменено';

  @override
  String get tip => 'Подсказка';

  @override
  String get account => 'Аккаунт';

  @override
  String get backup => 'Резервное копирование';

  @override
  String get backupSuccess => 'Резервная копия создана';

  @override
  String get noInfo => 'Нет информации';

  @override
  String get pleaseBindWebDAV => 'Привяжите WebDAV';

  @override
  String get bind => 'Привязать';

  @override
  String get connectivity => 'Подключение: ';

  @override
  String get webDAVConfiguration => 'Настройка WebDAV';

  @override
  String get address => 'Адрес';

  @override
  String get addressTip => 'Введите корректный адрес WebDAV';

  @override
  String get password => 'Пароль';

  @override
  String get authentication => 'Аутентификация';

  @override
  String get authenticationSystemProxyDesc =>
      'Пока включена аутентификация, системный прокси не применяется.';

  @override
  String get checkUpdate => 'Проверить обновления';

  @override
  String get discoverNewVersion => 'Доступна новая версия';

  @override
  String get checkUpdateError => 'У вас уже последняя версия';

  @override
  String get goDownload => 'Скачать';

  @override
  String get unknown => 'Неизвестно';

  @override
  String get country => 'Регион';

  @override
  String get search => 'Поиск';

  @override
  String get allowBypass => 'Разрешить приложениям обходить VPN';

  @override
  String get externalController => 'Внешний контроллер';

  @override
  String get externalControllerDesc => 'Внешний контроллер слушает порт 9090.';

  @override
  String get externalControllerSecret => 'Секрет внешнего контроллера';

  @override
  String get externalControllerCors => 'Разрешить кросс-доменный доступ';

  @override
  String get externalControllerCorsDesc =>
      'Веб-панели смогут подключаться с других сайтов.';

  @override
  String get ipv6Desc => 'Трафик IPv6 принимается, только когда IPv6 включён.';

  @override
  String get app => 'Приложение';

  @override
  String get general => 'Общие';

  @override
  String get startupAndBackground => 'Запуск и фоновая работа';

  @override
  String get logsAndDiagnostics => 'Логи и диагностика';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => 'Единая задержка';

  @override
  String get tcpConcurrent => 'Параллельный TCP';

  @override
  String get requests => 'Запросы';

  @override
  String get recentRequests => 'Последние запросы';

  @override
  String get alwaysFindProcess => 'Всегда искать процесс';

  @override
  String get init => 'Инициализация';

  @override
  String get infiniteTime => 'Бессрочно';

  @override
  String get connections => 'Соединения';

  @override
  String get liveConnections => 'Активные соединения';

  @override
  String get speed => 'Скорость';

  @override
  String get closeActiveConnections => 'Закрыть все активные соединения';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Закрыть $count активного соединения?',
      many: 'Закрыть $count активных соединений?',
      few: 'Закрыть $count активных соединения?',
      one: 'Закрыть $count активное соединение?',
    );
    return '$_temp0 Приложения переподключатся сами, но текущие загрузки и звонки могут прерваться.';
  }

  @override
  String get connectionsAll => 'Все';

  @override
  String get connectionsActive => 'Активные';

  @override
  String get connectionsFailed => 'Сбои';

  @override
  String get connectionsDecrypted => 'Расшифрованные';

  @override
  String get connectionRuleGlobal => 'Глобальный режим';

  @override
  String get connectionRuleNone => 'Без правила';

  @override
  String get failureRefused => 'Отклонено';

  @override
  String get failureUnreachable => 'Недоступно';

  @override
  String get failureDns => 'Ошибка DNS';

  @override
  String get dnsNoSuchDomain => 'Домен не существует';

  @override
  String get dnsServerFailure => 'Сбой вышестоящего сервера';

  @override
  String get dnsRefused => 'Вышестоящий сервер отклонил запрос';

  @override
  String get dnsTimedOut => 'Время запроса истекло';

  @override
  String get dnsBlockedByRule => 'Заблокировано правилом';

  @override
  String get failureHandshake => 'Ошибка рукопожатия';

  @override
  String get failureOther => 'Другая ошибка';

  @override
  String get connectionClosed => 'Закрыто';

  @override
  String get timeline => 'Хронология';

  @override
  String get connectionInfo => 'Сведения';

  @override
  String get decryption => 'Расшифровка';

  @override
  String connectionRuleIndex(Object number) {
    return '№ $number';
  }

  @override
  String get handshake => 'Рукопожатие';

  @override
  String get now => 'Сейчас';

  @override
  String get mitmCertificateRefused => 'Клиент отклонил сертификат';

  @override
  String get connectionEndLocal => 'Закрыто локально';

  @override
  String get connectionEndRemote => 'Закрыто удалённой стороной';

  @override
  String get connectionEndFinished => 'Завершено';

  @override
  String get connectionEndReset => 'Сброшено';

  @override
  String get connectionEndCore => 'Закрыто ядром';

  @override
  String get fakeIpMapping => 'Сопоставление fake-ip';

  @override
  String get dnsFromHosts => 'Из hosts';

  @override
  String get condition => 'Условие';

  @override
  String get addCondition => 'Добавить условие';

  @override
  String get conditionField => 'Поле';

  @override
  String get conditionContains => 'Содержит';

  @override
  String get conditionEquals => 'Равно';

  @override
  String get conditionTip =>
      'Условия по одному полю объединяются через «или», по разным полям — через «и». Поиск понимает ту же запись, например host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'Не содержит';

  @override
  String get conditionNotEquals => 'Не равно';

  @override
  String get editCondition => 'Изменить условие';

  @override
  String conditionValuesIn(String field) {
    return '$field в списке';
  }

  @override
  String conditionShows(String count) {
    return 'Останется соединений: $count';
  }

  @override
  String get conditionRows => 'В строке — любое, строки — все';

  @override
  String get clearAll => 'Очистить всё';

  @override
  String get conditionOr => 'или';

  @override
  String get selectConnection => 'Выберите соединение';

  @override
  String get selectConnectionHint =>
      'Здесь появятся его хронология, HTTP-запросы и сведения о соединении';

  @override
  String get selectDnsQuery => 'Выберите DNS-запрос';

  @override
  String get selectDnsQueryHint =>
      'Здесь появятся ответы, вышестоящий сервер и связанные соединения';

  @override
  String get relatedConnections => 'Связанные соединения';

  @override
  String get upstream => 'Вышестоящий сервер';

  @override
  String get dnsQueryFields => 'Запрос';

  @override
  String dnsQueryAskedBy(String initiator) {
    return 'Запросил: $initiator';
  }

  @override
  String get dnsConditionTip =>
      'Условия по одному полю объединяются через «или», по разным полям — через «и».';

  @override
  String dnsConditionValuesIn(String field) {
    return '$field в списке';
  }

  @override
  String dnsConditionShows(String count) {
    return 'Останется запросов: $count';
  }

  @override
  String get connectionPath => 'Маршрут';

  @override
  String get processPath => 'Путь процесса';

  @override
  String get proxyNode => 'Узел';

  @override
  String get closingTime => 'Время закрытия';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Только это приложение';

  @override
  String get onlyThisDomain => 'Только этот домен';

  @override
  String get hideThisHost => 'Скрыть этот хост';

  @override
  String get copySummary => 'Копировать сводку';

  @override
  String get copyDomain => 'Копировать домен';

  @override
  String get copyAnswers => 'Копировать ответы';

  @override
  String get viewHttp => 'Показать HTTP';

  @override
  String get inbound => 'Входящие';

  @override
  String get intranetIP => 'Внутренний IP';

  @override
  String get view => 'Просмотр';

  @override
  String get cut => 'Вырезать';

  @override
  String get copy => 'Копировать';

  @override
  String get clipboardWriteFailed =>
      'Не удалось скопировать в буфер обмена. Возможно, выделение слишком велико';

  @override
  String get paste => 'Вставить';

  @override
  String get testUrl => 'URL для теста';

  @override
  String get delayTestTimeout => 'Тайм-аут теста задержки';

  @override
  String get sync => 'Синхронизация';

  @override
  String get exclude => 'Скрыть из недавних задач';

  @override
  String get compact => 'Компактный';

  @override
  String get tab => 'Вкладки';

  @override
  String get list => 'Список';

  @override
  String get delay => 'Задержка';

  @override
  String get style => 'Стиль';

  @override
  String get size => 'Размер';

  @override
  String get sort => 'Сортировка';

  @override
  String get columns => 'Столбцы';

  @override
  String get proxyGroup => 'Группа прокси';

  @override
  String get go => 'Перейти';

  @override
  String get externalLink => 'Внешняя ссылка';

  @override
  String get otherContributors => 'Другие участники';

  @override
  String get appIconDesign => 'Дизайн значка приложения';

  @override
  String get autoCloseConnections => 'Автозакрытие соединений';

  @override
  String get onlyStatisticsProxy => 'Учитывать только трафик прокси';

  @override
  String get showNotificationStopAction => 'Кнопка остановки в уведомлении';

  @override
  String get pureBlackMode => 'Чисто чёрный режим';

  @override
  String get sidebar => 'Боковая панель';

  @override
  String get backgroundBlur => 'Размытие фона';

  @override
  String get liquidGlass => 'Жидкое стекло';

  @override
  String get keepAliveIntervalDesc => 'Интервал TCP keep-alive';

  @override
  String get entries => ' записей';

  @override
  String get local => 'Локально';

  @override
  String get remote => 'Удалённо';

  @override
  String get mode => 'Режим';

  @override
  String get time => 'Время';

  @override
  String get source => 'Источник';

  @override
  String get action => 'Действие';

  @override
  String get intelligentSelected => 'Умный выбор';

  @override
  String get clipboardImport => 'Импорт из буфера обмена';

  @override
  String get clipboardNoPackageNames =>
      'В буфере обмена нет допустимых имён пакетов';

  @override
  String get clipboardExport => 'Экспорт в буфер обмена';

  @override
  String get layout => 'Макет';

  @override
  String get tight => 'Плотный';

  @override
  String get standard => 'Стандартный';

  @override
  String get ultra => 'Максимум';

  @override
  String get loose => 'Свободный';

  @override
  String get profilesSort => 'Сортировка профилей';

  @override
  String get start => 'Старт';

  @override
  String get runTime => 'Время работы';

  @override
  String get stop => 'Стоп';

  @override
  String get key => 'Ключ';

  @override
  String get value => 'Значение';

  @override
  String get options => 'Опции';

  @override
  String get enabled => 'Включено';

  @override
  String get disabled => 'Выключено';

  @override
  String get loopback => 'Снятие ограничения loopback для UWP';

  @override
  String get providers => 'Внешние ресурсы';

  @override
  String get proxyProviders => 'Провайдеры прокси';

  @override
  String get ruleProviders => 'Провайдеры правил';

  @override
  String get providerUrlTip => 'Поддерживаются только удалённые ресурсы';

  @override
  String get ruleSetEmptyTip => 'В наборе правил нет пригодных записей';

  @override
  String get ruleSetMixedTip =>
      'Набор правил смешивает домены и диапазоны IP, поэтому его тип не определить';

  @override
  String get ruleSetInvalidTip => 'Не удаётся прочитать этот файл mrs';

  @override
  String get subscriptionInfo => 'Информация о подписке';

  @override
  String get server => 'Сервер';

  @override
  String get ntpInterval => 'Интервал синхронизации (минуты)';

  @override
  String get dialerProxy => 'Прокси для подключения';

  @override
  String get writeToSystem => 'Записывать в систему';

  @override
  String get writeToSystemDesc =>
      '«Записывать в систему» не действует на Android.';

  @override
  String get sniffer => 'Сниффер';

  @override
  String get overrideDestination => 'Подменять адрес назначения';

  @override
  String get forceDnsMapping => 'Принудительно для DNS-сопоставлений';

  @override
  String get parsePureIp => 'Разбирать чистые IP';

  @override
  String get forceDomain => 'Принудительные домены';

  @override
  String get forceDomainDesc =>
      'Принудительные домены тоже анализируются; остальные соединения с доменом не затрагиваются.';

  @override
  String get skipDomain => 'Пропускаемые домены';

  @override
  String get skipSrcAddress => 'Пропускаемые адреса источника';

  @override
  String get skipDstAddress => 'Пропускаемые адреса назначения';

  @override
  String get sniffProtocols => 'Протоколы';

  @override
  String get ports => 'Порты';

  @override
  String get overrideEntries => 'Переопределяемые параметры';

  @override
  String get addOverrideEntry => 'Добавить параметр';

  @override
  String get dnsOverrideDesc =>
      'Добавленные параметры заменяют DNS профилей из URL и файлов.';

  @override
  String get settingEntries => 'параметры';

  @override
  String get addSettingEntry => 'Добавить параметр';

  @override
  String get profileSettingsDesc =>
      'Действует только для этого профиля; не добавленные параметры используют значения по умолчанию.';

  @override
  String get healthCheck => 'Проверка состояния';

  @override
  String get discardChanges => 'Отменить изменения?';

  @override
  String get quickEdit => 'Быстрое редактирование';

  @override
  String get status => 'Статус';

  @override
  String get statusDesc => 'При отключённом DNS используется системный DNS.';

  @override
  String get respectRules => 'Соблюдать правила';

  @override
  String get respectRulesDesc =>
      'Для «Соблюдать правила» нужен Proxy Server Nameserver.';

  @override
  String get dnsMode => 'Режим DNS';

  @override
  String get fakeipRange => 'Диапазон Fake-IP';

  @override
  String get fakeipFilter => 'Фильтр Fake-IP';

  @override
  String get useHosts => 'Использовать hosts';

  @override
  String get useSystemHosts => 'Использовать системный hosts';

  @override
  String get fallbackFilter => 'Фильтр fallback';

  @override
  String get domain => 'Домен';

  @override
  String get listenRoutingMark => 'Метка маршрутизации';

  @override
  String get listenRoutingMarkDesc =>
      'Метка маршрутизации действует только в Linux.';

  @override
  String get ipv6Timeout => 'Тайм-аут IPv6 (мс)';

  @override
  String get cacheAlgorithm => 'Алгоритм кэша';

  @override
  String get cacheMaxSize => 'Размер кэша';

  @override
  String get fakeipRange6 => 'Диапазон Fake-IP (IPv6)';

  @override
  String get fakeipFilterMode => 'Режим фильтра Fake-IP';

  @override
  String get fakeipTtl => 'TTL Fake-IP';

  @override
  String get reset => 'Сброс';

  @override
  String get actionView => 'Показать/Скрыть';

  @override
  String get actionStart => 'Старт/Стоп';

  @override
  String get actionMode => 'Переключить режим';

  @override
  String get actionProxy => 'Системный прокси';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Режим правил';

  @override
  String get actionGlobalMode => 'Глобальный режим';

  @override
  String get actionDirectMode => 'Прямой режим';

  @override
  String get actionDelayTest => 'Проверить все задержки';

  @override
  String get actionUpdateProfiles => 'Обновить профили';

  @override
  String get disclaimer => 'Отказ от ответственности';

  @override
  String get disclaimerDesc =>
      'Перед использованием FlClash («Программа») внимательно прочитайте это заявление и убедитесь, что понимаете его. Нажимая «Согласен», вы подтверждаете, что прочитали и поняли изложенное ниже. Если не хотите продолжать, нажмите «Выход».';

  @override
  String get disclaimerSoftwareTitle => 'Характер программы';

  @override
  String get disclaimerSoftwareContent =>
      'Программа — это клиент сетевого прокси с открытым исходным кодом на основе ядра Concord. Она предоставляет только локальные инструменты: управление конфигурациями, маршрутизацию по правилам и пересылку трафика.';

  @override
  String get disclaimerNoServiceStatement =>
      'Сама Программа не предоставляет прокси-серверы, узлы, подписки или услуги доступа к сети и не состоит в партнёрских, агентских или гарантийных отношениях с поставщиками таких услуг.';

  @override
  String get disclaimerUsageTitle => 'Об использовании';

  @override
  String get disclaimerUsageContent =>
      'Любая коммерческая деятельность с использованием Программы, включая платное распространение, продажу в комплекте или использование в составе коммерческого сервиса, не связана с разработчиками Программы, которые её не одобряют, не поддерживают и не гарантируют.\n\nВы сами отвечаете за соблюдение законов страны или региона, где находитесь, и несёте последствия любого незаконного использования Программы.';

  @override
  String get disclaimerResponsibilityTitle => 'Ваша ответственность';

  @override
  String get disclaimerResponsibilityContent =>
      'Вы самостоятельно убеждаетесь, что использование Программы законно в вашей стране или регионе, и единолично несёте юридическую ответственность за все действия с ней и их последствия.\n\nПодписки, узлы и конфигурации, которые вы импортируете, выбираете вы сами. Законность их источника, безопасность содержимого и надёжность сервиса — вопрос между вами и их поставщиками.';

  @override
  String get disclaimerThirdPartyTitle => 'Сторонний контент';

  @override
  String get disclaimerThirdPartyContent =>
      'Ссылки на подписки, файлы конфигурации, наборы правил, скрипты, внешние ресурсы и внешние ссылки предоставляются третьими лицами. Разработчики не могут проверять и не проверяют их законность, точность, безопасность и доступность и не дают на них никаких гарантий.\n\nУтечка данных, финансовые потери, блокировка аккаунта или иной ущерб, вызванные сторонним контентом, урегулируются между вами и третьим лицом; разработчики не несут за это никакой ответственности.';

  @override
  String get disclaimerWarrantyTitle => 'Отсутствие гарантий';

  @override
  String get disclaimerWarrantyContent =>
      'Программа предоставляется «как есть» и «по мере доступности», без каких-либо явных или подразумеваемых гарантий, включая, помимо прочего, гарантии товарной пригодности, пригодности для определённой цели, ненарушения прав, бесперебойной работы, отсутствия ошибок и уязвимостей.\n\nРазработчики не гарантируют, что Программа будет соответствовать вашим потребностям или работать без сбоев и ошибок.';

  @override
  String get disclaimerLiabilityTitle => 'Ограничение ответственности';

  @override
  String get disclaimerLiabilityContent =>
      'В максимальной степени, допустимой применимым законодательством, ни разработчики, ни участники проекта не несут ответственности за любой прямой, косвенный, случайный, особый, штрафной или последующий ущерб, возникший в результате использования или невозможности использования Программы, включая, помимо прочего, потерю данных, повреждение устройства, сбои сети, прерывание деятельности, упущенную выгоду или связанные с этим правовые споры, даже если они были предупреждены о возможности такого ущерба.';

  @override
  String get disclaimerPrivacyTitle => 'Сбор данных и конфиденциальность';

  @override
  String get disclaimerPrivacyContent =>
      'Программа не собирает и не отправляет адреса ваших подписок, сведения об узлах, содержимое конфигураций, посещённые сайты, записи о подключениях, содержимое трафика и журналы. Эти данные хранятся только на вашем устройстве, и у разработчиков нет к ним доступа.\n\nПрограмма обращается к сети только при использовании соответствующих функций, например загружает указанный вами адрес подписки при обновлении профиля или обращается к GitHub при проверке обновлений.\n\nПрограмма не содержит никаких сервисов статистики или отчётов о сбоях ни на одной платформе.';

  @override
  String get disclaimerLicenseTitle => 'Лицензия с открытым исходным кодом';

  @override
  String get disclaimerLicenseContent =>
      'Программа распространяется с открытым исходным кодом по лицензии GPL-3.0. По этой лицензии вы можете запускать, изучать, изменять и распространять её; распространяя Программу или её изменённую версию, вы должны также предоставить исходный код по GPL-3.0 и сохранить исходные уведомления об авторских правах.\n\nСторонние компоненты Программы, включая ядро Concord, распространяются по своим лицензиям. Исходные авторы не отвечают за проблемы версий, изменённых или распространяемых другими.';

  @override
  String get disclaimerChangesTitle => 'Изменения заявления';

  @override
  String get disclaimerChangesContent =>
      'Это заявление может меняться в следующих версиях; к каждой версии относится заявление, поставляемое с ней.';

  @override
  String get disclaimerAcceptTitle => 'Связь с открытой лицензией';

  @override
  String get disclaimerAcceptContent =>
      'Это заявление описывает характер, риски и ответственность при использовании Программы. Оно не является дополнительным условием к GPL-3.0 и не ограничивает никаких прав, которые даёт вам эта лицензия, включая право запускать, копировать, изменять и распространять Программу. При расхождении действует GPL-3.0.';

  @override
  String get disclaimerRestateTitle => 'Повторите заявление';

  @override
  String get disclaimerRestateTip =>
      'Чтобы подтвердить, что вы ознакомились с ним, полностью введите следующее заявление в поле ниже:';

  @override
  String get disclaimerRestateHint => 'Введите заявление выше';

  @override
  String get disclaimerRestateMismatch => 'Не совпадает с текстом заявления';

  @override
  String get disclaimerAcknowledgeTitle => 'Подтвердите заявление';

  @override
  String get disclaimerAcknowledgeTip =>
      'Чтобы подтвердить, что вы ознакомились с ним, прочитайте следующее заявление и отметьте пункт ниже:';

  @override
  String get disclaimerAcknowledgeLabel =>
      'Я прочитал(а) и понимаю это заявление';

  @override
  String get agree => 'Согласен';

  @override
  String get hotkeyManagement => 'Горячие клавиши';

  @override
  String get hotkeyDesc =>
      'Глобальные горячие клавиши работают, даже когда окно скрыто. Нажмите на действие, чтобы записать сочетание клавиш.';

  @override
  String get hotkeyNotSet => 'Не задано';

  @override
  String get pressKeyboard => 'Нажмите сочетание клавиш';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Добавьте хотя бы одну из клавиш: $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Уже используется для «$action». При сохранении будет перенесено сюда.';
  }

  @override
  String get hotkeyUnavailable =>
      'Не зарегистрировано: сочетание может быть занято другим приложением';

  @override
  String get remove => 'Убрать';

  @override
  String get noNetwork => 'Нет сети';

  @override
  String get exportLogs => 'Экспорт логов';

  @override
  String get exportSuccess => 'Экспорт выполнен';

  @override
  String get iconStyle => 'Стиль значков';

  @override
  String get iconStyleFilled => 'С подложкой';

  @override
  String get iconStylePlain => 'Без подложки';

  @override
  String get iconStyleHidden => 'Скрыто';

  @override
  String get filter => 'Фильтр';

  @override
  String get hideTimeoutProxies => 'Скрывать прокси с таймаутом';

  @override
  String get network => 'Сеть';

  @override
  String get bypassDomain => 'Исключённые домены';

  @override
  String get pacMode => 'Режим PAC';

  @override
  String get pacScript => 'Скрипт PAC';

  @override
  String get bypassDomainDesc =>
      'Исключённые домены действуют только при включённом системном прокси.';

  @override
  String get bypassLocalWindowsOnly => 'Только Windows: имена хостов без точки';

  @override
  String get resetTip => 'Вы уверены, что хотите выполнить сброс?';

  @override
  String get icon => 'Значок';

  @override
  String get noData => 'Нет данных';

  @override
  String get fontFamily => 'Шрифт';

  @override
  String get installedFonts => 'Установленные шрифты';

  @override
  String get toggle => 'Переключить';

  @override
  String get system => 'Система';

  @override
  String get routeAddress => 'Адреса маршрутов';

  @override
  String get interfaceNameMode => 'Исходящий интерфейс';

  @override
  String get interfaceNameModeClear => 'Очистить';

  @override
  String get interfaceNameModeFollow => 'Как в конфигурации';

  @override
  String get interfaceNameModeCustom => 'Вручную';

  @override
  String get interfaceName => 'Имя интерфейса';

  @override
  String get copyEnvVar => 'Копировать переменные окружения';

  @override
  String get memoryInfo => 'Память';

  @override
  String get total => 'Всего';

  @override
  String get releaseMemory => 'Освободить память';

  @override
  String get memoryCoreHeapInuse => 'Используемая куча';

  @override
  String get memoryCoreHeapIdle => 'Свободная куча';

  @override
  String get memoryCoreStack => 'Стеки горутин';

  @override
  String get memoryCoreRuntime => 'Накладные расходы среды';

  @override
  String get memoryCoreNotRunning => 'Ядро не запущено';

  @override
  String get memoryAppResident => 'Резидентная память';

  @override
  String get memoryAppShared => 'Приложение и общая';

  @override
  String get memoryEstimateDesc =>
      'Оценка по резидентной памяти процессов; может отличаться от данных системы.';

  @override
  String get memoryEstimateSharedDesc =>
      'Ядро работает в процессе приложения. Его доля оценивается по статистике среды выполнения, остальное относится к приложению и общей памяти.';

  @override
  String get memoryReleased => 'Память освобождена';

  @override
  String memoryReleasedSize(Object size) {
    return 'Освобождено $size';
  }

  @override
  String get releaseMemoryFailed => 'Не удалось освободить память';

  @override
  String get dialog => 'Диалог';

  @override
  String get cancel => 'Отмена';

  @override
  String get fileIsUpdate => 'Файл изменён. Сохранить изменения?';

  @override
  String get profileHasUpdate => 'Профиль изменён. Отключить автообновление?';

  @override
  String get hasCacheChange => 'Кэшировать изменения?';

  @override
  String get copySuccess => 'Скопировано';

  @override
  String get copyLink => 'Копировать ссылку';

  @override
  String get exportFile => 'Экспорт файла';

  @override
  String get cacheCorrupt => 'Кэш повреждён. Очистить его?';

  @override
  String get detectionTip => 'Использует сторонний API; только для справки';

  @override
  String get listen => 'Прослушивание';

  @override
  String get undo => 'Отменить';

  @override
  String get redo => 'Повторить';

  @override
  String get lineWrap => 'Перенос строк';

  @override
  String get none => 'Нет';

  @override
  String get advancedConfig => 'Расширенная конфигурация';

  @override
  String get addRule => 'Добавить правило';

  @override
  String get content => 'Содержимое';

  @override
  String get ruleTarget => 'Цель правила';

  @override
  String get exitDefault => 'По умолчанию';

  @override
  String get customExit => 'Свой выход';

  @override
  String get inputExitName => 'Введите название выхода';

  @override
  String get scriptFailed => 'Не удалось выполнить скрипт';

  @override
  String get noResolve => 'Не разрешать IP';

  @override
  String get saveChanges => 'Сохранить изменения?';

  @override
  String get applyNow => 'Применить сейчас';

  @override
  String get applied => 'Применено';

  @override
  String get cannotSave => 'Не удалось сохранить';

  @override
  String get navigationBarStyle => 'Нижняя панель';

  @override
  String get floating => 'Плавающая';

  @override
  String get docked => 'Закреплённая';

  @override
  String get slide => 'Сдвиг';

  @override
  String get fade => 'Растворение';

  @override
  String get pureBlack => 'Чисто чёрный';

  @override
  String get customColor => 'Свой цвет';

  @override
  String get colorStyle => 'Стиль палитры';

  @override
  String get grid => 'Сетка';

  @override
  String get spectrum => 'Спектр';

  @override
  String get sliders => 'Ползунки';

  @override
  String get hue => 'Оттенок';

  @override
  String get saturation => 'Насыщенность';

  @override
  String get brightness => 'Яркость';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Монохром';

  @override
  String get vividStyle => 'Яркий';

  @override
  String get tintedStyle => 'Тонированный';

  @override
  String get softStyle => 'Мягкий';

  @override
  String get developerMode => 'Режим разработчика';

  @override
  String get developerModeEnableTip => 'Режим разработчика включён.';

  @override
  String get messageTest => 'Тест сообщения';

  @override
  String get messageTestTip => 'Это сообщение.';

  @override
  String get crashTest => 'Тест сбоя';

  @override
  String get crashDetected => 'Обнаружен сбой';

  @override
  String crashDetectedTip(Object name) {
    return 'Приложение два раза подряд не смогло завершить запуск. Чтобы разорвать цикл, профиль $name снят с выбора, а автоматическая настройка пропущена. Вы можете выбрать его снова в любой момент.';
  }

  @override
  String get launchInterrupted => 'Запуск не завершён';

  @override
  String get launchInterruptedTip =>
      'В прошлый раз приложение неожиданно завершилось во время запуска. Автоматическая настройка для этого запуска пропущена; вы можете запустить её вручную.';

  @override
  String get clearData => 'Очистить данные';

  @override
  String get textScale => 'Масштаб текста';

  @override
  String get textScalePreview => 'Так будет выглядеть текст в приложении';

  @override
  String get followSystem => 'Как в системе';

  @override
  String get internet => 'Интернет';

  @override
  String get systemApp => 'Системные приложения';

  @override
  String get noNetworkApp => 'Приложения без сети';

  @override
  String get restoreStrategy => 'Стратегия восстановления';

  @override
  String get restoreStrategyOverride => 'Перезапись';

  @override
  String get restoreStrategyCompatible => 'Совместимость';

  @override
  String get logsTest => 'Тест логов';

  @override
  String emptyTip(Object label) {
    return 'Поле «$label» не может быть пустым';
  }

  @override
  String urlTip(Object label) {
    return 'Значение «$label» должно быть URL';
  }

  @override
  String get invalidLinkTip =>
      'Это не ссылка на подписку и не ссылка на прокси';

  @override
  String numberTip(Object label) {
    return 'Значение «$label» должно быть числом';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return 'Значение «$label» должно быть от $min до $max';
  }

  @override
  String get interval => 'Интервал';

  @override
  String existsTip(Object label) {
    return '«$label» уже существует';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '«$label» — не более $max символов';
  }

  @override
  String get singleImport => 'По одному';

  @override
  String get batchImport => 'Массовый импорт';

  @override
  String get batchUrlInputTip => 'По одному URL на строку';

  @override
  String get batchLinkInputTip => 'По одной ссылке на строку';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return 'Будет добавлено: $count, пропущено (уже есть): $skipped';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Строка $line: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '«$label» — только одно значение';
  }

  @override
  String deleteTip(Object label) {
    return 'Вы уверены, что хотите удалить «$label»?';
  }

  @override
  String deleteMultipTip(Object label) {
    return 'Вы уверены, что хотите удалить выбранные элементы ($label)?';
  }

  @override
  String nullTip(Object label) {
    return 'Пока нет: $label';
  }

  @override
  String get script => 'Скрипт';

  @override
  String get color => 'Цвет';

  @override
  String get unnamed => 'Без названия';

  @override
  String get pleaseEnterScriptName => 'Введите название скрипта';

  @override
  String get mixedPort => 'Смешанный порт';

  @override
  String get socksPort => 'Порт SOCKS';

  @override
  String get redirPort => 'Порт Redir';

  @override
  String get tproxyPort => 'Порт TProxy';

  @override
  String portTip(Object label) {
    return 'Значение «$label» должно быть от 1024 до 49151';
  }

  @override
  String get portConflictTip => 'Введите другой порт';

  @override
  String get import => 'Импорт';

  @override
  String get importFile => 'Импорт из файла';

  @override
  String get importUrl => 'Импорт по URL';

  @override
  String get startFromScratch => 'С нуля';

  @override
  String details(Object label) {
    return 'Сведения: $label';
  }

  @override
  String get creationTime => 'Время создания';

  @override
  String get process => 'Процесс';

  @override
  String get host => 'Хост';

  @override
  String get destination => 'Назначение';

  @override
  String get destinationGeoIP => 'GeoIP назначения';

  @override
  String get destinationIPASN => 'ASN IP назначения';

  @override
  String get specialProxy => 'Специальный прокси';

  @override
  String get specialRules => 'Специальные правила';

  @override
  String get remoteDestination => 'Удалённое назначение';

  @override
  String get networkType => 'Тип сети';

  @override
  String get proxyChains => 'Цепочка прокси';

  @override
  String get log => 'Лог';

  @override
  String get connection => 'Соединение';

  @override
  String get request => 'Запрос';

  @override
  String get connected => 'Подключено';

  @override
  String get disconnected => 'Отключено';

  @override
  String get connecting => 'Подключение…';

  @override
  String get dnsHijacking => 'Перехват DNS';

  @override
  String get coreStatus => 'Статус ядра';

  @override
  String get appendSystemDns => 'Добавлять системный DNS';

  @override
  String get editRule => 'Редактировать правило';

  @override
  String get addedRules => 'Добавленные правила';

  @override
  String get addedRulesAfterScript =>
      'Добавляются после выполнения скрипта, перед правилами профиля';

  @override
  String get controlGlobalAddedRules =>
      'Управление глобальными добавленными правилами';

  @override
  String get quickActions => 'Быстрые действия';

  @override
  String get rulePresetBlockQuic => 'Блокировать QUIC';

  @override
  String get rulePresetBlockStun => 'Блокировать STUN';

  @override
  String get rulePresetBlockDot => 'Блокировать DNS over TLS';

  @override
  String get rulePresetBlockLoopback => 'Защита от петли прокси';

  @override
  String get rulePresetSystemServicesDirect => 'Apple и Microsoft напрямую';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent напрямую';

  @override
  String get rulePresetLanDirect => 'Локальная сеть напрямую';

  @override
  String get extendScript => 'Скрипт расширения';

  @override
  String get goToConfigureScript => 'Перейти к настройке скрипта';

  @override
  String get goToConfigureAddedRules =>
      'Перейти к настройке добавленных правил';

  @override
  String get editGlobalRules => 'Редактировать глобальные правила';

  @override
  String get confirmForceCrashCore =>
      'Вы уверены, что хотите принудительно завершить ядро со сбоем?';

  @override
  String get confirmClearAllData =>
      'Вы уверены, что хотите удалить все данные?';

  @override
  String get loading => 'Загрузка…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count года назад',
      many: '$count лет назад',
      few: '$count года назад',
      one: '$count год назад',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count месяца назад',
      many: '$count месяцев назад',
      few: '$count месяца назад',
      one: '$count месяц назад',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня назад',
      many: '$count дней назад',
      few: '$count дня назад',
      one: '$count день назад',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count часа назад',
      many: '$count часов назад',
      few: '$count часа назад',
      one: '$count час назад',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты назад',
      many: '$count минут назад',
      few: '$count минуты назад',
      one: '$count минуту назад',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Только что';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count г. назад',
      many: '$count л. назад',
      few: '$count г. назад',
      one: '$count г. назад',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    return '$count мес. назад';
  }

  @override
  String daysAgoShort(num count) {
    return '$count дн. назад';
  }

  @override
  String hoursAgoShort(num count) {
    return '$count ч назад';
  }

  @override
  String minutesAgoShort(num count) {
    return '$count мин назад';
  }

  @override
  String get noLongerRemind => 'Больше не напоминать';

  @override
  String get turnOn => 'Включить';

  @override
  String get turnOff => 'Выключить';

  @override
  String get vpnConfigChangeDetected =>
      'Настройки VPN изменены. Нажмите, чтобы перезапустить';

  @override
  String get restart => 'Перезапустить';

  @override
  String get speedStatistics => 'Статистика скорости';

  @override
  String get resetPageChangesTip =>
      'На этой странице есть изменения. Вы уверены, что хотите выполнить сброс?';

  @override
  String get customProfile => 'Пользовательский';

  @override
  String get customResources => 'Пользовательские';

  @override
  String get unknownNetworkError => 'Неизвестная сетевая ошибка';

  @override
  String get backupFromNewerVersion =>
      'Резервная копия создана более новой версией приложения. Обновите приложение перед восстановлением';

  @override
  String get networkTimeoutError =>
      'Время ожидания запроса истекло. Проверьте сеть или прокси и повторите попытку';

  @override
  String get networkHostLookupError =>
      'Не удалось определить адрес сервера. Проверьте правильность URL и работу DNS';

  @override
  String get monochromeIcon => 'Монохромный значок';

  @override
  String get networkConnectionError =>
      'Не удалось подключиться к серверу. Проверьте подключение к сети или настройки прокси';

  @override
  String get networkTlsError =>
      'Не удалось установить защищённое соединение. Сертификат сервера может быть недействителен, или соединение перехватывается';

  @override
  String get networkCancelledError => 'Запрос отменён';

  @override
  String networkAccessDeniedError(Object code) {
    return 'Сервер запретил доступ (HTTP $code). Возможно, ссылка устарела или учётные данные неверны';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'По этому адресу ничего не найдено (HTTP $code). Проверьте правильность URL';
  }

  @override
  String get networkRateLimitedError =>
      'Слишком много запросов (HTTP 429). Подождите немного и повторите попытку';

  @override
  String networkServerError(Object code) {
    return 'На сервере произошла ошибка (HTTP $code). Повторите попытку позже';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'Сервер отклонил запрос (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Сетевой запрос не выполнен: $detail';
  }

  @override
  String get invalidBackupFile => 'Недопустимый файл резервной копии';

  @override
  String backupTooManyFiles(Object count) {
    return 'Резервная копия превышает лимит в $count файлов';
  }

  @override
  String backupTooLarge(Object size) {
    return 'Размер распакованной резервной копии превышает лимит $size МБ';
  }

  @override
  String get pruneCache => 'Очистить кэш';

  @override
  String get backupAndRestore => 'Резервное копирование и восстановление';

  @override
  String get restore => 'Восстановить';

  @override
  String get restoreSuccess => 'Восстановление выполнено';

  @override
  String get restoreOnlyConfig => 'Восстановить только профили';

  @override
  String get restoreAllData => 'Восстановить все данные';

  @override
  String get addProfile => 'Добавить профиль';

  @override
  String get delayTest => 'Тест задержки';

  @override
  String get proxyGroupEmpty => 'Группа прокси пуста';

  @override
  String get confirmExitWindow =>
      'Вы уверены, что хотите закрыть текущее окно?';

  @override
  String get optional => 'Необязательно';

  @override
  String get maxFailedTimes => 'Макс. число неудач';

  @override
  String get testInterval => 'Интервал тестирования';

  @override
  String get excludeFilter => 'Фильтр исключения';

  @override
  String get expectedStatus => 'Ожидаемый статус';

  @override
  String get strategy => 'Стратегия';

  @override
  String get tolerance => 'Допуск';

  @override
  String get inputProxyGroupName => 'Введите название группы прокси';

  @override
  String get helperCorruptTip =>
      'Служба Helper недоступна, поэтому TUN-режим включить нельзя. Переустановите FlClash.';

  @override
  String get helperInsecureDirTip =>
      'Каталог, в который копируется Helper (FlClashHelperService в Program Files), доступен для изменения другим учётным записям, поэтому службу Helper нельзя зарегистрировать. Проверьте права доступа к этому каталогу и повторите попытку.';

  @override
  String get tunAuthorizationFailed =>
      'Не удалось авторизовать TUN, в этом запуске он не используется.';

  @override
  String get sudoPasswordTitle => 'Введите пароль для sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows отказалась запускать FlClashCore.exe (ошибка $code). Политики контроля приложений, такие как Smart App Control или AppLocker, блокируют неподписанные программы; разрешите FlClash в этой политике или отключите её и повторите попытку.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Smart App Control в Windows заблокировал неподписанный FlClashCore.exe. Откройте Безопасность Windows → Управление приложениями и браузером → Параметры Smart App Control, выберите «Выкл.» и снова запустите FlClash. Повторно включить Smart App Control без переустановки Windows нельзя.';

  @override
  String get hideFromList => 'Скрыть из списка';

  @override
  String get testWhenUsed => 'Тестировать при использовании';

  @override
  String get disableUDP => 'Отключить UDP';

  @override
  String get confirmDeleteProxyGroup =>
      'Вы уверены, что хотите удалить эту группу прокси?';

  @override
  String get ruleEmpty => 'Правило пусто';

  @override
  String get inputRuleContent => 'Введите содержимое правила';

  @override
  String get ruleSet => 'Набор правил';

  @override
  String get selectRuleSet => 'Выберите набор правил';

  @override
  String get splitStrategy => 'Стратегия распределения';

  @override
  String get selectSplitStrategy => 'Выберите стратегию распределения';

  @override
  String get noResolveHostname => 'Не разрешать имя хоста';

  @override
  String get matchSourceIp => 'Сопоставлять IP источника';

  @override
  String get basicInfo => 'Основная информация';

  @override
  String get additionalParameters => 'Дополнительные параметры';

  @override
  String get proxyType => 'Тип прокси';

  @override
  String get basicStrategy => 'Базовые политики';

  @override
  String get editProxy => 'Редактировать прокси';

  @override
  String get addNodes => 'Добавить узлы';

  @override
  String get addProxyGroup => 'Добавить группу прокси';

  @override
  String get editProxyGroup => 'Редактировать группу прокси';

  @override
  String get iconUrl => 'URL значка';

  @override
  String get iconRecords => 'История значков';

  @override
  String get custom => 'Вручную';

  @override
  String get ruleActionDomainDesc => 'Сопоставить полный домен';

  @override
  String get ruleActionDomainSuffixDesc => 'Сопоставить суффикс домена';

  @override
  String get ruleActionDomainKeywordDesc =>
      'Сопоставить ключевое слово в домене';

  @override
  String get ruleActionDomainRegexDesc =>
      'Сопоставить по регулярному выражению домена';

  @override
  String get ruleActionDomainWildcardDesc =>
      'Сопоставление по маске; поддерживаются только * и ?';

  @override
  String get ruleActionGeositeDesc => 'Сопоставить домены из Geosite';

  @override
  String get ruleActionIpCidrDesc => 'Сопоставить диапазон IP-адресов';

  @override
  String get ruleActionIpCidr6Desc =>
      'Сопоставить диапазон IP-адресов; IP-CIDR6 — просто псевдоним';

  @override
  String get ruleActionIpSuffixDesc => 'Сопоставить диапазон суффиксов IP';

  @override
  String get ruleActionIpAsnDesc => 'Сопоставить ASN, которой принадлежит IP';

  @override
  String get ruleActionGeoipDesc => 'Сопоставить код страны IP-адреса';

  @override
  String get ruleActionSrcGeoipDesc => 'Сопоставить код страны IP источника';

  @override
  String get ruleActionSrcIpAsnDesc => 'Сопоставить ASN IP источника';

  @override
  String get ruleActionSrcIpCidrDesc =>
      'Сопоставить диапазон IP-адресов источника';

  @override
  String get ruleActionSrcIpSuffixDesc =>
      'Сопоставить диапазон суффиксов IP источника';

  @override
  String get ruleActionDstPortDesc => 'Сопоставить диапазон портов назначения';

  @override
  String get ruleActionSrcPortDesc => 'Сопоставить диапазон портов источника';

  @override
  String get ruleActionInPortDesc => 'Сопоставить входящий порт';

  @override
  String get ruleActionInTypeDesc => 'Сопоставить тип входящего подключения';

  @override
  String get ruleActionInUserDesc =>
      'Сопоставить имя пользователя входящего подключения; несколько имён разделяются /';

  @override
  String get ruleActionInNameDesc => 'Сопоставить имя входящего подключения';

  @override
  String get ruleActionRematchNameDesc =>
      'Сопоставить имя повторного сопоставления; несколько имён разделяются /';

  @override
  String get ruleActionProcessPathDesc =>
      'Сопоставить по полному пути процесса';

  @override
  String get ruleActionProcessPathRegexDesc =>
      'Сопоставить по регулярному выражению пути процесса';

  @override
  String get ruleActionProcessPathWildcardDesc =>
      'Сопоставить по маске пути процесса; поддерживаются только * и ?';

  @override
  String get ruleActionProcessNameDesc =>
      'Сопоставить по имени процесса; на Android соответствует имени пакета';

  @override
  String get ruleActionProcessNameRegexDesc =>
      'Сопоставить по регулярному выражению имени процесса; на Android соответствует имени пакета';

  @override
  String get ruleActionProcessNameWildcardDesc =>
      'Сопоставить по маске имени процесса; поддерживаются только * и ?';

  @override
  String get ruleActionUidDesc => 'Сопоставить Linux USER ID';

  @override
  String get ruleActionNetworkDesc => 'Сопоставить TCP или UDP';

  @override
  String get ruleActionDscpDesc =>
      'Сопоставить метку DSCP (только для входящих tproxy UDP)';

  @override
  String get ruleActionRuleSetDesc =>
      'Ссылка на набор правил; требуется настроить rule-providers';

  @override
  String get ruleActionAndDesc => 'Логическое правило AND';

  @override
  String get ruleActionOrDesc => 'Логическое правило OR';

  @override
  String get ruleActionNotDesc => 'Логическое правило NOT';

  @override
  String get ruleActionSubRuleDesc =>
      'Переход к подправилу; обратите внимание на скобки';

  @override
  String get ruleActionMatchDesc =>
      'Сопоставляет все запросы, условия не нужны';

  @override
  String get contentNotEmpty => 'Содержимое не может быть пустым';

  @override
  String get splitStrategyNotEmpty =>
      'Стратегия распределения не может быть пустой';

  @override
  String get timeout => 'Тайм-аут';

  @override
  String get delayFailed => 'Сбой';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule — недопустимый SUB_RULE';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target — недопустимая политика';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName — недопустимый провайдер прокси';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet — недопустимый набор правил';
  }

  @override
  String get invalidNetworkContent => 'Поддерживаются только tcp и udp';

  @override
  String get invalidRangeContent =>
      'Введите числа или диапазоны, например 80 или 8000-9000, через /';

  @override
  String get invalidDscpContent => 'Метка DSCP не может превышать 63';

  @override
  String get invalidCidrContent =>
      'Введите диапазон IP в формате CIDR, например 192.168.0.0/16';

  @override
  String get invalidPortRangeContent =>
      'Введите порт или диапазон, например 443 или 8000-9000';

  @override
  String get invalidHostContent => 'Введите домен или IP-адрес';

  @override
  String get invalidListenContent =>
      'Введите адрес и порт, например 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName — недопустимый прокси';
  }

  @override
  String get locationPermissionRequired => 'Требуется разрешение на геолокацию';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Откройте Системные настройки > Конфиденциальность и безопасность\n2. Выберите Службы геолокации\n3. Найдите и отметьте $appName в списке\n\nПосле настройки вернитесь в приложение и продолжайте работу. Спасибо за сотрудничество.';
  }

  @override
  String get prerequisites => 'Предварительные условия';

  @override
  String get ignoreBatteryOptimization => 'Игнорировать оптимизацию батареи';

  @override
  String get locationPermission => 'Разрешение на геолокацию';

  @override
  String get locationPermissionDesc =>
      'По требованию системы для получения имени сети Wi-Fi необходимо разрешение на геолокацию. На Android выберите «Разрешить всегда», иначе имя сети Wi-Fi нельзя получить, пока приложение в фоне.';

  @override
  String get excludeSsids => 'Исключённые SSID';

  @override
  String get excludeSsidsDesc =>
      'При подключении к Wi-Fi с исключённым SSID состояние работы приложения переключается автоматически.';

  @override
  String get ssidsEmpty => 'Список SSID пуст';

  @override
  String get onDemand => 'По условию';

  @override
  String get locationPermissionDeniedMessage =>
      'Разрешение на геолокацию отклонено, поэтому невозможно получить имя текущей сети Wi-Fi. Включите разрешение на геолокацию вручную в системных настройках.';

  @override
  String get addSsid => 'Добавить SSID';

  @override
  String get editSsid => 'Изменить SSID';

  @override
  String get authorized => 'Разрешено';

  @override
  String get tapToAuthorize => 'Нажмите, чтобы разрешить';

  @override
  String get suspended => 'Приостановлено…';

  @override
  String get resourceUpdateInterval => 'Интервал автообновления';

  @override
  String get resourceUpdateIntervalTip =>
      'Интервал автообновления должен быть больше 0';

  @override
  String get hours => 'часов';

  @override
  String get minutes => 'минут';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name: уже последняя версия';
  }

  @override
  String geoUpdated(Object name) {
    return '$name: обновлено';
  }

  @override
  String secondsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count секунды',
      many: '$count секунд',
      few: '$count секунды',
      one: '$count секунда',
    );
    return '$_temp0';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label прокси',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label правила',
      many: '$label правил',
      few: '$label правила',
      one: '$label правило',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label группы прокси',
      many: '$label групп прокси',
      few: '$label группы прокси',
      one: '$label группа прокси',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => 'Важные изменения';

  @override
  String get changelogFeatures => 'Новые функции';

  @override
  String get changelogFixes => 'Исправления';

  @override
  String get changelogPerformance => 'Производительность';

  @override
  String get changelogReverts => 'Откаты';

  @override
  String get close => 'Закрыть';

  @override
  String get back => 'Назад';

  @override
  String get minimize => 'Свернуть';

  @override
  String get maximize => 'Развернуть';

  @override
  String get unmaximize => 'Свернуть в окно';

  @override
  String get pinWindow => 'Закрепить поверх всех окон';

  @override
  String get unpinWindow => 'Открепить окно';

  @override
  String get exitFullScreen => 'Выйти из полноэкранного режима';

  @override
  String get torch => 'Фонарик';

  @override
  String get pickFromAlbum => 'Выбрать из галереи';

  @override
  String get scrollToSelected => 'Прокрутить к выбранному';

  @override
  String viewAllInApp(Object count) {
    return 'Показать все в приложении (всего $count)';
  }

  @override
  String get showMore => 'Развернуть';

  @override
  String get showLess => 'Свернуть';

  @override
  String get previousMatch => 'Предыдущее совпадение';

  @override
  String get nextMatch => 'Следующее совпадение';

  @override
  String get clearSearch => 'Очистить поиск';

  @override
  String get noSearchResults => 'Ничего не найдено';

  @override
  String get noActiveConnections => 'Нет активных соединений';

  @override
  String get noFailedConnections => 'Нет соединений со сбоем';

  @override
  String get noFailedDnsQueries => 'Нет DNS-запросов со сбоем';

  @override
  String get noCachedDnsQueries => 'Нет DNS-запросов, отвеченных из кэша';

  @override
  String get noFailedHttpRequests => 'Нет HTTP-запросов со сбоем';

  @override
  String get noRewrittenHttpRequests => 'Нет изменённых HTTP-запросов';

  @override
  String get showPassword => 'Показать пароль';

  @override
  String get hidePassword => 'Скрыть пароль';

  @override
  String get authorize => 'Разрешить';

  @override
  String get installedAppsPermissionRequired =>
      'Требуется разрешение на список приложений';

  @override
  String get installedAppsPermissionDesc =>
      'Эта система не выдаёт список установленных приложений без разрешения. Предоставьте его, чтобы настроить прокси для отдельных приложений.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'Разрешение на список приложений отклонено, поэтому установленные приложения недоступны. Предоставьте его вручную в системных настройках.';

  @override
  String get outboundIp => 'Исходящий IP';

  @override
  String get ipAddress => 'IP-адрес';

  @override
  String get ipQualityGood => 'Хороший';

  @override
  String get ipQualityNormal => 'Обычный';

  @override
  String get ipQualityRisky => 'Рискованный';

  @override
  String get ipType => 'Тип';

  @override
  String get ipTypeResidential => 'Домашний';

  @override
  String get ipTypeMobile => 'Мобильная сеть';

  @override
  String get ipTypeBusiness => 'Бизнес';

  @override
  String get ipTypeHosting => 'Дата-центр';

  @override
  String get ipFlagProxy => 'Прокси';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Злоупотребления';

  @override
  String get ipOrganization => 'Организация';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => 'Источники';

  @override
  String get ipQualityFailed => 'Не удалось определить тип IP';

  @override
  String get ipQualityRetry => 'Проверить снова';

  @override
  String get ipSourceNoType => 'Тип не определён';

  @override
  String get ipSourceRateLimited => 'Лимит запросов';

  @override
  String get ipSourceIpMismatch => 'Другой исходящий IP';

  @override
  String get ipScore => 'Чистота';

  @override
  String get ipScoreBreakdown => 'Расчёт оценки';

  @override
  String get ipScoreClear => 'Нет записей';

  @override
  String ipScoreHits(Object hits, Object total) {
    return 'Источники: $hits/$total';
  }

  @override
  String get ipScoreUnavailable => 'Нет оценки';

  @override
  String get ipScoreNoDeductions => 'Без вычетов';

  @override
  String get hideIp => 'Скрыть IP';

  @override
  String get editorUnavailable => 'Редактор недоступен';

  @override
  String get replace => 'Заменить';

  @override
  String get replaceAll => 'Заменить все';

  @override
  String get cameraPermissionRequired => 'Требуется доступ к камере';

  @override
  String get cameraPermissionDesc =>
      'Разрешите доступ к камере в системных настройках, чтобы сканировать QR-коды, или выберите изображение QR-кода из галереи.';

  @override
  String get cameraUnavailable => 'Камера недоступна';

  @override
  String get retry => 'Повторить';

  @override
  String get invalidProfileQrcode =>
      'Этот QR-код не содержит ссылку на профиль';

  @override
  String get dnsQueries => 'DNS-запросы';

  @override
  String get recordType => 'Тип записи';

  @override
  String get answers => 'Ответы';

  @override
  String get responseCode => 'Код ответа';

  @override
  String get error => 'Ошибка';

  @override
  String get initiator => 'Инициатор';

  @override
  String get cache => 'Кэш';

  @override
  String get yes => 'Да';

  @override
  String get no => 'Нет';

  @override
  String get nonTextProviderFile =>
      'Этот внешний ресурс не является текстовым файлом';

  @override
  String get addCustomProxy => 'Добавить прокси';

  @override
  String get definitionNotMap =>
      'Конфигурация должна быть YAML-словарём с полями name и type';

  @override
  String get ruleTextInvalid =>
      'Правило должно начинаться с поддерживаемого типа, например DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      'Правила должны быть YAML-списком, по одному правилу в элементе, например - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => 'Не удалось прочитать прокси из ссылок';

  @override
  String shareLinkUnreadable(Object link) {
    return 'Не удалось прочитать прокси из $link';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name и другие ($count прокси)';
  }

  @override
  String get singleShareLinkOnly =>
      'Здесь укажите одну ссылку, несколько можно задать в быстром редактировании списка';

  @override
  String get username => 'Имя пользователя';

  @override
  String get emptyFallback => 'Резерв для пустой группы';

  @override
  String get defaultSelected => 'Выбор по умолчанию';

  @override
  String get hashByInUser => 'Хешировать по пользователю входящего подключения';

  @override
  String get appProxiesEmpty => 'Нет локальных прокси';

  @override
  String get nodes => 'Узлы';

  @override
  String get localProxies => 'Локальные прокси';

  @override
  String get customIssueEmptyName => 'Имя не задано';

  @override
  String customIssueReservedName(Object name) {
    return '$name — встроенное имя политики, его нельзя использовать';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return 'Имя $name уже занято другим прокси или группой прокси';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return 'Ядро не может разобрать этот прокси: $message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return 'Эти прокси или политики не существуют: $names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return 'Эти провайдеры прокси не существуют: $names';
  }

  @override
  String get customIssueNoProxySource =>
      'Не выбраны ни прокси, ни провайдеры прокси, поэтому ядро отклонит эту группу';

  @override
  String customIssueGroupLoop(Object path) {
    return 'Группы прокси ссылаются друг на друга по кругу: $path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return 'Резервом для пустой группы может быть только прокси, а $name не существует или является группой прокси';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name: недопустимое регулярное выражение: $message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return 'Прокси для подключения $name не существует';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy подключается через $target, а $target снова ведёт к $proxy, поэтому подключение зацикливается';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return 'Подключение через $name ведёт обратно к прокси, который его использует, поэтому соединение остановлено';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return 'Скрипт $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return 'Проблем: $count, применение профиля может завершиться ошибкой';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '«$label» всё ещё используется профилями: $profiles. После удаления они будут работать неправильно. Вы уверены, что хотите удалить его?';
  }

  @override
  String proxyGroupInUse(Object label) {
    return 'На «$label» всё ещё ссылаются правила, группы прокси, прокси для подключения, DNS или NTP этого профиля, и после удаления эти ссылки перестанут работать. Вы уверены, что хотите удалить её?';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return 'Будут удалены прокси: $removed. Строка с изменённым именем считается новым прокси, а пользовательские профили, ссылающиеся на удалённые, пометят их как отсутствующие. Применить?';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return 'Будут удалены прокси: $removed. Будут добавлены: $added. Строка с изменённым именем считается новым прокси, а пользовательские профили, ссылающиеся на удалённые, пометят их как отсутствующие. Применить?';
  }

  @override
  String get fontSize => 'Размер';

  @override
  String get large => 'Крупный';

  @override
  String get extraLarge => 'Очень крупный';

  @override
  String get switchProfile => 'Сменить профиль';

  @override
  String get lastUpdated => 'Последнее обновление';

  @override
  String get filters => 'Фильтры';

  @override
  String get label => 'Метка';

  @override
  String get regex => 'Регулярное выражение';

  @override
  String get matchCase => 'Учитывать регистр';

  @override
  String get iconSets => 'Наборы значков';

  @override
  String get invalidIconSet => 'Это не набор значков';

  @override
  String get recommendedIcons => 'Рекомендуемые';

  @override
  String get localImage => 'Локальное изображение';

  @override
  String get iconSetsEmptyTip =>
      'Наборов значков пока нет. Добавьте их в разделе «Ресурсы пользовательских профилей → Наборы значков»';

  @override
  String get outbound => 'Исходящие';

  @override
  String get strictRoute => 'Строгая маршрутизация';

  @override
  String get congestionController => 'Управление перегрузкой TCP';

  @override
  String get routeExcludeAddress => 'Исключённые адреса маршрутов';

  @override
  String get keepAliveIdle => 'Простой TCP keep-alive';

  @override
  String get disableKeepAlive => 'Отключить TCP keep-alive';

  @override
  String get routingMark => 'Метка маршрутизации';

  @override
  String get strictRouteDesc =>
      'При выключенном IPv6 строгая маршрутизация блокирует IPv6-соединения этого устройства.';

  @override
  String get initFailed => 'Не удалось запустить';

  @override
  String get initFailedTip =>
      'При запуске FlClash произошла ошибка, и работа не может быть продолжена. Скопируйте подробности, чтобы сообщить о проблеме. Если ошибка повторяется, очистка данных обычно позволяет снова запустить приложение.';

  @override
  String get errorDetails => 'Подробности ошибки';

  @override
  String get stackTrace => 'Трассировка стека';

  @override
  String get clearDataAndExitTip =>
      'Все профили, настройки и локальные данные будут удалены, после чего приложение закроется. Откройте его снова, чтобы начать заново.';

  @override
  String clearDataFailed(Object detail) {
    return 'Не удалось очистить данные: $detail';
  }

  @override
  String get bypassPrivateRoute => 'Обходить частные адреса';

  @override
  String get disableIcmpForwarding => 'Отключить пересылку ICMP';

  @override
  String get disableIcmpForwardingDesc =>
      'При отключённой пересылке ICMP ping больше не показывает реальную задержку.';

  @override
  String get excludeInterface => 'Исключённые интерфейсы';

  @override
  String get includeInterface => 'Включённые интерфейсы';

  @override
  String get includeInterfaceDesc =>
      'После этого исключённые интерфейсы больше не действуют.';

  @override
  String get includeUid => 'Включённые ID пользователей';

  @override
  String get excludeUid => 'Исключённые ID пользователей';

  @override
  String get excludeSrcPort => 'Исключённые исходные порты';

  @override
  String get excludeDstPort => 'Исключённые порты назначения';

  @override
  String get udpTimeout => 'Тайм-аут UDP';

  @override
  String get udpTimeoutDesc => 'Тайм-аут UDP задаётся в секундах.';

  @override
  String get dnsHijackDesc =>
      'Без этого параметра TUN перехватывает все DNS-запросы на порт 53 (any:53).';

  @override
  String get tunOverrideDesc =>
      'Добавленные параметры переопределяют все профили; собственные параметры пользовательского профиля важнее.';

  @override
  String get generalOverrideDesc =>
      'Добавленные параметры заменяют настройки всех профилей.';

  @override
  String get profileTunSettingsDesc =>
      'Только для этого профиля; важнее переопределений TUN в настройках сети.';

  @override
  String settingsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count настройки',
      many: '$count настроек',
      few: '$count настройки',
      one: '$count настройка',
    );
    return '$_temp0';
  }

  @override
  String sectionsInEffect(Object count) {
    return 'Действуют: $count';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count элемента',
      many: '$count элементов',
      few: '$count элемента',
      one: '$count элемент',
    );
    return '$_temp0';
  }

  @override
  String get additionalPrefix => 'Префикс имени';

  @override
  String get additionalSuffix => 'Суффикс имени';

  @override
  String get skipCertVerify => 'Пропускать проверку сертификата';

  @override
  String get ipVersion => 'Версия IP';

  @override
  String get addFilters => 'Добавить фильтры';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return 'Ошибок: $count. Нажмите, чтобы посмотреть';
  }

  @override
  String get importConfigInvalid =>
      'Этот файл не является конфигурацией, которую можно импортировать';

  @override
  String get importConfigReplaceTip =>
      'Импорт заменит текущие группы прокси, правила и настройки этого профиля';

  @override
  String get networkName => 'Имя сети';

  @override
  String get networkSecret => 'Секрет сети';

  @override
  String get peers => 'Пиры';

  @override
  String get virtualIpv4 => 'Виртуальный IPv4';

  @override
  String get hostname => 'Имя хоста';

  @override
  String get exitNodes => 'Выходные узлы';

  @override
  String get cipher => 'Шифр';

  @override
  String get protocol => 'Протокол';

  @override
  String get protocolParam => 'Параметр протокола';

  @override
  String get obfs => 'Обфускация';

  @override
  String get obfsParam => 'Параметр обфускации';

  @override
  String get obfsPassword => 'Пароль обфускации';

  @override
  String get obfsMode => 'Режим обфускации';

  @override
  String get obfsHost => 'Хост обфускации';

  @override
  String get plugin => 'Плагин';

  @override
  String get pluginMode => 'Режим плагина';

  @override
  String get pluginHost => 'Хост плагина';

  @override
  String get pluginPath => 'Путь плагина';

  @override
  String get pluginUsername => 'Имя пользователя плагина';

  @override
  String get pluginPassword => 'Пароль плагина';

  @override
  String get pluginCipher => 'Шифр плагина';

  @override
  String get privateKey => 'Закрытый ключ';

  @override
  String get publicKey => 'Открытый ключ';

  @override
  String get privateKeyPassphrase => 'Пароль закрытого ключа';

  @override
  String get preSharedKey => 'Общий ключ';

  @override
  String get secretKey => 'Ключ';

  @override
  String get transport => 'Транспорт';

  @override
  String get uploadBandwidth => 'Скорость отдачи';

  @override
  String get downloadBandwidth => 'Скорость загрузки';

  @override
  String get protocolVersion => 'Версия протокола';

  @override
  String get portHopping => 'Перескок портов';

  @override
  String get hopInterval => 'Интервал перескока';

  @override
  String get congestionControl => 'Управление перегрузкой';

  @override
  String get udpRelayMode => 'Режим ретрансляции UDP';

  @override
  String get allowedIps => 'Разрешённые IP';

  @override
  String get remoteDnsResolve => 'Удалённое разрешение DNS';

  @override
  String get clientFingerprint => 'Отпечаток клиента';

  @override
  String get requestHeaders => 'Заголовки запроса';

  @override
  String transportHeaders(Object transport) {
    return 'Заголовки $transport';
  }

  @override
  String get required => 'Обязательно';

  @override
  String get ageSecretKey => 'Секретный ключ age';

  @override
  String get ageEncryptedProfile => 'Зашифрованный профиль';

  @override
  String get ageSecretKeyRequiredTip =>
      'Профиль зашифрован с помощью age, для расшифровки нужен секретный ключ age';

  @override
  String get currentOutboundDesc => 'Содержит кнопку запуска, удалить нельзя';

  @override
  String get running => 'Работает';

  @override
  String get root => 'Root';

  @override
  String get notRunning => 'Не запущено';

  @override
  String trafficPeak(Object value) {
    return 'Пик $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Всего $value';
  }

  @override
  String get ipTypeUnknown => 'Тип неизвестен';

  @override
  String get tapIconToRetry => 'Нажмите на значок, чтобы повторить';

  @override
  String get networkTakeover => 'Перехват трафика';

  @override
  String portValue(Object port) {
    return 'Порт $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    return 'Проблем: $count';
  }

  @override
  String get serviceAllAvailable => 'Все доступны';

  @override
  String get serviceShownOnDashboard => 'Показан на панели';

  @override
  String groupTimeoutCount(Object count) {
    return 'Тайм-аут: $count';
  }

  @override
  String get groupCountUnit => 'групп';

  @override
  String groupCount(num count) {
    return 'Групп: $count';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Группы появятся здесь после запуска ядра';

  @override
  String get usedShort => 'использовано';

  @override
  String profileUpdatedAt(Object time) {
    return 'Обновлено $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    return 'Истекает $date, осталось дней: $days';
  }

  @override
  String profileDaysLeft(num days) {
    return 'Осталось дней: $days';
  }

  @override
  String get target => 'Цель';

  @override
  String get outboundExit => 'Выход';

  @override
  String get duration => 'Длительность';

  @override
  String get traffic => 'Трафик';

  @override
  String get initiatorShort => 'Источник';

  @override
  String get result => 'Результат';

  @override
  String get elapsed => 'Время';

  @override
  String get connectionStats => 'Статистика подключений';

  @override
  String get connectionStatsDesc => 'Подключения, запросы и DNS-запросы';

  @override
  String get memoryInfoDesc => 'Память приложения и ядра';

  @override
  String get done => 'Готово';

  @override
  String get dashboardAddableSection => 'Можно добавить';

  @override
  String get statusCardSettings => 'Настройки карточки статуса';

  @override
  String get statusExitAddress => 'Проверка выходного IP';

  @override
  String get statusExitAddressDesc =>
      'Если выключено, карточка показывает время работы, профиль и режим исходящего трафика';

  @override
  String get statusStyleClassic => 'Классический';

  @override
  String get statusStyleBloom => 'Цветение';

  @override
  String dashboardReplaceCard(Object name) {
    return 'Заменить «$name»';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правила SUB-RULE',
      many:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правил SUB-RULE',
      few:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правила SUB-RULE',
      one:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правило SUB-RULE',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => 'Автоматическое включение';

  @override
  String get allReferencedProxies => 'Все используемые прокси';

  @override
  String get allReferencedProxyProviders =>
      'Все используемые провайдеры прокси';

  @override
  String get clearDnsCache => 'Очистить кэш DNS';

  @override
  String get dnsCacheCleared => 'Кэш DNS очищен';

  @override
  String get clearDnsCacheFailed => 'Не удалось очистить кэш DNS';

  @override
  String get select => 'Выбрать';

  @override
  String get preferred => 'Предпочтительный';

  @override
  String get addToLocalProxies => 'Добавить в локальные прокси';

  @override
  String addedToLocalProxies(Object name) {
    return '«$name» добавлен в локальные прокси';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '«$name» уже есть в локальных прокси';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'Расшифровка HTTPS';

  @override
  String get httpCapture => 'Захват HTTP';

  @override
  String get httpCaptureNoHosts =>
      'Ничего не записывается, пока в «Имя хоста» не добавлены хосты.';

  @override
  String get httpCaptureLimit => 'Максимум записей';

  @override
  String get httpCaptureMemoryOnly => 'Хранится только в памяти';

  @override
  String get httpRequests => 'HTTP-запросы';

  @override
  String httpRequestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count HTTP-запроса',
      many: '$count HTTP-запросов',
      few: '$count HTTP-запроса',
      one: '$count HTTP-запрос',
    );
    return '$_temp0';
  }

  @override
  String latestHttpRequest(String request) {
    return 'Последний: $request';
  }

  @override
  String get httpRequestsMissing =>
      'Запросы, отправленные до включения захвата или уже удалённые, не показаны.';

  @override
  String get noHttpRequests => 'Запросов пока нет';

  @override
  String get noHttpRequestsHint =>
      'Это соединение расшифровано, и его HTTP-запросы появятся здесь';

  @override
  String get httpRequestCleared => 'Запись этого запроса удалена';

  @override
  String get httpCaptureOff => 'Захват выключен';

  @override
  String get inProgress => 'Выполняется';

  @override
  String get method => 'Метод';

  @override
  String get originalUrl => 'Исходный URL';

  @override
  String get httpTiming => 'Время';

  @override
  String get httpWaiting => 'Ожидание ответа';

  @override
  String get httpReceiving => 'Получение';

  @override
  String get requestBody => 'Тело запроса';

  @override
  String get response => 'Ответ';

  @override
  String get responseBody => 'Тело ответа';

  @override
  String get responseHeaders => 'Заголовки ответа';

  @override
  String get matchedRules => 'Сработавшие правила';

  @override
  String get overview => 'Обзор';

  @override
  String get viewAll => 'Показать всё';

  @override
  String get copyAsBase64 => 'Копировать как Base64';

  @override
  String get copyAsCurl => 'Копировать как cURL';

  @override
  String get closeConnection => 'Закрыть соединение';

  @override
  String get copyHost => 'Копировать хост';

  @override
  String get copyDestination => 'Копировать адрес назначения';

  @override
  String get copyRequest => 'Копировать запрос';

  @override
  String get copyResponse => 'Копировать ответ';

  @override
  String get copyResponseBody => 'Копировать тело ответа';

  @override
  String get httpBodyProtobufGuess =>
      'Прочитано как Protobuf без схемы: только номера полей, типы предполагаемые.';

  @override
  String get exportHar => 'Экспорт HAR';

  @override
  String get mitmAddRejectRule => 'Добавить правило блокировки';

  @override
  String get mitmAddMapLocalRule => 'Добавить правило локальной подмены';

  @override
  String get httpExportPrivateTitle => 'Содержит личные данные';

  @override
  String get httpExportPrivate =>
      'Запрос может содержать cookie, токены, пароли и данные форм. Проверьте, что и кому вы передаёте.';

  @override
  String get mitmRuleCopiedForStash =>
      'Этот модуль — переопределение Stash, поэтому правило скопировано, добавьте его вручную.';

  @override
  String get binaryData => 'Двоичные данные';

  @override
  String get httpBodyNotKept => 'Не записано: не хватало памяти.';

  @override
  String get httpBodyTruncated => 'Записано только начало тела.';

  @override
  String httpBodyUndecoded(Object encoding) {
    return 'Не удалось декодировать $encoding, показаны данные в том виде, в каком они были переданы.';
  }

  @override
  String get mitmEnableTip =>
      'FlClash сможет читать всё, что отправляется на расшифровываемые узлы, включая cookie и пароли. Включайте только для узлов, которые нужно перезаписывать.';

  @override
  String get generateCertificate => 'Создать сертификат';

  @override
  String get regenerateCertificate => 'Пересоздать сертификат';

  @override
  String get regenerateCertificateTip =>
      'Новый сертификат заменит текущий; FlClash по возможности удалит текущий из доверенных корневых сертификатов этого устройства. На каждое другое устройство, доверяющее текущему, нужно установить новый.';

  @override
  String get exportCertificate => 'Экспортировать сертификат';

  @override
  String get installCertificate => 'Установить в систему';

  @override
  String get installCertificateSuccess => 'Сертификат установлен';

  @override
  String validUntil(Object date) {
    return 'Действителен до $date';
  }

  @override
  String get mitmCertificateExportTip =>
      'Экспортируйте его и добавьте в доверенные на устройствах, трафик которых нужно расшифровывать.';

  @override
  String get mitmTrustReady => 'Доверенный';

  @override
  String get mitmTrustUntrusted => 'Доверие неполное';

  @override
  String get mitmTrustNotInstalled => 'Не установлен';

  @override
  String get mitmTrustChecking => 'Проверка…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      'Расшифровываются только приложения, доверяющие пользовательским сертификатам, в основном браузеры.';

  @override
  String get mitmAndroidRootDesc =>
      'Без root расшифровываются только приложения, доверяющие пользовательским сертификатам.';

  @override
  String get mitmCertificateLinuxTip =>
      'В браузеры из Flatpak экспортированный сертификат нужно импортировать вручную.';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome и Firefox используют собственные хранилища сертификатов, для которых нужен certutil: $command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return 'Ещё не добавлен в: $stores';
  }

  @override
  String get httpRequestsReadFailed => 'Не удалось прочитать запросы';

  @override
  String get requestBodyReadFailed => 'Не удалось прочитать тело запроса';

  @override
  String get responseBodyReadFailed => 'Не удалось прочитать тело ответа';

  @override
  String mitmGrpcOverLimit(Object size) {
    return 'После распаковки больше $size МБ; показаны сжатые данные';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return 'Установлен, но не доверен в: $stores';
  }

  @override
  String get mitmSystemStoreFailed =>
      'Не удалось добавить сертификат в доверенные корневые сертификаты системы';

  @override
  String get mitmRootUntilReboot =>
      'Не найден Magisk, KernelSU или APatch, чтобы сохранить сертификат. После перезагрузки устройства установите его снова.';

  @override
  String get mitmRootPendingReboot =>
      'Сертификат начнёт действовать после перезагрузки устройства.';

  @override
  String get mitmInstallSystemCaTip =>
      'Обнаружен root: сертификат будет добавлен в доверенные сертификаты системы как модуль Magisk, KernelSU или APatch «FlClash MITM CA». После этого ему будут доверять все приложения устройства, а любой, у кого есть его закрытый ключ, сможет расшифровать HTTPS-трафик устройства. Чтобы отменить это, создайте сертификат заново или удалите модуль в root-менеджере и перезагрузите устройство. Если в root отказано, сертификат будет установлен как пользовательский.';

  @override
  String get mitmInstallUserCaTip =>
      'Root не обнаружен: сертификат можно установить только как пользовательский. Расшифровываются только приложения, доверяющие пользовательским сертификатам, в основном браузеры; остальные не смогут подключиться к указанным узлам, поэтому не указывайте их узлы. Начиная с Android 11 установку нужно завершить вручную в настройках системы.';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return 'Файл $fileName сохранён в «Загрузки». Установите его в настройках: Безопасность › Шифрование и учётные данные › Установка сертификата › Сертификат ЦС.';
  }

  @override
  String get openSettings => 'Открыть настройки';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return 'Удалите старый сертификат $name в настройках: Безопасность › Шифрование и учётные данные › Надёжные учётные данные › Пользователь, затем установите новый.';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return 'Не удалось удалить старый сертификат $name. Удалите его из доверенных корневых сертификатов вручную.';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return 'Старый сертификат $name всё ещё среди доверенных системных сертификатов. Разрешите FlClash доступ root в менеджере root и создайте сертификат заново или удалите там модуль «FlClash MITM CA» и перезагрузите устройство.';
  }

  @override
  String get removeCertificate => 'Удалить сертификат';

  @override
  String get removeCertificateSuccess => 'Сертификат удалён';

  @override
  String get mitmSystemStoreRemoveFailed =>
      'Не удалось удалить сертификат из доверенных корневых сертификатов системы';

  @override
  String get mitmRemoveInSettings => 'Удалите в настройках';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android не позволяет приложениям удалять пользовательские сертификаты. Удалите $name в настройках: Безопасность › Шифрование и учётные данные › Надёжные учётные данные › Пользователь.';
  }

  @override
  String get mitmCannotRemove => 'Не удалось удалить';

  @override
  String get mitmRemoveSystemCertificateTip =>
      'Сертификат добавлен в систему root-модулем «FlClash MITM CA». Разрешите FlClash доступ root в менеджере root и повторите попытку или удалите там модуль и перезагрузите устройство.';

  @override
  String get mitmDecryptHost => 'Расшифровывать этот хост';

  @override
  String mitmDecryptHostTip(Object host) {
    return 'Добавить $host в список имён хостов? FlClash сможет читать всё, что на него отправляется, включая cookie и пароли.';
  }

  @override
  String get mitmClientRefusedCertificate =>
      'Клиент отклонил сертификат. Установите сертификат или исключите этот хост, если приложение закрепляет свой сертификат.';

  @override
  String get mitmExcludeHost => 'Исключить из расшифровки';

  @override
  String mitmExcludeHostTip(Object host) {
    return 'Добавить -$host в начало списка имён хостов? После этого узел никогда не будет расшифровываться.';
  }

  @override
  String get urlRewrite => 'Перезапись URL';

  @override
  String get headerRewrite => 'Перезапись заголовков';

  @override
  String get bodyRewrite => 'Перезапись тела';

  @override
  String get mapLocal => 'Локальная подмена';

  @override
  String get requestBodyMock => 'Подмена тела запроса';

  @override
  String get clientSourceAddress => 'Адреса клиентов';

  @override
  String get skipVerifyHostname => 'Хосты без проверки сертификата';

  @override
  String get mitmModules => 'Модули';

  @override
  String get mitmModule => 'Модуль';

  @override
  String get mitmModuleInvalid =>
      'Это не модуль Surge, не плагин Loon, не фрагмент Quantumult X и не переопределение Stash';

  @override
  String get arguments => 'Аргументы';

  @override
  String get mitmRoutingRules => 'Правила маршрутизации';

  @override
  String get mitmIgnoredLines => 'Пропущенные строки';

  @override
  String get mitmModuleRulesDesc => 'Проверяются раньше правил профиля.';

  @override
  String get mitmRequestRulesDesc =>
      'Правила URL-REGEX и USER-AGENT работают как перезаписи URL, для HTTPS — только для хостов из списка.';

  @override
  String mitmActionModule(Object module) {
    return 'Из $module';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return 'Написан для $system; некоторые строки могут не подходить к приложениям на этом устройстве.';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return 'Модуль требует $requirement, а это устройство не удовлетворяет условию; он может работать не так, как задумано.';
  }

  @override
  String mitmExitModules(Object modules) {
    return 'Из модулей: $modules';
  }

  @override
  String get mitmModuleRiskTitle => 'Включить этот модуль?';

  @override
  String get mitmNetworkRisk =>
      'Пока модуль включён, он переопределяет эти сетевые настройки.';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return 'После включения сертификаты серверов этих хостов больше не проверяются, и сервер, выдающий себя за них, останется незамеченным: $hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return 'Расшифровывается трафик только этих клиентов: $addresses. При включённом TUN приложения этого устройства подключаются с адреса TUN и могут не попасть в список.';
  }

  @override
  String get mitmClientSourceTunTip =>
      'При включённом TUN добавьте его адрес, чтобы расшифровывать приложения этого устройства.';

  @override
  String get mitmNetworkChanges => 'Сетевые настройки';

  @override
  String mitmChangeReplace(Object values) {
    return 'Заменяется на $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return 'Добавляет $values в начало';
  }

  @override
  String mitmChangeAppend(Object values) {
    return 'Добавляет $values';
  }

  @override
  String get mitmChangeOverridesYours => 'Перекрывает вашу настройку';

  @override
  String mitmChangeReplacedBy(Object module) {
    return 'Перекрыто модулем $module';
  }

  @override
  String mitmSkipSection(Object section) {
    return 'Раздел [$section] не поддерживается';
  }

  @override
  String get mitmSkipSetting => 'Этот параметр не поддерживается';

  @override
  String get mitmSkipScriptType => 'Этот тип скриптов не поддерживается';

  @override
  String get mitmSkipRule => 'Этот тип правила не поддерживается';

  @override
  String get mitmSkipFinalRule =>
      'Правила модуля идут первыми, поэтому финальное правило скрыло бы все последующие';

  @override
  String get mitmSkipDeviceRule =>
      'Этому правилу нужны сведения об устройстве или сети, которые FlClash не может получить';

  @override
  String get mitmSkipRequirement =>
      'Устройство не удовлетворяет условию этой строки';

  @override
  String get mitmSkipManagedCa =>
      'Сертификатом ЦС управляет FlClash; модуль не может его изменить';

  @override
  String get mitmSkipProxies =>
      'Модуль не может изменять прокси и группы прокси';

  @override
  String get mitmSkipAppOnly =>
      'Это функция исходного приложения, которой нет в FlClash';

  @override
  String get mitmSkipReflect =>
      'FlClash не может отправить пакеты обратно отправителю';

  @override
  String get mitmSkipSkipVerifyAll =>
      'Проверку сертификатов нельзя отключить для всех хостов';

  @override
  String get mitmSkipRelativeData =>
      'Файл из этой строки не прикреплён; укажите URL или прикрепите его';

  @override
  String get mitmSkipUnreadable => 'Эту строку не удалось прочитать';

  @override
  String get mitmSkipNoSection => 'Эта строка не входит ни в один раздел';

  @override
  String get mitmSkipRequirementUnreadable =>
      'Не удалось прочитать условие этой строки';

  @override
  String get mitmSkipPolicy => 'Политика этого правила ни на что не указывает';

  @override
  String get mitmSkipNestedRuleSet =>
      'Набор правил не может включать другой набор';

  @override
  String get mitmSkipCondition => 'Это условие нельзя проверить';

  @override
  String get mitmSkipRuntimeValue =>
      'Этой строке нужно значение, которое есть только у текущего запроса';

  @override
  String get mitmResources => 'Удалённые файлы';

  @override
  String get mitmResourceOk => 'Загружено';

  @override
  String get mitmResourceFetching => 'Загрузка';

  @override
  String get mitmResourceMissing => 'Ещё не загружено';

  @override
  String get mitmFetchDns => 'Ошибка загрузки: не удалось разрешить имя хоста';

  @override
  String get mitmFetchTls =>
      'Ошибка загрузки: не удалось установить защищённое соединение';

  @override
  String get mitmFetchTimeout =>
      'Ошибка загрузки: сервер отвечал слишком долго';

  @override
  String get mitmFetchConnection => 'Ошибка загрузки: соединение прервано';

  @override
  String get mitmFetchOther => 'Ошибка загрузки';

  @override
  String get mitmResourcesFetch => 'Загрузить снова';

  @override
  String mitmFetchHttp(int status) {
    return 'Ошибка загрузки: сервер ответил $status';
  }

  @override
  String get mitmAddLocalFile => 'Добавить локальный файл';

  @override
  String get mitmNewModule => 'Новый модуль';

  @override
  String get mitmAttachments => 'Вложения';

  @override
  String get mitmAttachmentsDesc =>
      'Строки ссылаются на вложения по имени файла, например script-path=a.js.';

  @override
  String mitmFileTooLarge(Object size) {
    return 'Файл больше $size МБ';
  }

  @override
  String get mitmSkipDisabled => 'Отключено аргументом';

  @override
  String get mitmSkipEvent => 'Это событие не поддерживается';

  @override
  String get mitmRunScript => 'Запустить сейчас';

  @override
  String get mitmScriptCron => 'По расписанию';

  @override
  String get mitmScriptEvent => 'Событие';

  @override
  String get mitmScriptGeneric => 'Общий';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => 'Исключено';

  @override
  String get mitmScriptNoOutput => 'Скрипт завершился без вывода';

  @override
  String get mitmScriptRiskTitle => 'Запускать скрипты этого модуля?';

  @override
  String get mitmModulesTurnedOff => 'Модули отключены';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return 'Обновление $name принесло скрипты или сетевые изменения, на которые вы не соглашались';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Обновления $count модулей принесли скрипты или сетевые изменения, на которые вы не соглашались',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      'Его скрипты читают и меняют трафик подходящих хостов, включая файлы cookie и токены, и могут сами отправлять запросы. Включайте, только если доверяете источнику. После включения его обновления применяются без повторного запроса.';

  @override
  String get mitmModuleUnreadableRisk =>
      'Не удалось прочитать файл модуля, поэтому неизвестно, что он меняет. Включайте, только если доверяете источнику.';

  @override
  String get mitmModuleHostsUnread => 'Не удалось прочитать хосты этого модуля';

  @override
  String get skipServerCertVerify => 'Пропускать проверку сертификата сервера';

  @override
  String get blockQuic => 'Блокировать QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => 'Расшифровывать без локального доверия';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return 'Недействительно: $invalid из $total';
  }

  @override
  String get downloadingUpdate => 'Загрузка обновления';

  @override
  String get updateFailed => 'Не удалось обновить';

  @override
  String get updateDownloadTest => 'Тест загрузки обновления';

  @override
  String get liveStatusTest => 'Тест карточек текущего состояния';

  @override
  String get updateDownloadStarted =>
      'Загрузка обновления началась. Следите за ходом на главной странице.';

  @override
  String get updateReady => 'Обновление готово';

  @override
  String get updateReadyTip =>
      'Обновление загружено. Нажмите, чтобы установить.';

  @override
  String get stopUpdateDownloadTip => 'Остановить загрузку обновления?';

  @override
  String get forceRestartCoreAsk => 'Принудительно перезапустить ядро?';

  @override
  String get forceRestartCoreAskDesc => 'Текущие соединения будут разорваны';

  @override
  String get stopUpdateDownloadDesc => 'Уже загруженная часть будет удалена';

  @override
  String get stopDownload => 'Стоп';

  @override
  String get updateInstallFailed =>
      'Не удалось установить обновление. Его можно скачать на странице релиза.';

  @override
  String get updateNotVerified =>
      'Не удалось проверить загруженное обновление.';

  @override
  String get updateRestartTip =>
      'FlClash закроется для установки обновления и снова откроется после завершения.';

  @override
  String get updateDownloadFailed => 'Не удалось загрузить обновление.';

  @override
  String get updateFileMissing =>
      'В релизе нет файла обновления. Скачайте его вручную со страницы релиза.';

  @override
  String get defaultNameserverDesc =>
      'Разрешает имена других DNS-серверов. Только IP-адреса.';

  @override
  String get nameserverDesc =>
      'DNS-серверы по умолчанию, например 223.5.5.5, tls://1.1.1.1 или https://dns.google/dns-query.';

  @override
  String get fallbackDesc =>
      'Используются вместо Nameserver, когда фильтр fallback считает его ответ подменённым.';

  @override
  String get proxyServerNameserverDesc =>
      'Используется только для разрешения имён прокси-серверов.';

  @override
  String get proxyServerNameserverPolicyDesc =>
      'Совпавшие имена прокси-серверов используют указанный здесь DNS-сервер вместо Proxy Server Nameserver.';

  @override
  String get directNameserverDesc => 'Разрешает домены прямых соединений.';

  @override
  String get nameserverPolicyDesc =>
      'Совпавшие домены используют указанный здесь DNS-сервер вместо Nameserver и Fallback.';

  @override
  String get fakeipFilterDesc =>
      'Эти домены получают реальные IP вместо Fake-IP. В режиме whitelist Fake-IP получают только они.';

  @override
  String get fallbackFilterGeositeDesc =>
      'Домены из этих категорий GeoSite сразу разрешаются через Fallback.';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Если Nameserver возвращает IP из этих диапазонов, используется ответ Fallback.';

  @override
  String get fallbackFilterDomainDesc =>
      'Эти домены сразу разрешаются через Fallback.';

  @override
  String get liveStatus => 'Текущее состояние';

  @override
  String get coreStopped => 'Ядро остановлено';

  @override
  String get coreStoppedDesc => 'Приложение потеряло связь с ядром';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'Приложение потеряло связь с ядром: $reason';
  }

  @override
  String get coreUnavailableTip =>
      'Ядро не запущено. Повторите попытку после его запуска.';

  @override
  String mixedPortReset(Object value, Object port) {
    return 'Смешанный порт не может быть $value, он возвращён к $port';
  }

  @override
  String get restartCore => 'Перезапустить ядро';

  @override
  String get installUpdate => 'Установить обновление';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index из $count';
  }

  @override
  String get coreStarting => 'Запуск ядра';

  @override
  String get coreStartingDesc => 'Подключение к ядру';

  @override
  String get coreRunning => 'Ядро работает';

  @override
  String get coreRunningDesc => 'Приложение подключено к ядру';

  @override
  String get forceRestartCore => 'Принудительный перезапуск';

  @override
  String get configWarnings => 'Предупреждения конфигурации';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count предупреждений при загрузке конфигурации',
      few: '$count предупреждения при загрузке конфигурации',
      one: '$count предупреждение при загрузке конфигурации',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'HTTP-порт';

  @override
  String get dnsServer => 'DNS-сервер';

  @override
  String get serviceFaults => 'Службы не запущены';

  @override
  String get faultAddressInUse => 'Адрес уже используется.';

  @override
  String get faultAddressNotAvailable => 'Этого адреса нет на устройстве.';

  @override
  String get faultPermissionDenied => 'Нет разрешения.';

  @override
  String get tunStartFailed =>
      'Не удалось запустить TUN, в этом запуске попыток больше не будет.';

  @override
  String get vpnPermissionNotGranted =>
      'Разрешение на VPN не выдано, поэтому VPN не запущен. Постоянная VPN, заданная для другого приложения, тоже мешает запуску.';

  @override
  String get vpnServiceStartFailed => 'Не удалось запустить службу VPN.';

  @override
  String get requestPath => 'Путь';

  @override
  String get statusCode => 'Код ответа';

  @override
  String get contentKind => 'Тип';

  @override
  String get httpRewritten => 'Изменённые';

  @override
  String get httpAnswerReject => 'Отклонён';

  @override
  String get httpAnswerRedirect => 'Перенаправлен';

  @override
  String get httpAnswerScript => 'Ответ скрипта';

  @override
  String get httpBodyText => 'Текст';

  @override
  String get httpBodyImage => 'Изображение';

  @override
  String get regexReplace => 'Замена по регулярному выражению';

  @override
  String get owningConnection => 'Соединение';

  @override
  String get selectHttpRequest => 'Выберите запрос';

  @override
  String get selectHttpRequestHint => 'Здесь появятся запрос, ответ и время';

  @override
  String httpConditionShows(String count) {
    return 'Останется запросов: $count';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '$field в списке';
  }

  @override
  String get httpConditionTip =>
      'Условия по одному полю объединяются через «или», по разным полям — через «и».';

  @override
  String get meshNetworks => 'Mesh-сеть';

  @override
  String get enableTailscale => 'Включить Tailscale';

  @override
  String get tailnetOff => 'Выключено';

  @override
  String get tailnetIdle => 'Подключится после запуска';

  @override
  String get needsSignIn => 'Нужен вход';

  @override
  String get needsApproval => 'Ожидает одобрения';

  @override
  String get tailnetFailed => 'Ошибка';

  @override
  String get localAddress => 'Адрес этого устройства';

  @override
  String get meshTunOffNote =>
      'Без TUN эта сеть доступна только приложениям, использующим прокси.';

  @override
  String get signIn => 'Войти';

  @override
  String get exitNode => 'Выходной узел';

  @override
  String get acceptSubnetRoutes => 'Принимать маршруты подсетей';

  @override
  String get meshDevices => 'Устройства';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total в сети';
  }

  @override
  String get meshExitNodeNote =>
      'Выходной узел используется только для трафика, который правила или группы направляют в TAILSCALE.';

  @override
  String get meshSubnetBypassNote =>
      'Пока частные адреса идут в обход, маршруты в 10.0.0.0/8 и 192.168.0.0/16 не проходят через FlClash.';

  @override
  String get deviceName => 'Имя устройства';

  @override
  String get controlServer => 'Сервер управления';

  @override
  String get authKey => 'Ключ авторизации';

  @override
  String optionalUsesNamed(Object name) {
    return 'Необязательно: иначе $name';
  }

  @override
  String get optionalUsesOfficialControl => 'Необязательно: иначе Tailscale';

  @override
  String get authKeyEmptyTip => 'Необязательно: вход через браузер';

  @override
  String get advancedOptions => 'Дополнительно';

  @override
  String get ephemeralDevice => 'Временное устройство';

  @override
  String get exitNodeLanAccess => 'Доступ к локальной сети при выходном узле';

  @override
  String get signOut => 'Выйти';

  @override
  String get signOutTailscaleTip =>
      'Устройство покинет tailnet до следующего входа.';

  @override
  String onlineDevices(Object count) {
    return 'В сети $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'Не в сети $count';
  }

  @override
  String lastSeenAt(Object time) {
    return 'Был в сети $time';
  }

  @override
  String get subnetRoutes => 'Маршруты подсетей';

  @override
  String get keyExpiry => 'Срок действия ключа';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return 'Через ретранслятор $via';
  }

  @override
  String pingViaPeer(Object via) {
    return 'Через узел $via';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale подключён';

  @override
  String get tailnetConnectingTitle => 'Подключение к Tailscale';

  @override
  String get tailnetConnectingDesc =>
      'Получение сведений о сети от сервера управления.';

  @override
  String get tailnetSignInTitle => 'Нужен вход в Tailscale';

  @override
  String get tailnetSignInDesc =>
      'Подключение начнётся после входа в браузере.';

  @override
  String get tailnetApprovalTitle => 'Ожидается одобрение администратора';

  @override
  String get tailnetApprovalDesc =>
      'Вход выполнен. Подключение после одобрения устройства.';

  @override
  String get tailnetFailedTitle => 'Не удалось подключить Tailscale';

  @override
  String get manage => 'Управление';

  @override
  String get notSignedIn => 'Вход не выполнен';

  @override
  String thisDeviceAddress(Object address) {
    return 'Это устройство $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return 'Выходной узел: $name';
  }

  @override
  String get updateRequiredTitle => 'Требуется обновление';

  @override
  String get updateRequiredDesc =>
      'Эта версия больше не поддерживается. Обновите FlClash, чтобы продолжить.';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · Обнаружен риск безопасности';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return 'Оценка $score/100 ($count критич. угроз). Проверьте и усильте защиту.';
  }

  @override
  String get securityAuditTitle => 'Проверка безопасности VPN';

  @override
  String get securityAuditSubtitle =>
      'Поиск MITM, подмены hosts, открытых портов и незашифрованных узлов';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — Нажмите для деталей и защиты';
  }

  @override
  String get securityLevelSafe => 'Безопасно';

  @override
  String get securityLevelCaution => 'Внимание';

  @override
  String get securityLevelDanger => 'Опасно';

  @override
  String get securityLevelTrusted => 'Доверенный';

  @override
  String get securityRescan => 'Пересканировать профиль';

  @override
  String get securityScannedCounts => 'Проверено';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies узлов · $rules правил';
  }

  @override
  String get securityAutoHarden => 'Усилить защиту сейчас';

  @override
  String get securityAutoHardenDesc =>
      'Закрыть LAN/контроллер, включить DoH DNS и максимальную защиту';

  @override
  String get securityAutoHardenApplied =>
      'Усиление безопасности применено к текущей конфигурации';

  @override
  String get securityTrustProfile => 'Доверять профилю и больше не напоминать';

  @override
  String get securityTrustProfileDesc =>
      'Отключает повторные предупреждения (угрозы MITM и подмена банков всё равно сообщат)';

  @override
  String get securityTrustedProfileTitle =>
      'Доверенный профиль (уведомления скрыты)';

  @override
  String get securityTrustedProfileDesc =>
      'Нажмите, чтобы вернуть стандартные оповещения безопасности';

  @override
  String get securityTrustApplied =>
      'Профиль отмечен как доверенный, повторы скрыты';

  @override
  String get securityUntrustApplied =>
      'Стандартные оповещения безопасности восстановлены';

  @override
  String get securityFindingsTitle => 'Результаты проверки';

  @override
  String get securityNoRisksTitle => 'Опасных параметров не найдено';

  @override
  String get securityNoRisksDesc =>
      'Угроз MITM, подмены hosts, открытого контроллера или открытого трафика не найдено.';

  @override
  String get securityFindingMitmTitle => 'Включён перехват HTTPS (MITM)';

  @override
  String get securityFindingMitmDesc =>
      'Профиль включает расшифровку TLS, что создаёт риск перехвата паролей и токенов.';

  @override
  String get securityFindingControllerTitle =>
      'Внешний контроллер открыт без защиты';

  @override
  String get securityFindingControllerDesc =>
      'API управления доступно извне или без ключа secret.';

  @override
  String get securityFindingHostsTitle =>
      'Подмена банковских или важных доменов в Hosts';

  @override
  String get securityFindingHostsDesc =>
      'Записи hosts перенаправляют важные домены на сторонние IP.';

  @override
  String get securityFindingPlaintextTitle =>
      'Найдены узлы без шифрования или со слабым шифром';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '$count узлов передают трафик без TLS или со слабым шифром.';
  }

  @override
  String get securityFindingSkipVerifyTitle =>
      'Отключена проверка TLS-сертификата';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count узлов пропускают проверку сертификатов (риск MITM).';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      'Узлы туннеля 4G / SNI (порт 80 WS или свой SNI)';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count узл. используют туннель 4G/SNI. Для важных данных лучше выбрать узлы TLS на порту 443.';
  }

  @override
  String get securityFindingHttpSubTitle =>
      'Ссылка подписки использует незашифрованный HTTP';

  @override
  String get securityFindingHttpSubDesc =>
      'Подписка загружается по HTTP, что допускает подмену конфигурации.';

  @override
  String get securityFindingHttpProviderTitle =>
      'Внешние провайдеры используют открытый HTTP';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count внешних источников загружаются по незашифрованному HTTP.';
  }

  @override
  String get securityFindingAllowLanTitle =>
      'Профиль включает общий доступ в LAN';

  @override
  String get securityFindingAllowLanDesc =>
      'Локальный прокси открыт для других устройств в той же Wi-Fi сети.';

  @override
  String get securityFindingLanRouteTitle =>
      'Локальный трафик направляется через прокси';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '$count правил направляют локальные подсети через внешний прокси.';
  }

  @override
  String get securityFindingPlainDnsTitle =>
      'Используется незашифрованный сторонний DNS';

  @override
  String get securityFindingPlainDnsDesc =>
      'Пользовательский DNS без DoH/DoT позволяет отслеживать запросы доменов.';

  @override
  String get securityFindingUnscannedTitle =>
      'Не удалось полностью проверить профиль';

  @override
  String get securityFindingUnscannedDesc =>
      'YAML профиля повреждён или превышает лимит 4 МБ; проверьте файл вручную перед доверием.';

  @override
  String get smartHubTitle => 'Smart Hub';

  @override
  String get smartHubSubtitle =>
      'Пресеты, диагностика, тест скорости, тариф и синхронизация портала';

  @override
  String get smartPresetsSection => 'Быстрые пресеты и защита';

  @override
  String get smartDiagnosticsSection => 'Диагностика и инструменты';

  @override
  String get smartAccountSection => 'Подписка и аккаунт';

  @override
  String get optimize4gPreset => 'Оптимизация 4G/5G';

  @override
  String get optimize4gPresetDesc =>
      'Блокирует QUIC UDP 443/853 с переходом на TCP, режим Global, MTU 1400, без IPv6/H3 · Перезапуск VPN';

  @override
  String get optimize4gAppliedTip => 'Оптимизация 4G/5G применена';

  @override
  String get speedBoostPreset => 'SpeedBoost';

  @override
  String get speedBoostPresetDesc =>
      'Включает параллельный TCP, единую задержку и BBR';

  @override
  String get speedBoostAppliedTip => 'SpeedBoost применён';

  @override
  String get adBlockShieldTitle => 'Защита от рекламы и трекеров';

  @override
  String get adBlockShieldDesc =>
      'Блокирует известные домены рекламы и телеметрии';

  @override
  String get adBlockShieldAppliedTip => 'Защита от рекламы включена';

  @override
  String get adBlockShieldDisabledTip => 'Защита от рекламы отключена';

  @override
  String get smartFailoverTitle => 'Умное переключение';

  @override
  String get smartFailoverDesc =>
      'Пассивно обнаруживает зависание трафика и переключает на быстрый узел';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return 'Последнее переключение: $from -> $to';
  }

  @override
  String get privacyScreenShield => 'Защита экрана от снимков';

  @override
  String get privacyScreenShieldDesc =>
      'Скрывает содержимое окна на скриншотах и в списке задач';

  @override
  String get customSniSection => 'Пользовательский SNI';

  @override
  String get customSniHostLabel => 'Имя хоста SNI';

  @override
  String get customSniApply => 'Применить SNI';

  @override
  String get customSniClear => 'Сбросить SNI';

  @override
  String customSniAppliedTip(Object host) {
    return 'Пользовательский SNI установлен: $host';
  }

  @override
  String get customSniClearedTip => 'Пользовательский SNI сброшен';

  @override
  String get customSniInvalidTip =>
      'Введите корректное доменное имя (IP-адреса не допускаются)';

  @override
  String get customSniOversizedWarning =>
      'Профиль превышает 4 МБ; замена SNI пропущена в целях безопасности.';

  @override
  String get speedtestTitle => 'Тест скорости активного узла';

  @override
  String get speedtestSubtitle =>
      'Измеряет реальную скорость загрузки и TTFB через текущий прокси';

  @override
  String get speedtestRun => 'Запустить тест';

  @override
  String get speedtestRunning => 'Тестирование активного соединения...';

  @override
  String get speedtestVpnRequired =>
      'Запустите VPN перед началом теста скорости';

  @override
  String get speedtestThroughputLabel => 'Скорость загрузки';

  @override
  String get speedtestTtfbLabel => 'Первый байт (TTFB)';

  @override
  String get speedtestTransferredLabel => 'Передано';

  @override
  String get speedtestEndpointLabel => 'Тестовый сервер';

  @override
  String get speedtestFailedLabel => 'Ошибка теста скорости';

  @override
  String get speedtestActiveNote =>
      'Измеряет пропускную способность текущего соединения без смены выбранного узла. Фоновое тестирование нескольких узлов запланировано в будущих версиях.';

  @override
  String get leakCheckTitle => 'Проверка утечек DNS и IP';

  @override
  String get leakCheckDesc =>
      'Сравнивает IP туннеля и прямой IP, шифрование DNS и изоляцию IPv6';

  @override
  String get leakCheckProtected => 'Защищено (туннель активен)';

  @override
  String get leakCheckExposed => 'Не изолировано / Прямой выход';

  @override
  String get leakCheckTunnelIp => 'Выходной IP туннеля';

  @override
  String get leakCheckDirectIp => 'Прямой IP провайдера';

  @override
  String get leakCheckDnsStatus => 'Шифрованный DNS / Fake-IP';

  @override
  String get leakCheckDnsSafe => 'Активно (защищено)';

  @override
  String get leakCheckDnsWarn => 'Без шифрования или отключено';

  @override
  String get leakCheckIpv6Safe => 'Утечек IPv6 не обнаружено';

  @override
  String get leakCheckIpv6Warn => 'IPv6 совпадает с прямым выходом';

  @override
  String get leakCheckWebRtcNote =>
      'Используйте настройки приватности WebRTC в браузере вместе с шифрованным DNS для защиты локальных интерфейсов.';

  @override
  String get dataPlanTitle => 'Тариф и квота трафика';

  @override
  String get dataPlanSubtitle =>
      'Отслеживайте квоту, срок действия и уведомления';

  @override
  String get dataPlanNoSubscription =>
      'Для активного профиля не передана информация о квоте';

  @override
  String get dataPlanRemainingLabel => 'Остаток квоты';

  @override
  String get dataPlanCountdownLabel => 'Осталось времени';

  @override
  String get dataPlanDailyBudgetLabel => 'Дневной лимит';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / день';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return 'Осталось $days дн.';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return 'Осталось $hours ч.';
  }

  @override
  String get dataPlanExpired => 'Истёк';

  @override
  String get expiryAlertsToggle => 'Уведомления о сроке и квоте';

  @override
  String get expiryAlertsToggleDesc =>
      'Предупреждает об окончании срока или низком остатке трафика';

  @override
  String get dataPlanOpenUsage => 'Подробная статистика трафика';

  @override
  String get dataPlanOpenUsageDesc =>
      'Статистика трафика по приложениям, доменам и узлам';

  @override
  String get portalAccountTitle => 'Синхронизация аккаунта портала';

  @override
  String get portalAccountSubtitle =>
      'Войдите для синхронизации квоты, устройств и сессий';

  @override
  String get portalAccountSync => 'Подключить аккаунт портала';

  @override
  String get portalConnectSubtitle =>
      'Привяжите панель для обновления данных подписки';

  @override
  String portalConnectedAs(Object email) {
    return 'Подключено: $email';
  }

  @override
  String get portalOriginLabel => 'URL портала';

  @override
  String get portalEmailLabel => 'Эл. почта';

  @override
  String get portalPasswordLabel => 'Пароль';

  @override
  String get portalRememberLogin => 'Запомнить URL и почту';

  @override
  String get portalRememberLoginDesc =>
      'Сохраняет только URL и почту (пароли никогда не сохраняются)';

  @override
  String get portalSecurityFooter =>
      'Пароли используются только для входа и никогда не сохраняются на диск. Хранится только токен сессии.';

  @override
  String get portalSignInSync => 'Войти и синхронизировать';

  @override
  String get portalSigningIn => 'Вход...';

  @override
  String get portalRefreshSync => 'Обновить тариф и сессии';

  @override
  String get portalDisconnect => 'Отключить аккаунт портала';

  @override
  String get portalConnectedTip =>
      'Аккаунт портала подключён и синхронизирован';

  @override
  String get portalDisconnectedTip =>
      'Аккаунт отключён, сохранённые поля очищены';

  @override
  String get portalSessionExpired =>
      'Сессия портала истекла; выполните вход снова';

  @override
  String get portalInvalidUrl =>
      'Введите корректный URL портала (http:// или https://)';

  @override
  String get portalInvalidEmail => 'Введите корректный адрес эл. почты';

  @override
  String get portalNoUrlReturned =>
      'Вход выполнен, но ссылка подписки не получена';

  @override
  String get portalPlanName => 'Тариф';

  @override
  String get portalDevicesLabel => 'Устройства';

  @override
  String get portalResetDayLabel => 'День сброса квоты';

  @override
  String portalResetDayValue(Object day) {
    return '$day-й день месяца';
  }

  @override
  String get portalCopySubLink => 'Копировать ссылку подписки';

  @override
  String portalActiveSessionsTitle(Object count) {
    return 'Активные сессии ($count)';
  }

  @override
  String get portalNoActiveSessions =>
      'Портал не передаёт данные об активных сессиях';

  @override
  String get portalQuickActions => 'Ссылки портала';

  @override
  String get portalOpenPlans => 'Тарифы и продление';

  @override
  String get portalOpenOrders => 'Заказы';

  @override
  String get portalOpenInvite => 'Приглашения';

  @override
  String get portalOpenTickets => 'Обращения в поддержку';

  @override
  String get bankPrivacyTitle => 'Банковская защита';

  @override
  String get bankPrivacySubtitle =>
      'Скрывать отладку перед открытием банковских приложений';

  @override
  String get bankPrivacyStatusSafe => 'Защищено · Отладка скрыта';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return 'Открыто (активно: $count)';
  }

  @override
  String get bankPrivacyPermissionLabel => 'Системное разрешение';

  @override
  String get bankPrivacyPermissionGranted => 'Выдано';

  @override
  String get bankPrivacyPermissionMissing => 'Требуется разовая настройка';

  @override
  String get bankPrivacyToggleTitle => 'Скрыть отладку для банков';

  @override
  String get bankPrivacyToggleDescOn =>
      'Отладка скрыта; выключите после работы с банком для восстановления';

  @override
  String get bankPrivacyToggleDescOff =>
      'Временно отключить отладку по USB и Wi-Fi перед входом в банк';

  @override
  String get bankPrivacySetupSection => 'Разовая выдача разрешения';

  @override
  String get bankPrivacySetupDesc =>
      'Выполните эту команду один раз через ADB с компьютера или в доверенной оболочке для автопереключения параметров разработчика:';

  @override
  String get bankPrivacyCopyAdbCommand => 'Копировать команду ADB';

  @override
  String get bankPrivacyCopyShellCommand => 'Копировать команду shell';

  @override
  String get bankPrivacyRecheckPermission => 'Проверить разрешение';

  @override
  String get bankPrivacyFlagsSection => 'Параметры разработчика';

  @override
  String get bankPrivacyFlagUsb => 'Отладка по USB';

  @override
  String get bankPrivacyFlagWifi => 'Отладка по Wi-Fi';

  @override
  String get bankPrivacyFlagDev => 'Для разработчиков';

  @override
  String get bankPrivacyFlagOn => 'Вкл.';

  @override
  String get bankPrivacyFlagHidden => 'Скрыто';

  @override
  String get bankPrivacyOpenDevSettings => 'Открыть «Для разработчиков»';

  @override
  String get tetherHubTitle => 'Общий доступ VPN';

  @override
  String get tetherHubSubtitle =>
      'Делиться VPN через Wi-Fi/LAN-прокси и QR-код';

  @override
  String get tetherRefreshIp => 'Обновить LAN IP';

  @override
  String get tetherStatusReady => 'Готово для устройств в LAN';

  @override
  String get tetherStatusLanOff => 'Доступ из LAN выключен';

  @override
  String get tetherStatusNoIp => 'Активный LAN IPv4 не найден';

  @override
  String get tetherAllowLanDesc =>
      'Принимать HTTP- и SOCKS5-подключения от устройств в локальной сети';

  @override
  String get tetherAllowLanEnabledTip => 'Общий доступ к LAN-прокси включён';

  @override
  String get tetherAllowLanDisabledTip => 'Общий доступ к LAN-прокси выключен';

  @override
  String get tetherAllowLanApplyErrorTitle =>
      'Не удалось применить доступ из LAN';

  @override
  String get tetherAllowLanApplyError =>
      'Не удалось применить конфигурацию в ядре. Предыдущая настройка восстановлена.';

  @override
  String get tetherEndpointSection => 'Адрес LAN-прокси';

  @override
  String get tetherInterfaceIpLabel => 'IP интерфейса LAN';

  @override
  String get tetherHostIpLabel => 'IP хоста';

  @override
  String get tetherPortLabel => 'Порт';

  @override
  String get tetherProxyUrlLabel => 'URL HTTP-прокси';

  @override
  String get tetherNoLanAddressTitle => 'Адрес LAN IPv4 не обнаружен';

  @override
  String get tetherNoLanAddressDesc =>
      'Подключитесь к Wi-Fi, Ethernet или включите точку доступа и нажмите «Обновить».';

  @override
  String get tetherShowQrButton => 'Показать QR';

  @override
  String get tetherCopyEndpoint => 'Копировать адрес';

  @override
  String get tetherRoadmapSection => 'План этапа 2';

  @override
  String get tetherPhase2InfoTitle =>
      'Прозрачная точка доступа TUN без прокси выйдет на этапе 2';

  @override
  String get tetherPhase2InfoDesc =>
      'Общий LAN-прокси HTTP и SOCKS5 работает сразу на всех устройствах. Прозрачная раздача через TUN без настройки прокси запланирована на этап 2 с собственным ядром на Rust.';

  @override
  String get tetherQrTitle => 'QR LAN-прокси';

  @override
  String get tetherQrScanHint =>
      'Отсканируйте или скопируйте этот адрес прокси на другом устройстве в той же сети';

  @override
  String get tetherGuideSection => 'Настройка клиента';

  @override
  String get tetherGuideMobileTitle => 'iOS и Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Настройки Wi-Fi -> Ручной прокси -> Хост $host, Порт $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows и macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return 'Настройки прокси сети -> Вручную HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote =>
      'Оба устройства должны быть в одной сети Wi-Fi, LAN или точке доступа при включённом доступе из LAN.';

  @override
  String get quickControlCenter => 'Control Center';

  @override
  String get dailyTraffic => 'Трафик по дням';

  @override
  String get dailyTrafficDesc =>
      'Учёт суточного трафика с локальной историей до 400 дней';

  @override
  String get dailyTrafficToday => 'Сегодня';

  @override
  String get dailyTraffic7Days => '7 дней';

  @override
  String get dailyTraffic30Days => '30 дней';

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
    return 'График дневного трафика за последние $count дн., пик $peak';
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
  String get dailyTrafficRecord => 'Хранить историю за 400 дней';

  @override
  String get dailyTrafficRecordDesc =>
      'Сохранять ежедневные итоги для графика на главной панели';

  @override
  String get dailyTrafficClearHistory => 'Clear Traffic History';

  @override
  String get clearDailyTraffic => 'Сбросить историю';

  @override
  String get clearDailyTrafficConfirm =>
      'Очистить всю сохранённую историю трафика за 400 дней?';

  @override
  String get dailyTrafficClearedTip => 'Cleared daily traffic history';

  @override
  String get quotaExhaustedHint => 'Лимит трафика исчерпан или истёк срок';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '$avg/день · Хватит до конца срока';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '$avg/день · Хватит на ~$days дн.';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return 'В среднем $avg/день';
  }

  @override
  String get appTrafficTitle => 'Трафик по приложениям';

  @override
  String get appTrafficSubtitle =>
      'Скорость в реальном времени и объём данных каждого приложения с иконками';

  @override
  String get appTrafficRefresh => 'Обновить';

  @override
  String get appTrafficReset => 'Сбросить счётчик сессии';

  @override
  String get appTrafficResetDone =>
      'Счётчики трафика приложений за сессию сброшены';

  @override
  String get appTrafficSystemTraffic => 'Система / Прочее';

  @override
  String appTrafficActiveApps(Object count) {
    return 'Активно приложений: $count';
  }

  @override
  String get appTrafficSortSpeed => 'Текущая скорость';

  @override
  String get appTrafficSortTotal => 'Всего данных';

  @override
  String get appTrafficListTitle => 'Детализация по приложениям';

  @override
  String get appTrafficEmptyTitle => 'Данные приложений пока не записаны';

  @override
  String get appTrafficEmptyDesc =>
      'Включите VPN, чтобы увидеть скорость и расход трафика по каждому приложению.';

  @override
  String get appTrafficIdle => 'Ожидание';

  @override
  String appTrafficConns(Object count) {
    return 'Потоков: $count';
  }

  @override
  String get dashboardCarrierBankTitle => 'Тариф и банковская защита';

  @override
  String get dashboardCarrierBankDesc =>
      'Статус тарифа в реальном времени и защита отладки в одно касание для банковских приложений';

  @override
  String get dashboardCarrierBankToggleTitle => 'Скрыть отладку (Банк)';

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
  String get updateVerifying => 'Проверка обновления';

  @override
  String get updateVerifyingDesc =>
      'Проверка подписи SHA-256 на целостность...';

  @override
  String get updateInstalling => 'Установка обновления';

  @override
  String get updateInstallingDesc =>
      'Подтвердите системный запрос для завершения обновления. Файл APK будет удалён автоматически.';

  @override
  String get updateReadyAutoCleanDesc =>
      'Проверено и готово к установке. Файл APK будет удалён автоматически после обновления.';

  @override
  String get updateDeleteFile => 'Удалить APK';

  @override
  String get updateInstallNow => 'Установить сейчас';

  @override
  String get adbNotPairedStatus => 'Not paired';

  @override
  String get adbPairCodeLabel => '6-digit Pairing Code';

  @override
  String get adbPairHostLabel => 'IP / Host (optional)';

  @override
  String get adbPairInvalidCode => 'Enter a valid 6-digit pairing code';

  @override
  String get adbPairManualToggle => 'Ручной ввод кода (Резерв)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return 'Detected $host:$port — pull down notification to enter 6-digit code';
  }

  @override
  String get adbPairNotificationShown =>
      'Уведомление автопоиска активно — откройте Беспроводную отладку и выберите сопряжение по коду';

  @override
  String get adbPairOpenSettings => 'Open Wireless Debugging Settings';

  @override
  String get adbPairPortLabel => 'Pairing Port (optional)';

  @override
  String get adbPairShowNotification => 'Включить автопоиск кода сопряжения';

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
  String get autoStartOnBoot => 'Запуск при включении';

  @override
  String get autoStartOnBootDesc =>
      'Автоматически запускать VPN после перезагрузки устройства';

  @override
  String get autoTestAfterSubUpdate =>
      'Auto ping servers after subscription update';

  @override
  String get autoTestAfterSubUpdateDesc =>
      'Wait 2s after profile refresh then measure latencies automatically when connected';

  @override
  String get autoVpnOffWifi => 'Автоотключение по Wi-Fi';

  @override
  String get autoVpnOffWifiDesc =>
      'Отключать VPN при появлении подключения Wi-Fi';

  @override
  String get autoVpnOnCellular => 'Автоподключение в 4G/5G';

  @override
  String get autoVpnOnCellularDesc =>
      'Автоматически включать VPN при переходе на мобильную сеть';

  @override
  String get autoVpnOnUntrustedWifi => 'Auto-connect VPN on untrusted Wi-Fi';

  @override
  String get autoVpnOnUntrustedWifiDesc =>
      'Automatically enable VPN whenever joining a Wi-Fi not in your Trusted list';

  @override
  String get autoVpnSectionDesc =>
      'Использует ConnectivityManager без доступа к геолокации. Ручное переключение ставит паузу на 45 секунд.';

  @override
  String get autoVpnSectionTitle => 'Авто-VPN и запуск';

  @override
  String get autoVpnTrustedWifiOnly => 'Auto-disconnect only on Trusted Wi-Fi';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      'Keep VPN active on public Wi-Fi; auto-stop only on Wi-Fi SSIDs listed below';

  @override
  String get automationSectionTitle => 'Automation & Smart Defaults';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      'Требуется однократная привязка беспроводной отладки (или Shizuku/Root) — нажать для настройки';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      'Разрешить FlClash переключать параметры разработчика без VPN, ADB и Root';

  @override
  String get bankPrivacyGrantAutoTitle => 'Выдать разрешение 1 раз';

  @override
  String get batteryUnrestrictedDesc =>
      'Защищает VPN и точку доступа от закрытия при блокировке экрана';

  @override
  String get batteryUnrestrictedTitle =>
      'Не ограничивать работу в фоне (Батарея)';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return 'SNI $host применён к профилю (Reality сохранён).';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return 'Применить «$host» к профилю';
  }

  @override
  String get carrierCustomHostDnsRow => 'DNS через 4G';

  @override
  String get carrierCustomHostHttpRow => 'Порт HTTP 80';

  @override
  String get carrierCustomHostInvalid =>
      'Введите корректный домен (напр. m.tiktok.com)';

  @override
  String get carrierCustomHostLabel => 'Домен / SNI';

  @override
  String get carrierCustomHostNoCellular =>
      'Нет активной сети 4G/5G. Включите мобильные данные.';

  @override
  String get carrierCustomHostRun => 'Проверить напрямую через 4G';

  @override
  String get carrierCustomHostRunning => 'Проверка через 4G...';

  @override
  String get carrierCustomHostSection => 'Проверка своего SNI / хоста через 4G';

  @override
  String get carrierCustomHostTlsRow => 'Рукопожатие TLS 443';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => 'Тарифный план оператора';

  @override
  String get carrierPlanLienQuan => 'Arena of Valor (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => 'Обычные узлы';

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
  String get carrierProbeAutoMatch => 'Автовыбор подходящего узла';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return 'Переключено на подходящий узел $node';
  }

  @override
  String get carrierProbeBlocked => 'Закрыт';

  @override
  String get carrierProbeCarrierLabel => 'Оператор';

  @override
  String get carrierProbeNoMatchingNode =>
      'Подходящих узлов для тарифного плана в профиле не найдено';

  @override
  String get carrierProbeNodesSection => 'Узлы профиля по тарифам';

  @override
  String carrierProbeReachableMs(Object ms) {
    return 'Доступен · ${ms}ms';
  }

  @override
  String get carrierProbeRun => 'Сканировать 4G-опции SIM';

  @override
  String get carrierProbeRunning => 'Проверка 4G-опций оператора...';

  @override
  String get carrierProbeStatusAllBlocked =>
      'Хосты тарифного плана недоступны на портах 443 и 80';

  @override
  String get carrierProbeStatusGeneralData =>
      'Основной 4G-трафик активен (все хосты доступны)';

  @override
  String get carrierProbeStatusNoCellular =>
      'Мобильные данные выключены — включите 4G';

  @override
  String get carrierProbeStatusPlanHosts =>
      'Сервисные хосты тарифного плана доступны по 4G/5G';

  @override
  String get carrierProbeSubtitle =>
      'Проверяет 4G-опции оператора (TikTok, YouTube, Garena, TV360…) и подбирает узел VPN';

  @override
  String get carrierProbeTitle => 'Диагностика тарифа SIM';

  @override
  String get delayTestConcurrency => 'Потоки проверки пинга';

  @override
  String delayTestConcurrencySlots(int count) {
    return '$count узлов сразу';
  }

  @override
  String get hideTimeoutProxiesDesc =>
      'Keep proxy list clean by hiding unreachable nodes';

  @override
  String get homeWidgetAddDesc =>
      'Скорость, переключатель, устройства, срок и щит на рабочем столе';

  @override
  String get homeWidgetAddTitle => 'Добавить виджет на экран';

  @override
  String get homeWidgetPinFallback =>
      'Удерживайте главный экран → Виджеты → перетащите FlClash';

  @override
  String get homeWidgetPinRequested =>
      'Подтвердите добавление виджета FlClash на рабочий стол';

  @override
  String hotspotCopiedTip(Object address) {
    return 'Адрес прокси скопирован: $address';
  }

  @override
  String get hotspotLanProxy => 'Раздача LAN-прокси по точке доступа';

  @override
  String get hotspotLanProxyDesc =>
      'Открыть локальный порт прокси для подключённых устройств без Root';

  @override
  String get hotspotProxyAddress => 'Адрес прокси (нажмите, чтобы скопировать)';

  @override
  String get hotspotRootEnabledTip =>
      'Прозрачная раздача Hotspot (Root) включена';

  @override
  String get hotspotRootFailed =>
      'Не удалось включить Root-раздачу. Проверьте VPN TUN, точку доступа Wi-Fi и права su.';

  @override
  String get hotspotRootShare => 'Прозрачный туннель Hotspot (Root)';

  @override
  String get hotspotRootShareDesc =>
      'Перенаправлять трафик точки доступа через TUN с iptables и su';

  @override
  String get hotspotSectionDesc =>
      'Без Root используется LAN HTTP/SOCKS-прокси. В режиме Root весь трафик идёт через TUN.';

  @override
  String get hotspotSectionTitle => 'Раздача VPN по Hotspot';

  @override
  String get mtuPreset4gVn => '1400 · Для 4G/5G (рекомендуется)';

  @override
  String get mtuPresetCustom => 'Своё значение...';

  @override
  String get mtuPresetIpv6Min => '1280 · Минимум IPv6 (совместимость)';

  @override
  String get mtuPresetJumbo => '9000 · Jumbo Frame';

  @override
  String get mtuPresetStandard => '1500 · Стандартный';

  @override
  String get networkAutoSwitchDesc =>
      'Автоматически выбирает быстрый узел тарифа в 4G и восстанавливает обычный узел по Wi-Fi';

  @override
  String get networkAutoSwitchTitle => 'Автовыбор узла по сети (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => 'Настройки для вашей марки';

  @override
  String get oemHuaweiGuideDesc =>
      'Включите «Разрешить отладку ADB только в режиме зарядки» в параметрах разработчика и отключите автоуправление батареей для FlClash.';

  @override
  String get oemHuaweiGuideTitle => 'Huawei / Honor (EMUI и MagicOS)';

  @override
  String get oemOpenBackgroundSettings =>
      'Открыть настройки фона и батареи производителя';

  @override
  String get oemOppoVivoGuideDesc =>
      'Включите «Отключить мониторинг разрешений» внизу меню для разработчиков.';

  @override
  String get oemOppoVivoGuideTitle =>
      'OPPO / Realme / Vivo (ColorOS и OriginOS)';

  @override
  String get oemSamsungGuideDesc =>
      'Установите для FlClash режим батареи «Не ограничен» и добавьте приложение в «Непереводимые в спящий режим», чтобы раздача Wi-Fi не прерывалась.';

  @override
  String get oemSamsungGuideTitle => 'Samsung Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      'Включите автозапуск в Phone Master и держите ADB и параметры разработчика активными, чтобы система не закрывала службу точки доступа.';

  @override
  String get oemTranssionGuideTitle => 'Tecno / Infinix / itel (HiOS и XOS)';

  @override
  String get oemXiaomiGuideDesc =>
      'Также включите «Отладка по USB (Настройки безопасности)» в меню для разработчиков.';

  @override
  String get oemXiaomiGuideTitle => 'Xiaomi / Redmi / POCO (MIUI и HyperOS)';

  @override
  String get securitySectionFooter =>
      'Локальный контроллер слушает только loopback со случайным ключом. Защита экрана скрывает предпросмотр.';

  @override
  String get securitySectionTitle => 'Безопасность и приватность';

  @override
  String get systemKillSwitch => 'Системный Kill Switch VPN';

  @override
  String get systemKillSwitchDesc =>
      'Открыть настройки VPN Android для включения Постоянного VPN и блокировки без VPN';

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
      'Доступ к локальной сети запрещён: используется стек gvisor, локальная сеть недоступна.';

  @override
  String get geodataLoader => 'Geo: экономия памяти';

  @override
  String get stackMode => 'Режим стека';

  @override
  String get sourceIp => 'IP источника';

  @override
  String get restartCoreTip => 'Вы уверены, что хотите перезапустить ядро?';

  @override
  String get forceRestartCoreTip =>
      'Вы уверены, что хотите принудительно перезапустить ядро?';

  @override
  String get ipQualityLevel => 'Уровень';

  @override
  String get ipFlags => 'Метки';

  @override
  String get ipQualitySource => 'Источник ответа';

  @override
  String get congestionControllerDesc =>
      'Управление перегрузкой TCP действует только со стеком mips.';

  @override
  String get ipQualityShort => 'Качество';

  @override
  String get totalDownload => 'Загружено';

  @override
  String get totalUpload => 'Отдано';

  @override
  String get editDashboard => 'Изменить панель';

  @override
  String get mitmSkipHttpRulePolicy =>
      'Правила URL-REGEX и USER-AGENT допускают только политику REJECT';

  @override
  String get mitmSkipConditional => 'Условные перезаписи не поддерживаются';

  @override
  String get mitmSkipNotDownloaded => 'Его файл ещё не загружен';

  @override
  String get batchLineInputTip => 'По одному элементу в строке';

  @override
  String updateCleanedTip(Object version, Object size) {
    return 'Обновлено до v$version, установочный APK ($size) удалён.';
  }

  @override
  String get selectFastestProxy => 'Выбрать самый быстрый узел';

  @override
  String get autoFailover => 'Автопереключение при обрыве';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return 'Выбран самый быстрый узел: $proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return 'Автопереключение на $proxy ($delay)';
  }

  @override
  String get noAvailableProxyTip => 'Доступные узлы не найдены';

  @override
  String get optimize4gTitle => 'Пресет 4G и Global';

  @override
  String get optimize4gPresetFooter =>
      'Маршрутизирует DNS через прокси, использует чистый TUN MTU 1400 и отключает UDP 443/853.';

  @override
  String get versionGateTitle => 'Требуется обновление';

  @override
  String get versionGateDefaultDesc =>
      'Эта версия больше не поддерживается. Обновите FlClash для продолжения.';

  @override
  String get versionGateDownload => 'Скачать обновление';

  @override
  String get versionGateRetry => 'Проверить снова';

  @override
  String get bypassEssentialApps => 'Исключить банки и госуслуги';

  @override
  String bypassEssentialAppsTip(Object count) {
    return 'Обход VPN применён к $count банковским и государственным приложениям';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return 'Заканчивается трафик подписки (осталось ~$percent%)';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return 'Срок текущей подписки истекает примерно через $days дн.';
  }

  @override
  String get subExpiredOrExhaustedWarning =>
      'Срок текущей подписки истёк или трафик исчерпан';

  @override
  String get activeDevices => 'Активные устройства';

  @override
  String devicesShort(Object value) {
    return 'Устройств: $value';
  }

  @override
  String get devicesNotReported => 'Не передаётся тарифом';

  @override
  String get openPlanPortal => 'Открыть портал управления тарифом';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return 'Активных устройств ($online/$limit) больше лимита тарифа';
  }

  @override
  String get quotaForecast => 'Прогноз трафика';

  @override
  String quotaDailyBudget(Object budget) {
    return 'Безопасно до ~$budget/день';
  }

  @override
  String get smartHealthTitle => 'Состояние подключения';

  @override
  String get smartHealthExcellent => 'Отлично';

  @override
  String get smartHealthStable => 'Стабильно';

  @override
  String get smartHealthAttention => 'Требует внимания';

  @override
  String get smartHealthStopped => 'VPN выключен';

  @override
  String get smartSelfHealTitle => 'Автовосстановление сети';

  @override
  String get smartSelfHealDesc =>
      'Очистка DNS, проверка текущего узла и переключение только при сбое';

  @override
  String get smartSelfHealRun => 'Запустить';

  @override
  String get smartSelfHealRunning => 'Проверка...';

  @override
  String get smartHealStartVpnFirst =>
      'Сначала включите VPN для запуска проверки';

  @override
  String get smartHealStepClean => 'Шаг 1/4: Очистка DNS и зависших потоков...';

  @override
  String get smartHealStepProbe => 'Шаг 2/4: Проверка активного узла...';

  @override
  String get smartHealStepFallback => 'Шаг 3/4: Поиск первого рабочего узла...';

  @override
  String get smartHealStepVerify => 'Шаг 4/4: Проверка сессии устройства...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return 'Узел $node работает исправно ($delay)';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return 'Выполнено переключение на узел $node';
  }

  @override
  String get smartHealDoneFailed =>
      'Не удалось проверить узел. Попробуйте обновить подписку.';

  @override
  String get smartFootprintTitle => 'Сессия этого устройства';

  @override
  String get smartFootprintIdle => 'Ожидание (VPN выключен)';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1 узел ($node) · Потоков: $count';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return 'Активно узлов: $nodes (потоков: $count)';
  }

  @override
  String get smartFootprintCleanup => 'Свести потоки к 1 узлу';

  @override
  String get smartFootprintCleanedTip => 'Старые соединения закрыты';

  @override
  String get smartModesSection => 'Умные режимы защиты';

  @override
  String get smartModeSingleDevice => 'Строгий режим 1 устройства';

  @override
  String get smartModeSingleDeviceDesc =>
      '1 узел, закрытие старых потоков и отключение IPv6';

  @override
  String get smartModeSingleDeviceApplied =>
      'Строгий режим 1 устройства применён';

  @override
  String get smartModePrivacyMax => 'Максимальная приватность';

  @override
  String get smartModePrivacyMaxDesc =>
      'Скрытие IP в интерфейсе и защита экрана от снимков';

  @override
  String get smartModePrivacyMaxApplied => 'Максимальная приватность включена';

  @override
  String get smartTopConsumers => 'Крупнейшие потоки сессии';

  @override
  String get smartTopConsumersEmpty => 'Активных потоков пока нет';

  @override
  String get planName => 'Тариф';

  @override
  String subExpiringHoursWarning(Object hours) {
    return 'Срок тарифа истекает примерно через $hours ч. Продлите заранее.';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · Уведомление тарифа';
  }

  @override
  String get smartMultiWebTitle => 'Проверка сайтов и пинга';

  @override
  String get smartMultiWebRunning => 'Проверка нескольких сайтов...';

  @override
  String get smartMultiWebDesc =>
      'Одновременный тест Google, YouTube, TikTok, ChatGPT, GitHub и Discord';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total сайтов доступны · ср. ${avgMs}ms';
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
      'Shizuku не установлен — не требуется при использовании ADB';

  @override
  String get smartSharingTrafficSection => 'Раздача сети и трафик';

  @override
  String get tetherBackendRoot => 'Авто Root (su)';

  @override
  String get quotaDailyBudgetLabel => 'Дневной лимит';

  @override
  String get adbDaemonReadyBadge => 'Фоновый демон готов (4G без Wi-Fi ОК)';

  @override
  String get tetherLegacyAndroidTitle => 'Обнаружен Android 8–10';

  @override
  String get tetherLegacyAndroidDesc =>
      'Раздача через беспроводную отладку требует Android 11+. Используйте Root или LAN-прокси ниже.';

  @override
  String get oemOpenDeveloperOptions => 'Открыть параметры разработчика';

  @override
  String get carrierProbeStatusZeroRated =>
      '0d SIM — обнаружены активные zero-rating опции!';

  @override
  String get carrierProbeEmptyNodes => 'Нет узлов для классификации';

  @override
  String get carrierPlanGenericZero => '0d / Прочие Bug-Host';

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
  String get tetherUpstreamRouteLabel => 'Защита от утечки IP';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return 'VPN зафиксирован ($iface)';
  }

  @override
  String get tetherUpstreamHealing => 'Переподключение VPN-туннеля...';

  @override
  String get tetherUpstreamVerifying => 'Проверка маршрута VPN...';

  @override
  String get bankPrivacyHeroSafeTitle => 'Безопасно для банковских приложений';

  @override
  String get bankPrivacyHeroSafeDesc =>
      'Параметры разработчика, отладка по USB и по Wi-Fi отключены — банки не заблокируют вход.';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return 'Включено флагов отладки: $count';
  }

  @override
  String get bankPrivacyHeroExposedDesc =>
      'Некоторые банковские приложения и кошельки блокируют работу при включённом режиме разработчика или отладке.';

  @override
  String get bankPrivacyChipDev => 'Режим разр.';

  @override
  String get bankPrivacyChipUsb => 'USB-отладка';

  @override
  String get bankPrivacyChipWifi => 'Беспр. ADB';

  @override
  String get bankPrivacyChipHidden => 'Скрыто';

  @override
  String get bankPrivacyChipOn => 'Вкл';

  @override
  String get bankPrivacyControlSection => 'Режим скрытия и права';

  @override
  String get bankPrivacyMasterToggleTitle => 'Скрыть отладку для банков';

  @override
  String get bankPrivacyMasterToggleDescOff =>
      'Включите, чтобы скрыть по выбранному режиму ниже (настройки сохраняются)';

  @override
  String get bankPrivacyMasterToggleDescOn =>
      'Отладка скрыта — выключите в любой момент, чтобы вернуть прежние настройки';

  @override
  String get bankPrivacyCopyAdbTitle => 'Скопировать ADB-команду для ПК';

  @override
  String get bankPrivacyCopyAdbCopied =>
      'ADB-команда скопирована в буфер обмена';

  @override
  String get bankPrivacyHotspotWarnTitle => 'Сейчас активна точка доступа VPN';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Отключение отладки по USB на Android 11+ останавливает службу ADB и может приостановить точку доступа VPN до восстановления.';

  @override
  String get bankPrivacyFlagDevTitle => 'Для разработчиков';

  @override
  String get bankPrivacyFlagUsbTitle => 'Отладка по USB';

  @override
  String get bankPrivacyFlagWifiTitle => 'Беспроводная отладка';

  @override
  String get bankPrivacyBankToolsSection => 'Обход VPN для банков и плитка';

  @override
  String get bankPrivacyBypassBankTitle => 'Пускать банки в обход VPN';

  @override
  String get bankPrivacyBypassBankDesc =>
      'Исключить банковские приложения из VPN, чтобы они не блокировали вход с зарубежных IP';

  @override
  String get bankPrivacyManageAccessTitle =>
      'Настроить доступ приложений через VPN';

  @override
  String get bankPrivacyTileTipTitle => 'Плитка быстрых настроек';

  @override
  String get bankPrivacyTileTipDesc =>
      'Откройте шторку быстрых настроек -> Изменить -> добавьте плитку FlClash для переключения в 1 касание';

  @override
  String get bankPrivacyHotspotShortcutTitle =>
      'Скрыть режим разработчика для банка';

  @override
  String get bankPrivacyHotspotShortcutDescSafe =>
      'Отладка скрыта — можно безопасно открыть банк';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return 'Включено флагов: $count — нажмите, чтобы скрыть перед входом в банк';
  }

  @override
  String get carrierProbeSupportedSimsLabel => 'Поддерживаемые SIM';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'Открыт HTTP 80 (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      'Основной трафик равен 0, но открыт порт HTTP 80 (KLVTLT) — выберите узел WebSocket 80 / KLVTLT';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      'Порт HTTP 80 (KLVTLT) открыт, TLS 443 заблокирован — используйте узлы WebSocket на порту 80';

  @override
  String get bankPrivacyHeroHotspotSafeTitle =>
      'Разраб. скрыт · USB-отладка вкл.';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      'Параметры разработчика и беспроводная отладка скрыты при активной отладке по USB — раздача VPN по Wi-Fi не прерывается.';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      'Разраб. скрыт · USB-отладка оставлена для раздачи VPN (строгие банки могут блокировать)';

  @override
  String get bankPrivacyModeKeepHotspotTitle =>
      'Сохранить USB-отладку · Точка доступа';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      'Оставляет USB-отладку включённой для раздачи VPN по 4G/5G и скрывает только Разраб. и Wi-Fi ADB. Строгие банки могут блокировать.';

  @override
  String get bankPrivacyModeFullTitle => 'Скрыть всё · Строжайшие банки';

  @override
  String get bankPrivacyModeFullDesc =>
      'Отключает Параметры разработчика, USB-отладку и Wi-Fi ADB. Приостанавливает точку доступа ADB до восстановления.';

  @override
  String get bankPrivacyOfflineFullWarnTitle => 'Сейчас 4G/5G без Wi-Fi';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      'Отключение USB-отладки останавливает TCP 5555 на Android 11+. Восстановите при Wi-Fi или используйте LAN Proxy для раздачи.';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return 'Исключено $count банковских приложений из VPN (применено)';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return 'Обход VPN отключён для $count банковских приложений';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      'На тарифе 0₽ оставьте ВЫКЛ. и выберите сервер своей страны, чтобы банк работал через VPN.';

  @override
  String get bankPrivacyHeroDebugOnlyTitle =>
      '2 флага отладки скрыты · Банк готов';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'USB и беспроводная отладка выключены (режим разработчика оставлен) — можно вернуть в 1 касание';

  @override
  String get bankPrivacyModeDebugOnlyTitle =>
      'Скрыть 2 отладки · Оставить разраб. (по умолч.)';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      'Отключает USB и беспроводную отладку для банков, не скрывая меню разработчика. Пауза точки доступа ADB до возврата.';

  @override
  String get bankPrivacyHotspotCompatLabel => 'Точка доступа VPN';

  @override
  String get bankPrivacyHotspotCompatReady => 'Доступна (USB-отладка вкл.)';

  @override
  String get bankPrivacyHotspotCompatPaused => 'На паузе (USB-отладка выкл.)';

  @override
  String get bankPrivacyFlagUsbDescOn =>
      'Включена (нужна для раздачи VPN · выключайте перед строгим банком)';

  @override
  String get bankPrivacyFlagWifiDescOn =>
      'Включена (выключите, чтобы скрыть от банков)';

  @override
  String get bankPrivacyFlagDevDescOn =>
      'Включена (большинство банков допускают при выкл. отладке)';

  @override
  String get bankPrivacyFlagHiddenDesc =>
      'Выключено · Скрыто от банковских приложений';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return 'Выключено и скрыто: $flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return 'Включено: $flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection =>
      'Быстрый запуск банков в 1 касание';

  @override
  String get bankPrivacyQuickLaunchEmpty =>
      'Установленные банковские приложения не найдены';

  @override
  String get bankPrivacyQuickLaunchHint =>
      'Нажмите, чтобы скрыть отладку и сразу открыть';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return 'Показать ещё $count банков';
  }

  @override
  String get bankPrivacyQuickLaunchLess => 'Свернуть список банков';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return 'Отладка скрыта · Открыто $app';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => 'Авто-возврат отладки по таймеру';

  @override
  String get bankPrivacyAutoRestoreOff => 'Выкл';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get bankPrivacyAutoRestoreDesc =>
      'Автоматически возвращает отладку после работы с банком';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return 'Авто-возврат через ~$minutes мин (или нажмите Готово в уведомлении)';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return 'Таймер возврата: $value';
  }

  @override
  String get tetherBankProxySection =>
      'Раздача Wi-Fi для банков (Proxy LAN · Без ADB)';

  @override
  String get tetherBankProxyToggleTitle =>
      'Раздача VPN через HTTP-прокси (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc =>
      'Работает с выключенной отладкой по USB — не конфликтует со строгими банками';

  @override
  String get tetherBankProxyOpenSystemHotspot =>
      'Открыть системную точку доступа';

  @override
  String get tetherBankProxyHideDebugNow =>
      'Скрыть 2 отладки сейчас (оставить Proxy LAN)';

  @override
  String get tetherBankProxyGuideTitle => 'Подключение за 2 шага';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return 'Включите точку доступа системы -> На другом устройстве укажите прокси вручную: $address';
  }

  @override
  String get carrierCustomHostCaptiveWarn =>
      'На порту HTTP 80 обнаружен редирект оператора';

  @override
  String get dashboardCarrierBankTapProbe =>
      'Нажмите для проверки SIM и SNI-хостов';

  @override
  String get bankPrivacyAuditSection => 'Проверка безопасности перед банком';

  @override
  String get bankPrivacyAuditFlagsTitle => 'Отладка по USB и Wi-Fi';

  @override
  String get bankPrivacyAuditFlagsOk => 'Скрыто · безопасно для банков';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return 'Активно флагов: $count · Нажмите, чтобы скрыть';
  }

  @override
  String get bankPrivacyAuditBypassTitle => 'Обход VPN для банков';

  @override
  String get bankPrivacyAuditBypassNone =>
      'Поддерживаемые банковские приложения не найдены';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return 'Банковских приложений напрямую: $bypassed';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return 'В исключениях $bypassed/$total · Нажмите, чтобы добавить';
  }

  @override
  String get bankPrivacyAuditA11yTitle => 'Службы спец. возможностей';

  @override
  String get bankPrivacyAuditA11yOk => '0 сторонних служб · Безопасно';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return 'Включено $count ($names) · Строгие банки могут блокировать';
  }

  @override
  String get bankPrivacyPinShortcutTooltip =>
      'Закрепить безопасный ярлык на рабочем столе';

  @override
  String get bankPrivacyManageCustomAppsTitle => 'Свои безопасные приложения';

  @override
  String get bankPrivacyManageCustomAppsDesc =>
      'Добавить любые приложения в быстрый безопасный запуск';

  @override
  String get bankPrivacyManageCustomAppsSearchHint => 'Название или пакет';

  @override
  String get bankPrivacyManageCustomAppsEmpty =>
      'Подходящих приложений не найдено.';

  @override
  String get tetherBankProxyPacTitle => 'Автонастройка прокси (PAC URL)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return 'PAC URL скопирован: $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'QR-код настройки PAC и инструкция';

  @override
  String get tetherBankProxyPacQrSubtitle =>
      'Авто-DIRECT для LAN и банковских приложений на клиентах';

  @override
  String get tetherBankProxyPacQrDesc =>
      'На iPhone/iPad (Wi-Fi → Прокси → Авто) или ПК вставьте этот URL. Локальная сеть и банки пойдут напрямую автоматически.';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return 'Активное переопределение SNI: $host';
  }

  @override
  String get carrierCustomHostActiveDesc =>
      'Нажмите, чтобы вернуть исходный SNI/Host профиля';

  @override
  String get carrierCustomHostApplyDesc =>
      'Безопасно меняет TLS SNI / WS Host (узлы Reality не трогает)';

  @override
  String get carrierCustomHostRevertedTip =>
      'Профиль возвращён к исходному SNI/Host.';

  @override
  String get bankPrivacyGuardSection => 'Постоянная защита банков';

  @override
  String get bankPrivacyGuardTitle => 'Постоянное уведомление в шторке';

  @override
  String get bankPrivacyGuardDesc =>
      'Всегда показывает статус отладки по USB (1 нажатие для скрытия/возврата) и предупреждает при запуске банка';

  @override
  String get bankPrivacyGuardUsageTitle =>
      'Определять запуск банковских приложений';

  @override
  String get bankPrivacyGuardUsageReady =>
      'Активно · Всплывает кнопка скрытия при открытии банка со включённой отладкой';

  @override
  String get bankPrivacyGuardUsageNeed =>
      'Нажмите, чтобы выдать доступ к статистике использования (ADB или Настройки)';

  @override
  String get bankPrivacyGuardUsageNeedGuard =>
      'Доступ к статистике выдан — нажмите, чтобы включить постоянный мониторинг';

  @override
  String get bankPrivacyGuardNotifPermTitle =>
      'Нужно разрешение на уведомления';

  @override
  String get bankPrivacyGuardNotifPermDesc =>
      'Нажмите, чтобы открыть настройки и разрешить уведомления FlClash';

  @override
  String get bankPrivacyGuardNeedSecureDesc =>
      'Также выдайте разовое разрешение Secure Settings, чтобы отладка отключалась прямо из уведомления';

  @override
  String get coreMemoryMode => 'Лимит памяти ядра';

  @override
  String get coreMemoryModeDesc =>
      'Мягкий лимит памяти Go для защиты VPN от выгрузки системой Android';

  @override
  String get coreMemoryModeLow => 'Экономия (96 МБ)';

  @override
  String get coreMemoryModeBalanced => 'Сбалансированный (160 МБ)';

  @override
  String get coreMemoryModeMaximum => 'Максимум (без лимита)';

  @override
  String get resetCellularIpTitle => 'Сброс 4G/5G IP';

  @override
  String get resetCellularIpDesc =>
      'Переключение авиарежима на ~3с через Shizuku / ADB / Root для смены IP 4G/5G (или мобильных данных при раздаче)';

  @override
  String get resetCellularIpRunning => 'Сброс 4G/5G IP...';

  @override
  String get resetCellularIpDone =>
      'Мобильные данные перезапущены, соединения обновлены.';

  @override
  String get resetCellularIpNeedPrivilege =>
      'Сначала включите Shizuku или беспроводную отладку в меню раздачи.';

  @override
  String get resetCellularIpFailed =>
      'Не удалось автоматически переключить мобильные данные.';

  @override
  String get resetCellularIpConfirmDesc =>
      'Кратковременно включает и выключает авиарежим (~3 с) для получения нового IP 4G/5G и обновления соединений. При активной точке доступа или отладке по Wi-Fi переключаются только мобильные данные. Примечание: при включённом VPN его выходной IP меняется только при смене прокси-узла.';

  @override
  String get resetCellularIpModeAirplane => 'Авиарежим';

  @override
  String get resetCellularIpModeData => 'Мобильные данные';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return 'IP 4G/5G изменён ($mode): $before -> $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return 'Выполнен сброс ($mode), но оператор выдал прежний IP ($ip). Повторите через пару секунд.';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return '4G/5G переподключён ($mode): $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return 'Сброс ($mode) выполнен, ожидание переподключения 4G/5G. Проверьте сигнал.';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return 'Выполнен сброс ($mode) при включённом Wi-Fi; отключите Wi-Fi для проверки и смены 4G/5G IP.';
  }

  @override
  String get resetCellularIpDataOff =>
      'Мобильные данные отключены. Сначала включите 4G/5G.';

  @override
  String get resetCellularIpAirplaneOn =>
      'Включён авиарежим. Отключите его перед сменой IP 4G/5G.';

  @override
  String get dashboardMoveUp => 'Переместить вверх';

  @override
  String get dashboardMoveDown => 'Переместить вниз';

  @override
  String vpnAddress(Object family) {
    return 'CIDR $family';
  }

  @override
  String invalidVpnAddress(Object family) {
    return 'Введите корректный адрес $family и префикс.';
  }

  @override
  String get vpnAddressHint =>
      'Выбирайте адреса за пределами диапазона fake-ip.';

  @override
  String get vpnAddressSpace4 => 'Нужны два узла для IP и DNS (+1).';

  @override
  String get vpnAddressSpace6 => 'DNS (+1) вне подсети.';

  @override
  String get updateInstallPermissionRequired => 'Требуется разрешение';

  @override
  String get updateInstallPermissionDesc =>
      'У FlClash ещё нет разрешения на установку приложений, поэтому Android заблокирует это обновление. Включите «Установка неизвестных приложений» для FlClash в настройках системы, затем вернитесь и установите обновление.';

  @override
  String systemProxyFailed(Object reason) {
    return 'Не удалось настроить системный прокси: $reason';
  }

  @override
  String get decoyEvasionSection => 'Анти-DPI (ложный SNI и фрагментация TLS)';

  @override
  String get decoyEvasionFooter =>
      'Использует decoy222 без root на Android и TransmitFile без прав администратора на Windows. Узлы со spoof сохраняют свои настройки.';

  @override
  String get autoDecoySniTitle => 'Авто-ложный SNI (decoy222)';

  @override
  String get autoDecoySniDesc =>
      'Автоматически отправляет ложный TLS ClientHello с доменом сервера, если он отличается от TLS SNI';

  @override
  String get autoDecoySniEnabledTip => 'Авто-ложный SNI включён';

  @override
  String get autoDecoySniDisabledTip => 'Авто-ложный SNI выключен';

  @override
  String get tlsFragmentTitle => 'Фрагментация TLS ClientHello';

  @override
  String get tlsFragmentDesc =>
      'Разбивает TLS ClientHello на мелкие записи для TCP TLS-узлов без decoy';

  @override
  String get tlsFragmentEnabledTip => 'Фрагментация TLS ClientHello включена';

  @override
  String get tlsFragmentDisabledTip => 'Фрагментация TLS ClientHello выключена';

  @override
  String get customDecoySniLabel => 'Ручной ложный SNI';

  @override
  String get decoyTtlLabel => 'TTL ложного пакета';

  @override
  String get decoyTtlHint => 'Авто (0) или 1-255';

  @override
  String get decoyTtlInvalidTip => 'Введите TTL от 0 (авто) до 255';

  @override
  String get decoyManualApply => 'Применить Анти-DPI';

  @override
  String get decoyManualReset => 'Сбросить';

  @override
  String get decoyManualAppliedTip => 'Ручной ложный SNI и TTL применены';

  @override
  String get decoyManualClearedTip => 'Ручной ложный SNI и TTL очищены';

  @override
  String get decoyTtlNeedsSniTip =>
      'TTL ложного пакета сохранён. Включите авто-SNI или укажите ручной ложный SNI для активации.';

  @override
  String get decoyMethodLabel => 'Метод ложного пакета';

  @override
  String get decoyMethodHello => 'decoy222 (компактный Hello)';

  @override
  String get decoyMethodSwap => 'Swap (полный ClientHello)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      'Разрешает системным приложениям прямой выход (VoWiFi, портал) при IPv6 — не обход банков · Перезапуск VPN';

  @override
  String get subAutoLaunch => 'Запуск после входа в систему · Мгновенно';

  @override
  String get subSilentLaunch => 'Запуск свёрнутым в трей без окна · Мгновенно';

  @override
  String get subAutoRun => 'Автоподключение VPN при открытии · Мгновенно';

  @override
  String get subMinimizeOnExit =>
      'Оставляет VPN работать при закрытии окна · Мгновенно';

  @override
  String get subExcludeRecents =>
      'Скрывает приложение из списка недавних · Мгновенно';

  @override
  String get subNotificationStop =>
      'Кнопка остановки прямо в уведомлении VPN · Мгновенно';

  @override
  String get subAllowLan =>
      'Доступ к HTTP/SOCKS5 прокси в локальной сети · Мгновенно';

  @override
  String get subExternalController =>
      'Локальный REST API для панелей и скриптов · Мгновенно';

  @override
  String get subExternalControllerCors =>
      'Разрешает CORS для веб-панелей · Мгновенно';

  @override
  String get subAuthentication =>
      'Запрашивает логин/пароль для прокси-порта · Мгновенно';

  @override
  String get subTrafficUsage => 'Детальный учёт трафика в SQLite · Мгновенно';

  @override
  String get subFindProcess =>
      'Определяет приложение для правил и статистики · Мгновенно';

  @override
  String get subAutoCloseConnections =>
      'Сбрасывает старые соединения при смене узла · Мгновенно';

  @override
  String get subOnlyStatisticsProxy =>
      'Считает только VPN-трафик в дневном итоге · Мгновенно';

  @override
  String get subCheckCertificate =>
      'Строгая проверка TLS-сертификатов · Мгновенно';

  @override
  String get subAppendSystemDns =>
      'Добавляет системный DNS (возможна утечка) · ~2с';

  @override
  String get subOpenLogs => 'Запись логов для диагностики · Мгновенно';

  @override
  String get subUnifiedDelay =>
      'Измеряет реальный RTT без всплеска TLS · Мгновенно';

  @override
  String get subTcpConcurrent =>
      'Параллельное подключение ко всем IP · Мгновенно';

  @override
  String get subVpnEnable =>
      'Направляет трафик через VPN-туннель · Перезапуск VPN';

  @override
  String get subTunEnable =>
      'Виртуальный адаптер для всех приложений · Мгновенно';

  @override
  String get subVpnSystemProxy =>
      'Объявляет HTTP-прокси вместе с VPN · Перезапуск VPN';

  @override
  String get subDesktopSystemProxy =>
      'Системный прокси для браузеров и приложений · Мгновенно';

  @override
  String get subVpnIpv6 =>
      'IPv6 внутри VPN (отключить для 4G) · Перезапуск VPN';

  @override
  String get subDnsHijacking =>
      'Перехватывает DNS порта 53 от утечек · Перезапуск VPN';

  @override
  String get subBypassPrivateRoute =>
      'Прямой доступ к роутерам и принтерам в LAN · ~2с';

  @override
  String get subPacMode => 'Использует PAC-скрипт для браузера · Мгновенно';

  @override
  String get subDisableKeepAlive => 'Отключает TCP keep-alive · Мгновенно';

  @override
  String get hubTitle => 'Центр';

  @override
  String get hubUtilitiesSection => 'Инструменты';

  @override
  String get hubShareAndPrivilegesSection => 'Sharing & System Privileges';

  @override
  String get hubEssentialsSection => 'Основное';

  @override
  String get hubAdvancedSection => 'Ядро и расширенные';

  @override
  String get expertModeTitle => 'Режим эксперта';

  @override
  String get expertModeDesc => 'Показывает TUN, DNS, MITM, правила и логи';

  @override
  String get expertBadgeLabel => 'Эксперт';

  @override
  String get networkOptimizeTitle => 'Сеть и Anti-DPI';

  @override
  String get networkOptimizeSubtitle =>
      'Режимы сети, Decoy SNI и блокировка рекламы';

  @override
  String get networkModeSection => 'Режим сети (выберите 1)';

  @override
  String get networkModeStandardTitle => 'Стандартный';

  @override
  String get networkModeStandardDesc =>
      'Сохраняет настройки профиля по умолчанию · ~2с';

  @override
  String get networkModeStandardTip => 'Переключено на Стандартный режим';

  @override
  String get networkMode4gTitle => '4G и SIM 0đ';

  @override
  String get networkModeSpeedTitle => 'Ускорение Wi-Fi и ПК';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return 'Decoy $decoy · фрагм. $fragment · обычный $plain';
  }

  @override
  String get dpiAdvancedSection => 'Расширенные настройки DPI';

  @override
  String get dpiDecoySniHint =>
      'SNI-приманка для провайдера (отличается от реального)';

  @override
  String get realSniOverrideHint => 'Реальный SNI для VPN-сервера';

  @override
  String get carrierAssistantTitle => 'Помощник SIM 4G';

  @override
  String get carrierAssistantDesc =>
      'Диагностика SIM, тест хостов и реальный SNI';

  @override
  String get adbSetupTitle => 'Системные права';

  @override
  String get adbSetupDesc =>
      'Настройте один раз для раздачи VPN и защиты банков без Root';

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
  String get tetherLanAndPermissions => 'Прокси LAN и права';

  @override
  String get bankAdvancedFlagsSection => 'Уровень скрытия и флаги системы';

  @override
  String get bankQuickTileHint =>
      'Совет: добавьте плитку защиты банков в быстрые настройки.';

  @override
  String get networkDoctorTitle => 'Диагностика сети';

  @override
  String get networkDoctorDesc => 'Оценка, автопочинка, скорость и утечки';

  @override
  String get serviceUnlockCheckTitle => 'Проверка доступности сервисов';

  @override
  String get serviceUnlockCheckDesc =>
      'Проверяет Google, YouTube, ChatGPT и др.';

  @override
  String get privacySafetyTitle => 'Приватность и безопасность';

  @override
  String get privacySafetyDesc => 'Скрытие IP, защита экрана и 1 устройства';

  @override
  String get singleDeviceGuardLockedTip =>
      'Заблокировано при активной защите 1 устройства.';

  @override
  String get singleDeviceGuardDisabledTip =>
      'Защита 1 устройства отключена, настройки восстановлены.';

  @override
  String get trafficLiveTab => 'Онлайн';

  @override
  String get trafficHistoryTab => 'История';

  @override
  String get trafficRecordingTitle => 'Уровни учёта трафика';

  @override
  String get trafficTierLightTitle => 'Уровень 1 · Лёгкий дневной итог';

  @override
  String get trafficTierLightDesc => 'Минимальная нагрузка; прогноз на 30 дней';

  @override
  String get trafficTierDeepTitle => 'Уровень 2 · Глубокая аналитика SQLite';

  @override
  String get trafficTierDeepDesc =>
      'Записывает proxy + direct по приложениям и доменам';

  @override
  String get trafficSourceLiveHint => 'Данные текущей сессии';

  @override
  String get trafficSourceHistoryHint => 'Источник: SQLite (proxy + direct)';

  @override
  String get proxySettingsTitle => 'Настройки прокси';

  @override
  String get autoFailoverLockedLabel => 'Автосмена заблокирована';

  @override
  String get autoFailoverOnLabel => 'Автосмена включена';

  @override
  String get accessQuickExcludeBanks => 'Исключить банки Вьетнама';

  @override
  String get quickControlTitle => 'Быстрое управление';

  @override
  String get quickControlDpiTitle => 'Сеть и DPI';

  @override
  String get quickControlHotspotTitle => 'Раздача VPN';

  @override
  String get quickControlHotspotLanTitle => 'Точка и LAN';

  @override
  String get quickControlBankTitle => 'Банки';

  @override
  String get quickControlDoctorTitle => 'Диагностика';

  @override
  String get modeExplainRule =>
      'Умный режим: локальное напрямую, остальное через VPN';

  @override
  String get modeExplainGlobal => 'Весь трафик идёт через выбранный узел';

  @override
  String get modeExplainDirect => 'Весь трафик напрямую без VPN';

  @override
  String get onboardingTitle => 'Быстрый старт за 3 шага';

  @override
  String get onboardingStep1Title =>
      '1. Добавьте профиль, Portal или WARP Free';

  @override
  String get onboardingStep2Title => '2. Выберите режим 4G или Стандартный';

  @override
  String get onboardingStep3Title => '3. Нажмите «Подключить» выше';

  @override
  String get trayAutoDecoySni => 'Авто Decoy SNI';

  @override
  String get trayAllowLan => 'Прокси LAN';

  @override
  String get profileSubDetails => 'Тариф, остаток и дневной лимит';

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
  String get oomGuardRootTitle => 'Защита от LMK (Root)';

  @override
  String get oomGuardRootDesc =>
      'Удерживает oom_score_adj = -1000 при включённом экране, чтобы Android не завершал VPN (пишет только при изменении)';

  @override
  String get autoVpnStandbyOnWifi =>
      'Режим ожидания без маршрутов по Wi-Fi (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      'Держит сессию VPN без маршрутов по умолчанию в доверенной Wi-Fi вместо полной остановки службы';

  @override
  String get proxyGroupHighTimeoutTip =>
      'Высокая доля таймаутов в группе — нажмите для повторной проверки';

  @override
  String get certPinSha256 => 'Закрепление TLS-сертификата (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      'Введите корректный 64-символьный SHA-256 отпечаток в hex (допускаются двоеточия и sha256:).';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return 'Пересекается с диапазоном Fake-IP ($pool).';
  }

  @override
  String get tetherModeSelectorTitle => 'Выбор режима раздачи';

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
  String get tetherModeProxyTitle => 'Раздача LAN-прокси (Без Root/ADB)';

  @override
  String get tetherModeProxyDesc =>
      'Share HTTP/SOCKS5 proxy over normal Wi-Fi or Hotspot';

  @override
  String get tetherBadgeReady => 'Готово';

  @override
  String get tetherBadgeAlwaysReady => 'Всегда доступно';

  @override
  String get tetherBadgeActive => 'Активно';

  @override
  String get tetherBadgeNeedAdb => 'Нужен ADB / Shizuku';

  @override
  String get tetherBadgeNeedRoot => 'Нужен Root (su)';

  @override
  String get tetherBadgeNeedAndroid11 => 'Нужен Android 11+';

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
  String get tetherGuideRootRequestBtn => 'Проверить и запросить Root';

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
  String get tetherProxyConfigTitle => 'Настройка LAN-прокси';

  @override
  String get tetherProxyHttpUrl => 'HTTP Proxy URL';

  @override
  String get tetherProxySocksUrl => 'SOCKS5 Proxy URL';

  @override
  String get tetherProxyAuthHint =>
      'Enable authentication so strangers on shared Wi-Fi cannot use your VPN';

  @override
  String get tetherConfigSectionTitle => 'Настройки раздачи';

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
      'Точка доступа Wi-Fi активна · нажмите для управления';

  @override
  String get tetherProxyNeedsVpnBadge => 'Пауза · VPN выкл.';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN выключен — запустите VPN, чтобы открыть порт :$port';
  }

  @override
  String get tetherProxyStartVpnNow => 'Запустить VPN для активации LAN-прокси';

  @override
  String get carrierDoctorPortsGeneralData =>
      'Обычный 4G/5G-интернет активен (TLS 443 и HTTP 80 открыты — отдельный zero-rated хост не требуется)';

  @override
  String get configApplyFailedTip =>
      'Не удалось применить изменения конфигурации';

  @override
  String get tetherProxyHeroSection => 'LAN-прокси (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => 'Статус прав и подключения';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip =>
      'Режим ожидания точки доступа включён — включите точку доступа Android в шторке для раздачи VPN';

  @override
  String get tetherWaitHotspotSharingTip =>
      'VPN-туннель подключён к активной точке доступа Wi-Fi';

  @override
  String get tetherWaitHotspotDisabledTip =>
      'Режим ожидания точки доступа отключён';

  @override
  String get tetherWaitHotspotIdleDesc =>
      'Подготовить раздачу VPN без включения Wi-Fi — автоматически подключится при включении точки доступа Android';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      'Готово · Включите точку доступа Wi-Fi в шторке Android для автоматической раздачи VPN';

  @override
  String get tetherWaitHotspotWaitingVpnDesc =>
      'В ожидании · Включите VPN и точку доступа системы для раздачи';

  @override
  String get tetherWaitHotspotNeedPermDesc =>
      'Ожидание прав — откройте Системные права для восстановления';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      'Пауза на время режима банка · Вернётся в режим ожидания после восстановления отладки (без включения Wi-Fi)';

  @override
  String get tetherStartSystemHotspotNowTitle =>
      'Включить точку доступа Wi-Fi сейчас';

  @override
  String get tetherStartSystemHotspotNowDesc =>
      'Запустить системную точку доступа Wi-Fi и сразу подключить VPN';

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
      'Включите обычную точку доступа Android (без Root/ADB) или подключитесь к той же Wi-Fi';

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
  String get tetherStatusWaitingLanIp => 'Ожидание адреса LAN';

  @override
  String get tetherBadgeNeedLocalNet => 'Нужно разрешение локальной сети';

  @override
  String get tetherReqLocalNetTitle => 'Разрешение локальной сети';

  @override
  String get tetherReqLocalNetMet =>
      'Доступ к устройствам в LAN / точке доступа разрешён';

  @override
  String get tetherReqLocalNetUnmet =>
      'Android 17 блокирует трафик LAN-прокси, пока это разрешение не выдано';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      'Разрешение локальной сети заблокировано. Включите его в О приложении -> Разрешения -> Локальная сеть.';

  @override
  String get tetherProxyWaitIpGuideHint => '<IP точки доступа/Wi-Fi>';

  @override
  String get tetherWaitHotspotArmFailedTip =>
      'Не удалось включить режим ожидания точки доступа. Проверьте права и повторите.';

  @override
  String get tetherVpnNotReadyTip =>
      'VPN ещё запускается или в режиме ожидания. Завершите подключение перед включением Proxy LAN.';

  @override
  String get adbPairedReconnectStatus => 'Сопряжено · Готово к переподключению';

  @override
  String get tetherGuideAdbPairedDesc =>
      'ADB сопряжён и автоматически переподключится при включении раздачи или нажмите для управления.';

  @override
  String get aboutForkEdition => 'Вьетнамский форк';

  @override
  String get aboutPortalTitle => 'Портал загрузок';

  @override
  String get aboutReleasesTitle => 'Релизы и изменения';

  @override
  String get aboutReportIssueTitle => 'Сообщить о проблеме';

  @override
  String get aboutCopyDiagnostics => 'Скопировать диагностику';

  @override
  String get aboutSystemSection => 'Сборка и окружение';

  @override
  String get aboutVersionBuild => 'Версия и сборка';

  @override
  String get aboutPlatformArch => 'Платформа и архитектура';

  @override
  String get aboutCoreEngine => 'Движок ядра';

  @override
  String get aboutReleaseVerify => 'Проверка релиза';

  @override
  String get aboutOtaIntegrity => 'Проверено SHA-256 и TLS';

  @override
  String get aboutCoreConnected => 'Работает';

  @override
  String get aboutCoreConnecting => 'Запуск';

  @override
  String get aboutCoreIdle => 'Ожидание';

  @override
  String get aboutCoreSeparate => 'Отдельный процесс';

  @override
  String get aboutCoreEmbedded => 'Встроенный JNI';

  @override
  String get aboutInstallSetup => 'Установщик';

  @override
  String get aboutInstallPortable => 'Портативная';

  @override
  String get aboutInstallApk => 'Android APK';

  @override
  String get aboutInstallBundle => 'Пакет приложения';

  @override
  String get aboutMaintainerRole =>
      'Сопровождение форка, Smart Hub и сборки для платформ';

  @override
  String get aboutUpstreamRole =>
      'Оригинальный FlClash, ядро Concord и Prism UI';

  @override
  String get aboutTapToCopyHint => 'Нажмите, чтобы скопировать';

  @override
  String get aboutOpenDeveloperMode => 'Открыть режим разработчика';

  @override
  String get aboutFooterNote =>
      'Открытый исходный код GNU GPL-3.0 · Бесплатно и без рекламы';

  @override
  String get aboutQuickPortal => 'Портал';

  @override
  String get aboutQuickChangelog => 'Изменения';

  @override
  String get aboutQuickCopy => 'Копировать';

  @override
  String get subQrTitle => 'QR-карта подписки';

  @override
  String get subQrSubtitle => 'Сохранить QR-карту с названием подписки';

  @override
  String get subQrBadge => 'ПОДПИСКА';

  @override
  String get subQrThemeLight => 'Светлая';

  @override
  String get subQrThemeDark => 'Тёмная';

  @override
  String get subQrThemeAccent => 'Акцент';

  @override
  String get subQrShowHost => 'Показать домен';

  @override
  String get subQrShowPlan => 'Трафик и срок';

  @override
  String get subQrEmbedName => 'Имя внутри QR';

  @override
  String get subQrEditName => 'Изменить имя';

  @override
  String get subQrSaveImage => 'Сохранить QR-фото';

  @override
  String get subQrSaveFile => 'Сохранить как файл';

  @override
  String subQrSavedGallery(String location) {
    return 'QR-карта сохранена в Галерею ($location)';
  }

  @override
  String get subQrSavedFile => 'Изображение QR-карты сохранено';

  @override
  String get subQrSaveFailed => 'Не удалось сохранить QR-изображение';

  @override
  String get subQrScanHint => 'Отсканируйте в FlClash или Clash для импорта';

  @override
  String get subQrScanHintNamed => 'Clash URI · С именем подписки';

  @override
  String get subQrTrafficLabel => 'Трафик';

  @override
  String get subQrExpireLabel => 'Истекает';

  @override
  String get subQrUnlimited => 'Безлимит';

  @override
  String get subQrNameHint => 'Название подписки на карте';
}
