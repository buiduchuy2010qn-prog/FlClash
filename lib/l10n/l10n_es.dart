// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get rule => 'Regla';

  @override
  String get rules => 'Reglas';

  @override
  String get global => 'Global';

  @override
  String get direct => 'Directo';

  @override
  String get dashboard => 'Panel';

  @override
  String get proxies => 'Proxies';

  @override
  String get profile => 'Perfil';

  @override
  String get profiles => 'Perfiles';

  @override
  String get tools => 'Herramientas';

  @override
  String get logs => 'Registros';

  @override
  String get resources => 'Recursos';

  @override
  String get usageDay => 'Día';

  @override
  String get usageWeek => 'Semana';

  @override
  String get usageMonth => 'Mes';

  @override
  String get usageToday => 'Hoy';

  @override
  String get usageYesterday => 'Ayer';

  @override
  String get usageThisWeek => 'Esta semana';

  @override
  String get usageLastWeek => 'Semana pasada';

  @override
  String get usageThisMonth => 'Este mes';

  @override
  String get usageLastMonth => 'Mes pasado';

  @override
  String get usagePrevious => 'Anterior';

  @override
  String get usageNext => 'Siguiente';

  @override
  String get usageProxy => 'Proxy';

  @override
  String get usageApps => 'Aplicaciones';

  @override
  String get usageDomains => 'Dominios';

  @override
  String get usageNodes => 'Nodos';

  @override
  String usageAllDay(Object period) {
    return '$period, todo el día';
  }

  @override
  String usageProxyShare(Object percent) {
    return '$percent % por proxy';
  }

  @override
  String usageLargestShown(Object count) {
    return 'Solo se muestran los $count de mayor uso';
  }

  @override
  String get usageAllApps => 'Todas las aplicaciones';

  @override
  String get usageAllDomains => 'Todos los dominios';

  @override
  String get usageAllNodes => 'Todos los nodos';

  @override
  String get usageAppDetail => 'Detalles de la aplicación';

  @override
  String get usageDomainDetail => 'Detalles del dominio';

  @override
  String get usageNodeDetail => 'Detalles del nodo';

  @override
  String get usageHosts => 'Nombres de host';

  @override
  String usageShare(Object percent) {
    return '$percent % del total';
  }

  @override
  String get usageOff => 'Las estadísticas de tráfico están desactivadas';

  @override
  String get usageOffNotice => 'El tráfico nuevo no se registra';

  @override
  String get usageOffDesc =>
      'Actívalas para registrar el uso por aplicación, dominio y nodo. Los datos se quedan en este dispositivo.';

  @override
  String get usageNotRecording => 'Sin registrar';

  @override
  String get usageNoTraffic => 'Aún no hay tráfico';

  @override
  String get usageTodayNarrow => 'Hoy';

  @override
  String get trafficUsage => 'Uso de tráfico';

  @override
  String get networkSpeed => 'Velocidad de red';

  @override
  String get outboundMode => 'Modo de salida';

  @override
  String get noProfileDirect => 'Sin perfil, todo el tráfico va directo';

  @override
  String get serviceStatus => 'Estado del servicio';

  @override
  String get serviceRestricted => 'Acceso restringido';

  @override
  String get serviceAvailable => 'Disponible';

  @override
  String get serviceUnavailable => 'No disponible';

  @override
  String get serviceFailed => 'Error en la comprobación';

  @override
  String get serviceDisallowedIsp => 'ISP no permitido';

  @override
  String get serviceBlocked => 'Bloqueado';

  @override
  String get serviceUnsupportedRegion => 'Región no compatible';

  @override
  String get serviceOriginalsOnly => 'Solo originales';

  @override
  String get serviceComingSoon => 'Próximamente';

  @override
  String get servicePending => 'Sin comprobar';

  @override
  String get serviceManage => 'Gestionar servicios';

  @override
  String get serviceCheckAll => 'Comprobar todo';

  @override
  String get upload => 'Subida';

  @override
  String get download => 'Descarga';

  @override
  String get usedTraffic => 'Tráfico usado';

  @override
  String get totalTraffic => 'Tráfico total';

  @override
  String get expireTime => 'Fecha de vencimiento';

  @override
  String get nullProfileDesc => 'Añade un perfil para empezar';

  @override
  String get settings => 'Ajustes';

  @override
  String get language => 'Idioma';

  @override
  String get defaultText => 'Predeterminado';

  @override
  String get more => 'Más';

  @override
  String get other => 'Otros';

  @override
  String get about => 'Acerca de';

  @override
  String get en => 'Inglés';

  @override
  String get es => 'Español';

  @override
  String get fr => 'Francés';

  @override
  String get ja => 'Japonés';

  @override
  String get ko => 'Coreano';

  @override
  String get ru => 'Ruso';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => 'Chino simplificado';

  @override
  String get theme => 'Tema';

  @override
  String get extend => 'Extensión';

  @override
  String get runtimeConfig => 'Configuración de ejecución';

  @override
  String get allowLan => 'Permitir LAN';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN solo funciona en modo administrador.';

  @override
  String get minimizeOnExit => 'Minimizar al salir';

  @override
  String get autoLaunch => 'Inicio automático';

  @override
  String get silentLaunch => 'Inicio silencioso';

  @override
  String get autoRun => 'Ejecución automática';

  @override
  String get autoRunDesc =>
      'La ejecución automática inicia el proxy al abrir la app.';

  @override
  String get logcat => 'Logcat';

  @override
  String get logcatDesc =>
      'Si desactivas Logcat, se oculta la entrada de registros.';

  @override
  String get autoCheckUpdate => 'Buscar actualizaciones automáticamente';

  @override
  String get updateChannel => 'Canal de actualización';

  @override
  String get updateChannelStable => 'Estable';

  @override
  String get updateChannelPre => 'Versión preliminar';

  @override
  String get checkCertificate => 'Verificar certificados TLS';

  @override
  String get checkCertificateDesc =>
      'Con la verificación TLS desactivada, las suscripciones y las copias de seguridad quedan expuestas a ataques de intermediario.';

  @override
  String get accessControl => 'Control de acceso';

  @override
  String get edit => 'Editar';

  @override
  String get confirm => 'Confirmar';

  @override
  String get update => 'Actualizar';

  @override
  String get add => 'Añadir';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get seconds => 'segundos';

  @override
  String get qrcode => 'Código QR';

  @override
  String get qrcodeDesc => 'Escanea un código QR para obtener un perfil';

  @override
  String get url => 'URL';

  @override
  String get link => 'Enlace';

  @override
  String get file => 'Archivo';

  @override
  String get name => 'Nombre';

  @override
  String get profileNameNullValidationDesc => 'Introduce el nombre del perfil';

  @override
  String get rename => 'Renombrar';

  @override
  String get profileUrlNullValidationDesc => 'Introduce la URL del perfil';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Introduce una URL de perfil válida';

  @override
  String get autoUpdate => 'Actualización automática';

  @override
  String get autoUpdateInterval => 'Intervalo de actualización automática';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Introduce el intervalo de actualización automática';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Introduce un intervalo válido';

  @override
  String get themeMode => 'Modo del tema';

  @override
  String get themeColor => 'Color del tema';

  @override
  String get preview => 'Vista previa';

  @override
  String get auto => 'Automático';

  @override
  String get light => 'Claro';

  @override
  String get dark => 'Oscuro';

  @override
  String get importFromLink => 'Importar desde enlace';

  @override
  String get sendFromPhone => 'Enviar desde el teléfono';

  @override
  String get sendFromPhoneTip =>
      'Escanea el código con la cámara del teléfono y pega el enlace en la página que se abre. Ambos dispositivos deben estar en la misma red.';

  @override
  String get sendFromPhoneNoNetwork =>
      'Este dispositivo no está conectado a una red local';

  @override
  String get sendFromPhonePermissionDenied =>
      'Para recibir un enlace desde el teléfono, FlClash necesita el permiso Dispositivos cercanos, que le da acceso a la red local. Actívalo en los ajustes de la aplicación.';

  @override
  String get sendFromPhonePageTitle => 'Enviar un enlace a FlClash';

  @override
  String get sendFromPhonePageHint =>
      'Enlace de suscripción o enlace para compartir un proxy';

  @override
  String get send => 'Enviar';

  @override
  String get sendFromPhonePageSent =>
      'Enviado. Confirma la importación en el otro dispositivo.';

  @override
  String get sendFromPhoneConfirmTitle =>
      '¿Importar el enlace enviado desde el teléfono?';

  @override
  String get shareQrcodeTip =>
      'Escanea con FlClash en otro dispositivo para importar este perfil.';

  @override
  String get qrcodeTooLongTip =>
      'Este enlace es demasiado largo para un código QR. Usa Copiar enlace.';

  @override
  String get submit => 'Enviar';

  @override
  String createProfileFromUrlTip(Object url) {
    return '¿Quieres crear un perfil a partir de $url?';
  }

  @override
  String get create => 'Crear';

  @override
  String get pleaseUploadValidQrcode => 'Sube un código QR válido';

  @override
  String get blacklistMode => 'Modo lista negra';

  @override
  String get whitelistMode => 'Modo lista blanca';

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get cancelSelectAll => 'Deseleccionar todo';

  @override
  String get appAccessControl => 'Control de acceso de apps';

  @override
  String get accessControlAllowDesc =>
      'Solo las apps seleccionadas usan la VPN';

  @override
  String get accessControlNotAllowDesc =>
      'Las apps seleccionadas quedan excluidas de la VPN';

  @override
  String get accessControlDisabledDesc =>
      'El control de acceso de apps está desactivado';

  @override
  String accessControlSelectedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionadas',
      one: '$count seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get port => 'Puerto';

  @override
  String get logLevel => 'Nivel de registro';

  @override
  String get show => 'Mostrar';

  @override
  String get exit => 'Salir';

  @override
  String get systemProxy => 'Proxy del sistema';

  @override
  String get safeMode => 'Modo seguro';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (Modo seguro)';
  }

  @override
  String get project => 'Proyecto';

  @override
  String get core => 'Núcleo';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => 'Animación de pestañas';

  @override
  String get desc =>
      'Un cliente proxy multiplataforma basado en el núcleo Concord, sencillo de usar, de código abierto y sin anuncios.';

  @override
  String get startVpn => 'Iniciando VPN…';

  @override
  String get stopVpn => 'Deteniendo VPN…';

  @override
  String get compatible => 'Modo de compatibilidad';

  @override
  String get notSelectedTip =>
      'No se puede seleccionar el grupo de proxies actual';

  @override
  String get changeProxyFailedTip =>
      'No se pudo cambiar de proxy; se ha restaurado la selección anterior';

  @override
  String get databaseWriteFailedTip =>
      'No se pudo guardar el cambio; se ha revertido';

  @override
  String get tip => 'Consejo';

  @override
  String get account => 'Cuenta';

  @override
  String get backup => 'Copia de seguridad';

  @override
  String get backupSuccess => 'Copia de seguridad completada';

  @override
  String get noInfo => 'Sin información';

  @override
  String get pleaseBindWebDAV => 'Vincula WebDAV';

  @override
  String get bind => 'Vincular';

  @override
  String get connectivity => 'Conectividad: ';

  @override
  String get webDAVConfiguration => 'Configuración de WebDAV';

  @override
  String get address => 'Dirección';

  @override
  String get addressTip => 'Introduce una dirección WebDAV válida';

  @override
  String get password => 'Contraseña';

  @override
  String get authentication => 'Autenticación';

  @override
  String get authenticationSystemProxyDesc =>
      'El proxy del sistema no se aplica mientras la autenticación esté activada.';

  @override
  String get checkUpdate => 'Buscar actualizaciones';

  @override
  String get discoverNewVersion => 'Nueva versión disponible';

  @override
  String get checkUpdateError => 'La app ya está actualizada';

  @override
  String get goDownload => 'Descargar';

  @override
  String get unknown => 'Desconocido';

  @override
  String get country => 'Región';

  @override
  String get search => 'Buscar';

  @override
  String get allowBypass => 'Permitir que las apps eludan la VPN';

  @override
  String get externalController => 'Controlador externo';

  @override
  String get externalControllerDesc =>
      'El controlador externo escucha en el puerto 9090.';

  @override
  String get externalControllerSecret => 'Clave del controlador externo';

  @override
  String get externalControllerCors => 'Permitir acceso de origen cruzado';

  @override
  String get externalControllerCorsDesc =>
      'Los paneles web pueden conectarse desde otros sitios.';

  @override
  String get ipv6Desc =>
      'El tráfico IPv6 solo se recibe mientras IPv6 esté activado.';

  @override
  String get app => 'App';

  @override
  String get general => 'General';

  @override
  String get startupAndBackground => 'Inicio y segundo plano';

  @override
  String get logsAndDiagnostics => 'Registros y diagnóstico';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => 'Latencia unificada';

  @override
  String get tcpConcurrent => 'TCP concurrente';

  @override
  String get requests => 'Solicitudes';

  @override
  String get recentRequests => 'Solicitudes recientes';

  @override
  String get alwaysFindProcess => 'Buscar siempre el proceso';

  @override
  String get init => 'Inicio';

  @override
  String get infiniteTime => 'No caduca';

  @override
  String get connections => 'Conexiones';

  @override
  String get liveConnections => 'Conexiones activas';

  @override
  String get speed => 'Velocidad';

  @override
  String get closeActiveConnections => 'Cerrar todas las conexiones activas';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¿Cerrar las $count conexiones activas? Las apps que las usan se vuelven a conectar solas, pero las descargas y llamadas en curso pueden cortarse.',
      one:
          '¿Cerrar la conexión activa? La app que la usa se vuelve a conectar sola, pero una descarga o llamada en curso puede cortarse.',
    );
    return '$_temp0';
  }

  @override
  String get connectionsAll => 'Todas';

  @override
  String get connectionsActive => 'Activas';

  @override
  String get connectionsFailed => 'Fallidas';

  @override
  String get connectionsDecrypted => 'Descifradas';

  @override
  String get connectionRuleGlobal => 'Modo global';

  @override
  String get connectionRuleNone => 'Sin regla';

  @override
  String get failureRefused => 'Rechazada';

  @override
  String get failureUnreachable => 'Inalcanzable';

  @override
  String get failureDns => 'Error de DNS';

  @override
  String get dnsNoSuchDomain => 'El dominio no existe';

  @override
  String get dnsServerFailure => 'Fallo del servidor ascendente';

  @override
  String get dnsRefused => 'Rechazada por el servidor ascendente';

  @override
  String get dnsTimedOut => 'La consulta agotó el tiempo';

  @override
  String get dnsBlockedByRule => 'Bloqueada por una regla';

  @override
  String get failureHandshake => 'Error de negociación';

  @override
  String get failureOther => 'Otro error';

  @override
  String get connectionClosed => 'Cerrada';

  @override
  String get timeline => 'Cronología';

  @override
  String get connectionInfo => 'Información';

  @override
  String get decryption => 'Descifrado';

  @override
  String connectionRuleIndex(Object number) {
    return 'n.º $number';
  }

  @override
  String get handshake => 'Negociación';

  @override
  String get now => 'Ahora';

  @override
  String get mitmCertificateRefused => 'El cliente rechazó el certificado';

  @override
  String get connectionEndLocal => 'Cerrada localmente';

  @override
  String get connectionEndRemote => 'Cerrada por el remoto';

  @override
  String get connectionEndFinished => 'Terminada';

  @override
  String get connectionEndReset => 'Restablecida';

  @override
  String get connectionEndCore => 'Cerrada por el Core';

  @override
  String get fakeIpMapping => 'Asignación fake-ip';

  @override
  String get dnsFromHosts => 'Desde hosts';

  @override
  String get condition => 'Condición';

  @override
  String get addCondition => 'Añadir condición';

  @override
  String get conditionField => 'Campo';

  @override
  String get conditionContains => 'Contiene';

  @override
  String get conditionEquals => 'Igual a';

  @override
  String get conditionTip =>
      'Las condiciones de un mismo campo se cumplen con una de ellas; las de campos distintos, todas. La búsqueda admite la misma forma, como host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'No contiene';

  @override
  String get conditionNotEquals => 'Distinto de';

  @override
  String get editCondition => 'Editar condición';

  @override
  String conditionValuesIn(String field) {
    return '$field en la lista';
  }

  @override
  String conditionShows(String count) {
    return 'Conexiones mostradas: $count';
  }

  @override
  String get conditionRows => 'Una por fila, todas las filas';

  @override
  String get clearAll => 'Borrar todo';

  @override
  String get conditionOr => 'o';

  @override
  String get selectConnection => 'Selecciona una conexión';

  @override
  String get selectConnectionHint =>
      'Aquí aparecerán su cronología, sus solicitudes HTTP y los datos de la conexión';

  @override
  String get selectDnsQuery => 'Selecciona una consulta';

  @override
  String get selectDnsQueryHint =>
      'Aquí aparecerán las respuestas, el servidor ascendente y las conexiones relacionadas';

  @override
  String get relatedConnections => 'Conexiones relacionadas';

  @override
  String get upstream => 'Servidor ascendente';

  @override
  String get dnsQueryFields => 'Consulta';

  @override
  String dnsQueryAskedBy(String initiator) {
    return 'Solicitada por $initiator';
  }

  @override
  String get dnsConditionTip =>
      'Las condiciones de un mismo campo se cumplen con una de ellas; las de campos distintos, todas.';

  @override
  String dnsConditionValuesIn(String field) {
    return '$field en la lista';
  }

  @override
  String dnsConditionShows(String count) {
    return 'Consultas mostradas: $count';
  }

  @override
  String get connectionPath => 'Ruta';

  @override
  String get processPath => 'Ruta del proceso';

  @override
  String get proxyNode => 'Nodo';

  @override
  String get closingTime => 'Cerrada a las';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Solo esta app';

  @override
  String get onlyThisDomain => 'Solo este dominio';

  @override
  String get hideThisHost => 'Ocultar este host';

  @override
  String get copySummary => 'Copiar resumen';

  @override
  String get copyDomain => 'Copiar dominio';

  @override
  String get copyAnswers => 'Copiar respuestas';

  @override
  String get viewHttp => 'Ver HTTP';

  @override
  String get inbound => 'Entrada';

  @override
  String get intranetIP => 'IP de intranet';

  @override
  String get view => 'Ver';

  @override
  String get cut => 'Cortar';

  @override
  String get copy => 'Copiar';

  @override
  String get clipboardWriteFailed =>
      'No se pudo copiar al portapapeles. Puede que la selección sea demasiado grande';

  @override
  String get paste => 'Pegar';

  @override
  String get testUrl => 'URL de prueba';

  @override
  String get delayTestTimeout => 'Tiempo de espera de la prueba de latencia';

  @override
  String get sync => 'Sincronizar';

  @override
  String get exclude => 'Ocultar de aplicaciones recientes';

  @override
  String get compact => 'Compacto';

  @override
  String get tab => 'Pestaña';

  @override
  String get list => 'Lista';

  @override
  String get delay => 'Latencia';

  @override
  String get style => 'Estilo';

  @override
  String get size => 'Tamaño';

  @override
  String get sort => 'Ordenar';

  @override
  String get columns => 'Columnas';

  @override
  String get proxyGroup => 'Grupo de proxies';

  @override
  String get go => 'Ir';

  @override
  String get externalLink => 'Enlace externo';

  @override
  String get otherContributors => 'Otros colaboradores';

  @override
  String get appIconDesign => 'Diseño del icono de la app';

  @override
  String get autoCloseConnections => 'Cerrar conexiones automáticamente';

  @override
  String get onlyStatisticsProxy => 'Contar solo el tráfico del proxy';

  @override
  String get showNotificationStopAction =>
      'Botón de detener en la notificación';

  @override
  String get pureBlackMode => 'Modo negro puro';

  @override
  String get sidebar => 'Barra lateral';

  @override
  String get backgroundBlur => 'Desenfoque de fondo';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get keepAliveIntervalDesc => 'Intervalo de keep-alive TCP';

  @override
  String get entries => ' entradas';

  @override
  String get local => 'Local';

  @override
  String get remote => 'Remoto';

  @override
  String get mode => 'Modo';

  @override
  String get time => 'Hora';

  @override
  String get source => 'Origen';

  @override
  String get action => 'Acción';

  @override
  String get intelligentSelected => 'Selección inteligente';

  @override
  String get clipboardImport => 'Importar desde el portapapeles';

  @override
  String get clipboardNoPackageNames =>
      'No hay nombres de paquete válidos en el portapapeles';

  @override
  String get clipboardExport => 'Exportar al portapapeles';

  @override
  String get layout => 'Diseño';

  @override
  String get tight => 'Ajustado';

  @override
  String get standard => 'Estándar';

  @override
  String get ultra => 'Ultra';

  @override
  String get loose => 'Amplio';

  @override
  String get profilesSort => 'Ordenar perfiles';

  @override
  String get start => 'Iniciar';

  @override
  String get runTime => 'Tiempo de ejecución';

  @override
  String get stop => 'Detener';

  @override
  String get key => 'Clave';

  @override
  String get value => 'Valor';

  @override
  String get options => 'Opciones';

  @override
  String get enabled => 'Activado';

  @override
  String get disabled => 'Desactivado';

  @override
  String get loopback => 'Exención de loopback de UWP';

  @override
  String get providers => 'Recursos externos';

  @override
  String get proxyProviders => 'Proveedores de proxies';

  @override
  String get ruleProviders => 'Proveedores de reglas';

  @override
  String get providerUrlTip => 'Solo se admiten proveedores remotos';

  @override
  String get ruleSetEmptyTip =>
      'El conjunto de reglas no tiene entradas utilizables';

  @override
  String get ruleSetMixedTip =>
      'El conjunto de reglas mezcla dominios y rangos de IP, por lo que no se puede determinar su tipo';

  @override
  String get ruleSetInvalidTip => 'No se puede leer este archivo mrs';

  @override
  String get subscriptionInfo => 'Información de la suscripción';

  @override
  String get server => 'Servidor';

  @override
  String get ntpInterval => 'Intervalo de sincronización (minutos)';

  @override
  String get dialerProxy => 'Proxy de marcación';

  @override
  String get writeToSystem => 'Escribir en el sistema';

  @override
  String get writeToSystemDesc =>
      'Escribir en el sistema no tiene efecto en Android.';

  @override
  String get sniffer => 'Sniffer';

  @override
  String get overrideDestination => 'Sobrescribir destino';

  @override
  String get forceDnsMapping => 'Forzar mapeo DNS';

  @override
  String get parsePureIp => 'Analizar IP pura';

  @override
  String get forceDomain => 'Forzar dominios';

  @override
  String get forceDomainDesc =>
      'Los dominios forzados también se analizan; las demás conexiones que ya tienen dominio se dejan como están.';

  @override
  String get skipDomain => 'Omitir dominios';

  @override
  String get skipSrcAddress => 'Omitir direcciones de origen';

  @override
  String get skipDstAddress => 'Omitir direcciones de destino';

  @override
  String get sniffProtocols => 'Protocolos';

  @override
  String get ports => 'Puertos';

  @override
  String get overrideEntries => 'Entradas de sobrescritura';

  @override
  String get addOverrideEntry => 'Añadir entrada de sobrescritura';

  @override
  String get dnsOverrideDesc =>
      'Las entradas añadidas sustituyen el DNS de los perfiles de URL y de archivo.';

  @override
  String get settingEntries => 'ajustes';

  @override
  String get addSettingEntry => 'Añadir ajuste';

  @override
  String get profileSettingsDesc =>
      'Se aplica solo a este perfil; lo que no añadas usa su valor predeterminado.';

  @override
  String get healthCheck => 'Comprobación de estado';

  @override
  String get discardChanges => '¿Descartar los cambios?';

  @override
  String get quickEdit => 'Edición rápida';

  @override
  String get status => 'Estado';

  @override
  String get statusDesc => 'Con DNS desactivado, se usa el DNS del sistema.';

  @override
  String get respectRules => 'Respetar reglas';

  @override
  String get respectRulesDesc =>
      'Respetar reglas requiere un Proxy Server Nameserver.';

  @override
  String get dnsMode => 'Modo DNS';

  @override
  String get fakeipRange => 'Rango Fake-IP';

  @override
  String get fakeipFilter => 'Filtro Fake-IP';

  @override
  String get useHosts => 'Usar hosts';

  @override
  String get useSystemHosts => 'Usar hosts del sistema';

  @override
  String get fallbackFilter => 'Filtro de respaldo';

  @override
  String get domain => 'Dominio';

  @override
  String get listenRoutingMark => 'Marca de enrutamiento de escucha';

  @override
  String get listenRoutingMarkDesc =>
      'La marca de enrutamiento de escucha solo funciona en Linux.';

  @override
  String get ipv6Timeout => 'Tiempo de espera IPv6 (ms)';

  @override
  String get cacheAlgorithm => 'Algoritmo de caché';

  @override
  String get cacheMaxSize => 'Tamaño de caché';

  @override
  String get fakeipRange6 => 'Rango Fake-IP (IPv6)';

  @override
  String get fakeipFilterMode => 'Modo de filtro Fake-IP';

  @override
  String get fakeipTtl => 'TTL de Fake-IP';

  @override
  String get reset => 'Restablecer';

  @override
  String get actionView => 'Mostrar/Ocultar';

  @override
  String get actionStart => 'Iniciar/Detener';

  @override
  String get actionMode => 'Cambiar modo';

  @override
  String get actionProxy => 'Proxy del sistema';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Modo regla';

  @override
  String get actionGlobalMode => 'Modo global';

  @override
  String get actionDirectMode => 'Modo directo';

  @override
  String get actionDelayTest => 'Probar la latencia de todos';

  @override
  String get actionUpdateProfiles => 'Actualizar perfiles';

  @override
  String get disclaimer => 'Aviso legal';

  @override
  String get disclaimerDesc =>
      'Antes de usar FlClash («el Software»), lee atentamente esta declaración y asegúrate de entenderla. Tocar «Aceptar» significa que has leído y entendido lo que sigue. Si no quieres continuar, toca «Salir».';

  @override
  String get disclaimerSoftwareTitle => 'Naturaleza del software';

  @override
  String get disclaimerSoftwareContent =>
      'El Software es un cliente proxy de red de código abierto basado en el núcleo Concord. Solo ofrece herramientas locales como la gestión de configuración, el enrutamiento basado en reglas y el reenvío de tráfico.';

  @override
  String get disclaimerNoServiceStatement =>
      'El Software en sí no proporciona ningún servidor proxy, nodo, suscripción ni servicio de acceso a la red, y no mantiene ninguna relación de asociación, representación ni garantía con ningún proveedor de dichos servicios.';

  @override
  String get disclaimerUsageTitle => 'Sobre el uso';

  @override
  String get disclaimerUsageContent =>
      'Cualquier actividad comercial que alguien realice con el Software, incluida la distribución de pago, la venta en paquete o su uso como parte de un servicio comercial, no tiene relación con los desarrolladores del Software, que no la respaldan, apoyan ni garantizan.\n\nEres responsable de cumplir las leyes del país o región donde te encuentres y asumes las consecuencias de cualquier uso ilegal del Software.';

  @override
  String get disclaimerResponsibilityTitle => 'Tu responsabilidad';

  @override
  String get disclaimerResponsibilityContent =>
      'Eres responsable de asegurarte de que el uso del Software sea legal donde vives, y asumes tú solo la responsabilidad legal de todo lo que hagas con él y de sus consecuencias.\n\nLas suscripciones, los nodos y las configuraciones que importas son decisión tuya. Que su origen sea legal, su contenido seguro y su servicio fiable es un asunto entre tú y sus proveedores.';

  @override
  String get disclaimerThirdPartyTitle => 'Contenido de terceros';

  @override
  String get disclaimerThirdPartyContent =>
      'Los enlaces de suscripción, los archivos de configuración, los conjuntos de reglas, los scripts, los recursos externos y los enlaces externos los proporcionan terceros. Los desarrolladores no pueden revisar ni garantizar, ni lo hacen, su legalidad, exactitud, seguridad o disponibilidad.\n\nCualquier fuga de datos, pérdida económica, bloqueo de cuenta u otra pérdida causada por contenido de terceros debe resolverse entre tú y el tercero; los desarrolladores no asumen ninguna responsabilidad por ello.';

  @override
  String get disclaimerWarrantyTitle => 'Sin garantía';

  @override
  String get disclaimerWarrantyContent =>
      'El Software se proporciona “tal cual” y “según disponibilidad”, sin garantía de ningún tipo, expresa o implícita, incluidas, entre otras, las garantías de comerciabilidad, idoneidad para un fin concreto, no infracción, disponibilidad ininterrumpida, ausencia de errores o ausencia de vulnerabilidades de seguridad.\n\nLos desarrolladores no garantizan que el Software satisfaga tus necesidades ni que funcione sin interrupciones ni errores.';

  @override
  String get disclaimerLiabilityTitle => 'Limitación de responsabilidad';

  @override
  String get disclaimerLiabilityContent =>
      'En la máxima medida permitida por la ley aplicable, ni los desarrolladores ni ningún colaborador serán responsables de ningún daño directo, indirecto, incidental, especial, punitivo o emergente derivado del uso o de la imposibilidad de usar el Software, incluidos, entre otros, la pérdida de datos, los daños al dispositivo, los fallos de red, la interrupción de la actividad, el lucro cesante o cualquier disputa legal resultante, incluso si se les hubiera advertido de la posibilidad de tales daños.';

  @override
  String get disclaimerPrivacyTitle => 'Recopilación de datos y privacidad';

  @override
  String get disclaimerPrivacyContent =>
      'El Software no recopila ni sube tus URL de suscripción, los detalles de los nodos, el contenido de las configuraciones, los sitios web visitados, los registros de conexión, el contenido del tráfico ni los registros. Estos datos permanecen en tu dispositivo y los desarrolladores no tienen acceso a ellos.\n\nEl Software solo accede a la red cuando usas una función que lo necesita, como obtener la URL de suscripción que indicaste al actualizar un perfil o conectarse a GitHub al buscar actualizaciones.\n\nEl Software no incluye ningún servicio de analítica ni de informes de fallos en ninguna plataforma.';

  @override
  String get disclaimerLicenseTitle => 'Licencia de código abierto';

  @override
  String get disclaimerLicenseContent =>
      'El Software es de código abierto bajo la licencia GPL-3.0. Según esa licencia puedes ejecutarlo, estudiarlo, modificarlo y distribuirlo; al distribuir el Software o una versión modificada, debes proporcionar también su código fuente bajo GPL-3.0 y conservar los avisos de derechos de autor originales.\n\nLos componentes de terceros del Software, incluido el núcleo Concord, siguen sus propias licencias. Los autores originales no son responsables de los problemas de las versiones modificadas o distribuidas por otros.';

  @override
  String get disclaimerChangesTitle => 'Cambios en esta declaración';

  @override
  String get disclaimerChangesContent =>
      'Esta declaración puede revisarse en versiones posteriores; cada versión incluye la que le corresponde.';

  @override
  String get disclaimerAcceptTitle =>
      'Relación con la licencia de código abierto';

  @override
  String get disclaimerAcceptContent =>
      'Esta declaración explica la naturaleza, los riesgos y las responsabilidades del uso del Software. No es un término adicional a la GPL-3.0 ni limita ninguno de los derechos que esa licencia te otorga, incluidos los de ejecutar, copiar, modificar y distribuir el Software. Si ambas difieren, prevalece la GPL-3.0.';

  @override
  String get disclaimerRestateTitle => 'Repite la declaración';

  @override
  String get disclaimerRestateTip =>
      'Para confirmar que lo entiendes, escribe la siguiente declaración completa en el campo de abajo:';

  @override
  String get disclaimerRestateHint => 'Escribe la declaración anterior';

  @override
  String get disclaimerRestateMismatch => 'No coincide con la declaración';

  @override
  String get disclaimerAcknowledgeTitle => 'Confirma la declaración';

  @override
  String get disclaimerAcknowledgeTip =>
      'Para confirmar que lo entiendes, lee la siguiente declaración y marca la casilla de abajo:';

  @override
  String get disclaimerAcknowledgeLabel =>
      'He leído y entiendo esta declaración';

  @override
  String get agree => 'Aceptar';

  @override
  String get hotkeyManagement => 'Gestión de atajos';

  @override
  String get hotkeyDesc =>
      'Los atajos globales funcionan incluso con la ventana oculta. Toca una acción para grabar su combinación de teclas.';

  @override
  String get hotkeyNotSet => 'Sin asignar';

  @override
  String get pressKeyboard => 'Pulsa una combinación de teclas';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Incluye al menos una de estas teclas: $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Ya lo usa “$action”. Al guardar, pasará a este.';
  }

  @override
  String get hotkeyUnavailable =>
      'No registrado; puede que otra app lo esté usando';

  @override
  String get remove => 'Quitar';

  @override
  String get noNetwork => 'Sin red';

  @override
  String get exportLogs => 'Exportar registros';

  @override
  String get exportSuccess => 'Exportación completada';

  @override
  String get iconStyle => 'Estilo de icono';

  @override
  String get iconStyleFilled => 'Relleno';

  @override
  String get iconStylePlain => 'Simple';

  @override
  String get iconStyleHidden => 'Oculto';

  @override
  String get filter => 'Filtro';

  @override
  String get hideTimeoutProxies => 'Ocultar proxies sin respuesta';

  @override
  String get network => 'Red';

  @override
  String get bypassDomain => 'Dominios excluidos';

  @override
  String get pacMode => 'Modo PAC';

  @override
  String get pacScript => 'Script PAC';

  @override
  String get bypassDomainDesc =>
      'Los dominios excluidos solo se aplican mientras el proxy del sistema esté activado.';

  @override
  String get bypassLocalWindowsOnly =>
      'Solo Windows: nombres de host sin punto';

  @override
  String get resetTip => '¿Seguro que quieres restablecer?';

  @override
  String get icon => 'Icono';

  @override
  String get noData => 'Sin datos';

  @override
  String get fontFamily => 'Familia de fuente';

  @override
  String get installedFonts => 'Fuentes instaladas';

  @override
  String get toggle => 'Alternar';

  @override
  String get system => 'Sistema';

  @override
  String get routeAddress => 'Direcciones de ruta';

  @override
  String get interfaceNameMode => 'Interfaz de salida';

  @override
  String get interfaceNameModeClear => 'Ninguna';

  @override
  String get interfaceNameModeFollow => 'Seguir configuración';

  @override
  String get interfaceNameModeCustom => 'Personalizada';

  @override
  String get interfaceName => 'Nombre de interfaz';

  @override
  String get copyEnvVar => 'Copiar variables de entorno';

  @override
  String get memoryInfo => 'Información de memoria';

  @override
  String get total => 'Total';

  @override
  String get releaseMemory => 'Liberar memoria';

  @override
  String get memoryCoreHeapInuse => 'Heap en uso';

  @override
  String get memoryCoreHeapIdle => 'Heap inactivo';

  @override
  String get memoryCoreStack => 'Pilas de goroutines';

  @override
  String get memoryCoreRuntime => 'Sobrecarga del runtime';

  @override
  String get memoryCoreNotRunning => 'El núcleo no se está ejecutando';

  @override
  String get memoryAppResident => 'Memoria residente';

  @override
  String get memoryAppShared => 'App y compartida';

  @override
  String get memoryEstimateDesc =>
      'Estimado a partir de la memoria residente del proceso; puede diferir de lo que indica el sistema.';

  @override
  String get memoryEstimateSharedDesc =>
      'El núcleo se ejecuta dentro del proceso de la app. Su parte se estima a partir de las estadísticas del runtime, y el resto cuenta como memoria de la app y compartida.';

  @override
  String get memoryReleased => 'Memoria liberada';

  @override
  String memoryReleasedSize(Object size) {
    return 'Liberado: $size';
  }

  @override
  String get releaseMemoryFailed => 'No se pudo liberar la memoria';

  @override
  String get dialog => 'Diálogo';

  @override
  String get cancel => 'Cancelar';

  @override
  String get fileIsUpdate =>
      'El archivo se ha modificado. ¿Guardar los cambios?';

  @override
  String get profileHasUpdate =>
      'El perfil se ha modificado. ¿Desactivar la actualización automática?';

  @override
  String get hasCacheChange => '¿Guardar los cambios en la caché?';

  @override
  String get copySuccess => 'Copiado correctamente';

  @override
  String get copyLink => 'Copiar enlace';

  @override
  String get exportFile => 'Exportar archivo';

  @override
  String get cacheCorrupt => 'La caché está dañada. ¿Borrarla?';

  @override
  String get detectionTip =>
      'Depende de una API de terceros; solo con fines informativos';

  @override
  String get listen => 'Escucha';

  @override
  String get undo => 'Deshacer';

  @override
  String get redo => 'Rehacer';

  @override
  String get lineWrap => 'Ajuste de línea';

  @override
  String get none => 'Ninguno';

  @override
  String get advancedConfig => 'Configuración avanzada';

  @override
  String get addRule => 'Añadir regla';

  @override
  String get content => 'Contenido';

  @override
  String get ruleTarget => 'Destino de la regla';

  @override
  String get exitDefault => 'Predeterminado';

  @override
  String get customExit => 'Salida personalizada';

  @override
  String get inputExitName => 'Introduce el nombre de la salida';

  @override
  String get scriptFailed => 'El script falló';

  @override
  String get noResolve => 'No resolver IP';

  @override
  String get saveChanges => '¿Guardar los cambios?';

  @override
  String get applyNow => 'Aplicar ahora';

  @override
  String get applied => 'Aplicado';

  @override
  String get cannotSave => 'No se puede guardar';

  @override
  String get navigationBarStyle => 'Barra inferior';

  @override
  String get floating => 'Flotante';

  @override
  String get docked => 'Fija';

  @override
  String get slide => 'Deslizar';

  @override
  String get fade => 'Fundido';

  @override
  String get pureBlack => 'Negro puro';

  @override
  String get customColor => 'Color personalizado';

  @override
  String get colorStyle => 'Estilo de color';

  @override
  String get grid => 'Cuadrícula';

  @override
  String get spectrum => 'Espectro';

  @override
  String get sliders => 'Reguladores';

  @override
  String get hue => 'Tono';

  @override
  String get saturation => 'Saturación';

  @override
  String get brightness => 'Brillo';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Monocromo';

  @override
  String get vividStyle => 'Vivo';

  @override
  String get tintedStyle => 'Tintado';

  @override
  String get softStyle => 'Suave';

  @override
  String get developerMode => 'Modo desarrollador';

  @override
  String get developerModeEnableTip => 'El modo desarrollador está activado.';

  @override
  String get messageTest => 'Prueba de mensaje';

  @override
  String get messageTestTip => 'Esto es un mensaje.';

  @override
  String get crashTest => 'Prueba de fallo';

  @override
  String get crashDetected => 'Fallo detectado';

  @override
  String crashDetectedTip(Object name) {
    return 'La app no pudo terminar de iniciarse dos veces seguidas. Para romper el ciclo, se ha deseleccionado el perfil $name y se ha omitido la configuración automática. Puedes volver a seleccionarlo en cualquier momento.';
  }

  @override
  String get launchInterrupted => 'El inicio no se completó';

  @override
  String get launchInterruptedTip =>
      'La última vez, la app se cerró inesperadamente mientras se iniciaba. En este inicio se ha omitido la configuración automática; puedes iniciarla manualmente para reintentarlo.';

  @override
  String get clearData => 'Borrar datos';

  @override
  String get textScale => 'Escala del texto';

  @override
  String get textScalePreview => 'Así se verá el texto en la app';

  @override
  String get followSystem => 'Seguir el sistema';

  @override
  String get internet => 'Internet';

  @override
  String get systemApp => 'Apps del sistema';

  @override
  String get noNetworkApp => 'Apps sin red';

  @override
  String get restoreStrategy => 'Estrategia de restauración';

  @override
  String get restoreStrategyOverride => 'Sobrescribir';

  @override
  String get restoreStrategyCompatible => 'Compatible';

  @override
  String get logsTest => 'Prueba de registros';

  @override
  String emptyTip(Object label) {
    return '$label no puede estar vacío';
  }

  @override
  String urlTip(Object label) {
    return '$label debe ser una URL';
  }

  @override
  String get invalidLinkTip =>
      'No es un enlace de suscripción ni un enlace para compartir proxies';

  @override
  String numberTip(Object label) {
    return '$label debe ser un número';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label debe estar entre $min y $max';
  }

  @override
  String get interval => 'Intervalo';

  @override
  String existsTip(Object label) {
    return '$label ya existe';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label debe tener como máximo $max caracteres';
  }

  @override
  String get singleImport => 'Importar uno';

  @override
  String get batchImport => 'Importar en lote';

  @override
  String get batchUrlInputTip => 'Una URL por línea';

  @override
  String get batchLinkInputTip => 'Un enlace por línea';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '$count por añadir, $skipped omitidos por ya existir';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Línea $line: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label debe ser un solo elemento';
  }

  @override
  String deleteTip(Object label) {
    return '¿Seguro que quieres eliminar este elemento ($label)?';
  }

  @override
  String deleteMultipTip(Object label) {
    return '¿Seguro que quieres eliminar los elementos seleccionados ($label)?';
  }

  @override
  String nullTip(Object label) {
    return 'Aún no hay ningún elemento ($label)';
  }

  @override
  String get script => 'Script';

  @override
  String get color => 'Color';

  @override
  String get unnamed => 'Sin nombre';

  @override
  String get pleaseEnterScriptName => 'Introduce un nombre para el script';

  @override
  String get mixedPort => 'Puerto mixto';

  @override
  String get socksPort => 'Puerto SOCKS';

  @override
  String get redirPort => 'Puerto Redir';

  @override
  String get tproxyPort => 'Puerto TProxy';

  @override
  String portTip(Object label) {
    return '$label debe estar entre 1024 y 49151';
  }

  @override
  String get portConflictTip => 'Introduce un puerto diferente';

  @override
  String get import => 'Importar';

  @override
  String get importFile => 'Importar desde archivo';

  @override
  String get importUrl => 'Importar desde URL';

  @override
  String get startFromScratch => 'Empezar desde cero';

  @override
  String details(Object label) {
    return 'Detalles de $label';
  }

  @override
  String get creationTime => 'Fecha de creación';

  @override
  String get process => 'Proceso';

  @override
  String get host => 'Host';

  @override
  String get destination => 'Destino';

  @override
  String get destinationGeoIP => 'GeoIP de destino';

  @override
  String get destinationIPASN => 'ASN de la IP de destino';

  @override
  String get specialProxy => 'Proxy especial';

  @override
  String get specialRules => 'Reglas especiales';

  @override
  String get remoteDestination => 'Destino remoto';

  @override
  String get networkType => 'Tipo de red';

  @override
  String get proxyChains => 'Cadena de proxies';

  @override
  String get log => 'Registro';

  @override
  String get connection => 'Conexión';

  @override
  String get request => 'Solicitud';

  @override
  String get connected => 'Conectado';

  @override
  String get disconnected => 'Desconectado';

  @override
  String get connecting => 'Conectando…';

  @override
  String get dnsHijacking => 'Secuestro de DNS';

  @override
  String get coreStatus => 'Estado del núcleo';

  @override
  String get appendSystemDns => 'Añadir DNS del sistema';

  @override
  String get editRule => 'Editar regla';

  @override
  String get addedRules => 'Reglas añadidas';

  @override
  String get addedRulesAfterScript =>
      'Se insertan tras ejecutar el script, antes de las reglas del perfil';

  @override
  String get controlGlobalAddedRules =>
      'Controlar las reglas añadidas globales';

  @override
  String get quickActions => 'Acciones rápidas';

  @override
  String get rulePresetBlockQuic => 'Bloquear QUIC';

  @override
  String get rulePresetBlockStun => 'Bloquear STUN';

  @override
  String get rulePresetBlockDot => 'Bloquear DNS sobre TLS';

  @override
  String get rulePresetBlockLoopback => 'Bloquear bucle del proxy';

  @override
  String get rulePresetSystemServicesDirect => 'Apple y Microsoft directos';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent directo';

  @override
  String get rulePresetLanDirect => 'LAN directa';

  @override
  String get extendScript => 'Script de extensión';

  @override
  String get goToConfigureScript => 'Ir a la configuración del script';

  @override
  String get goToConfigureAddedRules =>
      'Ir a la configuración de las reglas añadidas';

  @override
  String get editGlobalRules => 'Editar reglas globales';

  @override
  String get confirmForceCrashCore =>
      '¿Seguro que quieres forzar el fallo del núcleo?';

  @override
  String get confirmClearAllData =>
      '¿Seguro que quieres borrar todos los datos?';

  @override
  String get loading => 'Cargando…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count años',
      one: 'hace 1 año',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count meses',
      one: 'hace 1 mes',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count horas',
      one: 'hace 1 hora',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count minutos',
      one: 'hace 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Ahora mismo';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count a',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count m',
    );
    return '$_temp0';
  }

  @override
  String daysAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count d',
    );
    return '$_temp0';
  }

  @override
  String hoursAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count h',
    );
    return '$_temp0';
  }

  @override
  String minutesAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count min',
    );
    return '$_temp0';
  }

  @override
  String get noLongerRemind => 'No volver a recordármelo';

  @override
  String get turnOn => 'Activar';

  @override
  String get turnOff => 'Desactivar';

  @override
  String get vpnConfigChangeDetected =>
      'La configuración de la VPN cambió. Toca para reiniciar';

  @override
  String get restart => 'Reiniciar';

  @override
  String get speedStatistics => 'Estadísticas de velocidad';

  @override
  String get resetPageChangesTip =>
      'Esta página tiene cambios. ¿Seguro que quieres restablecer?';

  @override
  String get customProfile => 'Personalizado';

  @override
  String get customResources => 'Personalizado';

  @override
  String get unknownNetworkError => 'Error de red desconocido';

  @override
  String get backupFromNewerVersion =>
      'Esta copia de seguridad procede de una versión más reciente de la app. Actualiza la app antes de restaurarla';

  @override
  String get networkTimeoutError =>
      'Se agotó el tiempo de espera de la solicitud. Comprueba tu red o el proxy e inténtalo de nuevo';

  @override
  String get networkHostLookupError =>
      'No se pudo resolver la dirección del servidor. Comprueba que la URL sea correcta y que el DNS funcione';

  @override
  String get monochromeIcon => 'Icono monocromo';

  @override
  String get networkConnectionError =>
      'No se pudo conectar con el servidor. Comprueba tu conexión de red o los ajustes del proxy';

  @override
  String get networkTlsError =>
      'Falló la conexión segura. Puede que el certificado del servidor no sea válido o que la conexión esté siendo interceptada';

  @override
  String get networkCancelledError => 'Se canceló la solicitud';

  @override
  String networkAccessDeniedError(Object code) {
    return 'El servidor denegó el acceso (HTTP $code). Puede que el enlace haya caducado o que las credenciales sean incorrectas';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'No se encontró nada en esta dirección (HTTP $code). Comprueba que la URL sea correcta';
  }

  @override
  String get networkRateLimitedError =>
      'Demasiadas solicitudes (HTTP 429). Espera un momento e inténtalo de nuevo';

  @override
  String networkServerError(Object code) {
    return 'El servidor tuvo un problema (HTTP $code). Inténtalo de nuevo más tarde';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'El servidor rechazó la solicitud (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Falló la solicitud de red: $detail';
  }

  @override
  String get invalidBackupFile => 'Archivo de copia de seguridad no válido';

  @override
  String backupTooManyFiles(Object count) {
    return 'La copia de seguridad supera el límite de $count archivos';
  }

  @override
  String backupTooLarge(Object size) {
    return 'El tamaño descomprimido de la copia de seguridad supera el límite de $size MB';
  }

  @override
  String get pruneCache => 'Depurar caché';

  @override
  String get backupAndRestore => 'Copia de seguridad y restauración';

  @override
  String get restore => 'Restaurar';

  @override
  String get restoreSuccess => 'Restauración completada';

  @override
  String get restoreOnlyConfig => 'Restaurar solo los perfiles';

  @override
  String get restoreAllData => 'Restaurar todos los datos';

  @override
  String get addProfile => 'Añadir perfil';

  @override
  String get delayTest => 'Prueba de latencia';

  @override
  String get proxyGroupEmpty => 'El grupo de proxies está vacío';

  @override
  String get confirmExitWindow =>
      '¿Seguro que quieres salir de la ventana actual?';

  @override
  String get optional => 'Opcional';

  @override
  String get maxFailedTimes => 'Máximo de fallos';

  @override
  String get testInterval => 'Intervalo de prueba';

  @override
  String get excludeFilter => 'Filtro de exclusión';

  @override
  String get expectedStatus => 'Estado esperado';

  @override
  String get strategy => 'Estrategia';

  @override
  String get tolerance => 'Tolerancia';

  @override
  String get inputProxyGroupName => 'Introduce el nombre del grupo de proxies';

  @override
  String get helperCorruptTip =>
      'El servicio auxiliar (Helper) no está disponible; no se puede activar el modo TUN. Reinstala FlClash para restaurarlo.';

  @override
  String get helperInsecureDirTip =>
      'La carpeta a la que se copia el Helper (FlClashHelperService en Program Files) puede ser modificada por otras cuentas, por lo que no se puede registrar el servicio Helper. Revisa los permisos de esa carpeta e inténtalo de nuevo.';

  @override
  String get tunAuthorizationFailed =>
      'No se pudo autorizar TUN, así que no se usa en esta ejecución.';

  @override
  String get sudoPasswordTitle => 'Introduce tu contraseña para sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows se negó a ejecutar FlClashCore.exe (error $code). Una directiva de control de aplicaciones, como Smart App Control o AppLocker, bloquea los programas sin firmar; permite FlClash en esa directiva o desactívala e inténtalo de nuevo.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Smart App Control de Windows bloqueó FlClashCore.exe porque no está firmado. Abre Seguridad de Windows → Control de aplicaciones y navegador → Configuración de Smart App Control, elige Desactivado y vuelve a iniciar FlClash. Smart App Control no se puede volver a activar sin reinstalar Windows.';

  @override
  String get hideFromList => 'Ocultar de la lista';

  @override
  String get testWhenUsed => 'Probar al usarse';

  @override
  String get disableUDP => 'Desactivar UDP';

  @override
  String get confirmDeleteProxyGroup =>
      '¿Seguro que quieres eliminar este grupo de proxies?';

  @override
  String get ruleEmpty => 'La regla está vacía';

  @override
  String get inputRuleContent => 'Introduce el contenido de la regla';

  @override
  String get ruleSet => 'Conjunto de reglas';

  @override
  String get selectRuleSet => 'Selecciona un conjunto de reglas';

  @override
  String get splitStrategy => 'Estrategia de división';

  @override
  String get selectSplitStrategy => 'Selecciona una estrategia de división';

  @override
  String get noResolveHostname => 'No resolver nombre de host';

  @override
  String get matchSourceIp => 'Coincidir con IP de origen';

  @override
  String get basicInfo => 'Información básica';

  @override
  String get additionalParameters => 'Parámetros adicionales';

  @override
  String get proxyType => 'Tipo de proxy';

  @override
  String get basicStrategy => 'Estrategias básicas';

  @override
  String get editProxy => 'Editar proxy';

  @override
  String get addNodes => 'Añadir nodos';

  @override
  String get addProxyGroup => 'Añadir grupo de proxies';

  @override
  String get editProxyGroup => 'Editar grupo de proxies';

  @override
  String get iconUrl => 'URL del icono';

  @override
  String get iconRecords => 'Registros de iconos';

  @override
  String get custom => 'Personalizado';

  @override
  String get ruleActionDomainDesc => 'Coincide con el dominio completo';

  @override
  String get ruleActionDomainSuffixDesc => 'Coincide con un sufijo de dominio';

  @override
  String get ruleActionDomainKeywordDesc =>
      'Coincide con una palabra clave del dominio';

  @override
  String get ruleActionDomainRegexDesc =>
      'Coincide con una expresión regular de dominio';

  @override
  String get ruleActionDomainWildcardDesc =>
      'Coincidencia con comodines; solo se admiten * y ?';

  @override
  String get ruleActionGeositeDesc => 'Coincide con los dominios de Geosite';

  @override
  String get ruleActionIpCidrDesc => 'Coincide con un rango de direcciones IP';

  @override
  String get ruleActionIpCidr6Desc =>
      'Coincide con un rango de direcciones IP; IP-CIDR6 es solo un alias';

  @override
  String get ruleActionIpSuffixDesc => 'Coincide con un rango de sufijo de IP';

  @override
  String get ruleActionIpAsnDesc => 'Coincide con el ASN de la IP';

  @override
  String get ruleActionGeoipDesc => 'Coincide con el código de país de la IP';

  @override
  String get ruleActionSrcGeoipDesc =>
      'Coincide con el código de país de la IP de origen';

  @override
  String get ruleActionSrcIpAsnDesc => 'Coincide con el ASN de la IP de origen';

  @override
  String get ruleActionSrcIpCidrDesc =>
      'Coincide con un rango de direcciones IP de origen';

  @override
  String get ruleActionSrcIpSuffixDesc =>
      'Coincide con un rango de sufijo de IP de origen';

  @override
  String get ruleActionDstPortDesc =>
      'Coincide con el rango de puertos de destino';

  @override
  String get ruleActionSrcPortDesc =>
      'Coincide con el rango de puertos de origen';

  @override
  String get ruleActionInPortDesc => 'Coincide con el puerto de entrada';

  @override
  String get ruleActionInTypeDesc => 'Coincide con el tipo de entrada';

  @override
  String get ruleActionInUserDesc =>
      'Coincide con el nombre de usuario de entrada; separa varios usuarios con /';

  @override
  String get ruleActionInNameDesc => 'Coincide con el nombre de la entrada';

  @override
  String get ruleActionRematchNameDesc =>
      'Coincide con el nombre de rematch; separa varios nombres con /';

  @override
  String get ruleActionProcessPathDesc =>
      'Coincide con la ruta completa del proceso';

  @override
  String get ruleActionProcessPathRegexDesc =>
      'Coincide con una expresión regular de la ruta del proceso';

  @override
  String get ruleActionProcessPathWildcardDesc =>
      'Coincide con comodines en la ruta del proceso; solo se admiten * y ?';

  @override
  String get ruleActionProcessNameDesc =>
      'Coincide con el nombre del proceso; en Android coincide con el nombre del paquete';

  @override
  String get ruleActionProcessNameRegexDesc =>
      'Coincide con una expresión regular del nombre del proceso; en Android coincide con el nombre del paquete';

  @override
  String get ruleActionProcessNameWildcardDesc =>
      'Coincide con comodines en el nombre del proceso; solo se admiten * y ?';

  @override
  String get ruleActionUidDesc => 'Coincide con el ID de usuario de Linux';

  @override
  String get ruleActionNetworkDesc => 'Coincide con TCP o UDP';

  @override
  String get ruleActionDscpDesc =>
      'Coincide con la marca DSCP (solo entrada UDP de tproxy)';

  @override
  String get ruleActionRuleSetDesc =>
      'Hace referencia a un conjunto de reglas; requiere rule-providers';

  @override
  String get ruleActionAndDesc => 'Regla lógica AND';

  @override
  String get ruleActionOrDesc => 'Regla lógica OR';

  @override
  String get ruleActionNotDesc => 'Regla lógica NOT';

  @override
  String get ruleActionSubRuleDesc =>
      'Coincide con una subregla; cuidado con los paréntesis';

  @override
  String get ruleActionMatchDesc =>
      'Coincide con todas las solicitudes, sin necesidad de condiciones';

  @override
  String get contentNotEmpty => 'El contenido no puede estar vacío';

  @override
  String get splitStrategyNotEmpty =>
      'La estrategia de división no puede estar vacía';

  @override
  String get timeout => 'Tiempo agotado';

  @override
  String get delayFailed => 'Fallido';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule no es una SUB_RULE válida';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target no es una política válida';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName no es un proveedor de proxies válido';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet no es un conjunto de reglas válido';
  }

  @override
  String get invalidNetworkContent => 'Solo se admite tcp o udp';

  @override
  String get invalidRangeContent =>
      'Introduce números o rangos como 80 u 8000-9000, separados por /';

  @override
  String get invalidDscpContent => 'Una marca DSCP no puede superar 63';

  @override
  String get invalidCidrContent =>
      'Introduce un rango de IP en formato CIDR, como 192.168.0.0/16';

  @override
  String get invalidPortRangeContent =>
      'Introduce un puerto o un rango como 443 u 8000-9000';

  @override
  String get invalidHostContent => 'Introduce un dominio o una dirección IP';

  @override
  String get invalidListenContent =>
      'Introduce una dirección y un puerto, como 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName no es un proxy válido';
  }

  @override
  String get locationPermissionRequired => 'Se requiere permiso de ubicación';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Abre Ajustes del sistema > Privacidad y seguridad\n2. Elige Servicios de localización\n3. Busca $appName en la lista y márcalo\n\nCuando termines, vuelve a la app para continuar. Gracias por tu colaboración.';
  }

  @override
  String get prerequisites => 'Requisitos previos';

  @override
  String get ignoreBatteryOptimization => 'Ignorar optimización de batería';

  @override
  String get locationPermission => 'Permiso de ubicación';

  @override
  String get locationPermissionDesc =>
      'El sistema requiere el permiso de ubicación para leer el nombre de la red Wi-Fi. En Android elige “Permitir todo el tiempo”; de lo contrario, no se podrá leer el nombre de la red Wi-Fi mientras la app esté en segundo plano.';

  @override
  String get excludeSsids => 'Excluir SSID';

  @override
  String get excludeSsidsDesc =>
      'Al conectarte a una red Wi-Fi con un SSID excluido, el estado de ejecución de la app cambia automáticamente.';

  @override
  String get ssidsEmpty => 'No hay SSID';

  @override
  String get onDemand => 'Bajo demanda';

  @override
  String get locationPermissionDeniedMessage =>
      'Se denegó el permiso de ubicación, por lo que no se puede leer el nombre de la red Wi-Fi actual. Activa el permiso de ubicación manualmente en los ajustes del sistema.';

  @override
  String get addSsid => 'Añadir SSID';

  @override
  String get editSsid => 'Editar SSID';

  @override
  String get authorized => 'Autorizado';

  @override
  String get tapToAuthorize => 'Toca para autorizar';

  @override
  String get suspended => 'Suspendido…';

  @override
  String get resourceUpdateInterval => 'Intervalo de actualización automática';

  @override
  String get resourceUpdateIntervalTip =>
      'El intervalo de actualización automática debe ser mayor que 0';

  @override
  String get hours => 'horas';

  @override
  String get minutes => 'minutos';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name ya está actualizado';
  }

  @override
  String geoUpdated(Object name) {
    return '$name actualizado';
  }

  @override
  String secondsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segundos',
      one: '1 segundo',
    );
    return '$_temp0';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label proxies',
      one: '1 proxy',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label reglas',
      one: '1 regla',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label grupos de proxies',
      one: '1 grupo de proxies',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => 'Cambios incompatibles';

  @override
  String get changelogFeatures => 'Novedades';

  @override
  String get changelogFixes => 'Correcciones';

  @override
  String get changelogPerformance => 'Rendimiento';

  @override
  String get changelogReverts => 'Reversiones';

  @override
  String get close => 'Cerrar';

  @override
  String get back => 'Atrás';

  @override
  String get minimize => 'Minimizar';

  @override
  String get maximize => 'Maximizar';

  @override
  String get unmaximize => 'Restaurar tamaño';

  @override
  String get pinWindow => 'Fijar ventana';

  @override
  String get unpinWindow => 'Desfijar ventana';

  @override
  String get exitFullScreen => 'Salir de pantalla completa';

  @override
  String get torch => 'Linterna';

  @override
  String get pickFromAlbum => 'Elegir del álbum';

  @override
  String get scrollToSelected => 'Ir a la selección';

  @override
  String viewAllInApp(Object count) {
    return 'Ver todo en la app ($count en total)';
  }

  @override
  String get showMore => 'Expandir';

  @override
  String get showLess => 'Contraer';

  @override
  String get previousMatch => 'Coincidencia anterior';

  @override
  String get nextMatch => 'Coincidencia siguiente';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get noSearchResults => 'No hay resultados';

  @override
  String get noActiveConnections => 'No hay conexiones activas';

  @override
  String get noFailedConnections => 'No hay conexiones fallidas';

  @override
  String get noFailedDnsQueries => 'No hay consultas DNS fallidas';

  @override
  String get noCachedDnsQueries =>
      'No hay consultas DNS respondidas desde la caché';

  @override
  String get noFailedHttpRequests => 'No hay solicitudes HTTP fallidas';

  @override
  String get noRewrittenHttpRequests => 'No hay solicitudes HTTP reescritas';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get authorize => 'Autorizar';

  @override
  String get installedAppsPermissionRequired =>
      'Se requiere permiso de lista de apps';

  @override
  String get installedAppsPermissionDesc =>
      'Este sistema oculta la lista de apps instaladas hasta que se concede el permiso. Autorízalo para configurar el proxy por app.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'Se denegó el permiso de lista de apps, por lo que no se pueden mostrar las apps instaladas. Concédelo manualmente en los ajustes del sistema.';

  @override
  String get outboundIp => 'IP de salida';

  @override
  String get ipAddress => 'Dirección IP';

  @override
  String get ipQualityGood => 'Buena';

  @override
  String get ipQualityNormal => 'Normal';

  @override
  String get ipQualityRisky => 'Arriesgada';

  @override
  String get ipType => 'Tipo';

  @override
  String get ipTypeResidential => 'Residencial';

  @override
  String get ipTypeMobile => 'Red móvil';

  @override
  String get ipTypeBusiness => 'Empresarial';

  @override
  String get ipTypeHosting => 'Centro de datos';

  @override
  String get ipFlagProxy => 'Proxy';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Historial de abusos';

  @override
  String get ipOrganization => 'Organización';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => 'Fuentes';

  @override
  String get ipQualityFailed => 'No se pudo determinar el tipo de IP';

  @override
  String get ipQualityRetry => 'Comprobar de nuevo';

  @override
  String get ipSourceNoType => 'Sin tipo';

  @override
  String get ipSourceRateLimited => 'Límite de solicitudes';

  @override
  String get ipSourceIpMismatch => 'IP de salida distinta';

  @override
  String get ipScore => 'Pureza';

  @override
  String get ipScoreBreakdown => 'Desglose de la puntuación';

  @override
  String get ipScoreClear => 'Sin registros';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '$hits/$total fuentes';
  }

  @override
  String get ipScoreUnavailable => 'Sin puntuación';

  @override
  String get ipScoreNoDeductions => 'Sin descuentos';

  @override
  String get hideIp => 'Ocultar IP';

  @override
  String get editorUnavailable => 'Editor no disponible';

  @override
  String get replace => 'Reemplazar';

  @override
  String get replaceAll => 'Reemplazar todo';

  @override
  String get cameraPermissionRequired => 'Se requiere permiso de cámara';

  @override
  String get cameraPermissionDesc =>
      'Permite el acceso a la cámara en los ajustes del sistema para escanear códigos QR, o elige una imagen de código QR del álbum.';

  @override
  String get cameraUnavailable => 'Cámara no disponible';

  @override
  String get retry => 'Reintentar';

  @override
  String get invalidProfileQrcode =>
      'Este código QR no contiene un enlace de perfil';

  @override
  String get dnsQueries => 'Consultas DNS';

  @override
  String get recordType => 'Tipo de registro';

  @override
  String get answers => 'Respuestas';

  @override
  String get responseCode => 'Código de respuesta';

  @override
  String get error => 'Error';

  @override
  String get initiator => 'Origen de la solicitud';

  @override
  String get cache => 'Caché';

  @override
  String get yes => 'Sí';

  @override
  String get no => 'No';

  @override
  String get nonTextProviderFile =>
      'Este recurso externo no es un archivo de texto';

  @override
  String get addCustomProxy => 'Añadir proxy';

  @override
  String get definitionNotMap =>
      'La configuración debe ser un mapa YAML con un nombre y un tipo';

  @override
  String get ruleTextInvalid =>
      'La regla debe empezar con un tipo admitido, por ejemplo DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      'Las reglas deben ser una lista YAML con una regla por elemento, por ejemplo - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => 'No se pudo leer ningún proxy de los enlaces';

  @override
  String shareLinkUnreadable(Object link) {
    return 'No se pudo leer ningún proxy de $link';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name y otros ($count proxies)';
  }

  @override
  String get singleShareLinkOnly =>
      'Introduce aquí un solo enlace; para varios, usa la edición rápida de la lista';

  @override
  String get username => 'Usuario';

  @override
  String get emptyFallback => 'Respaldo si está vacío';

  @override
  String get defaultSelected => 'Selección predeterminada';

  @override
  String get hashByInUser => 'Hash por usuario de entrada';

  @override
  String get appProxiesEmpty => 'No hay proxies locales';

  @override
  String get nodes => 'Nodos';

  @override
  String get localProxies => 'Proxies locales';

  @override
  String get customIssueEmptyName => 'El nombre está vacío';

  @override
  String customIssueReservedName(Object name) {
    return '$name es un nombre de política integrada y no se puede usar aquí';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return 'El nombre $name ya lo usa otro proxy o grupo de proxies';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return 'El núcleo no puede interpretar este proxy: $message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return 'Estos proxies o políticas no existen: $names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return 'Estos proveedores de proxies no existen: $names';
  }

  @override
  String get customIssueNoProxySource =>
      'No hay proxies ni proveedores de proxies seleccionados, por lo que el núcleo rechaza este grupo';

  @override
  String customIssueGroupLoop(Object path) {
    return 'Los grupos de proxies se referencian entre sí en bucle: $path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return 'El respaldo si está vacío debe ser un proxy, pero $name no existe o es un grupo de proxies';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name no es una expresión regular válida: $message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return 'El proxy de marcación $name no existe';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy marca a través de $target, que lleva de vuelta a $proxy, por lo que la marcación entra en bucle';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return 'La marcación a través de $name lleva de vuelta al proxy que lo usa, por lo que se detuvo la conexión';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return 'Script $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count elementos tienen problemas, y aplicar este perfil puede fallar';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label sigue en uso en $profiles, que dejarán de funcionar correctamente si se elimina. ¿Seguro que quieres eliminarlo?';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label sigue mencionado por reglas, grupos de proxies, proxies de marcación, DNS o NTP de este perfil, que dejarán de funcionar si se elimina. ¿Seguro que quieres eliminarlo?';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return 'Se eliminarán estos proxies: $removed. Una línea cuyo nombre cambió cuenta como un proxy nuevo, y los perfiles personalizados que mencionen los eliminados los marcarán como ausentes. ¿Aplicar de todos modos?';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return 'Se eliminarán estos proxies: $removed. Se añadirán estos: $added. Una línea cuyo nombre cambió cuenta como un proxy nuevo, y los perfiles personalizados que mencionen los eliminados los marcarán como ausentes. ¿Aplicar de todos modos?';
  }

  @override
  String get fontSize => 'Tamaño';

  @override
  String get large => 'Grande';

  @override
  String get extraLarge => 'Muy grande';

  @override
  String get switchProfile => 'Cambiar de perfil';

  @override
  String get lastUpdated => 'Última actualización';

  @override
  String get filters => 'Filtros';

  @override
  String get label => 'Etiqueta';

  @override
  String get regex => 'Expresión regular';

  @override
  String get matchCase => 'Coincidir mayúsculas y minúsculas';

  @override
  String get iconSets => 'Conjuntos de iconos';

  @override
  String get invalidIconSet => 'No es un conjunto de iconos válido';

  @override
  String get recommendedIcons => 'Sugeridos';

  @override
  String get localImage => 'Imagen local';

  @override
  String get iconSetsEmptyTip =>
      'Aún no hay conjuntos de iconos. Añádelos en Recursos de perfil personalizado → Conjuntos de iconos';

  @override
  String get outbound => 'Salida';

  @override
  String get strictRoute => 'Ruta estricta';

  @override
  String get congestionController => 'Control de congestión TCP';

  @override
  String get routeExcludeAddress => 'Direcciones excluidas de la ruta';

  @override
  String get keepAliveIdle => 'Inactividad de keep-alive TCP';

  @override
  String get disableKeepAlive => 'Desactivar keep-alive TCP';

  @override
  String get routingMark => 'Marca de enrutamiento';

  @override
  String get strictRouteDesc =>
      'Con IPv6 desactivado, la ruta estricta también bloquea las conexiones IPv6 de este dispositivo.';

  @override
  String get initFailed => 'Error al iniciar';

  @override
  String get initFailedTip =>
      'FlClash encontró un error al iniciarse y no puede continuar. Copia los detalles para informar del problema. Si sigue ocurriendo, borrar los datos suele permitir que la app vuelva a iniciarse.';

  @override
  String get errorDetails => 'Detalles del error';

  @override
  String get stackTrace => 'Seguimiento de pila';

  @override
  String get clearDataAndExitTip =>
      'Esto elimina todos los perfiles, ajustes y datos locales, y luego cierra la app. Ábrela de nuevo para empezar de cero.';

  @override
  String clearDataFailed(Object detail) {
    return 'No se pudieron borrar los datos: $detail';
  }

  @override
  String get bypassPrivateRoute => 'Omitir direcciones privadas';

  @override
  String get disableIcmpForwarding => 'Desactivar reenvío ICMP';

  @override
  String get disableIcmpForwardingDesc =>
      'Con el reenvío ICMP desactivado, ping ya no muestra la latencia real.';

  @override
  String get excludeInterface => 'Interfaces excluidas';

  @override
  String get includeInterface => 'Interfaces incluidas';

  @override
  String get includeInterfaceDesc =>
      'Una vez definido, las interfaces excluidas dejan de aplicarse.';

  @override
  String get includeUid => 'ID de usuario incluidos';

  @override
  String get excludeUid => 'ID de usuario excluidos';

  @override
  String get excludeSrcPort => 'Puertos de origen excluidos';

  @override
  String get excludeDstPort => 'Puertos de destino excluidos';

  @override
  String get udpTimeout => 'Tiempo de espera UDP';

  @override
  String get udpTimeoutDesc => 'El tiempo de espera UDP se indica en segundos.';

  @override
  String get dnsHijackDesc =>
      'Sin esta entrada, TUN secuestra todas las consultas DNS al puerto 53 (any:53).';

  @override
  String get tunOverrideDesc =>
      'Las entradas añadidas sustituyen las de todos los perfiles; las de un perfil personalizado tienen prioridad.';

  @override
  String get generalOverrideDesc =>
      'Las entradas añadidas sustituyen el ajuste de cada perfil.';

  @override
  String get profileTunSettingsDesc =>
      'Solo para este perfil; tiene prioridad sobre las sobrescrituras de TUN de los ajustes de red.';

  @override
  String settingsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ajustes',
      one: '1 ajuste',
    );
    return '$_temp0';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count en vigor';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String get additionalPrefix => 'Prefijo del nombre';

  @override
  String get additionalSuffix => 'Sufijo del nombre';

  @override
  String get skipCertVerify => 'Omitir verificación de certificado';

  @override
  String get ipVersion => 'Versión de IP';

  @override
  String get addFilters => 'Añadir filtros';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return '$count elementos fallaron. Toca para ver';
  }

  @override
  String get importConfigInvalid =>
      'Este archivo no es una configuración importable';

  @override
  String get importConfigReplaceTip =>
      'Al importar se reemplazan los grupos de proxies, las reglas y los ajustes que tiene ahora este perfil';

  @override
  String get networkName => 'Nombre de la red';

  @override
  String get networkSecret => 'Clave de la red';

  @override
  String get peers => 'Pares';

  @override
  String get virtualIpv4 => 'IPv4 virtual';

  @override
  String get hostname => 'Nombre de host';

  @override
  String get exitNodes => 'Nodos de salida';

  @override
  String get cipher => 'Cifrado';

  @override
  String get protocol => 'Protocolo';

  @override
  String get protocolParam => 'Parámetro del protocolo';

  @override
  String get obfs => 'Ofuscación';

  @override
  String get obfsParam => 'Parámetro de ofuscación';

  @override
  String get obfsPassword => 'Contraseña de ofuscación';

  @override
  String get obfsMode => 'Modo de ofuscación';

  @override
  String get obfsHost => 'Host de ofuscación';

  @override
  String get plugin => 'Complemento';

  @override
  String get pluginMode => 'Modo del complemento';

  @override
  String get pluginHost => 'Host del complemento';

  @override
  String get pluginPath => 'Ruta del complemento';

  @override
  String get pluginUsername => 'Usuario del complemento';

  @override
  String get pluginPassword => 'Contraseña del complemento';

  @override
  String get pluginCipher => 'Cifrado del complemento';

  @override
  String get privateKey => 'Clave privada';

  @override
  String get publicKey => 'Clave pública';

  @override
  String get privateKeyPassphrase => 'Frase de contraseña de la clave privada';

  @override
  String get preSharedKey => 'Clave precompartida';

  @override
  String get secretKey => 'Clave';

  @override
  String get transport => 'Transporte';

  @override
  String get uploadBandwidth => 'Ancho de banda de subida';

  @override
  String get downloadBandwidth => 'Ancho de banda de descarga';

  @override
  String get protocolVersion => 'Versión del protocolo';

  @override
  String get portHopping => 'Salto de puertos';

  @override
  String get hopInterval => 'Intervalo de salto';

  @override
  String get congestionControl => 'Control de congestión';

  @override
  String get udpRelayMode => 'Modo de retransmisión UDP';

  @override
  String get allowedIps => 'IP permitidas';

  @override
  String get remoteDnsResolve => 'Resolución DNS remota';

  @override
  String get clientFingerprint => 'Huella del cliente';

  @override
  String get requestHeaders => 'Encabezados de solicitud';

  @override
  String transportHeaders(Object transport) {
    return 'Encabezados $transport';
  }

  @override
  String get required => 'Obligatorio';

  @override
  String get ageSecretKey => 'Clave secreta de age';

  @override
  String get ageEncryptedProfile => 'Perfil cifrado';

  @override
  String get ageSecretKeyRequiredTip =>
      'Este perfil está cifrado con age y necesita una clave secreta de age para descifrarse';

  @override
  String get currentOutboundDesc =>
      'Contiene el botón de inicio y no se puede quitar';

  @override
  String get running => 'En ejecución';

  @override
  String get root => 'Root';

  @override
  String get notRunning => 'Detenido';

  @override
  String trafficPeak(Object value) {
    return 'Pico: $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Total: $value';
  }

  @override
  String get ipTypeUnknown => 'Tipo desconocido';

  @override
  String get tapIconToRetry => 'Toca el icono para reintentar';

  @override
  String get networkTakeover => 'Control del tráfico';

  @override
  String portValue(Object port) {
    return 'Puerto $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problemas',
      one: '1 problema',
    );
    return '$_temp0';
  }

  @override
  String get serviceAllAvailable => 'Todo disponible';

  @override
  String get serviceShownOnDashboard => 'Se muestra en el panel';

  @override
  String groupTimeoutCount(Object count) {
    return '$count sin respuesta';
  }

  @override
  String get groupCountUnit => 'grupos';

  @override
  String groupCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos',
      one: '1 grupo',
    );
    return '$_temp0';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Los grupos aparecen aquí cuando se inicia el núcleo';

  @override
  String get usedShort => 'usado';

  @override
  String profileUpdatedAt(Object time) {
    return 'Actualizado $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'quedan $days días',
      one: 'queda 1 día',
    );
    return 'Vence el $date, $_temp0';
  }

  @override
  String profileDaysLeft(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Quedan $days días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String get target => 'Destino';

  @override
  String get outboundExit => 'Salida';

  @override
  String get duration => 'Duración';

  @override
  String get traffic => 'Tráfico';

  @override
  String get initiatorShort => 'De';

  @override
  String get result => 'Resultado';

  @override
  String get elapsed => 'Tardó';

  @override
  String get connectionStats => 'Estadísticas de conexión';

  @override
  String get connectionStatsDesc =>
      'Conexiones activas, solicitudes recientes y consultas DNS';

  @override
  String get memoryInfoDesc => 'Memoria que usan la app y el núcleo';

  @override
  String get done => 'Hecho';

  @override
  String get dashboardAddableSection => 'Disponibles para añadir';

  @override
  String get statusCardSettings => 'Ajustes de la tarjeta de estado';

  @override
  String get statusExitAddress => 'Comprobación de la IP de salida';

  @override
  String get statusExitAddressDesc =>
      'Si se desactiva, la tarjeta muestra el tiempo de actividad, el perfil y el modo de salida';

  @override
  String get statusStyleClassic => 'Clásico';

  @override
  String get statusStyleBloom => 'Floración';

  @override
  String dashboardReplaceCard(Object name) {
    return 'Reemplazar «$name»';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se descartaron $label reglas SUB-RULE, porque los perfiles personalizados no admiten subreglas',
      one:
          'Se descartó 1 regla SUB-RULE, porque los perfiles personalizados no admiten subreglas',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => 'Incluir automáticamente';

  @override
  String get allReferencedProxies => 'Todos los proxies referenciados';

  @override
  String get allReferencedProxyProviders =>
      'Todos los proveedores de proxies referenciados';

  @override
  String get clearDnsCache => 'Borrar la caché DNS';

  @override
  String get dnsCacheCleared => 'Caché DNS borrada';

  @override
  String get clearDnsCacheFailed => 'No se pudo borrar la caché DNS';

  @override
  String get select => 'Seleccionar';

  @override
  String get preferred => 'Preferido';

  @override
  String get addToLocalProxies => 'Añadir a proxies locales';

  @override
  String addedToLocalProxies(Object name) {
    return '$name añadido a proxies locales';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '$name ya está en proxies locales';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'Descifrado HTTPS';

  @override
  String get httpCapture => 'Captura HTTP';

  @override
  String get httpCaptureNoHosts =>
      'No se registra nada hasta que añadas hosts en Nombre de host.';

  @override
  String get httpCaptureLimit => 'Máximo de registros';

  @override
  String get httpCaptureMemoryOnly => 'Solo se guarda en memoria';

  @override
  String get httpRequests => 'Solicitudes HTTP';

  @override
  String httpRequestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count solicitudes HTTP',
      one: '1 solicitud HTTP',
    );
    return '$_temp0';
  }

  @override
  String latestHttpRequest(String request) {
    return 'Última: $request';
  }

  @override
  String get httpRequestsMissing =>
      'Las solicitudes enviadas antes de activar la captura, o ya borradas, no aparecen.';

  @override
  String get noHttpRequests => 'Aún no hay solicitudes';

  @override
  String get noHttpRequestsHint =>
      'Esta conexión está descifrada y sus solicitudes HTTP aparecerán aquí';

  @override
  String get httpRequestCleared =>
      'El registro de esta solicitud se ha borrado';

  @override
  String get httpCaptureOff => 'La captura está desactivada';

  @override
  String get inProgress => 'En curso';

  @override
  String get method => 'Método';

  @override
  String get originalUrl => 'URL original';

  @override
  String get httpTiming => 'Tiempos';

  @override
  String get httpWaiting => 'Esperando respuesta';

  @override
  String get httpReceiving => 'Recepción';

  @override
  String get requestBody => 'Cuerpo de la solicitud';

  @override
  String get response => 'Respuesta';

  @override
  String get responseBody => 'Cuerpo de la respuesta';

  @override
  String get responseHeaders => 'Encabezados de respuesta';

  @override
  String get matchedRules => 'Reglas aplicadas';

  @override
  String get overview => 'Resumen';

  @override
  String get viewAll => 'Ver todo';

  @override
  String get copyAsBase64 => 'Copiar como Base64';

  @override
  String get copyAsCurl => 'Copiar como cURL';

  @override
  String get closeConnection => 'Cerrar conexión';

  @override
  String get copyHost => 'Copiar host';

  @override
  String get copyDestination => 'Copiar destino';

  @override
  String get copyRequest => 'Copiar solicitud';

  @override
  String get copyResponse => 'Copiar respuesta';

  @override
  String get copyResponseBody => 'Copiar cuerpo de la respuesta';

  @override
  String get httpBodyProtobufGuess =>
      'Leído como Protobuf sin esquema: solo números de campo, y los tipos son supuestos.';

  @override
  String get exportHar => 'Exportar HAR';

  @override
  String get mitmAddRejectRule => 'Añadir una regla de rechazo';

  @override
  String get mitmAddMapLocalRule => 'Añadir una regla de mapeo local';

  @override
  String get httpExportPrivateTitle => 'Contiene datos privados';

  @override
  String get httpExportPrivate =>
      'Una solicitud puede llevar cookies, tokens, contraseñas y contenido de formularios. Revisa qué compartes y con quién.';

  @override
  String get mitmRuleCopiedForStash =>
      'Este módulo es una sobrescritura de Stash, así que la regla se copió para que la añadas a mano.';

  @override
  String get binaryData => 'Datos binarios';

  @override
  String get httpBodyNotKept => 'No se registró por falta de memoria.';

  @override
  String get httpBodyTruncated =>
      'Solo se registró el comienzo de este cuerpo.';

  @override
  String httpBodyUndecoded(Object encoding) {
    return 'No se pudo decodificar $encoding, así que se muestran los datos tal como se enviaron.';
  }

  @override
  String get mitmEnableTip =>
      'FlClash podrá leer todo lo que se envíe a los hosts descifrados, incluidas cookies y contraseñas. Actívalo solo para los hosts que quieras reescribir.';

  @override
  String get generateCertificate => 'Generar certificado';

  @override
  String get regenerateCertificate => 'Regenerar certificado';

  @override
  String get regenerateCertificateTip =>
      'El nuevo certificado sustituye al actual, que FlClash quita de las raíces de confianza de este dispositivo cuando puede. Cada otro dispositivo que confía en el actual tiene que instalar el nuevo.';

  @override
  String get exportCertificate => 'Exportar certificado';

  @override
  String get installCertificate => 'Instalar en el sistema';

  @override
  String get installCertificateSuccess => 'Certificado instalado';

  @override
  String validUntil(Object date) {
    return 'Válido hasta el $date';
  }

  @override
  String get mitmCertificateExportTip =>
      'Expórtalo y confía en él en los dispositivos que quieras descifrar.';

  @override
  String get mitmTrustReady => 'De confianza';

  @override
  String get mitmTrustUntrusted => 'Sin confianza completa';

  @override
  String get mitmTrustNotInstalled => 'No instalado';

  @override
  String get mitmTrustChecking => 'Comprobando…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      'Solo se descifran las apps que confían en certificados de usuario, sobre todo los navegadores.';

  @override
  String get mitmAndroidRootDesc =>
      'Sin root, solo se descifran las apps que confían en certificados de usuario.';

  @override
  String get mitmCertificateLinuxTip =>
      'Los navegadores Flatpak necesitan que importes el certificado exportado a mano.';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome y Firefox tienen sus propios almacenes de certificados, que necesitan certutil: $command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return 'Aún no está en: $stores';
  }

  @override
  String get httpRequestsReadFailed => 'No se pudieron leer las solicitudes';

  @override
  String get requestBodyReadFailed =>
      'No se pudo leer el cuerpo de la solicitud';

  @override
  String get responseBodyReadFailed =>
      'No se pudo leer el cuerpo de la respuesta';

  @override
  String mitmGrpcOverLimit(Object size) {
    return 'Descomprimido supera $size MB; se muestra comprimido';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return 'Instalado pero sin confianza en: $stores';
  }

  @override
  String get mitmSystemStoreFailed =>
      'No se pudo añadir el certificado a las raíces de confianza del sistema';

  @override
  String get mitmRootUntilReboot =>
      'No se encontró Magisk, KernelSU ni APatch para conservar el certificado. Vuelve a instalarlo después de reiniciar el dispositivo.';

  @override
  String get mitmRootPendingReboot =>
      'El certificado se aplicará después de reiniciar el dispositivo.';

  @override
  String get mitmInstallSystemCaTip =>
      'Se detectó root: el certificado se añadirá a los certificados de confianza del sistema como el módulo de Magisk, KernelSU o APatch «FlClash MITM CA». Todas las apps del dispositivo confiarán en él, y quien tenga su clave privada podrá descifrar el tráfico HTTPS del dispositivo. Para deshacerlo, regenera el certificado o quita el módulo en el gestor de root y reinicia. Si se deniega root, se instalará como certificado de usuario.';

  @override
  String get mitmInstallUserCaTip =>
      'No se detectó root: el certificado solo puede instalarse como certificado de usuario. Solo se descifran las apps que confían en certificados de usuario, sobre todo los navegadores; las demás fallan en los hosts que indiques, así que no indiques sus hosts. Desde Android 11 terminas la instalación tú mismo en los ajustes del sistema.';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return 'Se guardó $fileName en Descargas. Instálalo en Ajustes › Seguridad › Cifrado y credenciales › Instalar un certificado › Certificado de CA.';
  }

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return 'Quita el certificado antiguo, $name, en Ajustes › Seguridad › Cifrado y credenciales › Credenciales de confianza › Usuario, y después instala el nuevo.';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return 'No se pudo quitar el certificado antiguo, $name. Quítalo tú de las raíces de confianza.';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return 'El certificado antiguo, $name, sigue entre los certificados de confianza del sistema. Permite el acceso root a FlClash en tu gestor de root y vuelve a generarlo, o elimina allí el módulo «FlClash MITM CA» y reinicia.';
  }

  @override
  String get removeCertificate => 'Quitar certificado';

  @override
  String get removeCertificateSuccess => 'Certificado quitado';

  @override
  String get mitmSystemStoreRemoveFailed =>
      'No se pudo quitar el certificado de las raíces de confianza del sistema';

  @override
  String get mitmRemoveInSettings => 'Quitar en Ajustes';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android no permite que las apps quiten certificados de usuario. Quita $name en Ajustes › Seguridad › Cifrado y credenciales › Credenciales de confianza › Usuario.';
  }

  @override
  String get mitmCannotRemove => 'No se puede quitar';

  @override
  String get mitmRemoveSystemCertificateTip =>
      'El módulo root «FlClash MITM CA» añadió el certificado al sistema. Permite el acceso root a FlClash en tu gestor de root y vuelve a intentarlo, o elimina allí el módulo y reinicia.';

  @override
  String get mitmDecryptHost => 'Descifrar este host';

  @override
  String mitmDecryptHostTip(Object host) {
    return '¿Añadir $host a la lista de nombres de host? FlClash podrá leer lo que se le envíe, incluidas cookies y contraseñas.';
  }

  @override
  String get mitmClientRefusedCertificate =>
      'El cliente rechazó el certificado. Instala la CA o excluye este host si la app fija su certificado.';

  @override
  String get mitmExcludeHost => 'Excluir del descifrado';

  @override
  String mitmExcludeHostTip(Object host) {
    return '¿Añadir -$host al principio de la lista de nombres de host? El host ya no se descifrará nunca.';
  }

  @override
  String get urlRewrite => 'Reescritura de URL';

  @override
  String get headerRewrite => 'Reescritura de cabeceras';

  @override
  String get bodyRewrite => 'Reescritura del cuerpo';

  @override
  String get mapLocal => 'Mapeo local';

  @override
  String get requestBodyMock => 'Sustitución del cuerpo de la solicitud';

  @override
  String get clientSourceAddress => 'Direcciones de clientes';

  @override
  String get skipVerifyHostname => 'Hosts sin verificación de certificado';

  @override
  String get mitmModules => 'Módulos';

  @override
  String get mitmModule => 'Módulo';

  @override
  String get mitmModuleInvalid =>
      'No es un módulo de Surge, un plugin de Loon, un fragmento de Quantumult X ni una sobrescritura de Stash';

  @override
  String get arguments => 'Argumentos';

  @override
  String get mitmRoutingRules => 'Reglas de enrutamiento';

  @override
  String get mitmIgnoredLines => 'Líneas ignoradas';

  @override
  String get mitmModuleRulesDesc =>
      'Se evalúan antes que las reglas del perfil.';

  @override
  String get mitmRequestRulesDesc =>
      'Las reglas URL-REGEX y USER-AGENT funcionan como reescrituras de URL; en HTTPS, solo para los hosts de la lista.';

  @override
  String mitmActionModule(Object module) {
    return 'De $module';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return 'Escrito para $system; algunas líneas pueden no coincidir con las apps de este dispositivo.';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return 'El módulo requiere $requirement, que este dispositivo no cumple; puede que no funcione como se espera.';
  }

  @override
  String mitmExitModules(Object modules) {
    return 'De los módulos: $modules';
  }

  @override
  String get mitmModuleRiskTitle => '¿Activar este módulo?';

  @override
  String get mitmNetworkRisk =>
      'Mientras está activado, sustituye estos ajustes de red.';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return 'Al activarlo, deja de verificarse el certificado de los servidores de estos hosts, así que un servidor que se haga pasar por ellos pasará desapercibido: $hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return 'Solo descifra el tráfico de estos clientes: $addresses. Con TUN activado, las apps de este dispositivo llegan desde la dirección de TUN, así que pueden quedar fuera.';
  }

  @override
  String get mitmClientSourceTunTip =>
      'Con TUN activado, incluye su dirección para descifrar las apps de este dispositivo.';

  @override
  String get mitmNetworkChanges => 'Ajustes de red';

  @override
  String mitmChangeReplace(Object values) {
    return 'Se sustituye por $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return 'Añade $values al principio';
  }

  @override
  String mitmChangeAppend(Object values) {
    return 'Añade $values';
  }

  @override
  String get mitmChangeOverridesYours => 'Se impone a tu ajuste';

  @override
  String mitmChangeReplacedBy(Object module) {
    return 'Lo anula el módulo $module';
  }

  @override
  String mitmSkipSection(Object section) {
    return 'La sección [$section] no es compatible';
  }

  @override
  String get mitmSkipSetting => 'Este ajuste no es compatible';

  @override
  String get mitmSkipScriptType => 'Este tipo de script no es compatible';

  @override
  String get mitmSkipRule => 'Este tipo de regla no es compatible';

  @override
  String get mitmSkipFinalRule =>
      'Las reglas del módulo van primero, así que una regla final ocultaría todas las siguientes';

  @override
  String get mitmSkipDeviceRule =>
      'Esta regla necesita datos del dispositivo o de la red que FlClash no puede leer';

  @override
  String get mitmSkipRequirement =>
      'Este dispositivo no cumple el requisito de esta línea';

  @override
  String get mitmSkipManagedCa =>
      'FlClash gestiona el certificado de la CA; un módulo no puede cambiarlo';

  @override
  String get mitmSkipProxies =>
      'Un módulo no puede cambiar proxies ni grupos de proxies';

  @override
  String get mitmSkipAppOnly =>
      'Es una función propia de la app original que FlClash no tiene';

  @override
  String get mitmSkipReflect =>
      'FlClash no puede devolver los paquetes a su remitente';

  @override
  String get mitmSkipSkipVerifyAll =>
      'No se desactiva la verificación de certificados para todos los hosts';

  @override
  String get mitmSkipRelativeData =>
      'El archivo que nombra esta línea no está adjunto; usa una URL o adjúntalo';

  @override
  String get mitmSkipUnreadable => 'No se puede leer esta línea';

  @override
  String get mitmSkipNoSection =>
      'Esta línea no está dentro de ninguna sección';

  @override
  String get mitmSkipRequirementUnreadable =>
      'No se puede leer el requisito de esta línea';

  @override
  String get mitmSkipPolicy => 'La política de esta regla no nombra nada';

  @override
  String get mitmSkipNestedRuleSet =>
      'Un conjunto de reglas no puede incluir otro';

  @override
  String get mitmSkipCondition => 'Esta condición no se puede comprobar';

  @override
  String get mitmSkipRuntimeValue =>
      'Esta línea necesita un valor que solo tiene la solicitud en curso';

  @override
  String get mitmResources => 'Archivos remotos';

  @override
  String get mitmResourceOk => 'Descargado';

  @override
  String get mitmResourceFetching => 'Descargando';

  @override
  String get mitmResourceMissing => 'Aún no descargado';

  @override
  String get mitmFetchDns =>
      'Error de descarga: no se pudo resolver el nombre del host';

  @override
  String get mitmFetchTls =>
      'Error de descarga: no se pudo establecer la conexión segura';

  @override
  String get mitmFetchTimeout =>
      'Error de descarga: el servidor tardó demasiado';

  @override
  String get mitmFetchConnection => 'Error de descarga: se perdió la conexión';

  @override
  String get mitmFetchOther => 'Error de descarga';

  @override
  String get mitmResourcesFetch => 'Descargar de nuevo';

  @override
  String mitmFetchHttp(int status) {
    return 'Error de descarga: el servidor respondió $status';
  }

  @override
  String get mitmAddLocalFile => 'Añadir un archivo local';

  @override
  String get mitmNewModule => 'Nuevo módulo';

  @override
  String get mitmAttachments => 'Adjuntos';

  @override
  String get mitmAttachmentsDesc =>
      'Las líneas hacen referencia a los adjuntos por nombre de archivo, como script-path=a.js.';

  @override
  String mitmFileTooLarge(Object size) {
    return 'El archivo supera los $size MB';
  }

  @override
  String get mitmSkipDisabled => 'Desactivado por un argumento';

  @override
  String get mitmSkipEvent => 'Este evento no es compatible';

  @override
  String get mitmRunScript => 'Ejecutar ahora';

  @override
  String get mitmScriptCron => 'Programado';

  @override
  String get mitmScriptEvent => 'Evento';

  @override
  String get mitmScriptGeneric => 'Genérico';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => 'Excluido';

  @override
  String get mitmScriptNoOutput => 'El script terminó sin salida';

  @override
  String get mitmScriptRiskTitle => '¿Ejecutar los scripts de este módulo?';

  @override
  String get mitmModulesTurnedOff => 'Módulos desactivados';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return 'Una actualización de $name trajo scripts o cambios de red que no has aceptado';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Las actualizaciones de $count módulos trajeron scripts o cambios de red que no has aceptado',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      'Sus scripts leen y modifican el tráfico de los hosts que coinciden, incluidas las cookies y los tokens, y pueden enviar sus propias solicitudes. Actívalo solo si confías en su origen. Una vez activado, sus actualizaciones se aplican sin volver a preguntar.';

  @override
  String get mitmModuleUnreadableRisk =>
      'No se pudo leer el archivo del módulo, así que no se sabe qué cambia. Actívalo solo si confías en su origen.';

  @override
  String get mitmModuleHostsUnread =>
      'No se pudieron leer los hosts de este módulo';

  @override
  String get skipServerCertVerify =>
      'Omitir la verificación del certificado del servidor';

  @override
  String get blockQuic => 'Bloquear QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => 'Descifrar sin confianza local';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$invalid de $total no válidos';
  }

  @override
  String get downloadingUpdate => 'Descargando actualización';

  @override
  String get updateFailed => 'Error al actualizar';

  @override
  String get updateDownloadTest => 'Prueba de descarga de actualización';

  @override
  String get liveStatusTest => 'Prueba de tarjetas de estado en vivo';

  @override
  String get updateDownloadStarted =>
      'Se inició la descarga de la actualización. Consulta el progreso en el panel.';

  @override
  String get updateReady => 'Actualización lista';

  @override
  String get updateReadyTip =>
      'La actualización se descargó. Toca para instalarla.';

  @override
  String get stopUpdateDownloadTip =>
      '¿Detener la descarga de la actualización?';

  @override
  String get forceRestartCoreAsk => '¿Forzar el reinicio del núcleo?';

  @override
  String get forceRestartCoreAskDesc => 'Las conexiones en curso se cortarán';

  @override
  String get stopUpdateDownloadDesc => 'Se borra lo ya descargado';

  @override
  String get stopDownload => 'Detener';

  @override
  String get updateInstallFailed =>
      'No se pudo instalar la actualización. Puedes descargarla desde la página de la versión.';

  @override
  String get updateNotVerified =>
      'No se pudo verificar la actualización descargada.';

  @override
  String get updateRestartTip =>
      'FlClash se cerrará para instalar la actualización y se volverá a abrir al terminar.';

  @override
  String get updateDownloadFailed => 'No se pudo descargar la actualización.';

  @override
  String get updateFileMissing =>
      'La versión no incluye el archivo de actualización. Descárgalo desde la página de la versión.';

  @override
  String get defaultNameserverDesc =>
      'Resuelve los nombres de los demás servidores DNS. Solo direcciones IP.';

  @override
  String get nameserverDesc =>
      'Servidores DNS predeterminados, como 223.5.5.5, tls://1.1.1.1 o https://dns.google/dns-query.';

  @override
  String get fallbackDesc =>
      'Se usan en lugar de Nameserver cuando el filtro de respaldo considera contaminada su respuesta.';

  @override
  String get proxyServerNameserverDesc =>
      'Solo resuelve los nombres de los servidores proxy.';

  @override
  String get proxyServerNameserverPolicyDesc =>
      'Los nombres de servidores proxy coincidentes usan el servidor DNS indicado aquí en lugar de Proxy Server Nameserver.';

  @override
  String get directNameserverDesc =>
      'Resuelve los dominios de las conexiones directas.';

  @override
  String get nameserverPolicyDesc =>
      'Los dominios coincidentes usan el servidor DNS indicado aquí en lugar de Nameserver y Fallback.';

  @override
  String get fakeipFilterDesc =>
      'Estos dominios reciben su IP real en lugar de una Fake-IP. En modo whitelist, solo ellos reciben Fake-IP.';

  @override
  String get fallbackFilterGeositeDesc =>
      'Los dominios de estas categorías GeoSite se resuelven directamente con Fallback.';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Si Nameserver devuelve una IP de estos rangos, se usa la respuesta de Fallback.';

  @override
  String get fallbackFilterDomainDesc =>
      'Estos dominios se resuelven directamente con Fallback.';

  @override
  String get liveStatus => 'Estado en vivo';

  @override
  String get coreStopped => 'Núcleo detenido';

  @override
  String get coreStoppedDesc => 'La app perdió la conexión con el núcleo';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'La app perdió la conexión con el núcleo: $reason';
  }

  @override
  String get coreUnavailableTip =>
      'El núcleo no está en marcha. Inténtalo de nuevo cuando haya arrancado.';

  @override
  String mixedPortReset(Object value, Object port) {
    return 'El puerto mixto no puede ser $value, se restableció a $port';
  }

  @override
  String get restartCore => 'Reiniciar núcleo';

  @override
  String get installUpdate => 'Instalar actualización';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index de $count';
  }

  @override
  String get coreStarting => 'Iniciando núcleo';

  @override
  String get coreStartingDesc => 'Conectando con el núcleo';

  @override
  String get coreRunning => 'Núcleo en ejecución';

  @override
  String get coreRunningDesc => 'La app está conectada al núcleo';

  @override
  String get forceRestartCore => 'Forzar reinicio';

  @override
  String get configWarnings => 'Advertencias de configuración';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count advertencias al cargar la configuración',
      one: '1 advertencia al cargar la configuración',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'Puerto HTTP';

  @override
  String get dnsServer => 'Servidor DNS';

  @override
  String get serviceFaults => 'Servicios no iniciados';

  @override
  String get faultAddressInUse => 'La dirección ya está en uso.';

  @override
  String get faultAddressNotAvailable =>
      'La dirección no existe en este dispositivo.';

  @override
  String get faultPermissionDenied => 'Permiso denegado.';

  @override
  String get tunStartFailed =>
      'TUN no pudo iniciarse y no se volverá a intentar en esta ejecución.';

  @override
  String get vpnPermissionNotGranted =>
      'No se concedió el permiso de VPN, así que la VPN no se inició. Una VPN siempre activa configurada en otra app también lo impide.';

  @override
  String get vpnServiceStartFailed => 'No se pudo iniciar el servicio VPN.';

  @override
  String get requestPath => 'Ruta';

  @override
  String get statusCode => 'Código de estado';

  @override
  String get contentKind => 'Tipo';

  @override
  String get httpRewritten => 'Reescritas';

  @override
  String get httpAnswerReject => 'Rechazada';

  @override
  String get httpAnswerRedirect => 'Redirigida';

  @override
  String get httpAnswerScript => 'Respuesta de script';

  @override
  String get httpBodyText => 'Texto';

  @override
  String get httpBodyImage => 'Imagen';

  @override
  String get regexReplace => 'Reemplazo por regex';

  @override
  String get owningConnection => 'Conexión';

  @override
  String get selectHttpRequest => 'Selecciona una solicitud';

  @override
  String get selectHttpRequestHint =>
      'Aquí aparecerán su solicitud, su respuesta y sus tiempos';

  @override
  String httpConditionShows(String count) {
    return 'Solicitudes mostradas: $count';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '$field en la lista';
  }

  @override
  String get httpConditionTip =>
      'Las condiciones de un mismo campo se cumplen con una de ellas; las de campos distintos, todas.';

  @override
  String get meshNetworks => 'Red en malla';

  @override
  String get enableTailscale => 'Activar Tailscale';

  @override
  String get tailnetOff => 'Desactivado';

  @override
  String get tailnetIdle => 'Se conecta al iniciar';

  @override
  String get needsSignIn => 'Requiere iniciar sesión';

  @override
  String get needsApproval => 'Pendiente de aprobación';

  @override
  String get tailnetFailed => 'Error';

  @override
  String get localAddress => 'Dirección de este dispositivo';

  @override
  String get meshTunOffNote =>
      'Sin TUN, solo las apps que usan el proxy acceden a esta red.';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get exitNode => 'Nodo de salida';

  @override
  String get acceptSubnetRoutes => 'Aceptar rutas de subred';

  @override
  String get meshDevices => 'Dispositivos';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total en línea';
  }

  @override
  String get meshExitNodeNote =>
      'El nodo de salida solo se usa para el tráfico que las reglas o grupos envían a TAILSCALE.';

  @override
  String get meshSubnetBypassNote =>
      'Mientras se omiten las direcciones privadas, las rutas en 10.0.0.0/8 y 192.168.0.0/16 no pasan por FlClash.';

  @override
  String get deviceName => 'Nombre del dispositivo';

  @override
  String get controlServer => 'Servidor de control';

  @override
  String get authKey => 'Clave de autenticación';

  @override
  String optionalUsesNamed(Object name) {
    return 'Opcional, si no, $name';
  }

  @override
  String get optionalUsesOfficialControl =>
      'Opcional, si no, Tailscale oficial';

  @override
  String get authKeyEmptyTip => 'Opcional, si no, por navegador';

  @override
  String get advancedOptions => 'Avanzado';

  @override
  String get ephemeralDevice => 'Dispositivo efímero';

  @override
  String get exitNodeLanAccess => 'Permitir acceso a la LAN con nodo de salida';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get signOutTailscaleTip =>
      'Este dispositivo sale de la tailnet hasta que vuelvas a iniciar sesión.';

  @override
  String onlineDevices(Object count) {
    return 'En línea $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'Desconectados $count';
  }

  @override
  String lastSeenAt(Object time) {
    return 'Visto $time';
  }

  @override
  String get subnetRoutes => 'Rutas de subred';

  @override
  String get keyExpiry => 'Caducidad de la clave';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return 'Retransmitido por $via';
  }

  @override
  String pingViaPeer(Object via) {
    return 'Retransmitido por el par $via';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale conectado';

  @override
  String get tailnetConnectingTitle => 'Conectando a Tailscale';

  @override
  String get tailnetConnectingDesc =>
      'Obteniendo la información de la red del servidor de control.';

  @override
  String get tailnetSignInTitle => 'Inicia sesión en Tailscale';

  @override
  String get tailnetSignInDesc =>
      'Se conecta al terminar de iniciar sesión en el navegador.';

  @override
  String get tailnetApprovalTitle =>
      'Esperando la aprobación del administrador';

  @override
  String get tailnetApprovalDesc =>
      'Sesión iniciada. Se conecta cuando un administrador apruebe el dispositivo.';

  @override
  String get tailnetFailedTitle => 'Tailscale no pudo conectarse';

  @override
  String get manage => 'Administrar';

  @override
  String get notSignedIn => 'Sin sesión';

  @override
  String thisDeviceAddress(Object address) {
    return 'Este dispositivo $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return 'Nodo de salida: $name';
  }

  @override
  String get updateRequiredTitle => 'Actualización requerida';

  @override
  String get updateRequiredDesc =>
      'Esta versión ya no es compatible. Actualiza FlClash para continuar.';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · Riesgo de seguridad detectado';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return 'Puntuación $score/100 ($count riesgo(s) crítico(s)). Revisa y protege.';
  }

  @override
  String get securityAuditTitle => 'Escáner de seguridad VPN';

  @override
  String get securityAuditSubtitle =>
      'Detecta MITM, secuestro de hosts, nodos sin cifrar y fugas';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — Toca para ver detalles y proteger';
  }

  @override
  String get securityLevelSafe => 'Seguro';

  @override
  String get securityLevelCaution => 'Precaución';

  @override
  String get securityLevelDanger => 'Peligroso';

  @override
  String get securityLevelTrusted => 'Confiable';

  @override
  String get securityRescan => 'Volver a escanear';

  @override
  String get securityScannedCounts => 'Elementos analizados';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies nodos · $rules reglas';
  }

  @override
  String get securityAutoHarden => 'Proteger y reforzar ahora';

  @override
  String get securityAutoHardenDesc =>
      'Bloquear LAN/controlador, forzar DoH DNS y activar privacidad máxima';

  @override
  String get securityAutoHardenApplied =>
      'Protección de seguridad aplicada a la configuración activa';

  @override
  String get securityTrustProfile =>
      'Confiar en este perfil y no volver a recordar';

  @override
  String get securityTrustProfileDesc =>
      'Silencia alertas repetidas para este perfil (aún avisa ante MITM o suplantación bancaria)';

  @override
  String get securityTrustedProfileTitle =>
      'Perfil confiable (Alertas silenciadas)';

  @override
  String get securityTrustedProfileDesc =>
      'Toca para restaurar las alertas de seguridad predeterminadas';

  @override
  String get securityTrustApplied =>
      'Perfil marcado como confiable y alertas silenciadas';

  @override
  String get securityUntrustApplied =>
      'Alertas de seguridad predeterminadas restauradas';

  @override
  String get securityFindingsTitle => 'Resultados del análisis';

  @override
  String get securityNoRisksTitle => 'No se encontraron riesgos peligrosos';

  @override
  String get securityNoRisksDesc =>
      'No se halló MITM, secuestro de hosts, controlador expuesto ni proxies sin cifrar.';

  @override
  String get securityFindingMitmTitle => 'Inspección HTTPS (MITM) habilitada';

  @override
  String get securityFindingMitmDesc =>
      'El perfil activa descifrado TLS que puede leer contraseñas y tokens.';

  @override
  String get securityFindingControllerTitle =>
      'Controlador externo expuesto sin protección';

  @override
  String get securityFindingControllerDesc =>
      'La API de control se expone fuera de localhost o sin secreto.';

  @override
  String get securityFindingHostsTitle =>
      'Dominios bancarios o de cuentas secuestrados en Hosts';

  @override
  String get securityFindingHostsDesc =>
      'Las reglas hosts redirigen servicios sensibles a IPs personalizadas.';

  @override
  String get securityFindingPlaintextTitle =>
      'Nodos sin cifrado o con cifrado débil';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '$count nodo(s) envían tráfico sin cifrar o sin TLS.';
  }

  @override
  String get securityFindingSkipVerifyTitle =>
      'Verificación de certificado TLS desactivada';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count nodo(s) omiten la verificación TLS (riesgo MITM).';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      'Nodos túnel 4G / SNI (puerto 80 WS o SNI personalizado)';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count nodo(s) usan encapsulado 4G/SNI. Prefiere nodos TLS puerto 443 para tráfico sensible.';
  }

  @override
  String get securityFindingHttpSubTitle =>
      'El enlace de suscripción usa HTTP sin cifrar';

  @override
  String get securityFindingHttpSubDesc =>
      'La suscripción usa HTTP plano, exponiendo a manipulación en tránsito.';

  @override
  String get securityFindingHttpProviderTitle =>
      'Proveedores remotos usan HTTP sin cifrar';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count proveedor(es) descargan mediante HTTP sin cifrar.';
  }

  @override
  String get securityFindingAllowLanTitle =>
      'Compartir por LAN habilitado en el perfil';

  @override
  String get securityFindingAllowLanDesc =>
      'Los puertos proxy locales quedan expuestos en la misma red Wi-Fi.';

  @override
  String get securityFindingLanRouteTitle =>
      'Tráfico de red local privada enrutado al proxy';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '$count regla(s) envían IPs privadas locales a través del proxy.';
  }

  @override
  String get securityFindingPlainDnsTitle =>
      'Servidores DNS personalizados sin cifrar';

  @override
  String get securityFindingPlainDnsDesc =>
      'Este DNS sin DoH/DoT permite registrar las consultas de dominio.';

  @override
  String get securityFindingUnscannedTitle =>
      'No se pudo analizar el perfil por completo';

  @override
  String get securityFindingUnscannedDesc =>
      'El YAML del perfil está dañado o supera el límite de 4 MB; revísalo manualmente antes de confiar.';

  @override
  String get smartHubTitle => 'Smart Hub';

  @override
  String get smartHubSubtitle =>
      'Ajustes rápidos, diagnóstico, prueba de velocidad y cuenta del portal';

  @override
  String get smartPresetsSection => 'Ajustes rápidos y protección';

  @override
  String get smartDiagnosticsSection => 'Diagnóstico y herramientas';

  @override
  String get smartAccountSection => 'Suscripción y cuenta';

  @override
  String get optimize4gPreset => 'Optimización móvil 4G/5G';

  @override
  String get optimize4gPresetDesc =>
      'Bloquea QUIC UDP 443/853 para pasar a TCP, modo Global, MTU 1400, sin IPv6/H3 · Reinicia VPN';

  @override
  String get optimize4gAppliedTip => 'Optimización móvil 4G/5G aplicada';

  @override
  String get speedBoostPreset => 'SpeedBoost';

  @override
  String get speedBoostPresetDesc =>
      'Activa concurrencia TCP, latencia unificada y control BBR';

  @override
  String get speedBoostAppliedTip => 'SpeedBoost aplicado';

  @override
  String get adBlockShieldTitle => 'Escudo contra anuncios y rastreadores';

  @override
  String get adBlockShieldDesc =>
      'Bloquea dominios conocidos de anuncios y telemetría';

  @override
  String get adBlockShieldAppliedTip => 'Escudo contra anuncios activado';

  @override
  String get adBlockShieldDisabledTip => 'Escudo contra anuncios desactivado';

  @override
  String get smartFailoverTitle => 'Conmutación inteligente';

  @override
  String get smartFailoverDesc =>
      'Detecta tráfico detenido de forma pasiva y cambia al nodo más rápido';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return 'Último cambio: $from -> $to';
  }

  @override
  String get privacyScreenShield => 'Escudo de privacidad de pantalla';

  @override
  String get privacyScreenShieldDesc =>
      'Oculta el contenido en capturas de pantalla y selector de apps';

  @override
  String get customSniSection => 'Anulación de SNI personalizada';

  @override
  String get customSniHostLabel => 'Nombre de host SNI';

  @override
  String get customSniApply => 'Aplicar SNI';

  @override
  String get customSniClear => 'Borrar SNI';

  @override
  String customSniAppliedTip(Object host) {
    return 'SNI personalizado establecido en $host';
  }

  @override
  String get customSniClearedTip => 'Anulación de SNI borrada';

  @override
  String get customSniInvalidTip =>
      'Introduce un dominio válido (no se permiten direcciones IP)';

  @override
  String get customSniOversizedWarning =>
      'El perfil supera 4 MB; se omitió la anulación SNI por seguridad.';

  @override
  String get speedtestTitle => 'Prueba de velocidad del nodo activo';

  @override
  String get speedtestSubtitle =>
      'Mide velocidad de descarga real y TTFB con tu proxy actual';

  @override
  String get speedtestRun => 'Iniciar prueba';

  @override
  String get speedtestRunning => 'Probando conexión activa...';

  @override
  String get speedtestVpnRequired =>
      'Inicia la VPN antes de ejecutar la prueba';

  @override
  String get speedtestThroughputLabel => 'Velocidad de descarga';

  @override
  String get speedtestTtfbLabel => 'Primer byte (TTFB)';

  @override
  String get speedtestTransferredLabel => 'Transferido';

  @override
  String get speedtestEndpointLabel => 'Servidor de prueba';

  @override
  String get speedtestFailedLabel => 'Prueba fallida';

  @override
  String get speedtestActiveNote =>
      'Mide el rendimiento en la conexión activa sin cambiar tu nodo seleccionado. Las pruebas multinodo en segundo plano están previstas para una próxima versión.';

  @override
  String get leakCheckTitle => 'Comprobación de fugas DNS e IP';

  @override
  String get leakCheckDesc =>
      'Compara la IP del túnel frente a la directa, DNS cifrado e IPv6';

  @override
  String get leakCheckProtected => 'Protegido (túnel activo)';

  @override
  String get leakCheckExposed => 'Sin aislamiento / Salida directa';

  @override
  String get leakCheckTunnelIp => 'IP de salida del túnel';

  @override
  String get leakCheckDirectIp => 'IP directa del proveedor';

  @override
  String get leakCheckDnsStatus => 'DNS cifrado / Fake-IP';

  @override
  String get leakCheckDnsSafe => 'Activo (protegido)';

  @override
  String get leakCheckDnsWarn => 'Sin cifrar o desactivado';

  @override
  String get leakCheckIpv6Safe => 'No se detectó fuga IPv6';

  @override
  String get leakCheckIpv6Warn => 'IPv6 coincide con la salida directa';

  @override
  String get leakCheckWebRtcNote =>
      'Activa la privacidad de IP WebRTC en tu navegador junto con DNS cifrado para evitar exponer interfaces locales.';

  @override
  String get dataPlanTitle => 'Plan de datos y cuota';

  @override
  String get dataPlanSubtitle =>
      'Controla cuota de datos, vencimiento y alertas de uso';

  @override
  String get dataPlanNoSubscription =>
      'El perfil activo no informa cuota de suscripción';

  @override
  String get dataPlanRemainingLabel => 'Cuota restante';

  @override
  String get dataPlanCountdownLabel => 'Tiempo restante';

  @override
  String get dataPlanDailyBudgetLabel => 'Presupuesto diario';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / día';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return '$days días restantes';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return '$hours horas restantes';
  }

  @override
  String get dataPlanExpired => 'Caducado';

  @override
  String get expiryAlertsToggle => 'Alertas de vencimiento y cuota';

  @override
  String get expiryAlertsToggleDesc =>
      'Avisa antes de que caduque la suscripción o se agote la cuota';

  @override
  String get dataPlanOpenUsage => 'Ver uso detallado';

  @override
  String get dataPlanOpenUsageDesc =>
      'Consulta el tráfico por app, dominio y nodo';

  @override
  String get portalAccountTitle => 'Sincronización de cuenta del portal';

  @override
  String get portalAccountSubtitle =>
      'Inicia sesión para sincronizar cuota, dispositivos y sesiones';

  @override
  String get portalAccountSync => 'Conectar cuenta del portal';

  @override
  String get portalConnectSubtitle =>
      'Vincula el panel para actualizar los metadatos de suscripción';

  @override
  String portalConnectedAs(Object email) {
    return 'Conectado como $email';
  }

  @override
  String get portalOriginLabel => 'URL del portal';

  @override
  String get portalEmailLabel => 'Correo electrónico';

  @override
  String get portalPasswordLabel => 'Contraseña';

  @override
  String get portalRememberLogin => 'Recordar URL y correo';

  @override
  String get portalRememberLoginDesc =>
      'Guarda solo URL y correo (nunca se guardan contraseñas)';

  @override
  String get portalSecurityFooter =>
      'Las contraseñas solo se usan para iniciar sesión y nunca se guardan en disco. Solo se almacena el token de sesión.';

  @override
  String get portalSignInSync => 'Iniciar sesión y sincronizar';

  @override
  String get portalSigningIn => 'Iniciando sesión...';

  @override
  String get portalRefreshSync => 'Actualizar plan y sesiones';

  @override
  String get portalDisconnect => 'Desconectar cuenta del portal';

  @override
  String get portalConnectedTip => 'Cuenta del portal conectada y sincronizada';

  @override
  String get portalDisconnectedTip =>
      'Cuenta desconectada y datos guardados borrados';

  @override
  String get portalSessionExpired =>
      'La sesión del portal caducó; inicia sesión de nuevo';

  @override
  String get portalInvalidUrl => 'Introduce una URL http:// o https:// válida';

  @override
  String get portalInvalidEmail => 'Introduce una dirección de correo válida';

  @override
  String get portalNoUrlReturned =>
      'Sesión iniciada, pero no se devolvió enlace de suscripción';

  @override
  String get portalPlanName => 'Plan';

  @override
  String get portalDevicesLabel => 'Dispositivos';

  @override
  String get portalResetDayLabel => 'Día de reinicio';

  @override
  String portalResetDayValue(Object day) {
    return 'Día $day del mes';
  }

  @override
  String get portalCopySubLink => 'Copiar enlace de suscripción';

  @override
  String portalActiveSessionsTitle(Object count) {
    return 'Sesiones activas ($count)';
  }

  @override
  String get portalNoActiveSessions =>
      'Este portal no informa sesiones activas';

  @override
  String get portalQuickActions => 'Accesos del portal';

  @override
  String get portalOpenPlans => 'Planes y renovación';

  @override
  String get portalOpenOrders => 'Pedidos';

  @override
  String get portalOpenInvite => 'Invitaciones';

  @override
  String get portalOpenTickets => 'Tickets de soporte';

  @override
  String get bankPrivacyTitle => 'Privacidad bancaria';

  @override
  String get bankPrivacySubtitle =>
      'Oculta las opciones de depuración antes de abrir apps bancarias';

  @override
  String get bankPrivacyStatusSafe => 'Protegido · Depuración oculta';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return 'Expuesto ($count activas)';
  }

  @override
  String get bankPrivacyPermissionLabel => 'Permiso del sistema';

  @override
  String get bankPrivacyPermissionGranted => 'Concedido';

  @override
  String get bankPrivacyPermissionMissing => 'Requiere configuración única';

  @override
  String get bankPrivacyToggleTitle => 'Ocultar depuración para banca';

  @override
  String get bankPrivacyToggleDescOn =>
      'La depuración está oculta; desactívala al terminar para restaurar';

  @override
  String get bankPrivacyToggleDescOff =>
      'Desactiva temporalmente la depuración USB e inalámbrica';

  @override
  String get bankPrivacySetupSection => 'Configuración única de permiso';

  @override
  String get bankPrivacySetupDesc =>
      'Ejecuta este comando una vez desde ADB en tu equipo o desde una consola autorizada para alternar Opciones de desarrollador:';

  @override
  String get bankPrivacyCopyAdbCommand => 'Copiar comando ADB';

  @override
  String get bankPrivacyCopyShellCommand => 'Copiar comando shell';

  @override
  String get bankPrivacyRecheckPermission => 'Comprobar permiso';

  @override
  String get bankPrivacyFlagsSection => 'Opciones de desarrollador';

  @override
  String get bankPrivacyFlagUsb => 'Depuración USB';

  @override
  String get bankPrivacyFlagWifi => 'Depuración inalámbrica';

  @override
  String get bankPrivacyFlagDev => 'Opciones de desarrollador';

  @override
  String get bankPrivacyFlagOn => 'Activado';

  @override
  String get bankPrivacyFlagHidden => 'Oculto';

  @override
  String get bankPrivacyOpenDevSettings => 'Abrir Opciones de desarrollador';

  @override
  String get tetherHubTitle => 'Centro de uso compartido VPN';

  @override
  String get tetherHubSubtitle =>
      'Comparte la VPN por proxy Wi-Fi/LAN y código QR';

  @override
  String get tetherRefreshIp => 'Actualizar IP LAN';

  @override
  String get tetherStatusReady => 'Listo para dispositivos LAN';

  @override
  String get tetherStatusLanOff => 'Permitir LAN está desactivado';

  @override
  String get tetherStatusNoIp => 'No se encontró ninguna IPv4 LAN activa';

  @override
  String get tetherAllowLanDesc =>
      'Acepta conexiones proxy HTTP y SOCKS5 de dispositivos en tu red local';

  @override
  String get tetherAllowLanEnabledTip => 'Compartición de proxy LAN activada';

  @override
  String get tetherAllowLanDisabledTip =>
      'Compartición de proxy LAN desactivada';

  @override
  String get tetherAllowLanApplyErrorTitle => 'No se pudo aplicar Permitir LAN';

  @override
  String get tetherAllowLanApplyError =>
      'No se pudo aplicar la configuración al núcleo. Se restauró el ajuste anterior.';

  @override
  String get tetherEndpointSection => 'Punto de acceso del proxy LAN';

  @override
  String get tetherInterfaceIpLabel => 'IP de interfaz LAN';

  @override
  String get tetherHostIpLabel => 'IP de host';

  @override
  String get tetherPortLabel => 'Puerto';

  @override
  String get tetherProxyUrlLabel => 'URL de proxy HTTP';

  @override
  String get tetherNoLanAddressTitle =>
      'No se detectó ninguna dirección IPv4 LAN';

  @override
  String get tetherNoLanAddressDesc =>
      'Conéctate a Wi-Fi, Ethernet o activa el punto de acceso del dispositivo y pulsa Actualizar.';

  @override
  String get tetherShowQrButton => 'Mostrar QR';

  @override
  String get tetherCopyEndpoint => 'Copiar dirección';

  @override
  String get tetherRoadmapSection => 'Hoja de ruta Fase 2';

  @override
  String get tetherPhase2InfoTitle =>
      'Punto de acceso TUN sin proxy en la Fase 2';

  @override
  String get tetherPhase2InfoDesc =>
      'El proxy LAN HTTP y SOCKS5 funciona de inmediato en todos los dispositivos. El punto de acceso TUN transparente sin proxy llegará en la Fase 2 con el núcleo Rust personalizado.';

  @override
  String get tetherQrTitle => 'QR de proxy LAN';

  @override
  String get tetherQrScanHint =>
      'Escanea o copia esta dirección proxy en otro dispositivo de la misma red';

  @override
  String get tetherGuideSection => 'Configuración del cliente';

  @override
  String get tetherGuideMobileTitle => 'iOS y Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Ajustes de Wi-Fi -> Proxy manual -> Host $host, Puerto $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows y macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return 'Ajustes de proxy de red -> Manual HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote =>
      'Ambos dispositivos deben estar conectados a la misma red Wi-Fi, LAN o punto de acceso con Permitir LAN activado.';

  @override
  String get quickControlCenter => 'Control Center';

  @override
  String get dailyTraffic => 'Tráfico diario';

  @override
  String get dailyTrafficDesc =>
      'Registra el tráfico diario con historial local de hasta 400 días';

  @override
  String get dailyTrafficToday => 'Hoy';

  @override
  String get dailyTraffic7Days => '7 días';

  @override
  String get dailyTraffic30Days => '30 días';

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
    return 'Gráfico de tráfico diario de los últimos $count días, pico $peak';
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
  String get dailyTrafficRecord => 'Registrar tráfico diario (400 días)';

  @override
  String get dailyTrafficRecordDesc =>
      'Guardar totales diarios para los gráficos del panel';

  @override
  String get dailyTrafficClearHistory => 'Clear Traffic History';

  @override
  String get clearDailyTraffic => 'Borrar historial de tráfico';

  @override
  String get clearDailyTrafficConfirm =>
      '¿Borrar todos los registros diarios de tráfico guardados?';

  @override
  String get dailyTrafficClearedTip => 'Cleared daily traffic history';

  @override
  String get quotaExhaustedHint => 'Datos agotados o plan vencido';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '$avg/día · Suficiente hasta vencer';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '$avg/día · ~$days d restantes';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return 'Prom. $avg/día';
  }

  @override
  String get appTrafficTitle => 'Uso de red por aplicación';

  @override
  String get appTrafficSubtitle =>
      'Ver datos usados y velocidad en vivo de cada aplicación con su icono';

  @override
  String get appTrafficRefresh => 'Actualizar';

  @override
  String get appTrafficReset => 'Reiniciar contador de sesión';

  @override
  String get appTrafficResetDone =>
      'Contadores de tráfico por aplicación reiniciados';

  @override
  String get appTrafficSystemTraffic => 'Sistema / Otros';

  @override
  String appTrafficActiveApps(Object count) {
    return '$count aplicación(es) activa(s)';
  }

  @override
  String get appTrafficSortSpeed => 'Velocidad en vivo';

  @override
  String get appTrafficSortTotal => 'Datos totales';

  @override
  String get appTrafficListTitle => 'Detalle por aplicación';

  @override
  String get appTrafficEmptyTitle => 'Aún no hay datos de aplicaciones';

  @override
  String get appTrafficEmptyDesc =>
      'Activa la VPN y navega para ver la velocidad y el consumo por aplicación.';

  @override
  String get appTrafficIdle => 'Inactivo';

  @override
  String appTrafficConns(Object count) {
    return '$count conex.';
  }

  @override
  String get dashboardCarrierBankTitle => 'Plan de datos y privacidad bancaria';

  @override
  String get dashboardCarrierBankDesc =>
      'Estado del plan de datos en tiempo real y privacidad de depuración en un toque para apps bancarias';

  @override
  String get dashboardCarrierBankToggleTitle => 'Ocultar depuración (Banco)';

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
  String get updateVerifying => 'Verificando actualización';

  @override
  String get updateVerifyingDesc =>
      'Comprobando la firma SHA-256 para verificar la integridad...';

  @override
  String get updateInstalling => 'Instalando actualización';

  @override
  String get updateInstallingDesc =>
      'Confirma el aviso del sistema para completar la actualización. El APK se eliminará automáticamente.';

  @override
  String get updateReadyAutoCleanDesc =>
      'Verificado y listo. El APK se eliminará automáticamente tras actualizar.';

  @override
  String get updateDeleteFile => 'Eliminar APK';

  @override
  String get updateInstallNow => 'Instalar ahora';

  @override
  String get adbNotPairedStatus => 'Not paired';

  @override
  String get adbPairCodeLabel => '6-digit Pairing Code';

  @override
  String get adbPairHostLabel => 'IP / Host (optional)';

  @override
  String get adbPairInvalidCode => 'Enter a valid 6-digit pairing code';

  @override
  String get adbPairManualToggle => 'Entrada manual (Respaldo)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return 'Detected $host:$port — pull down notification to enter 6-digit code';
  }

  @override
  String get adbPairNotificationShown =>
      'Notificación activa: abre Depuración inalámbrica y pulsa Vincular dispositivo con código';

  @override
  String get adbPairOpenSettings => 'Open Wireless Debugging Settings';

  @override
  String get adbPairPortLabel => 'Pairing Port (optional)';

  @override
  String get adbPairShowNotification =>
      'Activar notificación de detección automática';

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
  String get autoStartOnBoot => 'Iniciar automáticamente al arrancar';

  @override
  String get autoStartOnBootDesc =>
      'Iniciar la VPN tras reiniciar el dispositivo';

  @override
  String get autoTestAfterSubUpdate =>
      'Auto ping servers after subscription update';

  @override
  String get autoTestAfterSubUpdateDesc =>
      'Wait 2s after profile refresh then measure latencies automatically when connected';

  @override
  String get autoVpnOffWifi => 'Desconectar automáticamente en Wi-Fi';

  @override
  String get autoVpnOffWifiDesc =>
      'Detener la VPN cuando el Wi-Fi esté disponible';

  @override
  String get autoVpnOnCellular => 'Conectar automáticamente en 4G/5G';

  @override
  String get autoVpnOnCellularDesc =>
      'Conectar la VPN automáticamente al cambiar a datos móviles';

  @override
  String get autoVpnOnUntrustedWifi => 'Auto-connect VPN on untrusted Wi-Fi';

  @override
  String get autoVpnOnUntrustedWifiDesc =>
      'Automatically enable VPN whenever joining a Wi-Fi not in your Trusted list';

  @override
  String get autoVpnSectionDesc =>
      'Usa eventos de red sin permiso de ubicación. El cambio manual pausa el modo automático 45 segundos.';

  @override
  String get autoVpnSectionTitle => 'VPN automática y arranque';

  @override
  String get autoVpnTrustedWifiOnly => 'Auto-disconnect only on Trusted Wi-Fi';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      'Keep VPN active on public Wi-Fi; auto-stop only on Wi-Fi SSIDs listed below';

  @override
  String get automationSectionTitle => 'Automation & Smart Defaults';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      'Requiere emparejar Depuración inalámbrica una vez (o Shizuku/Root) — toca para configurar';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      'Toca para permitir que FlClash cambie estas opciones sin necesitar VPN, ADB o Root';

  @override
  String get bankPrivacyGrantAutoTitle =>
      'Conceder permiso único (necesario una vez)';

  @override
  String get batteryUnrestrictedDesc =>
      'Evita que el sistema cierre la VPN o el punto de acceso con pantalla apagada';

  @override
  String get batteryUnrestrictedTitle =>
      'Mantener activo en segundo plano (Sin restricción de batería)';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return 'SNI $host aplicado al perfil (nodos Reality intactos).';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return 'Aplicar \"$host\" al perfil activo';
  }

  @override
  String get carrierCustomHostDnsRow => 'Resolución DNS 4G';

  @override
  String get carrierCustomHostHttpRow => 'Puerto HTTP 80';

  @override
  String get carrierCustomHostInvalid =>
      'Introduce un dominio válido (ej. m.tiktok.com)';

  @override
  String get carrierCustomHostLabel => 'Dominio / SNI';

  @override
  String get carrierCustomHostNoCellular =>
      'No se detectó red móvil 4G/5G activa.';

  @override
  String get carrierCustomHostRun => 'Probar host por SIM 4G directa';

  @override
  String get carrierCustomHostRunning => 'Probando por 4G directo...';

  @override
  String get carrierCustomHostSection =>
      'Probador personalizado de SNI / Host 4G';

  @override
  String get carrierCustomHostTlsRow => 'Conexión TLS 443';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => 'Plan de datos del operador';

  @override
  String get carrierPlanLienQuan => 'Arena of Valor (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => 'Nodos estándar';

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
  String get carrierProbeAutoMatch =>
      'Seleccionar nodo compatible automáticamente';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return 'Cambiado al nodo compatible $node';
  }

  @override
  String get carrierProbeBlocked => 'Cerrado';

  @override
  String get carrierProbeCarrierLabel => 'Operador';

  @override
  String get carrierProbeNoMatchingNode =>
      'No se encontró ningún nodo compatible en el perfil actual';

  @override
  String get carrierProbeNodesSection => 'Nodos del perfil por plan';

  @override
  String carrierProbeReachableMs(Object ms) {
    return 'Activo · ${ms}ms';
  }

  @override
  String get carrierProbeRun => 'Escanear planes SIM 4G';

  @override
  String get carrierProbeRunning => 'Probando planes del operador 4G...';

  @override
  String get carrierProbeStatusAllBlocked =>
      'No hay hosts de plan accesibles en los puertos 443 u 80';

  @override
  String get carrierProbeStatusGeneralData =>
      'Datos 4G principales activos (todos los hosts accesibles)';

  @override
  String get carrierProbeStatusNoCellular =>
      'Datos móviles apagados — activa 4G para escanear';

  @override
  String get carrierProbeStatusPlanHosts =>
      'Hosts de servicio del plan accesibles en 4G/5G';

  @override
  String get carrierProbeSubtitle =>
      'Detecta planes de operador 4G (TikTok, YouTube, Garena, TV360…) y elige el nodo compatible';

  @override
  String get carrierProbeTitle => 'Diagnóstico de planes de datos SIM';

  @override
  String get delayTestConcurrency => 'Concurrencia de ping';

  @override
  String delayTestConcurrencySlots(int count) {
    return '$count nodos a la vez';
  }

  @override
  String get hideTimeoutProxiesDesc =>
      'Keep proxy list clean by hiding unreachable nodes';

  @override
  String get homeWidgetAddDesc =>
      'Velocidad, interruptor rápido, dispositivos, vencimiento y escudo en inicio';

  @override
  String get homeWidgetAddTitle => 'Añadir widget de inicio';

  @override
  String get homeWidgetPinFallback =>
      'Mantén pulsado el inicio → Widgets → arrastra FlClash';

  @override
  String get homeWidgetPinRequested =>
      'Confirma añadir el widget de FlClash a tu pantalla de inicio';

  @override
  String hotspotCopiedTip(Object address) {
    return 'Dirección copiada: $address';
  }

  @override
  String get hotspotLanProxy => 'Compartir proxy LAN en punto de acceso';

  @override
  String get hotspotLanProxyDesc =>
      'Habilitar proxy local para dispositivos conectados al hotspot sin root';

  @override
  String get hotspotProxyAddress => 'Dirección del proxy (tocar para copiar)';

  @override
  String get hotspotRootEnabledTip => 'Túnel hotspot root activado';

  @override
  String get hotspotRootFailed =>
      'No se pudo activar el túnel root. Verifica VPN TUN, el punto de acceso Wi-Fi y el permiso su.';

  @override
  String get hotspotRootShare => 'Túnel hotspot transparente (Root)';

  @override
  String get hotspotRootShareDesc =>
      'Enrutar tráfico del hotspot directamente por TUN con iptables y su';

  @override
  String get hotspotSectionDesc =>
      'El modo sin root comparte proxy HTTP/SOCKS por LAN. El modo root enruta todo el tráfico por TUN.';

  @override
  String get hotspotSectionTitle => 'Compartir VPN por Hotspot';

  @override
  String get mtuPreset4gVn => '1400 · 4G/5G (Recomendado)';

  @override
  String get mtuPresetCustom => 'Personalizado...';

  @override
  String get mtuPresetIpv6Min => '1280 · Mínimo IPv6 (alta compatibilidad)';

  @override
  String get mtuPresetJumbo => '9000 · Jumbo Frame';

  @override
  String get mtuPresetStandard => '1500 · Estándar';

  @override
  String get networkAutoSwitchDesc =>
      'Cambia automáticamente al nodo más rápido del plan en 4G y restaura el nodo habitual en Wi-Fi';

  @override
  String get networkAutoSwitchTitle =>
      'Cambio automático de nodo (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => 'Compatibilidad por fabricante';

  @override
  String get oemHuaweiGuideDesc =>
      'Activa \"Permitir depuración ADB solo en modo carga\" en Opciones de desarrollador y desactiva la gestión automática de batería para FlClash.';

  @override
  String get oemHuaweiGuideTitle => 'Huawei / Honor (EMUI & MagicOS)';

  @override
  String get oemOpenBackgroundSettings =>
      'Abrir ajustes de batería y segundo plano del fabricante';

  @override
  String get oemOppoVivoGuideDesc =>
      'Activa \"Desactivar supervisión de permisos\" al final de Opciones de desarrollador.';

  @override
  String get oemOppoVivoGuideTitle =>
      'OPPO / Realme / Vivo (ColorOS y OriginOS)';

  @override
  String get oemSamsungGuideDesc =>
      'Configura la batería de FlClash en \"Sin restricciones\" y añádela a \"Aplicaciones que nunca entran en reposo\" para que el punto de acceso no se detenga.';

  @override
  String get oemSamsungGuideTitle => 'Samsung Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      'Activa el inicio automático en Phone Master y mantén ADB / Opciones de desarrollador activos para evitar el cierre del servicio.';

  @override
  String get oemTranssionGuideTitle => 'Tecno / Infinix / itel (HiOS & XOS)';

  @override
  String get oemXiaomiGuideDesc =>
      'Activa también \"Depuración USB (Ajustes de seguridad)\" en Opciones de desarrollador.';

  @override
  String get oemXiaomiGuideTitle => 'Xiaomi / Redmi / POCO (MIUI y HyperOS)';

  @override
  String get securitySectionFooter =>
      'La API local escucha solo en loopback con secreto aleatorio. La protección de pantalla oculta vistas previas.';

  @override
  String get securitySectionTitle => 'Seguridad y privacidad';

  @override
  String get systemKillSwitch => 'Interruptor de bloqueo VPN del sistema';

  @override
  String get systemKillSwitchDesc =>
      'Abre ajustes de VPN de Android para activar VPN siempre activa y bloquear sin VPN';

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
      'Permiso de red local denegado: con la pila gvisor, la LAN no es accesible.';

  @override
  String get geodataLoader => 'Modo geo de poca memoria';

  @override
  String get stackMode => 'Modo de pila';

  @override
  String get sourceIp => 'IP de origen';

  @override
  String get restartCoreTip => '¿Seguro que quieres reiniciar el núcleo?';

  @override
  String get forceRestartCoreTip =>
      '¿Seguro que quieres forzar el reinicio del núcleo?';

  @override
  String get ipQualityLevel => 'Nivel';

  @override
  String get ipFlags => 'Indicadores';

  @override
  String get ipQualitySource => 'Respondido por';

  @override
  String get congestionControllerDesc =>
      'El control de congestión TCP solo funciona con la pila mips.';

  @override
  String get ipQualityShort => 'Calidad';

  @override
  String get totalDownload => 'Descargado';

  @override
  String get totalUpload => 'Subido';

  @override
  String get editDashboard => 'Editar panel';

  @override
  String get mitmSkipHttpRulePolicy =>
      'Las reglas URL-REGEX y USER-AGENT solo admiten una política REJECT';

  @override
  String get mitmSkipConditional =>
      'Las reescrituras condicionales no son compatibles';

  @override
  String get mitmSkipNotDownloaded => 'Su archivo aún no se ha descargado';

  @override
  String get batchLineInputTip => 'Un elemento por línea';

  @override
  String updateCleanedTip(Object version, Object size) {
    return 'Actualizado a v$version y APK de instalación eliminado ($size).';
  }

  @override
  String get selectFastestProxy => 'Elegir nodo más rápido';

  @override
  String get autoFailover => 'Cambio automático ante caídas';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return 'Cambiado al nodo más rápido: $proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return 'Cambio automático a $proxy ($delay)';
  }

  @override
  String get noAvailableProxyTip => 'No se encontró ningún nodo disponible';

  @override
  String get optimize4gTitle => 'Preajuste 4G y Global';

  @override
  String get optimize4gPresetFooter =>
      'Enruta DNS mediante el proxy con TUN MTU 1400 y bloquea UDP 443/853 para respaldo TCP inmediato.';

  @override
  String get versionGateTitle => 'Actualización requerida';

  @override
  String get versionGateDefaultDesc =>
      'Esta versión ya no es compatible. Actualiza FlClash para continuar.';

  @override
  String get versionGateDownload => 'Descargar actualización';

  @override
  String get versionGateRetry => 'Comprobar de nuevo';

  @override
  String get bypassEssentialApps => 'Omitir apps bancarias y públicas';

  @override
  String bypassEssentialAppsTip(Object count) {
    return 'Se omitió la VPN para $count apps esenciales de banca/servicios públicos';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return 'Queda pocos datos en la suscripción activa (~$percent%)';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return 'La suscripción activa vence en unos $days día(s)';
  }

  @override
  String get subExpiredOrExhaustedWarning =>
      'La suscripción activa caducó o agotó sus datos';

  @override
  String get activeDevices => 'Dispositivos activos';

  @override
  String devicesShort(Object value) {
    return '$value dispositivos';
  }

  @override
  String get devicesNotReported => 'No informado por el plan';

  @override
  String get openPlanPortal => 'Abrir portal del plan';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return 'Dispositivos activos ($online/$limit) superan el límite';
  }

  @override
  String get quotaForecast => 'Previsión de datos';

  @override
  String quotaDailyBudget(Object budget) {
    return 'Uso seguro ~$budget/día';
  }

  @override
  String get smartHealthTitle => 'Salud de conexión';

  @override
  String get smartHealthExcellent => 'Excelente';

  @override
  String get smartHealthStable => 'Estable';

  @override
  String get smartHealthAttention => 'Revisar';

  @override
  String get smartHealthStopped => 'VPN detenida';

  @override
  String get smartSelfHealTitle => 'Autorreparación en 1 toque';

  @override
  String get smartSelfHealDesc =>
      'Limpia DNS, verifica el nodo actual y cambia solo si no responde';

  @override
  String get smartSelfHealRun => 'Reparar red';

  @override
  String get smartSelfHealRunning => 'Reparando...';

  @override
  String get smartHealStartVpnFirst =>
      'Enciende la VPN antes de ejecutar la reparación';

  @override
  String get smartHealStepClean =>
      'Paso 1/4: Limpiando DNS y flujos detenidos...';

  @override
  String get smartHealStepProbe => 'Paso 2/4: Verificando el nodo activo...';

  @override
  String get smartHealStepFallback =>
      'Paso 3/4: Buscando primer nodo alternativo...';

  @override
  String get smartHealStepVerify => 'Paso 4/4: Verificando sesión única...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return 'El nodo $node funciona bien ($delay)';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return 'Cambiado con éxito al nodo $node';
  }

  @override
  String get smartHealDoneFailed =>
      'No se pudo verificar el nodo. Actualiza tu suscripción.';

  @override
  String get smartFootprintTitle => 'Sesión de este dispositivo';

  @override
  String get smartFootprintIdle => 'Inactivo (VPN apagada)';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1 nodo ($node) · $count flujos';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return '$nodes nodos activos a la vez ($count flujos)';
  }

  @override
  String get smartFootprintCleanup => 'Reducir flujos a 1 solo nodo';

  @override
  String get smartFootprintCleanedTip => 'Conexiones antiguas cerradas';

  @override
  String get smartModesSection => 'Modos inteligentes';

  @override
  String get smartModeSingleDevice => 'Protección estricta 1 dispositivo';

  @override
  String get smartModeSingleDeviceDesc =>
      'Fija 1 nodo, cierra flujos al cambiar y desactiva IPv6';

  @override
  String get smartModeSingleDeviceApplied =>
      'Protección estricta 1 dispositivo aplicada';

  @override
  String get smartModePrivacyMax => 'Escudo de privacidad máxima';

  @override
  String get smartModePrivacyMaxDesc =>
      'Oculta las IP y bloquea capturas de pantalla en Android';

  @override
  String get smartModePrivacyMaxApplied =>
      'Escudo de privacidad máxima activado';

  @override
  String get smartTopConsumers => 'Mayor consumo actual';

  @override
  String get smartTopConsumersEmpty => 'Sin tráfico activo aún';

  @override
  String get planName => 'Nombre del plan';

  @override
  String subExpiringHoursWarning(Object hours) {
    return 'El plan vence en aprox. $hours h. Renuévalo pronto.';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · Alerta del plan';
  }

  @override
  String get smartMultiWebTitle => 'Prueba multi-web y ping';

  @override
  String get smartMultiWebRunning => 'Comprobando varios sitios...';

  @override
  String get smartMultiWebDesc =>
      'Prueba simultánea de Google, YouTube, TikTok, ChatGPT, GitHub y Discord';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total sitios activos · media ${avgMs}ms';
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
      'Shizuku no instalado — opcional usando ADB inalámbrico';

  @override
  String get smartSharingTrafficSection => 'Compartir red y tráfico';

  @override
  String get tetherBackendRoot => 'Root automático (su)';

  @override
  String get quotaDailyBudgetLabel => 'Presupuesto diario';

  @override
  String get adbDaemonReadyBadge =>
      'Servicio persistente listo (4G sin Wi-Fi OK)';

  @override
  String get tetherLegacyAndroidTitle => 'Dispositivo Android 8–10';

  @override
  String get tetherLegacyAndroidDesc =>
      'El punto de acceso por ADB inalámbrico requiere Android 11+. Usa el modo Root o Proxy LAN abajo.';

  @override
  String get oemOpenDeveloperOptions => 'Abrir Opciones de desarrollador';

  @override
  String get carrierProbeStatusZeroRated =>
      'SIM 0d — ¡Plan(es) zero-rating activos detectados!';

  @override
  String get carrierProbeEmptyNodes => 'No hay nodos activos para clasificar';

  @override
  String get carrierPlanGenericZero => '0d / Otros Bug-Host';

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
  String get tetherUpstreamRouteLabel => 'Protección contra fugas de IP';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return 'VPN bloqueada ($iface)';
  }

  @override
  String get tetherUpstreamHealing => 'Reconectando túnel VPN...';

  @override
  String get tetherUpstreamVerifying => 'Verificando ruta VPN...';

  @override
  String get bankPrivacyHeroSafeTitle => 'Seguro para abrir apps bancarias';

  @override
  String get bankPrivacyHeroSafeDesc =>
      'Opciones de desarrollador, depuración USB y depuración inalámbrica están ocultas.';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return '$count ajuste(s) de depuración activado(s)';
  }

  @override
  String get bankPrivacyHeroExposedDesc =>
      'Algunas apps bancarias y billeteras pueden bloquear el acceso mientras el modo desarrollador esté activo.';

  @override
  String get bankPrivacyChipDev => 'Modo Dev';

  @override
  String get bankPrivacyChipUsb => 'Dep. USB';

  @override
  String get bankPrivacyChipWifi => 'ADB Inal.';

  @override
  String get bankPrivacyChipHidden => 'Oculto';

  @override
  String get bankPrivacyChipOn => 'Activo';

  @override
  String get bankPrivacyControlSection => 'Modo de ocultación y permisos';

  @override
  String get bankPrivacyMasterToggleTitle => 'Ocultar depuración para bancos';

  @override
  String get bankPrivacyMasterToggleDescOff =>
      'Activa para ocultar según el modo elegido abajo (guarda tus ajustes para restaurarlos luego)';

  @override
  String get bankPrivacyMasterToggleDescOn =>
      'Toda la depuración está oculta — desactívalo cuando quieras para restaurar';

  @override
  String get bankPrivacyCopyAdbTitle => 'Copiar comando ADB para PC';

  @override
  String get bankPrivacyCopyAdbCopied => 'Comando ADB copiado al portapapeles';

  @override
  String get bankPrivacyHotspotWarnTitle => 'Hotspot VPN activo actualmente';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Ocultar la depuración USB detiene el servicio ADB en Android 11+ y puede pausar el hotspot VPN hasta restaurarlo.';

  @override
  String get bankPrivacyFlagDevTitle => 'Opciones de desarrollador';

  @override
  String get bankPrivacyFlagUsbTitle => 'Depuración USB';

  @override
  String get bankPrivacyFlagWifiTitle => 'Depuración inalámbrica';

  @override
  String get bankPrivacyBankToolsSection => 'Atajos bancarios y acceso rápido';

  @override
  String get bankPrivacyBypassBankTitle => 'Excluir apps bancarias de la VPN';

  @override
  String get bankPrivacyBypassBankDesc =>
      'Permite que bancos y carteras usen conexión directa sin pasar por la IP de la VPN';

  @override
  String get bankPrivacyManageAccessTitle =>
      'Personalizar control de acceso por app';

  @override
  String get bankPrivacyTileTipTitle => 'Acceso rápido: \"Ocultar Dev\"';

  @override
  String get bankPrivacyTileTipDesc =>
      'Desliza Ajustes rápidos -> Editar -> añade el botón de FlClash para alternar desde cualquier pantalla';

  @override
  String get bankPrivacyHotspotShortcutTitle =>
      'Ocultar modo Dev para usar el banco';

  @override
  String get bankPrivacyHotspotShortcutDescSafe =>
      'Depuración oculta — seguro para apps bancarias';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return '$count ajuste(s) activado(s) — toca para ocultar antes de abrir tu banco';
  }

  @override
  String get carrierProbeSupportedSimsLabel => 'SIM compatibles';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'HTTP 80 abierto (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      'Sin datos principales, puerto HTTP 80 (KLVTLT) abierto — elige un nodo WebSocket 80 / KLVTLT';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      'Puerto HTTP 80 (KLVTLT) abierto y TLS 443 bloqueado — prefiere nodos WebSocket puerto 80';

  @override
  String get bankPrivacyHeroHotspotSafeTitle => 'Dev oculto · USB Debug activo';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      'Opciones de desarrollador y ADB inalámbrico ocultos manteniendo Depuración USB para que el Hotspot VPN nunca se corte.';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      'Dev oculto · Depuración USB sigue activa para Hotspot (bancos estrictos pueden bloquearlo)';

  @override
  String get bankPrivacyModeKeepHotspotTitle =>
      'Mantener Depuración USB · Hotspot VPN';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      'Mantiene Depuración USB activa para compartir Wi-Fi VPN por 4G/5G y oculta solo Dev y ADB Wi-Fi. Bancos estrictos pueden bloquearlo.';

  @override
  String get bankPrivacyModeFullTitle => 'Ocultar todo · Bancos más estrictos';

  @override
  String get bankPrivacyModeFullDesc =>
      'Desactiva Opciones de desarrollador, USB y ADB inalámbrico. Pausa el Hotspot ADB hasta restaurar.';

  @override
  String get bankPrivacyOfflineFullWarnTitle => 'En 4G/5G sin Wi-Fi ahora';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      'Ocultar Depuración USB detiene TCP 5555 en Android 11+. Restaura con Wi-Fi o usa Proxy LAN para compartir de nuevo.';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return 'Omitiendo VPN para $count apps bancarias y billeteras (activo)';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return 'Se desactivó la omisión VPN para $count apps bancarias';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      'SIM sin datos: mantenlo desactivado y usa un nodo de tu país para tener internet en el banco.';

  @override
  String get bankPrivacyHeroDebugOnlyTitle =>
      '2 depuraciones ocultas · Listo para banco';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'Depuración USB e inalámbrica desactivadas (Opciones de desarrollador activas) — desactiva para restaurar';

  @override
  String get bankPrivacyModeDebugOnlyTitle =>
      'Ocultar 2 depuraciones · Mantener Dev (Predeterminado)';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      'Apaga depuración USB e inalámbrica sin ocultar Opciones de desarrollador. Pausa Hotspot ADB hasta restaurar.';

  @override
  String get bankPrivacyHotspotCompatLabel => 'Hotspot VPN';

  @override
  String get bankPrivacyHotspotCompatReady =>
      'Disponible (Depuración USB activa)';

  @override
  String get bankPrivacyHotspotCompatPaused =>
      'Pausado (Depuración USB apagada)';

  @override
  String get bankPrivacyFlagUsbDescOn =>
      'Activa (necesaria para Hotspot VPN · apágala antes de abrir bancos)';

  @override
  String get bankPrivacyFlagWifiDescOn =>
      'Activa (apágala para ocultarla a los bancos)';

  @override
  String get bankPrivacyFlagDevDescOn =>
      'Activa (la mayoría de bancos la permiten con depuración USB/Wi-Fi apagada)';

  @override
  String get bankPrivacyFlagHiddenDesc =>
      'Desactivado · Oculto para apps bancarias';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return 'Desactivado y oculto: $flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return 'Activado: $flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection =>
      'Lanzador bancario seguro (1 toque)';

  @override
  String get bankPrivacyQuickLaunchEmpty =>
      'No se detectaron apps bancarias instaladas';

  @override
  String get bankPrivacyQuickLaunchHint =>
      'Toca para ocultar depuración y abrir directamente';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return 'Mostrar $count apps bancarias más';
  }

  @override
  String get bankPrivacyQuickLaunchLess => 'Mostrar menos apps bancarias';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return 'Depuración oculta · Abriendo $app';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => 'Temporizador de auto-restauración';

  @override
  String get bankPrivacyAutoRestoreOff => 'Desactivado';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get bankPrivacyAutoRestoreDesc =>
      'Vuelve a activar la depuración automáticamente tras usar el banco';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return 'Se restaurará en ~$minutes min (o pulsa Listo en la notificación)';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return 'Temporizador: $value';
  }

  @override
  String get tetherBankProxySection =>
      'Compartir Wi-Fi apto para bancos (Proxy LAN · Sin ADB)';

  @override
  String get tetherBankProxyToggleTitle =>
      'Compartir VPN por Proxy HTTP (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc =>
      'Comparte VPN/datos sin Depuración USB — compatible con apps bancarias estrictas';

  @override
  String get tetherBankProxyOpenSystemHotspot =>
      'Abrir ajustes de Hotspot del sistema';

  @override
  String get tetherBankProxyHideDebugNow =>
      'Ocultar 2 depuraciones ahora (manteniendo Proxy LAN)';

  @override
  String get tetherBankProxyGuideTitle => 'Configuración en 2 pasos';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return 'Activa el Hotspot del sistema -> En el otro dispositivo pon Proxy manual: $address';
  }

  @override
  String get carrierCustomHostCaptiveWarn =>
      'Se detectó redirección de recarga del operador en HTTP 80';

  @override
  String get dashboardCarrierBankTapProbe =>
      'Toca para inspeccionar planes SIM y probar SNI';

  @override
  String get bankPrivacyAuditSection => 'Auditoría previa de banca';

  @override
  String get bankPrivacyAuditFlagsTitle => 'Depuración USB e inalámbrica';

  @override
  String get bankPrivacyAuditFlagsOk => 'Oculto · seguro para apps bancarias';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return '$count indicador(es) activo(s) · Toca para ocultar';
  }

  @override
  String get bankPrivacyAuditBypassTitle => 'Exclusión VPN bancaria';

  @override
  String get bankPrivacyAuditBypassNone =>
      'No se detectaron apps bancarias compatibles';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return '$bypassed app(s) bancarias en conexión directa';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return '$bypassed/$total apps excluidas · Toca para añadir';
  }

  @override
  String get bankPrivacyAuditA11yTitle => 'Servicios de accesibilidad';

  @override
  String get bankPrivacyAuditA11yOk => '0 servicios externos activos · Seguro';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return '$count activo(s) ($names) · Algunos bancos pueden alertar';
  }

  @override
  String get bankPrivacyPinShortcutTooltip =>
      'Fijar acceso directo seguro en pantalla de inicio';

  @override
  String get bankPrivacyManageCustomAppsTitle =>
      'Fijar apps seguras personalizadas';

  @override
  String get bankPrivacyManageCustomAppsDesc =>
      'Añadir otras apps al lanzador seguro de 1 toque';

  @override
  String get bankPrivacyManageCustomAppsSearchHint => 'Nombre de app o paquete';

  @override
  String get bankPrivacyManageCustomAppsEmpty =>
      'No se encontraron aplicaciones.';

  @override
  String get tetherBankProxyPacTitle => 'Configuración automática PAC (URL)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return 'URL PAC copiada: $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'Código QR de configuración PAC';

  @override
  String get tetherBankProxyPacQrSubtitle =>
      'Red interna y apps bancarias en directo automático para clientes';

  @override
  String get tetherBankProxyPacQrDesc =>
      'En iPhone/iPad (Wi-Fi → Proxy HTTP → Automático) o PC, pega esta URL PAC. La red local y banca irán directo automáticamente.';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return 'SNI activo: $host';
  }

  @override
  String get carrierCustomHostActiveDesc =>
      'Toca para restaurar el SNI/Host original del perfil';

  @override
  String get carrierCustomHostApplyDesc =>
      'Sobrescribe TLS SNI / WS Host de forma segura (sin tocar Reality)';

  @override
  String get carrierCustomHostRevertedTip =>
      'Perfil restaurado al SNI/Host original.';

  @override
  String get bankPrivacyGuardSection => 'Protección bancaria continua';

  @override
  String get bankPrivacyGuardTitle => 'Notificación fija de estado';

  @override
  String get bankPrivacyGuardDesc =>
      'Muestra siempre el estado de depuración USB (toca para ocultar/restaurar) y avisa al abrir apps bancarias';

  @override
  String get bankPrivacyGuardUsageTitle =>
      'Detectar apertura de apps bancarias';

  @override
  String get bankPrivacyGuardUsageReady =>
      'Activo · Muestra una alerta rápida al abrir un banco con depuración activa';

  @override
  String get bankPrivacyGuardUsageNeed =>
      'Toca para permitir Acceso de uso (auto-concede vía ADB o abre Ajustes)';

  @override
  String get bankPrivacyGuardUsageNeedGuard =>
      'Acceso de uso concedido — toca para activar la notificación de guardia continua';

  @override
  String get bankPrivacyGuardNotifPermTitle =>
      'Se requiere permiso de notificaciones';

  @override
  String get bankPrivacyGuardNotifPermDesc =>
      'Toca para abrir Ajustes y permitir notificaciones de FlClash';

  @override
  String get bankPrivacyGuardNeedSecureDesc =>
      'Concede también el permiso único de Ajustes seguros para alternar al instante desde la alerta';

  @override
  String get coreMemoryMode => 'Límite de memoria del núcleo';

  @override
  String get coreMemoryModeDesc =>
      'Límite suave en Go para evitar cierres en segundo plano en Android';

  @override
  String get coreMemoryModeLow => 'Bajo consumo (96 MB)';

  @override
  String get coreMemoryModeBalanced => 'Equilibrado (160 MB)';

  @override
  String get coreMemoryModeMaximum => 'Máximo (Sin límite)';

  @override
  String get resetCellularIpTitle => 'Renovar IP 4G/5G';

  @override
  String get resetCellularIpDesc =>
      'Alterna el modo Avión (~3s) vía Shizuku / ADB / Root para renovar la IP 4G/5G (usa datos móviles si hay hotspot activo)';

  @override
  String get resetCellularIpRunning => 'Renovando IP 4G/5G...';

  @override
  String get resetCellularIpDone =>
      'Datos móviles reiniciados y sockets actualizados.';

  @override
  String get resetCellularIpNeedPrivilege =>
      'Activa Shizuku o la depuración inalámbrica primero en Compartir.';

  @override
  String get resetCellularIpFailed =>
      'No se pudieron alternar los datos móviles automáticamente.';

  @override
  String get resetCellularIpConfirmDesc =>
      'Alterna brevemente el modo Avión (~3 s) para obtener una nueva IP 4G/5G del operador y actualizar las conexiones. Cambia automáticamente a datos móviles si hay hotspot o ADB inalámbrico por Wi-Fi activo. Nota: con VPN activa, la IP del servidor VPN solo cambia al cambiar de nodo proxy.';

  @override
  String get resetCellularIpModeAirplane => 'Modo Avión';

  @override
  String get resetCellularIpModeData => 'Datos móviles';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return 'IP 4G/5G cambiada ($mode): $before -> $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return 'Se reinició $mode, pero el operador asignó la misma IP ($ip). Inténtalo de nuevo en unos segundos.';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return '4G/5G reconectado ($mode): $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return 'Se alternó $mode; esperando reconexión 4G/5G. Revisa la señal antes de reintentar.';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return 'Se alternó $mode con Wi-Fi activo; desactiva Wi-Fi primero para ver y renovar tu IP 4G/5G.';
  }

  @override
  String get resetCellularIpDataOff =>
      'Los datos móviles están desactivados. Activa 4G/5G primero para renovar la IP.';

  @override
  String get resetCellularIpAirplaneOn =>
      'El modo Avión está activo. Desactívalo antes de renovar la IP 4G/5G.';

  @override
  String get dashboardMoveUp => 'Subir';

  @override
  String get dashboardMoveDown => 'Bajar';

  @override
  String vpnAddress(Object family) {
    return 'CIDR de $family';
  }

  @override
  String invalidVpnAddress(Object family) {
    return 'Introduce una dirección y un prefijo $family válidos.';
  }

  @override
  String get vpnAddressHint => 'Elige direcciones fuera del rango fake-ip.';

  @override
  String get vpnAddressSpace4 => 'IP y DNS (+1) necesitan dos hosts.';

  @override
  String get vpnAddressSpace6 => 'DNS (+1) fuera de la subred.';

  @override
  String get updateInstallPermissionRequired => 'Se necesita un permiso';

  @override
  String get updateInstallPermissionDesc =>
      'FlClash aún no tiene permiso para instalar aplicaciones, así que Android bloquearía esta actualización. Activa «Instalar aplicaciones desconocidas» para FlClash en los ajustes del sistema y vuelve para instalar la actualización.';

  @override
  String systemProxyFailed(Object reason) {
    return 'No se pudo configurar el proxy del sistema: $reason';
  }

  @override
  String get decoyEvasionSection =>
      'Anti-DPI (SNI señuelo y fragmentación TLS)';

  @override
  String get decoyEvasionFooter =>
      'Usa decoy222 sin root en Android y TransmitFile sin administrador en Windows. Los nodos con parámetros spoof conservan su propia configuración.';

  @override
  String get autoDecoySniTitle => 'SNI señuelo automático (decoy222)';

  @override
  String get autoDecoySniDesc =>
      'Envía automáticamente un ClientHello TLS señuelo con el dominio del servidor cuando difiere del SNI TLS';

  @override
  String get autoDecoySniEnabledTip => 'SNI señuelo automático activado';

  @override
  String get autoDecoySniDisabledTip => 'SNI señuelo automático desactivado';

  @override
  String get tlsFragmentTitle => 'Fragmentación de TLS ClientHello';

  @override
  String get tlsFragmentDesc =>
      'Divide TLS ClientHello en registros más pequeños en nodos TCP TLS sin señuelo';

  @override
  String get tlsFragmentEnabledTip => 'Fragmentación TLS ClientHello activada';

  @override
  String get tlsFragmentDisabledTip =>
      'Fragmentación TLS ClientHello desactivada';

  @override
  String get customDecoySniLabel => 'SNI señuelo manual';

  @override
  String get decoyTtlLabel => 'TTL señuelo';

  @override
  String get decoyTtlHint => 'Auto (0) o 1-255';

  @override
  String get decoyTtlInvalidTip => 'Introduce un TTL entre 0 (auto) y 255';

  @override
  String get decoyManualApply => 'Aplicar Anti-DPI';

  @override
  String get decoyManualReset => 'Restablecer';

  @override
  String get decoyManualAppliedTip => 'SNI señuelo y TTL manuales aplicados';

  @override
  String get decoyManualClearedTip => 'SNI señuelo y TTL manuales borrados';

  @override
  String get decoyTtlNeedsSniTip =>
      'TTL señuelo guardado. Activa SNI señuelo automático o introduce un SNI señuelo manual para aplicarlo.';

  @override
  String get decoyMethodLabel => 'Método señuelo';

  @override
  String get decoyMethodHello => 'decoy222 (Hello compacto)';

  @override
  String get decoyMethodSwap => 'Swap (ClientHello completo)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      'Permite que apps del sistema usen red directa (VoWiFi, portal) con IPv6 — no es exclusión bancaria · Reinicia VPN';

  @override
  String get subAutoLaunch =>
      'Inicia la app al entrar al sistema · Instantáneo';

  @override
  String get subSilentLaunch => 'Inicia minimizado en la bandeja · Instantáneo';

  @override
  String get subAutoRun => 'Conecta VPN al abrir la app · Instantáneo';

  @override
  String get subMinimizeOnExit =>
      'Mantiene VPN activo al cerrar la ventana · Instantáneo';

  @override
  String get subExcludeRecents => 'Oculta la app de Recientes · Instantáneo';

  @override
  String get subNotificationStop =>
      'Añade botón Detener en la notificación · Instantáneo';

  @override
  String get subAllowLan =>
      'Comparte proxy HTTP/SOCKS5 en la LAN · Instantáneo';

  @override
  String get subExternalController =>
      'Activa API local para paneles o scripts · Instantáneo';

  @override
  String get subExternalControllerCors =>
      'Permite CORS para paneles web locales · Instantáneo';

  @override
  String get subAuthentication =>
      'Pide usuario/clave en el puerto proxy · Instantáneo';

  @override
  String get subTrafficUsage =>
      'Registra uso en SQLite (activa procesos) · Instantáneo';

  @override
  String get subFindProcess =>
      'Identifica apps para reglas y métricas · Instantáneo';

  @override
  String get subAutoCloseConnections =>
      'Cierra conexiones viejas al cambiar de nodo · Instantáneo';

  @override
  String get subOnlyStatisticsProxy =>
      'Cuenta solo tráfico VPN en el total diario · Instantáneo';

  @override
  String get subCheckCertificate =>
      'Verifica certificados TLS estrictamente · Instantáneo';

  @override
  String get subAppendSystemDns =>
      'Añade DNS del sistema (puede filtrar) · Aplica ~2s';

  @override
  String get subOpenLogs => 'Guarda registros para diagnóstico · Instantáneo';

  @override
  String get subUnifiedDelay =>
      'Mide RTT real sin pico de handshake TLS · Instantáneo';

  @override
  String get subTcpConcurrent =>
      'Prueba todas las IP en paralelo · Instantáneo';

  @override
  String get subVpnEnable =>
      'Enruta el tráfico por el túnel VPN · Reinicia VPN';

  @override
  String get subTunEnable =>
      'Crea adaptador virtual para capturar todo · Instantáneo';

  @override
  String get subVpnSystemProxy =>
      'Declara proxy HTTP junto al VPN · Reinicia VPN';

  @override
  String get subDesktopSystemProxy =>
      'Configura el proxy del sistema · Instantáneo';

  @override
  String get subVpnIpv6 => 'Activa IPv6 en VPN (apagar en 4G) · Reinicia VPN';

  @override
  String get subDnsHijacking =>
      'Redirige DNS puerto 53 para evitar fugas · Reinicia VPN';

  @override
  String get subBypassPrivateRoute =>
      'Mantiene acceso directo a dispositivos LAN · Aplica ~2s';

  @override
  String get subPacMode => 'Usa un script PAC para el proxy · Instantáneo';

  @override
  String get subDisableKeepAlive => 'Desactiva TCP keep-alive · Instantáneo';

  @override
  String get hubTitle => 'Centro';

  @override
  String get hubUtilitiesSection => 'Herramientas diarias';

  @override
  String get hubShareAndPrivilegesSection => 'Sharing & System Privileges';

  @override
  String get hubEssentialsSection => 'Esenciales';

  @override
  String get hubAdvancedSection => 'Núcleo y avanzado';

  @override
  String get expertModeTitle => 'Modo experto';

  @override
  String get expertModeDesc => 'Muestra TUN, DNS, MITM, Reglas y Registros';

  @override
  String get expertBadgeLabel => 'Experto';

  @override
  String get networkOptimizeTitle => 'Red y Anti-DPI';

  @override
  String get networkOptimizeSubtitle =>
      'Modos de red, Decoy SNI y bloqueo de anuncios';

  @override
  String get networkModeSection => 'Modo de red (elige 1)';

  @override
  String get networkModeStandardTitle => 'Estándar';

  @override
  String get networkModeStandardDesc =>
      'Mantiene enrutamiento y DNS del perfil · Aplica ~2s';

  @override
  String get networkModeStandardTip => 'Cambiado a modo Estándar';

  @override
  String get networkMode4gTitle => '4G y SIM cero';

  @override
  String get networkModeSpeedTitle => 'Impulso Wi-Fi y PC';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return '$decoy decoy · $fragment frag. · $plain HTTP/plano';
  }

  @override
  String get dpiAdvancedSection => 'Opciones DPI avanzadas';

  @override
  String get dpiDecoySniHint =>
      'SNI señuelo para ISP (distinto del SNI real del servidor)';

  @override
  String get realSniOverrideHint => 'SNI real enviado al servidor VPN';

  @override
  String get carrierAssistantTitle => 'Asistente SIM 4G';

  @override
  String get carrierAssistantDesc =>
      'Diagnóstico SIM, prueba de hosts y SNI real';

  @override
  String get adbSetupTitle => 'Permisos del sistema';

  @override
  String get adbSetupDesc =>
      'Empareja una vez para compartir VPN y ocultar depuración sin Root';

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
  String get tetherLanAndPermissions => 'Proxy LAN y permisos';

  @override
  String get bankAdvancedFlagsSection => 'Nivel y banderas del sistema';

  @override
  String get bankQuickTileHint =>
      'Consejo: añade el mosaico de privacidad bancaria en Ajustes rápidos.';

  @override
  String get networkDoctorTitle => 'Doctor de red';

  @override
  String get networkDoctorDesc =>
      'Salud, autorreparación, velocidad y fugas DNS/IP';

  @override
  String get serviceUnlockCheckTitle => 'Comprobar desbloqueo de servicios';

  @override
  String get serviceUnlockCheckDesc => 'Prueba Google, YouTube, ChatGPT y más';

  @override
  String get privacySafetyTitle => 'Privacidad y seguridad';

  @override
  String get privacySafetyDesc =>
      'Ocultar IP, captura y protección de 1 dispositivo';

  @override
  String get singleDeviceGuardLockedTip =>
      'Bloqueado mientras la protección de 1 dispositivo esté activa.';

  @override
  String get singleDeviceGuardDisabledTip =>
      'Protección de 1 dispositivo desactivada y ajustes restaurados.';

  @override
  String get trafficLiveTab => 'En vivo';

  @override
  String get trafficHistoryTab => 'Historial';

  @override
  String get trafficRecordingTitle => 'Niveles de registro de tráfico';

  @override
  String get trafficTierLightTitle => 'Nivel 1 · Total diario ligero';

  @override
  String get trafficTierLightDesc =>
      'Bajo consumo; alimenta la previsión de 30 días';

  @override
  String get trafficTierDeepTitle => 'Nivel 2 · Análisis profundo SQLite';

  @override
  String get trafficTierDeepDesc =>
      'Registra proxy + direct por app/dominio/nodo';

  @override
  String get trafficSourceLiveHint => 'Datos de la sesión actual';

  @override
  String get trafficSourceHistoryHint => 'Fuente: SQLite (proxy + direct)';

  @override
  String get proxySettingsTitle => 'Ajustes de proxy';

  @override
  String get autoFailoverLockedLabel => 'Conmutación bloqueada';

  @override
  String get autoFailoverOnLabel => 'Conmutación activa';

  @override
  String get accessQuickExcludeBanks => 'Excluir bancos VN';

  @override
  String get quickControlTitle => 'Controles rápidos';

  @override
  String get quickControlDpiTitle => 'Red y DPI';

  @override
  String get quickControlHotspotTitle => 'Hotspot VPN';

  @override
  String get quickControlHotspotLanTitle => 'Hotspot y LAN';

  @override
  String get quickControlBankTitle => 'Bancos';

  @override
  String get quickControlDoctorTitle => 'Doctor';

  @override
  String get modeExplainRule =>
      'División inteligente: LAN/local directo, resto por VPN';

  @override
  String get modeExplainGlobal =>
      'Todo el tráfico pasa por el nodo seleccionado';

  @override
  String get modeExplainDirect => 'Todo sale directo sin pasar por VPN';

  @override
  String get onboardingTitle => 'Empieza en 3 pasos';

  @override
  String get onboardingStep1Title => '1. Añade un perfil, Portal o WARP Free';

  @override
  String get onboardingStep2Title => '2. Elige modo 4G o Estándar';

  @override
  String get onboardingStep3Title => '3. Toca Conectar arriba';

  @override
  String get trayAutoDecoySni => 'Auto Decoy SNI';

  @override
  String get trayAllowLan => 'Proxy LAN';

  @override
  String get profileSubDetails => 'Plan, cuenta atrás y presupuesto diario';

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
  String get oomGuardRootTitle => 'Protección Anti-LMK (Root)';

  @override
  String get oomGuardRootDesc =>
      'Mantiene oom_score_adj en -1000 con pantalla encendida para evitar cierres del núcleo VPN (solo escribe si cambia)';

  @override
  String get autoVpnStandbyOnWifi => 'Espera sin rutas en Wi-Fi (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      'Mantiene la sesión VPN en espera sin rutas por defecto en Wi-Fi de confianza en lugar de detener el servicio';

  @override
  String get proxyGroupHighTimeoutTip =>
      'Alta tasa de tiempo agotado en este grupo — toca para volver a probar';

  @override
  String get certPinSha256 => 'Anclaje de certificado TLS (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      'Introduce una huella SHA-256 válida de 64 caracteres hexadecimales (se permiten dos puntos o sha256:).';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return 'Se superpone con el rango Fake-IP ($pool).';
  }

  @override
  String get tetherModeSelectorTitle => 'Elegir modo de compartición';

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
  String get tetherModeProxyTitle => 'Compartir proxy LAN (Sin Root/ADB)';

  @override
  String get tetherModeProxyDesc =>
      'Share HTTP/SOCKS5 proxy over normal Wi-Fi or Hotspot';

  @override
  String get tetherBadgeReady => 'Listo';

  @override
  String get tetherBadgeAlwaysReady => 'Siempre listo';

  @override
  String get tetherBadgeActive => 'Activo';

  @override
  String get tetherBadgeNeedAdb => 'Requiere ADB / Shizuku';

  @override
  String get tetherBadgeNeedRoot => 'Requiere Root (su)';

  @override
  String get tetherBadgeNeedAndroid11 => 'Requiere Android 11+';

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
  String get tetherGuideRootRequestBtn => 'Comprobar y solicitar Root ahora';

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
  String get tetherProxyConfigTitle => 'Configuración de Proxy LAN';

  @override
  String get tetherProxyHttpUrl => 'HTTP Proxy URL';

  @override
  String get tetherProxySocksUrl => 'SOCKS5 Proxy URL';

  @override
  String get tetherProxyAuthHint =>
      'Enable authentication so strangers on shared Wi-Fi cannot use your VPN';

  @override
  String get tetherConfigSectionTitle => 'Configuración de compartición';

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
      'Hotspot Wi-Fi activo · toca para gestionar';

  @override
  String get tetherProxyNeedsVpnBadge => 'Pausado · VPN apagada';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN apagada — inicia la VPN para abrir el puerto :$port';
  }

  @override
  String get tetherProxyStartVpnNow => 'Iniciar VPN para activar Proxy LAN';

  @override
  String get carrierDoctorPortsGeneralData =>
      'Datos 4G/5G generales activos (TLS 443 y HTTP 80 abiertos — no requiere host sin costo)';

  @override
  String get configApplyFailedTip =>
      'No se pudieron aplicar los cambios de configuración';

  @override
  String get tetherProxyHeroSection => 'Proxy LAN (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => 'Estado de permisos y conexión';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip =>
      'Modo en espera activado — enciende el punto de acceso desde el panel de Android para compartir VPN';

  @override
  String get tetherWaitHotspotSharingTip =>
      'Túnel VPN conectado al punto de acceso Wi-Fi activo';

  @override
  String get tetherWaitHotspotDisabledTip => 'Modo en espera desactivado';

  @override
  String get tetherWaitHotspotIdleDesc =>
      'Prepara la compartición VPN sin encender el hotspot — se conecta al activar el punto de acceso de Android';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      'Listo · Activa el punto de acceso Wi-Fi en el panel del sistema para compartir VPN';

  @override
  String get tetherWaitHotspotWaitingVpnDesc =>
      'En espera · Inicia la VPN y activa el punto de acceso del sistema para compartir';

  @override
  String get tetherWaitHotspotNeedPermDesc =>
      'Esperando permisos — abre Permisos del sistema para reactivar';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      'Pausado por Privacidad Bancaria · Se reanuda en modo espera al restaurar la depuración (sin activar Wi-Fi)';

  @override
  String get tetherStartSystemHotspotNowTitle =>
      'Activar punto de acceso Wi-Fi ahora';

  @override
  String get tetherStartSystemHotspotNowDesc =>
      'Inicia el punto de acceso del sistema directamente y conecta la VPN';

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
      'Activa el punto de acceso estándar de Android (sin Root/ADB) o únete al mismo Wi-Fi';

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
  String get tetherStatusWaitingLanIp => 'Esperando dirección LAN';

  @override
  String get tetherBadgeNeedLocalNet => 'Requiere permiso de red local';

  @override
  String get tetherReqLocalNetTitle => 'Permiso de red local';

  @override
  String get tetherReqLocalNetMet =>
      'Permitido acceder a dispositivos en tu LAN / punto de acceso';

  @override
  String get tetherReqLocalNetUnmet =>
      'Android 17 bloquea el tráfico proxy LAN hasta conceder este permiso';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      'El permiso de red local está bloqueado. Actívalo en Información de la app -> Permisos -> Red local.';

  @override
  String get tetherProxyWaitIpGuideHint => '<IP hotspot/Wi-Fi>';

  @override
  String get tetherWaitHotspotArmFailedTip =>
      'No se pudo activar el modo de espera del hotspot. Revisa los permisos e inténtalo de nuevo.';

  @override
  String get tetherVpnNotReadyTip =>
      'La VPN sigue iniciándose o está en espera. Termina de conectarla antes de activar Proxy LAN.';

  @override
  String get adbPairedReconnectStatus => 'Emparejado · Listo para reconectar';

  @override
  String get tetherGuideAdbPairedDesc =>
      'ADB está emparejado y se reconectará automáticamente al compartir el hotspot o toca para gestionar.';

  @override
  String get aboutForkEdition => 'Fork Vietnamita';

  @override
  String get aboutPortalTitle => 'Portal de descargas';

  @override
  String get aboutReleasesTitle => 'Versiones y cambios';

  @override
  String get aboutReportIssueTitle => 'Reportar un problema';

  @override
  String get aboutCopyDiagnostics => 'Copiar diagnóstico';

  @override
  String get aboutSystemSection => 'Compilación y entorno';

  @override
  String get aboutVersionBuild => 'Versión y compilación';

  @override
  String get aboutPlatformArch => 'Plataforma y arquitectura';

  @override
  String get aboutCoreEngine => 'Motor del núcleo';

  @override
  String get aboutReleaseVerify => 'Verificación de versión';

  @override
  String get aboutOtaIntegrity => 'Verificado con SHA-256 y TLS';

  @override
  String get aboutCoreConnected => 'En ejecución';

  @override
  String get aboutCoreConnecting => 'Iniciando';

  @override
  String get aboutCoreIdle => 'Inactivo';

  @override
  String get aboutCoreSeparate => 'Proceso separado';

  @override
  String get aboutCoreEmbedded => 'JNI integrado';

  @override
  String get aboutInstallSetup => 'Instalador';

  @override
  String get aboutInstallPortable => 'Portátil';

  @override
  String get aboutInstallApk => 'APK de Android';

  @override
  String get aboutInstallBundle => 'Paquete de app';

  @override
  String get aboutMaintainerRole =>
      'Mantenimiento del fork, Smart Hub y lanzamientos multiplataforma';

  @override
  String get aboutUpstreamRole =>
      'Proyecto FlClash original, núcleo Concord y Prism UI';

  @override
  String get aboutTapToCopyHint => 'Toca para copiar';

  @override
  String get aboutOpenDeveloperMode => 'Abrir modo desarrollador';

  @override
  String get aboutFooterNote =>
      'Código abierto GNU GPL-3.0 · Gratis y sin anuncios';

  @override
  String get aboutQuickPortal => 'Portal';

  @override
  String get aboutQuickChangelog => 'Cambios';

  @override
  String get aboutQuickCopy => 'Copiar datos';

  @override
  String get subQrTitle => 'Tarjeta QR de suscripción';

  @override
  String get subQrSubtitle =>
      'Guarda una tarjeta QR con el nombre de la suscripción';

  @override
  String get subQrBadge => 'SUSCRIPCIÓN';

  @override
  String get subQrThemeLight => 'Claro';

  @override
  String get subQrThemeDark => 'Oscuro';

  @override
  String get subQrThemeAccent => 'Tema';

  @override
  String get subQrShowHost => 'Mostrar dominio';

  @override
  String get subQrShowPlan => 'Mostrar plan y vencimiento';

  @override
  String get subQrEmbedName => 'Incluir nombre en QR';

  @override
  String get subQrEditName => 'Editar nombre';

  @override
  String get subQrSaveImage => 'Guardar imagen QR';

  @override
  String get subQrSaveFile => 'Guardar archivo';

  @override
  String subQrSavedGallery(String location) {
    return 'Tarjeta QR guardada en Galería ($location)';
  }

  @override
  String get subQrSavedFile => 'Imagen de tarjeta QR guardada';

  @override
  String get subQrSaveFailed => 'No se pudo guardar la imagen QR';

  @override
  String get subQrScanHint =>
      'Escanea con FlClash u otra app Clash para importar';

  @override
  String get subQrScanHintNamed => 'URI Clash · Incluye nombre';

  @override
  String get subQrTrafficLabel => 'Datos';

  @override
  String get subQrExpireLabel => 'Vence';

  @override
  String get subQrUnlimited => 'Ilimitado';

  @override
  String get subQrNameHint => 'Nombre visible en la tarjeta';
}
