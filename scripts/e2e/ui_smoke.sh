#!/usr/bin/env bash
# Runs the UI smoke scenario (scripts/e2e/ui_scenario.lua, or the file given)
# inside the KOReader Flatpak on the dummy video driver, with a throwaway
# KOReader home. Screenshots are kept in build/shots/ (or $SHOTS_DIR) for inspection.
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
scenario="${1:-$repo_root/scripts/e2e/ui_scenario.lua}"
mkdir -p "$repo_root/build"
work_dir="$(mktemp -d "$repo_root/build/tmp.XXXXXX")"
shots_dir="${SHOTS_DIR:-$repo_root/build/shots}"
trap 'rm -rf "$work_dir"' EXIT
rm -rf "$shots_dir"; mkdir -p "$shots_dir"
flatpak run --env=KO_HOME="$work_dir" --command=sh rocks.koreader.KOReader -c \
    "cd /app/lib/koreader && SDL_VIDEODRIVER=dummy ./luajit '$repo_root/scripts/e2e/ui_smoke.lua' '$repo_root/archive.koplugin' '$work_dir' '$shots_dir' '$scenario'"
