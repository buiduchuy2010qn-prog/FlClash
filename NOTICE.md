# Legal Notice & GNU GPL-3.0 Modification Statement (FlClash)

## English Notice (GNU GPL v3.0 Sections 4, 5, 6, 15 & 16)

### 1. Upstream Attribution & Third-Party Licenses
* **Upstream Project:** **[concord-net/FlClash](https://github.com/concord-net/FlClash)** and original **[chen08209/FlClash](https://github.com/chen08209/FlClash)** (licensed under GNU GPL v3.0). Original copyright notices are preserved verbatim.
* **Core Engine:** **[concord-net/concord](https://github.com/concord-net/concord)** (Rust core engine, licensed under GNU GPL v3.0, pinned submodule commit `999a740b86935482b8622dadd722342caf58b8f7`).
* **Bundled Dependencies & Plugins:** **Flutter** (BSD-3-Clause), **Rust & Go standard libraries** (MIT / Apache-2.0 / BSD-3-Clause), **prism_ui** (`plugins/prism_ui`, pinned submodule commit `753da5f87ec0982ccef9dc7ee2be3edd0db462a9`), and additional bundled libraries listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

### 2. Prominent Notice of Modification (GPL v3.0 Section 5(a) & 5(b))
* **Modified Fork (`v0.9.4` – `v0.9.68-pre.1`, November – December 2026):** **Copyright (C) 2026 Bùi Đức Huy (`@buiduchuy2010qn-prog`)** — [buiduchuy2010qn-prog/FlClash](https://github.com/buiduchuy2010qn-prog/FlClash).
* Pursuant to **GNU GPL v3.0 Section 5(a)**, this notice states prominently that this repository is a modified version of [concord-net/FlClash](https://github.com/concord-net/FlClash) (originally [chen08209/FlClash](https://github.com/chen08209/FlClash)) introducing full Vietnamese localization and diacritic typography support across 8 languages, fork-scoped OTA release discovery with Atom-feed fallback and `SHA256SUMS` verification, localized remote minimum-version gate protection, subscription download compatibility improvements, pre-release channel isolation for Concord Rust Phase 1 builds, and compliance documentation. Dated modification summaries are recorded in [CHANGELOG.md](CHANGELOG.md).
* Pursuant to **GNU GPL v3.0 Section 5(b) & 5(c)**, the entire modified work is licensed under the GNU General Public License v3.0 ([LICENSE](LICENSE)), with no additional restrictions imposed beyond those explicitly permitted by GPL v3.0.

### 3. In-App Legal Notices & Corresponding Source (GPL v3.0 Sections 5(d) & 6)
* **Interactive Legal Notices (Section 5(d)):** All Appropriate Legal Notices, license disclosures (`GPL-3.0`), and the disclaimer screen are preserved inside the application UI ([about.dart](lib/views/about.dart) and [disclaimer.dart](lib/views/disclaimer.dart)).
* **Corresponding Source (Section 6):** Complete Corresponding Source for every binary release—including git release tags, pinned submodules (`concord` at `999a740b86935482b8622dadd722342caf58b8f7`, `plugins/prism_ui` at `753da5f87ec0982ccef9dc7ee2be3edd0db462a9`), packaging scripts ([tool/package.dart](tool/package.dart)), and release verification files (`SHA256SUMS` and `manifest.json`)—is publicly available in this repository at zero cost.

### 4. Disclaimer of Warranty & Non-Affiliation (GPL v3.0 Sections 15 & 16)
* **NO WARRANTY:** Distributed **"AS IS"**, WITHOUT WARRANTY OF ANY KIND, either express or implied, as detailed in **Sections 15 & 16** of [LICENSE](LICENSE).
* **Non-Affiliation & Trademarks:** This fork is maintained independently by `@buiduchuy2010qn-prog` and is **not affiliated with, endorsed by, or sponsored by** `concord-net`, `@chen08209`, Google, or any upstream maintainers. Upstream original authors are not responsible for any issues introduced in modified or distributed builds of this fork.

### 5. Acceptable Use, Lawful Scope & Rights-Holder Contact
* This software is strictly a general-purpose, open-source network proxy client interface. It bundles no hosted proxy servers, no commercial subscriptions, and no account credentials.
* Users are solely responsible for configuring lawful, authorized endpoints and complying with applicable local laws and network terms of service.
* **Copyright, License & Trademark Inquiries:** Upstream maintainers or rights holders may contact `@buiduchuy2010qn-prog` privately via GitHub Security Advisories / Private Vulnerability Reporting as described in [SECURITY.md](SECURITY.md) for prompt review and resolution.

---

## Thông Báo Bản Quyền & Sửa Đổi (Tiếng Việt — GNU GPL v3.0)

* **Dự án gốc & Nhân lõi:** Kế thừa từ **[concord-net/FlClash](https://github.com/concord-net/FlClash)** cùng dự án khởi nguồn **[chen08209/FlClash](https://github.com/chen08209/FlClash)** (GNU GPL v3.0) và nhân lõi Rust **[concord-net/concord](https://github.com/concord-net/concord)** (GNU GPL v3.0, mã commit submodule `999a740b86935482b8622dadd722342caf58b8f7`), cùng submodule `plugins/prism_ui` (`753da5f87ec0982ccef9dc7ee2be3edd0db462a9`), sử dụng **Flutter** (BSD-3-Clause) và các thành phần bên thứ ba liệt kê tại [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
* **Bản phân nhánh đã sửa đổi (`v0.9.4` – `v0.9.68-pre.1`, 11–12/2026 — Mục 5(a) & 5(b) GPL v3.0):** **Copyright (C) 2026 Bùi Đức Huy (`@buiduchuy2010qn-prog`)**. Bản phân nhánh bổ sung bản địa hóa Tiếng Việt đầy đủ & tối ưu hiển thị dấu tiếng Việt trên 8 ngôn ngữ, cơ chế phát hiện và xác minh cập nhật OTA đa nền tảng qua `SHA256SUMS` có dự phòng Atom Feed, lớp kiểm tra phiên bản tối thiểu đã Việt hóa, cải thiện tương thích tải hồ sơ đăng ký, tách kênh phát hành thử nghiệm cho giai đoạn chuyển đổi nhân Concord Rust và tài liệu tuân thủ bản quyền; chi tiết thay đổi theo ngày được ghi tại [CHANGELOG.md](CHANGELOG.md). Toàn bộ tác phẩm tiếp tục được phát hành theo **[GNU GPL-3.0](LICENSE)** và giữ nguyên toàn vẹn thông báo bản quyền tác giả gốc.
* **Thông báo pháp lý trong ứng dụng & Mã nguồn tương ứng (Mục 5(d) & 6 GPL v3.0):** Ứng dụng giữ nguyên màn hình Tuyên bố miễn trừ trách nhiệm & Giấy phép ([about.dart](lib/views/about.dart), [disclaimer.dart](lib/views/disclaimer.dart)). Toàn bộ mã nguồn tương ứng (bao gồm tag phát hành, commit submodule `concord` và `plugins/prism_ui`, script đóng gói [tool/package.dart](tool/package.dart), tệp kiểm tra `SHA256SUMS` và `manifest.json`) được công khai đầy đủ trên kho lưu trữ này.
* **Miễn trừ bảo hành, Không liên kết & Mục đích sử dụng hợp pháp (Mục 15 & 16 GPL v3.0):** Phần mềm được cung cấp nguyên trạng (**"AS IS"**), không có bất kỳ bảo hành nào. Đây là bản phân nhánh độc lập, không liên kết hay đại diện cho `concord-net`, tác giả gốc `@chen08209` hoặc các bên thứ ba. Ứng dụng chỉ là công cụ khách (client) định tuyến mạng đa mục đích hợp pháp; không cung cấp máy chủ, gói dịch vụ hay thông tin đăng nhập. Chủ sở hữu bản quyền/nhãn hiệu có thể liên hệ riêng tư qua kênh hướng dẫn trong [SECURITY.md](SECURITY.md) để được xử lý nhanh chóng.
