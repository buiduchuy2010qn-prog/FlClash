# Third-Party Notices & Open-Source Component Inventory

This repository is distributed under the **GNU General Public License v3.0** ([LICENSE](LICENSE)) and incorporates or depends on the following open-source components verified in this codebase. Each component remains subject to its respective license terms and copyright notices.

| Component | Path / Source | License | Attribution / Notes |
| --- | --- | --- | --- |
| **FlClash (Upstream)** | [`concord-net/FlClash`](https://github.com/concord-net/FlClash) (originally [`chen08209/FlClash`](https://github.com/chen08209/FlClash)) | GNU GPL-3.0 | See verbatim [LICENSE](LICENSE) (674 lines) |
| **Concord Core** | [`concord`](concord) (`c3854c5a6165046d4ed44d3a7ad57be80622f78f`) | GNU GPL-3.0 | See [concord/LICENSE](concord/LICENSE); fork [`buiduchuy2010qn-prog/concord`](https://github.com/buiduchuy2010qn-prog/concord) based on upstream [`concord-net/concord`](https://github.com/concord-net/concord); includes Rust crates (`concord/Cargo.toml`) and Go Tailscale netstack bridge (`concord/crates/tsnet/go/go.mod`) |
| **prism_ui Plugin** | [`plugins/prism_ui`](plugins/prism_ui) (`753da5f87ec0982ccef9dc7ee2be3edd0db462a9`) | GNU GPL-3.0 | See [plugins/prism_ui/LICENSE](plugins/prism_ui/LICENSE); upstream [`chen08209/prism_ui`](https://github.com/chen08209/prism_ui) |
| **code_forge Plugin** | [`plugins/code_forge`](plugins/code_forge) | MIT License | `Copyright (c) 2025 FlClash`, `Copyright (c) 2025 Athul A S`; see [plugins/code_forge/LICENSE](plugins/code_forge/LICENSE) |
| **dynamic_color Plugin** | [`plugins/dynamic_color`](plugins/dynamic_color) | Apache License 2.0 | See [plugins/dynamic_color/LICENSE](plugins/dynamic_color/LICENSE) |
| **rust_api Native Bridge** | [`plugins/rust_api`](plugins/rust_api) | GNU GPL-3.0 (repository component) | Part of this GPL-3.0 work; links `flutter_rust_bridge` (MIT), `rquickjs` / QuickJS (MIT), `tokio` (MIT), `ropey` (MIT), and `encoding_rs` (Apache-2.0 / MIT) |
| **Dart QR Matrix Renderer** | [`lib/ui/qr_matrix.dart`](lib/ui/qr_matrix.dart) | BSD-3-Clause | `Copyright 2014, the Dart QR project authors. All rights reserved.` |
| **Flutter SDK, Rust & Go Toolchains** | External build toolchains | BSD-3-Clause / MIT / Apache-2.0 | Standard runtime and tooling libraries |

## GPL-3.0 Compatibility Notice
* Per GNU GPL v3.0, all MIT, Apache-2.0, and BSD-3-Clause notices embedded in the files above are preserved intact alongside the repository's GNU GPL v3.0 license ([LICENSE](LICENSE)) and fork modification notice ([NOTICE.md](NOTICE.md)).
* For complete dependency metadata, see [pubspec.yaml](pubspec.yaml), [concord/Cargo.toml](concord/Cargo.toml), and [concord/crates/tsnet/go/go.mod](concord/crates/tsnet/go/go.mod).
