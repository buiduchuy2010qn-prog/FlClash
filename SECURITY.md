# Security Policy

## Scope & Supported Versions
This repository provides an independent, GNU GPL-3.0-licensed fork of FlClash maintained for Vietnamese localization, Concord Rust core integration, Android VPN hotspot/bank-privacy tooling, and multi-platform verified OTA delivery.

- Active stable releases on `main`:
  - **Android**: `v0.9.101` (`arm64` / `armv7`, V2 signing cert `598f9a010b2ac49856a426b281e737c05735fc8877df665d787340eb905d81ce`, 16 KB ELF aligned on ARM64)
  - **Windows**: `v0.9.80` (`amd64` setup `.exe` & portable `.zip`)
- In-app OTA updates verify package integrity against release `FlClash-<version>-SHA256SUMS` and `manifest.json` prior to installation, and remote minimum-version checks (`min_version.json`) fail open when offline.
- Only general-purpose open-source client code is distributed here; no hosted proxy servers, commercial subscriptions, or user credentials are bundled.

## Reporting a Vulnerability
If you discover a security issue in this fork's modifications (such as update verification, version gating, hotspot/privilege boundaries, local service bindings, or configuration handling):

1. Do **not** disclose exploitable details publicly before a fix is prepared.
2. Open a private vulnerability report via GitHub Security Advisories (`Private vulnerability reporting`) on [buiduchuy2010qn-prog/FlClash](https://github.com/buiduchuy2010qn-prog/FlClash/security/advisories/new) (or contact `@buiduchuy2010qn-prog` directly with reproduction steps and affected versions).
3. For vulnerabilities originating in the upstream **FlClash** client or **Concord** core, please also follow upstream disclosure channels:
   - https://github.com/concord-net/FlClash/security
   - https://github.com/concord-net/concord/security

## Copyright, License & Trademark Inquiries
Upstream authors, contributors, or rights holders who have questions or requests regarding GNU GPL-3.0 compliance, attribution, trademarks, or repository notices are invited to contact the fork maintainer privately through GitHub Security Advisories (`Private vulnerability reporting`) on [buiduchuy2010qn-prog/FlClash](https://github.com/buiduchuy2010qn-prog/FlClash) so any concern can be verified and addressed promptly.

## License & Compliance
All modifications remain licensed under the GNU General Public License v3.0 ([LICENSE](LICENSE)). Please review [NOTICE.md](NOTICE.md) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for upstream attribution, component licenses, warranty disclaimers, and acceptable use terms.
