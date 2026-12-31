// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get rule => 'Quy tắc';

  @override
  String get rules => 'Quy tắc';

  @override
  String get global => 'Toàn cục';

  @override
  String get direct => 'Trực tiếp';

  @override
  String get dashboard => 'Tổng quan';

  @override
  String get proxies => 'Proxy';

  @override
  String get profile => 'Hồ sơ';

  @override
  String get profiles => 'Hồ sơ';

  @override
  String get tools => 'Công cụ';

  @override
  String get logs => 'Nhật ký';

  @override
  String get resources => 'Tài nguyên';

  @override
  String get usageDay => 'Ngày';

  @override
  String get usageWeek => 'Tuần';

  @override
  String get usageMonth => 'Tháng';

  @override
  String get usageToday => 'Hôm nay';

  @override
  String get usageYesterday => 'Hôm qua';

  @override
  String get usageThisWeek => 'Tuần này';

  @override
  String get usageLastWeek => 'Tuần trước';

  @override
  String get usageThisMonth => 'Tháng này';

  @override
  String get usageLastMonth => 'Tháng trước';

  @override
  String get usagePrevious => 'Trước';

  @override
  String get usageNext => 'Tiếp';

  @override
  String get usageProxy => 'Proxy';

  @override
  String get usageApps => 'Ứng dụng';

  @override
  String get usageDomains => 'Tên miền';

  @override
  String get usageNodes => 'Nút';

  @override
  String usageAllDay(Object period) {
    return '$period, cả ngày';
  }

  @override
  String usageProxyShare(Object percent) {
    return '$percent% qua proxy';
  }

  @override
  String usageLargestShown(Object count) {
    return 'Chỉ hiển thị $count mục lớn nhất';
  }

  @override
  String get usageAllApps => 'Tất cả ứng dụng';

  @override
  String get usageAllDomains => 'Tất cả tên miền';

  @override
  String get usageAllNodes => 'Tất cả nút';

  @override
  String get usageAppDetail => 'Chi tiết ứng dụng';

  @override
  String get usageDomainDetail => 'Chi tiết tên miền';

  @override
  String get usageNodeDetail => 'Chi tiết nút';

  @override
  String get usageHosts => 'Tên máy chủ';

  @override
  String usageShare(Object percent) {
    return '$percent% tổng lưu lượng';
  }

  @override
  String get usageOff => 'Thống kê lưu lượng đang tắt';

  @override
  String get usageOffNotice => 'Lưu lượng mới sẽ không được ghi nhận';

  @override
  String get usageOffDesc =>
      'Bật để ghi lại mức sử dụng theo ứng dụng, tên miền và nút. Dữ liệu chỉ lưu trên thiết bị này.';

  @override
  String get usageNotRecording => 'Không ghi nhận';

  @override
  String get usageNoTraffic => 'Chưa có lưu lượng';

  @override
  String get usageTodayNarrow => 'Nay';

  @override
  String get trafficUsage => 'Lưu lượng sử dụng';

  @override
  String get networkSpeed => 'Tốc độ mạng';

  @override
  String get outboundMode => 'Chế độ định tuyến';

  @override
  String get noProfileDirect => 'Không có hồ sơ, mọi lưu lượng đi trực tiếp';

  @override
  String get serviceStatus => 'Trạng thái dịch vụ';

  @override
  String get serviceRestricted => 'Hạn chế truy cập';

  @override
  String get serviceAvailable => 'Khả dụng';

  @override
  String get serviceUnavailable => 'Không khả dụng';

  @override
  String get serviceFailed => 'Kiểm tra thất bại';

  @override
  String get serviceDisallowedIsp => 'ISP không được phép';

  @override
  String get serviceBlocked => 'Bị chặn';

  @override
  String get serviceUnsupportedRegion => 'Khu vực không được hỗ trợ';

  @override
  String get serviceOriginalsOnly => 'Chỉ nội dung gốc';

  @override
  String get serviceComingSoon => 'Sắp ra mắt';

  @override
  String get servicePending => 'Chưa kiểm tra';

  @override
  String get serviceManage => 'Quản lý dịch vụ';

  @override
  String get serviceCheckAll => 'Kiểm tra tất cả';

  @override
  String get upload => 'Tải lên';

  @override
  String get download => 'Tải xuống';

  @override
  String get usedTraffic => 'Lưu lượng đã dùng';

  @override
  String get totalTraffic => 'Tổng lưu lượng';

  @override
  String get expireTime => 'Thời gian hết hạn';

  @override
  String get nullProfileDesc => 'Thêm hồ sơ để bắt đầu';

  @override
  String get settings => 'Cài đặt';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get defaultText => 'Mặc định';

  @override
  String get more => 'Thêm';

  @override
  String get other => 'Khác';

  @override
  String get about => 'Giới thiệu';

  @override
  String get en => 'Tiếng Anh';

  @override
  String get es => 'Tiếng Tây Ban Nha';

  @override
  String get fr => 'Tiếng Pháp';

  @override
  String get ja => 'Tiếng Nhật';

  @override
  String get ko => 'Tiếng Hàn';

  @override
  String get ru => 'Tiếng Nga';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => 'Tiếng Trung giản thể';

  @override
  String get theme => 'Giao diện';

  @override
  String get extend => 'Mở rộng';

  @override
  String get runtimeConfig => 'Cấu hình đang chạy';

  @override
  String get allowLan => 'Cho phép LAN';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN chỉ hoạt động ở chế độ quản trị viên.';

  @override
  String get minimizeOnExit => 'Thu nhỏ khi thoát';

  @override
  String get autoLaunch => 'Tự khởi động';

  @override
  String get silentLaunch => 'Khởi động ẩn';

  @override
  String get autoRun => 'Tự động chạy';

  @override
  String get autoRunDesc => 'Tự động chạy sẽ bật proxy khi mở ứng dụng.';

  @override
  String get logcat => 'Logcat';

  @override
  String get logcatDesc => 'Tắt Logcat sẽ ẩn mục nhật ký.';

  @override
  String get autoCheckUpdate => 'Tự động kiểm tra cập nhật';

  @override
  String get updateChannel => 'Kênh cập nhật';

  @override
  String get updateChannelStable => 'Ổn định';

  @override
  String get updateChannelPre => 'Thử nghiệm';

  @override
  String get checkCertificate => 'Xác minh chứng chỉ TLS';

  @override
  String get checkCertificateDesc =>
      'Khi tắt xác minh TLS, các gói đăng ký và bản sao lưu có thể bị tấn công trung gian.';

  @override
  String get accessControl => 'Kiểm soát truy cập';

  @override
  String get edit => 'Chỉnh sửa';

  @override
  String get confirm => 'Xác nhận';

  @override
  String get update => 'Cập nhật';

  @override
  String get add => 'Thêm';

  @override
  String get save => 'Lưu';

  @override
  String get delete => 'Xóa';

  @override
  String get seconds => 'giây';

  @override
  String get qrcode => 'Mã QR';

  @override
  String get qrcodeDesc => 'Quét mã QR để lấy hồ sơ';

  @override
  String get url => 'URL';

  @override
  String get link => 'Liên kết';

  @override
  String get file => 'Tệp';

  @override
  String get name => 'Tên';

  @override
  String get profileNameNullValidationDesc => 'Vui lòng nhập tên hồ sơ';

  @override
  String get rename => 'Đổi tên';

  @override
  String get profileUrlNullValidationDesc => 'Vui lòng nhập URL hồ sơ';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Vui lòng nhập URL hồ sơ hợp lệ';

  @override
  String get autoUpdate => 'Tự động cập nhật';

  @override
  String get autoUpdateInterval => 'Chu kỳ tự động cập nhật';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Vui lòng nhập chu kỳ tự động cập nhật';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Vui lòng nhập chu kỳ hợp lệ';

  @override
  String get themeMode => 'Chế độ giao diện';

  @override
  String get themeColor => 'Màu giao diện';

  @override
  String get preview => 'Xem trước';

  @override
  String get auto => 'Tự động';

  @override
  String get light => 'Sáng';

  @override
  String get dark => 'Tối';

  @override
  String get importFromLink => 'Nhập từ liên kết';

  @override
  String get sendFromPhone => 'Gửi từ điện thoại';

  @override
  String get sendFromPhoneTip =>
      'Quét mã bằng camera điện thoại và dán liên kết vào trang vừa mở. Cả hai thiết bị phải dùng chung mạng.';

  @override
  String get sendFromPhoneNoNetwork => 'Thiết bị này chưa kết nối mạng cục bộ';

  @override
  String get sendFromPhonePermissionDenied =>
      'Để nhận liên kết từ điện thoại, FlClash cần quyền Thiết bị ở gần nhằm truy cập mạng cục bộ. Hãy bật quyền này trong cài đặt ứng dụng.';

  @override
  String get sendFromPhonePageTitle => 'Gửi liên kết đến FlClash';

  @override
  String get sendFromPhonePageHint =>
      'Liên kết đăng ký hoặc liên kết chia sẻ proxy';

  @override
  String get send => 'Gửi';

  @override
  String get sendFromPhonePageSent =>
      'Đã gửi. Hãy xác nhận nhập trên thiết bị kia.';

  @override
  String get sendFromPhoneConfirmTitle => 'Nhập liên kết từ điện thoại?';

  @override
  String get shareQrcodeTip =>
      'Quét bằng FlClash trên thiết bị khác để nhập hồ sơ này.';

  @override
  String get qrcodeTooLongTip =>
      'Liên kết quá dài để tạo mã QR. Hãy dùng Sao chép liên kết.';

  @override
  String get submit => 'Gửi';

  @override
  String createProfileFromUrlTip(Object url) {
    return 'Bạn có muốn tạo hồ sơ từ $url không?';
  }

  @override
  String get create => 'Tạo';

  @override
  String get pleaseUploadValidQrcode => 'Vui lòng tải lên mã QR hợp lệ';

  @override
  String get blacklistMode => 'Chế độ danh sách đen';

  @override
  String get whitelistMode => 'Chế độ danh sách trắng';

  @override
  String get selectAll => 'Chọn tất cả';

  @override
  String get cancelSelectAll => 'Bỏ chọn tất cả';

  @override
  String get appAccessControl => 'Kiểm soát truy cập ứng dụng';

  @override
  String get accessControlAllowDesc => 'Chỉ ứng dụng đã chọn mới đi qua VPN';

  @override
  String get accessControlNotAllowDesc =>
      'Ứng dụng đã chọn sẽ được loại trừ khỏi VPN';

  @override
  String get accessControlDisabledDesc => 'Đã tắt kiểm soát truy cập ứng dụng';

  @override
  String accessControlSelectedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chọn $count',
    );
    return '$_temp0';
  }

  @override
  String get port => 'Cổng';

  @override
  String get logLevel => 'Mức nhật ký';

  @override
  String get show => 'Hiện';

  @override
  String get exit => 'Thoát';

  @override
  String get systemProxy => 'Proxy hệ thống';

  @override
  String get safeMode => 'Chế độ an toàn';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (Chế độ an toàn)';
  }

  @override
  String get project => 'Dự án';

  @override
  String get core => 'Nhân';

  @override
  String get ui => 'Giao diện';

  @override
  String get tabAnimation => 'Hiệu ứng chuyển tab';

  @override
  String get desc =>
      'Ứng dụng proxy đa nền tảng dựa trên nhân Concord, đơn giản dễ dùng, mã nguồn mở và không quảng cáo.';

  @override
  String get startVpn => 'Đang khởi động VPN…';

  @override
  String get stopVpn => 'Đang dừng VPN…';

  @override
  String get compatible => 'Chế độ tương thích';

  @override
  String get notSelectedTip => 'Không thể chọn nhóm proxy hiện tại';

  @override
  String get changeProxyFailedTip =>
      'Chuyển proxy thất bại; đã khôi phục lựa chọn trước đó';

  @override
  String get databaseWriteFailedTip => 'Lưu thay đổi thất bại; đã hoàn tác';

  @override
  String get tip => 'Lưu ý';

  @override
  String get account => 'Tài khoản';

  @override
  String get backup => 'Sao lưu';

  @override
  String get backupSuccess => 'Sao lưu thành công';

  @override
  String get noInfo => 'Không có thông tin';

  @override
  String get pleaseBindWebDAV => 'Vui lòng liên kết WebDAV';

  @override
  String get bind => 'Liên kết';

  @override
  String get connectivity => 'Khả năng kết nối: ';

  @override
  String get webDAVConfiguration => 'Cấu hình WebDAV';

  @override
  String get address => 'Địa chỉ';

  @override
  String get addressTip => 'Vui lòng nhập địa chỉ WebDAV hợp lệ';

  @override
  String get password => 'Mật khẩu';

  @override
  String get authentication => 'Xác thực';

  @override
  String get authenticationSystemProxyDesc =>
      'Proxy hệ thống không được áp dụng khi đang bật xác thực.';

  @override
  String get checkUpdate => 'Kiểm tra cập nhật';

  @override
  String get discoverNewVersion => 'Phát hiện phiên bản mới';

  @override
  String get checkUpdateError => 'Ứng dụng đã là phiên bản mới nhất';

  @override
  String get goDownload => 'Tải xuống';

  @override
  String get unknown => 'Không rõ';

  @override
  String get country => 'Khu vực';

  @override
  String get search => 'Tìm kiếm';

  @override
  String get allowBypass => 'Cho phép ứng dụng bỏ qua VPN';

  @override
  String get externalController => 'Bộ điều khiển ngoài';

  @override
  String get externalControllerDesc =>
      'Bộ điều khiển ngoài lắng nghe trên cổng 9090.';

  @override
  String get externalControllerSecret => 'Khóa bộ điều khiển ngoài';

  @override
  String get externalControllerCors => 'Cho phép truy cập liên miền (CORS)';

  @override
  String get externalControllerCorsDesc =>
      'Cho phép bảng điều khiển web kết nối từ các trang khác.';

  @override
  String get ipv6Desc => 'Chỉ nhận lưu lượng IPv6 khi đã bật IPv6.';

  @override
  String get app => 'Ứng dụng';

  @override
  String get general => 'Chung';

  @override
  String get startupAndBackground => 'Khởi động và chạy nền';

  @override
  String get logsAndDiagnostics => 'Nhật ký và chẩn đoán';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => 'Độ trễ thống nhất';

  @override
  String get tcpConcurrent => 'TCP đồng thời';

  @override
  String get requests => 'Yêu cầu';

  @override
  String get recentRequests => 'Yêu cầu gần đây';

  @override
  String get alwaysFindProcess => 'Luôn tìm tiến trình';

  @override
  String get init => 'Khởi tạo';

  @override
  String get infiniteTime => 'Không hết hạn';

  @override
  String get connections => 'Kết nối';

  @override
  String get liveConnections => 'Kết nối thời gian thực';

  @override
  String get speed => 'Tốc độ';

  @override
  String get closeActiveConnections => 'Đóng toàn bộ kết nối đang hoạt động';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kết nối đang hoạt động sẽ đóng.',
      one: '1 kết nối đang hoạt động sẽ đóng.',
    );
    return '$_temp0 Các ứng dụng dùng kết nối này sẽ tự kết nối lại, nhưng tải xuống và cuộc gọi đang diễn ra có thể bị gián đoạn.';
  }

  @override
  String get connectionsAll => 'Tất cả';

  @override
  String get connectionsActive => 'Đang hoạt động';

  @override
  String get connectionsFailed => 'Thất bại';

  @override
  String get connectionsDecrypted => 'Đã giải mã';

  @override
  String get connectionRuleGlobal => 'Chế độ toàn cục';

  @override
  String get connectionRuleNone => 'Không có quy tắc';

  @override
  String get failureRefused => 'Bị từ chối';

  @override
  String get failureUnreachable => 'Không thể truy cập';

  @override
  String get failureDns => 'Lỗi DNS';

  @override
  String get dnsNoSuchDomain => 'Không có tên miền này';

  @override
  String get dnsServerFailure => 'Máy chủ DNS nguồn gặp lỗi';

  @override
  String get dnsRefused => 'Bị máy chủ DNS nguồn từ chối';

  @override
  String get dnsTimedOut => 'Truy vấn quá thời gian chờ';

  @override
  String get dnsBlockedByRule => 'Bị chặn bởi quy tắc';

  @override
  String get failureHandshake => 'Bắt tay thất bại';

  @override
  String get failureOther => 'Lỗi khác';

  @override
  String get connectionClosed => 'Đã đóng';

  @override
  String get timeline => 'Dòng thời gian';

  @override
  String get connectionInfo => 'Thông tin';

  @override
  String get decryption => 'Giải mã';

  @override
  String connectionRuleIndex(Object number) {
    return '#$number';
  }

  @override
  String get handshake => 'Bắt tay';

  @override
  String get now => 'Hiện tại';

  @override
  String get mitmCertificateRefused => 'Chứng chỉ bị từ chối';

  @override
  String get connectionEndLocal => 'Đóng cục bộ';

  @override
  String get connectionEndRemote => 'Đóng bởi máy chủ đích';

  @override
  String get connectionEndFinished => 'Hoàn tất';

  @override
  String get connectionEndReset => 'Bị đặt lại';

  @override
  String get connectionEndCore => 'Đóng bởi nhân';

  @override
  String get fakeIpMapping => 'Ánh xạ fake-ip';

  @override
  String get dnsFromHosts => 'Từ hosts';

  @override
  String get condition => 'Điều kiện';

  @override
  String get addCondition => 'Thêm điều kiện';

  @override
  String get conditionField => 'Trường';

  @override
  String get conditionContains => 'Chứa';

  @override
  String get conditionEquals => 'Bằng';

  @override
  String get conditionTip =>
      'Các điều kiện trên cùng một trường khớp bất kỳ điều kiện nào; trên các trường khác nhau phải khớp tất cả. Ô tìm kiếm dùng cú pháp tương tự, ví dụ: host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'Không chứa';

  @override
  String get conditionNotEquals => 'Không bằng';

  @override
  String get editCondition => 'Chỉnh sửa điều kiện';

  @override
  String conditionValuesIn(String field) {
    return '$field nằm trong danh sách';
  }

  @override
  String conditionShows(String count) {
    return 'Kết nối hiển thị: $count';
  }

  @override
  String get conditionRows => 'Bất kỳ trong một hàng, khớp mọi hàng';

  @override
  String get clearAll => 'Xóa tất cả';

  @override
  String get conditionOr => 'hoặc';

  @override
  String get selectConnection => 'Chọn một kết nối';

  @override
  String get selectConnectionHint =>
      'Dòng thời gian, yêu cầu HTTP và chi tiết kết nối sẽ hiển thị tại đây';

  @override
  String get selectDnsQuery => 'Chọn một truy vấn';

  @override
  String get selectDnsQueryHint =>
      'Kết quả trả về, máy chủ nguồn và kết nối liên quan sẽ hiển thị tại đây';

  @override
  String get relatedConnections => 'Kết nối liên quan';

  @override
  String get upstream => 'Máy chủ nguồn';

  @override
  String get dnsQueryFields => 'Truy vấn';

  @override
  String dnsQueryAskedBy(String initiator) {
    return 'Hỏi bởi $initiator';
  }

  @override
  String get dnsConditionTip =>
      'Các điều kiện trên cùng một trường khớp bất kỳ điều kiện nào; trên các trường khác nhau phải khớp tất cả.';

  @override
  String dnsConditionValuesIn(String field) {
    return '$field nằm trong danh sách';
  }

  @override
  String dnsConditionShows(String count) {
    return 'Truy vấn hiển thị: $count';
  }

  @override
  String get connectionPath => 'Đường dẫn';

  @override
  String get processPath => 'Đường dẫn tiến trình';

  @override
  String get proxyNode => 'Nút';

  @override
  String get closingTime => 'Đóng lúc';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Chỉ ứng dụng này';

  @override
  String get onlyThisDomain => 'Chỉ tên miền này';

  @override
  String get hideThisHost => 'Ẩn máy chủ này';

  @override
  String get copySummary => 'Sao chép tóm tắt';

  @override
  String get copyDomain => 'Sao chép tên miền';

  @override
  String get copyAnswers => 'Sao chép câu trả lời';

  @override
  String get viewHttp => 'Xem HTTP';

  @override
  String get inbound => 'Đầu vào';

  @override
  String get intranetIP => 'IP nội bộ';

  @override
  String get view => 'Xem';

  @override
  String get cut => 'Cắt';

  @override
  String get copy => 'Sao chép';

  @override
  String get clipboardWriteFailed =>
      'Không thể sao chép vào bảng nhớ tạm. Nội dung chọn có thể quá lớn';

  @override
  String get paste => 'Dán';

  @override
  String get testUrl => 'URL kiểm tra';

  @override
  String get delayTestTimeout => 'Thời gian chờ kiểm tra độ trễ';

  @override
  String get sync => 'Đồng bộ';

  @override
  String get exclude => 'Ẩn khỏi tác vụ gần đây';

  @override
  String get compact => 'Thu gọn';

  @override
  String get tab => 'Tab';

  @override
  String get list => 'Danh sách';

  @override
  String get delay => 'Độ trễ';

  @override
  String get style => 'Kiểu';

  @override
  String get size => 'Kích thước';

  @override
  String get sort => 'Sắp xếp';

  @override
  String get columns => 'Số cột';

  @override
  String get proxyGroup => 'Nhóm proxy';

  @override
  String get go => 'Đi tới';

  @override
  String get externalLink => 'Liên kết ngoài';

  @override
  String get otherContributors => 'Người đóng góp khác';

  @override
  String get appIconDesign => 'Thiết kế biểu tượng ứng dụng';

  @override
  String get autoCloseConnections => 'Tự động đóng kết nối';

  @override
  String get onlyStatisticsProxy => 'Chỉ thống kê lưu lượng proxy';

  @override
  String get showNotificationStopAction => 'Nút dừng trên thông báo';

  @override
  String get pureBlackMode => 'Chế độ đen tuyền';

  @override
  String get sidebar => 'Thanh bên';

  @override
  String get backgroundBlur => 'Làm mờ nền';

  @override
  String get liquidGlass => 'Hiệu ứng kính lỏng';

  @override
  String get keepAliveIntervalDesc => 'Chu kỳ TCP keep-alive';

  @override
  String get entries => ' mục';

  @override
  String get local => 'Cục bộ';

  @override
  String get remote => 'Từ xa';

  @override
  String get mode => 'Chế độ';

  @override
  String get time => 'Thời gian';

  @override
  String get source => 'Nguồn';

  @override
  String get action => 'Thao tác';

  @override
  String get intelligentSelected => 'Chọn thông minh';

  @override
  String get clipboardImport => 'Nhập từ bảng nhớ tạm';

  @override
  String get clipboardNoPackageNames =>
      'Không tìm thấy tên gói nào trong bảng nhớ tạm';

  @override
  String get clipboardExport => 'Xuất ra bảng nhớ tạm';

  @override
  String get layout => 'Bố cục';

  @override
  String get tight => 'Gọn';

  @override
  String get standard => 'Tiêu chuẩn';

  @override
  String get ultra => 'Tối đa';

  @override
  String get loose => 'Thoáng';

  @override
  String get profilesSort => 'Sắp xếp hồ sơ';

  @override
  String get start => 'Bắt đầu';

  @override
  String get runTime => 'Thời gian chạy';

  @override
  String get stop => 'Dừng';

  @override
  String get key => 'Khóa';

  @override
  String get value => 'Giá trị';

  @override
  String get options => 'Tùy chọn';

  @override
  String get enabled => 'Đã bật';

  @override
  String get disabled => 'Đã tắt';

  @override
  String get loopback => 'Miễn trừ loopback UWP';

  @override
  String get providers => 'Tài nguyên bên ngoài';

  @override
  String get proxyProviders => 'Nguồn cung cấp proxy';

  @override
  String get ruleProviders => 'Nguồn cung cấp quy tắc';

  @override
  String get providerUrlTip => 'Chỉ hỗ trợ nguồn cung cấp từ xa';

  @override
  String get ruleSetEmptyTip => 'Bộ quy tắc không có mục nào khả dụng';

  @override
  String get ruleSetMixedTip =>
      'Bộ quy tắc trộn lẫn tên miền và dải IP nên không thể xác định loại';

  @override
  String get ruleSetInvalidTip => 'Không thể đọc tệp mrs này';

  @override
  String get subscriptionInfo => 'Thông tin gói đăng ký';

  @override
  String get server => 'Máy chủ';

  @override
  String get ntpInterval => 'Chu kỳ đồng bộ (phút)';

  @override
  String get dialerProxy => 'Proxy quay số';

  @override
  String get writeToSystem => 'Ghi vào hệ thống';

  @override
  String get writeToSystemDesc =>
      'Ghi vào hệ thống không có tác dụng trên Android.';

  @override
  String get sniffer => 'Sniffer';

  @override
  String get overrideDestination => 'Ghi đè địa chỉ đích';

  @override
  String get forceDnsMapping => 'Buộc ánh xạ DNS';

  @override
  String get parsePureIp => 'Phân giải IP thuần';

  @override
  String get forceDomain => 'Tên miền buộc sniff';

  @override
  String get forceDomainDesc =>
      'Tên miền buộc sniff cũng sẽ được sniff; các kết nối khác đã có tên miền sẽ không sniff.';

  @override
  String get skipDomain => 'Bỏ qua tên miền';

  @override
  String get skipSrcAddress => 'Bỏ qua địa chỉ nguồn';

  @override
  String get skipDstAddress => 'Bỏ qua địa chỉ đích';

  @override
  String get sniffProtocols => 'Giao thức';

  @override
  String get ports => 'Cổng';

  @override
  String get overrideEntries => 'Mục ghi đè';

  @override
  String get addOverrideEntry => 'Thêm mục ghi đè';

  @override
  String get dnsOverrideDesc =>
      'Các mục được thêm sẽ thay thế DNS của hồ sơ URL và tệp.';

  @override
  String get settingEntries => 'mục cài đặt';

  @override
  String get addSettingEntry => 'Thêm mục cài đặt';

  @override
  String get profileSettingsDesc =>
      'Chỉ áp dụng cho hồ sơ này; mục nào không thêm sẽ dùng giá trị mặc định.';

  @override
  String get healthCheck => 'Kiểm tra tình trạng';

  @override
  String get discardChanges => 'Hủy bỏ các thay đổi?';

  @override
  String get quickEdit => 'Sửa nhanh';

  @override
  String get status => 'Trạng thái';

  @override
  String get statusDesc => 'Khi tắt DNS, DNS hệ thống sẽ được sử dụng.';

  @override
  String get respectRules => 'Tuân theo quy tắc';

  @override
  String get respectRulesDesc =>
      'Tuân theo quy tắc cần có Proxy Server Nameserver.';

  @override
  String get dnsMode => 'Chế độ DNS';

  @override
  String get fakeipRange => 'Dải Fake-IP';

  @override
  String get fakeipFilter => 'Bộ lọc Fake-IP';

  @override
  String get useHosts => 'Dùng hosts';

  @override
  String get useSystemHosts => 'Dùng hosts hệ thống';

  @override
  String get fallbackFilter => 'Bộ lọc Fallback';

  @override
  String get domain => 'Tên miền';

  @override
  String get listenRoutingMark => 'Dấu định tuyến lắng nghe';

  @override
  String get listenRoutingMarkDesc =>
      'Dấu định tuyến lắng nghe chỉ hoạt động trên Linux.';

  @override
  String get ipv6Timeout => 'Thời gian chờ IPv6 (ms)';

  @override
  String get cacheAlgorithm => 'Thuật toán bộ nhớ đệm';

  @override
  String get cacheMaxSize => 'Kích thước bộ nhớ đệm';

  @override
  String get fakeipRange6 => 'Dải Fake-IP (IPv6)';

  @override
  String get fakeipFilterMode => 'Chế độ lọc Fake-IP';

  @override
  String get fakeipTtl => 'Fake-IP TTL';

  @override
  String get reset => 'Đặt lại';

  @override
  String get actionView => 'Hiện/Ẩn';

  @override
  String get actionStart => 'Khởi động/Dừng';

  @override
  String get actionMode => 'Chuyển chế độ';

  @override
  String get actionProxy => 'Proxy hệ thống';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Chế độ quy tắc';

  @override
  String get actionGlobalMode => 'Chế độ toàn cục';

  @override
  String get actionDirectMode => 'Chế độ trực tiếp';

  @override
  String get actionDelayTest => 'Kiểm tra độ trễ tất cả';

  @override
  String get actionUpdateProfiles => 'Cập nhật hồ sơ';

  @override
  String get disclaimer => 'Miễn trừ trách nhiệm';

  @override
  String get disclaimerDesc =>
      'Trước khi sử dụng FlClash (\"Phần mềm\"), vui lòng đọc kỹ và đảm bảo bạn hiểu rõ tuyên bố này. Nhấn \"Đồng ý\" nghĩa là bạn đã đọc và hiểu các nội dung dưới đây. Nếu không muốn tiếp tục, hãy nhấn \"Thoát\".';

  @override
  String get disclaimerSoftwareTitle => 'Tính chất của phần mềm';

  @override
  String get disclaimerSoftwareContent =>
      'Phần mềm là ứng dụng khách proxy mạng mã nguồn mở được xây dựng trên nhân Concord. Phần mềm chỉ cung cấp các công cụ cục bộ như quản lý cấu hình, định tuyến theo quy tắc và chuyển tiếp lưu lượng.';

  @override
  String get disclaimerNoServiceStatement =>
      'Bản thân Phần mềm không cung cấp bất kỳ máy chủ proxy, nút mạng, gói đăng ký hay dịch vụ truy cập mạng nào, và không có quan hệ hợp tác, đại lý hay bảo đảm với bất kỳ nhà cung cấp nào của các dịch vụ đó.';

  @override
  String get disclaimerUsageTitle => 'Về việc sử dụng';

  @override
  String get disclaimerUsageContent =>
      'Mọi hoạt động thương mại mà bất kỳ ai thực hiện với Phần mềm, bao gồm phân phối có thu phí, bán kèm hoặc sử dụng như một phần của dịch vụ thương mại, đều không liên quan đến các nhà phát triển Phần mềm; họ không chứng thực, hỗ trợ hay bảo đảm cho các hoạt động đó.\n\nBạn có trách nhiệm tuân thủ pháp luật tại nơi bạn cư trú và tự chịu mọi hậu quả từ việc sử dụng Phần mềm trái pháp luật.';

  @override
  String get disclaimerResponsibilityTitle => 'Trách nhiệm của bạn';

  @override
  String get disclaimerResponsibilityContent =>
      'Bạn có trách nhiệm tự xác nhận việc sử dụng Phần mềm là hợp pháp tại nơi bạn cư trú và tự mình chịu hoàn toàn trách nhiệm pháp lý đối với mọi hành vi sử dụng cũng như hậu quả phát sinh.\n\nCác gói đăng ký, nút mạng và cấu hình bạn nhập là lựa chọn của riêng bạn. Nguồn gốc có hợp pháp hay không, nội dung có an toàn và dịch vụ có đáng tin cậy hay không là vấn đề giữa bạn và nhà cung cấp tương ứng.';

  @override
  String get disclaimerThirdPartyTitle => 'Nội dung bên thứ ba';

  @override
  String get disclaimerThirdPartyContent =>
      'Liên kết gói đăng ký, tệp cấu hình, bộ quy tắc, script, tài nguyên bên ngoài và liên kết bên ngoài đều do bên thứ ba cung cấp. Các nhà phát triển không thể và không thực hiện việc kiểm duyệt hay bảo đảm tính hợp pháp, chính xác, an toàn hoặc khả dụng của chúng.\n\nMọi sự cố rò rỉ dữ liệu, tổn thất tài chính, khóa tài khoản hoặc thiệt hại khác do nội dung bên thứ ba gây ra sẽ do bạn và bên thứ ba tự giải quyết; các nhà phát triển không chịu bất kỳ trách nhiệm nào.';

  @override
  String get disclaimerWarrantyTitle => 'Không bảo đảm';

  @override
  String get disclaimerWarrantyContent =>
      'Phần mềm được cung cấp theo nguyên trạng (\"như hiện có\" và \"tùy khả dụng\"), không kèm theo bất kỳ bảo đảm nào, dù rõ ràng hay ngụ ý, bao gồm nhưng không giới hạn ở bảo đảm về khả năng thương mại, sự phù hợp cho một mục đích cụ thể, không vi phạm quyền, khả năng hoạt động liên tục, không có lỗi hoặc không có lỗ hổng bảo mật.\n\nCác nhà phát triển không bảo đảm Phần mềm sẽ đáp ứng nhu cầu của bạn hoặc sẽ hoạt động liên tục không gián đoạn hay không phát sinh lỗi.';

  @override
  String get disclaimerLiabilityTitle => 'Giới hạn trách nhiệm';

  @override
  String get disclaimerLiabilityContent =>
      'Trong phạm vi tối đa mà pháp luật hiện hành cho phép, cả nhà phát triển lẫn bất kỳ người đóng góp nào đều không chịu trách nhiệm đối với mọi thiệt hại trực tiếp, gián tiếp, ngẫu nhiên, đặc biệt, mang tính trừng phạt hoặc mang tính hệ quả phát sinh từ việc sử dụng hoặc không thể sử dụng Phần mềm, bao gồm nhưng không giới hạn ở mất dữ liệu, hư hỏng thiết bị, sự cố mạng, gián đoạn kinh doanh, mất lợi nhuận hoặc bất kỳ tranh chấp pháp lý nào phát sinh, ngay cả khi đã được thông báo trước về khả năng xảy ra những thiệt hại đó.';

  @override
  String get disclaimerPrivacyTitle => 'Thu thập dữ liệu và quyền riêng tư';

  @override
  String get disclaimerPrivacyContent =>
      'Phần mềm không thu thập hay tải lên URL gói đăng ký, chi tiết nút mạng, nội dung cấu hình, trang web đã truy cập, lịch sử kết nối, nội dung lưu lượng hay nhật ký của bạn. Dữ liệu này chỉ lưu trên thiết bị của bạn và các nhà phát triển không thể tiếp cận.\n\nPhần mềm chỉ truy cập mạng khi bạn sử dụng tính năng cần kết nối mạng, chẳng hạn như tải URL gói đăng ký bạn cung cấp khi cập nhật hồ sơ hoặc kết nối tới GitHub khi kiểm tra bản cập nhật.\n\nPhần mềm không tích hợp bất kỳ dịch vụ thống kê hay báo cáo sự cố nào trên mọi nền tảng.';

  @override
  String get disclaimerLicenseTitle => 'Giấy phép mã nguồn mở';

  @override
  String get disclaimerLicenseContent =>
      'Phần mềm là mã nguồn mở theo giấy phép GPL-3.0. Theo giấy phép này, bạn có thể chạy, nghiên cứu, chỉnh sửa và phân phối Phần mềm; khi phân phối Phần mềm hoặc phiên bản đã chỉnh sửa, bạn cũng phải cung cấp mã nguồn theo GPL-3.0 và giữ nguyên các thông báo bản quyền gốc.\n\nCác thành phần bên thứ ba trong Phần mềm, bao gồm nhân Concord, tuân theo giấy phép riêng của chúng. Tác giả gốc không chịu trách nhiệm về bất kỳ sự cố nào phát sinh từ các phiên bản do người khác chỉnh sửa hoặc phân phối.';

  @override
  String get disclaimerChangesTitle => 'Thay đổi đối với tuyên bố này';

  @override
  String get disclaimerChangesContent =>
      'Tuyên bố này có thể được sửa đổi trong các phiên bản sau; mỗi phiên bản sẽ đi kèm nội dung áp dụng cho phiên bản đó.';

  @override
  String get disclaimerAcceptTitle => 'Mối quan hệ với giấy phép mã nguồn mở';

  @override
  String get disclaimerAcceptContent =>
      'Tuyên bố này giải thích tính chất, rủi ro và trách nhiệm khi sử dụng Phần mềm. Đây không phải là điều khoản bổ sung ngoài GPL-3.0 và không hạn chế bất kỳ quyền nào mà giấy phép đó trao cho bạn, bao gồm quyền chạy, sao chép, chỉnh sửa và phân phối Phần mềm. Nếu có sự khác biệt giữa hai bên, GPL-3.0 sẽ được ưu tiên áp dụng.';

  @override
  String get disclaimerRestateTitle => 'Nhập lại tuyên bố';

  @override
  String get disclaimerRestateTip =>
      'Để xác nhận bạn đã hiểu rõ, hãy nhập đầy đủ tuyên bố sau vào ô bên dưới:';

  @override
  String get disclaimerRestateHint => 'Nhập tuyên bố ở trên';

  @override
  String get disclaimerRestateMismatch => 'Không khớp với nội dung tuyên bố';

  @override
  String get disclaimerAcknowledgeTitle => 'Xác nhận tuyên bố';

  @override
  String get disclaimerAcknowledgeTip =>
      'Để xác nhận bạn đã hiểu rõ, vui lòng đọc tuyên bố sau và đánh dấu vào ô bên dưới:';

  @override
  String get disclaimerAcknowledgeLabel => 'Tôi đã đọc và hiểu rõ tuyên bố này';

  @override
  String get agree => 'Đồng ý';

  @override
  String get hotkeyManagement => 'Quản lý phím tắt';

  @override
  String get hotkeyDesc =>
      'Phím tắt toàn cục vẫn hoạt động ngay cả khi cửa sổ đang ẩn. Nhấn vào một thao tác để ghi tổ hợp phím.';

  @override
  String get hotkeyNotSet => 'Chưa đặt';

  @override
  String get pressKeyboard => 'Nhấn tổ hợp phím';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Cần có ít nhất một trong các phím $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Đã được dùng cho “$action”. Khi lưu sẽ chuyển sang đây.';
  }

  @override
  String get hotkeyUnavailable =>
      'Chưa đăng ký được, có thể đã bị ứng dụng khác chiếm dụng';

  @override
  String get remove => 'Gỡ bỏ';

  @override
  String get noNetwork => 'Không có mạng';

  @override
  String get exportLogs => 'Xuất nhật ký';

  @override
  String get exportSuccess => 'Xuất thành công';

  @override
  String get iconStyle => 'Kiểu biểu tượng';

  @override
  String get iconStyleFilled => 'Tô đầy';

  @override
  String get iconStylePlain => 'Chỉ biểu tượng';

  @override
  String get iconStyleHidden => 'Ẩn';

  @override
  String get filter => 'Lọc';

  @override
  String get hideTimeoutProxies => 'Ẩn proxy hết thời gian chờ';

  @override
  String get network => 'Mạng';

  @override
  String get bypassDomain => 'Tên miền bỏ qua';

  @override
  String get pacMode => 'Chế độ PAC';

  @override
  String get pacScript => 'Script PAC';

  @override
  String get bypassDomainDesc =>
      'Tên miền bỏ qua chỉ áp dụng khi proxy hệ thống đang bật.';

  @override
  String get bypassLocalWindowsOnly =>
      'Chỉ Windows: tên máy chủ không có dấu chấm';

  @override
  String get resetTip => 'Bạn có chắc muốn đặt lại không?';

  @override
  String get icon => 'Biểu tượng';

  @override
  String get noData => 'Không có dữ liệu';

  @override
  String get fontFamily => 'Phông chữ';

  @override
  String get installedFonts => 'Phông chữ đã cài đặt';

  @override
  String get toggle => 'Chuyển đổi';

  @override
  String get system => 'Hệ thống';

  @override
  String get routeAddress => 'Địa chỉ định tuyến';

  @override
  String get interfaceNameMode => 'Giao diện mạng đầu ra';

  @override
  String get interfaceNameModeClear => 'Xóa';

  @override
  String get interfaceNameModeFollow => 'Theo cấu hình';

  @override
  String get interfaceNameModeCustom => 'Tùy chỉnh';

  @override
  String get interfaceName => 'Tên giao diện mạng';

  @override
  String get copyEnvVar => 'Sao chép biến môi trường';

  @override
  String get memoryInfo => 'Thông tin bộ nhớ';

  @override
  String get total => 'Tổng';

  @override
  String get releaseMemory => 'Giải phóng bộ nhớ';

  @override
  String get memoryCoreHeapInuse => 'Heap đang dùng';

  @override
  String get memoryCoreHeapIdle => 'Heap nhàn rỗi';

  @override
  String get memoryCoreStack => 'Ngăn xếp goroutine';

  @override
  String get memoryCoreRuntime => 'Chi phí runtime';

  @override
  String get memoryCoreNotRunning => 'Nhân chưa chạy';

  @override
  String get memoryAppResident => 'Bộ nhớ thường trú';

  @override
  String get memoryAppShared => 'Ứng dụng & dùng chung';

  @override
  String get memoryEstimateDesc =>
      'Ước tính từ bộ nhớ thường trú của tiến trình; có thể khác với số liệu hệ thống hiển thị.';

  @override
  String get memoryEstimateSharedDesc =>
      'Nhân chạy bên trong tiến trình ứng dụng. Phần của nhân được ước tính từ thống kê runtime, phần còn lại được tính là bộ nhớ ứng dụng và dùng chung.';

  @override
  String get memoryReleased => 'Đã giải phóng bộ nhớ';

  @override
  String memoryReleasedSize(Object size) {
    return 'Đã giải phóng $size';
  }

  @override
  String get releaseMemoryFailed => 'Giải phóng bộ nhớ thất bại';

  @override
  String get dialog => 'Hộp thoại';

  @override
  String get cancel => 'Hủy';

  @override
  String get fileIsUpdate => 'Tệp đã được chỉnh sửa. Lưu các thay đổi?';

  @override
  String get profileHasUpdate =>
      'Hồ sơ đã được chỉnh sửa. Tắt tự động cập nhật?';

  @override
  String get hasCacheChange => 'Lưu thay đổi vào bộ nhớ đệm?';

  @override
  String get copySuccess => 'Sao chép thành công';

  @override
  String get copyLink => 'Sao chép liên kết';

  @override
  String get exportFile => 'Xuất tệp';

  @override
  String get cacheCorrupt => 'Bộ nhớ đệm bị hỏng. Xóa ngay?';

  @override
  String get detectionTip =>
      'Phụ thuộc vào API bên thứ ba; chỉ mang tính tham khảo';

  @override
  String get listen => 'Lắng nghe';

  @override
  String get undo => 'Hoàn tác';

  @override
  String get redo => 'Làm lại';

  @override
  String get lineWrap => 'Tự động xuống dòng';

  @override
  String get none => 'Không';

  @override
  String get advancedConfig => 'Cấu hình nâng cao';

  @override
  String get addRule => 'Thêm quy tắc';

  @override
  String get content => 'Nội dung';

  @override
  String get ruleTarget => 'Đích quy tắc';

  @override
  String get exitDefault => 'Mặc định';

  @override
  String get customExit => 'Đầu ra tùy chỉnh';

  @override
  String get inputExitName => 'Nhập tên đầu ra';

  @override
  String get scriptFailed => 'Chạy script thất bại';

  @override
  String get noResolve => 'Không phân giải IP';

  @override
  String get saveChanges => 'Lưu các thay đổi?';

  @override
  String get applyNow => 'Áp dụng ngay';

  @override
  String get applied => 'Đã áp dụng';

  @override
  String get cannotSave => 'Không thể lưu';

  @override
  String get navigationBarStyle => 'Thanh dưới cùng';

  @override
  String get floating => 'Nổi';

  @override
  String get docked => 'Cố định';

  @override
  String get slide => 'Trượt';

  @override
  String get fade => 'Mờ dần';

  @override
  String get pureBlack => 'Đen thuần';

  @override
  String get customColor => 'Màu tùy chỉnh';

  @override
  String get colorStyle => 'Kiểu màu sắc';

  @override
  String get grid => 'Lưới';

  @override
  String get spectrum => 'Quang phổ';

  @override
  String get sliders => 'Thanh trượt';

  @override
  String get hue => 'Sắc độ';

  @override
  String get saturation => 'Độ bão hòa';

  @override
  String get brightness => 'Độ sáng';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Đơn sắc';

  @override
  String get vividStyle => 'Sống động';

  @override
  String get tintedStyle => 'Ánh sắc';

  @override
  String get softStyle => 'Dịu nhẹ';

  @override
  String get developerMode => 'Chế độ nhà phát triển';

  @override
  String get developerModeEnableTip => 'Chế độ nhà phát triển đã được bật.';

  @override
  String get messageTest => 'Kiểm tra thông báo';

  @override
  String get messageTestTip => 'Đây là một thông báo.';

  @override
  String get crashTest => 'Kiểm tra sự cố';

  @override
  String get crashDetected => 'Phát hiện sự cố';

  @override
  String crashDetectedTip(Object name) {
    return 'Ứng dụng đã không thể hoàn tất khởi động hai lần liên tiếp. Để ngắt vòng lặp sự cố, hồ sơ $name đã được bỏ chọn và thiết lập tự động đã được bỏ qua. Bạn có thể chọn lại bất kỳ lúc nào.';
  }

  @override
  String get launchInterrupted => 'Khởi động chưa hoàn tất';

  @override
  String get launchInterruptedTip =>
      'Ứng dụng đã thoát đột ngột trong khi khởi động lần trước. Thiết lập tự động đã được bỏ qua cho lần khởi động này; bạn có thể khởi động thủ công để thử lại.';

  @override
  String get clearData => 'Xóa dữ liệu';

  @override
  String get textScale => 'Tỷ lệ văn bản';

  @override
  String get textScalePreview =>
      'Văn bản trong ứng dụng sẽ hiển thị như thế này';

  @override
  String get followSystem => 'Theo hệ thống';

  @override
  String get internet => 'Internet';

  @override
  String get systemApp => 'Ứng dụng hệ thống';

  @override
  String get noNetworkApp => 'Ứng dụng không dùng mạng';

  @override
  String get restoreStrategy => 'Chiến lược khôi phục';

  @override
  String get restoreStrategyOverride => 'Ghi đè';

  @override
  String get restoreStrategyCompatible => 'Tương thích';

  @override
  String get logsTest => 'Kiểm tra nhật ký';

  @override
  String emptyTip(Object label) {
    return '$label không được để trống';
  }

  @override
  String urlTip(Object label) {
    return '$label phải là một URL';
  }

  @override
  String get invalidLinkTip =>
      'Không phải liên kết gói đăng ký hoặc liên kết chia sẻ proxy';

  @override
  String numberTip(Object label) {
    return '$label phải là một số';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label phải nằm trong khoảng từ $min đến $max';
  }

  @override
  String get interval => 'Khoảng thời gian';

  @override
  String existsTip(Object label) {
    return '$label đã tồn tại';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label tối đa $max ký tự';
  }

  @override
  String get singleImport => 'Nhập một mục';

  @override
  String get batchImport => 'Nhập hàng loạt';

  @override
  String get batchUrlInputTip => 'Mỗi dòng một URL';

  @override
  String get batchLinkInputTip => 'Mỗi dòng một liên kết';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return 'Sẽ thêm $count mục, bỏ qua $skipped mục đã tồn tại';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Dòng $line: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label chỉ được có một mục';
  }

  @override
  String deleteTip(Object label) {
    return 'Bạn có chắc muốn xóa $label này không?';
  }

  @override
  String deleteMultipTip(Object label) {
    return 'Bạn có chắc muốn xóa các $label đã chọn không?';
  }

  @override
  String nullTip(Object label) {
    return 'Chưa có $label';
  }

  @override
  String get script => 'Script';

  @override
  String get color => 'Màu sắc';

  @override
  String get unnamed => 'Chưa đặt tên';

  @override
  String get pleaseEnterScriptName => 'Vui lòng nhập tên script';

  @override
  String get mixedPort => 'Cổng hỗn hợp';

  @override
  String get socksPort => 'Cổng SOCKS';

  @override
  String get redirPort => 'Cổng Redir';

  @override
  String get tproxyPort => 'Cổng TProxy';

  @override
  String portTip(Object label) {
    return '$label phải nằm trong khoảng từ 1024 đến 49151';
  }

  @override
  String get portConflictTip => 'Vui lòng nhập cổng khác';

  @override
  String get import => 'Nhập';

  @override
  String get importFile => 'Nhập từ tệp';

  @override
  String get importUrl => 'Nhập từ URL';

  @override
  String get startFromScratch => 'Bắt đầu từ đầu';

  @override
  String details(Object label) {
    return 'Chi tiết $label';
  }

  @override
  String get creationTime => 'Thời gian tạo';

  @override
  String get process => 'Tiến trình';

  @override
  String get host => 'Máy chủ';

  @override
  String get destination => 'Địa chỉ đích';

  @override
  String get destinationGeoIP => 'GeoIP đích';

  @override
  String get destinationIPASN => 'IP ASN đích';

  @override
  String get specialProxy => 'Proxy đặc biệt';

  @override
  String get specialRules => 'Quy tắc đặc biệt';

  @override
  String get remoteDestination => 'Đích từ xa';

  @override
  String get networkType => 'Loại mạng';

  @override
  String get proxyChains => 'Chuỗi proxy';

  @override
  String get log => 'Nhật ký';

  @override
  String get connection => 'Kết nối';

  @override
  String get request => 'Yêu cầu';

  @override
  String get connected => 'Đã kết nối';

  @override
  String get disconnected => 'Đã ngắt kết nối';

  @override
  String get connecting => 'Đang kết nối…';

  @override
  String get dnsHijacking => 'Chiếm quyền DNS';

  @override
  String get coreStatus => 'Trạng thái nhân';

  @override
  String get appendSystemDns => 'Nối thêm DNS hệ thống';

  @override
  String get editRule => 'Chỉnh sửa quy tắc';

  @override
  String get addedRules => 'Quy tắc bổ sung';

  @override
  String get addedRulesAfterScript =>
      'Chèn sau khi chạy script, đứng trước quy tắc của hồ sơ';

  @override
  String get controlGlobalAddedRules => 'Kiểm soát quy tắc bổ sung toàn cục';

  @override
  String get quickActions => 'Thao tác nhanh';

  @override
  String get rulePresetBlockQuic => 'Chặn QUIC';

  @override
  String get rulePresetBlockStun => 'Chặn STUN';

  @override
  String get rulePresetBlockDot => 'Chặn DNS over TLS';

  @override
  String get rulePresetBlockLoopback => 'Chặn vòng lặp proxy';

  @override
  String get rulePresetSystemServicesDirect => 'Apple và Microsoft trực tiếp';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent trực tiếp';

  @override
  String get rulePresetLanDirect => 'LAN trực tiếp';

  @override
  String get extendScript => 'Script mở rộng';

  @override
  String get goToConfigureScript => 'Đi tới cấu hình script';

  @override
  String get goToConfigureAddedRules => 'Đi tới cấu hình quy tắc bổ sung';

  @override
  String get editGlobalRules => 'Chỉnh sửa quy tắc toàn cục';

  @override
  String get confirmForceCrashCore =>
      'Bạn có chắc muốn buộc nhân dừng đột ngột (crash) không?';

  @override
  String get confirmClearAllData =>
      'Bạn có chắc muốn xóa tất cả dữ liệu không?';

  @override
  String get loading => 'Đang tải…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count năm trước',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tháng trước',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ngày trước',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giờ trước',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count phút trước',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Vừa xong';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count năm trước',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tháng trước',
    );
    return '$_temp0';
  }

  @override
  String daysAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ngày trước',
    );
    return '$_temp0';
  }

  @override
  String hoursAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giờ trước',
    );
    return '$_temp0';
  }

  @override
  String minutesAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count phút trước',
    );
    return '$_temp0';
  }

  @override
  String get noLongerRemind => 'Không nhắc lại';

  @override
  String get turnOn => 'Bật';

  @override
  String get turnOff => 'Tắt';

  @override
  String get vpnConfigChangeDetected =>
      'Cài đặt VPN đã thay đổi. Nhấn để khởi động lại';

  @override
  String get restart => 'Khởi động lại';

  @override
  String get speedStatistics => 'Thống kê tốc độ';

  @override
  String get resetPageChangesTip =>
      'Trang này có thay đổi. Bạn có chắc muốn đặt lại không?';

  @override
  String get customProfile => 'Tùy chỉnh';

  @override
  String get customResources => 'Tùy chỉnh';

  @override
  String get unknownNetworkError => 'Lỗi mạng không xác định';

  @override
  String get backupFromNewerVersion =>
      'Bản sao lưu này đến từ phiên bản ứng dụng mới hơn. Vui lòng cập nhật ứng dụng trước khi khôi phục';

  @override
  String get networkTimeoutError =>
      'Yêu cầu đã hết thời gian chờ. Kiểm tra mạng hoặc proxy rồi thử lại';

  @override
  String get networkHostLookupError =>
      'Không thể phân giải địa chỉ máy chủ. Hãy kiểm tra URL chính xác và DNS đang hoạt động';

  @override
  String get monochromeIcon => 'Biểu tượng đơn sắc';

  @override
  String get networkConnectionError =>
      'Không thể kết nối tới máy chủ. Hãy kiểm tra kết nối mạng hoặc cài đặt proxy';

  @override
  String get networkTlsError =>
      'Kết nối bảo mật thất bại. Chứng chỉ máy chủ có thể không hợp lệ hoặc kết nối đang bị chặn';

  @override
  String get networkCancelledError => 'Yêu cầu đã bị hủy';

  @override
  String networkAccessDeniedError(Object code) {
    return 'Máy chủ từ chối truy cập (HTTP $code). Liên kết có thể đã hết hạn hoặc thông tin xác thực không đúng';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'Không tìm thấy nội dung tại địa chỉ này (HTTP $code). Hãy kiểm tra URL có đúng không';
  }

  @override
  String get networkRateLimitedError =>
      'Quá nhiều yêu cầu (HTTP 429). Vui lòng đợi một lát rồi thử lại';

  @override
  String networkServerError(Object code) {
    return 'Máy chủ gặp sự cố (HTTP $code). Vui lòng thử lại sau';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'Máy chủ đã từ chối yêu cầu (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Yêu cầu mạng thất bại: $detail';
  }

  @override
  String get invalidBackupFile => 'Tệp sao lưu không hợp lệ';

  @override
  String backupTooManyFiles(Object count) {
    return 'Bản sao lưu vượt quá giới hạn $count tệp';
  }

  @override
  String backupTooLarge(Object size) {
    return 'Bản sao lưu vượt quá giới hạn dung lượng giải nén $size MB';
  }

  @override
  String get pruneCache => 'Dọn gọn bộ nhớ đệm';

  @override
  String get backupAndRestore => 'Sao lưu và khôi phục';

  @override
  String get restore => 'Khôi phục';

  @override
  String get restoreSuccess => 'Khôi phục thành công';

  @override
  String get restoreOnlyConfig => 'Chỉ khôi phục hồ sơ';

  @override
  String get restoreAllData => 'Khôi phục tất cả dữ liệu';

  @override
  String get addProfile => 'Thêm hồ sơ';

  @override
  String get delayTest => 'Kiểm tra độ trễ';

  @override
  String get proxyGroupEmpty => 'Nhóm proxy trống';

  @override
  String get confirmExitWindow =>
      'Bạn có chắc muốn thoát cửa sổ hiện tại không?';

  @override
  String get optional => 'Tùy chọn';

  @override
  String get maxFailedTimes => 'Số lần thất bại tối đa';

  @override
  String get testInterval => 'Chu kỳ kiểm tra';

  @override
  String get excludeFilter => 'Bộ lọc loại trừ';

  @override
  String get expectedStatus => 'Trạng thái kỳ vọng';

  @override
  String get strategy => 'Chiến lược';

  @override
  String get tolerance => 'Dung sai';

  @override
  String get inputProxyGroupName => 'Nhập tên nhóm proxy';

  @override
  String get helperCorruptTip =>
      'Dịch vụ Helper không khả dụng; không thể bật chế độ TUN. Vui lòng cài đặt lại FlClash để khôi phục.';

  @override
  String get helperInsecureDirTip =>
      'Thư mục sao chép Helper (FlClashHelperService trong Program Files) có thể bị tài khoản khác chỉnh sửa nên không thể đăng ký dịch vụ Helper. Hãy kiểm tra quyền thư mục đó rồi thử lại.';

  @override
  String get tunAuthorizationFailed =>
      'Không thể cấp quyền cho TUN nên sẽ không dùng trong lần chạy này.';

  @override
  String get sudoPasswordTitle => 'Nhập mật khẩu sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows đã từ chối chạy FlClashCore.exe (lỗi $code). Chính sách kiểm soát ứng dụng như Smart App Control hoặc AppLocker chặn các chương trình chưa ký số; hãy cho phép FlClash trong chính sách đó hoặc tắt chính sách rồi thử lại.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows Smart App Control đã chặn FlClashCore.exe vì tệp chưa được ký số. Mở Windows Security → App & browser control → Cài đặt Smart App Control, chọn Tắt (Off), rồi khởi động lại FlClash. Smart App Control không thể bật lại nếu không cài đặt lại Windows.';

  @override
  String get hideFromList => 'Ẩn khỏi danh sách';

  @override
  String get testWhenUsed => 'Kiểm tra khi sử dụng';

  @override
  String get disableUDP => 'Tắt UDP';

  @override
  String get confirmDeleteProxyGroup =>
      'Bạn có chắc muốn xóa nhóm proxy này không?';

  @override
  String get ruleEmpty => 'Quy tắc trống';

  @override
  String get inputRuleContent => 'Nhập nội dung quy tắc';

  @override
  String get ruleSet => 'Bộ quy tắc';

  @override
  String get selectRuleSet => 'Vui lòng chọn bộ quy tắc';

  @override
  String get splitStrategy => 'Chiến lược phân luồng';

  @override
  String get selectSplitStrategy => 'Vui lòng chọn chiến lược phân luồng';

  @override
  String get noResolveHostname => 'Không phân giải tên máy chủ';

  @override
  String get matchSourceIp => 'Khớp IP nguồn';

  @override
  String get basicInfo => 'Thông tin cơ bản';

  @override
  String get additionalParameters => 'Tham số bổ sung';

  @override
  String get proxyType => 'Loại proxy';

  @override
  String get basicStrategy => 'Chiến lược cơ bản';

  @override
  String get editProxy => 'Chỉnh sửa proxy';

  @override
  String get addNodes => 'Thêm node';

  @override
  String get addProxyGroup => 'Thêm nhóm proxy';

  @override
  String get editProxyGroup => 'Chỉnh sửa nhóm proxy';

  @override
  String get iconUrl => 'URL biểu tượng';

  @override
  String get iconRecords => 'Lịch sử biểu tượng';

  @override
  String get custom => 'Tùy chỉnh';

  @override
  String get ruleActionDomainDesc => 'Khớp tên miền đầy đủ';

  @override
  String get ruleActionDomainSuffixDesc => 'Khớp hậu tố tên miền';

  @override
  String get ruleActionDomainKeywordDesc => 'Khớp từ khóa tên miền';

  @override
  String get ruleActionDomainRegexDesc =>
      'Khớp bằng biểu thức chính quy tên miền';

  @override
  String get ruleActionDomainWildcardDesc =>
      'Khớp ký tự đại diện; chỉ hỗ trợ * và ?';

  @override
  String get ruleActionGeositeDesc => 'Khớp tên miền trong Geosite';

  @override
  String get ruleActionIpCidrDesc => 'Khớp dải địa chỉ IP';

  @override
  String get ruleActionIpCidr6Desc =>
      'Khớp dải địa chỉ IP; IP-CIDR6 chỉ là bí danh';

  @override
  String get ruleActionIpSuffixDesc => 'Khớp dải hậu tố IP';

  @override
  String get ruleActionIpAsnDesc => 'Khớp ASN của IP';

  @override
  String get ruleActionGeoipDesc => 'Khớp mã quốc gia của IP';

  @override
  String get ruleActionSrcGeoipDesc => 'Khớp mã quốc gia của IP nguồn';

  @override
  String get ruleActionSrcIpAsnDesc => 'Khớp ASN của IP nguồn';

  @override
  String get ruleActionSrcIpCidrDesc => 'Khớp dải địa chỉ IP nguồn';

  @override
  String get ruleActionSrcIpSuffixDesc => 'Khớp dải hậu tố IP nguồn';

  @override
  String get ruleActionDstPortDesc => 'Khớp dải cổng đích';

  @override
  String get ruleActionSrcPortDesc => 'Khớp dải cổng nguồn';

  @override
  String get ruleActionInPortDesc => 'Khớp cổng đầu vào';

  @override
  String get ruleActionInTypeDesc => 'Khớp loại đầu vào';

  @override
  String get ruleActionInUserDesc =>
      'Khớp tên người dùng đầu vào; phân tách nhiều tên bằng /';

  @override
  String get ruleActionInNameDesc => 'Khớp tên đầu vào';

  @override
  String get ruleActionRematchNameDesc =>
      'Khớp tên rematch; phân tách nhiều tên bằng /';

  @override
  String get ruleActionProcessPathDesc =>
      'Khớp theo đường dẫn tiến trình đầy đủ';

  @override
  String get ruleActionProcessPathRegexDesc =>
      'Khớp theo biểu thức chính quy đường dẫn tiến trình';

  @override
  String get ruleActionProcessPathWildcardDesc =>
      'Khớp theo ký tự đại diện đường dẫn tiến trình; chỉ hỗ trợ * và ?';

  @override
  String get ruleActionProcessNameDesc =>
      'Khớp theo tên tiến trình; trên Android có thể khớp tên gói ứng dụng';

  @override
  String get ruleActionProcessNameRegexDesc =>
      'Khớp theo biểu thức chính quy tên tiến trình; trên Android có thể khớp tên gói ứng dụng';

  @override
  String get ruleActionProcessNameWildcardDesc =>
      'Khớp theo ký tự đại diện tên tiến trình; chỉ hỗ trợ * và ?';

  @override
  String get ruleActionUidDesc => 'Khớp ID người dùng Linux';

  @override
  String get ruleActionNetworkDesc => 'Khớp TCP hoặc UDP';

  @override
  String get ruleActionDscpDesc =>
      'Khớp nhãn DSCP (chỉ hỗ trợ đầu vào tproxy UDP)';

  @override
  String get ruleActionRuleSetDesc =>
      'Tham chiếu bộ quy tắc; yêu cầu cấu hình rule-providers';

  @override
  String get ruleActionAndDesc => 'Quy tắc logic AND';

  @override
  String get ruleActionOrDesc => 'Quy tắc logic OR';

  @override
  String get ruleActionNotDesc => 'Quy tắc logic NOT';

  @override
  String get ruleActionSubRuleDesc =>
      'Khớp vào quy tắc con; lưu ý cách dùng dấu ngoặc';

  @override
  String get ruleActionMatchDesc => 'Khớp tất cả yêu cầu, không cần điều kiện';

  @override
  String get contentNotEmpty => 'Nội dung không được để trống';

  @override
  String get splitStrategyNotEmpty =>
      'Chiến lược phân luồng không được để trống';

  @override
  String get timeout => 'Hết thời gian chờ';

  @override
  String get delayFailed => 'Thất bại';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule là SUB_RULE không hợp lệ';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target là chính sách không hợp lệ';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName là nguồn cung cấp proxy không hợp lệ';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet là bộ quy tắc không hợp lệ';
  }

  @override
  String get invalidNetworkContent => 'Chỉ hỗ trợ tcp hoặc udp';

  @override
  String get invalidRangeContent =>
      'Nhập số hoặc dải số như 80 hoặc 8000-9000, phân tách bằng /';

  @override
  String get invalidDscpContent => 'Nhãn DSCP không thể vượt quá 63';

  @override
  String get invalidCidrContent =>
      'Nhập dải IP theo định dạng CIDR như 192.168.0.0/16';

  @override
  String get invalidPortRangeContent =>
      'Nhập một cổng hoặc dải cổng như 443 hoặc 8000-9000';

  @override
  String get invalidHostContent => 'Nhập tên miền hoặc địa chỉ IP';

  @override
  String get invalidListenContent => 'Nhập địa chỉ và cổng như 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName là proxy không hợp lệ';
  }

  @override
  String get locationPermissionRequired => 'Cần quyền vị trí';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Mở Cài đặt hệ thống > Quyền riêng tư & Bảo mật\n2. Chọn Dịch vụ định vị\n3. Tìm và đánh dấu chọn $appName trong danh sách\n\nSau khi hoàn tất, hãy quay lại ứng dụng để tiếp tục. Cảm ơn sự hợp tác của bạn.';
  }

  @override
  String get prerequisites => 'Điều kiện tiên quyết';

  @override
  String get ignoreBatteryOptimization => 'Bỏ qua tối ưu hóa pin';

  @override
  String get locationPermission => 'Quyền vị trí';

  @override
  String get locationPermissionDesc =>
      'Hệ thống yêu cầu quyền vị trí để đọc tên Wi-Fi. Trên Android hãy chọn \"Luôn cho phép\", nếu không sẽ không thể đọc tên Wi-Fi khi ứng dụng chạy nền.';

  @override
  String get excludeSsids => 'Loại trừ SSID';

  @override
  String get excludeSsidsDesc =>
      'Khi kết nối tới Wi-Fi có SSID bị loại trừ, trạng thái hoạt động của ứng dụng sẽ tự động chuyển đổi.';

  @override
  String get ssidsEmpty => 'Danh sách SSID trống';

  @override
  String get onDemand => 'Theo nhu cầu';

  @override
  String get locationPermissionDeniedMessage =>
      'Quyền vị trí đã bị từ chối nên không thể đọc tên Wi-Fi hiện tại. Vui lòng bật quyền vị trí thủ công trong cài đặt hệ thống.';

  @override
  String get addSsid => 'Thêm SSID';

  @override
  String get editSsid => 'Chỉnh sửa SSID';

  @override
  String get authorized => 'Đã cấp quyền';

  @override
  String get tapToAuthorize => 'Nhấn để cấp quyền';

  @override
  String get suspended => 'Đang tạm ngưng…';

  @override
  String get resourceUpdateInterval => 'Chu kỳ tự động cập nhật';

  @override
  String get resourceUpdateIntervalTip =>
      'Chu kỳ tự động cập nhật phải lớn hơn 0';

  @override
  String get hours => 'giờ';

  @override
  String get minutes => 'phút';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name đã là phiên bản mới nhất';
  }

  @override
  String geoUpdated(Object name) {
    return 'Đã cập nhật $name';
  }

  @override
  String secondsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giây',
    );
    return '$_temp0';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label proxy',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label quy tắc',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label nhóm proxy',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => 'Thay đổi lớn';

  @override
  String get changelogFeatures => 'Tính năng mới';

  @override
  String get changelogFixes => 'Sửa lỗi';

  @override
  String get changelogPerformance => 'Tối ưu hiệu năng';

  @override
  String get changelogReverts => 'Đã hoàn tác';

  @override
  String get close => 'Đóng';

  @override
  String get back => 'Quay lại';

  @override
  String get minimize => 'Thu nhỏ';

  @override
  String get maximize => 'Phóng to';

  @override
  String get unmaximize => 'Khôi phục kích thước';

  @override
  String get pinWindow => 'Ghim cửa sổ';

  @override
  String get unpinWindow => 'Bỏ ghim cửa sổ';

  @override
  String get exitFullScreen => 'Thoát toàn màn hình';

  @override
  String get torch => 'Đèn pin';

  @override
  String get pickFromAlbum => 'Chọn từ album';

  @override
  String get scrollToSelected => 'Cuộn tới mục đã chọn';

  @override
  String viewAllInApp(Object count) {
    return 'Xem tất cả trong ứng dụng (tổng $count)';
  }

  @override
  String get showMore => 'Mở rộng';

  @override
  String get showLess => 'Thu gọn';

  @override
  String get previousMatch => 'Kết quả trước';

  @override
  String get nextMatch => 'Kết quả tiếp theo';

  @override
  String get clearSearch => 'Xóa tìm kiếm';

  @override
  String get noSearchResults => 'Không có kết quả phù hợp';

  @override
  String get noActiveConnections => 'Không có kết nối đang hoạt động';

  @override
  String get noFailedConnections => 'Không có kết nối thất bại';

  @override
  String get noFailedDnsQueries => 'Không có truy vấn DNS thất bại';

  @override
  String get noCachedDnsQueries => 'Không có truy vấn DNS trả về từ bộ nhớ đệm';

  @override
  String get noFailedHttpRequests => 'Không có yêu cầu HTTP thất bại';

  @override
  String get noRewrittenHttpRequests => 'Không có yêu cầu HTTP được viết lại';

  @override
  String get showPassword => 'Hiện mật khẩu';

  @override
  String get hidePassword => 'Ẩn mật khẩu';

  @override
  String get authorize => 'Cấp quyền';

  @override
  String get installedAppsPermissionRequired =>
      'Cần quyền đọc danh sách ứng dụng';

  @override
  String get installedAppsPermissionDesc =>
      'Hệ thống ẩn danh sách ứng dụng đã cài cho đến khi được cấp quyền. Hãy cấp quyền để cấu hình proxy theo ứng dụng.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'Quyền đọc danh sách ứng dụng đã bị từ chối nên không thể liệt kê ứng dụng đã cài. Vui lòng bật thủ công trong cài đặt hệ thống.';

  @override
  String get outboundIp => 'IP đầu ra';

  @override
  String get ipAddress => 'Địa chỉ IP';

  @override
  String get ipQualityGood => 'Tốt';

  @override
  String get ipQualityNormal => 'Bình thường';

  @override
  String get ipQualityRisky => 'Rủi ro';

  @override
  String get ipType => 'Loại';

  @override
  String get ipTypeResidential => 'Dân cư';

  @override
  String get ipTypeMobile => 'Mạng di động';

  @override
  String get ipTypeBusiness => 'Doanh nghiệp';

  @override
  String get ipTypeHosting => 'Trung tâm dữ liệu';

  @override
  String get ipFlagProxy => 'Proxy';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Lịch sử lạm dụng';

  @override
  String get ipOrganization => 'Tổ chức';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => 'Các nguồn';

  @override
  String get ipQualityFailed => 'Không xác định được loại IP';

  @override
  String get ipQualityRetry => 'Kiểm tra lại';

  @override
  String get ipSourceNoType => 'Không xác định loại';

  @override
  String get ipSourceRateLimited => 'Giới hạn tần suất';

  @override
  String get ipSourceIpMismatch => 'IP đầu ra không khớp';

  @override
  String get ipScore => 'Độ sạch IP';

  @override
  String get ipScoreBreakdown => 'Chi tiết điểm';

  @override
  String get ipScoreClear => 'Không có';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '$hits/$total nguồn';
  }

  @override
  String get ipScoreUnavailable => 'Chưa có điểm';

  @override
  String get ipScoreNoDeductions => 'Không bị trừ điểm';

  @override
  String get hideIp => 'Ẩn IP';

  @override
  String get editorUnavailable => 'Trình chỉnh sửa không khả dụng';

  @override
  String get replace => 'Thay thế';

  @override
  String get replaceAll => 'Thay thế tất cả';

  @override
  String get cameraPermissionRequired => 'Cần quyền máy ảnh';

  @override
  String get cameraPermissionDesc =>
      'Hãy cấp quyền truy cập máy ảnh trong cài đặt hệ thống để quét mã QR, hoặc chọn ảnh mã QR từ album.';

  @override
  String get cameraUnavailable => 'Máy ảnh không khả dụng';

  @override
  String get retry => 'Thử lại';

  @override
  String get invalidProfileQrcode => 'Mã QR này không chứa liên kết hồ sơ';

  @override
  String get dnsQueries => 'Truy vấn DNS';

  @override
  String get recordType => 'Loại bản ghi';

  @override
  String get answers => 'Phản hồi';

  @override
  String get responseCode => 'Mã phản hồi';

  @override
  String get error => 'Lỗi';

  @override
  String get initiator => 'Bên khởi tạo';

  @override
  String get cache => 'Bộ nhớ đệm';

  @override
  String get yes => 'Có';

  @override
  String get no => 'Không';

  @override
  String get nonTextProviderFile =>
      'Tài nguyên ngoài này không phải tệp văn bản';

  @override
  String get addCustomProxy => 'Thêm proxy';

  @override
  String get definitionNotMap =>
      'Cấu hình phải là một ánh xạ YAML có name và type';

  @override
  String get ruleTextInvalid =>
      'Quy tắc phải bắt đầu bằng loại được hỗ trợ, ví dụ: DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      'Quy tắc phải là danh sách YAML với mỗi mục một quy tắc, ví dụ: - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid =>
      'Không thể đọc được proxy nào từ các liên kết';

  @override
  String shareLinkUnreadable(Object link) {
    return 'Không thể đọc được proxy từ $link';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name và các proxy khác ($count proxy)';
  }

  @override
  String get singleShareLinkOnly =>
      'Chỉ nhập một liên kết tại đây; sửa nhiều liên kết trong phần chỉnh sửa nhanh của danh sách';

  @override
  String get username => 'Tên người dùng';

  @override
  String get emptyFallback => 'Dự phòng khi trống';

  @override
  String get defaultSelected => 'Chọn mặc định';

  @override
  String get hashByInUser => 'Băm theo người dùng đầu vào';

  @override
  String get appProxiesEmpty => 'Chưa có proxy cục bộ';

  @override
  String get nodes => 'Nút mạng';

  @override
  String get localProxies => 'Proxy cục bộ';

  @override
  String get customIssueEmptyName => 'Tên đang để trống';

  @override
  String customIssueReservedName(Object name) {
    return '$name là tên chính sách tích hợp sẵn và không thể dùng tại đây';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return 'Tên $name đã được dùng bởi proxy hoặc nhóm proxy khác';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return 'Nhân không thể phân tích proxy này: $message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return 'Các proxy hoặc chính sách sau không tồn tại: $names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return 'Các nguồn cung cấp proxy sau không tồn tại: $names';
  }

  @override
  String get customIssueNoProxySource =>
      'Chưa chọn proxy hoặc nguồn cung cấp proxy nào nên nhân sẽ từ chối nhóm này';

  @override
  String customIssueGroupLoop(Object path) {
    return 'Các nhóm proxy tham chiếu vòng lặp lẫn nhau: $path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return 'Mục dự phòng khi trống phải là một proxy, nhưng $name không tồn tại hoặc là một nhóm proxy';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name không phải là regex hợp lệ: $message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return 'Proxy quay số $name không tồn tại';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy quay số qua $target, mà $target lại dẫn về $proxy, tạo thành vòng lặp';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return 'Quay số qua $name dẫn ngược về proxy đang dùng nó, nên kết nối đã bị dừng';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return 'Script $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count mục gặp sự cố, việc áp dụng hồ sơ này có thể thất bại';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label vẫn đang được sử dụng bởi $profiles; nếu xóa, các hồ sơ này sẽ hoạt động bất thường. Bạn có chắc chắn muốn xóa không?';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label vẫn đang được tham chiếu bởi quy tắc, nhóm proxy, proxy quay số, DNS hoặc NTP trong hồ sơ này; nếu xóa, các tham chiếu đó sẽ ngừng hoạt động. Bạn có chắc chắn muốn xóa không?';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return 'Các proxy sau sẽ bị xóa: $removed. Dòng đã đổi tên được tính là proxy mới, và các hồ sơ tùy chỉnh nhắc đến proxy bị xóa sẽ đánh dấu là thiếu. Vẫn áp dụng chứ?';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return 'Các proxy sau sẽ bị xóa: $removed. Các proxy sau sẽ được thêm: $added. Dòng đã đổi tên được tính là proxy mới, và các hồ sơ tùy chỉnh nhắc đến proxy bị xóa sẽ đánh dấu là thiếu. Vẫn áp dụng chứ?';
  }

  @override
  String get fontSize => 'Kích thước';

  @override
  String get large => 'Lớn';

  @override
  String get extraLarge => 'Rất lớn';

  @override
  String get switchProfile => 'Chuyển hồ sơ';

  @override
  String get lastUpdated => 'Cập nhật lần cuối';

  @override
  String get filters => 'Bộ lọc';

  @override
  String get label => 'Nhãn';

  @override
  String get regex => 'Regex';

  @override
  String get matchCase => 'Phân biệt hoa thường';

  @override
  String get iconSets => 'Bộ biểu tượng';

  @override
  String get invalidIconSet => 'Không phải bộ biểu tượng hợp lệ';

  @override
  String get recommendedIcons => 'Đề xuất';

  @override
  String get localImage => 'Ảnh cục bộ';

  @override
  String get iconSetsEmptyTip =>
      'Chưa có bộ biểu tượng nào. Hãy thêm tại Tài nguyên hồ sơ tùy chỉnh → Bộ biểu tượng';

  @override
  String get outbound => 'Đầu ra';

  @override
  String get strictRoute => 'Định tuyến nghiêm ngặt';

  @override
  String get congestionController => 'Kiểm soát tắc nghẽn TCP';

  @override
  String get routeExcludeAddress => 'Địa chỉ loại trừ định tuyến';

  @override
  String get keepAliveIdle => 'Thời gian rảnh TCP keep-alive';

  @override
  String get disableKeepAlive => 'Tắt TCP keep-alive';

  @override
  String get routingMark => 'Dấu định tuyến';

  @override
  String get strictRouteDesc =>
      'Khi tắt IPv6, định tuyến nghiêm ngặt cũng sẽ chặn các kết nối IPv6 của thiết bị này.';

  @override
  String get initFailed => 'Khởi động thất bại';

  @override
  String get initFailedTip =>
      'FlClash gặp lỗi khi khởi động và không thể tiếp tục. Hãy sao chép chi tiết để báo lỗi. Nếu sự cố vẫn lặp lại, xóa dữ liệu thường sẽ giúp ứng dụng khởi động lại.';

  @override
  String get errorDetails => 'Chi tiết lỗi';

  @override
  String get stackTrace => 'Dấu vết ngăn xếp';

  @override
  String get clearDataAndExitTip =>
      'Thao tác này sẽ xóa toàn bộ hồ sơ, cài đặt và dữ liệu cục bộ rồi đóng ứng dụng. Mở lại ứng dụng để bắt đầu lại từ đầu.';

  @override
  String clearDataFailed(Object detail) {
    return 'Không thể xóa dữ liệu: $detail';
  }

  @override
  String get bypassPrivateRoute => 'Bỏ qua địa chỉ riêng tư';

  @override
  String get disableIcmpForwarding => 'Tắt chuyển tiếp ICMP';

  @override
  String get disableIcmpForwardingDesc =>
      'Khi tắt chuyển tiếp ICMP, ping sẽ không còn hiển thị độ trễ thực.';

  @override
  String get excludeInterface => 'Giao diện mạng loại trừ';

  @override
  String get includeInterface => 'Giao diện mạng bao gồm';

  @override
  String get includeInterfaceDesc =>
      'Khi đã đặt, danh sách giao diện loại trừ sẽ không còn hiệu lực.';

  @override
  String get includeUid => 'ID người dùng bao gồm';

  @override
  String get excludeUid => 'ID người dùng loại trừ';

  @override
  String get excludeSrcPort => 'Cổng nguồn loại trừ';

  @override
  String get excludeDstPort => 'Cổng đích loại trừ';

  @override
  String get udpTimeout => 'Thời gian chờ UDP';

  @override
  String get udpTimeoutDesc => 'Thời gian chờ UDP tính bằng giây.';

  @override
  String get dnsHijackDesc =>
      'Nếu không có mục này, TUN sẽ chặn bắt mọi truy vấn DNS tới cổng 53 (any:53).';

  @override
  String get tunOverrideDesc =>
      'Các mục được thêm sẽ ghi đè mọi hồ sơ; các mục riêng của hồ sơ tùy chỉnh được ưu tiên.';

  @override
  String get generalOverrideDesc =>
      'Các mục được thêm sẽ thay thế cài đặt riêng của mọi hồ sơ.';

  @override
  String get profileTunSettingsDesc =>
      'Chỉ dành cho hồ sơ này; ưu tiên hơn các mục ghi đè TUN trong cài đặt mạng.';

  @override
  String settingsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cài đặt',
    );
    return '$_temp0';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count mục đang có hiệu lực';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mục',
    );
    return '$_temp0';
  }

  @override
  String get additionalPrefix => 'Tiền tố tên';

  @override
  String get additionalSuffix => 'Hậu tố tên';

  @override
  String get skipCertVerify => 'Bỏ qua xác minh chứng chỉ';

  @override
  String get ipVersion => 'Phiên bản IP';

  @override
  String get addFilters => 'Thêm bộ lọc';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return '$count mục thất bại. Nhấn để xem';
  }

  @override
  String get importConfigInvalid =>
      'Tệp này không phải là cấu hình có thể nhập';

  @override
  String get importConfigReplaceTip =>
      'Việc nhập sẽ thay thế các nhóm proxy, quy tắc và cài đặt hiện có của hồ sơ này';

  @override
  String get networkName => 'Tên mạng';

  @override
  String get networkSecret => 'Mật khẩu mạng';

  @override
  String get peers => 'Nút ngang hàng';

  @override
  String get virtualIpv4 => 'IPv4 ảo';

  @override
  String get hostname => 'Tên máy chủ';

  @override
  String get exitNodes => 'Nút thoát';

  @override
  String get cipher => 'Phương thức mã hóa';

  @override
  String get protocol => 'Giao thức';

  @override
  String get protocolParam => 'Tham số giao thức';

  @override
  String get obfs => 'Làm rối';

  @override
  String get obfsParam => 'Tham số làm rối';

  @override
  String get obfsPassword => 'Mật khẩu làm rối';

  @override
  String get obfsMode => 'Chế độ làm rối';

  @override
  String get obfsHost => 'Máy chủ làm rối';

  @override
  String get plugin => 'Plugin';

  @override
  String get pluginMode => 'Chế độ plugin';

  @override
  String get pluginHost => 'Máy chủ plugin';

  @override
  String get pluginPath => 'Đường dẫn plugin';

  @override
  String get pluginUsername => 'Tên người dùng plugin';

  @override
  String get pluginPassword => 'Mật khẩu plugin';

  @override
  String get pluginCipher => 'Mã hóa plugin';

  @override
  String get privateKey => 'Khóa riêng tư';

  @override
  String get publicKey => 'Khóa công khai';

  @override
  String get privateKeyPassphrase => 'Mật khẩu khóa riêng tư';

  @override
  String get preSharedKey => 'Khóa chia sẻ trước';

  @override
  String get secretKey => 'Khóa bí mật';

  @override
  String get transport => 'Giao thức truyền tải';

  @override
  String get uploadBandwidth => 'Băng thông tải lên';

  @override
  String get downloadBandwidth => 'Băng thông tải xuống';

  @override
  String get protocolVersion => 'Phiên bản giao thức';

  @override
  String get portHopping => 'Nhảy cổng';

  @override
  String get hopInterval => 'Chu kỳ nhảy cổng';

  @override
  String get congestionControl => 'Kiểm soát tắc nghẽn';

  @override
  String get udpRelayMode => 'Chế độ chuyển tiếp UDP';

  @override
  String get allowedIps => 'IP được phép';

  @override
  String get remoteDnsResolve => 'Phân giải DNS từ xa';

  @override
  String get clientFingerprint => 'Dấu vân tay máy khách';

  @override
  String get requestHeaders => 'Tiêu đề yêu cầu';

  @override
  String transportHeaders(Object transport) {
    return 'Tiêu đề $transport';
  }

  @override
  String get required => 'Bắt buộc';

  @override
  String get ageSecretKey => 'Khóa bí mật age';

  @override
  String get ageEncryptedProfile => 'Hồ sơ đã mã hóa';

  @override
  String get ageSecretKeyRequiredTip =>
      'Hồ sơ này được mã hóa bằng age và cần khóa bí mật age để giải mã';

  @override
  String get currentOutboundDesc => 'Chứa nút khởi động và không thể gỡ bỏ';

  @override
  String get running => 'Đang chạy';

  @override
  String get root => 'Root';

  @override
  String get notRunning => 'Không chạy';

  @override
  String trafficPeak(Object value) {
    return 'Đỉnh $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Tổng $value';
  }

  @override
  String get ipTypeUnknown => 'Không rõ loại';

  @override
  String get tapIconToRetry => 'Nhấn vào biểu tượng để thử lại';

  @override
  String get networkTakeover => 'Tiếp quản lưu lượng';

  @override
  String portValue(Object port) {
    return 'Cổng $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sự cố',
    );
    return '$_temp0';
  }

  @override
  String get serviceAllAvailable => 'Tất cả đều khả dụng';

  @override
  String get serviceShownOnDashboard => 'Hiển thị trên bảng điều khiển';

  @override
  String groupTimeoutCount(Object count) {
    return '$count hết thời gian chờ';
  }

  @override
  String get groupCountUnit => 'nhóm';

  @override
  String groupCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nhóm',
    );
    return '$_temp0';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Các nhóm proxy sẽ hiển thị tại đây sau khi nhân khởi động';

  @override
  String get usedShort => 'đã dùng';

  @override
  String profileUpdatedAt(Object time) {
    return 'Đã cập nhật $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ngày',
    );
    return 'Hết hạn $date, còn $_temp0';
  }

  @override
  String profileDaysLeft(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Còn $days ngày',
    );
    return '$_temp0';
  }

  @override
  String get target => 'Đích';

  @override
  String get outboundExit => 'Đầu ra';

  @override
  String get duration => 'Thời lượng';

  @override
  String get traffic => 'Lưu lượng';

  @override
  String get initiatorShort => 'Nguồn';

  @override
  String get result => 'Kết quả';

  @override
  String get elapsed => 'Thời gian';

  @override
  String get connectionStats => 'Thống kê kết nối';

  @override
  String get connectionStatsDesc =>
      'Kết nối đang hoạt động, yêu cầu gần đây và truy vấn DNS';

  @override
  String get memoryInfoDesc => 'Bộ nhớ mà ứng dụng và nhân đang dùng';

  @override
  String get done => 'Xong';

  @override
  String get dashboardAddableSection => 'Có thể thêm';

  @override
  String get statusCardSettings => 'Cài đặt thẻ trạng thái';

  @override
  String get statusExitAddress => 'Kiểm tra IP đầu ra';

  @override
  String get statusExitAddressDesc =>
      'Khi tắt, thẻ sẽ hiển thị thời gian chạy, hồ sơ và chế độ định tuyến';

  @override
  String get statusStyleClassic => 'Cổ điển';

  @override
  String get statusStyleBloom => 'Rực rỡ';

  @override
  String dashboardReplaceCard(Object name) {
    return 'Thay thế $name';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Hồ sơ tùy chỉnh không hỗ trợ quy tắc con, đã bỏ qua $label quy tắc SUB-RULE',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => 'Tự động bao gồm';

  @override
  String get allReferencedProxies => 'Tất cả proxy được tham chiếu';

  @override
  String get allReferencedProxyProviders =>
      'Tất cả nguồn cung cấp proxy được tham chiếu';

  @override
  String get clearDnsCache => 'Xóa bộ nhớ đệm DNS';

  @override
  String get dnsCacheCleared => 'Đã xóa bộ nhớ đệm DNS';

  @override
  String get clearDnsCacheFailed => 'Không thể xóa bộ nhớ đệm DNS';

  @override
  String get select => 'Chọn';

  @override
  String get preferred => 'Ưu tiên';

  @override
  String get addToLocalProxies => 'Thêm vào proxy cục bộ';

  @override
  String addedToLocalProxies(Object name) {
    return 'Đã thêm $name vào proxy cục bộ';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '$name đã có trong proxy cục bộ';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'Giải mã HTTPS';

  @override
  String get httpCapture => 'Bắt gói HTTP';

  @override
  String get httpCaptureNoHosts =>
      'Sẽ không có gì được ghi lại cho đến khi thêm máy chủ vào Tên máy chủ.';

  @override
  String get httpCaptureLimit => 'Số bản ghi tối đa';

  @override
  String get httpCaptureMemoryOnly => 'Chỉ lưu trong bộ nhớ';

  @override
  String get httpRequests => 'Yêu cầu HTTP';

  @override
  String httpRequestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yêu cầu HTTP',
      one: '1 yêu cầu HTTP',
    );
    return '$_temp0';
  }

  @override
  String latestHttpRequest(String request) {
    return 'Mới nhất: $request';
  }

  @override
  String get httpRequestsMissing =>
      'Các yêu cầu được gửi trước khi bật bắt gói hoặc đã bị xóa sẽ không xuất hiện trong danh sách.';

  @override
  String get noHttpRequests => 'Chưa có yêu cầu nào';

  @override
  String get noHttpRequestsHint =>
      'Kết nối này đã được giải mã, các yêu cầu HTTP trên đó sẽ hiển thị tại đây';

  @override
  String get httpRequestCleared => 'Bản ghi của yêu cầu này đã bị xóa';

  @override
  String get httpCaptureOff => 'Bắt gói đang tắt';

  @override
  String get inProgress => 'Đang xử lý';

  @override
  String get method => 'Phương thức';

  @override
  String get originalUrl => 'URL gốc';

  @override
  String get httpTiming => 'Thời gian';

  @override
  String get httpWaiting => 'Đang chờ';

  @override
  String get httpReceiving => 'Đang nhận';

  @override
  String get requestBody => 'Phần thân yêu cầu';

  @override
  String get response => 'Phản hồi';

  @override
  String get responseBody => 'Phần thân phản hồi';

  @override
  String get responseHeaders => 'Header phản hồi';

  @override
  String get matchedRules => 'Quy tắc đã khớp';

  @override
  String get overview => 'Tổng quan';

  @override
  String get viewAll => 'Xem tất cả';

  @override
  String get copyAsBase64 => 'Sao chép dạng Base64';

  @override
  String get copyAsCurl => 'Sao chép dạng cURL';

  @override
  String get closeConnection => 'Đóng kết nối';

  @override
  String get copyHost => 'Sao chép máy chủ';

  @override
  String get copyDestination => 'Sao chép địa chỉ đích';

  @override
  String get copyRequest => 'Sao chép yêu cầu';

  @override
  String get copyResponse => 'Sao chép phản hồi';

  @override
  String get copyResponseBody => 'Sao chép phần thân phản hồi';

  @override
  String get httpBodyProtobufGuess =>
      'Đọc dưới dạng Protobuf không có schema: chỉ có số trường, còn kiểu dữ liệu chỉ là phỏng đoán.';

  @override
  String get exportHar => 'Xuất HAR';

  @override
  String get mitmAddRejectRule => 'Thêm quy tắc từ chối';

  @override
  String get mitmAddMapLocalRule => 'Thêm quy tắc ánh xạ cục bộ';

  @override
  String get httpExportPrivateTitle => 'Chứa dữ liệu riêng tư';

  @override
  String get httpExportPrivate =>
      'Yêu cầu có thể chứa cookie, token, mật khẩu và nội dung biểu mẫu. Hãy kiểm tra kỹ nội dung và đối tượng trước khi chia sẻ.';

  @override
  String get mitmRuleCopiedForStash =>
      'Mô-đun này là bản ghi đè Stash nên quy tắc đã được sao chép để bạn thêm thủ công.';

  @override
  String get binaryData => 'Dữ liệu nhị phân';

  @override
  String get httpBodyNotKept => 'Không được ghi lại khi bộ nhớ thiếu.';

  @override
  String get httpBodyTruncated => 'Chỉ ghi lại phần đầu của nội dung này.';

  @override
  String httpBodyUndecoded(Object encoding) {
    return 'Không thể giải mã $encoding, nên đây là dữ liệu gốc như khi được gửi.';
  }

  @override
  String get mitmEnableTip =>
      'FlClash sẽ có thể đọc mọi thứ được gửi tới các máy chủ được giải mã, bao gồm cả cookie và mật khẩu. Chỉ bật tính năng này cho những máy chủ bạn muốn viết lại.';

  @override
  String get generateCertificate => 'Tạo chứng chỉ';

  @override
  String get regenerateCertificate => 'Tạo lại chứng chỉ';

  @override
  String get regenerateCertificateTip =>
      'Chứng chỉ mới sẽ thay thế chứng chỉ hiện tại và FlClash sẽ gỡ chứng chỉ hiện tại khỏi các chứng chỉ gốc tin cậy của thiết bị này nếu có thể. Mọi thiết bị khác đang tin cậy chứng chỉ hiện tại đều phải cài đặt chứng chỉ mới.';

  @override
  String get exportCertificate => 'Xuất chứng chỉ';

  @override
  String get installCertificate => 'Cài đặt vào hệ thống';

  @override
  String get installCertificateSuccess => 'Đã cài đặt chứng chỉ';

  @override
  String validUntil(Object date) {
    return 'Có hiệu lực đến $date';
  }

  @override
  String get mitmCertificateExportTip =>
      'Hãy xuất chứng chỉ này và tin cậy nó trên các thiết bị bạn muốn giải mã.';

  @override
  String get mitmTrustReady => 'Đã tin cậy';

  @override
  String get mitmTrustUntrusted => 'Chưa tin cậy hoàn toàn';

  @override
  String get mitmTrustNotInstalled => 'Chưa cài đặt';

  @override
  String get mitmTrustChecking => 'Đang kiểm tra…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      'Chỉ những ứng dụng tin cậy chứng chỉ người dùng (chủ yếu là trình duyệt) mới được giải mã.';

  @override
  String get mitmAndroidRootDesc =>
      'Khi không có root, chỉ các ứng dụng tin cậy chứng chỉ người dùng mới được giải mã.';

  @override
  String get mitmCertificateLinuxTip =>
      'Các trình duyệt Flatpak cần nhập thủ công chứng chỉ đã xuất.';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome và Firefox sử dụng kho chứng chỉ riêng nên cần certutil: $command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return 'Chưa có trong: $stores';
  }

  @override
  String get httpRequestsReadFailed => 'Không thể đọc các yêu cầu';

  @override
  String get requestBodyReadFailed => 'Không thể đọc phần thân yêu cầu';

  @override
  String get responseBodyReadFailed => 'Không thể đọc phần thân phản hồi';

  @override
  String mitmGrpcOverLimit(Object size) {
    return 'Giải nén vượt quá $size MB; hiển thị dữ liệu nén';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return 'Đã cài đặt nhưng chưa được tin cậy trong: $stores';
  }

  @override
  String get mitmSystemStoreFailed =>
      'Không thể thêm chứng chỉ vào danh sách gốc tin cậy của hệ thống';

  @override
  String get mitmRootUntilReboot =>
      'Không tìm thấy Magisk, KernelSU hay APatch để giữ lại chứng chỉ. Hãy cài đặt lại sau khi thiết bị khởi động lại.';

  @override
  String get mitmRootPendingReboot =>
      'Chứng chỉ sẽ có hiệu lực sau khi thiết bị khởi động lại.';

  @override
  String get mitmInstallSystemCaTip =>
      'Đã phát hiện root, nên chứng chỉ sẽ được cài vào chứng chỉ tin cậy của hệ thống dưới dạng mô-đun FlClash MITM CA cho Magisk, KernelSU hoặc APatch. Mọi ứng dụng trên thiết bị này sau đó sẽ tin cậy chứng chỉ, và bất kỳ ai nắm giữ khóa riêng của nó đều có thể giải mã lưu lượng HTTPS của thiết bị. Để hoàn tác, hãy tạo lại chứng chỉ hoặc gỡ mô-đun trong trình quản lý root rồi khởi động lại. Nếu từ chối quyền root, chứng chỉ sẽ được cài dưới dạng chứng chỉ người dùng.';

  @override
  String get mitmInstallUserCaTip =>
      'Không phát hiện root, nên chứng chỉ chỉ có thể cài dưới dạng chứng chỉ người dùng. Chỉ những ứng dụng tin cậy chứng chỉ người dùng (chủ yếu là trình duyệt) mới được giải mã; các ứng dụng khác sẽ lỗi với những máy chủ bạn liệt kê, vì vậy hãy bỏ chúng ra khỏi danh sách. Từ Android 11 trở lên, bạn tự hoàn tất cài đặt trong cài đặt hệ thống.';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return 'Đã lưu $fileName vào Tải xuống. Hãy cài đặt trong Cài đặt › Bảo mật › Mã hóa và thông tin xác thực › Cài đặt chứng chỉ › Chứng chỉ CA.';
  }

  @override
  String get openSettings => 'Mở cài đặt';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return 'Hãy gỡ chứng chỉ cũ $name trong Cài đặt › Bảo mật › Mã hóa và thông tin xác thực › Thông tin xác thực đáng tin cậy › Người dùng, rồi cài đặt chứng chỉ mới.';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return 'Không thể gỡ chứng chỉ cũ $name. Hãy tự gỡ khỏi danh sách gốc tin cậy.';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return 'Chứng chỉ cũ $name vẫn còn trong danh sách CA tin cậy của hệ thống. Hãy cấp quyền root cho FlClash trong trình quản lý root rồi tạo lại, hoặc gỡ mô-đun FlClash MITM CA tại đó và khởi động lại.';
  }

  @override
  String get removeCertificate => 'Gỡ chứng chỉ';

  @override
  String get removeCertificateSuccess => 'Đã gỡ chứng chỉ';

  @override
  String get mitmSystemStoreRemoveFailed =>
      'Không thể gỡ chứng chỉ khỏi danh sách gốc tin cậy của hệ thống';

  @override
  String get mitmRemoveInSettings => 'Gỡ trong Cài đặt';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android không cho phép ứng dụng gỡ chứng chỉ người dùng. Hãy gỡ $name trong Cài đặt › Bảo mật › Mã hóa và thông tin xác thực › Thông tin xác thực đáng tin cậy › Người dùng.';
  }

  @override
  String get mitmCannotRemove => 'Không thể gỡ';

  @override
  String get mitmRemoveSystemCertificateTip =>
      'Mô-đun root FlClash MITM CA đã thêm chứng chỉ vào hệ thống. Hãy cấp quyền root cho FlClash trong trình quản lý root rồi thử lại, hoặc gỡ mô-đun tại đó và khởi động lại.';

  @override
  String get mitmDecryptHost => 'Giải mã máy chủ này';

  @override
  String mitmDecryptHostTip(Object host) {
    return 'Thêm $host vào danh sách tên máy chủ? Khi đó FlClash có thể đọc mọi thứ gửi tới máy chủ này, bao gồm cả cookie và mật khẩu.';
  }

  @override
  String get mitmClientRefusedCertificate =>
      'Ứng dụng khách đã từ chối chứng chỉ. Hãy cài đặt CA, hoặc loại trừ máy chủ này nếu ứng dụng có ghim chứng chỉ.';

  @override
  String get mitmExcludeHost => 'Loại trừ khỏi giải mã';

  @override
  String mitmExcludeHostTip(Object host) {
    return 'Thêm -$host vào đầu danh sách tên máy chủ? Máy chủ này sẽ không bao giờ bị giải mã nữa.';
  }

  @override
  String get urlRewrite => 'Viết lại URL';

  @override
  String get headerRewrite => 'Viết lại Header';

  @override
  String get bodyRewrite => 'Viết lại Body';

  @override
  String get mapLocal => 'Ánh xạ cục bộ';

  @override
  String get requestBodyMock => 'Giả lập phần thân yêu cầu';

  @override
  String get clientSourceAddress => 'Địa chỉ máy khách';

  @override
  String get skipVerifyHostname => 'Máy chủ bỏ qua kiểm tra chứng chỉ';

  @override
  String get mitmModules => 'Mô-đun';

  @override
  String get mitmModule => 'Mô-đun';

  @override
  String get mitmModuleInvalid =>
      'Đây không phải mô-đun Surge, plugin Loon, đoạn mã Quantumult X hay bản ghi đè Stash';

  @override
  String get arguments => 'Tham số';

  @override
  String get mitmRoutingRules => 'Quy tắc định tuyến';

  @override
  String get mitmIgnoredLines => 'Các dòng bị bỏ qua';

  @override
  String get mitmModuleRulesDesc => 'Khớp trước các quy tắc của hồ sơ.';

  @override
  String get mitmRequestRulesDesc =>
      'Các quy tắc URL-REGEX và USER-AGENT chạy như viết lại URL, với HTTPS chỉ áp dụng cho máy chủ trong danh sách.';

  @override
  String mitmActionModule(Object module) {
    return 'Từ $module';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return 'Được viết cho $system; một số dòng có thể không phù hợp với ứng dụng trên thiết bị này.';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return 'Mô-đun yêu cầu $requirement, điều mà thiết bị này không đáp ứng; mô-đun có thể không hoạt động như mong đợi.';
  }

  @override
  String mitmExitModules(Object modules) {
    return 'Từ mô-đun: $modules';
  }

  @override
  String get mitmModuleRiskTitle => 'Bật mô-đun này?';

  @override
  String get mitmNetworkRisk =>
      'Khi đang bật, mô-đun sẽ ghi đè các cài đặt mạng này.';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return 'Bật tùy chọn này sẽ ngừng kiểm tra chứng chỉ của các máy chủ sau, nên máy chủ giả mạo chúng sẽ không bị phát hiện: $hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return 'Mô-đun chỉ giải mã cho các máy khách sau: $addresses. Khi bật TUN, các ứng dụng trên thiết bị này kết nối tới FlClash qua địa chỉ của TUN nên có thể bị bỏ sót.';
  }

  @override
  String get mitmClientSourceTunTip =>
      'Khi bật TUN, hãy thêm địa chỉ của TUN để giải mã ứng dụng trên thiết bị này.';

  @override
  String get mitmNetworkChanges => 'Cài đặt mạng';

  @override
  String mitmChangeReplace(Object values) {
    return 'Thay thế bằng $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return 'Thêm $values vào đầu';
  }

  @override
  String mitmChangeAppend(Object values) {
    return 'Thêm $values';
  }

  @override
  String get mitmChangeOverridesYours => 'Ghi đè lên cài đặt của bạn';

  @override
  String mitmChangeReplacedBy(Object module) {
    return 'Đã bị mô-đun $module ghi đè';
  }

  @override
  String mitmSkipSection(Object section) {
    return 'Không hỗ trợ phần [$section]';
  }

  @override
  String get mitmSkipSetting => 'Không hỗ trợ cài đặt này';

  @override
  String get mitmSkipScriptType => 'Không hỗ trợ loại script này';

  @override
  String get mitmSkipRule => 'Không hỗ trợ loại quy tắc này';

  @override
  String get mitmSkipFinalRule =>
      'Quy tắc của mô-đun được ưu tiên trước, nên quy tắc cuối cùng sẽ che khuất mọi quy tắc phía sau';

  @override
  String get mitmSkipDeviceRule =>
      'Quy tắc này cần thông tin thiết bị hoặc mạng mà FlClash không thể đọc được';

  @override
  String get mitmSkipRequirement =>
      'Điều kiện của dòng này không được đáp ứng trên thiết bị này';

  @override
  String get mitmSkipManagedCa =>
      'FlClash quản lý chứng chỉ CA; mô-đun không thể thay đổi chứng chỉ này';

  @override
  String get mitmSkipProxies =>
      'Mô-đun không thể thay đổi proxy hoặc nhóm proxy';

  @override
  String get mitmSkipAppOnly =>
      'Đây là tính năng riêng của ứng dụng gốc mà FlClash không có';

  @override
  String get mitmSkipReflect =>
      'FlClash không thể gửi trả gói tin về lại người gửi';

  @override
  String get mitmSkipSkipVerifyAll =>
      'Không tắt kiểm tra chứng chỉ cho toàn bộ máy chủ';

  @override
  String get mitmSkipRelativeData =>
      'Tệp được dòng này nhắc đến chưa được đính kèm; hãy dùng URL hoặc đính kèm tệp đó';

  @override
  String get mitmSkipUnreadable => 'Không thể đọc dòng này';

  @override
  String get mitmSkipNoSection => 'Dòng này nằm ngoài mọi mục';

  @override
  String get mitmSkipRequirementUnreadable =>
      'Không thể đọc điều kiện áp dụng của dòng này';

  @override
  String get mitmSkipPolicy =>
      'Chính sách của quy tắc này không chỉ định mục tiêu nào';

  @override
  String get mitmSkipNestedRuleSet =>
      'Một bộ quy tắc không thể lồng bộ quy tắc khác';

  @override
  String get mitmSkipCondition => 'Không thể kiểm tra điều kiện này';

  @override
  String get mitmSkipRuntimeValue =>
      'Dòng này cần giá trị chỉ có khi xử lý yêu cầu thực tế';

  @override
  String get mitmResources => 'Tệp từ xa';

  @override
  String get mitmResourceOk => 'Đã tải xuống';

  @override
  String get mitmResourceFetching => 'Đang tải xuống';

  @override
  String get mitmResourceMissing => 'Chưa tải xuống';

  @override
  String get mitmFetchDns =>
      'Tải xuống thất bại: không thể phân giải tên máy chủ';

  @override
  String get mitmFetchTls =>
      'Tải xuống thất bại: không thể thiết lập kết nối bảo mật';

  @override
  String get mitmFetchTimeout => 'Tải xuống thất bại: máy chủ phản hồi quá lâu';

  @override
  String get mitmFetchConnection => 'Tải xuống thất bại: đã mất kết nối';

  @override
  String get mitmFetchOther => 'Tải xuống thất bại';

  @override
  String get mitmResourcesFetch => 'Tải lại';

  @override
  String mitmFetchHttp(int status) {
    return 'Tải xuống thất bại: máy chủ phản hồi mã $status';
  }

  @override
  String get mitmAddLocalFile => 'Thêm tệp cục bộ';

  @override
  String get mitmNewModule => 'Mô-đun mới';

  @override
  String get mitmAttachments => 'Tệp đính kèm';

  @override
  String get mitmAttachmentsDesc =>
      'Các dòng tham chiếu tới tệp đính kèm theo tên tệp, ví dụ như script-path=a.js.';

  @override
  String mitmFileTooLarge(Object size) {
    return 'Tệp lớn hơn $size MB';
  }

  @override
  String get mitmSkipDisabled => 'Đã bị tắt bởi tham số';

  @override
  String get mitmSkipEvent => 'Không hỗ trợ sự kiện này';

  @override
  String get mitmRunScript => 'Chạy ngay';

  @override
  String get mitmScriptCron => 'Theo lịch';

  @override
  String get mitmScriptEvent => 'Sự kiện';

  @override
  String get mitmScriptGeneric => 'Chung';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => 'Đã loại trừ';

  @override
  String get mitmScriptNoOutput => 'Script đã chạy xong nhưng không có đầu ra';

  @override
  String get mitmScriptRiskTitle => 'Chạy script của mô-đun này?';

  @override
  String get mitmModulesTurnedOff => 'Đã tắt các mô-đun';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return 'Bản cập nhật của $name chứa script hoặc thay đổi mạng mà bạn chưa đồng ý';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count mô-đun có bản cập nhật chứa script hoặc thay đổi mạng mà bạn chưa đồng ý',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      'Các script của mô-đun đọc và thay đổi lưu lượng của những máy chủ khớp quy tắc, bao gồm cả cookie và token, đồng thời có thể tự gửi yêu cầu. Chỉ bật nếu bạn tin tưởng nguồn gốc của mô-đun. Sau khi bật, các bản cập nhật sau sẽ tự động có hiệu lực mà không hỏi lại.';

  @override
  String get mitmModuleUnreadableRisk =>
      'Không thể đọc tệp mô-đun nên không rõ nó sẽ thay đổi những gì. Chỉ bật nếu bạn tin tưởng nguồn gốc của mô-đun.';

  @override
  String get mitmModuleHostsUnread =>
      'Không thể đọc danh sách máy chủ của mô-đun này';

  @override
  String get skipServerCertVerify => 'Bỏ qua xác minh chứng chỉ máy chủ';

  @override
  String get blockQuic => 'Chặn QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => 'Giải mã dù máy chưa tin cậy';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$invalid/$total mục không hợp lệ';
  }

  @override
  String get downloadingUpdate => 'Đang tải bản cập nhật';

  @override
  String get updateFailed => 'Cập nhật thất bại';

  @override
  String get updateDownloadTest => 'Kiểm tra tải bản cập nhật';

  @override
  String get liveStatusTest => 'Kiểm tra thẻ trạng thái thời gian thực';

  @override
  String get updateDownloadStarted =>
      'Đang tải bản cập nhật. Theo dõi tiến trình trên bảng điều khiển.';

  @override
  String get updateReady => 'Bản cập nhật đã sẵn sàng';

  @override
  String get updateReadyTip => 'Đã tải xong bản cập nhật. Nhấn để cài đặt.';

  @override
  String get stopUpdateDownloadTip => 'Dừng tải bản cập nhật?';

  @override
  String get forceRestartCoreAsk => 'Buộc khởi động lại nhân?';

  @override
  String get forceRestartCoreAskDesc => 'Các kết nối đang diễn ra sẽ bị ngắt';

  @override
  String get stopUpdateDownloadDesc => 'Phần đã tải xuống sẽ bị xóa';

  @override
  String get stopDownload => 'Dừng';

  @override
  String get updateInstallFailed =>
      'Không thể cài đặt bản cập nhật. Bạn có thể tải xuống từ trang phát hành.';

  @override
  String get updateNotVerified =>
      'Không thể xác minh bản cập nhật đã tải xuống.';

  @override
  String get updateRestartTip =>
      'FlClash sẽ đóng để cài đặt bản cập nhật và tự mở lại khi hoàn tất.';

  @override
  String get updateDownloadFailed => 'Không thể tải xuống bản cập nhật.';

  @override
  String get updateFileMissing =>
      'Không có tệp cập nhật trong bản phát hành. Hãy tải xuống từ trang phát hành.';

  @override
  String get defaultNameserverDesc =>
      'Phân giải tên miền của các máy chủ DNS khác. Chỉ sử dụng địa chỉ IP.';

  @override
  String get nameserverDesc =>
      'Các máy chủ DNS mặc định, chẳng hạn như 223.5.5.5, tls://1.1.1.1 hoặc https://dns.google/dns-query.';

  @override
  String get fallbackDesc =>
      'Được dùng thay cho Nameserver khi bộ lọc Fallback coi kết quả trả về là bị nhiễm độc.';

  @override
  String get proxyServerNameserverDesc =>
      'Chỉ dùng để phân giải tên miền của máy chủ proxy.';

  @override
  String get proxyServerNameserverPolicyDesc =>
      'Tên miền máy chủ proxy khớp sẽ dùng máy chủ DNS được chỉ định tại đây thay cho Proxy Server Nameserver.';

  @override
  String get directNameserverDesc =>
      'Phân giải tên miền cho các kết nối đi trực tiếp.';

  @override
  String get nameserverPolicyDesc =>
      'Tên miền khớp sẽ dùng máy chủ DNS được chỉ định tại đây thay cho Nameserver và Fallback.';

  @override
  String get fakeipFilterDesc =>
      'Những tên miền này sẽ nhận IP thật thay vì Fake-IP. Ở chế độ whitelist, chỉ chúng mới nhận Fake-IP.';

  @override
  String get fallbackFilterGeositeDesc =>
      'Tên miền thuộc các danh mục GeoSite này được phân giải trực tiếp bằng Fallback.';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Khi Nameserver trả về IP nằm trong các dải này, kết quả từ Fallback sẽ được sử dụng.';

  @override
  String get fallbackFilterDomainDesc =>
      'Những tên miền này được phân giải trực tiếp bằng Fallback.';

  @override
  String get liveStatus => 'Trạng thái thời gian thực';

  @override
  String get coreStopped => 'Nhân đã dừng';

  @override
  String get coreStoppedDesc => 'Ứng dụng đã mất kết nối với nhân';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'Ứng dụng đã mất kết nối với nhân: $reason';
  }

  @override
  String get coreUnavailableTip =>
      'Nhân chưa chạy. Hãy thử lại sau khi nhân đã khởi động.';

  @override
  String mixedPortReset(Object value, Object port) {
    return 'Cổng hỗn hợp không thể là $value, nên đã được đặt lại thành $port';
  }

  @override
  String get restartCore => 'Khởi động lại nhân';

  @override
  String get installUpdate => 'Cài đặt bản cập nhật';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index / $count';
  }

  @override
  String get coreStarting => 'Đang khởi động nhân';

  @override
  String get coreStartingDesc => 'Đang kết nối tới nhân';

  @override
  String get coreRunning => 'Nhân đang chạy';

  @override
  String get coreRunningDesc => 'Ứng dụng đã kết nối với nhân';

  @override
  String get forceRestartCore => 'Buộc khởi động lại';

  @override
  String get configWarnings => 'Cảnh báo cấu hình';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Có $count cảnh báo khi tải cấu hình',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'Cổng HTTP';

  @override
  String get dnsServer => 'Máy chủ DNS';

  @override
  String get serviceFaults => 'Dịch vụ chưa khởi động';

  @override
  String get faultAddressInUse => 'Địa chỉ đã được sử dụng.';

  @override
  String get faultAddressNotAvailable =>
      'Địa chỉ không khả dụng trên thiết bị này.';

  @override
  String get faultPermissionDenied => 'Không có quyền truy cập.';

  @override
  String get tunStartFailed =>
      'Không thể khởi động TUN và sẽ không thử lại trong lần chạy này.';

  @override
  String get vpnPermissionNotGranted =>
      'Chưa được cấp quyền VPN nên VPN không thể khởi động. Nếu một ứng dụng khác đang đặt VPN luôn bật, điều này cũng xảy ra.';

  @override
  String get vpnServiceStartFailed => 'Không thể khởi động dịch vụ VPN.';

  @override
  String get requestPath => 'Đường dẫn';

  @override
  String get statusCode => 'Mã trạng thái';

  @override
  String get contentKind => 'Loại';

  @override
  String get httpRewritten => 'Đã viết lại';

  @override
  String get httpAnswerReject => 'Bị từ chối';

  @override
  String get httpAnswerRedirect => 'Đã chuyển hướng';

  @override
  String get httpAnswerScript => 'Phản hồi từ script';

  @override
  String get httpBodyText => 'Văn bản';

  @override
  String get httpBodyImage => 'Hình ảnh';

  @override
  String get regexReplace => 'Thay thế bằng Regex';

  @override
  String get owningConnection => 'Kết nối';

  @override
  String get selectHttpRequest => 'Chọn một yêu cầu';

  @override
  String get selectHttpRequestHint =>
      'Yêu cầu, phản hồi và thời gian của nó sẽ hiển thị tại đây';

  @override
  String httpConditionShows(String count) {
    return 'Yêu cầu hiển thị: $count';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '$field nằm trong danh sách';
  }

  @override
  String get httpConditionTip =>
      'Các điều kiện trên cùng một trường khớp bất kỳ điều kiện nào; trên các trường khác nhau phải khớp tất cả.';

  @override
  String get meshNetworks => 'Mạng lưới (Mesh)';

  @override
  String get enableTailscale => 'Bật Tailscale';

  @override
  String get tailnetOff => 'Đã tắt';

  @override
  String get tailnetIdle => 'Kết nối khi khởi động';

  @override
  String get needsSignIn => 'Cần đăng nhập';

  @override
  String get needsApproval => 'Đang chờ phê duyệt';

  @override
  String get tailnetFailed => 'Lỗi';

  @override
  String get localAddress => 'Địa chỉ thiết bị này';

  @override
  String get meshTunOffNote =>
      'Khi tắt TUN, chỉ các ứng dụng sử dụng proxy mới truy cập được mạng này.';

  @override
  String get signIn => 'Đăng nhập';

  @override
  String get exitNode => 'Nút thoát';

  @override
  String get acceptSubnetRoutes => 'Chấp nhận tuyến mạng con';

  @override
  String get meshDevices => 'Thiết bị';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total trực tuyến';
  }

  @override
  String get meshExitNodeNote =>
      'Nút thoát chỉ xử lý lưu lượng được quy tắc hoặc nhóm proxy chuyển tới TAILSCALE.';

  @override
  String get meshSubnetBypassNote =>
      'Khi bật bỏ qua địa chỉ riêng tư, các tuyến mạng con trong 10.0.0.0/8 và 192.168.0.0/16 sẽ không đi qua FlClash.';

  @override
  String get deviceName => 'Tên thiết bị';

  @override
  String get controlServer => 'Máy chủ điều khiển';

  @override
  String get authKey => 'Khóa xác thực';

  @override
  String optionalUsesNamed(Object name) {
    return 'Tùy chọn, để trống sẽ dùng $name';
  }

  @override
  String get optionalUsesOfficialControl =>
      'Tùy chọn, để trống sẽ dùng máy chủ Tailscale chính thức';

  @override
  String get authKeyEmptyTip =>
      'Tùy chọn, để trống để đăng nhập qua trình duyệt';

  @override
  String get advancedOptions => 'Nâng cao';

  @override
  String get ephemeralDevice => 'Thiết bị tạm thời';

  @override
  String get exitNodeLanAccess => 'Cho phép truy cập LAN khi dùng nút thoát';

  @override
  String get signOut => 'Đăng xuất';

  @override
  String get signOutTailscaleTip =>
      'Thiết bị này sẽ rời khỏi tailnet cho đến khi bạn đăng nhập lại.';

  @override
  String onlineDevices(Object count) {
    return 'Trực tuyến $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'Ngoại tuyến $count';
  }

  @override
  String lastSeenAt(Object time) {
    return 'Hoạt động lần cuối $time';
  }

  @override
  String get subnetRoutes => 'Tuyến mạng con';

  @override
  String get keyExpiry => 'Hết hạn khóa';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return 'Chuyển tiếp qua $via';
  }

  @override
  String pingViaPeer(Object via) {
    return 'Chuyển tiếp qua nút $via';
  }

  @override
  String get tailnetConnectedTitle => 'Đã kết nối Tailscale';

  @override
  String get tailnetConnectingTitle => 'Đang kết nối Tailscale';

  @override
  String get tailnetConnectingDesc =>
      'Đang lấy thông tin mạng từ máy chủ điều khiển.';

  @override
  String get tailnetSignInTitle => 'Đăng nhập Tailscale';

  @override
  String get tailnetSignInDesc =>
      'Sẽ tự động kết nối sau khi bạn hoàn tất đăng nhập trên trình duyệt.';

  @override
  String get tailnetApprovalTitle => 'Đang chờ quản trị viên phê duyệt';

  @override
  String get tailnetApprovalDesc =>
      'Bạn đã đăng nhập. Sẽ tự động kết nối khi quản trị viên phê duyệt thiết bị này.';

  @override
  String get tailnetFailedTitle => 'Không thể kết nối Tailscale';

  @override
  String get manage => 'Quản lý';

  @override
  String get notSignedIn => 'Chưa đăng nhập';

  @override
  String thisDeviceAddress(Object address) {
    return 'Thiết bị này $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return 'Nút thoát: $name';
  }

  @override
  String get updateRequiredTitle => 'Yêu cầu cập nhật';

  @override
  String get updateRequiredDesc =>
      'Phiên bản này không còn được hỗ trợ. Vui lòng cập nhật FlClash để tiếp tục.';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · Phát hiện rủi ro bảo mật';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return 'Điểm an toàn $score/100 ($count nguy cơ nghiêm trọng). Bấm để kiểm tra & bảo vệ.';
  }

  @override
  String get securityAuditTitle => 'Kiểm tra an toàn gói VPN';

  @override
  String get securityAuditSubtitle =>
      'Quét phát hiện MITM, giả mạo DNS/hosts, rò dữ liệu & node không mã hóa';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — Chạm để xem chi tiết & bảo vệ';
  }

  @override
  String get securityLevelSafe => 'An toàn';

  @override
  String get securityLevelCaution => 'Cần lưu ý';

  @override
  String get securityLevelDanger => 'Nguy hiểm';

  @override
  String get securityLevelTrusted => 'Đã tin cậy';

  @override
  String get securityRescan => 'Quét lại gói';

  @override
  String get securityScannedCounts => 'Đã kiểm tra';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies máy chủ · $rules quy tắc';
  }

  @override
  String get securityAutoHarden => 'Bảo vệ & Khắc phục ngay';

  @override
  String get securityAutoHardenDesc =>
      'Khóa LAN/cổng điều khiển, ép DNS DoH mã hóa và bật khiên riêng tư';

  @override
  String get securityAutoHardenApplied =>
      'Đã áp dụng lớp bảo vệ & khắc phục an toàn cho cấu hình hiện tại';

  @override
  String get securityTrustProfile => 'Tin cậy gói này & không nhắc lại';

  @override
  String get securityTrustProfileDesc =>
      'Tắt cảnh báo lặp lại cho gói này (vẫn tự báo động nếu phát hiện nghe lén MITM hoặc giả mạo ngân hàng)';

  @override
  String get securityTrustedProfileTitle =>
      'Đã tin cậy gói này (Đang tắt nhắc lại)';

  @override
  String get securityTrustedProfileDesc =>
      'Bấm để bật lại cảnh báo bảo mật mặc định cho gói này';

  @override
  String get securityTrustApplied =>
      'Đã đánh dấu tin cậy và tắt cảnh báo lặp lại cho gói này';

  @override
  String get securityUntrustApplied =>
      'Đã bật lại cảnh báo bảo mật mặc định cho gói này';

  @override
  String get securityFindingsTitle => 'Chi tiết phân tích bảo mật';

  @override
  String get securityNoRisksTitle => 'Không phát hiện hành vi nguy hiểm';

  @override
  String get securityNoRisksDesc =>
      'Không thấy dấu hiệu nghe lén MITM, sửa file hosts, mở cổng điều khiển hay lộ lưu lượng thô.';

  @override
  String get securityFindingMitmTitle => 'Bật giải mã lưu lượng HTTPS (MITM)';

  @override
  String get securityFindingMitmDesc =>
      'Gói cấu hình bật giải mã TLS hoặc bắt gói tin, có nguy cơ đọc trộm mật khẩu và cookie.';

  @override
  String get securityFindingControllerTitle =>
      'Cổng điều khiển bị mở ra ngoài không an toàn';

  @override
  String get securityFindingControllerDesc =>
      'API điều khiển không khóa 127.0.0.1 hoặc thiếu secret, cho phép máy khác can thiệp.';

  @override
  String get securityFindingHostsTitle =>
      'Giả mạo tên miền ngân hàng / tài khoản trong Hosts';

  @override
  String get securityFindingHostsDesc =>
      'Gói tự gán IP lạ cho tên miền ngân hàng/ví điện tử/tài khoản, nguy cơ giả mạo trang đăng nhập.';

  @override
  String get securityFindingPlaintextTitle =>
      'Có máy chủ không mã hóa hoặc mã hóa yếu';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '$count máy chủ truyền dữ liệu không bật TLS hoặc dùng mã hóa yếu dễ bị nghe lén.';
  }

  @override
  String get securityFindingSkipVerifyTitle =>
      'Tắt xác minh chứng chỉ TLS (skip-cert-verify)';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count máy chủ bỏ qua kiểm tra chứng chỉ SSL, dễ bị giả mạo máy chủ trung gian.';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      'Máy chủ đường hầm 4G / SNI (cổng 80 WS hoặc SNI tùy chỉnh)';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count máy chủ dùng cấu hình đường hầm 4G/SNI. Nên ưu tiên chọn máy chủ cổng 443 TLS khi dùng tác vụ nhạy cảm.';
  }

  @override
  String get securityFindingHttpSubTitle =>
      'Link đăng ký dùng HTTP không mã hóa';

  @override
  String get securityFindingHttpSubDesc =>
      'Link gói tải cấu hình qua HTTP thường, dễ bị bên trung gian xem hoặc sửa gói tải về.';

  @override
  String get securityFindingHttpProviderTitle =>
      'Nguồn quy tắc/proxy phụ dùng HTTP không mã hóa';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count nguồn dữ liệu ngoài tải qua HTTP không mã hóa.';
  }

  @override
  String get securityFindingAllowLanTitle =>
      'Gói tự bật chia sẻ cổng qua mạng LAN';

  @override
  String get securityFindingAllowLanDesc =>
      'Cấu hình mở cổng proxy cho máy khác chung Wi-Fi truy cập vào được.';

  @override
  String get securityFindingLanRouteTitle =>
      'Lưu lượng mạng nội bộ (LAN) bị đẩy qua máy chủ VPN';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '$count quy tắc ép truy cập IP nội bộ/router đi qua máy chủ ngoài thay vì DIRECT.';
  }

  @override
  String get securityFindingPlainDnsTitle =>
      'Dùng máy chủ DNS tùy chỉnh không mã hóa';

  @override
  String get securityFindingPlainDnsDesc =>
      'DNS không dùng DoH/DoT mã hóa, tên miền truy cập có thể bị theo dõi.';

  @override
  String get securityFindingUnscannedTitle =>
      'Không thể quét đầy đủ gói cấu hình';

  @override
  String get securityFindingUnscannedDesc =>
      'Tệp YAML bị lỗi cú pháp hoặc vượt giới hạn quét ngoại tuyến 4 MB; hãy kiểm tra thủ công trước khi tin cậy.';

  @override
  String get smartHubTitle => 'Trung tâm thông minh';

  @override
  String get smartHubSubtitle =>
      'Điểm ổn định, tự sửa mạng 1 chạm, giám sát thiết bị & chế độ nhanh';

  @override
  String get smartPresetsSection => 'Chế độ nhanh & Bảo vệ';

  @override
  String get smartDiagnosticsSection => 'Chẩn đoán & Sửa lỗi';

  @override
  String get smartAccountSection => 'Gói cước & Tài khoản';

  @override
  String get optimize4gPreset =>
      'Chế độ 0đ / 4G Mượt (Global · TUN · MTU 1400)';

  @override
  String get optimize4gPresetDesc =>
      'Chặn QUIC UDP 443/853 rơi mượt về TCP, chế độ Toàn cục, MTU 1400, tắt IPv6 & H3 · Khởi động lại VPN';

  @override
  String get optimize4gAppliedTip => 'Đã bật chế độ 0đ / 4G Mượt';

  @override
  String get speedBoostPreset => 'Tăng tốc mạng tối đa';

  @override
  String get speedBoostPresetDesc =>
      'Tối ưu MTU 1400 (di động) / 9000 (máy tính), keep-alive 15s, DNS nhanh và cửa sổ băng thông rộng (an toàn 1 thiết bị)';

  @override
  String get speedBoostAppliedTip => 'Đã bật Tăng tốc mạng tối đa';

  @override
  String get adBlockShieldTitle => 'Lá chắn quảng cáo & theo dõi';

  @override
  String get adBlockShieldDesc =>
      'Chặn tên miền quảng cáo và theo dõi bằng quy tắc an toàn';

  @override
  String get adBlockShieldAppliedTip => 'Đã bật Lá chắn quảng cáo & theo dõi';

  @override
  String get adBlockShieldDisabledTip => 'Đã tắt Lá chắn quảng cáo & theo dõi';

  @override
  String get smartFailoverTitle => 'Chuyển nút dự phòng thông minh';

  @override
  String get smartFailoverDesc =>
      'Phát hiện thụ động khi nghẽn lưu lượng và chuyển sang nút dự phòng nhanh nhất';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return 'Lần chuyển gần nhất: $from -> $to';
  }

  @override
  String get privacyScreenShield => 'Lá chắn chống chụp màn hình';

  @override
  String get privacyScreenShieldDesc =>
      'Ẩn nội dung ứng dụng khi chụp màn hình và trong đa nhiệm';

  @override
  String get customSniSection => 'Ghi đè SNI tùy chỉnh';

  @override
  String get customSniHostLabel => 'Tên miền SNI';

  @override
  String get customSniApply => 'Áp dụng ghi đè SNI';

  @override
  String get customSniClear => 'Xóa ghi đè SNI';

  @override
  String customSniAppliedTip(Object host) {
    return 'Đã đặt SNI tùy chỉnh thành $host';
  }

  @override
  String get customSniClearedTip => 'Đã xóa ghi đè SNI tùy chỉnh';

  @override
  String get customSniInvalidTip =>
      'Nhập tên miền hợp lệ (không chấp nhận địa chỉ IP)';

  @override
  String get customSniOversizedWarning =>
      'Hồ sơ vượt quá 4 MB; đã bỏ qua ghi đè SNI để đảm bảo an toàn.';

  @override
  String get speedtestTitle => 'Đo tốc độ tải thực (Speedtest)';

  @override
  String get speedtestSubtitle =>
      'Tải thử 1 MB qua 5 node ping thấp nhất để đo Mbps thật và chuyển 1 chạm';

  @override
  String get speedtestRun => 'Đo Top 5 Node';

  @override
  String get speedtestRunning => 'Đang đo tốc độ kết nối hiện tại...';

  @override
  String get speedtestVpnRequired => 'Hãy bật VPN trước khi đo tốc độ tải thực';

  @override
  String get speedtestThroughputLabel => 'Tốc độ tải xuống';

  @override
  String get speedtestTtfbLabel => 'Phản hồi đầu tiên (TTFB)';

  @override
  String get speedtestTransferredLabel => 'Dữ liệu đã tải';

  @override
  String get speedtestEndpointLabel => 'Máy chủ kiểm tra';

  @override
  String get speedtestFailedLabel => 'Lỗi đo';

  @override
  String get speedtestActiveNote =>
      'Đo băng thông qua kết nối hiện tại mà không thay đổi nút bạn đang chọn. Đo nhiều nút chạy nền sẽ được bổ sung ở phiên bản tiếp theo.';

  @override
  String get leakCheckTitle => 'Kiểm tra rò rỉ DNS & IP';

  @override
  String get leakCheckDesc =>
      'So sánh IP đường hầm và IP trực tiếp, mã hóa DNS và cách ly IPv6';

  @override
  String get leakCheckProtected => 'Đã bảo vệ (Đường hầm đang bật)';

  @override
  String get leakCheckExposed => 'Chưa cách ly / Đi thẳng';

  @override
  String get leakCheckTunnelIp => 'IP thoát đường hầm';

  @override
  String get leakCheckDirectIp => 'IP trực tiếp nhà mạng';

  @override
  String get leakCheckDnsStatus => 'DNS mã hóa / Fake-IP';

  @override
  String get leakCheckDnsSafe => 'Đang bật (An toàn)';

  @override
  String get leakCheckDnsWarn => 'Chưa mã hóa hoặc đang tắt';

  @override
  String get leakCheckIpv6Safe => 'Không phát hiện rò rỉ IPv6';

  @override
  String get leakCheckIpv6Warn => 'IPv6 trùng với kết nối trực tiếp';

  @override
  String get leakCheckWebRtcNote =>
      'Hãy bật quyền riêng tư IP WebRTC trên trình duyệt cùng với DNS mã hóa để tránh lộ giao diện cục bộ.';

  @override
  String get dataPlanTitle => 'Gói cước & Dung lượng';

  @override
  String get dataPlanSubtitle =>
      'Theo dõi dung lượng gói, đếm ngược hết hạn và cảnh báo';

  @override
  String get dataPlanNoSubscription =>
      'Hồ sơ hiện tại chưa có thông tin dung lượng gói cước';

  @override
  String get dataPlanRemainingLabel => 'Dung lượng còn lại';

  @override
  String get dataPlanCountdownLabel => 'Thời gian còn lại';

  @override
  String get dataPlanDailyBudgetLabel => 'Định mức mỗi ngày';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / ngày';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return 'Còn $days ngày';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return 'Còn $hours giờ';
  }

  @override
  String get dataPlanExpired => 'Đã hết hạn';

  @override
  String get expiryAlertsToggle => 'Cảnh báo hết hạn & dung lượng';

  @override
  String get expiryAlertsToggleDesc =>
      'Thông báo trước khi gói sắp hết hạn hoặc sắp hết dung lượng';

  @override
  String get dataPlanOpenUsage => 'Xem thống kê lưu lượng chi tiết';

  @override
  String get dataPlanOpenUsageDesc =>
      'Xem thống kê lưu lượng theo ứng dụng, tên miền và máy chủ';

  @override
  String get portalAccountTitle => 'Đồng bộ tài khoản cổng dịch vụ';

  @override
  String get portalAccountSubtitle =>
      'Đăng nhập để đồng bộ dung lượng, số thiết bị và phiên hoạt động';

  @override
  String get portalAccountSync => 'Liên kết tài khoản cổng';

  @override
  String get portalConnectSubtitle =>
      'Liên kết bảng điều khiển để cập nhật thông tin gói cước';

  @override
  String portalConnectedAs(Object email) {
    return 'Đã kết nối với $email';
  }

  @override
  String get portalOriginLabel => 'Địa chỉ cổng (URL)';

  @override
  String get portalEmailLabel => 'Email';

  @override
  String get portalPasswordLabel => 'Mật khẩu';

  @override
  String get portalRememberLogin => 'Ghi nhớ URL & Email';

  @override
  String get portalRememberLoginDesc =>
      'Chỉ lưu địa chỉ cổng và email (không bao giờ lưu mật khẩu)';

  @override
  String get portalSecurityFooter =>
      'Mật khẩu chỉ dùng để đăng nhập và không bao giờ lưu xuống thiết bị. Chỉ mã phiên làm việc được lưu cục bộ.';

  @override
  String get portalSignInSync => 'Đăng nhập & Đồng bộ';

  @override
  String get portalSigningIn => 'Đang đăng nhập...';

  @override
  String get portalRefreshSync => 'Làm mới gói & phiên';

  @override
  String get portalDisconnect => 'Ngắt kết nối tài khoản cổng';

  @override
  String get portalConnectedTip => 'Đã kết nối và đồng bộ tài khoản cổng';

  @override
  String get portalDisconnectedTip =>
      'Đã ngắt kết nối tài khoản và xóa thông tin đã lưu';

  @override
  String get portalSessionExpired =>
      'Phiên đăng nhập cổng đã hết hạn; vui lòng đăng nhập lại';

  @override
  String get portalInvalidUrl =>
      'Nhập địa chỉ cổng http:// hoặc https:// hợp lệ';

  @override
  String get portalInvalidEmail => 'Nhập địa chỉ email hợp lệ';

  @override
  String get portalNoUrlReturned =>
      'Đã đăng nhập nhưng cổng không trả về liên kết gói cước';

  @override
  String get portalPlanName => 'Gói dịch vụ';

  @override
  String get portalDevicesLabel => 'Thiết bị';

  @override
  String get portalResetDayLabel => 'Ngày đặt lại dung lượng';

  @override
  String portalResetDayValue(Object day) {
    return 'Ngày $day hàng tháng';
  }

  @override
  String get portalCopySubLink => 'Sao chép liên kết đăng ký';

  @override
  String portalActiveSessionsTitle(Object count) {
    return 'Phiên đang hoạt động ($count)';
  }

  @override
  String get portalNoActiveSessions =>
      'Cổng này không cung cấp thông tin phiên đang hoạt động';

  @override
  String get portalQuickActions => 'Lối tắt cổng dịch vụ';

  @override
  String get portalOpenPlans => 'Gói cước & Gia hạn';

  @override
  String get portalOpenOrders => 'Đơn hàng';

  @override
  String get portalOpenInvite => 'Giới thiệu';

  @override
  String get portalOpenTickets => 'Yêu cầu hỗ trợ';

  @override
  String get bankPrivacyTitle => 'Ẩn Gỡ lỗi & Dùng Bank';

  @override
  String get bankPrivacySubtitle =>
      'Ẩn nhanh Gỡ lỗi USB & Không dây 1 chạm để mở Bank (không cần bật VPN)';

  @override
  String get bankPrivacyStatusSafe => 'An toàn · Đã ẩn gỡ lỗi';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return 'Đang bật ($count mục)';
  }

  @override
  String get bankPrivacyPermissionLabel => 'Quyền hệ thống';

  @override
  String get bankPrivacyPermissionGranted => 'Đã cấp quyền';

  @override
  String get bankPrivacyPermissionMissing => 'Cần cấp quyền 1 lần';

  @override
  String get bankPrivacyToggleTitle => 'Ẩn gỡ lỗi cho ngân hàng';

  @override
  String get bankPrivacyToggleDescOn =>
      'Đang ẩn gỡ lỗi; tắt đi khi xong giao dịch để khôi phục';

  @override
  String get bankPrivacyToggleDescOff =>
      'Tạm tắt gỡ lỗi USB và không dây trước khi vào app ngân hàng';

  @override
  String get bankPrivacySetupSection => 'Cấp quyền một lần';

  @override
  String get bankPrivacySetupDesc =>
      'Chạy lệnh này 1 lần từ máy tính (ADB) hoặc shell được cấp quyền để bật/tắt tự động Tùy chọn nhà phát triển:';

  @override
  String get bankPrivacyCopyAdbCommand => 'Sao chép lệnh ADB';

  @override
  String get bankPrivacyCopyShellCommand => 'Sao chép lệnh shell';

  @override
  String get bankPrivacyRecheckPermission => 'Kiểm tra lại quyền';

  @override
  String get bankPrivacyFlagsSection => 'Chi tiết từng mục trên máy';

  @override
  String get bankPrivacyFlagUsb => 'Gỡ lỗi USB';

  @override
  String get bankPrivacyFlagWifi => 'Gỡ lỗi không dây';

  @override
  String get bankPrivacyFlagDev => 'Tùy chọn nhà phát triển';

  @override
  String get bankPrivacyFlagOn => 'Đang bật';

  @override
  String get bankPrivacyFlagHidden => 'Đã ẩn';

  @override
  String get bankPrivacyOpenDevSettings => 'Mở Tùy chọn nhà phát triển của máy';

  @override
  String get tetherHubTitle => 'Phát mạng & Chia sẻ VPN';

  @override
  String get tetherHubSubtitle =>
      'Phát mạng VPN qua Gỡ lỗi không dây (không cần Shizuku) hoặc Shizuku';

  @override
  String get tetherRefreshIp => 'Làm mới IP LAN';

  @override
  String get tetherStatusReady => 'Sẵn sàng cho thiết bị LAN';

  @override
  String get tetherStatusLanOff => 'Chưa bật Cho phép LAN';

  @override
  String get tetherStatusNoIp => 'Không tìm thấy IPv4 LAN';

  @override
  String get tetherAllowLanDesc =>
      'Chấp nhận kết nối proxy HTTP và SOCKS5 từ các thiết bị cùng mạng nội bộ';

  @override
  String get tetherAllowLanEnabledTip => 'Đã bật chia sẻ proxy LAN';

  @override
  String get tetherAllowLanDisabledTip => 'Đã tắt chia sẻ proxy LAN';

  @override
  String get tetherAllowLanApplyErrorTitle => 'Không thể áp dụng Cho phép LAN';

  @override
  String get tetherAllowLanApplyError =>
      'Không thể áp dụng cấu hình vào lõi. Đã khôi phục cài đặt trước đó.';

  @override
  String get tetherEndpointSection => 'Địa chỉ Proxy LAN';

  @override
  String get tetherInterfaceIpLabel => 'IP giao diện LAN';

  @override
  String get tetherHostIpLabel => 'IP máy chủ';

  @override
  String get tetherPortLabel => 'Cổng';

  @override
  String get tetherProxyUrlLabel => 'URL proxy HTTP';

  @override
  String get tetherNoLanAddressTitle => 'Không phát hiện địa chỉ IPv4 LAN';

  @override
  String get tetherNoLanAddressDesc =>
      'Hãy kết nối Wi-Fi, Ethernet hoặc bật điểm phát sóng trên thiết bị rồi chạm Làm mới.';

  @override
  String get tetherShowQrButton => 'Hiện mã QR';

  @override
  String get tetherCopyEndpoint => 'Sao chép địa chỉ';

  @override
  String get tetherRoadmapSection => 'Lộ trình Giai đoạn 2';

  @override
  String get tetherPhase2InfoTitle =>
      'Điểm phát sóng TUN không cần proxy sẽ có ở Giai đoạn 2';

  @override
  String get tetherPhase2InfoDesc =>
      'Chia sẻ proxy HTTP và SOCKS5 qua LAN hoạt động ngay trên mọi thiết bị. Chia sẻ điểm phát sóng TUN trong suốt không cần proxy dự kiến ra mắt ở Giai đoạn 2 cùng lõi Rust tùy chỉnh.';

  @override
  String get tetherQrTitle => 'Mã QR Proxy LAN';

  @override
  String get tetherQrScanHint =>
      'Quét hoặc sao chép địa chỉ proxy này trên thiết bị khác cùng mạng';

  @override
  String get tetherGuideSection => 'Cài đặt thiết bị khách';

  @override
  String get tetherGuideMobileTitle => 'iOS & Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Cài đặt Wi-Fi -> Proxy thủ công -> Máy chủ $host, Cổng $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows & macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return 'Cài đặt Proxy mạng -> Thủ công HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote =>
      'Cả hai thiết bị cần kết nối cùng mạng Wi-Fi, LAN hoặc điểm phát sóng và đã bật Cho phép LAN.';

  @override
  String get quickControlCenter => 'Trung tâm điều khiển nhanh';

  @override
  String get dailyTraffic => 'Thống kê lưu lượng ngày';

  @override
  String get dailyTrafficDesc =>
      'Theo dõi dung lượng tải lên/tải xuống hằng ngày và lưu cục bộ tối đa 400 ngày';

  @override
  String get dailyTrafficToday => 'Hôm nay';

  @override
  String get dailyTraffic7Days => '7 ngày';

  @override
  String get dailyTraffic30Days => '30 ngày';

  @override
  String get dailyTrafficRange7d => '7 ngày';

  @override
  String get dailyTrafficRange14d => '14 ngày';

  @override
  String get dailyTrafficRange30d => '30 ngày';

  @override
  String get dailyTrafficChartTitle => 'Biểu đồ dung lượng theo ngày';

  @override
  String get dailyTrafficEmptyChart =>
      'Chưa có dữ liệu dung lượng trong khoảng ngày này';

  @override
  String dailyTrafficChartSemantics(int count, String peak) {
    return 'Biểu đồ lưu lượng $count ngày gần nhất, cao nhất $peak';
  }

  @override
  String get dailyTrafficPeriodTotal => 'Tổng chu kỳ';

  @override
  String get dailyTrafficDailyAvg => 'Trung bình / ngày';

  @override
  String get dailyTrafficPeakDay => 'Ngày cao điểm';

  @override
  String get dailyTrafficMonthlyForecast => 'Dự báo 30 ngày';

  @override
  String get dailyTrafficRecord => 'Lưu thống kê theo ngày (400 ngày)';

  @override
  String get dailyTrafficRecordDesc =>
      'Lưu tổng dung lượng mỗi ngày để hiển thị trên thẻ Bảng điều khiển';

  @override
  String get dailyTrafficClearHistory => 'Xóa lịch sử lưu lượng';

  @override
  String get clearDailyTraffic => 'Xóa lịch sử dung lượng';

  @override
  String get clearDailyTrafficConfirm =>
      'Xóa toàn bộ dữ liệu thống kê lưu lượng 400 ngày đã lưu?';

  @override
  String get dailyTrafficClearedTip => 'Đã xóa lịch sử dung lượng hàng ngày';

  @override
  String get quotaExhaustedHint => 'Gói đã hết dung lượng hoặc hết hạn';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '$avg/ngày · Đủ dùng đến hết hạn';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '$avg/ngày · Còn ~$days ngày';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return 'TB $avg/ngày';
  }

  @override
  String get appTrafficTitle => 'Mức dùng mạng theo ứng dụng';

  @override
  String get appTrafficSubtitle =>
      'Xem từng ứng dụng đã dùng bao nhiêu dung lượng & tốc độ đang chạy trực tiếp';

  @override
  String get appTrafficRefresh => 'Làm mới';

  @override
  String get appTrafficReset => 'Đặt lại bộ đếm phiên';

  @override
  String get appTrafficResetDone =>
      'Đã đặt lại bộ đếm dung lượng ứng dụng trong phiên này';

  @override
  String get appTrafficSystemTraffic => 'Hệ thống / Khác';

  @override
  String appTrafficActiveApps(Object count) {
    return '$count ứng dụng đang chạy';
  }

  @override
  String get appTrafficSortSpeed => 'Đang chạy nhanh';

  @override
  String get appTrafficSortTotal => 'Tổng dung lượng';

  @override
  String get appTrafficListTitle => 'Chi tiết từng ứng dụng';

  @override
  String get appTrafficEmptyTitle => 'Chưa có dữ liệu ứng dụng';

  @override
  String get appTrafficEmptyDesc =>
      'Hãy bật VPN và sử dụng mạng để xem tốc độ và dung lượng trực tiếp của từng ứng dụng.';

  @override
  String get appTrafficIdle => 'Đang nghỉ';

  @override
  String appTrafficConns(Object count) {
    return '$count luồng';
  }

  @override
  String get dashboardCarrierBankTitle => 'SIM 4G & Ẩn Gỡ lỗi Bank';

  @override
  String get dashboardCarrierBankDesc =>
      'Theo dõi gói nền SIM và gạt 1 chạm ẩn Gỡ lỗi mở app Ngân hàng';

  @override
  String get dashboardCarrierBankToggleTitle => 'Ẩn Gỡ lỗi (Bank)';

  @override
  String get wallpaperSectionTitle => 'Ảnh nền ứng dụng tùy chỉnh';

  @override
  String get wallpaperPickImage => 'Chọn ảnh nền từ máy';

  @override
  String get wallpaperClearImage => 'Gỡ ảnh nền về mặc định';

  @override
  String get wallpaperQualityTitle => 'Độ nét ảnh nền';

  @override
  String get wallpaperQualityStandard => 'Tiêu chuẩn HD (1440p)';

  @override
  String get wallpaperQuality2k => 'Siêu nét 2K (2880p)';

  @override
  String get wallpaperQuality8k => 'Siêu nét 8K (7680p)';

  @override
  String get wallpaperScrimTitle => 'Độ mờ nền đọc chữ';

  @override
  String get warpBackupTitle => 'Tạo gói Cloudflare WARP Free dự phòng';

  @override
  String get warpBackupGenerating => 'Đang đăng ký khóa Cloudflare WARP…';

  @override
  String get warpBackupDesc =>
      'Tạo hồ sơ WireGuard chính chủ Cloudflare 1 chạm — miễn phí, bảo mật 100/100, cứu nguy khi đứt gói sub';

  @override
  String warpProfileCreatedTip(String ip) {
    return 'Đã tạo hồ sơ Cloudflare WARP Free ($ip)';
  }

  @override
  String warpProfileFailedTip(String error) {
    return 'Không tạo được hồ sơ WARP: $error';
  }

  @override
  String get updateVerifying => 'Đang xác minh bản cập nhật';

  @override
  String get updateVerifyingDesc => 'Đang kiểm tra chữ ký bảo mật SHA-256...';

  @override
  String get updateInstalling => 'Đang cài đặt bản cập nhật';

  @override
  String get updateInstallingDesc =>
      'Chọn Cập nhật trên hộp thoại hệ thống để hoàn tất. Tệp APK sẽ tự động xóa sau khi cài xong.';

  @override
  String get updateReadyAutoCleanDesc =>
      'Đã xác minh an toàn. Tệp APK sẽ tự động xóa sau khi cập nhật xong.';

  @override
  String get updateDeleteFile => 'Xóa tệp APK';

  @override
  String get updateInstallNow => 'Cài đặt ngay';

  @override
  String get adbNotPairedStatus => 'Chưa ghép nối';

  @override
  String get adbPairCodeLabel => 'Mã ghép nối 6 số';

  @override
  String get adbPairHostLabel => 'IP / Host (tùy chọn)';

  @override
  String get adbPairInvalidCode => 'Vui lòng nhập đủ 6 chữ số mã ghép nối';

  @override
  String get adbPairManualToggle => 'Nhập mã thủ công (Dự phòng)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return 'Đã tìm thấy $host:$port — kéo thanh thông báo để nhập mã 6 số';
  }

  @override
  String get adbPairNotificationShown =>
      'Đang tự dò trên thanh thông báo — hãy mở Gỡ lỗi không dây → chọn Ghép nối thiết bị bằng mã ghép nối';

  @override
  String get adbPairOpenSettings => 'Mở Cài đặt Gỡ lỗi không dây';

  @override
  String get adbPairPortLabel => 'Cổng ghép nối (tùy chọn)';

  @override
  String get adbPairShowNotification => 'Bật thông báo tự dò mã 6 số';

  @override
  String get adbPairSubmit => 'Ghép nối ngay';

  @override
  String get adbPairSubtitle =>
      'Ghép nối 1 lần trên Android 11+ để tự phát Wi-Fi VPN ngay trên máy không cần cài Shizuku';

  @override
  String get adbPairTitle => 'Gỡ lỗi không dây (Không cần Shizuku)';

  @override
  String get adbPairedStatus => 'Đã ghép nối';

  @override
  String get autoSortAfterDelayTest => 'Tự sắp xếp theo ping nhanh nhất';

  @override
  String get autoSortAfterDelayTestDesc =>
      'Tự động xếp máy chủ ping thấp lên đầu sau mỗi lần đo độ trễ';

  @override
  String get autoStartOnBoot => 'Tự chạy khi bật máy';

  @override
  String get autoStartOnBootDesc =>
      'Khởi động lại VPN tự động sau khi thiết bị khởi động xong';

  @override
  String get autoTestAfterSubUpdate =>
      'Tự đo ping máy chủ sau khi cập nhật gói';

  @override
  String get autoTestAfterSubUpdateDesc =>
      'Chờ 2 giây sau khi làm mới gói rồi tự đo độ trễ toàn bộ máy chủ nếu đang bật VPN';

  @override
  String get autoVpnOffWifi => 'Tự tắt VPN khi có Wi-Fi';

  @override
  String get autoVpnOffWifiDesc =>
      'Tự động ngắt VPN khi thiết bị kết nối vào Wi-Fi';

  @override
  String get autoVpnOnCellular => 'Tự bật VPN khi dùng 4G/5G';

  @override
  String get autoVpnOnCellularDesc =>
      'Tự động kết nối VPN khi chuyển sang dữ liệu di động';

  @override
  String get autoVpnOnUntrustedWifi =>
      'Tự bật VPN khi vào Wi-Fi lạ / công cộng';

  @override
  String get autoVpnOnUntrustedWifiDesc =>
      'Tự động kích hoạt VPN ngay khi kết nối Wi-Fi ngoài danh sách tin cậy';

  @override
  String get autoVpnSectionDesc =>
      'Theo dõi mạng qua ConnectivityManager mà không cần quyền Vị trí. Bật/tắt thủ công sẽ tạm hoãn tự động trong 45 giây.';

  @override
  String get autoVpnSectionTitle => 'Tự động VPN & Khởi động';

  @override
  String get autoVpnTrustedWifiOnly => 'Chỉ tự tắt VPN khi nối Wi-Fi tin cậy';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      'Giữ VPN khi dùng Wi-Fi công cộng; chỉ tự tắt nếu khớp danh sách SSID tin cậy bên dưới';

  @override
  String get automationSectionTitle => 'Tự động hóa & Mặc định thông minh';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      'Cần ghép nối Gỡ lỗi không dây 1 lần (hoặc mở Shizuku/Root) — ấn để thiết lập';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      'Ấn 1 chạm để cấp quyền cho FlClash — từ sau bật/tắt không cần VPN hay ADB nữa';

  @override
  String get bankPrivacyGrantAutoTitle =>
      'Cấp quyền tự động 1 lần (Dùng mãi mãi)';

  @override
  String get batteryUnrestrictedDesc =>
      'Ngăn hệ thống tự tắt VPN và Điểm phát Wi-Fi khi khóa màn hình lâu';

  @override
  String get batteryUnrestrictedTitle =>
      'Giữ chạy ngầm không bị ngắt (Tắt giới hạn pin)';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return 'Đã áp dụng SNI 0đ $host vào Profile (giữ nguyên node Reality).';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return 'Áp dụng SNI \"$host\" vào Profile';
  }

  @override
  String get carrierCustomHostDnsRow => 'Phân giải DNS 4G';

  @override
  String get carrierCustomHostHttpRow => 'Cổng HTTP 80';

  @override
  String get carrierCustomHostInvalid =>
      'Nhập tên miền hợp lệ (vd: m.tiktok.com)';

  @override
  String get carrierCustomHostLabel => 'Tên miền / SNI';

  @override
  String get carrierCustomHostNoCellular =>
      'Chưa có sóng dữ liệu di động 4G/5G. Hãy bật Dữ liệu di động.';

  @override
  String get carrierCustomHostRun => 'Bắn thử qua SIM 4G gốc';

  @override
  String get carrierCustomHostRunning => 'Đang thử qua 4G gốc...';

  @override
  String get carrierCustomHostSection => 'Thử nhanh Host / SNI 0đ qua 4G gốc';

  @override
  String get carrierCustomHostTlsRow => 'Bắt tay TLS cổng 443';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => 'Gói dữ liệu nhà mạng';

  @override
  String get carrierPlanLienQuan => 'Liên Quân (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => 'Máy chủ mạng thường';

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
  String get carrierProbeAutoMatch => 'Tự chọn máy chủ khớp gói nền';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return 'Đã chọn máy chủ khớp nền: $node';
  }

  @override
  String get carrierProbeBlocked => 'Chặn';

  @override
  String get carrierProbeCarrierLabel => 'Nhà mạng SIM';

  @override
  String get carrierProbeNoMatchingNode =>
      'Không tìm thấy máy chủ khớp gói nền trong hồ sơ hiện tại';

  @override
  String get carrierProbeNodesSection => 'Phân loại máy chủ theo gói nền';

  @override
  String carrierProbeReachableMs(Object ms) {
    return 'Thông · ${ms}ms';
  }

  @override
  String get carrierProbeRun => 'Quét gói nền SIM trên 4G ngay';

  @override
  String get carrierProbeRunning => 'Đang dò gói nền trực tiếp qua 4G...';

  @override
  String get carrierProbeStatusAllBlocked =>
      'Chưa phát hiện gói nền mở trên cả cổng 443 lẫn cổng 80';

  @override
  String get carrierProbeStatusGeneralData =>
      'SIM đang còn data tốc độ cao (mọi cổng đều thông)';

  @override
  String get carrierProbeStatusNoCellular =>
      'Chưa bật dữ liệu di động 4G/5G — hãy bật 4G để quét';

  @override
  String get carrierProbeStatusPlanHosts =>
      'Đã phát hiện máy chủ dịch vụ gói cước khả dụng trên 4G/5G';

  @override
  String get carrierProbeSubtitle =>
      'Tự dò SIM 4G đang có gói nền nào (Liên Quân, TikTok, YouTube, TV360…) và chọn đúng máy chủ';

  @override
  String get carrierProbeTitle => 'Dò gói nền SIM & Chọn máy chủ';

  @override
  String get delayTestConcurrency => 'Số luồng quét ping';

  @override
  String delayTestConcurrencySlots(int count) {
    return '$count node cùng lúc';
  }

  @override
  String get hideTimeoutProxiesDesc =>
      'Ẩn các máy chủ không phản hồi để danh sách gọn gàng hơn';

  @override
  String get homeWidgetAddDesc =>
      'Xem tốc độ, bật/tắt 1 chạm, thiết bị, hạn dùng & khiên bảo mật ngay ngoài màn hình';

  @override
  String get homeWidgetAddTitle => 'Thêm Widget màn hình chính';

  @override
  String get homeWidgetPinFallback =>
      'Nhấn giữ màn hình chính → chọn Tiện ích (Widgets) → kéo FlClash ra màn hình';

  @override
  String get homeWidgetPinRequested =>
      'Hãy xác nhận thêm widget FlClash trên màn hình chính của bạn';

  @override
  String hotspotCopiedTip(Object address) {
    return 'Đã sao chép địa chỉ proxy: $address';
  }

  @override
  String get hotspotLanProxy => 'Chia sẻ Proxy cho điểm phát Wi-Fi (LAN)';

  @override
  String get hotspotLanProxyDesc =>
      'Mở cổng proxy nội bộ để máy kết nối Hotspot nhập IP:Port (không cần Root)';

  @override
  String get hotspotProxyAddress => 'Địa chỉ Proxy Hotspot (chạm để sao chép)';

  @override
  String get hotspotRootEnabledTip =>
      'Đã bật chia sẻ Hotspot xuyên suốt (Root)';

  @override
  String get hotspotRootFailed =>
      'Không thể bật chia sẻ Root. Hãy đảm bảo VPN TUN đang chạy, Điểm phát sóng Wi-Fi bật được và đã cấp quyền su.';

  @override
  String get hotspotRootShare => 'Chia sẻ xuyên suốt qua TUN (Root)';

  @override
  String get hotspotRootShareDesc =>
      'Định tuyến toàn bộ lưu lượng Hotspot qua TUN bằng iptables và quyền su';

  @override
  String get hotspotSectionDesc =>
      'Chế độ không Root chia sẻ qua Proxy LAN cho máy bắt Wi-Fi. Chế độ Root chia sẻ tự động toàn bộ kết nối qua TUN.';

  @override
  String get hotspotSectionTitle => 'Chia sẻ VPN qua Hotspot';

  @override
  String get mtuPreset4gVn => '1400 · 4G/5G VN (Khuyên dùng)';

  @override
  String get mtuPresetCustom => 'Tùy chỉnh số...';

  @override
  String get mtuPresetIpv6Min => '1280 · Tối thiểu IPv6 (tương thích cao)';

  @override
  String get mtuPresetJumbo => '9000 · Mặc định Jumbo';

  @override
  String get mtuPresetStandard => '1500 · Chuẩn Wi-Fi / LAN';

  @override
  String get networkAutoSwitchDesc =>
      'Khi chuyển sang 4G tự chọn máy chủ khớp gói cước nhanh nhất; về Wi-Fi tự khôi phục máy chủ thường';

  @override
  String get networkAutoSwitchTitle =>
      'Tự đổi máy chủ theo mạng (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => 'Tương thích theo hãng máy';

  @override
  String get oemHuaweiGuideDesc =>
      'Bật thêm \"Cho phép gỡ lỗi ADB ở chế độ chỉ sạc\" trong Tùy chọn nhà phát triển và tắt tự quản lý pin cho FlClash.';

  @override
  String get oemHuaweiGuideTitle =>
      'Lưu ý riêng cho Huawei / Honor (EMUI & MagicOS)';

  @override
  String get oemOpenBackgroundSettings => 'Mở cài đặt chạy nền / pin của hãng';

  @override
  String get oemOppoVivoGuideDesc =>
      'Hãy bật \"Tắt giám sát quyền\" ở cuối Tùy chọn nhà phát triển và không chạm vào thanh nhắc màu vàng trên đỉnh màn hình.';

  @override
  String get oemOppoVivoGuideTitle => 'Lưu ý riêng cho OPPO / Realme / Vivo';

  @override
  String get oemSamsungGuideDesc =>
      'Đặt pin FlClash sang \"Không hạn chế\" và thêm vào mục \"Ứng dụng không bao giờ nghỉ\" để phát Wi-Fi xuyên đêm không bị ngắt.';

  @override
  String get oemSamsungGuideTitle => 'Lưu ý riêng cho Samsung Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      'Bật Tự khởi chạy trong Phone Master và giữ chế độ chạy nền để hệ thống không đóng dịch vụ phát Wi-Fi.';

  @override
  String get oemTranssionGuideTitle =>
      'Lưu ý riêng cho Tecno / Infinix / itel (HiOS & XOS)';

  @override
  String get oemXiaomiGuideDesc =>
      'Cần bật thêm \"Gỡ lỗi USB (Cài đặt bảo mật)\" trong Tùy chọn nhà phát triển để MIUI/HyperOS không chặn quyền phát Wi-Fi.';

  @override
  String get oemXiaomiGuideTitle => 'Lưu ý riêng cho Xiaomi / Redmi / POCO';

  @override
  String get securitySectionFooter =>
      'Cổng điều khiển chỉ lắng nghe nội bộ kèm khóa ngẫu nhiên. Chống chụp màn hình giúp ẩn nội dung nhạy cảm trong đa nhiệm Android.';

  @override
  String get securitySectionTitle => 'Bảo mật & Quyền riêng tư';

  @override
  String get systemKillSwitch => 'Khóa chống rò rỉ VPN hệ thống';

  @override
  String get systemKillSwitchDesc =>
      'Mở cài đặt VPN Android để bật Luôn bật VPN & Chặn kết nối không qua VPN';

  @override
  String get tetherAutoShareOnVpn => 'Tự phát Wi-Fi khi bật VPN';

  @override
  String get tetherAutoShareOnVpnDesc =>
      'Tự động kích hoạt phát Wi-Fi VPN trong suốt ngay sau khi bật VPN';

  @override
  String tetherConnectedClientsTitle(int count) {
    return 'Thiết bị đang kết nối ($count)';
  }

  @override
  String get tetherHotspotSection => 'Phát Wi-Fi trong suốt (Chống rò IP)';

  @override
  String winHotspotActiveDesc(String ssid, int clients, int maxClients) {
    return 'Đang phát $ssid · $clients/$maxClients máy kết nối';
  }

  @override
  String get winHotspotFailedTip =>
      'Không bật được Mobile Hotspot Windows. Hãy đảm bảo Wi-Fi trên PC đang bật.';

  @override
  String get winHotspotOpenSettings => 'Mở cài đặt Mobile Hotspot Windows';

  @override
  String get winHotspotSectionTitle =>
      'Phát Wi-Fi VPN trên Máy tính (Windows Hotspot)';

  @override
  String get winHotspotSsidLabel => 'Tên mạng Wi-Fi (SSID)';

  @override
  String winHotspotStartedTip(String ssid) {
    return 'Đã bật phát Wi-Fi VPN trên Windows ($ssid)';
  }

  @override
  String get winHotspotToggleDesc =>
      'Tự bật FlClash TUN (chống chặn NAT) và bật Mobile Hotspot Windows chỉ với 1 chạm';

  @override
  String get winHotspotToggleTitle => 'Bật phát Wi-Fi VPN từ máy tính';

  @override
  String get localNetworkDeniedTip =>
      'Quyền mạng cục bộ bị từ chối: đang dùng ngăn xếp gvisor, không thể truy cập LAN.';

  @override
  String get geodataLoader => 'Chế độ Geo tiết kiệm bộ nhớ';

  @override
  String get stackMode => 'Chế độ Stack';

  @override
  String get sourceIp => 'IP nguồn';

  @override
  String get restartCoreTip => 'Bạn có chắc muốn khởi động lại nhân không?';

  @override
  String get forceRestartCoreTip =>
      'Bạn có chắc muốn buộc khởi động lại nhân không?';

  @override
  String get ipQualityLevel => 'Mức độ';

  @override
  String get ipFlags => 'Cờ đánh dấu';

  @override
  String get ipQualitySource => 'Nguồn áp dụng';

  @override
  String get congestionControllerDesc =>
      'Kiểm soát tắc nghẽn TCP chỉ hoạt động với ngăn xếp mips.';

  @override
  String get ipQualityShort => 'Chất lượng';

  @override
  String get totalDownload => 'Đã tải xuống';

  @override
  String get totalUpload => 'Đã tải lên';

  @override
  String get editDashboard => 'Chỉnh sửa bảng điều khiển';

  @override
  String get mitmSkipHttpRulePolicy =>
      'Quy tắc URL-REGEX và USER-AGENT chỉ nhận chính sách REJECT';

  @override
  String get mitmSkipConditional => 'Không hỗ trợ viết lại có điều kiện';

  @override
  String get mitmSkipNotDownloaded => 'Tệp của mục này chưa được tải xuống';

  @override
  String get batchLineInputTip => 'Mỗi dòng một mục';

  @override
  String updateCleanedTip(Object version, Object size) {
    return 'Đã cập nhật lên v$version và tự động xóa tệp APK ($size).';
  }

  @override
  String get selectFastestProxy => 'Chọn node mượt nhất';

  @override
  String get autoFailover => 'Tự đổi node khi rớt mạng';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return 'Đã chọn node mượt nhất: $proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return 'Mạng yếu/lỗi — đã tự chuyển sang $proxy ($delay)';
  }

  @override
  String get noAvailableProxyTip => 'Không tìm thấy node nào phản hồi';

  @override
  String get optimize4gTitle => 'Tối ưu 4G & Global';

  @override
  String get optimize4gPresetFooter =>
      'Định tuyến DNS qua đường hầm VPN, dùng thuần TUN MTU 1400 và chặn UDP 443/853 giúp mạng 0đ mượt ổn định.';

  @override
  String get versionGateTitle => 'Cần cập nhật phiên bản';

  @override
  String get versionGateDefaultDesc =>
      'Phiên bản hiện tại không còn được hỗ trợ. Vui lòng cập nhật FlClash để tiếp tục sử dụng.';

  @override
  String get versionGateDownload => 'Tải bản cập nhật';

  @override
  String get versionGateRetry => 'Kiểm tra lại';

  @override
  String get bypassEssentialApps => 'Bỏ qua app Ngân hàng & Dịch vụ công';

  @override
  String bypassEssentialAppsTip(Object count) {
    return 'Đã tách $count ứng dụng ngân hàng/dịch vụ công đi trực tiếp không qua VPN';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return 'Dung lượng gói đăng ký sắp hết (còn khoảng $percent%)';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return 'Gói đăng ký hiện tại sắp hết hạn (còn khoảng $days ngày)';
  }

  @override
  String get subExpiredOrExhaustedWarning =>
      'Gói đăng ký hiện tại đã hết hạn hoặc hết dung lượng';

  @override
  String get activeDevices => 'Thiết bị đang hoạt động';

  @override
  String devicesShort(Object value) {
    return '$value thiết bị';
  }

  @override
  String get devicesNotReported => 'Gói chưa trả về số thiết bị';

  @override
  String get openPlanPortal => 'Mở trang quản lý gói VPN';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return 'Số thiết bị hoạt động ($online/$limit) đang vượt giới hạn gói';
  }

  @override
  String get quotaForecast => 'Dự báo dung lượng';

  @override
  String quotaDailyBudget(Object budget) {
    return 'Mức an toàn ~$budget/ngày';
  }

  @override
  String get smartHealthTitle => 'Sức khỏe kết nối';

  @override
  String get smartHealthExcellent => 'Tuyệt vời';

  @override
  String get smartHealthStable => 'Ổn định';

  @override
  String get smartHealthAttention => 'Cần kiểm tra';

  @override
  String get smartHealthStopped => 'VPN đang tắt';

  @override
  String get smartSelfHealTitle => 'Tự sửa lỗi mạng 1 chạm';

  @override
  String get smartSelfHealDesc =>
      'Xóa DNS cũ, kiểm tra đúng 1 node đang dùng và chuyển nếu mất kết nối';

  @override
  String get smartSelfHealRun => 'Chạy tự sửa mạng';

  @override
  String get smartSelfHealRunning => 'Đang xử lý...';

  @override
  String get smartHealStartVpnFirst => 'Hãy bật VPN trước khi chạy tự sửa mạng';

  @override
  String get smartHealStepClean =>
      'Bước 1/4: Đang làm mới DNS & đóng luồng treo...';

  @override
  String get smartHealStepProbe => 'Bước 2/4: Đang kiểm tra node hiện tại...';

  @override
  String get smartHealStepFallback =>
      'Bước 3/4: Đang tìm node dự phòng phản hồi đầu tiên...';

  @override
  String get smartHealStepVerify =>
      'Bước 4/4: Đang xác minh trạng thái 1 thiết bị...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return 'Node $node đang hoạt động tốt ($delay)';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return 'Đã chuyển sang node ổn định $node';
  }

  @override
  String get smartHealDoneFailed =>
      'Chưa xác minh được node đang dùng. Hãy thử đồng bộ lại gói.';

  @override
  String get smartFootprintTitle => 'Phiên của máy này';

  @override
  String get smartFootprintIdle => 'Đang nghỉ (VPN tắt)';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1 node ($node) · $count luồng';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return '$nodes node chạy song song ($count luồng)';
  }

  @override
  String get smartFootprintCleanup => 'Thu gọn kết nối về 1 node duy nhất';

  @override
  String get smartFootprintCleanedTip => 'Đã đóng gọn các kết nối cũ';

  @override
  String get smartModesSection => 'Chế độ thông minh 1 chạm';

  @override
  String get smartModeSingleDevice => 'Khóa chuẩn 1 thiết bị';

  @override
  String get smartModeSingleDeviceDesc =>
      'Giữ 1 node duy nhất, đóng luồng cũ khi đổi node và tắt đua IPv6';

  @override
  String get smartModeSingleDeviceApplied =>
      'Đã kích hoạt chế độ chuẩn 1 thiết bị';

  @override
  String get smartModePrivacyMax => 'Khiên bảo mật tối đa';

  @override
  String get smartModePrivacyMaxDesc =>
      'Ẩn địa chỉ IP hiển thị và chặn chụp màn hình đa nhiệm';

  @override
  String get smartModePrivacyMaxApplied => 'Đã bật Khiên bảo mật tối đa';

  @override
  String get smartTopConsumers => 'Ứng dụng / Tên miền dùng nhiều nhất';

  @override
  String get smartTopConsumersEmpty => 'Chưa ghi nhận lưu lượng phiên hiện tại';

  @override
  String get planName => 'Tên gói cước';

  @override
  String subExpiringHoursWarning(Object hours) {
    return 'Gói VPN chỉ còn khoảng $hours giờ là hết hạn. Hãy gia hạn sớm.';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · Cảnh báo gói VPN';
  }

  @override
  String get smartMultiWebTitle => 'Kiểm tra đa trang web & ping';

  @override
  String get smartMultiWebRunning => 'Đang đo tốc độ nhiều trang web...';

  @override
  String get smartMultiWebDesc =>
      'Kiểm tra đồng thời Google, YouTube, TikTok, ChatGPT, GitHub & Discord';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total trang web mượt · Ping TB ${avgMs}ms';
  }

  @override
  String get portalQuotaUsed => 'Đã dùng';

  @override
  String get portalQuotaRemaining => 'Còn lại';

  @override
  String get portalQuotaResetDay => 'Đặt lại gói';

  @override
  String get portalSubLinkCopied => 'Đã chép link gói cước vào bộ nhớ tạm';

  @override
  String get shizukuStatusTitle => 'Quyền hệ thống (ADB / Shizuku)';

  @override
  String get shizukuStateNotInstalled => 'Chưa cài Shizuku';

  @override
  String get shizukuStateNotRunning => 'Đã cài Shizuku nhưng chưa chạy';

  @override
  String get shizukuStateNoPermission => 'Cần cấp quyền Shizuku cho FlClash';

  @override
  String get shizukuStateReady => 'Sẵn sàng';

  @override
  String get shizukuStateActive => 'Đang phát Wi-Fi VPN';

  @override
  String get shizukuRequestPermission => 'Cấp quyền Shizuku';

  @override
  String get shizukuOpenApp => 'Mở ứng dụng Shizuku';

  @override
  String get tetherHotspotToggle => 'Bật phát Wi-Fi VPN';

  @override
  String get tetherHotspotToggleDesc =>
      'Tự động bật VPN nếu đang tắt, chuyển toàn bộ điểm phát qua VPN & tự tắt nếu rớt mạng';

  @override
  String get tetherVpnRequired => 'Không thể tự bật VPN trước khi phát Wi-Fi';

  @override
  String get tetherIncludeUsb => 'Chia sẻ kèm USB & Ethernet';

  @override
  String get tetherIncludeUsbDesc =>
      'Chia sẻ thêm mạng VPN qua dây USB hoặc cáp LAN USB-C cho máy tính và thiết bị khác';

  @override
  String get tetherBackendLabel => 'Chế độ quyền';

  @override
  String get tetherBackendAdb => 'ADB nội bộ (Không cần Shizuku)';

  @override
  String get tetherBackendShizuku => 'Shizuku';

  @override
  String get tetherBackendNone => 'Ghép ADB hoặc bật Shizuku';

  @override
  String get adbTcpModeTitle => 'Giữ cổng TCP 5555 (Phát 4G khi tắt Wi-Fi)';

  @override
  String get adbTcpModeDesc =>
      'Tự giữ cổng nội bộ sau lần chạy đầu khi có Wi-Fi (cần giữ Gỡ lỗi USB bật để tắt Wi-Fi vẫn phát 4G ngay)';

  @override
  String adbTcpActiveBadge(Object port) {
    return 'TCP $port sẵn sàng (Tắt Wi-Fi phát 4G OK)';
  }

  @override
  String get tetherFallbackSection => 'Dự phòng LAN Proxy & Root';

  @override
  String get hideTimeoutProxiesLabel => 'Ẩn máy chủ quá thời gian (Timeout)';

  @override
  String get shizukuOptionalNote =>
      'Chưa cài Shizuku — không bắt buộc vì đã có chế độ ADB';

  @override
  String get smartSharingTrafficSection => 'Chia sẻ mạng & Lưu lượng';

  @override
  String get tetherBackendRoot => 'Root tự động (su)';

  @override
  String get quotaDailyBudgetLabel => 'Ngân sách ngày';

  @override
  String get adbDaemonReadyBadge =>
      'Chế độ ngầm sẵn sàng (Tắt Wi-Fi phát 4G xuyên suốt)';

  @override
  String get tetherLegacyAndroidTitle => 'Thiết bị Android 8–10';

  @override
  String get tetherLegacyAndroidDesc =>
      'Phát Wi-Fi qua Gỡ lỗi không dây yêu cầu Android 11+. Hãy dùng chế độ Root hoặc Chia sẻ Proxy LAN bên dưới.';

  @override
  String get oemOpenDeveloperOptions => 'Mở Tùy chọn nhà phát triển';

  @override
  String get carrierProbeStatusZeroRated =>
      'SIM 0đ — Phát hiện gói nền đang hoạt động!';

  @override
  String get carrierProbeEmptyNodes =>
      'Chưa có máy chủ trong hồ sơ hiện tại để phân loại';

  @override
  String get carrierPlanGenericZero => '0đ / Bug-host khác';

  @override
  String networkAutoSwitched4gTip(String node, String delay) {
    return 'Đã sang 4G, tự chọn máy chủ 0đ: $node ($delay)';
  }

  @override
  String networkAutoSwitchedWifiTip(String node, String delay) {
    return 'Đã về Wi-Fi, khôi phục máy chủ: $node ($delay)';
  }

  @override
  String get tetherConnectedClientsEmpty =>
      'Chưa có thiết bị nào kết nối vào điểm phát';

  @override
  String get carrierDoctorSectionTitle => 'Bắt bệnh SIM & Gói 0đ (7 hạng mục)';

  @override
  String get carrierDoctorSimTitle => '1. Sóng di động 4G/5G & Dữ liệu SIM';

  @override
  String carrierDoctorSimOk(String carrier) {
    return 'Sóng di động $carrier đang hoạt động';
  }

  @override
  String get carrierDoctorSimFail =>
      'Không thấy kết nối 4G/5G. Hãy bật Dữ liệu di động trên điện thoại.';

  @override
  String get carrierDoctorDataTitle => '2. Data nền tổng hợp & Cổng gói 0đ';

  @override
  String get carrierDoctorDataGeneral =>
      'SIM vẫn còn dung lượng tốc độ cao — dùng node thường hay 0đ đều mượt';

  @override
  String carrierDoctorDataZeroRated(int count) {
    return 'SIM hết Data chính nhưng thông $count cổng gói nền 0đ — hãy chọn node khớp SNI';
  }

  @override
  String get carrierDoctorDataBlocked =>
      'Chặn toàn bộ cổng dò — kiểm tra gia hạn gói nền hoặc bật tắt Máy bay lấy IP mới';

  @override
  String get carrierDoctorDnsTitle => '3. DNS nhà mạng trên sóng 4G';

  @override
  String carrierDoctorDnsOk(int count) {
    return 'DNS 4G phân giải bình thường ($count máy chủ)';
  }

  @override
  String get carrierDoctorDnsFail =>
      'DNS trên sóng 4G bị chặn/lỗi — FlClash sẽ tự bọc DoH/Fake-IP để vượt qua';

  @override
  String get carrierDoctorPortsTitle =>
      '4. Cổng TLS 443 / HTTP 80 & Trang chặn nạp tiền';

  @override
  String get carrierDoctorPortsCaptive =>
      'Phát hiện nhà mạng chuyển hướng trang nạp tiền (Captive Portal) — kiểm tra lại gói nền';

  @override
  String carrierDoctorPortsTlsOk(int count) {
    return 'Thông cổng TLS 443 chuẩn xác ($count gói nền mở)';
  }

  @override
  String carrierDoctorPortsHttpOnly(int count) {
    return 'Chỉ thông cổng HTTP 80 ($count gói nền) — ưu tiên dùng node WebSocket cổng 80';
  }

  @override
  String get carrierDoctorPortsBlocked =>
      'Cả cổng TLS 443 và HTTP 80 đều không phản hồi trên sóng 4G';

  @override
  String get carrierDoctorSmoothTitle => '5. Chế độ mượt gói 0đ & MTU sóng 4G';

  @override
  String carrierDoctorSmoothOn(int mtu) {
    return 'Đang bật (chặn QUIC ép TCP/TLS ổn định · MTU $mtu)';
  }

  @override
  String get carrierDoctorSmoothOff =>
      'Đang tắt — chạm để bật Chế độ mượt 0đ (chặn QUIC tránh đứng mạng 4G)';

  @override
  String get carrierDoctorApnTitle => '6. APN Proxy & Đường dịch IPv4 (clatd)';

  @override
  String carrierDoctorApnProxyWarn(String proxy) {
    return 'Phát hiện dính HTTP Proxy trong APN cũ ($proxy) — chạm để đặt lại APN mặc định (v-internet / m3-world / m-wap)';
  }

  @override
  String get carrierDoctorApnClatWarn =>
      'SIM chỉ có IPv6, thiếu đường dịch IPv4 (clatd) khiến không vào được máy chủ VPN IPv4 — chạm đặt lại APN (v-internet / m3-world / m-wap)';

  @override
  String get carrierDoctorApnOk =>
      'APN chuẩn (có IPv4, không dính HTTP Proxy cũ)';

  @override
  String get carrierDoctorClockTitle =>
      '7. Lệch giờ điện thoại (VMess / Trojan / TLS)';

  @override
  String carrierDoctorClockSkewWarn(int seconds) {
    return 'Đồng hồ máy lệch $seconds giây (> 90s) — node VMess/Trojan/TLS sẽ từ chối kết nối! Chạm để chỉnh Ngày & Giờ tự động';
  }

  @override
  String carrierDoctorClockOk(int seconds) {
    return 'Đồng hồ chuẩn xác (lệch $seconds giây · trong ngưỡng 90s)';
  }

  @override
  String get carrierDoctorClockUnknown =>
      'Chưa đọc được mốc giờ HTTP Date trên sóng 4G';

  @override
  String get tetherStrictKillSwitch => 'Tự tắt điểm phát nếu rớt VPN';

  @override
  String get tetherStrictKillSwitchDesc =>
      'Tắt mục này để giữ điểm phát Wi-Fi và khóa rò 4G gốc, tự nối lại ngay khi VPN hồi phục';

  @override
  String get tetherClientControlTitle => 'Dung lượng & Giới hạn thiết bị';

  @override
  String get tetherClientNicknameLabel => 'Tên gợi nhớ';

  @override
  String get tetherClientNicknameHint => 'VD: Máy của bạn...';

  @override
  String get tetherClientUsageToday => 'Dung lượng hôm nay';

  @override
  String get tetherClientOnlineTime => 'Thời gian kết nối hôm nay';

  @override
  String get tetherClientTimeLimit => 'Giới hạn thời gian/ngày (phút)';

  @override
  String get tetherClientTimeLimitHint => '0 = không giới hạn';

  @override
  String get tetherClientDataLimit => 'Giới hạn dung lượng/ngày (MB)';

  @override
  String get tetherClientDataLimitHint => '0 = không giới hạn';

  @override
  String get tetherClientUnlimited => 'Không giới hạn';

  @override
  String tetherClientMinutesShort(int minutes) {
    return '${minutes}p';
  }

  @override
  String get tetherClientBlockToggle => 'Chặn thiết bị này';

  @override
  String get tetherClientBlockDesc =>
      'Ngắt kết nối và chặn địa chỉ MAC khỏi điểm phát Wi-Fi';

  @override
  String get tetherClientUnblockAndReset => 'Gỡ chặn & Đặt lại bộ đếm hôm nay';

  @override
  String get tetherClientBlockedBadge => 'Đang chặn';

  @override
  String get tetherClientReasonTime => 'Hết thời gian cho phép hôm nay';

  @override
  String get tetherClientReasonData => 'Hết dung lượng cho phép hôm nay';

  @override
  String get tetherClientReasonManual => 'Đã chặn thủ công';

  @override
  String get tetherClientSaveLimits => 'Lưu giới hạn thiết bị';

  @override
  String get tetherClientSavedTip => 'Đã cập nhật giới hạn thiết bị phát Wi-Fi';

  @override
  String get tetherClientLimitNotice =>
      'Chặn thiết bị hoạt động trên Android 11+ (SoftAP) hoặc Root. Dung lượng từng máy đọc từ Wi-Fi AP nếu hỗ trợ, hoặc từ tổng cầu mạng phát.';

  @override
  String tetherClientBlockedSection(int count) {
    return 'Thiết bị đang bị chặn ($count)';
  }

  @override
  String get tetherClientHistorySection => 'Lịch sử thiết bị theo ngày';

  @override
  String get tetherClientHistoryTitle => 'Lịch sử kết nối điểm phát';

  @override
  String get tetherClientHistoryEmpty =>
      'Chưa ghi nhận thiết bị nào kết nối vào điểm phát';

  @override
  String tetherClientHistoryViewAll(int days) {
    return 'Xem lịch sử chi tiết theo ngày ($days ngày)';
  }

  @override
  String get tetherClientHistoryClear => 'Xóa lịch sử';

  @override
  String get tetherClientHistoryCleared => 'Đã xóa lịch sử kết nối điểm phát';

  @override
  String get tetherClientTodayLabel => 'Hôm nay';

  @override
  String get tetherClientYesterdayLabel => 'Hôm qua';

  @override
  String tetherClientDaySummary(String label, int devices, String data) {
    return '$label · $devices máy · $data';
  }

  @override
  String tetherClientSessionsCount(int count) {
    return '$count lượt';
  }

  @override
  String get speedtestNoNodes => 'Không có node phù hợp trong nhóm hiện tại';

  @override
  String speedtestBestBanner(String node, String mbps) {
    return 'Nhanh nhất: $node ($mbps Mbps)';
  }

  @override
  String get speedtestSwitchAction => 'Dùng';

  @override
  String speedtestSwitchedTip(String node, String mbps) {
    return 'Đã chuyển sang $node ($mbps Mbps)';
  }

  @override
  String get speedtestQuarantinedTag => 'Đang cách ly';

  @override
  String get speedtestCurrentBadge => 'Đang dùng';

  @override
  String get hotspotQrTitle => 'Mã QR & Cấu hình Wi-Fi phát';

  @override
  String get hotspotQrDesc =>
      'Quét mã QR để máy khác bắt Wi-Fi nhanh hoặc đổi tên Wi-Fi / mật khẩu phát';

  @override
  String get hotspotQrScanHint =>
      'Dùng camera máy khác quét để kết nối vào điểm phát VPN';

  @override
  String get hotspotCopyPassword => 'Chép mật khẩu';

  @override
  String get hotspotPasswordCopied => 'Đã sao chép mật khẩu điểm phát';

  @override
  String get hotspotSsidLabel => 'Tên Wi-Fi phát (SSID)';

  @override
  String get hotspotPasswordLabel =>
      'Mật khẩu (ít nhất 8 ký tự, bỏ trống = mở)';

  @override
  String get hotspotHiddenSsidToggle => 'Ẩn tên Wi-Fi (Hidden SSID)';

  @override
  String get hotspotSaveWifiConfig => 'Lưu cấu hình Wi-Fi';

  @override
  String get hotspotWifiSavedTip => 'Đã lưu tên & mật khẩu điểm phát Wi-Fi';

  @override
  String get hotspotSsidEmptyError => 'Tên Wi-Fi không được để trống';

  @override
  String get hotspotPasswordMinLenError =>
      'Mật khẩu phải bỏ trống hoặc dài 8–63 ký tự';

  @override
  String get hotspotSoftApUnsupported =>
      'ROM hoặc trạng thái quyền hiện tại chưa hỗ trợ đọc/sửa SoftAP';

  @override
  String get hotspotAutoTitle => 'Tự động hóa Hotspot & Giới hạn khách';

  @override
  String get hotspotAutoDesc =>
      'Báo máy lạ kèm nút Chặn, giới hạn khách mặc định, cảnh báo 80%, giữ pin & hẹn giờ tắt';

  @override
  String get hotspotAutoNotifyNewClient => 'Cảnh báo khi có máy mới kết nối';

  @override
  String get hotspotAutoNotifyNewClientDesc =>
      'Hiện thông báo tức thì kèm nút Chặn ngay cho thiết bị mới';

  @override
  String get hotspotAutoWarn80 => 'Cảnh báo trước khi chạm mức 80%';

  @override
  String get hotspotAutoWarn80Desc =>
      'Thông báo sớm trước khi tự ngắt kết nối máy đạt giới hạn ngày';

  @override
  String get hotspotAutoGuestTimeLabel => 'Thời gian tối đa cho khách lạ';

  @override
  String get hotspotAutoGuestDataLabel => 'Dung lượng tối đa cho khách lạ';

  @override
  String get hotspotAutoBatteryGuardLabel => 'Tự tắt phát nếu pin dưới mức';

  @override
  String get hotspotAutoSleepTimerLabel => 'Hẹn giờ tự tắt điểm phát';

  @override
  String get hotspotAutoIdleStopLabel =>
      'Tự tắt khi không có thiết bị (nhàn rỗi)';

  @override
  String get hotspotAutoOff => 'Tắt';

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
    return '${minutes}p';
  }

  @override
  String hotspotAutoSleepActiveUntil(String time) {
    return 'Đang hẹn tắt lúc $time';
  }

  @override
  String get hotspotAutoSavedTip => 'Đã lưu cấu hình tự động hóa Hotspot';

  @override
  String get adbDiagTitle => 'Chẩn đoán ADB & Shizuku 1 chạm';

  @override
  String get adbDiagDesc =>
      'Kiểm tra nhanh ghép nối Gỡ lỗi không dây, TCP 5555, contract & quyền Shizuku';

  @override
  String get adbDiagRun => 'Chạy chẩn đoán lại';

  @override
  String get adbDiagSdkRow => 'Phiên bản Android SDK';

  @override
  String get adbDiagWifiRow => 'Kết nối Wi-Fi Internet';

  @override
  String get adbDiagPairedRow => 'Đã ghép nối Gỡ lỗi không dây';

  @override
  String get adbDiagDaemonRow => 'Tiến trình nền Hotspot';

  @override
  String get adbDiagContractRow => 'Phiên bản giao thức helper';

  @override
  String get adbDiagTcpRow => 'Cổng nội bộ TCP 5555';

  @override
  String get adbDiagWirelessPortRow => 'Cổng mDNS Gỡ lỗi không dây';

  @override
  String get adbDiagShizukuRow => 'Dịch vụ & quyền Shizuku';

  @override
  String get adbDiagRootRow => 'Quyền Root (su)';

  @override
  String get adbDiagRecReadyOffline =>
      'Sẵn sàng — cổng nền/TCP 5555 đang hoạt động, có thể tắt Wi-Fi phát 4G ngay.';

  @override
  String get adbDiagRecReadyWifi =>
      'Đã sẵn sàng trên Wi-Fi — có thể bật phát Wi-Fi VPN ngay.';

  @override
  String get adbDiagRecReadyShizuku => 'Shizuku đã cấp quyền và sẵn sàng.';

  @override
  String get adbDiagRecReadyRoot => 'Có quyền Root dự phòng.';

  @override
  String get adbDiagRecNeedAndroid11 =>
      'Gỡ lỗi không dây cần Android 11+; hãy dùng Root hoặc Proxy LAN.';

  @override
  String get adbDiagRecNeedPair =>
      'Bật thông báo dò mã rồi ghép nối 1 lần trong Cài đặt Gỡ lỗi không dây.';

  @override
  String get adbDiagRecNeedWifiOrTcp =>
      'Sau khi khởi động lại máy, hãy bật Wi-Fi + Gỡ lỗi không dây vài giây để giữ TCP 5555 rồi mới phát 4G.';

  @override
  String get adbDiagRecNeedToggle =>
      'Hãy tắt rồi bật lại công tắc Gỡ lỗi không dây khi đang nối Wi-Fi để dò cổng.';

  @override
  String get tetherHistoryChart7dTitle => 'Lưu lượng phát Wi-Fi 7 ngày qua';

  @override
  String get tetherHistoryTopDevicesTitle =>
      'Thiết bị dùng nhiều nhất (7 ngày)';

  @override
  String get tetherHistoryExportJson => 'Xuất JSON';

  @override
  String get tetherHistoryImportJson => 'Nhập JSON';

  @override
  String get tetherHistoryExportCopied =>
      'Đã sao chép JSON quy tắc & lịch sử Hotspot';

  @override
  String get tetherHistoryImportHint =>
      'Dán chuỗi JSON Hotspot đã xuất vào đây';

  @override
  String get tetherHistoryImportSuccess =>
      'Đã khôi phục quy tắc & lịch sử Hotspot';

  @override
  String get tetherHistoryImportFailed => 'JSON Hotspot không hợp lệ';

  @override
  String get addCurrentWifiSsid => 'Thêm Wi-Fi đang kết nối';

  @override
  String addedCurrentWifiSsidTip(String ssid) {
    return 'Đã thêm Wi-Fi tin cậy: $ssid';
  }

  @override
  String get currentWifiSsidUnavailable =>
      'Không đọc được tên Wi-Fi hiện tại (hãy bật Wi-Fi và cấp quyền Vị trí)';

  @override
  String get adbUsbDebugOfflineWarnTitle =>
      'Giữ Gỡ lỗi USB bật để phát 4G khi tắt Wi-Fi';

  @override
  String get adbUsbDebugOfflineWarnDesc =>
      'Android 11+ sẽ tự đóng cổng TCP 5555 khi tắt Wi-Fi nếu Gỡ lỗi USB đang tắt. Chạm để mở Tùy chọn nhà phát triển và giữ Gỡ lỗi USB bật (không cần cắm cáp).';

  @override
  String get adbDiagUsbDebugRow => 'Gỡ lỗi USB (Giữ TCP 5555 khi tắt Wi-Fi)';

  @override
  String get adbDiagRecReadyNeedUsbDebug =>
      'Hiện đang chạy tốt, nhưng Gỡ lỗi USB đang TẮT — khi tắt Wi-Fi, Android 11+ sẽ đóng TCP 5555. Hãy giữ Gỡ lỗi USB bật để phát 4G không cần Wi-Fi.';

  @override
  String get adbDiagRecNeedUsbDebugOffline =>
      'Cả Wi-Fi và Gỡ lỗi USB đều đang TẮT nên Android đã dừng ADB/TCP 5555. Hãy bật Gỡ lỗi USB trong Tùy chọn nhà phát triển, rồi bật Wi-Fi + Gỡ lỗi không dây 1 lần để mở lại TCP 5555.';

  @override
  String get tetherHotspotStarting => 'Đang bật phát Wi-Fi VPN...';

  @override
  String get tetherHotspotStopping => 'Đang tắt phát Wi-Fi VPN...';

  @override
  String get tetherSystemHotspotOnWarnTitle =>
      'Điểm phát hệ thống đang BẬT (chưa đi qua VPN)';

  @override
  String get tetherSystemHotspotOnWarnDesc =>
      'Chạm để chuyển điểm phát hiện tại sang luồng VPN & đếm thiết bị trực tiếp.';

  @override
  String get tetherUpstreamRouteLabel => 'Chống rò IP 4G gốc';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return 'Đang khóa qua VPN ($iface)';
  }

  @override
  String get tetherUpstreamHealing => 'Đang tự khôi phục cầu VPN...';

  @override
  String get tetherUpstreamVerifying => 'Đang xác minh luồng VPN...';

  @override
  String get bankPrivacyHeroSafeTitle => 'An toàn mở App Ngân hàng';

  @override
  String get bankPrivacyHeroSafeDesc =>
      'Tùy chọn nhà phát triển, Gỡ lỗi USB và Gỡ lỗi không dây đều đã tắt sạch. Bạn có thể mở app Bank / VNeID bình thường.';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return 'Còn $count mục Gỡ lỗi đang bật';
  }

  @override
  String get bankPrivacyHeroExposedDesc =>
      'Một số app ngân hàng & ví điện tử (VCB, MB, Techcombank, VNeID...) có thể chặn khi Tùy chọn nhà phát triển hoặc Gỡ lỗi đang bật.';

  @override
  String get bankPrivacyChipDev => 'Nhà phát triển';

  @override
  String get bankPrivacyChipUsb => 'Gỡ lỗi USB';

  @override
  String get bankPrivacyChipWifi => 'Gỡ lỗi KĐ';

  @override
  String get bankPrivacyChipHidden => 'Đã ẩn';

  @override
  String get bankPrivacyChipOn => 'Đang bật';

  @override
  String get bankPrivacyControlSection => 'Chế độ Ẩn & Quyền';

  @override
  String get bankPrivacyMasterToggleTitle => 'Ẩn Gỡ lỗi cho App Ngân hàng';

  @override
  String get bankPrivacyMasterToggleDescOff =>
      'Gạt bật để ẩn theo chế độ đã chọn bên dưới (tự lưu cấu hình cũ để khôi phục)';

  @override
  String get bankPrivacyMasterToggleDescOn =>
      'Đã ẩn sạch Gỡ lỗi & Nhà phát triển — gạt tắt bất cứ lúc nào để khôi phục lại';

  @override
  String get bankPrivacyCopyAdbTitle =>
      'Sao chép lệnh ADB cấp quyền qua máy tính';

  @override
  String get bankPrivacyCopyAdbCopied =>
      'Đã chép lệnh ADB cấp quyền vào bộ nhớ tạm';

  @override
  String get bankPrivacyHotspotWarnTitle => 'Đang phát Wi-Fi VPN';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Ẩn Gỡ lỗi USB sẽ dừng dịch vụ nền ADB trên Android 11+, có thể tạm ngắt phát Wi-Fi VPN cho đến khi bạn tắt chế độ Ẩn.';

  @override
  String get bankPrivacyFlagDevTitle => 'Tùy chọn nhà phát triển';

  @override
  String get bankPrivacyFlagUsbTitle => 'Gỡ lỗi USB';

  @override
  String get bankPrivacyFlagWifiTitle => 'Gỡ lỗi không dây';

  @override
  String get bankPrivacyBankToolsSection =>
      'Tiện ích Ngân hàng & Phím tắt nhanh';

  @override
  String get bankPrivacyBypassBankTitle =>
      'Tách app Bank & VNeID đi thẳng (Bypass VPN)';

  @override
  String get bankPrivacyBypassBankDesc =>
      'Cho VCB, MB, TCB, MoMo, VNeID... dùng mạng 4G gốc khi bật VPN phát Wi-Fi cho bạn bè';

  @override
  String get bankPrivacyManageAccessTitle =>
      'Tùy chỉnh danh sách app đi qua / bỏ qua VPN';

  @override
  String get bankPrivacyTileTipTitle =>
      'Nút bật/tắt nhanh trên thanh Trạng thái';

  @override
  String get bankPrivacyTileTipDesc =>
      'Vuốt thanh thông báo xuống → Sửa nút → kéo nút \"Ẩn Nhà phát triển\" ra để ẩn/hiện 1 chạm ở mọi màn hình';

  @override
  String get bankPrivacyHotspotShortcutTitle =>
      'Ẩn Nhà phát triển để mở App Ngân hàng';

  @override
  String get bankPrivacyHotspotShortcutDescSafe =>
      'Đã ẩn toàn bộ Gỡ lỗi — an toàn vào Bank ngay lúc này';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return 'Còn $count mục Gỡ lỗi đang bật — ấn để ẩn nhanh khi cần chuyển khoản';
  }

  @override
  String get carrierProbeSupportedSimsLabel => 'SIM hỗ trợ';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'Cổng HTTP 80 (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      'SIM hết Data chính nhưng thông cổng HTTP 80 (KLVTLT) — ưu tiên chọn node WebSocket 80 / KLVTLT';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      'Thông cổng HTTP 80 (KLVTLT), chưa có gói TLS 443 — hãy dùng node KLVTLT / WebSocket cổng 80';

  @override
  String get bankPrivacyHeroHotspotSafeTitle =>
      'Đã ẩn Nhà phát triển · Giữ Gỡ lỗi USB';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      'Đã ẩn Tùy chọn nhà phát triển & Gỡ lỗi không dây, giữ nguyên Gỡ lỗi USB để Phát Wi-Fi VPN không bị tắt ngang (chạy cả 4G/5G).';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      'Đã ẩn Nhà phát triển · Gỡ lỗi USB vẫn BẬT để phát Wi-Fi VPN (Bank gắt vẫn có thể chặn)';

  @override
  String get bankPrivacyModeKeepHotspotTitle =>
      'Giữ Gỡ lỗi USB · Phát Wi-Fi VPN';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      'Chỉ ẩn Nhà phát triển & Gỡ lỗi không dây để giữ Phát Wi-Fi VPN chạy trên 4G/5G. Lưu ý: VCB/MB/TCB/VNeID vẫn kiểm tra Gỡ lỗi USB.';

  @override
  String get bankPrivacyModeFullTitle => 'Ẩn toàn bộ · Bank cực gắt';

  @override
  String get bankPrivacyModeFullDesc =>
      'Tắt hết Nhà phát triển, Gỡ lỗi USB và Gỡ lỗi không dây. Tạm dừng Phát Wi-Fi VPN ADB cho tới khi gạt khôi phục.';

  @override
  String get bankPrivacyOfflineFullWarnTitle =>
      'Đang dùng 4G/5G không có Wi-Fi';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      'Tắt Gỡ lỗi USB sẽ đóng TCP 5555 trên Android 11+. Nếu cần phát Wi-Fi ADB lại, hãy bật lại Wi-Fi rồi khôi phục (hoặc dùng Proxy LAN :7890).';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return 'Đang tách thẳng $count app Ngân hàng, Ví điện tử & VNeID (đã áp dụng)';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return 'Đã tắt tách VPN cho $count app Ngân hàng & Ví';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      'Lưu ý SIM 0đ / gói nền: TẮT tách app và chọn server Việt Nam để Bank có mạng.';

  @override
  String get bankPrivacyHeroDebugOnlyTitle =>
      'Đã ẩn 2 mục Gỡ lỗi · An toàn Bank';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'Đã tắt Gỡ lỗi USB & Không dây (giữ nguyên Nhà phát triển) — gạt tắt để bật lại';

  @override
  String get bankPrivacyModeDebugOnlyTitle =>
      'Ẩn 2 Gỡ lỗi · Giữ Nhà phát triển (Mặc định)';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      'Tắt Gỡ lỗi USB & Gỡ lỗi không dây để qua app Bank mà không cần ẩn Tùy chọn nhà phát triển. Tạm dừng Phát Wi-Fi ADB cho tới khi bật lại.';

  @override
  String get bankPrivacyHotspotCompatLabel => 'Phát Wi-Fi VPN';

  @override
  String get bankPrivacyHotspotCompatReady => 'Sẵn sàng (đang giữ Gỡ lỗi USB)';

  @override
  String get bankPrivacyHotspotCompatPaused => 'Tạm dừng (đang tắt Gỡ lỗi USB)';

  @override
  String get bankPrivacyFlagUsbDescOn =>
      'Đang bật (giữ để Phát Wi-Fi VPN · gạt tắt khi mở Bank)';

  @override
  String get bankPrivacyFlagWifiDescOn =>
      'Đang bật (gạt tắt để ẩn khỏi app Bank)';

  @override
  String get bankPrivacyFlagDevDescOn =>
      'Đang bật (đa số Bank chỉ kiểm tra 2 mục Gỡ lỗi ở trên)';

  @override
  String get bankPrivacyFlagHiddenDesc => 'Đã tắt · Đã ẩn khỏi app Ngân hàng';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return 'Đã tắt & ẩn: $flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return 'Đã bật lại: $flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection => 'Mở nhanh App Ngân hàng 1 chạm';

  @override
  String get bankPrivacyQuickLaunchEmpty =>
      'Chưa tìm thấy app Ngân hàng / Ví Việt Nam trên máy';

  @override
  String get bankPrivacyQuickLaunchHint =>
      'Chạm để tự ẩn Gỡ lỗi rồi mở thẳng app này';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return 'Hiện thêm $count app Ngân hàng';
  }

  @override
  String get bankPrivacyQuickLaunchLess => 'Thu gọn danh sách Ngân hàng';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return 'Đã ẩn Gỡ lỗi · Đang mở $app';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => 'Hẹn giờ tự bật lại Gỡ lỗi';

  @override
  String get bankPrivacyAutoRestoreOff => 'Tắt';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes phút';
  }

  @override
  String get bankPrivacyAutoRestoreDesc =>
      'Tự khôi phục Gỡ lỗi sau khi dùng Bank xong để khỏi quên kẹt phát Wi-Fi';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return 'Sẽ tự bật lại sau ~$minutes phút (hoặc bấm Xong ngay trên thông báo)';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return 'Hẹn giờ tự bật lại: $value';
  }

  @override
  String get tetherBankProxySection =>
      'Phát Wi-Fi An toàn Bank (Proxy LAN · Không cần ADB)';

  @override
  String get tetherBankProxyToggleTitle =>
      'Phát mạng VPN qua Proxy HTTP (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc =>
      'Chia sẻ 0đ/VPN không cần giữ Gỡ lỗi USB — vừa phát mạng vừa mở Bank gắt bình thường';

  @override
  String get tetherBankProxyOpenSystemHotspot =>
      'Mở cài đặt Điểm phát Wi-Fi hệ thống';

  @override
  String get tetherBankProxyHideDebugNow =>
      'Ẩn 2 Gỡ lỗi ngay (vẫn giữ phát Proxy LAN)';

  @override
  String get tetherBankProxyGuideTitle => 'Hướng dẫn 2 bước cho máy nhận';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return 'Bật Điểm phát Wi-Fi hệ thống -> Máy kia vào cài đặt Wi-Fi chọn Proxy Thủ công: $address';
  }

  @override
  String get carrierCustomHostCaptiveWarn =>
      'Phát hiện nhà mạng chuyển hướng trang nạp tiền ở cổng HTTP 80';

  @override
  String get dashboardCarrierBankTapProbe =>
      'Chạm để soi gói nền SIM & thử host SNI';

  @override
  String get bankPrivacyAuditSection => 'Kiểm tra an toàn trước khi mở Bank';

  @override
  String get bankPrivacyAuditFlagsTitle => 'Gỡ lỗi USB & Không dây';

  @override
  String get bankPrivacyAuditFlagsOk => 'Đã ẩn · an toàn cho app ngân hàng';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return 'Đang bật $count mục · Chạm để ẩn';
  }

  @override
  String get bankPrivacyAuditBypassTitle => 'Bỏ qua VPN cho app ngân hàng';

  @override
  String get bankPrivacyAuditBypassNone => 'Chưa phát hiện app ngân hàng nào';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return 'Đã cho $bypassed app ngân hàng đi thẳng';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return 'Mới bỏ qua $bypassed/$total app · Chạm để thêm';
  }

  @override
  String get bankPrivacyAuditA11yTitle => 'Dịch vụ Trợ năng (Accessibility)';

  @override
  String get bankPrivacyAuditA11yOk => '0 dịch vụ đang bật · An toàn';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return '$count đang bật ($names) · Bank gắt có thể cảnh báo';
  }

  @override
  String get bankPrivacyPinShortcutTooltip =>
      'Ghim lối tắt an toàn ra màn hình chính';

  @override
  String get bankPrivacyManageCustomAppsTitle =>
      'Thêm / quản lý app mở an toàn';

  @override
  String get bankPrivacyManageCustomAppsDesc =>
      'Thêm app ngoài danh sách mặc định để mở kèm ẩn gỡ lỗi';

  @override
  String get bankPrivacyManageCustomAppsSearchHint =>
      'Tên app hoặc gói cài đặt';

  @override
  String get bankPrivacyManageCustomAppsEmpty =>
      'Không tìm thấy ứng dụng phù hợp.';

  @override
  String get tetherBankProxyPacTitle => 'URL cấu hình tự động (proxy.pac)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return 'Đã sao chép PAC URL: $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'Mã QR cấu hình tự động PAC';

  @override
  String get tetherBankProxyPacQrSubtitle =>
      'Máy khách tự đi thẳng cho app Ngân hàng VN & mạng nội bộ';

  @override
  String get tetherBankProxyPacQrDesc =>
      'Trên iPhone/iPad (Wi-Fi → Định cấu hình proxy → Tự động) hoặc laptop, dán URL này. Mạng nội bộ và app ngân hàng VN sẽ tự đi thẳng.';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return 'Đang ghi đè SNI 0đ: $host';
  }

  @override
  String get carrierCustomHostActiveDesc =>
      'Chạm để hoàn tác về SNI / Host gốc của gói cước';

  @override
  String get carrierCustomHostApplyDesc =>
      'Ghi đè SNI & WS Host an toàn, giữ nguyên node Reality';

  @override
  String get carrierCustomHostRevertedTip =>
      'Đã hoàn tác về cấu hình SNI / Host gốc.';

  @override
  String get bankPrivacyGuardSection =>
      'Thông báo ghim liên tục & Cảnh báo Bank';

  @override
  String get bankPrivacyGuardTitle =>
      'Ghim thông báo liên tục trên thanh trạng thái';

  @override
  String get bankPrivacyGuardDesc =>
      'Luôn hiện trạng thái Gỡ lỗi USB (chạm 1 phát để tắt/bật) và báo nổi khi vừa mở app Ngân hàng';

  @override
  String get bankPrivacyGuardUsageTitle => 'Tự cảnh báo khi mở app Ngân hàng';

  @override
  String get bankPrivacyGuardUsageReady =>
      'Đang bật · Tự hiện thông báo nổi 1 chạm tắt Gỡ lỗi khi vào app Bank/Ví/VNeID';

  @override
  String get bankPrivacyGuardUsageNeed =>
      'Chạm để cấp quyền Truy cập dữ liệu sử dụng (tự cấp qua ADB hoặc mở Cài đặt)';

  @override
  String get bankPrivacyGuardUsageNeedGuard =>
      'Đã có quyền đọc app — chạm để bật Theo dõi liên tục trên thanh thông báo';

  @override
  String get bankPrivacyGuardNotifPermTitle => 'Cần cấp quyền Thông báo';

  @override
  String get bankPrivacyGuardNotifPermDesc =>
      'Chạm để mở Cài đặt ứng dụng và bật Thông báo cho FlClash';

  @override
  String get bankPrivacyGuardNeedSecureDesc =>
      'Nên cấp thêm quyền 1 lần để bấm thông báo là tự tắt Gỡ lỗi ngay tức thì';

  @override
  String get coreMemoryMode => 'Giới hạn RAM lõi mạng';

  @override
  String get coreMemoryModeDesc =>
      'Giới hạn bộ nhớ mềm giúp Android không tự tắt VPN khi chạy nền hoặc phát Wi-Fi';

  @override
  String get coreMemoryModeLow => 'Tiết kiệm RAM (96 MB)';

  @override
  String get coreMemoryModeBalanced => 'Cân bằng (160 MB)';

  @override
  String get coreMemoryModeMaximum => 'Tối đa (Không giới hạn)';

  @override
  String get resetCellularIpTitle => 'Đổi IP 4G/5G nhanh';

  @override
  String get resetCellularIpDesc =>
      'Bật/tắt Chế độ Máy bay ~3 giây qua Shizuku / ADB / Root để đổi IP sóng 4G/5G (tự chuyển sang tắt/bật 4G nếu đang phát Wi-Fi)';

  @override
  String get resetCellularIpRunning => 'Đang đổi IP 4G/5G...';

  @override
  String get resetCellularIpDone =>
      'Đã bật lại dữ liệu di động và làm mới kết nối cho IP mới.';

  @override
  String get resetCellularIpNeedPrivilege =>
      'Hãy bật Shizuku hoặc ghép Gỡ lỗi không dây trong Phát Wi-Fi để dùng tính năng này.';

  @override
  String get resetCellularIpFailed =>
      'Không thể tự tắt/bật dữ liệu di động trên thiết bị này.';

  @override
  String get resetCellularIpConfirmDesc =>
      'Tạm bật/tắt Chế độ Máy bay (~3 giây) để ép nhà mạng cấp IP 4G/5G mới và làm mới kết nối. Tự chuyển sang tắt/bật Dữ liệu di động nếu đang phát Wi-Fi hoặc dùng ADB không dây qua Wi-Fi. Lưu ý: nếu đang bật VPN, IP máy chủ VPN chỉ đổi khi bạn đổi node proxy.';

  @override
  String get resetCellularIpModeAirplane => 'Chế độ Máy bay';

  @override
  String get resetCellularIpModeData => 'Dữ liệu di động';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return 'Đã đổi IP 4G/5G ($mode): $before → $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return 'Đã tắt/bật lại $mode, nhưng nhà mạng vẫn cấp lại IP cũ ($ip). Hãy thử lại sau vài giây.';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return 'Đã kết nối lại 4G/5G ($mode): $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return 'Đã bật/tắt $mode, sóng 4G/5G vẫn đang nối lại (chưa nhận IP mới). Hãy kiểm tra lại cột sóng.';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return 'Đã bật/tắt $mode khi Wi-Fi đang bật; hãy tắt Wi-Fi nếu muốn dùng và đổi IP 4G/5G.';
  }

  @override
  String get resetCellularIpDataOff =>
      'Dữ liệu di động đang tắt. Hãy bật 4G/5G trước khi đổi IP.';

  @override
  String get resetCellularIpAirplaneOn =>
      'Chế độ Máy bay đang bật. Hãy tắt trước khi đổi IP 4G/5G.';

  @override
  String get dashboardMoveUp => 'Chuyển lên';

  @override
  String get dashboardMoveDown => 'Chuyển xuống';

  @override
  String vpnAddress(Object family) {
    return 'CIDR $family';
  }

  @override
  String invalidVpnAddress(Object family) {
    return 'Nhập địa chỉ và tiền tố $family hợp lệ.';
  }

  @override
  String get vpnAddressHint => 'Giữ địa chỉ tùy chỉnh nằm ngoài dải fake-ip.';

  @override
  String get vpnAddressSpace4 => 'IP và DNS (+1) cần hai máy chủ khả dụng.';

  @override
  String get vpnAddressSpace6 => 'DNS (+1) nằm ngoài mạng con này.';

  @override
  String get updateInstallPermissionRequired => 'Cần cấp quyền';

  @override
  String get updateInstallPermissionDesc =>
      'FlClash chưa được phép cài đặt ứng dụng nên Android sẽ chặn bản cập nhật này. Hãy bật \"Cài đặt ứng dụng không xác định\" cho FlClash trong cài đặt hệ thống, rồi quay lại để cài đặt.';

  @override
  String systemProxyFailed(Object reason) {
    return 'Không thể đặt proxy hệ thống: $reason';
  }

  @override
  String get decoyEvasionSection =>
      'Chống chặn DPI (Decoy SNI & Phân mảnh TLS)';

  @override
  String get decoyEvasionFooter =>
      'Dùng kỹ thuật decoy222 không cần Root trên Android và không cần Admin trên Windows. Node nhập từ liên kết có tham số spoof sẽ giữ nguyên cấu hình riêng.';

  @override
  String get autoDecoySniTitle => 'Tự động Decoy SNI (decoy222)';

  @override
  String get autoDecoySniDesc =>
      'Tự gửi gói mồi TLS ClientHello mang tên miền máy chủ khi khác với SNI TLS (tương thích tốt gói nền Viettel 0đ)';

  @override
  String get autoDecoySniEnabledTip => 'Đã bật Tự động Decoy SNI';

  @override
  String get autoDecoySniDisabledTip => 'Đã tắt Tự động Decoy SNI';

  @override
  String get tlsFragmentTitle => 'Phân mảnh TLS ClientHello';

  @override
  String get tlsFragmentDesc =>
      'Tách nhỏ bản ghi TLS ClientHello trên các node TCP TLS không dùng decoy';

  @override
  String get tlsFragmentEnabledTip => 'Đã bật Phân mảnh TLS ClientHello';

  @override
  String get tlsFragmentDisabledTip => 'Đã tắt Phân mảnh TLS ClientHello';

  @override
  String get customDecoySniLabel => 'Decoy SNI thủ công';

  @override
  String get decoyTtlLabel => 'TTL gói mồi';

  @override
  String get decoyTtlHint => 'Tự động (0) hoặc 1-255';

  @override
  String get decoyTtlInvalidTip => 'Nhập TTL từ 0 (tự động đo hop) đến 255';

  @override
  String get decoyManualApply => 'Áp dụng chống DPI';

  @override
  String get decoyManualReset => 'Đặt lại';

  @override
  String get decoyManualAppliedTip => 'Đã áp dụng Decoy SNI và TTL thủ công';

  @override
  String get decoyManualClearedTip => 'Đã xóa Decoy SNI và TTL thủ công';

  @override
  String get decoyTtlNeedsSniTip =>
      'Đã lưu TTL gói mồi. Hãy bật Auto Decoy SNI hoặc nhập Decoy SNI thủ công để áp dụng.';

  @override
  String get decoyMethodLabel => 'Kiểu gói mồi (Decoy)';

  @override
  String get decoyMethodHello => 'decoy222 (ClientHello gọn)';

  @override
  String get decoyMethodSwap => 'Swap (Đổi SNI toàn gói)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      'Cho phép app hệ thống tự gắn mạng gốc (VoWiFi, cổng đăng nhập Wi-Fi) khi có IPv6 — không phải tách App Ngân hàng · Khởi động lại VPN';

  @override
  String get subAutoLaunch =>
      'Dùng khi muốn app tự mở sau khi đăng nhập máy · Tức thì';

  @override
  String get subSilentLaunch =>
      'Dùng khi muốn mở ngầm ở khay hệ thống, không bật cửa sổ · Tức thì';

  @override
  String get subAutoRun =>
      'Dùng khi muốn tự bật VPN ngay khi mở ứng dụng · Tức thì';

  @override
  String get subMinimizeOnExit =>
      'Dùng khi muốn đóng cửa sổ nhưng vẫn giữ VPN chạy nền · Tức thì';

  @override
  String get subExcludeRecents =>
      'Dùng khi muốn ẩn app khỏi màn hình Đa nhiệm · Tức thì';

  @override
  String get subNotificationStop =>
      'Dùng khi muốn tắt VPN nhanh ngay trên thanh thông báo · Tức thì';

  @override
  String get subAllowLan =>
      'Dùng khi muốn chia sẻ proxy HTTP/SOCKS5 qua Wi-Fi/LAN · Tức thì';

  @override
  String get subExternalController =>
      'Dùng khi kết nối bảng điều khiển ngoài hoặc script · Tức thì';

  @override
  String get subExternalControllerCors =>
      'Dùng khi mở web dashboard từ trình duyệt gọi API máy · Tức thì';

  @override
  String get subAuthentication =>
      'Dùng khi muốn khóa cổng proxy bằng tài khoản/mật khẩu · Tức thì';

  @override
  String get subTrafficUsage =>
      'Dùng khi muốn thống kê sâu theo app/miền/node (bật tìm tiến trình) · Tức thì';

  @override
  String get subFindProcess =>
      'Dùng khi cần nhận diện tên ứng dụng cho luật & thống kê · Tức thì';

  @override
  String get subAutoCloseConnections =>
      'Dùng khi đổi node muốn ngắt kết nối cũ ngay, tránh kẹt phiên · Tức thì';

  @override
  String get subOnlyStatisticsProxy =>
      'Dùng khi chỉ muốn tính dung lượng đi qua VPN ở bộ đếm ngày nhẹ · Tức thì';

  @override
  String get subCheckCertificate =>
      'Dùng khi muốn kiểm tra chặt chứng chỉ TLS chống giả mạo · Tức thì';

  @override
  String get subAppendSystemDns =>
      'Dùng khi mạng nội bộ cần DNS gốc (có thể rò truy vấn DNS) · Áp dụng ~2s';

  @override
  String get subOpenLogs => 'Dùng khi cần xem nhật ký gỡ lỗi kết nối · Tức thì';

  @override
  String get subUnifiedDelay =>
      'Dùng khi muốn đo ping sát tốc độ duyệt web thật hơn · Tức thì';

  @override
  String get subTcpConcurrent =>
      'Dùng khi Wi-Fi/PC muốn đua IP song song để mở web nhanh hơn · Tức thì';

  @override
  String get subVpnEnable =>
      'Dùng khi muốn chuyển lưu lượng máy qua đường hầm VPN · Khởi động lại VPN';

  @override
  String get subTunEnable =>
      'Dùng khi muốn bắt toàn bộ app/game qua card mạng ảo TUN · Tức thì';

  @override
  String get subVpnSystemProxy =>
      'Dùng khi cần khai báo HTTP proxy hệ thống song song VPN · Khởi động lại VPN';

  @override
  String get subDesktopSystemProxy =>
      'Dùng khi muốn trình duyệt và app văn phòng tự đi qua VPN · Tức thì';

  @override
  String get subVpnIpv6 =>
      'Dùng khi mạng hỗ trợ IPv6 đầy đủ (nên tắt trên SIM 4G 0đ) · Khởi động lại VPN';

  @override
  String get subDnsHijacking =>
      'Dùng khi muốn chặn rò rỉ DNS bằng cách gom mọi truy vấn cổng 53 · Khởi động lại VPN';

  @override
  String get subBypassPrivateRoute =>
      'Dùng khi cần truy cập máy in, router, mạng nội bộ trực tiếp · Áp dụng ~2s';

  @override
  String get subPacMode =>
      'Dùng khi muốn chia luồng trình duyệt theo tệp script PAC · Tức thì';

  @override
  String get subDisableKeepAlive =>
      'Dùng khi muốn tiết kiệm pin (nhưng kết nối rảnh dễ rớt hơn) · Tức thì';

  @override
  String get hubTitle => 'Trung tâm';

  @override
  String get hubUtilitiesSection => 'Kết nối & Tối ưu mạng';

  @override
  String get hubShareAndPrivilegesSection => 'Chia sẻ mạng & Quyền hệ thống';

  @override
  String get hubEssentialsSection => 'Bảo vệ, Tự động hóa & Cài đặt';

  @override
  String get hubAdvancedSection => 'Cấu hình lõi nâng cao';

  @override
  String get expertModeTitle => 'Chế độ Chuyên gia';

  @override
  String get expertModeDesc =>
      'Hiện thêm TUN, DNS, Hosts, MITM, Luật, Yêu cầu, Tài nguyên và Nhật ký';

  @override
  String get expertBadgeLabel => 'Chuyên gia';

  @override
  String get networkOptimizeTitle => 'Tối ưu mạng & Chống DPI';

  @override
  String get networkOptimizeSubtitle =>
      'Chế độ mạng, Decoy SNI, trợ lý SIM 4G & chặn quảng cáo';

  @override
  String get networkModeSection => 'Chế độ mạng (chọn 1 trong 3)';

  @override
  String get networkModeStandardTitle => 'Tiêu chuẩn';

  @override
  String get networkModeStandardDesc =>
      'Giữ nguyên định tuyến, MTU, IPv6 và DNS gốc của hồ sơ · Áp dụng ~2s';

  @override
  String get networkModeStandardTip => 'Đã chuyển về chế độ Tiêu chuẩn';

  @override
  String get networkMode4gTitle => '4G & SIM 0đ';

  @override
  String get networkModeSpeedTitle => 'Tăng tốc Wi-Fi & PC';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return '$decoy node Decoy · $fragment phân mảnh · $plain IP trần/HTTP';
  }

  @override
  String get dpiAdvancedSection => 'Tùy chỉnh DPI nâng cao';

  @override
  String get dpiDecoySniHint =>
      'SNI mồi đánh lừa ISP (khác với SNI thật gửi tới server VPN)';

  @override
  String get realSniOverrideHint =>
      'SNI thật gửi tới máy chủ VPN (dùng cho gói nền nhà mạng 0đ)';

  @override
  String get carrierAssistantTitle => 'Trợ lý SIM 4G 0đ';

  @override
  String get carrierAssistantDesc =>
      'Khám SIM 7 mục, thử host nền 0đ & ghi đè SNI thật';

  @override
  String get adbSetupTitle => 'Quyền hệ thống';

  @override
  String get adbSetupDesc =>
      'Quản lý Root, ADB không dây hoặc Shizuku để mở Phát Wi-Fi VPN, Đổi IP 4G & Ẩn Ngân hàng';

  @override
  String get privilegeOverviewSection => 'Cấp độ quyền đang dùng';

  @override
  String get privilegeModeRoot => 'Root (su) · Toàn quyền mạnh nhất';

  @override
  String get privilegeModeAdb => 'ADB nội bộ · Không cần Root';

  @override
  String get privilegeModeShizuku => 'Shizuku · Không cần Root';

  @override
  String get privilegeModeBasic => 'Cơ bản (Chưa cấp quyền)';

  @override
  String get privilegeModeRootDesc =>
      'Chạy ổn định kể cả khi tắt Gỡ lỗi USB & Nhà phát triển (hỗ trợ cả Android 10+)';

  @override
  String get privilegeModeAdbDesc =>
      'Mở Phát Wi-Fi VPN trong suốt, Đổi IP 4G & tự cấp quyền Ngân hàng không cần Root';

  @override
  String get privilegeModeShizukuDesc =>
      'Mở Phát Wi-Fi VPN trong suốt, Đổi IP 4G & tự cấp quyền Ngân hàng qua Shizuku';

  @override
  String get privilegeModeBasicDesc =>
      'Lõi VPN, tối ưu 4G 0đ và chia sẻ Proxy LAN (IP:7890) hoạt động sẵn không cần quyền';

  @override
  String get privilegeCheckRootTitle => 'Kiểm tra / Cấp quyền Root (su)';

  @override
  String get privilegeCheckRootGranted => 'Đã xác nhận quyền Root (su uid=0)';

  @override
  String get privilegeCheckRootDenied =>
      'Thiết bị chưa có hoặc chưa cấp quyền Root (su)';

  @override
  String get privilegeUnlocksSection => 'Tính năng mở khóa theo quyền';

  @override
  String get privilegeCapHotspotTitle => 'Phát Wi-Fi VPN trong suốt';

  @override
  String get privilegeCapHotspotRoot =>
      'Sẵn sàng qua Root (testtun + iptables, cả Android 10+)';

  @override
  String get privilegeCapHotspotAdb =>
      'Sẵn sàng qua ADB / Shizuku (testtun, Android 11+)';

  @override
  String get privilegeCapHotspotLocked =>
      'Cần Root hoặc ADB/Shizuku (Proxy LAN vẫn dùng bình thường)';

  @override
  String get privilegeCapIpResetTitle => 'Đổi IP sóng 4G/5G tự động';

  @override
  String get privilegeCapIpResetRoot =>
      'Sẵn sàng qua Root (Chế độ Máy bay thật, không cần Gỡ lỗi USB)';

  @override
  String get privilegeCapIpResetAdb =>
      'Sẵn sàng qua ADB / Shizuku (tắt/bật dữ liệu di động)';

  @override
  String get privilegeCapIpResetLocked => 'Cần Root, ADB hoặc Shizuku';

  @override
  String get privilegeCapBankTitle => 'Tự động ẩn Nhà phát triển (Ngân hàng)';

  @override
  String get privilegeCapBankReady =>
      'Sẵn sàng (đã có quyền WRITE_SECURE_SETTINGS)';

  @override
  String get privilegeCapBankAutoGrant =>
      'Có thể tự cấp quyền 1 chạm qua Root / ADB / Shizuku';

  @override
  String get privilegeCapBankLocked =>
      'Cần cấp quyền 1 lần qua ADB, Shizuku hoặc Root';

  @override
  String get privilegeCapClientsTitle => 'Chặn MAC & giới hạn khách Hotspot';

  @override
  String get privilegeCapClientsRoot =>
      'Sẵn sàng qua Root (chặn MAC tầng iptables + SoftAP)';

  @override
  String get privilegeCapClientsAdb =>
      'Sẵn sàng qua ADB / Shizuku (chặn SoftAP & giới hạn phút/MB)';

  @override
  String get privilegeCapClientsLocked => 'Cần Root hoặc ADB/Shizuku';

  @override
  String get privilegeAdbCollapsedTitle =>
      'Thiết lập ADB không dây (Tùy chọn khi đã có Root)';

  @override
  String get privilegeAdbCollapsedDesc =>
      'Máy đã có Root hoạt động — chỉ mở nếu bạn muốn thiết lập thêm ADB dự phòng';

  @override
  String get tetherModeLabel => 'Chế độ phát';

  @override
  String get tetherModeAutoTesttun => 'Tự động (Root testtun)';

  @override
  String get tetherModeAdbShizuku => 'ADB / Shizuku (testtun)';

  @override
  String get tetherModeRootIptables => 'Root (iptables)';

  @override
  String get tetherModeProxyLan => 'Proxy LAN (IP:7890)';

  @override
  String get tetherModeAutoTesttunDesc =>
      'Phát Wi-Fi VPN trong suốt qua Root kèm đếm máy khách, chặn MAC & giới hạn dung lượng';

  @override
  String get tetherModeAdbShizukuDesc =>
      'Phát Wi-Fi VPN trong suốt không cần Root (Android 11+)';

  @override
  String get tetherModeRootIptablesDesc =>
      'Chia sẻ NAT qua iptables gọn nhẹ — chạy cả Android 10+, không cần Gỡ lỗi USB';

  @override
  String get tetherModeProxyLanDesc =>
      'Không cần quyền hệ thống — thiết bị khác kết nối qua Proxy HTTP/SOCKS5';

  @override
  String get hotspotBandLabel => 'Băng tần phát';

  @override
  String get hotspotBand2Ghz => '2.4 GHz (Tương thích rộng)';

  @override
  String get hotspotBand5Ghz => '5 GHz (Tốc độ cao)';

  @override
  String get hotspotBandDual => '2.4 & 5 GHz (Băng tần kép)';

  @override
  String get hotspotBand6Ghz => '6 GHz (Wi-Fi 6E)';

  @override
  String get hotspotSecurityLabel => 'Bảo mật Wi-Fi';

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
      'Tốc độ cao hơn và độ trễ thấp hơn cho thiết bị hỗ trợ Wi-Fi 6';

  @override
  String get privilegeAutoGrantAllTitle => 'Tự cấp quyền đặc biệt 1 chạm';

  @override
  String get privilegeAutoGrantAllDesc =>
      'Cấp ngay WRITE_SECURE_SETTINGS & Truy cập sử dụng qua Root / ADB / Shizuku';

  @override
  String get privilegeAutoGrantDone => 'Các quyền đặc biệt đã được cấp đầy đủ';

  @override
  String get privilegeCapSoftApTitle =>
      'Đổi tên Wi-Fi, Băng tần 2.4/5GHz & Wi-Fi 6';

  @override
  String get privilegeCapSoftApReady =>
      'Sẵn sàng (Root · ADB · Shizuku · Android 11+)';

  @override
  String get privilegeCapSoftApLocked =>
      'Cần Root, ADB hoặc Shizuku trên Android 11+';

  @override
  String get privilegeCapMitmCaTitle => 'Cài chứng chỉ MITM System CA';

  @override
  String get privilegeCapMitmCaRoot =>
      'Sẵn sàng (Chỉ Root · Chế độ chuyên gia)';

  @override
  String get privilegeCapMitmCaLocked =>
      'Chỉ hỗ trợ Root (su) — ADB / Shizuku không cài được System CA';

  @override
  String get privilegeAndroidPermsSection => 'Quyền Android hệ thống';

  @override
  String get privilegePermGranted => 'Đã cấp';

  @override
  String get privilegePermMissing => 'Chưa cấp';

  @override
  String get privilegePermBatteryTitle => 'Không hạn chế pin';

  @override
  String get privilegePermBatteryDesc =>
      'Giữ VPN, tự đổi node, Phát Wi-Fi qua đêm và Cảnh báo Ngân hàng chạy bền';

  @override
  String get privilegePermNotifTitle => 'Thông báo';

  @override
  String get privilegePermNotifDesc =>
      'Nút đổi node nhanh, cảnh báo Ngân hàng, ghép mã ADB 6 số & báo máy lạ';

  @override
  String get privilegePermUsageTitle =>
      'Truy cập dữ liệu sử dụng (Cảnh báo Bank)';

  @override
  String get privilegePermUsageDesc =>
      'Nhận biết lúc mở app Ngân hàng để tự cảnh báo hoặc tự ẩn Gỡ lỗi';

  @override
  String get privilegePermLocationTitle => 'Vị trí (đọc tên Wi-Fi)';

  @override
  String get privilegePermLocationDesc =>
      'Chỉ cần nếu bật Tự động VPN theo tên Wi-Fi (SSID)';

  @override
  String get privilegePermOtaTitle =>
      'Cài đặt ứng dụng không rõ nguồn gốc (OTA)';

  @override
  String get privilegePermOtaDesc =>
      'Cho phép cập nhật APK trực tiếp trong ứng dụng';

  @override
  String get privilegePermOemBgTitle => 'Chạy nền theo hãng máy (OEM)';

  @override
  String get privilegePermOemBgDesc =>
      'Tắt trình tiết kiệm pin của hãng để không bị giết VPN / Hotspot';

  @override
  String get tetherLanAndPermissions => 'Proxy LAN & Quyền';

  @override
  String get bankAdvancedFlagsSection => 'Mức độ ẩn & Cờ hệ thống';

  @override
  String get bankQuickTileHint =>
      'Mẹo: ghim ô Bảo vệ Ngân hàng lên thanh Cài đặt nhanh để ẩn/hiện 1 chạm trước khi chuyển khoản.';

  @override
  String get networkDoctorTitle => 'Bác sĩ mạng';

  @override
  String get networkDoctorDesc =>
      'Điểm sức khỏe, tự sửa 1 chạm, đo tốc độ, kiểm tra rò rỉ & bảo mật';

  @override
  String get serviceUnlockCheckTitle => 'Kiểm tra mở khóa Web & dịch vụ';

  @override
  String get serviceUnlockCheckDesc =>
      'Kiểm tra truy cập Google, YouTube, TikTok, ChatGPT, GitHub & dịch vụ';

  @override
  String get privacySafetyTitle => 'Quyền riêng tư & An toàn';

  @override
  String get privacySafetyDesc =>
      'Ẩn IP, chống chụp màn hình, bảo vệ 1 thiết bị & Kill Switch';

  @override
  String get singleDeviceGuardLockedTip =>
      'Đang khóa khi bật Bảo vệ tài khoản 1 thiết bị để tránh đổi IP ngoài ý muốn.';

  @override
  String get singleDeviceGuardDisabledTip =>
      'Đã tắt Bảo vệ 1 thiết bị và khôi phục nguyên trạng cài đặt trước đó.';

  @override
  String get trafficLiveTab => 'Trực tiếp';

  @override
  String get trafficHistoryTab => 'Lịch sử';

  @override
  String get trafficRecordingTitle => 'Cài đặt ghi lưu lượng (2 mức)';

  @override
  String get trafficTierLightTitle => 'Mức 1 · Ghi tổng ngày nhẹ';

  @override
  String get trafficTierLightDesc =>
      'Tốn rất ít pin; dùng cho biểu đồ tổng ngày và dự báo 30 ngày';

  @override
  String get trafficTierDeepTitle => 'Mức 2 · Phân tích sâu SQLite';

  @override
  String get trafficTierDeepDesc =>
      'Ghi cả proxy + direct theo app/miền/node (tự bật tìm tiến trình)';

  @override
  String get trafficSourceLiveHint =>
      'Số liệu phiên đang mở · đặt lại khi thoát app';

  @override
  String get trafficSourceHistoryHint =>
      'Nguồn: SQLite (proxy + direct) kèm dự báo 30 ngày';

  @override
  String get proxySettingsTitle => 'Cài đặt Proxy';

  @override
  String get autoFailoverLockedLabel => 'Tự đổi node: Đang khóa (1 thiết bị)';

  @override
  String get autoFailoverOnLabel => 'Tự đổi node: Bật';

  @override
  String get accessQuickExcludeBanks => 'Loại trừ nhanh App Ngân hàng VN';

  @override
  String get quickControlTitle => 'Điều khiển nhanh';

  @override
  String get quickControlDpiTitle => 'Chế độ mạng & DPI';

  @override
  String get quickControlHotspotTitle => 'Phát Wi-Fi VPN';

  @override
  String get quickControlHotspotLanTitle => 'Wi-Fi & Proxy LAN';

  @override
  String get quickControlBankTitle => 'Bảo vệ Bank';

  @override
  String get quickControlDoctorTitle => 'Bác sĩ mạng';

  @override
  String get modeExplainRule =>
      'Chia thông minh: trong nước & LAN đi thẳng, còn lại qua VPN';

  @override
  String get modeExplainGlobal =>
      'Toàn bộ lưu lượng qua node đang chọn (tốt nhất cho SIM 0đ)';

  @override
  String get modeExplainDirect =>
      'Mọi kết nối đi thẳng mạng gốc, tạm không qua node VPN';

  @override
  String get onboardingTitle => 'Bắt đầu nhanh trong 3 bước';

  @override
  String get onboardingStep1Title => '1. Thêm hồ sơ, Portal hoặc WARP Free';

  @override
  String get onboardingStep2Title => '2. Chọn chế độ 4G 0đ hoặc Tiêu chuẩn';

  @override
  String get onboardingStep3Title => '3. Chạm nút Kết nối ở trên';

  @override
  String get trayAutoDecoySni => 'Chống DPI (Decoy SNI)';

  @override
  String get trayAllowLan => 'Chia sẻ Proxy LAN';

  @override
  String get profileSubDetails => 'Gói cước, đếm ngược & định mức ngày';

  @override
  String get decoyMethodHex => 'hex (Gói mồi hex tùy chỉnh)';

  @override
  String get dpiHexPayloadLabel => 'Chuỗi hex gói mồi';

  @override
  String get dpiHexInvalidTip =>
      'Chuỗi hex phải hợp lệ, độ dài chẵn và lớn hơn 5 byte.';

  @override
  String get dpiDropModeLabel => 'Chế độ rớt gói mồi';

  @override
  String get dpiDropModeAuto => 'Tự động (TTL theo hop / dự phòng)';

  @override
  String get dpiDropModeIpOpt => 'IP Options (Tiêu đề IPv4)';

  @override
  String get dpiDropModeMd5 => 'Chữ ký TCP MD5';

  @override
  String get dpiPresetRowLabel => 'Cấu hình nhanh phân mảnh DPI';

  @override
  String get dpiPresetFastMerge => 'Nhanh 0ms (Merge)';

  @override
  String get dpiPresetBalanced => 'Cân bằng (50-100B)';

  @override
  String get dpiPresetAggressive => 'Chặn gắt (10-20B + Raw TCP)';

  @override
  String get dpiRawTcpSplitTitle => 'Tách TCP thô (HTTP/WS không TLS)';

  @override
  String get dpiRawTcpSplitDesc =>
      'Tách nhỏ gói TCP đầu tiên cho node HTTP/WS cổng 80 và Snell không TLS';

  @override
  String get dpiFragmentLengthLabel => 'Độ dài mảnh (byte)';

  @override
  String get dpiFragmentIntervalLabel => 'Khoảng nghỉ mảnh (ms)';

  @override
  String get smartGroupUpgradeTitle => 'Tự nâng cấp nhóm Smart (Đua song song)';

  @override
  String get smartGroupUpgradeDesc =>
      'Chuyển nhóm url-test và fallback sang Smart kèm đua song song khác IP máy chủ';

  @override
  String get smartGroupUpgradeLockedDesc =>
      'Tạm khóa khi Bảo vệ 1 thiết bị đang bật để tránh nhảy nhiều node đồng thời';

  @override
  String get smartGroupUpgradeEnabledTip =>
      'Đã bật tự nâng cấp nhóm Smart và đua song song đa IP.';

  @override
  String get smartGroupUpgradeDisabledTip => 'Đã tắt tự nâng cấp nhóm Smart.';

  @override
  String get warpModeSheetTitle => 'Chọn chế độ Cloudflare WARP';

  @override
  String get warpModeSheetSubtitle => 'Giao thức & chống chặn nhà mạng';

  @override
  String get warpModeWireguardTitle => 'WireGuard chuẩn';

  @override
  String get warpModeWireguardDesc =>
      'Nhanh, nhẹ và tương thích rộng nhất qua UDP';

  @override
  String get warpModeAmneziaTitle => 'AmneziaWG (Chống chặn UDP)';

  @override
  String get warpModeAmneziaDesc =>
      'Chèn gói nhiễu trước bắt tay WireGuard để vượt lọc DPI UDP nhà mạng';

  @override
  String get warpModeMasqueTitle => 'MASQUE (HTTP/3 + H2 443)';

  @override
  String get warpModeMasqueDesc =>
      'Giả dạng HTTPS 443 kèm dự phòng HTTP/2 TCP cho mạng chặn UDP gắt';

  @override
  String get ipHunterSectionTitle => 'Săn IP 4G/0đ tự động';

  @override
  String get ipHunterSectionFooter =>
      'Tự động đổi IP 4G tối đa 10 vòng (lùi thời gian 3s–300s) tới khi trúng một đầu IP mục tiêu.';

  @override
  String get ipHunterCurrentIpLabel => 'IP 4G hiện tại';

  @override
  String get ipHunterPrefixesLabel => 'Đầu IP mục tiêu';

  @override
  String get ipHunterRootRadioTitle => 'Root khởi động lại radio (Giữ Hotspot)';

  @override
  String get ipHunterRootRadioDesc =>
      'Chỉ khởi động lại com.android.phone (UID 1001), không làm rớt Wi-Fi, Bluetooth hay Hotspot';

  @override
  String get ipHunterAirplaneModeTitle =>
      'Dùng chế độ Máy bay (khi không Root)';

  @override
  String get ipHunterAirplaneModeDesc =>
      'Tắt để chỉ bật/tắt dữ liệu di động; bật để xoay chế độ Máy bay qua ADB/Shizuku';

  @override
  String get ipHunterStartButton => 'Bắt đầu săn IP';

  @override
  String get ipHunterStopButton => 'Dừng ngay';

  @override
  String get ipHunterIdleStatus => 'Chưa chạy';

  @override
  String ipHunterRunningStatus(int round, int maxRounds) {
    return 'Đang săn vòng $round/$maxRounds...';
  }

  @override
  String ipHunterWaitingStatus(int round, int maxRounds, int seconds) {
    return 'Vòng $round/$maxRounds · thử lại sau ${seconds}s';
  }

  @override
  String ipHunterMatchedStatus(String prefix) {
    return 'Đã trúng đầu $prefix';
  }

  @override
  String get ipHunterNeedPrivilegeShort => 'Cần ADB / Shizuku / Root';

  @override
  String get ipHunterEmptyPrefixesTip =>
      'Nhập ít nhất một đầu IP mục tiêu (vd: 10.;100.64.;171.224.).';

  @override
  String ipHunterMatchedTip(String ip, String prefix) {
    return 'Đã săn trúng IP 4G $ip (khớp đầu $prefix).';
  }

  @override
  String get ipHunterNeedPrivilegeTip =>
      'Cần bật Gỡ lỗi không dây ADB, Shizuku hoặc Root để tự đổi IP 4G.';

  @override
  String ipHunterExhaustedTip(int maxRounds) {
    return 'Đã hết $maxRounds vòng săn nhưng chưa trúng đầu IP mục tiêu.';
  }

  @override
  String get oomGuardRootTitle => 'Chống LMK giết nền (Root)';

  @override
  String get oomGuardRootDesc =>
      'Giữ oom_score_adj ở mức -1000 khi sáng màn hình để Android không giết lõi VPN (chỉ ghi khi bị trôi, không spam Magisk)';

  @override
  String get autoVpnStandbyOnWifi =>
      'Chờ không định tuyến trên Wi-Fi (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      'Giữ phiên VPN ở trạng thái nghỉ không chiếm route mặc định khi về Wi-Fi tin cậy thay vì tắt hẳn dịch vụ VPN';

  @override
  String get proxyGroupHighTimeoutTip =>
      'Nhóm có nhiều nút quá hạn — chạm để đo lại độ trễ';

  @override
  String get certPinSha256 => 'Ghim chứng chỉ TLS (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      'Nhập đúng mã vân tay SHA-256 gồm 64 ký tự hex (cho phép dấu hai chấm hoặc tiền tố sha256:).';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return 'Trùng dải địa chỉ Fake-IP ($pool).';
  }

  @override
  String get tetherModeSelectorTitle => 'Chọn chế độ phát mạng';

  @override
  String get tetherModeWifiTransparentTitle =>
      'Wi-Fi Trong Suốt (ADB / Shizuku)';

  @override
  String get tetherModeWifiTransparentDesc =>
      'Máy khác bắt Wi-Fi là dùng VPN ngay, không cần cài đặt';

  @override
  String get tetherModeWifiRootTitle => 'Wi-Fi Toàn Quyền (Root)';

  @override
  String get tetherModeWifiRootDesc =>
      'Phát Wi-Fi chuẩn hệ thống bằng quyền Root, siêu ổn định';

  @override
  String get tetherModeProxyTitle => 'Phát Proxy LAN (Không cần Root/ADB)';

  @override
  String get tetherModeProxyDesc =>
      'Chia sẻ cổng HTTP/SOCKS5 qua Wi-Fi hoặc Điểm phát sóng thường';

  @override
  String get tetherBadgeReady => 'Sẵn sàng';

  @override
  String get tetherBadgeAlwaysReady => 'Luôn sẵn sàng';

  @override
  String get tetherBadgeActive => 'Đang phát';

  @override
  String get tetherBadgeNeedAdb => 'Cần ghép ADB / Shizuku';

  @override
  String get tetherBadgeNeedRoot => 'Cần quyền Root (su)';

  @override
  String get tetherBadgeNeedAndroid11 => 'Cần Android 11+';

  @override
  String get tetherGuideAdbTitle => 'Hướng dẫn cấp quyền ADB / Shizuku';

  @override
  String get tetherGuideAdbLockedTitle =>
      'Chưa cấp quyền ADB không dây hoặc Shizuku';

  @override
  String get tetherGuideAdbSteps =>
      '1. Bật Gỡ lỗi không dây trong Cài đặt nhà phát triển.\n2. Bấm Bật thông báo tự dò mã 6 số rồi nhập mã ghép nối (hoặc nhập thủ công bên dưới).\n3. Bật Giữ cổng TCP 5555 (giữ Gỡ lỗi USB bật) để phát 4G ngay cả khi tắt Wi-Fi.';

  @override
  String tetherGuideAdbReadyBadge(String backend) {
    return 'Đã kết nối ($backend)';
  }

  @override
  String get tetherGuideAdbManage => 'Mở thiết lập quyền & chẩn đoán đầy đủ';

  @override
  String get tetherGuideLegacyTitle => 'Chế độ này cần Android 11 trở lên';

  @override
  String get tetherGuideLegacyDesc =>
      'Máy Android 10 trở xuống không hỗ trợ ADB không dây tự động. Hãy chuyển sang Wi-Fi Toàn Quyền (Root) hoặc Phát Proxy LAN bên dưới.';

  @override
  String get tetherGuideSwitchToRoot => 'Chuyển sang Wi-Fi Root';

  @override
  String get tetherGuideSwitchToProxy => 'Chuyển sang Proxy LAN';

  @override
  String get tetherGuideRootTitle => 'Quyền Root (su) & Kiểu định tuyến';

  @override
  String get tetherGuideRootLockedTitle =>
      'Chưa cấp quyền Root (su) cho FlClash';

  @override
  String get tetherGuideRootSteps =>
      '1. Đảm bảo máy đã cài Magisk, KernelSU hoặc APatch.\n2. Bấm Xin quyền Root ngay bên dưới và chọn Cho phép (Grant).\n3. Với KernelSU / APatch: mở trình quản lý Root → chọn FlClash → bật quyền Superuser rồi quay lại kiểm tra.';

  @override
  String get tetherGuideRootRequestBtn => 'Kiểm tra & Xin quyền Root ngay';

  @override
  String get tetherGuideRootReadyTitle => 'Đã cấp quyền Root (su)';

  @override
  String get tetherGuideRootEngineTitle => 'Kiểu định tuyến khi dùng Root';

  @override
  String get tetherGuideRootEngineAuto =>
      'Trong suốt (TestTun · Đếm & chặn thiết bị)';

  @override
  String get tetherGuideRootEngineIptables =>
      'iptables NAT trực tiếp (Tương thích mọi ROM)';

  @override
  String get tetherProxyGuideTitle => 'Hướng dẫn kết nối cho máy khác';

  @override
  String get tetherProxyGuideShow =>
      'Xem hướng dẫn cài đặt theo từng hệ máy (iPhone, Android, PC)';

  @override
  String get tetherProxyGuidePrepSteps =>
      'Bước 1: Bật Điểm phát sóng Wi-Fi của máy này (hoặc nối chung 1 mạng Wi-Fi).\nBước 2: Bật công tắc Phát Proxy LAN bên dưới để lấy IP & Cổng.\nBước 3: Chọn loại thiết bị cần bắt mạng ngay dưới đây:';

  @override
  String get tetherProxyPlatformIos => 'iPhone / iPad';

  @override
  String get tetherProxyPlatformAndroid => 'Android';

  @override
  String get tetherProxyPlatformDesktop => 'Windows / macOS';

  @override
  String get tetherProxyPlatformApps => 'App / HTTP & SOCKS5';

  @override
  String tetherProxyStepsIos(String host, int port) {
    return 'Cài đặt → Wi-Fi → chạm biểu tượng (i) cạnh mạng Wi-Fi → Định cấu hình Proxy → Thủ công → nhập Máy chủ: $host, Cổng: $port → Lưu.';
  }

  @override
  String tetherProxyStepsAndroid(String host, int port) {
    return 'Cài đặt → Wi-Fi → chạm giữ mạng Wi-Fi → Sửa đổi mạng → Tùy chọn nâng cao → Proxy: Thủ công → nhập Máy chủ: $host, Cổng: $port → Lưu.';
  }

  @override
  String tetherProxyStepsDesktop(String host, int port, String httpUrl) {
    return 'Mở Cài đặt Proxy hệ thống trên Windows / macOS → bật Proxy thủ công → nhập Máy chủ: $host, Cổng: $port (hoặc URL $httpUrl).';
  }

  @override
  String tetherProxyStepsApps(int port, String httpUrl, String socksUrl) {
    return 'Hỗ trợ đồng thời cả HTTP và SOCKS5 trên cùng cổng $port:\n• HTTP: $httpUrl\n• SOCKS5: $socksUrl';
  }

  @override
  String get tetherProxyConfigTitle => 'Cấu hình Proxy LAN đa chuyên dụng';

  @override
  String get tetherProxyHttpUrl => 'Địa chỉ HTTP Proxy';

  @override
  String get tetherProxySocksUrl => 'Địa chỉ SOCKS5 Proxy';

  @override
  String get tetherProxyAuthHint =>
      'Bật mật khẩu xác thực để người lạ chung Wi-Fi không dùng ké VPN';

  @override
  String get tetherConfigSectionTitle => 'Cấu hình phát mạng chuyên dụng';

  @override
  String get tetherSoftApConfigTitle => 'Tên Wi-Fi, Mật khẩu, 2.4/5GHz & Mã QR';

  @override
  String get tetherSoftApConfigDesc =>
      'Chỉnh SSID, mật khẩu, băng tần 2.4GHz / 5GHz / Wi-Fi 6 và quét mã QR';

  @override
  String get tetherLockedToggleAdb =>
      'Cần ghép ADB không dây hoặc Shizuku để bật — chạm để xem hướng dẫn';

  @override
  String get tetherLockedToggleRoot =>
      'Cần cấp quyền Root (su) để bật — chạm để xin quyền ngay';

  @override
  String get tetherLockedToggleLegacy =>
      'Chế độ này cần Android 11+ — chạm để chuyển sang Root hoặc Proxy LAN';

  @override
  String get tetherLockedFeatureNeedPriv =>
      'Cần quyền ADB/Shizuku hoặc Root — chạm để cấp quyền';

  @override
  String get tetherLockedFeatureNeedAndroid11 =>
      'Cần Android 11+ kèm ADB/Shizuku hoặc Root';

  @override
  String get tetherRootToggleTitle => 'Bật phát Wi-Fi Root';

  @override
  String get tetherProxyToggleTitle => 'Bật phát Proxy LAN';

  @override
  String tetherToolsSubtitleProxyOn(int port) {
    return 'Đang bật Proxy LAN · cổng $port';
  }

  @override
  String get tetherToolsSubtitleRootOn =>
      'Đang phát Wi-Fi Root · chạm để quản lý';

  @override
  String get tetherToolsSubtitleOverview =>
      'Wi-Fi ADB/Shizuku · Root · Proxy LAN';

  @override
  String get tetherToolsSubtitleWifiOn =>
      'Đang phát Wi-Fi Hotspot · chạm để quản lý';

  @override
  String get tetherProxyNeedsVpnBadge => 'Tạm dừng · VPN tắt';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN đang tắt — bật VPN để mở cổng :$port';
  }

  @override
  String get tetherProxyStartVpnNow => 'Bật VPN để kích hoạt Proxy LAN';

  @override
  String get carrierDoctorPortsGeneralData =>
      'Đang có data 4G/5G nền (TLS 443 & HTTP 80 thông — không cần host 0đ riêng)';

  @override
  String get configApplyFailedTip => 'Không thể áp dụng thay đổi cấu hình';

  @override
  String get tetherProxyHeroSection => 'Phát Proxy LAN (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => 'Trạng thái quyền & Kết nối';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip =>
      'Đã bật chế độ chờ phát VPN — kéo thanh máy bật Điểm phát sóng khi cần chia sẻ';

  @override
  String get tetherWaitHotspotSharingTip =>
      'Đã bọc VPN vào Điểm phát sóng Wi-Fi đang bật';

  @override
  String get tetherWaitHotspotDisabledTip => 'Đã tắt chế độ chờ phát VPN';

  @override
  String get tetherWaitHotspotIdleDesc =>
      'Bật sẵn chế độ chờ không tự phát Wi-Fi — tự bọc VPN khi bạn kéo thanh máy bật Điểm phát sóng';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      'Sẵn sàng · Kéo thanh trạng thái bật Điểm phát sóng Wi-Fi của máy để tự phát VPN';

  @override
  String get tetherWaitHotspotWaitingVpnDesc =>
      'Đã chờ sẵn · Bật VPN rồi kéo thanh máy bật Điểm phát sóng để chia sẻ';

  @override
  String get tetherWaitHotspotNeedPermDesc =>
      'Đang chờ quyền — mở Quyền hệ thống để kích hoạt lại';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      'Tạm dừng khi Ẩn gỡ lỗi · Sẽ tự mở lại chế độ chờ khi bật gỡ lỗi (không tự phát Wi-Fi)';

  @override
  String get tetherStartSystemHotspotNowTitle =>
      'Bật Điểm phát sóng Wi-Fi ngay';

  @override
  String get tetherStartSystemHotspotNowDesc =>
      'Mở nhanh Điểm phát sóng của máy và tự gắn VPN ngay';

  @override
  String tetherReqSectionTitle(int met, int total) {
    return 'Điều kiện để bật ($met/$total)';
  }

  @override
  String tetherReqAllReady(int met, int total) {
    return 'Đã đủ điều kiện ($met/$total)';
  }

  @override
  String get tetherReqBlockedPrefix => 'Cần hoàn tất trước';

  @override
  String get tetherReqSdkTitle => 'Android 11 trở lên';

  @override
  String get tetherReqSdkMet => 'Thiết bị hỗ trợ đầy đủ';

  @override
  String get tetherReqSdkUnmet =>
      'Máy chạy Android 10 — hãy chuyển sang Root hoặc Proxy LAN';

  @override
  String get tetherReqPrivTitle => 'Quyền hệ thống (ADB / Shizuku / Root)';

  @override
  String tetherReqPrivMet(String backend) {
    return 'Đã sẵn sàng qua $backend';
  }

  @override
  String get tetherReqPrivUnmet =>
      'Ghép ADB không dây, bật Shizuku hoặc cấp Root ở hướng dẫn phía trên';

  @override
  String get tetherReqRootTitle => 'Quyền Root (su)';

  @override
  String get tetherReqRootMet => 'Đã cấp quyền Root (su)';

  @override
  String get tetherReqRootUnmet =>
      'Chưa cấp quyền Root — bấm để kiểm tra & cấp quyền';

  @override
  String get tetherReqBankTitle => 'Không bị Ẩn gỡ lỗi Ngân hàng chặn';

  @override
  String get tetherReqBankMet => 'Không bị Ẩn gỡ lỗi chặn';

  @override
  String get tetherReqBankUnmet =>
      'Đang ẩn gỡ lỗi Ngân hàng — bật lại gỡ lỗi hoặc chuyển chế độ Giữ Gỡ lỗi USB';

  @override
  String get tetherReqVpnTitle => 'Kết nối VPN đang chạy';

  @override
  String get tetherReqVpnMet => 'Đường hầm VPN đang hoạt động';

  @override
  String get tetherReqVpnUnmet => 'Cần bật VPN trước để bọc lưu lượng chia sẻ';

  @override
  String get tetherReqLanTitle => 'Điểm phát sóng thường hoặc chung Wi-Fi';

  @override
  String tetherReqLanMet(String endpoint) {
    return 'Máy khác kết nối qua $endpoint';
  }

  @override
  String get tetherReqLanUnmet =>
      'Bật Điểm phát sóng thường trên máy (không cần Root/ADB) hoặc nối chung Wi-Fi';

  @override
  String get tetherReqActionFix => 'Thiết lập';

  @override
  String get tetherReqActionStartVpn => 'Bật VPN';

  @override
  String get tetherReqActionOpenHotspot => 'Mở Điểm phát';

  @override
  String get tetherSwitchedToProxyDisarmedTip =>
      'Đã tắt Chờ phát Wi-Fi (ADB/Root) để dùng Proxy LAN — bật Điểm phát sóng thường sẽ không nhảy sang ADB';

  @override
  String get tetherBadgeWaiting => 'Đang chờ phát';

  @override
  String get tetherBadgePausedBank => 'Tạm dừng · Ẩn Bank';

  @override
  String quickControlHotspotWaiting(String mode) {
    return 'Chờ phát · $mode';
  }

  @override
  String quickControlHotspotProxyOn(int port) {
    return 'Proxy LAN · :$port';
  }

  @override
  String get quickControlHotspotProxyOff => 'Proxy LAN · Chưa bật';

  @override
  String get quickControlHotspotNeedSetup => 'Cần thiết lập quyền';

  @override
  String get tetherStatusWaitingLanIp => 'Đang chờ địa chỉ LAN';

  @override
  String get tetherBadgeNeedLocalNet => 'Cần quyền Mạng cục bộ';

  @override
  String get tetherReqLocalNetTitle => 'Quyền Mạng cục bộ';

  @override
  String get tetherReqLocalNetMet =>
      'Đã cho phép kết nối thiết bị trong LAN / Điểm phát sóng';

  @override
  String get tetherReqLocalNetUnmet =>
      'Android 17 chặn lưu lượng proxy LAN cho tới khi cấp quyền này';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      'Quyền Mạng cục bộ đang bị chặn. Hãy bật trong Thông tin ứng dụng -> Quyền -> Mạng cục bộ.';

  @override
  String get tetherProxyWaitIpGuideHint => '<IP điểm phát sóng/Wi-Fi>';

  @override
  String get tetherWaitHotspotArmFailedTip =>
      'Không thể bật chế độ chờ điểm phát sóng. Hãy kiểm tra quyền và thử lại.';

  @override
  String get tetherVpnNotReadyTip =>
      'VPN đang khởi động hoặc ở chế độ Chờ. Vui lòng kết nối VPN xong trước khi bật Proxy LAN.';

  @override
  String get adbPairedReconnectStatus => 'Đã ghép nối · Sẵn sàng kết nối lại';

  @override
  String get tetherGuideAdbPairedDesc =>
      'ADB đã ghép nối và sẽ tự kết nối lại khi bạn bật chia sẻ điểm phát sóng hoặc chạm để quản lý.';

  @override
  String get aboutForkEdition => 'Bản Fork Việt';

  @override
  String get aboutPortalTitle => 'Cổng tải chính thức';

  @override
  String get aboutReleasesTitle => 'Phát hành & nhật ký';

  @override
  String get aboutReportIssueTitle => 'Báo lỗi & góp ý';

  @override
  String get aboutCopyDiagnostics => 'Sao chép thông tin chẩn đoán';

  @override
  String get aboutSystemSection => 'Bản dựng & môi trường';

  @override
  String get aboutVersionBuild => 'Phiên bản & mã dựng';

  @override
  String get aboutPlatformArch => 'Nền tảng & kiến trúc';

  @override
  String get aboutCoreEngine => 'Nhân xử lý';

  @override
  String get aboutReleaseVerify => 'Xác thực phát hành';

  @override
  String get aboutOtaIntegrity => 'Xác thực SHA-256 & TLS';

  @override
  String get aboutCoreConnected => 'Đang chạy';

  @override
  String get aboutCoreConnecting => 'Đang khởi chạy';

  @override
  String get aboutCoreIdle => 'Chờ kết nối';

  @override
  String get aboutCoreSeparate => 'Tiến trình riêng';

  @override
  String get aboutCoreEmbedded => 'Tích hợp JNI';

  @override
  String get aboutInstallSetup => 'Bản cài đặt';

  @override
  String get aboutInstallPortable => 'Bản chạy ngay';

  @override
  String get aboutInstallApk => 'Gói APK';

  @override
  String get aboutInstallBundle => 'Gói ứng dụng';

  @override
  String get aboutMaintainerRole =>
      'Duy trì bản Fork, Smart Hub & phát hành đa nền tảng';

  @override
  String get aboutUpstreamRole =>
      'Dự án FlClash gốc, nhân Concord & giao diện Prism UI';

  @override
  String get aboutTapToCopyHint => 'Chạm để sao chép';

  @override
  String get aboutOpenDeveloperMode => 'Mở chế độ nhà phát triển';

  @override
  String get aboutFooterNote =>
      'Mã nguồn mở GNU GPL-3.0 · Miễn phí & không quảng cáo';

  @override
  String get aboutQuickPortal => 'Trang tải';

  @override
  String get aboutQuickChangelog => 'Nhật ký';

  @override
  String get aboutQuickCopy => 'Sao chép';

  @override
  String get subQrTitle => 'Thẻ QR gói đăng ký';

  @override
  String get subQrSubtitle => 'Lưu ảnh thẻ QR đẹp kèm tên gói sub';

  @override
  String get subQrBadge => 'GÓI SUBSCRIPTION';

  @override
  String get subQrThemeLight => 'Sáng';

  @override
  String get subQrThemeDark => 'Tối';

  @override
  String get subQrThemeAccent => 'Chủ đề';

  @override
  String get subQrShowHost => 'Hiện tên miền';

  @override
  String get subQrShowPlan => 'Hiện dung lượng & hạn';

  @override
  String get subQrEmbedName => 'Nhúng tên vào mã QR';

  @override
  String get subQrEditName => 'Sửa tên trên thẻ';

  @override
  String get subQrSaveImage => 'Lưu ảnh QR';

  @override
  String get subQrSaveFile => 'Lưu thành tệp';

  @override
  String subQrSavedGallery(String location) {
    return 'Đã lưu thẻ QR vào Thư viện ($location)';
  }

  @override
  String get subQrSavedFile => 'Đã lưu ảnh thẻ QR thành công';

  @override
  String get subQrSaveFailed => 'Không thể lưu ảnh thẻ QR';

  @override
  String get subQrScanHint =>
      'Quét bằng FlClash hoặc ứng dụng Clash để nhập gói';

  @override
  String get subQrScanHintNamed => 'Liên kết Clash · Đính kèm tên gói';

  @override
  String get subQrTrafficLabel => 'Dung lượng';

  @override
  String get subQrExpireLabel => 'Hạn dùng';

  @override
  String get subQrUnlimited => 'Không giới hạn';

  @override
  String get subQrNameHint => 'Tên gói hiển thị trên thẻ QR';
}
