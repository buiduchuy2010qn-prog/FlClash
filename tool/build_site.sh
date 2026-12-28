#!/usr/bin/env bash
set -euo pipefail

repo="${SITE_REPOSITORY:-buiduchuy2010qn-prog/FlClash}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="${1:-$root/build/site}"

if ! command -v node >/dev/null; then
  echo "error: tool/render_site.mjs needs Node.js on PATH" >&2
  exit 1
fi

rm -rf "$out"
mkdir -p "$out"
cp -R "$root/site/." "$out/"
cp "$root/snapshots/preview.png" "$root/snapshots/preview-dark.png" "$out/"
cp "$root/assets_source/images/icon/glyph.svg" "$out/favicon.svg"

if stars="$(gh api "repos/$repo" --jq '.stargazers_count' 2>/dev/null)" &&
  releases_json="$(gh api "repos/$repo/releases?per_page=40" 2>/dev/null)" &&
  latest_json="$(gh api "repos/$repo/releases/latest" 2>/dev/null)"; then
  jq -n \
    --argjson stars "$stars" \
    --argjson latest "$latest_json" \
    --argjson list "$releases_json" '
      def shape:
        {
          tag: .tag_name,
          publishedAt: .published_at,
          assets: [.assets[] | {name, size, digest}]
        };
      def stable:
        [.[] | select(.draft == false and .prerelease == false)];
      def newest_with($suffix):
        (stable | map(select(.assets | any(.name | endswith($suffix)))) | first);
      ($latest | shape) + {
        stars: $stars,
        platforms: (
          {}
          + (newest_with("-android-arm64.apk") | if . then {android: shape} else {} end)
          + (newest_with("-windows-amd64-setup.exe") | if . then {windows: shape} else {} end)
        )
      }
    ' >"$out/release.json"
else
  echo "warning: no release metadata from $repo; the page falls back to CHANGELOG.md" >&2
fi

cp "$root/CHANGELOG.md" "$out/CHANGELOG.md"

node "$root/tool/render_site.mjs" "$out" "${SITE_URL:-https://buiduchuy2010qn-prog.github.io/FlClash}"

echo "site assembled in $out"
