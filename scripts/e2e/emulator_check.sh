#!/usr/bin/env bash
# Starts the full KOReader (Flatpak, dummy video driver, throwaway home) with
# this plugin installed, and checks it loads, appears in the Search menu and
# answers its gesture action. Screenshots go to build/emulator/.
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
mkdir -p "$repo_root/build"
work_dir="$(mktemp -d "$repo_root/build/tmp.XXXXXX")"
out_dir="$repo_root/build/emulator"
trap 'rm -rf "$work_dir"' EXIT
rm -rf "$out_dir"; mkdir -p "$out_dir" "$work_dir/plugins" "$work_dir/patches" "$work_dir/home"
ln -s "$repo_root/archive.koplugin" "$work_dir/plugins/archive.koplugin"
cp "$repo_root/scripts/e2e/emulator_check_patch.lua" "$work_dir/patches/2-archive-check.lua"
timeout 120 flatpak run --env=KO_HOME="$work_dir" --env=ARCHIVE_CHECK_DIR="$out_dir" \
    --env=SDL_VIDEODRIVER=dummy rocks.koreader.KOReader "$work_dir/home" > "$out_dir/koreader.log" 2>&1 || true
if [[ ! -f "$out_dir/result.txt" ]]; then
    echo "KOReader did not finish the check; see $out_dir/koreader.log" >&2
    exit 1
fi
cat "$out_dir/result.txt"
grep -i "archive" "$out_dir/koreader.log" | grep -iE "error|fail|traceback" && exit 1
! grep -q "^FAIL" "$out_dir/result.txt"
