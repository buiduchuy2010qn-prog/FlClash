# Changelog

Modified fork maintained by **Bùi Đức Huy (`@buiduchuy2010qn-prog`)** under GNU GPL-3.0 (see [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).

## v0.9.104 (2026-12-31)

- Thêm tính năng Thẻ QR gói đăng ký kèm tên gói sub nổi bật, tên miền sạch không lộ khóa bí mật, dải dung lượng cùng hạn sử dụng và 3 giao diện thẻ chọn trực tiếp (Sáng, Tối, Chủ đề) với nền mã QR trắng chuẩn quét nhanh.
- Hỗ trợ xuất ảnh thẻ QR PNG độ nét cao 3x với tên tệp tự đặt theo tên gói sub: lưu thẳng vào Thư viện ảnh Pictures/FlClash trên Android 10 trở lên không cần cấp quyền bộ nhớ (kèm tùy chọn lưu thành tệp), hoặc lưu trực tiếp trên Windows, macOS và Linux.
- Cho phép tùy chỉnh tên in trên thẻ QR, bật tắt hiển thị tên miền, dung lượng, tùy chọn nhúng tên gói vào liên kết Clash URI và mở nhanh từ cả menu Hồ sơ lẫn màn hình Chi tiết gói đăng ký trên đủ 8 ngôn ngữ.

## v0.9.103 (2026-12-31)

- Nâng cấp toàn diện màn hình Giới thiệu theo ngôn ngữ Prism UI: thẻ Hero nổi tự thích ứng 2 cột trên máy tính và 1 cột trên điện thoại, hiển thị trực tiếp phiên bản, nền tảng kiến trúc, nhân Concord Rust, giấy phép GPL-3.0 và nút mở nhanh Chế độ nhà phát triển.
- Bổ sung thanh Bento trạng thái trực tiếp (trạng thái nhân Concord, kênh OTA xác thực SHA-256, mã bản dựng cùng dạng gói cài đặt) và cụm thao tác nhanh mở Cổng tải chính thức, Nhật ký thay đổi và Sao chép thông tin chẩn đoán chỉ với 1 chạm.
- Thêm khu vực Bản dựng và Môi trường hỗ trợ chạm sao chép từng thông số, hiển thị dấu vân tay chữ ký Android V2 SHA-256 để đối chiếu tính toàn vẹn gói phát hành, đồng thời cập nhật đầy đủ liên kết dự án fork, trang tải, báo lỗi và ghi công minh bạch trên đủ 8 ngôn ngữ.

## v0.9.102 (2026-12-30)

- Khắc phục triệt để xung đột Ẩn gỡ lỗi Ngân hàng chế độ giữ điểm phát Wi-Fi với bộ phát Hotspot, chặn rò IP trên máy Root ở chế độ tự gắn testtun, bảo toàn trạng thái Ẩn gỡ lỗi khi khôi phục chưa xác minh xong, đồng thời sửa lỗi đua lệnh cài đặt OTA, khóa cặp khóa RSA khi ghép đôi ADB và độ chính xác bộ đếm thiết bị điểm phát sóng.
- Hoàn thiện đồng bộ và hoàn tác trên Trung tâm thông minh và Chia sẻ VPN: xóa sạch chế độ chia sẻ ưa thích khi hủy, tự khôi phục lựa chọn khi áp dụng cấu hình Proxy LAN hoặc Chờ phát Wi-Fi thất bại, bắt lỗi đồng bộ trên toàn bộ bảng cấu hình, bảo toàn tính nhất quán khi khôi phục sao lưu chế độ gộp và chỉ báo xanh Proxy LAN máy tính khi VPN đang chạy.
- Tăng cường bảo mật cập nhật OTA và lõi ứng dụng: khóa xác thực TLS cùng danh sách tên miền HTTPS chính chủ cho Cổng kiểm tra phiên bản, kiểm tra lại mã băm SHA-256 và chữ ký số ngay trước khi cài gói cập nhật, đồng bộ danh sách cách ly lỗi chuyển mạch và chuẩn hóa vòng đời hồ sơ bảo mật.
- Gia cố lõi Concord và dịch vụ nền: chặn chèn tiêu đề CRLF trên HTTP proxy, chuyển đổi TUN hai pha có hoàn tác an toàn, đóng sạch phiên UDP SOCKS5 và ShadowQUIC tránh rò tài nguyên, không lưu đệm kết quả DNS lỗi tạm thời và siết chặt quyền sở hữu ACL cùng chống đua ghi tệp thực thi cho dịch vụ nền Windows.

## v0.9.101 (2026-12-28)

- Siết chặt đồng bộ chế độ chia sẻ giữa giao diện và Android Native: phản hồi đúng kết quả ghi thực tế từ bộ nhớ, chặn bật Proxy LAN hoặc bật chế độ chờ Wi-Fi nếu bước lưu chế độ thất bại hoặc quá hạn.
- Xử lý triệt để các tình huống hủy hoặc quá hạn khi bật Proxy LAN: tự động xóa khóa tạm khi chưa có lựa chọn trước đó, tự khôi phục đúng lựa chọn cũ nếu lệnh ghi cũ hoàn tất muộn sau hạn 4 giây, ngăn Proxy LAN tự bật ngoài ý muốn ở lần chạy VPN sau.
- Bảo vệ lựa chọn mới khi đóng và mở lại bảng Chia sẻ VPN: gắn bộ đếm phiên bản lựa chọn dùng chung giữa các lần mở để lệnh hủy từ bảng cũ không bao giờ ghi đè lên chế độ mới chọn (như Root).
- Giữ toàn bộ các cải tiến về Proxy LAN, mã QR tự cập nhật, quyền Mạng nội bộ Android 17, đánh giá quyền ADB thống nhất và theo dõi VPN Standby trực tiếp trên Quick Control.

## v0.9.100 (2026-12-28)

- Hoàn thiện Proxy LAN và mã QR trực tiếp: tự động cập nhật ngay khi đổi Wi-Fi hoặc điểm phát sóng, giữ đúng IP gateway người dùng đã chọn, ẩn hoàn toàn nút sao chép và QR khi mất mạng, đang áp dụng cấu hình hoặc chưa xác minh quyền Mạng nội bộ trên Android 17.
- Chặn triệt để các lỗi đua trạng thái khi bật Proxy LAN: hủy thao tác sạch khi dừng VPN, chuyển sang chế độ khác, mất quyền hoặc VPN rơi sang Standby; không tự khởi động lại VPN, không tự mở xin quyền sau khi hủy và không ghi nhầm chế độ khiến LAN tự bật ở lần chạy VPN sau.
- Thống nhất đánh giá quyền ADB giữa màn hình chính Quick Control, thẻ Điều kiện, bộ chọn chế độ và cấu hình SoftAP: phân biệt rõ ADB chỉ mới ghép đôi với đã kết nối, giữ chế độ chờ ở trạng thái nhắc kết nối lại nhưng vẫn cho phép bấm thử kết nối lại.
- Cập nhật trạng thái Proxy LAN và VPN Standby trực tiếp trên Quick Control mà không cần thoát ra vào lại ứng dụng, đặt giới hạn thời gian rõ ràng cho bước dò VPN 8 giây và bước lưu chế độ chia sẻ 4 giây, và xử lý bất đồng bộ xóa cache rule provider tránh lỗi chập chờn.

## v0.9.99 (2026-12-27)

- Sửa lỗi văng ứng dụng khi hủy cài đặt cập nhật OTA trên Android, khắc phục mất xác nhận quyền Root sau khi mở lại app hoặc khởi động lại máy, và giữ ổn định phát Wi-Fi Root khi VPN khởi động lại.
- Nâng cấp nhân Concord cho chuyển mạng 4G và Wi-Fi: trục xuất kết nối DoH/DoH3/DoQ bị treo, sửa lỗi FakeIP và UDP NAT, chống khóa vĩnh viễn Auto-TTL 0đ khi đổi mạng, bổ sung tạm dừng TUN cho chế độ chờ Wi-Fi và tối ưu node 4G cho hồ sơ trên 4 MiB.
- Đồng bộ chế độ Chờ VPN trên Wi-Fi (Standby) và Auto-VPN: không còn ghi đè nhầm chế độ Trực tiếp, không ngắt nhầm Wi-Fi tin cậy khi đang phát Wi-Fi, và sửa tự chọn node 0đ đo ping nhóm dự phòng trước khi chuyển.
- Hoàn thiện Proxy LAN và Chia sẻ VPN: bỏ IP dự phòng 192.168.43.1 khi chưa dò ra IP thật, xác nhận VPN sẵn sàng trước khi bật cổng LAN, phân biệt rõ ADB đã kết nối với đã ghép đôi, tách riêng điều kiện quyền Mạng nội bộ trên Android 17 kèm mở thẳng Cài đặt ứng dụng.
- Gia cố Ẩn gỡ lỗi Ngân hàng (không bật nhầm Gỡ lỗi USB khi đổi chế độ, xử lý ô Cài đặt nhanh ngoài luồng chính), siết kiểm tra ghim chứng chỉ CertPinning, giữ dữ liệu cũ khi khôi phục sao lưu chế độ gộp và vá các lỗi vòng đời ở Hồ sơ, Script, Speedtest, Thống kê trực tiếp và MITM.

## v0.9.98 (2026-12-26)

- Chống chặn mở ứng dụng từ nền (BAL Android 10-16) khi bấm phím tắt Phát Wi-Fi ở Cài đặt nhanh, Thông báo VPN hoặc Widget: tự thu gọn thanh trạng thái, hiện lý do rõ ràng và mở thẳng vào Trung tâm Chia sẻ mạng (flclash://sharing) khi đang ở Proxy LAN hoặc thiếu điều kiện.
- Chặn đánh thức ngầm dịch vụ ADB khi đang chọn chế độ Proxy LAN hoặc Root, đồng thời khóa kiểm tra điều kiện cứng ngay ở tầng Android Native (chế độ đã chọn, Android 11+, Ẩn gỡ lỗi Ngân hàng, quyền thật và VPN sẵn sàng).
- Phân biệt quyền Root đã cấp thật (rootGranted) với máy chỉ có sẵn tệp su chưa bấm Cho phép, kèm thời gian chờ 15 giây để hộp thoại Magisk/KernelSU kịp hiển thị.
- Tự động làm mới trạng thái và địa chỉ IP LAN ngay lập tức khi quay lại từ Cài đặt Android, đồng bộ nút LAN ở thẻ IP nội bộ sang đúng chế độ Proxy LAN, và khắc phục lỗi tab Công cụ cùng thẻ Điều khiển nhanh báo nhầm đang phát Wi-Fi Root khi mới ở trạng thái Chờ phát.

## v0.9.97 (2026-12-25)

- Sửa lỗi chọn chế độ phát Proxy LAN nhưng khi bật điểm phát sóng hoặc bấm phím tắt phát Wi-Fi vẫn tự nhảy sang ADB: tự động tắt chế độ Chờ phát Wi-Fi (ADB/Root) và tự phát theo VPN cũ khi chuyển sang hoặc bật Proxy LAN.
- Đồng bộ phím tắt Cài đặt nhanh, thông báo VPN và widget màn hình chính theo đúng chế độ phát đã chọn (Proxy LAN, Root hoặc ADB/Shizuku), không tự chạy ADB khi đang ở Proxy LAN hoặc khi chưa đủ điều kiện.
- Bổ sung bảng Điều kiện để bật (X/Y) ngay phía trên nút phát cho cả 3 chế độ (Android 11+, quyền ADB/Shizuku/Root, Ẩn gỡ lỗi Ngân hàng, trạng thái VPN và Điểm phát sóng), khóa nút phát khi thiếu điều kiện kèm nút sửa nhanh 1 chạm.
- Hiển thị đồng nhất trạng thái Đang chờ phát, Tạm dừng Ẩn Bank, Proxy LAN kèm cổng và Cần thiết lập quyền trên cả danh sách chế độ lẫn thẻ Điều khiển nhanh ở Tổng quan.

## v0.9.96 (2026-12-25)

- Khắc phục hoàn toàn chế độ Chờ phát Wi-Fi (ADB/Shizuku testtun) trên Android 14: bỏ gọi su thừa khi Root không bật, gắn testtun ngay ở trạng thái ENABLING (0ms), xoay vòng preferTestNetworks và chỉ re-bind Wi-Fi tether 1 lần duy nhất khi điểm phát đang bật bị kẹt upstream 4G gốc.
- Ưu tiên tuyệt đối chính sách Tự tắt điểm phát nếu rớt VPN khi mất hoặc bị thu hồi VPN kể cả ở chế độ attachOnly để chặn rò 4G trực tiếp.
- Chặn nhánh tự phát Wi-Fi cũ khi đang Ẩn gỡ lỗi Ngân hàng hoặc đang tạm dừng Chờ phát Wi-Fi, bảo đảm không bao giờ tự bật Wi-Fi ngoài ý muốn khi VPN nối lại.
- Tách quyền sở hữu điểm phát Wi-Fi trong helper (hotspotOwnedByHelper) để khi tiến trình app bị dừng hoặc thoát, helper chỉ gỡ testtun chứ không tắt điểm phát do người dùng bật.
- Vá lỗi đua lệnh bất đồng bộ khi tắt Chờ phát Wi-Fi đang giữa chừng, xử lý tắt điểm phát trong 4 giây đầu sau khi gắn (DETACH_DEFERRED), hạ trạng thái Root khi áp lại iptables thất bại, hỗ trợ nút Bật Điểm phát sóng Wi-Fi ngay trên máy chỉ dùng Shizuku kèm thông báo lỗi thật, và tách khóa debounce chọn proxy theo từng profileId.

## v0.9.95 (2026-12-25)

- Ra mắt chế độ Chờ phát Wi-Fi cho cả ADB/Shizuku và Root iptables: bật sẵn trong app mà không tự phát Wi-Fi, chỉ cần kéo thanh trạng thái Android bật Điểm phát sóng là tự bọc VPN, tắt Điểm phát sóng tự về trạng thái chờ; khi bật Ẩn gỡ lỗi tự tạm dừng và khi bật lại gỡ lỗi tự mở lại chế độ chờ (không tự phát Wi-Fi).
- Củng cố Root Hotspot & ADB/Shizuku: tách nhánh attachOnly không tự bật/tắt lại Hotspot người dùng, hỗ trợ giao diện softap/ap_br trên LineageOS và Qualcomm, chống báo xanh giả khi chưa có giao diện hotspot, đọc máy khách qua helper Root hết spam Magisk và hỗ trợ tắt Root Hotspot từ ô nhanh/thông báo.
- Vá lỗi Anti-DPI chọn chế độ hex trống, sắp xếp SNI trước Decoy trên sub lớn hơn 4 MiB, hỗ trợ vless allowInsecure và trojan WS/HTTPUpgrade Host, đồng thời vá toàn diện Zero-Route Standby khi bật Always-On Lockdown và chuyển VpnService sang systemExempted cho Android 15-17.
- Sửa 5 lỗi lõi và sao lưu: ghim đúng profileId và bỏ qua phản hồi lỗi cũ khi chọn máy chủ nhanh hoặc đổi cấu hình, chuẩn hóa 3 tình huống thống kê dung lượng ngày, kiểm tra kết quả thực trước khi báo thành công ở chọn máy chủ nhanh nhất và Trung tâm thông minh, đồng thời nâng schema sao lưu Smart Hub lên v3 giữ nguyên dấu vân tay chứng chỉ và chế độ chia sẻ khi khôi phục Ghi đè từ bản sao lưu v0.9.94.
- Tinh chỉnh giao diện thực chiến trên Android: sửa cắt chữ đầu trang ở Phát mạng và Quyền hệ thống, rút ngắn tiêu đề và dropdown tránh cắt chữ, bỏ trùng dòng Ẩn gỡ lỗi ở Proxy LAN, chống nháy trống ở danh sách app Ngân hàng, sửa nhãn timeout ảo trên Tổng quan ở chế độ Toàn cục, bỏ spam logcat SELinux ioctl 0x894b trong lõi Concord và thêm cổng kiểm tra căn chỉnh ELF 16KB cho ARM64 trên CI.

## v0.9.94 (2026-12-25)

- Thiết kế lại toàn bộ Trung tâm Phát mạng & Chia sẻ VPN theo kiến trúc 1 cửa gồm 4 khối rõ ràng: Chọn chế độ phát, Thẻ trạng thái quyền & hướng dẫn tại chỗ, Nút bật/tắt & Cấu hình chuyên dụng, Giám sát thiết bị & Bảo mật Ngân hàng.
- Áp dụng nguyên tắc không ẩn tính năng khi thiếu quyền: luôn hiển thị đủ 3 chế độ (Wi-Fi Trong Suốt ADB/Shizuku, Wi-Fi Toàn Quyền Root, Phát Proxy LAN) cùng các mục cấu hình chuyên dụng; mục chưa đủ quyền sẽ hiện mờ kèm nhãn ghi rõ cần quyền gì, chạm vào sẽ mở hướng dẫn từng bước và nút cấp quyền ngay tại chỗ.
- Tích hợp trọn gói cấu hình Proxy LAN đa chuyên dụng ngay trong trang Phát mạng: chọn IP giao diện (Hotspot/Wi-Fi), đổi cổng Mixed Port, bật/đặt mật khẩu xác thực Proxy LAN (tài khoản và mật khẩu), sao chép nhanh địa chỉ HTTP & SOCKS5, mã QR và hướng dẫn cài đặt theo từng hệ máy (iPhone/iPad, Android, Windows/macOS, ứng dụng).
- Loại bỏ các mục thu gọn trùng lặp ở cuối trang và nâng cấp mục Phát mạng trong tab Công cụ với dòng trạng thái trực tiếp (đang phát Root / Proxy LAN / tổng quan 3 chế độ) cùng lối tắt Ẩn Gỡ lỗi Ngân hàng ngay bên dưới.

## v0.9.93 (2026-12-25)

- Xóa bỏ giới hạn 4 MB khi xử lý hồ sơ lớn: đẩy toàn bộ quy trình bảo vệ tên miền ngân hàng, nâng cấp nhóm Smart, chống DPI (Decoy SNI và Phân mảnh TLS) và ghi đè SNI xuống xử lý trực tiếp bằng lõi Rust Concord mà không cần tải toàn bộ tệp YAML lên Dart.
- Bổ sung Chống LMK giết nền cho máy đã Root (tùy chọn tắt mặc định): tự giữ oom_score_adj ở mức -1000 khi sáng màn hình, chỉ ghi khi giá trị bị trôi để không gây spam nhật ký Magisk hay tốn pin.
- Bổ sung Chế độ chờ không định tuyến (Zero-Route Standby) cho Tự động VPN và Always-On: khi về Wi-Fi tin cậy, giữ phiên VPN ở trạng thái nghỉ không chiếm tuyến mặc định thay vì tắt hẳn dịch vụ VPN, và nối lại ngay khi chuyển sang 4G hoặc Wi-Fi lạ.
- Nâng cấp trải nghiệm danh sách Proxy: tự động cuộn lên đầu nhóm sau khi đo độ trễ kèm tự sắp xếp, đồng thời đổi màu nút tia sét sang cam cảnh báo khi nhóm có tỷ lệ nút quá hạn cao.
- Bổ sung Ghim chứng chỉ TLS SHA-256 tùy chọn cho hồ sơ liên kết (panel tự dựng dùng chứng chỉ tự ký mà không cần tắt kiểm tra chứng chỉ toàn cục), cơ chế tự lùi bản phát hành GitHub trước đó khi tải GeoIP/GeoSite bản mới nhất gặp lỗi, và cảnh báo chống trùng dải địa chỉ VPN TUN với vùng Fake-IP.

## v0.9.92 (2026-12-24)

- Nâng cấp hệ thống chống DPI thế hệ mới: gỡ bỏ loại trừ giữa Decoy SNI và Phân mảnh TLS (tự rơi về phân mảnh khi chạy qua chuỗi dialer-proxy), bổ sung gộp bản ghi TLS độ trễ 0 ms, tách gói TCP thô cho HTTP/WebSocket cổng 80 không TLS, mở rộng hỗ trợ Shadowsocks (v2ray-plugin/gost-plugin), Naive, Snell, phương thức hex và bộ chọn chế độ rớt gói (auto, ipopt, md5).
- Nâng cấp nhóm chọn nút thông minh Smart: bổ sung tùy chọn tự chuyển nhóm url-test và fallback sang Smart (tự động tắt khi bật Bảo vệ 1 thiết bị) kèm cơ chế đua song song có độ trễ xen kẽ (staggered parallel race) ưu tiên máy chủ khác IP cho cả TCP và UDP.
- Nâng cấp tạo hồ sơ Cloudflare WARP 1 chạm với 3 chế độ: WireGuard tiêu chuẩn, AmneziaWG chống chặn UDP DPI và MASQUE (HTTP/3 kèm dự phòng HTTP/2 cổng 443) tự sinh khóa ECDSA P-256 chuẩn SEC1/SPKI ngay trên máy.
- Nâng cấp độ ổn định đường hầm MASQUE trong lõi Concord: giám sát kẹt gói 6 giây kèm thăm dò DNS chủ động ở mốc 3 giây, kiểm tra ngưỡng 100 KB không hồi đáp, chống báo nhầm khi Android Doze lệch đồng hồ và giới hạn đồng thời tối đa 4 luồng thăm dò.
- Bổ sung công cụ Săn IP 4G/0đ tự động ngay trong Trợ lý SIM 4G: hỗ trợ nhiều đầu IP mục tiêu, chạy tối đa 10 vòng với lùi thời gian 3 đến 300 giây, nút dừng tức thì và chế độ Root khởi động lại tiến trình radio (UID 1001) không làm rớt Wi-Fi, Bluetooth hay Hotspot đang phát.

## v0.9.91 (2026-12-24)

- Chống lỗi VPN treo ẩn (anti-zombie): tự phát hiện khi lõi TUN gặp lỗi dừng đột ngột, tự động ngắt VPN tương ứng kèm thông báo nguyên nhân rõ ràng mà không ảnh hưởng cầu phát Wi-Fi Hotspot.
- Nâng cấp bộ lọc chặn QUIC 4G theo chuẩn gói QUIC Long Header Initial (v1, v2, draft): giữ nguyên WireGuard, Hysteria2, gọi thoại VoIP và STUN trên cổng UDP 443 và 853 trong khi vẫn đưa trình duyệt về TCP mượt mà.
- Sửa lỗi nhập liên kết Trojan WebSocket và HTTPUpgrade bị mất tiêu đề Host (tương thích tốt node CDN và gói nền 0đ) đồng thời cập nhật User-Agent lên chuẩn Chrome 131.
- Thay máy chủ DNS dự phòng 114.114.114.114 bằng Cloudflare 1.1.1.1 kết hợp Google 8.8.8.8 và tối ưu logic rơi về default-nameserver khi DNS hệ thống trùng địa chỉ TUN.
- Sửa lỗi tối ưu Hysteria2 4G xóa nhầm mức băng thông Brutal thực tế (ví dụ 50 Mbps tải lên và 500 Mbps tải xuống), đồng thời nâng cấp hàng đợi gửi TUIC theo thứ tự, chuẩn hóa phiên AnyTLS theo sing-anytls và tăng ổn định UDP, QUIC, MITM và định tuyến lõi Concord.

## v0.9.90 (2026-12-24)

- Khóa tuyến phát Wi-Fi VPN theo chuẩn fail-closed: tự kiểm tra toàn bộ giao diện đầu nguồn sau khi bật hoặc khởi động lại điểm phát, tự ngắt sạch thay vì lặp lại vòng rò 4G gốc nếu hệ thống không chuyển tuyến vào cầu testtun.
- Nâng cấp bộ đọc tuyến đầu nguồn từ toàn bộ dumpsys tethering theo đủ 5 mẫu Android 11 đến 16 kết hợp lọc giao diện đang hoạt động trong /sys/class/net, phát hiện cả trường hợp tồn tại song song cầu VPN và 4G.
- Chuẩn hóa vòng đời dịch vụ nền Shizuku UserService (thêm giao dịch destroy chuẩn 16777114, gắn thẻ tag cùng phiên bản hợp đồng 20, cho phép cửa sổ chờ 30 giây đồng bộ với chế độ daemon, tự khôi phục phiên Shizuku khi mở lại app và chặn tiến trình cũ tắt nhầm điểm phát của tiến trình mới).
- Sửa lỗi vòng lặp cảnh vệ khi dịch vụ nền báo mất tuyến, tăng tốc bật điểm phát Wi-Fi nhanh hơn 1,2 giây do bỏ vòng chờ xác thực vô ích trên cầu testtun, tăng thời gian chờ bật điểm phát lên 15 giây và tự lùi về băng tần 2.4 GHz khi phần cứng từ chối 5 GHz hoặc 6 GHz.
- Tắt điểm phát an toàn hơn với cơ chế thử dừng tối đa 3 lần, chờ giao diện phát và cầu testtun nhả hoàn toàn trước khi đóng, tự ngắt chia sẻ USB hoặc Ethernet xung đột khi bật, tối ưu bỏ lệnh ip link dư thừa trên UID 2000 và báo rõ hướng dẫn tiếng Việt cho máy Android 11 đến 12 không hỗ trợ setPreferTestNetworks.

## v0.9.89 (2026-12-24)

- Tự động bật sẵn 5 tính năng thông minh không rủi ro trên Android (Decoy SNI chống DPI, tự đổi node khi chuyển Wi-Fi và 4G, tự chuyển node khi mất mạng, tự đo ping sau khi cập nhật gói và tự sắp xếp theo ping thấp nhất), vẫn tôn trọng nếu người dùng tắt thủ công và có khiên bảo vệ SNI cho gói nền TikTok, Liên Quân, YouTube, Facebook, Zalo.
- Nâng cấp Phát Wi-Fi Root (iptables) ngang tầm VPN Hotspot: tự động gắn lại luật khi bật điểm phát hoặc đổi mạng (không cần canh thứ tự), ép DNS cổng 53 qua đường hầm VPN tránh lỗi No internet, chống rò IP 4G gốc và IPv6, tối ưu TCP MSS, giữ WakeLock/WifiLock xuyên đêm, đồng thời hỗ trợ đếm và chặn máy khách trực tiếp bằng Root trên Android 10 trở lên.
- Bổ sung cấu hình Băng tần phát Wi-Fi (2.4 GHz, 5 GHz, băng tần kép 2.4 và 5 GHz, 6 GHz), chuẩn bảo mật WPA2/WPA3 và bật tắt Wi-Fi 6 (802.11ax) ngay trong màn Mã QR và Cấu hình Wi-Fi phát, tự động nhận diện phần cứng và ẩn gọn các mục máy không hỗ trợ.
- Hợp nhất chọn Chế độ phát (Auto Root testtun, Root iptables, ADB/Shizuku, Proxy LAN) ngay thẻ đầu trang Phát Wi-Fi VPN với một nút bật duy nhất, tự chọn chế độ tối ưu theo máy.
- Nâng cấp màn Quyền hệ thống (Root, ADB, Shizuku) thành bảng kiểm soát tập trung: hiển thị mức quyền đang dùng, nút kiểm tra Root (su), nút tự cấp 1 chạm quyền đặc biệt, bảng 6 tính năng nâng cao kèm yêu cầu quyền, bảng 5 quyền Android hệ thống (Pin nền, Thông báo, Truy cập sử dụng, Vị trí Wi-Fi, Cài đặt OTA) bấm 1 chạm mở thẳng nơi cấp và tự thu gọn phần ADB khi đã có Root.
- Sắp xếp lại Trung tâm thành 3 cụm rõ ràng: Kết nối và Tối ưu mạng, Chia sẻ mạng và Quyền hệ thống, Bảo vệ, Tự động hóa và Cài đặt.

## v0.9.88 (2026-12-24)

- Sửa lỗi mở tab Trung tâm bị tự động bật thanh tìm kiếm và bung bàn phím trên điện thoại.
- Vá triệt để lỗi Phát Wi-Fi VPN (Hotspot) bị kẹt "No internet, secured" trên máy tính khi Android đánh mất upstream: tự nhận diện upstream rỗng kéo dài để khóa lại ưu tiên đường hầm VPN và tự phục hồi cầu mạng.
- Tách khởi động Phát Wi-Fi VPN thành 2 pha chuẩn (dựng testtun và bật lõi Rust đọc gói trước, rồi mới kích hoạt điểm phát & kiểm định upstream) giúp Samsung One UI không đá mất upstream sau vài chục giây.
- Hạn chế đổi node nền cắt kết nối máy khách khi điện thoại tắt màn hình phát Wi-Fi (chỉ tự đổi khi node thực sự chết hẳn) và thêm đệm chịu lỗi cho Watchdog trước các nhịp nghẽn IPC tạm thời.

## v0.9.87 (2026-12-24)

- Tối ưu cấu hình mạng Android: tắt ghi đè địa chỉ đích trên HTTP sniffer để tránh xung đột với tunnel 0đ/cổng đăng nhập, và chỉ tắt tcp-concurrent khi bật chế độ 4G & SIM 0đ để chế độ Tiêu chuẩn và Tăng tốc tận dụng kết nối đa IP mượt hơn.
- Tiết kiệm pin và giảm đánh thức nền: tạm dừng bộ thu thống kê lưu lượng 1 phút khi thu nhỏ ứng dụng, giảm nhịp cập nhật tốc độ thông báo VPN xuống 2 giây (giữ phản hồi tức thì khi đổi trạng thái/Hotspot) và lưu đệm nút bấm thông báo không dựng lại mỗi giây.
- Nâng cấp Bảo vệ Ngân hàng thông minh hơn: dùng bộ đệm trạng thái gỡ lỗi thay vì đọc cài đặt liên tục, giãn chu kỳ dò ứng dụng thích ứng 1.8 giây đến 3.8 giây khi ổn định và tự động ẩn cảnh báo cũ ngay khi rời ứng dụng ngân hàng.
- Tối ưu Phát Wi-Fi VPN (Hotspot): giãn nhịp giám sát lên 5 giây khi tắt màn hình ổn định, lưu đệm kiểm tra pin 45 giây, giới hạn thời lượng WakeLock có gia hạn chống rò khóa nền, và gom nhóm thông báo thiết bị lạ kèm chống lặp 10 phút theo MAC.
- Chống lặp thông báo nổi trong ứng dụng: tự động lọc các thông báo trùng lặp liên tiếp trong 3 giây trong khi vẫn giữ nguyên thông báo lỗi nghiêm trọng hoặc có thao tác bấm.

## v0.9.86 (2026-12-24)

- Sửa lỗi Tự động đổi node bị vô hiệu hóa khi app mở ở màn hình chính do bộ đếm thời gian chạy nhảy mỗi giây làm hủy phiên dò node và đặt lại bộ đếm đứng mạng, đồng thời bỏ qua chế độ Trực tiếp khi chạy đổi node nền.
- Vá nhân Concord chống DPI decoy222: giữ nguyên kết quả ghi nhận lỗi và thoát kẹt TTL khi bắt tay TLS thất bại hoặc máy chủ phản hồi lỗi, đồng thời tối ưu đo hop trên Windows không còn chờ cứng quá hạn.
- Sửa đua trạng thái khi khởi động và khởi động lại VPN để tự bật phát Wi-Fi và khôi phục Root Hotspot hoạt động ổn định, đồng thời lưu đầy đủ thống kê khách Hotspot và cấu hình khóa rò mạng khi tắt phát hoặc sao lưu.
- Nâng độ ổn định ADB không dây trên Samsung One UI: đẩy kiểm tra cổng TCP 5555 hoàn toàn sang luồng nền, đợi tiến trình hệ thống mở lại cổng 5555 sau khi chuyển chế độ, và tự nạp lại cổng khi mở trang Phát Wi-Fi.
- Sửa trọn bộ Ẩn gỡ lỗi Ngân hàng: đồng bộ công tắc, Quick Tile, thông báo và lịch tự khôi phục khi ẩn tạm chế độ Chỉ ẩn gỡ lỗi lúc đang chọn Giữ Hotspot, tự đồng bộ hủy hẹn giờ khi người dùng bật lại gỡ lỗi trong Cài đặt, và hỗ trợ dự phòng quyền ADB/Root khi bật Gỡ lỗi qua Wi-Fi.
- Sửa tương tác Ghi đè SNI với Tự động Decoy SNI tránh gửi tên miền máy chủ thật ra DPI, giữ hỗ trợ IPv6 trên các proxy tên miền khi người dùng bật IPv6, và đồng bộ hiển thị đầy đủ trạng thái DPI, Root Hotspot, Ngân hàng trên Điều khiển nhanh, Công cụ và Widget Android.

## v0.9.85 (2026-12-24)

- Sửa lỗi chồng chữ dưới thanh tiêu đề trên 5 bảng cài đặt (Tối ưu mạng, Chẩn đoán mạng, Riêng tư, Cài đặt Proxy, Ghi lưu lượng) và khắc phục tràn giao diện thẻ Điều khiển nhanh ở chế độ xoay ngang/màn hình rộng.
- Khắc phục nhân Concord chống DPI decoy222: tách bộ đệm TTL riêng cho Wi-Fi và 4G, thoát kẹt khóa TTL 6 giờ, sửa dò hop trên Android/Linux, giải phóng socket thừa và xử lý an toàn khi hủy gói mồi.
- Kích hoạt lại bộ phát hiện đứng lưu lượng 15 giây của Tự động đổi node, đồng bộ chặn QUIC mặc định trên cả TUN chính và TUN phát Wi-Fi khi bật Tối ưu 4G, và sửa chế độ Toàn cục chọn đúng node trong Speedtest và Chẩn đoán.
- Nâng độ bền Phát Wi-Fi VPN và ADB không dây: tự nạp lại cổng TCP 5555 khi máy kết nối lại Wi-Fi, tăng thời gian chạy lệnh giữ nền chống hệ thống đóng tiến trình, sửa sai số đếm dữ liệu khách khi đọc thiếu một nhịp, và đổi ưu tiên định tuyến Root Hotspot tránh đụng luật mạng hệ thống.
- Sửa Ẩn gỡ lỗi Ngân hàng tự cấp quyền trước khi tắt ADB, không ghi đè chế độ Giữ Hotspot khi ẩn nhanh từ thông báo, bảo toàn lịch tự khôi phục khi máy ngủ sâu, và giữ nguyên phiên cài đặt cập nhật OTA khi chuyển màn hình.
- Sửa sao lưu/khôi phục chế độ Gộp không làm mất cài đặt Smart Hub hiện có, phối hợp đồng bộ giữa Bảo vệ 1 thiết bị và chế độ 4G/Tăng tốc, và hiển thị đầy đủ đơn vị tốc độ dùng gói cước hàng ngày.

## v0.9.84 (2026-12-24)

- Sửa lỗi đo ping trong app cao hơn Speedtest (khắc phục lỗi đợi trạng thái HTTP/1.1 trên nhân Concord khi đo độ trễ thống nhất và bật sẵn đo độ trễ ấm ở chế độ Tối ưu 4G).
- Khôi phục nút Tối ưu mạng một chạm ở góc trên Tổng quan và tự động hiển thị thẻ Điều khiển nhanh cho máy nâng cấp.
- Đồng bộ tên tab thanh điều hướng thành Trung tâm cho khớp tiêu đề bên trong.
- Cho phép lưu lượng QUIC ở chế độ Tiêu chuẩn (chỉ chặn QUIC khi bật Tối ưu 4G).
- Cho phép xem chi tiết gói, thiết bị và kiểm tra bảo mật cho bất kỳ hồ sơ nào trong danh sách Hồ sơ.
- Hiển thị trạng thái Phát Wi-Fi VPN và Ẩn gỡ lỗi Ngân hàng theo thời gian thực ngay trên thẻ Điều khiển nhanh.
- Đưa mục ghép đôi ADB/Shizuku ra ngoài trong Phát Wi-Fi VPN khi chưa cấp quyền.

## v0.9.83 (2026-12-23)

- Thiết kế lại cấu trúc 13 màn hình và chuyển tab Công cụ sang Trung tâm có tìm kiếm nhanh, phân nhóm Tiện ích hằng ngày, Cơ bản và Lõi nâng cao
- Thêm công tắc Chế độ Chuyên gia (tắt mặc định) giúp ẩn các mục cấu hình kỹ thuật sâu như Mạng, Chung, Nâng cao, DNS, MITM, Tailscale và Quy tắc khỏi giao diện phổ thông
- Chặn thực sự lưu lượng QUIC UDP cổng 443 và 853 khi bật chế độ Tối ưu 4G và SIM 0đ trên cả chế độ Quy tắc lẫn Toàn cục trong nhân Concord
- Hợp nhất các bảng Tối ưu mạng và Chống DPI, Chẩn đoán mạng, Thiết lập ADB/Shizuku không dây, Quyền riêng tư và An toàn cùng Cài đặt Proxy; chuyển Bảo vệ 1 thiết bị sang chụp và khôi phục cấu hình đối xứng
- Đồng bộ trạng thái Tối ưu 4G và Auto Decoy SNI lên Widget màn hình chính Android, bổ sung công tắc nhanh trên khay hệ thống desktop và mở rộng sao lưu đồng bộ Chế độ Chuyên gia cùng Bảo vệ 1 thiết bị
- Sửa lỗi thẻ hướng dẫn người mới trên Tổng quan không dừng hiệu ứng khi cuộn khuất màn hình và vẫn hiển thị lúc chỉnh sửa bố cục

## v0.9.82 (2026-12-23)

- Sửa lỗi chữ ghi chú chồng lên nút Áp dụng chống DPI trong Trung tâm thông minh và chuẩn hóa khoảng cách cuối mục ở bảng Tài khoản cổng dịch vụ và Khách kết nối Wi-Fi
- Giữ ổn định thông báo đẩy Zalo, Messenger và FCM khi màn hình tắt lâu bằng cơ chế làm mới mạng mềm không cắt kết nối nền đang sống
- Tối ưu phát Wi-Fi VPN ổn định hơn với điều khiển tắc nghẽn BBR trên luồng Tether TUN và tự dọn trạng thái mạng thử nghiệm cũ trước khi bật
- Bổ sung chọn đầy đủ 4 kiểu gói mồi Chống DPI (hello, swap, get, post), hỗ trợ sao lưu đồng bộ và sửa bộ đọc ServerHello giúp tự phục hồi TTL chính xác trên Viettel 0đ
- Cải thiện tối ưu 4G với Keep-Alive 15 giây, bổ sung User-Agent di động cho node Vina 0đ HTTP cổng 80, nhận diện gói nền chính xác hơn và chuẩn hóa nhập/xuất tham số spoof

## v0.9.81 (2026-12-23)

- Nâng cấp nhân Rust Concord hỗ trợ kỹ thuật Decoy SNI (decoy222) không cần Root trên Android, tự động đo số hop TTL và tự phục hồi khi mạng thay đổi (tương thích tốt gói nền Viettel 0đ)
- Bổ sung mục Chống chặn DPI (Decoy SNI & Phân mảnh TLS) ngay trong Trung tâm thông minh gồm Tự động Decoy SNI, Phân mảnh TLS ClientHello, Decoy SNI thủ công và tùy chỉnh TTL cố định
- Hỗ trợ nhập/xuất tham số spoof, spoofMethod và spoofTTL từ liên kết chia sẻ VLESS, VMess và Trojan (tương thích liên kết Magic V2Ray)
- Đồng bộ sao lưu và khôi phục các tùy chọn Decoy SNI và Phân mảnh TLS

## v0.9.80 (2026-12-21)

- Cập nhật lõi Concord Rust từ bản v0.9.7 (chọn lọc, giữ nguyên toàn bộ tính năng phát Wi-Fi Hotspot, tối ưu 4G nền và bảo vệ ngân hàng): sửa xác thực SOCKS5, ws REALITY, ALPN cho trojan over ws, giải mã ECH base64, khóa máy chủ SSH, tự thử lại ECH trên QUIC/TLS và chặn toàn bộ kết nối khi cấu hình bị từ chối để chống rò IP gốc
- Nâng cấp nhóm chọn node thông minh (smart group) tự thích nghi với kết nối chậm/đuôi trễ và loại bỏ kết quả đo ping cũ sau khi đổi mạng; hỗ trợ ETag (If-None-Match / 304) cho subscription và rule provider; bổ sung vân tay TLS Firefox 148 và Safari 26.3; hỗ trợ HTTP CONNECT dạng chunked, h2 không TLS và tự làm mới bảng giao diện mạng trên Windows/macOS
- Cải tiến DNS và Android VPN: bỏ khóa append-system cũ để ghi đè nameserver thay thế toàn bộ danh sách (tự nối system:// khi cần), hỗ trợ tùy chỉnh địa chỉ IPv4/IPv6 CIDR cho VPN Android, tôn trọng thay thế loại trừ route của module MITM trên Android, đóng hộp thoại cấp quyền VPN đúng vòng đời và giữ ô Cài đặt nhanh luôn bấm được
- Ổn định mạng Android và Windows: gộp nguyên tử DNS cùng trạng thái đổi mạng trong Core.updateNetwork kèm tự thử lại khi khung chưa gửi được (vẫn giữ nguyên logic hotspot và 4G 0 đồng), kiểm tra quyền cài ứng dụng trước khi cập nhật OTA trên Android và giữ lại file APK nếu người dùng hủy, đọc uplink từ default route để không rớt kết nối khi bật VPN split-tunnel, sửa lỗi cấp quyền TUN qua Helper cũ trên Windows, hiển thị rõ lý do lỗi Proxy hệ thống và khôi phục User-Agent FlClash mặc định trên Windows/Linux

## v0.9.79 (2026-12-19)

- Củng cố độ ổn định phát Wi-Fi Hotspot VPN: giữ nguyên kết nối đang chạy khi mạng 4G cấp thêm IPv6 hai ngăn xếp trên cùng giao diện, thêm khoảng chờ 1.5 giây giữa các lần kiểm tra lệch upstream để tránh tái tạo testtun0 sớm, xử lý sạch race của mạng TRANSPORT_TEST và nâng cấp phiên bản giao thức helper lên v17
- Sửa lỗi kẹt vòng lặp watchdog ở chế độ Shizuku khi tiến trình quản lý Shizuku khởi động lại trong lúc dịch vụ phát Wi-Fi vẫn đang chạy, đồng thời khôi phục kiểm tra dumpsys khi callback upstream chưa trả về giao diện
- Vá lỗ hổng bảo mật chữ ký p521/ecdsa (RUSTSEC-2026-0662) trong lõi Concord Rust, khôi phục ghi log khi TUN dừng vì lỗi đọc không thể khôi phục và làm xanh toàn bộ quy trình kiểm thử lõi trên GitHub Actions

## v0.9.78 (2026-12-19)

- Ổn định phát Wi-Fi Hotspot VPN không bị rớt thiết bị liên tục: bỏ qua mạng testtun0 và xoay địa chỉ IPv6 tạm khi theo dõi mạng, giữ ổn định chống chập chờn 4G/Wi-Fi trong 1.5 giây khi đang phát Wi-Fi, làm mới mạng mềm khi bật màn hình/thoát Doze và chống khởi động lại SoftAP ngoài ý muốn
- Nâng cấp lõi Concord Rust với các bản vá ổn định: giữ kết nối outbound khi giải phóng bộ nhớ thủ công, tự làm sạch pool gRPC/XHTTP sau khi đổi mạng hoặc ngủ dậy, tự thử lại khi đọc TUN gặp lỗi tạm thời, ổn định truy vấn DoH và sửa căn chỉnh bộ nhớ FFI cho máy Android 32-bit (ARMv7)
- Nâng cấp Flutter 3.50.3 sửa lỗi sập app/tắt VPN khi hệ thống đổi giao diện sáng tối trong nền, đồng thời vá lỗi Windows tự ngắt kết nối mỗi 30 giây khi bật Teredo và tự mở tường lửa Windows cho dịch vụ Helper để thiết bị mạng LAN kết nối ổn định

## v0.9.77 (2026-12-13)

- Khôi phục cảnh báo khi mở ứng dụng ngân hàng lúc đang bật Gỡ lỗi USB/Không dây: tự bật canh gác ngay khi cấp quyền Truy cập sử dụng, đồng bộ lại dịch vụ khi mở app hoặc bật VPN và lọc lớp phủ hệ thống để không bỏ sót app ngân hàng
- Sửa toàn diện Đổi IP 4G/5G: lọc đúng giao diện mạng di động (tránh nhầm VoLTE/IMS và giữ tương thích SIM 0đ), kiểm tra trước trạng thái tắt 4G hoặc bật chế độ máy bay, khôi phục an toàn không lệch trạng thái radio và hỗ trợ fallback Root đầy đủ
- Tránh treo dò cổng mDNS khi chưa cấp quyền đặc quyền, tự làm mới kết nối Core sau khi đổi IP 4G và tôn trọng chế độ ẩn IP trên thông báo kết quả

## v0.9.76 (2026-12-12)

- Hỗ trợ nhập trực tiếp cổng và mã ghép nối ADB không dây ngay trên thanh thông báo (vd: 34547 684442) để vượt lỗi chặn quét cổng mDNS trên Android 15 đến 17, đồng thời sửa lỗi bỏ qua cổng khi nhập thủ công không điền địa chỉ IP
- Nâng cấp Tự động bật VPN theo mạng (AutoVpn): nhận diện sẵn trạng thái 4G và Wi-Fi ngay lúc khởi động và gửi thông báo chạm để mở nhanh nếu Android 14+ chặn tự bật VPN chạy nền
- Tự khôi phục Gỡ lỗi không dây khi bật phát Wi-Fi VPN trên mạng Wi-Fi (chỉ thực hiện khi có quyền, đang bật Wi-Fi và tắt Bảo vệ Ngân hàng, tuyệt đối không tự bật Gỡ lỗi USB) cùng khởi tạo sớm tiến trình phát mạng khi mở ứng dụng

## v0.9.75 (2026-12-12)

- Bổ sung SessionCallback và bỏ điều kiện hủy nhầm khi onActivityResumed trong lúc hệ thống đang xác thực và cài đặt PackageInstaller.Session
- Trì hoãn hộp thoại xác nhận cài đặt nếu ứng dụng vừa xuống nền khi đang nạp APK để tránh bị Background Activity Launch Android 14+ chặn âm thầm
- Giữ nguyên trạng thái UpdateReady và tệp APK đã tải nếu kênh cài đặt native trả về giá trị rỗng, chỉ dọn thư mục tải khi STATUS_SUCCESS

## v0.9.74 (2026-12-12)

- Chuyển cơ chế cài đặt OTA Android sang PackageInstaller.Session làm luồng chính qua BroadcastReceiver tường minh và fallback FileProvider có cấp quyền URI tường minh
- Tự động phát hiện phiên xác nhận cài đặt bị người dùng hủy khi quay lại ứng dụng để khôi phục nút cài đặt sạch sẽ
- Xóa sạch bản ghi DownloadManager cũ trước mỗi lần tải và tự ngắt chuyển sang HTTP nếu DownloadManager bị PAUSED hoặc treo
- Tải qua tệp tạm .part và kiểm tra SHA-256 trước khi đổi tên nguyên tử sang APK đích để loại bỏ tình trạng hỏng file hoặc phải tải lại nhiều lần

## v0.9.73 (2026-12-11)

- Bổ sung keepalive TCP và thời gian chờ ngắt kết nối trên Android giúp hạn chế rớt mạng nền 4G khi khóa màn hình
- Giữ ổn định bộ nhớ đệm DNS IPv4/IPv6 cho proxy, chặn bản ghi fake-ip độc hại và xóa xung đột hosts không phân biệt hoa thường
- Ngăn rò rỉ dữ liệu nhạy cảm: loại bỏ thư mục MITM khỏi sao lưu Android, lọc referrer hệ thống khi mở QuickAction và mở rộng kiểm tra su/wait_for_debugger trong Bảo vệ Ngân hàng
- Sửa cơ chế dọn tệp APK cập nhật OTA theo đúng phiên bản đang cài, giữ lại tệp khi bàn giao sang trình cài đặt hệ thống và sửa chỉ số versionCode khi tạo build
- Hoàn thiện giao diện Smart Hub: tắt cảnh báo giả IPv6/LAN trên Android TUN, thêm nút dừng đo tốc độ ngay lập tức và tránh hoàn tác sai node nếu người dùng vừa đổi node khác

## Earlier Fork Modifications (`v0.9.68-pre.1` – `v0.9.72`, December 2026)

- **2026-12-11 (`v0.9.72` — Full 14-Domain Audit Hardening Across Concord Rust, Android Native, Smart Hub, Security & Unified Multi-Platform OTA, Android ARM64/ARMv7 + Windows x64)**:
  - **Concord Rust Socket, DNS, DoQ & FFI Lifecycle Hardening (`concord` `14f8260` + `:core`)**: Raised Android `TCP_USER_TIMEOUT` from `12s` to `35s` (`>= 20 + 5*3` keep-alive budget) with compile-time assertion and respected `general.disable_keep_alive` end-to-end; prevented `Group::spawn_flight` from caching poisoned `Initiator::Proxy` DNS responses, expanded `is_usable_public_ip` (`0.0.0.0/8`, `64:ff9b::/96`, `64:ff9b:1::/48`, `100::/64`, `2001:db8::/32`) + fake-IP exclusion + serialized `spawn_blocking` persistence + dual-stack stale family eviction in `ProxyHostCache`; narrowed QUIC UDP blocking to port `443` so DoQ (`853/UDP`) stays open; enforced `Engine::admitted(ticket)` lock ordering in `start_tether_tun` and added `concord_discard_fd` + JNI `exception_clear()` + `CoreClient` listener/interruption safety.
  - **Unified Foreground/Background Smart Failover & Android Fake-IP Bypass**: Coordinated Android `BackgroundSmartFailoverEngine` with `ServiceRuntimeHooks.isFlutterUiVisible`, monotonic vs wall-clock timers, and background `ACTION_SWITCH_FASTEST` fallback; synced untracked `ChangeOrigin.host` `SelectedChange` into `CoreStateSync` + resume resync while deduplicating tracked UI selections and removing duplicate `ProxiesAction` auto-failover; applied `ensureAndroidFakeIpBypass` across all Android `fake-ip` profiles regardless of raw `dns` section presence.
  - **Android Hotspot, Security, Bank Guard & OTA Reliability**: Added capability-authenticated `QuickActionAuth` for internal hotspot intents, UID-restricted `TetherBinderProvider.call()`, strict regex/quoting `TetherLaunchCommands`, `FilesProvider` `adbpair` isolation, and Android backup exclusions; held `NetworkObserver` 5s handoff `WakeLock` properly, added `NotificationModule` post-stop foreground guard, non-blocking `TetherClientDiscovery` stdout draining, bounded soft-kill-switch watchdog grace, `AdbAuthRejectedException` pair-state reset, `soft_ap_timeout_enabled` boot recovery, `RootHotspotManager` upstream-interface exclusion, verified `DeveloperPrivacyBankOps` snapshot lifecycle + Android 14+ `RECEIVER_EXPORTED` `BankGuardService`, conflict-free `AppPackageInstaller` request codes + native post-install "Open" prompt, and non-destructive `settleUpdateDownloads` cleanup.
  - **Smart Hub, Security Auto-Harden, Leak Check, Presets, Backup & Release Pipeline**: Guaranteed `SpeedtestSheet` original-node restoration on early sheet dismissal + in-place Cancel action; preserved user `hosts` and neutralized sensitive host hijacks + disabled `mitm` + persisted `hardenedProfileIds` in `ProfileSecuritySheet` with runtime-aware rescan; evaluated effective DNS schemes and dual-stack IPv6 exposure accurately in `LeakCheckSheet` & `SmartHubHealthValue`; hydrated network presets before first-launch `PatchClashConfig` reads, added `xhttp-opts`/`download-settings` SNI rewriting, bundled `custom_wallpaper.img` + token-redacted `portalAccounts` + `subscriptionInsights` in `BackupAction`, guarded `getRealSelectedProxyState` against group cycles, and hardened `build.yaml` monotonic 10-digit Android `versionCode` + multi-platform `Latest` gating.
- **2026-12-11 (`v0.9.71` — Hotspot Connected-Client Accuracy Fix for Wi-Fi Sharing / Dual-STA & Main TUN QUIC Sync, Android ARM64/ARMv7)**:
  - **Accurate Hotspot Client Discovery on Concurrent STA+SoftAP (`TetherClientFilter`, `TetherClientCollector`, `TetherClientDiscovery`, `TetherUserService`)**: Excluded upstream `TRANSPORT_WIFI` STA and default-route interfaces (`wlan0` / Dual-Wi-Fi `wlan1`) from SoftAP neighbor, IPv6 neighbor, and `iw station dump` queries whenever the phone is concurrently connected to an upstream Wi-Fi router (e.g., Samsung One UI Wi-Fi Sharing with SoftAP on `swlan0`), enforced active interface IPv4 CIDR pool checks + self-IP/MAC exclusion, gated Wi-Fi neighbor resurrection behind live Layer-2 association once confirmed so disconnected clients drop immediately instead of lingering on `STALE` ARP/IPv6 cache entries, and prevented standalone `STALE` IPv6 bare-MAC router ghosts.
  - **Automatic One-Time Upstream-LAN Ghost History Cleanup & UI Deduplication**: Added `HotspotClientTracker.pruneLegacyUpstreamLanGhosts()` migration in `HotspotClientStore` to auto-remove un-nicknamed `192.168.0.x`/`192.168.1.x` and tiny bare-MAC upstream LAN ghost records while preserving user nicknames, block rules, and genuine hotspot history; suppressed duplicate IP rendering in `TetherHubSections` subtitles when `displayTitle` falls back to the IP address.
  - **Main VPN TUN QUIC Policy Sync (`VpnService.kt`)**: Synced `TunOptions.allowQuic` with `shouldAllowMainTunQuic` so QUIC UDP 443/853 remains blocked by default and whenever the 4G/Mobile preset is active, while enabling native HTTP/3 QUIC when Speed Boost is explicitly active without 4G optimization.
- **2026-12-11 (`v0.9.70` — Full `v0.9.67` Restoration on Concord Rust: 4G/Zero-Rated Core, Transparent Wi-Fi Hotspot, Bank Guard, 24/7 Smart Failover & UI Parity, Android ARM64/ARMv7)**:
  - **Concord Rust Core 4G/Mobile & Tether Upgrades**: Added secondary `tether_tun` slot (`tun.startTether`/`tun.stopTether`/`tun.tetherStatus`) with UDP 443/853 QUIC filtering, added `allowQuic` support to main VPN TUN (`tun.start`, defaulting `false` on Android), added resilient proxy-host DNS poisoned-IP filtering + cache (`proxy_host_cache`), and added Android outbound TCP keep-alive (`20s/5s/3`) + `TCP_USER_TIMEOUT = 12s`.
  - **Full Android Service 4G/Doze & 24/7 Background Smart Failover**: Restored `NetworkObserver` unvalidated-cellular priority, 25ms fast handoff, IPv4-first DNS, and 5s `PARTIAL_WAKE_LOCK`; restored `VpnService` unvalidated-cellular DNS/bypass protection, `setUnderlyingNetworks`, `DEFAULT_TUN_MTU = 1500`, and Android 12–16 foreground guards; restored `DozeWakeModule`, `MemoryPressureModule` 30s GC monitor, Notification `"Fastest"` + `"Hotspot"` actions, and native 24/7 `BackgroundSmartFailoverModule` inside the foreground service (push-safe stall detection, 1200/650/300ms slow-node hysteresis, 500ms double-confirm, 3m quarantine, 12-tag carrier affinity, 4-wave `<350ms` early exit).
  - **Full VPN Wi-Fi Hotspot (ADB / Shizuku / Root) & Reordered UI**: Restored `ITetherService.aidl` (v14), `TetherUserService`, `ShizukuTetherManager`, `HotspotClientStore`/`Tracker`, `AdbTetherLauncher`, `TetherBinderProvider`, `HotspotTileService`, Widget Hotspot button, `HotspotClientLimitSheet`, `HotspotAutomationSheet`, `HotspotClientHistorySheet`, `HotspotQrSheet` (SoftAP QR + SSID/password editor), and `AdbDiagnosticSheet`; reordered `TetherHubSheet` with Transparent Wi-Fi VPN Hotspot at #1 top, Live Clients/History #2, Wireless ADB #3, OEM Guide #4, Bank-Safe LAN Proxy #5, and Shizuku/Root #6.
  - **Full Bank Privacy & Continuous Bank Guard**: Restored 3 stealth modes (`debug_only`, `keep_hotspot`, `full`), individual flag toggles, Root/Shizuku/ADB privileged grant chain (`WRITE_SECURE_SETTINGS` + `GET_USAGE_STATS`), `AlarmManager` auto-restore + `BootRecoveryAction`, 1-tap safe bank launch + pinned shortcuts, custom safe apps picker, 3rd-party accessibility audit, VPN 48-app bank/gov bypass (`security_utils.dart` + `AccessView`), and continuous `BankGuardService` foreground watcher.
  - **Full Smart Hub, Carrier Doctor, Multi-Node Speedtest, Presets & Bridges**: Restored exact `v0.9.67` `Optimize4gPreset` (`Mode.global`, Android MTU 1400, `tcpConcurrent: false`, `preferH3: false`, `respectRules: true`, bootstrap `['system']`) & `SpeedBoostPreset` + `android_4g_config_optimizer.dart`; restored Smart Hub Connection Health Score (0–100), 1-tap Smart Self-Heal, Session Footprint & Top 3 Consumers, Reset Cellular IP, 6-site Multi-Web Check, Single-Device Guard, Privacy Max, 7-day Quota Burn Forecast, 7-point Carrier Doctor + clickable category nodes, Top-5 Comparative Speedtest + 1-tap Switcher, Proxies Sparkle & Auto-Failover actions, Dashboard wallpaper transparency & `_MobilePingChip`, On-Demand Add Current Wi-Fi + Auto-VPN, and all 6 native/widget/locale/alert bridges.
  - **Reliable In-App Android APK OTA & Auto-Cleanup**: Restored `canRequestPackageInstalls()` check + `ACTION_MANAGE_UNKNOWN_APP_SOURCES` auto-resume, `FileProvider` (`@xml/update_file_paths`) + `Intent.ACTION_VIEW` with `PackageInstaller.Session` fallback & stale-session cleanup, `AppDownloadManager` metered/roaming support + automatic `releaseDio` HTTP fallback with SHA-256 verification, and complete `UpdateStorageCleaner` cleanup across all private update paths.
- **2026-12-10 (`v0.9.68` — Concord Rust Stable, Full Feature Parity & 100% Accurate Ping, Android ARM64/ARMv7 + Windows x64)**:
  - **100% Accurate Ping Pipeline**: Restored Android mobile delay-test concurrency cap (`4/6/10/16`, default `6`) via dynamic `TaskPool.concurrency` to prevent 4G/5G radio bufferbloat, forwarded strict `expected: '204'` HTTP status validation to Concord's `delay.test` RPC for `/generate_204` endpoints, cleared stale cached green pings to timed-out (`-1`) on probe errors, and wired deterministic post-subscription auto-ping, auto-sort by fastest ping, and hide-timeout proxy filtering.
  - **Clean Production UI & Full `v0.9.67` Restoration**: Removed the corner `PRE` diagonal banner (`AppEnvManager` only banners `SAFE MODE`), restored all 7 Quick Control Center shortcuts in `ToolsView`, restored `DailyTrafficCard` and `CarrierBankCard` on the Dashboard alongside `UsageTodayCard`, restored per-app `AppTrafficSheet` adapted to Concord integer connection IDs with Core-restart reset hygiene, restored Custom Wallpaper 2K/8K (`WallpaperNotifier` + `_WallpaperBackdrop` + `ThemeWallpaperSection`), 1-tap Cloudflare WARP WireGuard profile generation & Portal Account shortcut in `AddProfileMenu`, in-app OTA progress card in `AboutView`, and all missing sections in `GeneralView` and `NetworkListView` (`TunMtuPresetItem`, `SecurityAndPrivacySection`, `HotspotShareSection`).
  - **Android Native Parity & Smart Hub Automation on Rust**: Restored `CarrierPlanProbe` (neutral SIM/carrier diagnostics), `OemCompatHelper`, `RootHotspotManager` + `HotspotTileService`, and on-device Android 11+ Wireless ADB pairing (`adbpair/*` with API 30 Conscrypt fallback) for 1-tap `WRITE_SECURE_SETTINGS` Bank Privacy grant; wired full `SmartHubSheet`, `BankPrivacySheet`, `CarrierPlanSheet`, `TetherHubSheet`, `WindowsHotspotHelper`, `SmartProxyController`, and `SmartHubBackupCodec` v2 across 1,716 synced l10n keys (100% Vietnamese).
- **2026-12-10 (`v0.9.68-pre.1` — Concord Rust Phase 1 Pre-release, Android ARM64/ARMv7 + Windows x64)**:
  - **Concord Rust Base & Fork Identity**: Rebased onto upstream `concord-net/FlClash` (`v0.9.6-pre.2`) with HTTPS submodules `concord` (`999a740b86935482b8622dadd722342caf58b8f7`) and `plugins/prism_ui` (`753da5f87ec0982ccef9dc7ee2be3edd0db462a9`); configured fork repository (`buiduchuy2010qn-prog/FlClash`), resilient platform-scoped OTA discovery with Atom-feed fallback and `SHA256SUMS` verification, remote minimum-version gate (`VersionGateOverlay`), subscription fallback User-Agent + auto-decompression, and isolated pre-release CI/CD workflows pinning `target_commitish` to the release commit (keeping `main` stable `v0.9.67` users unaffected).
  - **Vietnamese Localization & Typography**: Added complete `arb/intl_vi.arb` covering 100% of all 1,552 strings (all upstream Concord `v0.9.6-pre.2` strings for Traffic Usage statistics, IP Purity breakdown, Tailscale mesh networking, MITM remote resources, and core/service fault diagnostics plus all Phase 1 Smart Hub, Security Audit, Bank Guard, and LAN Proxy features); generated `lib/l10n/l10n_vi.dart`, registered `Locale('vi')` (`Tiếng Việt`), localized `VersionGateOverlay`, added Vietnamese diacritic preview in `FontFamilyView` and monospace fallback fonts.
  - **Presets, AdBlock Shield & Safe Dart SNI Override**: Ported serialized Concord-compatible 4G/5G Optimize & Speed Boost presets (BBR congestion control, MTU/DNS tuning, desktop `tun.enable` restore, legacy `v0.9.67` snapshot salvaging), conservative AdBlock Shield rules, and pure-Dart 1-tap custom SNI override capped at 4 MB while keeping upstream fast overlay untouched when blank or oversized and never emitting `x-sni-override`.
  - **Offline Profile Security Audit & Smart Hub Backup v2**: Ported the 12-vector offline YAML profile risk scanner (`auditProfileYaml` with 4 MB / malformed cap at `caution`), trusted-profile management with same-session re-alert on new hard dangers, adaptive `prism_ui` `ProfileSecuritySheet`, and `SmartHubBackupCodec` v2 supporting backward-compatible restoration of `v0.9.67` backups.
  - **Smart Hub, Active-Node Speedtest, Portal Sync & Smart Failover**: Ported `SmartHubSheet`, `SpeedtestSheet` (loopback HTTP proxy throughput/TTFB testing with `hostCredential` support), `LeakCheckSheet`, `CarrierPlanSheet`, `PortalAccountSheet` / `PortalConnectSheet` (zero plaintext password storage), passive foreground/tray `SmartFailoverController` with concurrent-switch/stop/mode/disposal guards, and direct routing to Concord's native `UsageView`.
  - **Android Native Features, Lean LAN Proxy Tether Hub & Windows Shield**: Ported Android Home Screen Widget (`VpnWidgetProvider`/`Controller`/`Store` wired to `ServiceState` & `LiveTelemetry`), `AutoVpnController` + `BootReceiver`, decoupled Bank Guard (`DeveloperPrivacyManager`, `BankGuardService`, `BankModeTileService`, `BankPrivacySheet` gated cleanly on `WRITE_SECURE_SETTINGS` with zero Shizuku/ADB/tether coupling), Android `FLAG_SECURE` & Windows PID-scoped `WDA_EXCLUDEFROMCAPTURE` Privacy Screen Shield, WinRT Base64-safe Toast alerts, `UpdateCleanupReceiver`, and lean LAN `IP:Port` + QR `TetherHubSheet` / `HotspotQrSheet`.
  - **GPL-3.0 Compliance & Release Documentation**: Added [NOTICE.md](NOTICE.md), [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md), and [SECURITY.md](SECURITY.md) with accurate Concord Rust and `prism_ui` submodule attributions, and updated [README.md](README.md), [README_zh_CN.md](README_zh_CN.md), and [RELEASE_NOTES.md](RELEASE_NOTES.md).

## v0.9.5 (2026-11-26)

**Features**

- **about** Icons and even spacing for the update settings on the About page (1951468)
- **window** Pause live updates on desktop while the screen is asleep or locked (0981835)
- **update** Install macOS updates from inside the app (73a0182)
- **proxies** Proxy groups unfold smoothly as one block (94288d7)
- **connection** Connection, request, DNS, outbound IP and log details use smaller text with more room (a27fab5)
- **prism_ui** List rows follow a smaller text size, as they already did a larger one (83214b6)
- **prism_ui** The phone tab bar spaces five tabs and sets out icons and labels as iOS does (219bc95)
- **about** The automatic update check and the update channel moved from General settings to the About page (7b97a68)
- **logs** Filter logs from a button beside search (0db670d)
- **logs** Set the log level from the Logs page (ef7dc6e)
- **requests** Connections become Requests: connections by minute with All, Active and Failed counts, conditions on app, exit, rule or protocol, a timeline for each connection, DNS queries, segments that keep their place, and new rows held under a desktop pointer (9c931f7)
- **update** Choose between stable and prerelease updates in the settings; the prerelease check finds the newest release and names the installed prerelease (562e11f)
- **ui** Lists and cards share one set of margins, so rows line up across pages (8fc8909)
- **dashboard** The dashboard's outbound mode card is titled Outbound, leaving its mode buttons more room (0eb1e11)
- **ui** Grouped lists match iOS 27: row heights, margins, corners and section spacing (79d5a59)
- **logs** On desktop, Logs moves from the sidebar into Tools (46522eb)
- **connections** Connections on macOS, Windows and Linux show the icon of the app that made them (888a1df)
- **navigation** Requests sits right after Proxies in the desktop sidebar (f18f92e)
- **connections** Connections that failed to connect now show in the requests list, with the reason (8736f48)
- **update** When an update has no file to download, the app opens the release page to download it by hand (afe7136)

**Bug Fixes**

- **proxies** A rounder, larger delay test icon on proxy cards (0105a4f)
- **prism_ui** Navigation bar tabs fit their titles, and a tap near a tab's edge selects it (4abbd15)
- **dashboard** Live connections on the dashboard open on the active ones (8682368)
- **rules** The rule type picker and rule lists show rule types as profiles write them, such as DOMAIN-KEYWORD, and rule search finds a rule by that name (9b01010)
- **core** A stop whose answer is lost with the connection to the core no longer turns the proxy back on when the core comes back (06643c3)
- **setup** Restarting the core with TUN on no longer hangs when it has to ask for authorization again (932826b)
- **core** On desktop, a restart asked for while the core is still starting, such as after installing the helper, now restarts it, and the core can start again after a start whose local connection setup hung (f95f0f1)
- **core** On Android, stopping while the core is still starting no longer leaves it running, and a start that failed while sending settings to the core no longer blocks the next start (7a63bb4)
- **probes** Recheck watched service failures with backoff (fee1b89)
- **probes** Service checks recover automatically when a chain switches to a working front proxy (1a57072)
- **setup** Dashboard checks wait for startup to finish when you tap Start as the app opens (fac7b07)
- **l10n** Shorter descriptions in network, DNS and general settings (18eaaea)
- **segmented-control** Segmented controls follow the system's reduce motion setting (a47cac5)
- **connected-button** Screen readers can now switch the dashboard's outbound mode (d45da9d)
- **scaffold** On wider phones the top bar buttons line up with the list cards below them (21846fc)
- **scaffold** Opening search puts the cursor in its field even when something else on the page has the focus (e3b13e7)
- **android** App icons in access control and connections load from the cache instead of being redrawn every day (e3ebcf1)
- **core** On macOS, connections show the app that opened them again (30817b4)
- **window** A hidden window no longer takes the foreground from a full-screen game on Windows (6611671)
- **linux** The Linux window is no longer drawn shifted toward the bottom left on NVIDIA and other drivers without glBlitFramebuffer (0ff56e5)
- **tray** When the menu bar or tray icon cannot be shown, the log says why (746f7b0)
- **macos** Intel Macs render with Skia again, fixing the hang at launch on older GPUs (0d3a33f)
- **dashboard** Service checks show the address Claude and ChatGPT actually saw, not only the node's exit address (b16e2db)
- **core** Gemini check no longer reports Hong Kong and Macau nodes as unsupported (80a86bc)
- **core** macOS no longer collects defunct dscacheutil processes each time TUN is turned on or off (e7b017e)
- **config** The default bypass list no longer skips the proxy for public 172.2* addresses, and the default fake-ip filter names Windows' real connectivity check hosts (80cc61b)
- **ui** Pages open and close again after the display sleeps or changes (ce13953)

**Performance**

- **code_forge** Large files open in the editor without a pause (c5c7ef0)
- **db** Profiles with many rules, groups or proxies open and update without stalling the screen (c8d1e9d)
- **route** Pages that load their data open at once with a spinner instead of pausing before they slide in (b2267cb)
- **android** Use less battery on Android in the background (7393ea4)
- **ui** Open list editors and pages over others more smoothly (8eb40a9)
- **dashboard** Smoother dashboard and tab switches, with one redraw a second while connected (edc6709)
- **proxies** Smoother proxy pages when switching groups, sorting and scrolling (e21abb4)
- **prism_ui** Swiping back on phones drops fewer frames (49df9ea)

## v0.9.4 (2026-11-19)

**Features**

- **dashboard** One status button gathers core, update and resource states, with counts, download progress and new card icons (a89b339)
- **rules** Added rules can go to named custom exits; a profile's script and added rules run together and open from the extend page (c8b34f2)
- **proxy** PAC mode for the desktop system proxy; new Windows installs bypass <local>; GTK apps on KDE Plasma follow the proxy (7633c3c)
- **dns** respect-rules, hosts and cache-algorithm in the DNS overrides; macOS system DNS through tun.dns-mode native (ca2693a)
- **logs** Open a log on a phone to select and copy it (c85bf3a)
- **resources** Geo resources update automatically by default (1b2ea11)
- **desktop** Impeller on Windows and Intel Macs; the Apple Silicon download no longer carries Intel code (848583d)
- Update the core to mihomo v1.19.34, with editor completion for its new keys (e57e5ac)

**Bug Fixes**

- **core** A start that fails or a lost Core says why; a mixed port of 0 is replaced; the mixed port opens without a profile (8298573)
- **config** Process rules match by default; picked override keys are written as set, empty included (044f5b5)
- **android** WireGuard, Hysteria2 and TUIC reconnect after a network change; core sockets opened before the VPN are protected (b13cf52)
- **dashboard** Service and exit IP checks no longer fail while the proxy starts, stops or changes network (408aaa9)
- **core** HTTPUpgrade share links no longer import as WebSocket (47824d4)
- **connections** App icons show whenever the app is known and keep their place while loading (5c5964f)
- **desktop** macOS tray windows stay on the current Space; windows use the target display's scale; AppImage without a bundled libstdc++; cleaner deb removal; the Windows installer only stops its own processes (c620dc9)
- **ui** Pages open at the top and on the selected profile; sheets open from sheets as pages; the editor shows its spinner and grows its sheet; calmer success and warning colors; remote icons hold their size (b08bcd9)

**Performance**

- **connections** Connections rank and sort off the UI thread; proxy and group icons use less memory (19fb1b0)

## v0.9.3 (2026-11-04)

**Features**

- **connections** Merged requests and connections; quick edit lists (52b975f)
- **ui** iOS 27 transitions, press and text selection; smoother pages (bb47f2c)
- **update** Download and install updates in the app (b8f84b3)
- **core** One delay test timeout; VPN crash and startup fixes (2a5a42c)

**Bug Fixes**

- **core** Auto-select leaves an unusable first node at once (7d5db7e)
- **access** Keep selections a filter hides (63aaf6d)

## v0.9.2 (2026-10-24)

**Features**

- **access** Access control state shown in a bar at the bottom (e8aac17)
- **config** Optional general overrides; settings apply sooner (5d6552d)
- **dashboard** IP quality cached for 3 days; simpler Android dashboard (8176cce)
- Update the core to mihomo v1.19.33 (0817c3b)
- **tray** Colored tray status icons; monochrome option on macOS (bbfafde)
- **desktop** Sidebar blur; Windows fixes; keeps system proxies FlClash didn't set (6928521)
- **profiles** Profile QR codes, phone-to-TV links, more proxy fields (eaaf3e3)
- **proxies** Add proxies to local proxies; adjustable delay test timeout (0f9f89c)
- **theme** Higher-contrast dark mode and a refreshed app icon (a4fc067)
- **ui** iOS-style docked search and menus; bar buttons lift on hover (0d98a9d)
- **ui** iOS-style switches, stretchy sheets, menus and long-press reordering (ae902ed)
- **ui** Pages scroll under the Android navigation bar (4837fb3)
- **core** Clear the DNS cache by hand or on network change (09e7e56)

**Bug Fixes**

- **android** Opening the app no longer reloads a running VPN (99b3381)

**Performance**

- **editor** Smoother editor for large files and in sheets (7035edd)

## v0.9.1 (2026-10-17)

**Breaking Changes**

- **network** Desktop TUN keys follow the profile unless picked; changed values carry over (cb08088)

**Features**

- **l10n** French, Spanish and Korean translations (f43755c)
- **android** No more Firebase analytics or crash reporting (bc72bba)
- **network** Per-key desktop TUN settings; system proxy and tray fixes (cb08088)
- **theme** Redesigned theme colors and color styles (5eafd7a)
- **dashboard** A redesigned dashboard around the current exit (9bd258f)
- **profiles** Profile-detail resources and include-all in custom groups (0bac500)
- **proxies** Proxy groups as cards, group tabs as chips (2ea52fd)
- **views** Sortable tables for connections, requests and DNS (da6fb0a)
- **ui** Optional two-tier Liquid Glass and slide-to-pick menus (7c9627f)
- **ui** iOS-style surfaces, alerts and sheets; clearer TV focus (9bd2286)

**Bug Fixes**

- **ui** Fix pasting and Chinese input in text fields (5607f70)
- **core** Large profiles no longer crash; downloads trust core CAs (5984c16)

**Performance**

- **android** Smoother Android UI while the proxy is busy (2201c19)

## v0.9.0 (2026-10-14)

**Breaking Changes**

- **views** DNS and NTP override toggles are removed; picked keys apply to every profile (491fae1)
- **database** Custom overwrites are removed; rebuild them as custom profiles (1677024)

**Features**

- **views** Per-key DNS, NTP, sniffer and TUN settings (491fae1)
- **profiles** Custom profiles (3abda78)
- **ui** Stacked sheets, context menus and a sort mode (8c43053)
- **providers** DNS, Hosts and ports apply without a restart (532ebf0)
- **android** Launcher shortcuts and one-step on-demand access (d3fa225)
- **core** Share link import and mrs rule sets (2fa2f7f)

**Bug Fixes**

- **database** Unreadable settings no longer block startup or restores (1677024)
- **desktop** Windows and Linux desktop fixes (94a25f4)
- **core,helper** The elevated Core only answers its owner (d780cb8)

## v0.8.99 (2026-10-03)

**Features**

- **editor** Editor word wrap and snippets (e131675)
- **dashboard** More dashboard cards (e62afb7)
- **views** Hide timed-out nodes and search every list (8378c70)
- **ui** Sidebar, floating dock and drag to go back (841d603)
- **ui** New app glyphs, empty states and theme page (ee6a497)
- **overwrite** Invalid override warnings and rule presets (46fb7fe)
- **config** DNS query log and per-key DNS/NTP overrides (a390a42)
- **core** Proxied service checks and outbound IP risk (8068e68)
- **platform** Tray hotkeys, node delays and a delay test (1e97716)

**Bug Fixes**

- **core** A changed resource link is now used by the next sync and by auto update (ff23f30)
- **core** DNS lookups no longer fail on networks that report no DNS servers (e55f6d1)
- **proxies** Smaller icons in icon-only group headers (786a6ab)
- **core,android** Push notifications reconnect in Doze (1e9955d)
- **backup,database** Restores never apply halfway (bee8f24)

## v0.8.98 (2026-09-14)

**Bug Fixes**

- **resources** Refresh the geo file size and time after an update finishes (c5bf5bd)
- **core** Keep the core running while Windows sleeps with the app suspended (60f371a)

## v0.8.97 (2026-09-10)

**Features**

- **ui** Rework the app UI and refresh the localization (26cfbaf)
- **app** Rework the app layer and window handling, and add proxy authentication (aaf934c)
- **desktop** Rework the desktop runners, packaging, and native build (c0fcbc0)
- **android** Rework the Android VPN service and lifecycle handling (ae29f38)
- **plugins** Rework the desktop plugins and add the Helper service and Rust bridge (adf715f)
- **core** Rework the core IPC and process lifecycle (c6eaa0a)

<!-- changelog:frozen -->
<!-- Entries below predate the structured pipeline. Their wording is kept as written; only the heading and list style were normalized. -->

## v0.8.96 (2026-08-17)

- Optimize commented policy
- Fix whole group delay test failing on Windows
- Optimize package icon loading and connections polling

## v0.8.95 (2026-08-14)

- Optimize core service
- Optimize Android TV launcher icon
- Optimize back navigation
- Optimize more details
- Fix some issues
- Optimize app layout
- Optimize focus control
- Adjust android process

## v0.8.94 (2026-07-11)

- Fix macos performance issue
- Support custom global-ua
- Update core
- Optimize some details
- Fix linux silent launching not working

## v0.8.93 (2026-05-29)

- Support custom overwrite
- Support run on demand
- Optimize windows ipc
- Optimize windows arm64
- Optimize build
- Optimize some details
- Update core

## v0.8.92 (2026-02-02)

- Add sqlite store
- Optimize android quick action
- Optimize backup and restore
- Optimize more details

## v0.8.91 (2025-12-12)

- Fix windows some issues
- Optimize overwrite handle
- Optimize access control page
- Optimize some details

## v0.8.90 (2025-10-08)

- Fix android tile service
- Support append system DNS
- Fix some issues
- Update changelog

## v0.8.89 (2025-09-27)

- Fix some issues
- Optimize Windows service mode
- Update core
- Update changelog

## v0.8.88 (2025-09-23)

- Add android separates the core process
- Support core status check and force restart
- Optimize proxies page and access page
- Update flutter and pub dependencies
- Update go version
- Optimize more details
- Update changelog

## v0.8.87 (2025-07-29)

- Optimize desktop view
- Optimize logs, requests, connection pages
- Optimize windows tray auto hide
- Optimize some details
- Update core
- Update changelog

## v0.8.86 (2025-06-15)

- Fix windows tun issues
- Optimize android get system dns
- Optimize more details
- Update changelog

## v0.8.85 (2025-06-07)

- Support override script
- Support proxies search
- Support svg display
- Optimize config persistence
- Add some scenes auto close connections
- Update core
- Optimize more details

## v0.8.84 (2025-05-01)

- Fix windows service verify issues
- Update changelog

## v0.8.83 (2025-05-01)

- Add windows server mode start process verify
- Add linux deb dependencies
- Add backup recovery strategy select
- Support custom text scaling
- Optimize the display of different text scale
- Optimize windows setup experience
- Optimize startTun performance
- Optimize android tv experience
- Optimize default option
- Optimize computed text size
- Optimize hyperOS freeform window
- Add developer mode
- Update core
- Optimize more details
- Add issues template
- Update changelog

## v0.8.82 (2025-04-18)

- Optimize android vpn performance
- Add custom primary color and color scheme
- Add linux nad windows arm release
- Optimize requests and logs page
- Fix map input page delete issues
- Update changelog

## v0.8.81 (2025-04-08)

- Add rule override
- Update core
- Optimize more details
- Update changelog

## v0.8.80 (2025-03-10)

- Optimize dashboard performance
- Fix some issues
- Fix unselected proxy group delay issues
- Fix asn url issues
- Update changelog

## v0.8.79 (2025-03-07)

- Fix tab delay view issues
- Fix tray action issues
- Fix get profile redirect client ua issues
- Fix proxy card delay view issues
- Add Russian, Japanese adaptation
- Fix some issues
- Update changelog

## v0.8.78 (2025-03-05)

- Fix list form input view issues
- Fix traffic view issues
- Update changelog

## v0.8.77 (2025-03-05)

- Optimize performance
- Update core
- Optimize core stability
- Fix linux tun authority check error
- Fix some issues
- Fix scroll physics error
- Update changelog

## v0.8.75 (2025-02-09)

- Add windows storage corruption detection
- Fix core crash caused by windows resource manager restart
- Optimize logs, requests, access to pages
- Fix macos bypass domain issues
- Update changelog

## v0.8.74 (2025-02-03)

- Fix some issues
- Update changelog

## v0.8.73 (2025-02-02)

- Update popup menu
- Add file editor
- Fix android service issues
- Optimize desktop background performance
- Optimize android main process performance
- Optimize delay test
- Optimize vpn protect
- Update changelog

## v0.8.72 (2025-01-10)

- Update core
- Fix some issues
- Update changelog

## v0.8.71 (2025-01-09)

- Remake dashboard
- Optimize theme
- Optimize more details
- Update flutter version
- Update changelog

## v0.8.70 (2024-12-09)

- Support better window position memory
- Add windows arm64 and linux arm64 build script
- Optimize some details

## v0.8.69 (2024-12-06)

- Remake desktop
- Optimize change proxy
- Optimize network check
- Fix fallback issues
- Optimize lots of details
- Update change.yaml
- Fix android tile issues
- Fix windows tray issues
- Support setting bypassDomain
- Update flutter version
- Fix android service issues
- Fix macos dock exit button issues
- Add route address setting
- Optimize provider view
- Update changelog
- Update CHANGELOG.md

## v0.8.67 (2024-11-09)

- Add android shortcuts
- Fix init params issues
- Fix dynamic color issues
- Optimize navigator animate
- Optimize window init
- Optimize fab
- Optimize save

## v0.8.66 (2024-10-26)

- Fix the collapse issues
- Add fontFamily options

## v0.8.65 (2024-10-26)

- Update core version
- Update flutter version
- Optimize ip check
- Optimize url-test

## v0.8.64 (2024-10-12)

- Update release message
- Init auto gen changelog
- Fix windows tray issues
- Fix urltest issues
- Add auto changelog
- Fix windows admin auto launch issues
- Add android vpn options
- Support proxies icon configuration
- Optimize android immersion display
- Fix some issues
- Optimize ip detection
- Support android vpn ipv6 inbound switch
- Support log export
- Optimize more details
- Fix android system dns issues
- Optimize dns default option
- Fix some issues
- Update readme

## v0.8.60 (2024-09-17)

- Fix build error2
- Fix build error
- Support desktop hotkey
- Support android ipv6 inbound
- Support android system dns
- fix some bugs

## v0.8.59 (2024-09-09)

- Fix delete profile error

## v0.8.58 (2024-09-08)

- Fix submit error 2
- Fix submit error
- Optimize DNS strategy
- Fix the problem that the tray is not displayed in some cases
- Optimize tray
- Update core
- Fix some error

## v0.8.57 (2024-09-02)

- Fix tun update issues
- Add DNS override
- Fixed some bugs
- Optimize more detail
- Add Hosts override

## v0.8.56 (2024-08-26)

- fix android tip error
- fix windows auto launch error

## v0.8.55 (2024-08-25)

- Fix windows tray issues
- Optimize windows logic
- Optimize app logic
- Support windows administrator auto launch
- Support android close vpn

## v0.8.53 (2024-08-15)

- Change flutter version
- Support profiles sort
- Support windows country flags display
- Optimize proxies page and profiles page columns

## v0.8.52 (2024-08-11)

- Update flutter version
- Update version
- Update timeout time
- Update access control page
- Fix bug

## v0.8.51 (2024-08-05)

- Optimize provider page
- Optimize delay test
- Support local backup and recovery
- Fix android tile service issues

## v0.8.49 (2024-07-31)

- Fix linux core build error
- Add proxy-only traffic statistics
- Update core
- Optimize more details
- Merge pull request #140 from txyyh/main
- 添加自建 F-Droid 仓库相关 workflow
- Rename readme fingerprint
- Rename workflow deploy repo name
- Add download guide to README
- Add push release files to fdroid-repo

## v0.8.48 (2024-07-25)

- Optimize proxies page
- Fix ua issues
- Optimize more details

## v0.8.47 (2024-07-22)

- Fix windows build error

## v0.8.46 (2024-07-22)

- Update app icon
- Fix desktop backup error
- Optimize request ua
- Change android icon
- Optimize dashboard

## v0.8.44 (2024-07-18)

- Remove request validate certificate
- Sync core

## v0.8.43 (2024-07-18)

- Fix windows error

## v0.8.42 (2024-07-18)

- Fix setup.dart error
- Fix android system proxy not effective
- Add macos arm64

## v0.8.41 (2024-07-17)

- Optimize proxies page
- Support mouse drag scroll
- Adjust desktop ui
- Revert "Fix android vpn issues"
- This reverts commit 891977408e6938e2acd74e9b9adb959c48c79988.

## v0.8.40 (2024-07-15)

- Fix android vpn issues
- Fix android vpn issues
- Rollback partial modification

## v0.8.39 (2024-07-15)

- Fix the problem that ui can't be synchronized when android vpn is occupied by an external
- Override default socksPort,port

## v0.8.38 (2024-07-14)

- Fix fab issues

## v0.8.37 (2024-07-14)

- Update version
- Fix the problem that vpn cannot be started in some cases
- Fix the problem that geodata url does not take effect

## v0.8.36 (2024-07-13)

- Update ua
- Fix change outbound mode without check ip issues
- Separate android ui and vpn
- Fix url validate issues 2
- Add android hidden from the recent task
- Add geoip file
- Support modify geoData URL

## v0.8.35 (2024-07-07)

- Fix url validate issues
- Fix check ip performance problem
- Optimize resources page

## v0.8.34 (2024-07-04)

- Add ua selector
- Support modify test url
- Optimize android proxy
- Fix the error that async proxy provider could not selected the proxy

## v0.8.33 (2024-07-01)

- Fix android proxy error
- Fix submit error
- Add windows tun
- Optimize android proxy
- Optimize change profile
- Update application ua
- Optimize delay test

## v0.8.32 (2024-06-28)

- Fix android repeated request notification issues

## v0.8.31 (2024-06-28)

- Fix memory overflow issues

## v0.8.30 (2024-06-27)

- Optimize proxies expansion panel 2
- Fix android scan qrcode error

## v0.8.29 (2024-06-27)

- Optimize proxies expansion panel
- Fix text error

## v0.8.28 (2024-06-26)

- Optimize proxy
- Optimize delayed sorting performance
- Add expansion panel proxies page
- Support to adjust the proxy card size
- Support to adjust proxies columns number
- Fix autoRun show issues
- Fix Android 10 issues
- Optimize ip show

## v0.8.26 (2024-06-22)

- Add intranet IP display
- Add connections page
- Add search in connections, requests
- Add keyword search in connections, requests, logs
- Add basic viewing editing capabilities
- Optimize update profile

## v0.8.25 (2024-06-19)

- Update version
- Fix the problem of excessive memory usage in traffic usage.
- Add lightBlue theme color
- Fix start unable to update profile issues
- Fix flashback caused by process

## v0.8.23 (2024-06-16)

- Add build version
- Optimize quick start
- Update system default option

## v0.8.22 (2024-06-16)

- Update build.yml
- Fix android vpn close issues
- Add requests page
- Fix checkUpdate dark mode style error
- Fix quickStart error open app
- Add memory proxies tab index
- Support hidden group
- Optimize logs
- Fix externalController hot load error

## v0.8.21 (2024-06-13)

- Add tcp concurrent switch
- Add system proxy switch
- Add geodata loader switch
- Add external controller switch
- Add auto gc on trim memory
- Fix android notification error

## v0.8.20 (2024-06-12)

- Fix ipv6 error
- Fix android udp direct error
- Add ipv6 switch
- Add access all selected button
- Remove android low version splash

## v0.8.19 (2024-06-10)

- Update version
- Add allowBypass
- Fix Android only pick .text file issues

## v0.8.18 (2024-06-09)

- Fix search issues

## v0.8.17 (2024-06-09)

- Fix LoadBalance, Relay load error
- Fix build.yml4
- Fix build.yml3
- Fix build.yml2
- Fix build.yml
- Add search function at access control
- Fix the issues with the profile add button to cover the edit button
- Adapt LoadBalance and Relay
- Add arm
- Fix android notification icon error

## v0.8.16 (2024-06-08)

- Add one-click update all profiles
- Add expire show

## v0.8.15 (2024-06-06)

- Temp remove tun mode
- Remove macos in workflow
- Change go version

## v0.8.14 (2024-06-06)

- Update Version
- Fix tun unable to open

## v0.8.13 (2024-06-06)

- Optimize delay test2
- Optimize delay test
- Add check ip
- add check ip request

## v0.8.12 (2024-06-06)

- Fix the problem that the download of remote resources failed after GeodataMode was turned on, which caused the
  application to flash back.
- Fix edit profile error
- Fix quickStart change proxy error
- Fix core version

## v0.8.10 (2024-06-05)

- Fix core version

## v0.8.9 (2024-06-05)

- Update file_picker
- Add resources page
- Optimize more detail
- Add access selected sorted
- Fix notification duplicate creation issue
- Fix AccessControl click issue

## v0.8.7 (2024-05-31)

- Fix Workflow
- Fix Linux unable to open
- Update README.md 3
- Create LICENSE
- Update README.md 2
- Update README.md
- Optimize workFlow

## v0.8.6 (2024-05-31)

- optimize checkUpdate

## v0.8.5 (2024-05-30)

- Fix submit error

## v0.8.4 (2024-05-30)

- add WebDAV
- add Auto check updates
- Optimize more details
- optimize delayTest

## v0.8.2 (2024-05-15)

- upgrade flutter version

## v0.8.1 (2024-05-15)

- Update kernel
- Add import profile via QR code image

## v0.8.0 (2024-05-11)

- Add compatibility mode and adapt clash scheme.

## v0.7.14 (2024-05-07)

- update Version
- Reconstruction application proxy logic

## v0.7.13 (2024-05-06)

- Fix Tab destroy error

## v0.7.12 (2024-05-06)

- Optimize repeat healthcheck

## v0.7.11 (2024-05-06)

- Optimize Direct mode ui

## v0.7.10 (2024-05-06)

- Optimize Healthcheck
- Remove proxies position animation, improve performance
- Add Telegram Link
- Update healthcheck policy
- New Check URLTest
- Fix the problem of invalid auto-selection

## v0.7.8 (2024-05-05)

- New Async UpdateConfig
- add changeProfileDebounce
- Update Workflow
- Fix ChangeProfile block
- Fix Release Message Error

## v0.7.7 (2024-05-04)

- Update Selector 2

## v0.7.6 (2024-05-04)

- Update Version
- Fix Proxies Select Error

## v0.7.5 (2024-05-03)

- Fix the problem that the proxy group is empty in global mode.
- Fix the problem that the proxy group is empty in global mode.

## v0.7.4 (2024-05-03)

- Add ProxyProvider2

## v0.7.3 (2024-05-03)

- Add ProxyProvider
- Update Version
- Update ProxyGroup Sort
- Fix Android quickStart VpnService some problems

## v0.7.1 (2024-05-01)

- Update version
- Set Android notification low importance
- Fix the issue that VpnService can't be closed correctly in special cases
- Fix the problem that TileService is not destroyed correctly in some cases
- Adjust tab animation defaults
- Add Telegram in README_zh_CN.md
- Add Telegram

## v0.7.0 (2024-04-30)

- update mobile_scanner
- Initial commit
