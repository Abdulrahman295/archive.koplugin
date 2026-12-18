#!/usr/bin/env bash
# Prints the release notes for a version: its CHANGELOG.md section, then
# installation steps. Used by .github/workflows/release.yml.
#
# Usage: scripts/release_notes.sh 0.1.0
set -euo pipefail
version="${1:?usage: scripts/release_notes.sh <version>}"
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

notes="$(awk -v v="$version" '
    /^## \[/ { p = index($0, "[" v "]") > 0; next }
    /^\[[^]]+\]: / { p = 0 }
    p
' "$repo_root/CHANGELOG.md")"

if [[ -z "${notes//[[:space:]]/}" ]]; then
    echo "No CHANGELOG.md section for version $version" >&2
    exit 1
fi

cat <<NOTES
${notes}

### Installation

1. Download \`archive.koplugin-${version}.zip\` below.
2. Unzip it into KOReader's \`plugins\` folder (Kindle: \`koreader/plugins/\`; Kobo: \`.adds/koreader/plugins/\`), so you get \`plugins/archive.koplugin/\`. When updating, delete the old \`archive.koplugin\` folder first.
3. Restart KOReader and open **Search ▸ Internet Archive**.

Verify the download with \`sha256sum -c SHA256SUMS\`.
NOTES
